part of 'agent_session_bridge_test.dart';

class _MemorySnippets implements SnippetRepository {
  final data = <SnippetId, CommandSnippet>{};
  @override
  Future<void> save(CommandSnippet snippet) async {
    data[snippet.id] = snippet;
  }

  @override
  Future<CommandSnippet?> read(SnippetId id) async => data[id];
  @override
  Future<List<CommandSnippet>> list() async => data.values.toList();
  @override
  Future<void> delete(SnippetId id) async {
    data.remove(id);
  }
}

void _workflowTests() {
  _featureTests();
  test('serial terminal captures use disjoint cursors', () async {
    final service = _EchoSshSessionService();
    final c = _container(service: service, modal: _FakeSecurityModalService());
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final id = (await _openSession(b)).sessionId;
    Future<Map<String, Object?>> go(String cmd) =>
        b.execWithOutput(clientName: _clientName, sessionId: id, command: cmd);
    await go('echo warmup');

    final results = await Future.wait([go('echo first'), go('echo second')]);
    expect(results.first['output'], contains('echo first'));
    expect(results.last['cursor'], results.first['nextCursor']);
    expect(results.last['output'], isNot(contains('echo first')));
    expect(results.last['output'], contains('echo second'));
    await b.closeSession(id);
  });
  test('first status wait does not serialize quiet job starts', () async {
    final service = _EchoSshSessionService();
    final c = _container(service: service, modal: _FakeSecurityModalService());
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final id = (await _openSession(b)).sessionId;
    Future<Map<String, Object?>> go(int wait) => b.startCommand(
      clientName: _clientName,
      sessionId: id,
      command: 'true',
      wait: Duration(milliseconds: wait),
    );
    final first = go(10000);
    final second = await go(0).timeout(const Duration(seconds: 3));
    expect(second['state'], 'running');
    expect(service.commands, hasLength(2));
    await service.commands.first.finish(0);
    expect((await first)['finished'], isTrue);
    await b.closeSession(id);
  });
  test('canceling initial wait preserves accepted command', () async {
    final service = _EchoSshSessionService();
    final c = _container(service: service, modal: _FakeSecurityModalService());
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final id = (await _openSession(b)).sessionId;
    final request = McpRequestContext();
    final future = request.run(
      () => b.startCommand(
        clientName: _clientName,
        sessionId: id,
        command: 'true',
        wait: const Duration(seconds: 5),
      ),
    );
    while (service.commands.isEmpty || !service.commands.single.inputClosed) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final before = b.listCommands(clientName: _clientName, sessionId: id);
    request.cancel();
    Object? err;
    try {
      await future;
    } catch (e) {
      err = e;
    }
    final after = b.listCommands(clientName: _clientName, sessionId: id);
    expect(err, isA<McpApprovalException>());
    expect(before.single['commandId'], after.single['commandId']);
    expect(service.commands.single.interrupts, 0);
    await service.commands.single.finish(0);
    await b.closeSession(id);
  });
  test('queued uploads send only the approved snapshot', () async {
    final service = _EchoSshSessionService();
    final modal = _FakeSecurityModalService();
    final c = _container(service: service, modal: modal);
    addTearDown(c.dispose);
    final dir = await Directory.systemTemp.createTemp('serlink-eval-data-');
    addTearDown(() => dir.delete(recursive: true));
    final b = await _bridge(c);
    final id = (await b.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    )).sessionId;
    service.sftp.uploadGate = Completer<void>();
    late File file;
    late TransferTaskId last;
    for (var i = 1; i <= 3; i++) {
      file = File('${dir.path}/$i.fake');
      await file.writeAsString('v1');
      final res = await b.uploadSftp(
        clientName: _clientName,
        sessionId: id,
        localPath: file.path,
        remotePath: '/test/$i.fake',
      );
      last = TransferTaskId(res['taskId'] as String);
    }
    String state() =>
        b.transferStatus(
              clientName: _clientName,
              sessionId: id,
              taskId: last,
            )['state']
            as String;
    final initialState = state();
    final size = modal.lastUploadPrompt!.sizeBytes;
    await file.writeAsString('new-version');
    service.sftp.uploadGate!.complete();
    for (
      var i = 0;
      i < 200 && state() != 'completed' && state() != 'failed';
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(initialState, 'queued');
    expect(size, 2);
    expect(state(), 'completed');
    expect(utf8.decode(service.sftp.uploads.last.bytes), 'v1');
    await b.closeSession(id);
  });

  test(
    'explicit upload retries renew consent and closing skips queued work',
    () async {
      final service = _EchoSshSessionService();
      final modal = _FakeSecurityModalService();
      final c = _container(service: service, modal: modal);
      addTearDown(c.dispose);
      final dir = await Directory.systemTemp.createTemp('serlink-queue-');
      addTearDown(() => dir.delete(recursive: true));
      final b = await _bridge(c);
      final id = (await b.openSession(
        clientName: _clientName,
        hostId: _host.id,
        kind: AgentSessionKind.sftp,
      )).sessionId;
      final gate = service.sftp.uploadGate = Completer<void>();
      final source = await File('${dir.path}/data').writeAsString('contents');
      final batch = await b.transferBatch(_clientName, {
        'sessionId': id.value,
        'direction': 'upload',
        'items': [
          for (var n = 0; n < 4; n++)
            {'localPath': source.path, 'remotePath': '/test/$n'},
        ],
      });
      final queued = batch['queued'] as List;
      expect(queued, hasLength(4));
      final old = TransferTaskId(queued.last['taskId'] as String);
      await b.cancelTransfer(
        clientName: _clientName,
        sessionId: id,
        taskId: old,
      );
      modal.uploadDecision = AgentAccessDecision.deny;
      await expectLater(
        b.controlTransfer(_clientName, id, old, 'retry'),
        throwsA(_bridgeException('upload_denied')),
      );
      modal.uploadDecision = AgentAccessDecision.allow;
      final replacement = await b.controlTransfer(
        _clientName,
        id,
        old,
        'retry',
      );
      expect(replacement['taskId'], isNot(old.value));
      expect(replacement['previousTaskId'], old.value);
      expect(modal.uploadCallCount, 6);
      await expectLater(
        b.controlTransfer(_clientName, id, old, 'retry'),
        throwsA(_bridgeException('invalid_transfer_state')),
      );
      final closing = b.closeSession(id, keepConnection: true);
      gate.complete();
      await closing;
      await _drainMicrotasks();
      expect(service.sftp.startedUploads, ['/test/0', '/test/1']);
    },
  );

  test('controlled session reflects dropped connection', () async {
    final service = _EchoSshSessionService();
    final c = _container(service: service, modal: _FakeSecurityModalService());
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final id = (await _openSession(b)).sessionId;
    await service.shells.single.close();
    await _drainMicrotasks();
    final sessions = b.sessionsFor(_clientName);
    final connections = await b.listConnections(_clientName);
    Object? error;
    try {
      await b.exec(clientName: _clientName, sessionId: id, command: 'true');
    } catch (e) {
      error = e;
    }
    expect(sessions.single.state.name, 'disconnected');
    expect(connections.single['state'], 'disconnected');
    expect(error, _bridgeException('session_not_attached'));
    await b.closeSession(id);
  });
  test('waiting jobs occupy exactly one slot each', () async {
    final service = _EchoSshSessionService();
    final c = _container(service: service, modal: _FakeSecurityModalService());
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final ids = <SessionId>[];
    for (var i = 0; i < 9; i++) {
      ids.add((await _openSession(b)).sessionId);
    }
    Future<String> go(SessionId id, int wait) async {
      try {
        return (await b.startCommand(
          clientName: _clientName,
          sessionId: id,
          command: 'true',
          wait: Duration(milliseconds: wait),
        ))['state'].toString();
      } catch (e) {
        return e.toString();
      }
    }

    final jobs = ids.take(8).map((id) => go(id, 1500)).toList();
    int count() => ids
        .map(
          (id) => b.listCommands(clientName: _clientName, sessionId: id).length,
        )
        .reduce((a, b) => a + b);
    for (var i = 0; i < 200 && count() != 8; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 3));
    }
    expect(count(), 8);
    expect(await go(ids.last, 0), 'running');
    for (final cmd in service.commands) {
      await cmd.finish(0);
    }
    await Future.wait(jobs);
    expect(count(), 9);
    for (final id in ids) {
      await b.closeSession(id);
    }
  });
}

