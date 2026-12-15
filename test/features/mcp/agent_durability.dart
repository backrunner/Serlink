part of 'agent_session_bridge_test.dart';

void _durabilityTests() {
  late InMemoryVaultService vault;
  late SerlinkDatabase db;
  late File file;
  late McpActivityStore store;
  late EncryptedTransferTaskRepository transfers;
  late InMemorySecretStore secrets;
  setUp(() async {
    secrets = InMemorySecretStore();
    final dir = await Directory.systemTemp.createTemp('serlink-mcp-db-');
    addTearDown(() => dir.delete(recursive: true));
    file = File('${dir.path}/activity.sqlite');
    db = SerlinkDatabase(NativeDatabase(file));
    vault = InMemoryVaultService(config: const VaultCryptoConfig.testing());
    await vault.initialize(passphrase: 'local test passphrase');
    store = McpActivityStore(vault: () => vault, database: db, toolLimit: 4);
    transfers = EncryptedTransferTaskRepository(vault: vault, database: db);
    addTearDown(() async {
      await store.flushed;
      await db.close();
      await vault.lock();
    });
  });

  test(
    'vault-scoped receipts are encrypted, paged, bounded and locally erasable',
    () async {
      Future<void> write(int n) => store.save(
        grantId: 'a',
        clientName: 'client-secret',
        kind: 'tool',
        details: {'tool': 'test-tool-$n'},
      );
      await Future.wait([for (var i = 0; i < 5; i++) write(i)]);
      expect((await store.page(grantId: 'b'))['items'], isEmpty);
      final latest = await store.page(grantId: 'a', limit: 2);
      expect((latest['items'] as List).first['tool'], 'test-tool-4');
      expect(jsonEncode(latest), isNot(contains('client-secret')));
      final cursor = latest['nextCursor'] as int;
      await write(5);
      final next = await store.page(grantId: 'a', before: cursor);
      expect((next['items'] as List).single['tool'], 'test-tool-2');
      expect(next['hasMore'], isFalse);
      final rows = await db
          .customSelect('SELECT * FROM local_mcp_activity')
          .get();
      expect(rows, hasLength(4));
      for (final row in rows) {
        expect(row.data.toString(), isNot(contains('client-secret')));
        expect(row.data.toString(), isNot(contains('test-tool-')));
      }
      expect(await db.select(db.encryptedRecords).get(), isEmpty);
      final other = InMemoryVaultService(
        config: const VaultCryptoConfig.testing(),
      );
      await other.initialize(passphrase: 'unrelated vault');
      final isolated = McpActivityStore(vault: () => other, database: db);
      expect((await isolated.page())['items'], isEmpty);
      await isolated.clear();
      await other.lock();
      expect((await store.page())['items'], hasLength(4));
      await db.customStatement(
        "UPDATE local_mcp_activity SET envelope_json='{}' WHERE seq = (SELECT MAX(seq) FROM local_mcp_activity)",
      );
      final recovered = await store.page(grantId: 'a');
      expect(recovered['incomplete'], true);
      expect(recovered['items'], hasLength(3));
      await vault.lock();
      await expectLater(store.page(), throwsA(isA<VaultException>()));
      await vault.unlock(passphrase: 'local test passphrase');
      await store.clear();
      expect((await store.page())['items'], isEmpty);
    },
  );

  test(
    'a failed initial receipt never sends the script to the server',
    () async {
      final service = _EchoSshSessionService();
      final c = _container(
        service: service,
        modal: _FakeSecurityModalService(),
        history: store,
      );
      addTearDown(c.dispose);
      final bridge = await _bridge(c);
      final session = await bridge.openSession(
        clientName: _clientName,
        hostId: _host.id,
      );
      await db.customStatement('DROP TABLE local_mcp_activity');
      await expectLater(
        bridge.startCommand(
          clientName: _clientName,
          sessionId: session.sessionId,
          command: 'echo should-never-run',
        ),
        throwsA(_bridgeException('history_unavailable')),
      );
      expect(store.writeFailed, isTrue);
      expect(service.commands.single.bytes, isEmpty);
    },
  );

  test('new HTTP sessions recover confirmed exits and unknown work without replay or source', () async {
    final service = _EchoSshSessionService();
    final c = _container(
      service: service,
      modal: _FakeSecurityModalService(),
      history: store,
      secrets: secrets,
    );
    addTearDown(c.dispose);
    final call = await _httpCaller(c);
    final session = await call('open_session', {'hostId': _host.id.value});
    final ref = {'sessionId': session['sessionId']};
    final args = {
      ...ref,
      'command': 'echo secret-marker',
      'mode': 'job',
      'timeoutMs': 0,
    };
    final job = await call('exec', args);
    service.commands.single.out.add(utf8.encode('output-marker'));
    await service.commands.single.finish(7);
    final status = {...ref, 'commandId': job['commandId']};
    for (var i = 0; i < 30; i++) {
      if ((await call('command_status', status))['finished'] == true) break;
      await _drainMicrotasks();
    }
    await call('command_release', status);
    final pending = await call('exec', args);
    await call('close_session', ref);
    await _drainMicrotasks();
    await store.flushed;
    await db.close();
    db = SerlinkDatabase(NativeDatabase(file));
    final service2 = _EchoSshSessionService();
    final newStore = McpActivityStore(vault: () => vault, database: db);
    final c2 = _container(
      service: service2,
      modal: _FakeSecurityModalService(),
      history: newStore,
      secrets: secrets,
    );
    addTearDown(c2.dispose);
    final fresh = await _httpCaller(c2);
    final result = await fresh('history', {'kind': 'command'});
    final tasks = result['items'] as List;
    expect(tasks, hasLength(2));
    expect(tasks.first['commandId'], pending['commandId']);
    expect(tasks.first['state'], 'unknown');
    expect(tasks.first['live'], false);
    expect(tasks.last['exitCode'], 7);
    expect(tasks.last['live'], false);
    expect(service2.commands, isEmpty);
    final all = await fresh('history', {});
    expect(jsonEncode(all), isNot(contains('marker')));
    expect(
      (all['items'] as List).any(
        (item) =>
            item['tool'] == 'serlink_exec' &&
            item['action'] == 'job' &&
            item['hostId'] == _host.id.value &&
            item['sessionId'] == session['sessionId'],
      ),
      isTrue,
    );
    final grant = c2.read(mcpAuthorizationServiceProvider).grants.single;
    await c2.read(mcpAuthorizationServiceProvider).setHostAccess(
      grant.grantId,
      {_host.id},
    );
    expect((await fresh('history', {}))['items'], isEmpty);
  });

  test('completed batches keep individual results after release', () async {
    final service = _EchoSshSessionService();
    final c = _container(
      service: service,
      modal: _FakeSecurityModalService(),
      history: store,
    );
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final run = await b.batchExec(_clientName, {
      'hostIds': [_host.id.value],
      'preview': false,
      'command': 'true',
    });
    for (
      var i = 0;
      i < 500 &&
          (service.commands.isEmpty || !service.commands.single.inputClosed);
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await service.commands.single.finish(0);
    final args = {'batchId': run['batchId']};
    await b.batchControl(_clientName, {
      ...args,
      'action': 'status',
      'waitMs': 4000,
    });
    await b.batchControl(_clientName, {...args, 'action': 'release'});
    final page = await b.history(_clientName, {
      'kind': 'batch',
      'id': run['batchId'],
    });
    final record = (page['items'] as List).single;
    expect(record['state'], 'finished');
    expect(record['live'], isFalse);
    expect((record['targets'] as List).single['exitCode'], 0);
    expect((await b.history('other-client', {}))['items'], isEmpty);
  });

  test('historical transfers require the same grant and host, including on explicit retry', () async {
    final c = _container(
      service: _EchoSshSessionService(),
      modal: _FakeSecurityModalService(),
      secrets: secrets,
      transfers: transfers,
    );
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final session = await b.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    );
    for (final name in ['owned', 'other', 'manual', 'foreign']) {
      await transfers.save(
        TransferTask(
          id: TransferTaskId(name),
          direction: TransferDirection.download,
          agentGrantId: name == 'manual'
              ? null
              : name == 'other'
              ? 'another-grant'
              : session.grantId,
          sourceHostId: name == 'foreign' ? HostId('another-host') : _host.id,
          localPath: '/private/file',
          remotePath: '/remote/file',
          state: TransferState.running,
          transferredBytes: 2,
          createdAt: DateTime.utc(2026),
        ),
      );
    }
    await b.closeSession(session.sessionId);
    final c2 = _container(
      service: _EchoSshSessionService(),
      modal: _FakeSecurityModalService(),
      secrets: secrets,
      transfers: transfers,
    );
    addTearDown(c2.dispose);
    final next = await _bridge(c2);
    final id = (await next.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    )).sessionId;
    expect(next.listTransfers(_clientName, id), isEmpty);
    final history = await next.transferHistory(_clientName, id);
    expect(history.single['taskId'], 'owned');
    expect(history.single['error'], 'transfer.interrupted');
    for (final name in ['other', 'manual', 'foreign']) {
      await expectLater(
        next.controlTransfer(_clientName, id, TransferTaskId(name), 'retry'),
        throwsA(_bridgeException('transfer_not_found')),
      );
    }
    await next.closeSession(id);
    await c2.read(transferQueueControllerProvider).flushPersistence();
  });

  test(
    'deleting the old task during approval stops a historical retry',
    () async {
      final modal = _FakeSecurityModalService()
        ..uploadApprovalGate = Completer<AgentAccessDecision>();
      final service = _EchoSshSessionService();
      final c = _container(
        service: service,
        modal: modal,
        transfers: transfers,
      );
      addTearDown(c.dispose);
      final b = await _bridge(c);
      final session = await b.openSession(
        clientName: _clientName,
        hostId: _host.id,
        kind: AgentSessionKind.sftp,
      );
      final source = await File('${file.parent.path}/source')
          .writeAsString('data');
      final id = TransferTaskId('old');
      await transfers.save(
        TransferTask(
          id: id,
          direction: TransferDirection.upload,
          agentGrantId: session.grantId,
          sourceHostId: _host.id,
          localPath: source.path,
          remotePath: '/remote/file',
          state: TransferState.failed,
          transferredBytes: 0,
          createdAt: DateTime.utc(2026),
        ),
      );
      final retry = expectLater(
        b.controlTransfer(_clientName, session.sessionId, id, 'retry'),
        throwsA(_bridgeException('transfer_not_found')),
      );
      await modal.uploadStarted.future.timeout(const Duration(seconds: 5));
      await expectLater(
        b.controlTransfer(_clientName, session.sessionId, id, 'retry'),
        throwsA(_bridgeException('invalid_transfer_state')),
      );
      await c.read(transferQueueControllerProvider).delete(id);
      modal.uploadApprovalGate!.complete(AgentAccessDecision.allow);
      await retry;
      expect(service.sftp.startedUploads, isEmpty);
      expect(await transfers.list(), isEmpty);
    },
  );

  final root = Platform.environment['SERLINK_SSH_FIXTURE'];
  test('loopback MCP continues both directions after restart and refuses corrupted prefixes', () async {
    final fixture =
        jsonDecode(await File('$root/fixture.json').readAsString()) as Map;
    final dir = await Directory.systemTemp.createTemp('mcp-continuation-');
    addTearDown(() => dir.delete(recursive: true));
    final previous = await dir.createTemp('Serlink-');
    final local = await File('${dir.path}/source').writeAsString('abc');
    final prefix = await File('${previous.path}/download').writeAsString('ab');
    final modal = _FakeSecurityModalService();
    ProviderContainer provider() => _container(
      service: DartSsh2SessionService(
        confirmHostKey: (prompt) async {
          expect(prompt.fingerprint, fixture['fingerprint']);
          return HostKeyDecision.trustOnce;
        },
      ),
      loopbackProfile: StaticConnectionProfile(
        hostId: _host.id,
        hostname: '127.0.0.1',
        port: fixture['ports']['gcm'] as int,
        username: 'serlink-test',
        authMethods: [staticPasswordAuth('fixture-only')],
      ),
      modal: modal,
      secrets: secrets,
      transfers: transfers,
      history: store,
      downloadDirectory: () async => dir,
    );
    final first = provider();
    final old = await _bridge(first);
    String? jobId;
    if (fixture['commandJobs'] == true) {
      final terminal = await old.openSession(
        clientName: _clientName,
        hostId: _host.id,
      );
      var job = await old.startCommand(
        clientName: _clientName,
        sessionId: terminal.sessionId,
        command: 'printf recovery-marker; exit 7',
      );
      jobId = job['commandId'] as String;
      for (var i = 0; i < 10 && job['finished'] != true; i++) {
        job = await old.commandStatus(
          clientName: _clientName,
          sessionId: terminal.sessionId,
          commandId: jobId,
          wait: const Duration(seconds: 1),
        );
      }
      expect(job['exitCode'], 7);
      await old.closeSession(terminal.sessionId);
      await store.flushed;
    }
    final grant = (await old.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    ));
    final base = '/workspace/partial-${DateTime.now().microsecondsSinceEpoch}';
    for (final id in ['upload', 'wrong', 'download', 'checksum']) {
      final upload = id == 'upload' || id == 'wrong';
      final text = upload ? (id == 'wrong' ? 'xx' : 'ab') : 'abc';
      await old.manageFile(_clientName, {
        'sessionId': grant.sessionId.value,
        'action': 'write',
        'path': '$base-$id',
        'text': text,
      });
      await transfers.save(
        TransferTask(
          id: TransferTaskId(id),
          direction: upload
              ? TransferDirection.upload
              : TransferDirection.download,
          agentGrantId: grant.grantId,
          sourceHostId: _host.id,
          localPath: upload ? local.path : prefix.path,
          remotePath: '$base-$id',
          state: TransferState.running,
          transferredBytes: 1,
          totalBytes: 3,
          createdAt: DateTime.utc(2026),
        ),
      );
    }
    await old.closeSession(grant.sessionId);
    await first.read(transferQueueControllerProvider).flushPersistence();
    first.dispose();
    await store.flushed;
    await db.close();
    db = SerlinkDatabase(NativeDatabase(file));
    store = McpActivityStore(vault: () => vault, database: db);
    transfers = EncryptedTransferTaskRepository(vault: vault, database: db);
    final c = provider();
    addTearDown(c.dispose);
    final call = await _httpCaller(c);
    if (jobId != null) {
      final jobs = await call('history', {'id': jobId, 'kind': 'command'});
      final saved = (jobs['items'] as List).single;
      expect(saved['exitCode'], 7);
      expect(saved['live'], isFalse);
      expect(jsonEncode(saved), isNot(contains('recovery-marker')));
    }
    final sftp = await call('open_session', {
      'kind': 'sftp',
      'hostId': _host.id.value,
    });
    final ref = {'sessionId': sftp['sessionId']};
    final query = {...ref, 'includeHistory': true};
    expect((await call('list_transfers', query))['total'], 4);
    const digest =
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
    for (final id in ['upload', 'wrong', 'download', 'checksum']) {
      final result = await call('transfer_continue', {
        ...ref,
        'taskId': id,
        if (id == 'download') 'sha256': digest,
        if (id == 'checksum') 'sha256': '0' * 64,
      });
      expect(result['previousTaskId'], id);
      final task = {...ref, 'taskId': result['taskId'], 'waitMs': 1000};
      var status = await call('transfer_status', task);
      for (
        var i = 0;
        i < 10 && ['running', 'queued'].contains(status['state']);
        i++
      ) {
        status = await call('transfer_status', task);
      }
      if (id == 'wrong' || id == 'checksum') {
        expect(status['state'], 'failed');
        expect(
          status['error'],
          id == 'wrong' ? 'resume_prefix_mismatch' : 'checksum_mismatch',
        );
        if (id == 'checksum') {
          expect(await File(result['localPath'] as String).exists(), isFalse);
        }
      } else {
        expect(status['state'], 'completed');
        expect(status['resumedFromBytes'], 2);
        expect(status['transferredBytes'], 3);
        if (id == 'download') {
          expect(
            await File(result['localPath'] as String).readAsString(),
            'abc',
          );
        }
      }
      final file = {...ref, 'path': '$base-$id'};
      expect(
        (await call('sftp_manage', {...file, 'action': 'read'}))['text'],
        id == 'wrong' ? 'xx' : 'abc',
      );
      await call('sftp_manage', {...file, 'action': 'delete'});
    }
    expect(await prefix.readAsString(), 'ab');
    expect(modal.uploadCallCount, 2);
    expect(modal.lastUploadPrompt!.continuation, isTrue);
    final all = (await call('list_transfers', query))['items'] as List;
    expect(all.where((r) => r['successorTaskId'] != null), hasLength(4));
    await call('close_session', ref);
    await c.read(transferQueueControllerProvider).flushPersistence();
  }, skip: root == null ? 'Start the isolated SSH fixture.' : false);
}