typedef _HttpCaller = Future<Map<String, dynamic>> Function(
  String,
  Map<String, dynamic>, {
  String? expectedBlock,
});

Future<_HttpCaller> _httpCaller(ProviderContainer c, {String? helper}) async {
  await _bridge(c);
  final controller = c.read(mcpServerControllerProvider.notifier);
  await controller.start();
  addTearDown(controller.stop);
  final state = c.read(mcpServerControllerProvider);
  final client = mcp.McpClient(
    const mcp.Implementation(name: 'test-client', version: '1.0.0'),
    options: mcp.McpClientOptions(protocol: mcp.McpProtocol.stable),
  );
  final url = 'http://127.0.0.1:${state.port}/mcp';
  if (helper == null) {
    await client.connect(
      mcp.StreamableHttpClientTransport(
        Uri.parse(url),
        opts: mcp.StreamableHttpClientTransportOptions(
          requestInit: {
            'headers': {'authorization': 'Bearer ${state.token}'},
          },
        ),
      ),
    );
  } else {
    // Exercise the shipped executable with only this test server's discovery
    // file. Never connect to or launch a real user backend on fixture failure.
    final root = await Directory.systemTemp.createTemp('serlink-helper-test-');
    addTearDown(() => root.delete(recursive: true));
    final discovery = await File(
      '${root.path}/mcp-server.json',
    ).writeAsString(jsonEncode({'url': url, 'token': state.token, 'pid': pid}));
    await client.connect(
      mcp.StdioClientTransport(
        mcp.StdioServerParameters(
          command: helper,
          args: ['--discovery', discovery.path, '--connect-timeout', '5'],
          includeParentEnvironment: false,
          environment: {
            'HOME': root.path,
            'PATH': root.path,
            'SERLINK_APP_PATH': '${root.path}/unavailable.app',
          },
        ),
      ),
    );
  }
  addTearDown(client.close);
  expect(client.getInstructions(), serlinkMcpInstructions);
  expect(
    (await client.listTools()).tools.map((tool) => tool.name),
    unorderedEquals(serlinkMcpTools.keys),
  );
  Future<Map<String, dynamic>> call(
    String name,
    Map<String, dynamic> args, {
    String? expectedBlock,
  }) async {
    final response = await client.callTool(
      mcp.CallToolRequest(name: 'serlink_$name', arguments: args),
    );
    final text = (response.content.single as mcp.TextContent).text;
    if (expectedBlock != null) {
      expect(response.isError, isTrue);
      expect(response.structuredContent?['code'], 'command_blocked');
      expect(response.structuredContent?['reason'], expectedBlock);
      expect(response.structuredContent?['retryable'], isFalse);
      expect(jsonEncode(response.toJson()), isNot(contains('id_fixture')));
      return response.structuredContent!;
    }
    expect(response.isError, isNot(true), reason: text);
    return jsonDecode(text) as Map<String, dynamic>;
  }

  return call;
}

void _featureTests() {
  final fixtureRoot = Platform.environment['SERLINK_SSH_FIXTURE'];
  test(
    'loopback MCP uploads a directory, verifies, publishes and downloads it',
    () async {
      final fixture = jsonDecode(
        await File('$fixtureRoot/fixture.json').readAsString(),
      ) as Map;
      final dir = await Directory.systemTemp.createTemp('serlink-mcp-it-');
      addTearDown(() => dir.delete(recursive: true));
      final source = await Directory('${dir.path}/source').create();
      await File('${source.path}/stage.txt').writeAsString('abc');
      final modal = _FakeSecurityModalService();
      final model = _SftpModel();
      final guard = CommandDecisionGuard(
        secrets: InMemorySecretStore(),
        model: model,
      );
      await guard.saveSettings(
        enabled: false,
        model: 'fixture',
        apiKey: 'test-key',
      );
      final c = _container(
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
        decisionGuard: guard,
        downloadDirectory: () async => dir,
      );
      addTearDown(c.dispose);
      final call = await _httpCaller(
        c,
        helper: Platform.environment['SERLINK_TEST_MCP_HELPER'],
      );
      final session = await call('open_session', {
        'hostId': _host.id.value,
        'kind': 'sftp',
      });
      final ref = {'sessionId': session['sessionId']};
      final tree = '/workspace/mcp-${DateTime.now().microsecondsSinceEpoch}';
      final paths = {...ref, 'remotePath': tree, 'itemKind': 'directory'};
      Future<void> finish(Map<String, dynamic> task) async {
        for (var i = 0; i < 12; i++) {
          final status = await call('transfer_status', {
            ...ref,
            'taskId': task['taskId'],
            'waitMs': 1500,
          });
          if (status['state'] == 'completed') return;
          expect(
            status['state'],
            isIn(['queued', 'running']),
            reason: status['error'] as String?,
          );
        }
        fail('Transfer did not finish');
      }

      await finish(
        await call('sftp_upload', {...paths, 'localPath': source.path}),
      );
      expect(modal.uploadCallCount, 1);
      final policy = c.read(mcpSftpApprovalProvider);
      await policy.save(
        McpSftpApprovalMode.model,
        consentedModel: await guard.readSettings(),
      );
      modal.uploadDecision = AgentAccessDecision.deny;
      modal.operationDecision = AgentAccessDecision.deny;
      await finish(
        await call('sftp_upload', {...paths, 'localPath': source.path}),
      );
      expect(model.operations.single['entries'], ['stage.txt']);
      expect(modal.uploadCallCount, 1);
      if (fixture['commandJobs'] == true) {
        // A block must survive transport sanitization without interrupting
        // subsequent authorized commands on this same client.
        await call('sftp_manage', {
          ...ref,
          'action': 'read',
          'path': '/home/fixture/.ssh/id_fixture',
        }, expectedBlock: 'system_credential_read');
        final terminal = await call('open_session', {
          'hostId': _host.id.value,
          'kind': 'terminal',
        });
        final handle = {'sessionId': terminal['sessionId']};
        await call('exec', {
          ...handle,
          'mode': 'job',
          'cwd': '/home/fixture/.ssh',
          'command': 'cat id_fixture',
        }, expectedBlock: 'system_credential_read');
        final work = p.join(
          fixture['workspace'] as String,
          p.posix.basename(tree),
        );
        var result = await call('exec', {
          ...handle,
          'mode': 'job',
          'cwd': work,
          'command':
              'umask 077; cat stage.txt > fixture.key && test -s fixture.key',
          'timeoutMs': 3000,
        });
        final jobId = result['commandId'];
        for (var i = 0; i < 5 && result['finished'] != true; i++) {
          result = await call('command_status', {
            ...handle,
            'commandId': jobId,
            'waitMs': 1000,
          });
        }
        expect(result['finished'], isTrue);
        expect(result['exitCode'], 0);
        final key = {...ref, 'path': '$tree/fixture.key'};
        expect(
          (await call('sftp_manage', {...key, 'action': 'read'}))['text'],
          'abc',
        );
        await call('sftp_manage', {
          ...key,
          'action': 'write',
          'text': 'rotated',
        });
        expect(
          (await call('sftp_manage', {...key, 'action': 'read'}))['text'],
          'rotated',
        );
        await call('sftp_manage', {...key, 'action': 'delete'});
        await call('close_session', handle);
      }
      final stage = {...ref, 'path': '$tree/stage.txt'};
      const digest =
          'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad';
      expect(
        (await call('sftp_manage', {...stage, 'action': 'sha256'}))['sha256'],
        digest,
      );
      final file = {...ref, 'path': '$tree/result.txt'};
      await call('sftp_manage', {...file, 'action': 'write', 'text': 'old'});
      await call('sftp_manage', {
        ...stage,
        'action': 'rename',
        'destination': file['path'],
        'atomic': true,
        'sha256': digest,
      });
      final downloaded = await call('sftp_download', paths);
      await finish(downloaded);
      expect(
        await File("${downloaded['localPath']}/result.txt").readAsString(),
        'abc',
      );
      expect(
        model.operations.map((op) => op['action']),
        containsAllInOrder(['upload', 'sha256', 'write', 'rename', 'download']),
      );
      final calls = model.operations.length;
      await policy.save(McpSftpApprovalMode.bypass);
      await call('sftp_manage', {...file, 'action': 'delete'});
      await call('sftp_manage', {...ref, 'action': 'rmdir', 'path': tree});
      expect(model.operations, hasLength(calls));
      expect(modal.operations, isEmpty);
      await call('close_session', ref);
    },
    skip: fixtureRoot == null
        ? 'Start test/fixtures/ssh/server.py and set SERLINK_SSH_FIXTURE.'
        : false,
  );

  test(
    'HTTP client discovers, filters, creates, runs and releases a snippet',
    () async {
      final service = _EchoSshSessionService();
      final c = _container(
        service: service,
        modal: _FakeSecurityModalService()
          ..commandDecision = AgentCommandDecision.allowOnce,
        hosts: _MetadataHosts(),
        snippets: _MemorySnippets(),
      );
      addTearDown(c.dispose);
      final call = await _httpCaller(c);
      final hosts = await call('list_hosts', {'view': 'summary', 'limit': 1});
      final item = (hosts['items'] as List).single as Map;
      expect(item.containsKey('hostname'), isFalse);
      final hostId = item['id'];
      final session = (await call('open_session', {
        'hostId': hostId,
      }))['sessionId'];
      final created = await call('create_snippet', {
        'name': 'Check',
        'tags': ['ops'],
        'command': 'echo ok',
      });
      final listed = await call('list_snippets', {'tag': 'ops'});
      expect(listed['total'], 1);
      final job = await call('run_snippet', {
        'sessionId': session,
        'snippetId': created['id'],
        'revision': created['revision'],
        'timeoutMs': 0,
      });
      await service.commands.single.finish(0);
      final ref = {'sessionId': session, 'commandId': job['commandId']};
      final full = await call('command_status', ref);
      final compact = await call('command_status', {...ref, 'compact': true});
      expect(compact['exitCode'], 0);
      expect(compact['finished'], isTrue);
      expect(compact['nextCursor'], full['nextCursor']);
      expect(compact['hasMore'], full['hasMore']);
      expect(compact['output'], full['output']);
      expect(jsonEncode(compact).length, lessThan(jsonEncode(full).length));
      await call('command_release', ref);
      await call('close_session', {'sessionId': session});
      final sftp = await call('open_session', {
        'hostId': hostId,
        'kind': 'sftp',
      });
      final sftpArgs = {'sessionId': sftp['sessionId']};
      expect(
        (await call('sftp_list', {
          ...sftpArgs,
          'path': '/srv',
          'query': 'mail',
        }))['total'],
        1,
      );
      expect((await call('list_transfers', sftpArgs))['total'], 0);
      await call('close_session', sftpArgs);
    },
  );

  test('search after redaction, legacy arrays, projection and pagination', () {
    final rows = [
      for (var i = 0; i < 4; i++)
        <String, Object?>{
          'id': '$i',
          'displayName': 'Node $i',
          'hostname': 'private',
          'tags': ['web'],
          'groupId': 'eu',
        },
    ];
    expect(mcpListResult(rows, {}), same(rows));
    final page = mcpListResult(rows, {
      'view': 'summary',
      'tag': 'web',
      'query': 'node',
      'groupId': 'eu',
      'limit': 2,
      'cursor': 1,
    }) as Map;
    expect(page['nextCursor'], 3);
    expect(page['hasMore'], isTrue);
    expect(page['items'], hasLength(2));
    expect(jsonEncode(page), isNot(contains('private')));
    final strict = [
      {'id': '1', 'displayName': 'Node'},
    ];
    for (final query in [
      {'query': 'private'},
      {'tag': 'web'},
      {'groupId': 'eu'},
    ]) {
      expect((mcpListResult(strict, query) as Map)['total'], 0);
    }
  });
  test(
    'scoped access applies to discovery, borrowing and batch targets',
    () async {
      final service = _EchoSshSessionService();
      final c = _container(
        service: service,
        hosts: _MetadataHosts(),
        modal: _FakeSecurityModalService(),
      );
      addTearDown(c.dispose);
      final b = await _bridge(c);
      final handle = await _openSession(b);
      await b.closeSession(handle.sessionId, keepConnection: true);
      await c
          .read(mcpAuthorizationServiceProvider)
          .setHostAccess(handle.grantId, {});
      expect(await b.describeHosts(clientName: _clientName), isEmpty);
      expect(await b.listConnections(_clientName), isEmpty);
      await expectLater(
        b.attachSession(clientName: _clientName, sessionId: handle.sessionId),
        throwsA(_bridgeException('authorization_denied')),
      );
      await expectLater(
        _openSession(b),
        throwsA(_bridgeException('authorization_denied')),
      );
      await expectLater(
        b.batchExec(_clientName, {
          'hostIds': [_host.id.value],
          'command': 'true',
          'preview': false,
        }),
        throwsA(_bridgeException('host_not_found')),
      );
      expect(service.commands, isEmpty);
    },
  );
  test(
    'snippet operations use consent, exact revisions and protected source',
    () async {
      final service = _EchoSshSessionService();
      final modal = _FakeSecurityModalService();
      final repo = _MemorySnippets();
      final c = _container(service: service, modal: modal, snippets: repo);
      addTearDown(c.dispose);
      final b = await _bridge(c);
      final session = (await _openSession(b)).sessionId;
      final created = await b.editSnippet(
        _clientName,
        AgentOperation.snippetCreate,
        {
          'name': 'Health',
          'command': 'echo check',
          'tags': ['ops'],
        },
      );
      final args = {
        'snippetId': created['id'],
        'revision': created['revision'],
        'sessionId': session.value,
        'timeoutMs': 0,
      };
      expect((await b.listSnippets(_clientName)).single, created);
      expect(created, isNot(contains('command')));
      modal.operationDecision = AgentAccessDecision.deny;
      await expectLater(
        b.editSnippet(_clientName, AgentOperation.snippetRead, args),
        throwsA(_bridgeException('operation_denied')),
      );
      await expectLater(
        b.runSnippet(_clientName, args),
        throwsA(_bridgeException('command_denied')),
      );
      expect(service.commands, isEmpty);
      modal.operationDecision = AgentAccessDecision.allow;
      modal.commandDecision = AgentCommandDecision.allowOnce;
      final job = await b.runSnippet(_clientName, args);
      expect(utf8.decode(service.commands.single.bytes), 'echo check\n');
      await expectLater(
        b.commandStatus(
          clientName: _clientName,
          sessionId: session,
          commandId: job['commandId'] as String,
          commandSource: true,
        ),
        throwsA(_bridgeException('snippet_source_private')),
      );
      expect(
        await b.readScreen(clientName: _clientName, sessionId: session),
        isNot(contains('echo check')),
      );
      final got = await b.editSnippet(
        _clientName,
        AgentOperation.snippetRead,
        args,
      );
      expect(got['command'], 'echo check');
      final changed = await b.editSnippet(
        _clientName,
        AgentOperation.snippetUpdate,
        {...args, 'name': 'Check', 'command': 'true'},
      );
      expect(changed['tags'], ['ops']);
      await expectLater(
        b.runSnippet(_clientName, args),
        throwsA(_bridgeException('snippet_changed')),
      );
      await b.editSnippet(_clientName, AgentOperation.snippetDelete, {
        ...args,
        'revision': changed['revision'],
      });
      expect(repo.data, isEmpty);
      await b.closeSession(session);
    },
  );
  test(
    'batch preview, distinct hosts, stop on nonzero, release owned tabs',
    () async {
      final other = HostSummary(
        id: HostId('second'),
        displayName: 'Second',
        hostname: 'second.invalid',
        username: 'ops',
        port: 22,
        authKinds: const {HostAuthKind.password},
        tags: const {},
        trustState: HostTrustState.trusted,
        createdAt: DateTime.utc(2026),
      );
      final service = _EchoSshSessionService();
      final c = _container(
        service: service,
        modal: _FakeSecurityModalService(),
        inventory: [_host, other],
      );
      addTearDown(c.dispose);
      final b = await _bridge(c);
      final args = {
        'hostIds': [_host.id.value, other.id.value],
        'command': 'true',
        'concurrency': 1,
      };
      expect((await b.batchExec(_clientName, args))['preview'], isTrue);
      expect(service.commands, isEmpty);
      final start = await b.batchExec(_clientName, {...args, 'preview': false});
      final query = {
        'action': 'status',
        'includeOutput': true,
        'waitMs': 3000,
        'batchId': start['batchId'],
      };
      await expectLater(
        b.batchControl('other', query),
        throwsA(_bridgeException('batch_not_found')),
      );
      for (
        var i = 0;
        i < 500 &&
            (service.commands.isEmpty || !service.commands.first.inputClosed);
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
      }
      expect(service.commands, hasLength(1));
      service.commands.first.out.add(utf8.encode('sample'));
      await service.commands.first.finish(7);
      final status = await b.batchControl(_clientName, query) as Map;
      expect(status['dispatchFinished'], isTrue);
      final rows = (status['targets'] as List).cast<Map<String, Object?>>();
      expect(rows.first['output'], 'sample');
      expect(rows.first['exitCode'], 7);
      expect(rows.last['state'], 'skipped');
      await b.batchControl(_clientName, {...query, 'action': 'release'});
      expect(b.sessions, isEmpty);

      final second = await b.batchExec(_clientName, {
        ...args,
        'preview': false,
        'concurrency': 2,
      });
      final inspect = {...query, 'batchId': second['batchId']};
      final next = b.batchControl(_clientName, {
        ...inspect,
        'afterCompleted': 0,
      });
      for (
        var i = 0;
        i < 500 &&
            (service.commands.length < 3 || !service.commands.last.inputClosed);
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
      }
      await service.commands[1].finish(0);
      final firstResult = await next.timeout(const Duration(seconds: 2)) as Map;
      expect(firstResult['completedCount'], 1);
      expect(firstResult['dispatchFinished'], isFalse);
      await service.commands[2].finish(0);
      final finalResult = await b.batchControl(_clientName, inspect) as Map;
      expect(finalResult['completedCount'], 2);
      expect(finalResult['dispatchFinished'], isTrue);
      await b.batchControl(_clientName, {...inspect, 'action': 'release'});
      expect(b.sessions, isEmpty);
    },
  );
  test('batch cancellation interrupts jobs and waits for confirmed exit before release', () async {
    final service = _EchoSshSessionService();
    final c = _container(service: service, modal: _FakeSecurityModalService());
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final session = (await _openSession(b)).sessionId;
    final run = await b.batchExec(_clientName, {
      'sessionIds': [session.value],
      'command': 'true',
      'preview': false,
    });
    for (
      var i = 0;
      i < 500 &&
          (service.commands.isEmpty || !service.commands.single.inputClosed);
      i++
    ) {
      await Future<void>.delayed(const Duration(milliseconds: 4));
    }
    final ref = {'batchId': run['batchId']};
    await b.batchControl(_clientName, {...ref, 'action': 'cancel'});
    expect(service.commands.single.interrupts, 1);
    await expectLater(
      b.batchControl(_clientName, {...ref, 'action': 'release'}),
      throwsA(_bridgeException('command_still_running')),
    );
    await service.commands.single.finish(130);
    final status = await b.batchControl(_clientName, {
      ...ref,
      'action': 'status',
      'waitMs': 2000,
    }) as Map;
    expect(status['dispatchFinished'], isTrue);
    expect(status['stopped'], isTrue);
    expect((status['targets'] as List).single['exitCode'], 130);
    await b.batchControl(_clientName, {...ref, 'action': 'release'});
    expect(b.sessions.single.sessionId, session);
    await b.closeSession(session);
  });

  test(
    'directory snapshots, task recovery, pause, wait, resume and cleanup',
    () async {
      final service = _EchoSshSessionService();
      final modal = _FakeSecurityModalService();
      final c = _container(service: service, modal: modal);
      addTearDown(c.dispose);
      final dir = await Directory.systemTemp.createTemp('mcp-tree-');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/one').writeAsString('payload');
      final b = await _bridge(c);
      final id = (await b.openSession(
        clientName: _clientName,
        hostId: _host.id,
        kind: AgentSessionKind.sftp,
      )).sessionId;
      final gate = service.sftp.uploadGate = Completer<void>();
      final batch = await b.transferBatch(_clientName, {
        'sessionId': id.value,
        'direction': 'upload',
        'items': [
          {
            'localPath': dir.path,
            'remotePath': '/folder',
            'itemKind': 'directory',
          },
          {'localPath': '${dir.path}/missing', 'remotePath': '/file'},
        ],
      });
      expect(batch['retryable'], isFalse);
      expect(batch['stoppedAt'], 1);
      expect(modal.lastUploadPrompt!.directoryFiles, ['one']);
      expect(
        () => b.listTransfers('other', id),
        throwsA(_bridgeException('authorization_required')),
      );
      final task = TransferTaskId(
        b.listTransfers(_clientName, id).single['taskId'] as String,
      );
      final wait = b.waitTransfer(_clientName, id, task, 5000);
      await b.controlTransfer(_clientName, id, task, 'pause');
      expect((await wait)['state'], 'paused');
      await b.controlTransfer(_clientName, id, task, 'resume');
      final complete = b.waitTransfer(_clientName, id, task, 5000);
      gate.complete();
      expect((await complete)['state'], 'completed');
      final upload = service.sftp.uploads.single;
      expect(utf8.decode(upload.bytes), 'payload');
      for (
        var i = 0;
        i < 200 && await Directory(upload.localPath).exists();
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 4));
      }
      expect(await Directory(upload.localPath).exists(), isFalse);
      expect(await File('${dir.path}/one').exists(), isTrue);
      await b.closeSession(id);
    },
  );
  test(
    'explicit reconnect does not replay and forward lifetime is scoped',
    () async {
      final service = _EchoSshSessionService();
      final c = _container(
        service: service,
        modal: _FakeSecurityModalService(),
      );
      addTearDown(c.dispose);
      final b = await _bridge(c);
      final id = (await _openSession(b)).sessionId;
      await service.shells.single.close();
      await _drainMicrotasks();
      final state = await b.reconnect(_clientName, id);
      expect(state['state'], 'connected');
      expect(service.shells.last.writes, isEmpty);
      final start = {
        'action': 'start',
        'sessionId': id.value,
        'localPort': 15432,
        'remotePort': 5432,
      };
      expect((await b.forward(_clientName, start))['active'], isTrue);
      await expectLater(
        b.forward(_clientName, start),
        throwsA(_bridgeException('session_in_use')),
      );
      await b.closeSession(id, keepConnection: true);
      await b.attachSession(clientName: _clientName, sessionId: id);
      await expectLater(
        b.forward(_clientName, start),
        throwsA(_bridgeException('authorization_required')),
      );
      await b.closeSession(id);
    },
  );

  test(
    'blocked scripts never open a batch or trigger a snippet approval',
    () async {
      final service = _EchoSshSessionService();
      final modal = _FakeSecurityModalService();
      final c = _container(
        service: service,
        modal: modal,
        snippets: _MemorySnippets(),
      );
      addTearDown(c.dispose);
      final b = await _bridge(c);
      final blocked = throwsA(
        _bridgeException('command_blocked')
            .having((e) => e.detail, 'reason', 'system_credential_read'),
      );
      await expectLater(
        b.batchExec(_clientName, {
          'hostIds': [_host.id.value],
          'preview': false,
          'command': 'cat id_rsa',
          'cwd': '/home/test/.ssh',
        }),
        blocked,
      );
      await expectLater(
        b.editSnippet(_clientName, AgentOperation.snippetCreate, {
          'name': 'Fixture',
          'command': 'cat /etc/shadow',
        }),
        blocked,
      );
      expect(modal.operations, isEmpty);
      expect(service.shells, isEmpty);
      expect(service.commands, isEmpty);
    },
  );

  test('MCP file commands apply the read guard before I/O, preserving project access', () async {
    final service = _EchoSshSessionService();
    final modal = _FakeSecurityModalService();
    final c = _container(service: service, modal: modal);
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final id = (await b.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    )).sessionId;
    final blocked = throwsA(
      _bridgeException('command_blocked')
          .having((e) => e.detail, 'reason', 'system_credential_read'),
    );
    for (final action in ['read', 'sha256']) {
      await expectLater(
        b.manageFile(_clientName, {
          'sessionId': id.value,
          'action': action,
          'path': '/home/test/.ssh/id_rsa',
        }),
        blocked,
      );
    }
    await expectLater(
      b.downloadSftp(
        clientName: _clientName,
        sessionId: id,
        remotePath: '/etc/../etc/shadow',
      ),
      blocked,
    );
    await expectLater(
      b.downloadSftp(
        clientName: _clientName,
        sessionId: id,
        remotePath: '/home/test/.aws',
        itemKind: TransferItemKind.directory,
      ),
      blocked,
    );
    await expectLater(
      b.uploadSftp(
        clientName: _clientName,
        sessionId: id,
        localPath: '/Users/fixture/.ssh/id_fake',
        remotePath: '/stage',
      ),
      blocked,
    );
    expect(modal.operations, isEmpty);
    expect(modal.uploadCallCount, 0);
    for (final path in [
      '/srv/app/keys/app.pem',
      '/home/test/.ssh/id_rsa.pub',
    ]) {
      final read = await b.manageFile(_clientName, {
        'sessionId': id.value,
        'action': 'read',
        'path': path,
      });
      expect(read['text'], 'abc');
    }
    expect(modal.operations, [
      AgentOperation.fileRead,
      AgentOperation.fileRead,
    ]);
  });

  test('file preview, confirmation and checked replacement', () async {
    final service = _EchoSshSessionService();
    final modal = _FakeSecurityModalService();
    final c = _container(service: service, modal: modal);
    addTearDown(c.dispose);
    final b = await _bridge(c);
    final id = (await b.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    )).sessionId;
    final args = {'sessionId': id.value, 'path': '/stage'};
    expect(
      (await b.manageFile(_clientName, {...args, 'action': 'read'}))['text'],
      'abc',
    );
    final move = {
      ...args,
      'action': 'rename',
      'destination': '/final',
      'atomic': true,
    };
    await expectLater(
      b.manageFile(_clientName, {...move, 'sha256': 'b' * 64}),
      throwsA(_bridgeException('checksum_mismatch')),
    );
    modal.operationDecision = AgentAccessDecision.deny;
    await expectLater(
      b.manageFile(_clientName, {...move, 'sha256': 'a' * 64}),
      throwsA(_bridgeException('operation_denied')),
    );
    expect(service.sftp.renames, isEmpty);
    modal.operationDecision = AgentAccessDecision.allow;
    await b.manageFile(_clientName, {...move, 'sha256': 'a' * 64});
    expect(service.sftp.renames, ['/final']);
  });
}
