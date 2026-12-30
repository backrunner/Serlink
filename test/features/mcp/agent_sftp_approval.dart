part of 'agent_session_bridge_test.dart';

class _SftpModel extends _DecisionModel implements SftpDecisionModel {
  final operations = <Map<String, Object>>[];
  final results = <CommandDecision>[];

  @override
  Future<CommandDecision> assessSftp({
    required Map<String, Object> operation,
    required String model,
    required String apiKey,
    required CommandDecisionConnection connection,
  }) async {
    operations.add(operation);
    if (!started.isCompleted) started.complete();
    if (failure != null) throw failure!;
    if (pending != null) return pending!.future;
    return results.isEmpty ? decision : results.removeAt(0);
  }
}

void _sftpApprovalTests() {
  late _SftpModel model;
  late CommandDecisionGuard guard;
  late _FakeSecurityModalService modal;
  late _EchoSshSessionService service;
  late ProviderContainer container;
  late McpSftpApproval policy;
  late AgentSessionBridge bridge;
  late AgentSessionHandle handle;
  late Directory directory;
  late File local;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('serlink-sftp-policy-');
    addTearDown(() => directory.delete(recursive: true));
    local = await File('${directory.path}/one').writeAsString('private');
    model = _SftpModel();
    guard = CommandDecisionGuard(secrets: InMemorySecretStore(), model: model);
    await guard.saveSettings(enabled: false, model: 'test', apiKey: 'test-key');
    modal = _FakeSecurityModalService()
      ..uploadDecision = AgentAccessDecision.deny
      ..operationDecision = AgentAccessDecision.deny;
    service = _EchoSshSessionService();
    container = _container(
      service: service,
      modal: modal,
      decisionGuard: guard,
      bypass: false,
      downloadDirectory: () async => directory,
    );
    addTearDown(container.dispose);
    policy = container.read(mcpSftpApprovalProvider);
    bridge = await _bridge(container);
    handle = await bridge.openSession(
      clientName: _clientName,
      hostId: _host.id,
      kind: AgentSessionKind.sftp,
    );
  });

  Future<void> review() async => policy.save(
    McpSftpApprovalMode.model,
    consentedModel: await guard.readSettings(),
  );
  Future<Map<String, Object?>> rename() => bridge.manageFile(_clientName, {
    'sessionId': handle.sessionId.value,
    'action': 'rename',
    'path': '/srv/build',
    'destination': '/srv/package',
    'atomic': true,
    'sha256': 'a' * 64,
  });
  Future<Map<String, Object?>> upload() => bridge.uploadSftp(
    clientName: _clientName,
    sessionId: handle.sessionId,
    localPath: local.path,
    remotePath: '/srv/package',
  );

  test(
    'standard, bypass and model are independent from terminal permissions',
    () async {
      await expectLater(
        rename(),
        throwsA(_bridgeException('operation_denied')),
      );
      await expectLater(upload(), throwsA(_bridgeException('upload_denied')));
      await policy.save(McpSftpApprovalMode.bypass);
      expect(
        (await McpSftpApproval(
          container.read(secretStoreProvider),
        ).read()).mode,
        McpSftpApprovalMode.bypass,
      );
      await rename();
      final task = await upload();
      final status = await bridge.waitTransfer(
        _clientName,
        handle.sessionId,
        TransferTaskId(task['taskId'] as String),
        2000,
      );
      expect(status['state'], 'completed');
      expect(service.sftp.renames, ['/srv/package']);
      expect(utf8.decode(service.sftp.uploads.single.bytes), 'private');
      expect(modal.operations, [AgentOperation.fileRename]);
      expect(modal.uploadCallCount, 1);
      expect(model.operations, isEmpty);
      final terminal = await _openSession(bridge);
      await expectLater(
        bridge.exec(
          clientName: _clientName,
          sessionId: terminal.sessionId,
          command: 'pwd',
        ),
        throwsA(_bridgeException('command_denied')),
      );
      await review();
      await rename();
      expect(model.operations.single, {
        'action': 'rename',
        'remotePath': '/srv/build',
        'destination': '/srv/package',
        'atomic': true,
        'verifyChecksum': true,
      });
      expect(model.commands, isEmpty);
      expect(modal.operations, hasLength(1));
    },
  );

  test(
    'model sees only operation metadata and checks every SFTP route',
    () async {
      await review();
      final session = handle.sessionId;
      await bridge.listSftp(
        clientName: _clientName,
        sessionId: session,
        path: '/srv',
      );
      for (final action in ['read', 'sha256']) {
        await bridge.manageFile(_clientName, {
          'sessionId': session.value,
          'action': action,
          'path': '/srv/a',
        });
      }
      model.decision = CommandDecision.dangerous;
      for (final action in ['write', 'mkdir', 'chmod', 'delete', 'rmdir']) {
        await expectLater(
          bridge.manageFile(_clientName, {
            'sessionId': session.value,
            'action': action,
            'path': '/srv/a',
            if (action == 'write') 'text': 'private',
            if (action == 'chmod') 'mode': '777',
          }),
          throwsA(_bridgeException('sftp_model_blocked')),
        );
      }
      await expectLater(
        bridge.downloadSftp(
          clientName: _clientName,
          sessionId: session,
          remotePath: '/srv/a',
        ),
        throwsA(_bridgeException('sftp_model_blocked')),
      );
      await expectLater(
        bridge.uploadSftp(
          clientName: _clientName,
          sessionId: session,
          localPath: directory.path,
          remotePath: '/srv/tree',
          itemKind: TransferItemKind.directory,
        ),
        throwsA(_bridgeException('sftp_model_blocked')),
      );
      expect(model.operations.map((op) => op['action']), [
        'list',
        'read',
        'sha256',
        'write',
        'mkdir',
        'chmod',
        'delete',
        'rmdir',
        'download',
        'upload',
      ]);
      expect(model.operations[3]['sizeBytes'], 7);
      expect(model.operations[5]['mode'], '777');
      expect(model.operations.last['entries'], ['one']);
      expect(
        model.operations.last['localPath'],
        await directory.resolveSymbolicLinks(),
      );
      final sent = jsonEncode(model.operations);
      for (final value in [
        '"private"',
        'test-key',
        session.value,
        _host.hostname,
        _host.displayName,
      ]) {
        expect(sent, isNot(contains(value)));
      }
      expect(modal.uploadCallCount, 0);
      expect(modal.operations, isEmpty);
      expect(bridge.listTransfers(_clientName, session), isEmpty);
    },
  );

  test(
    'batch stops at uncertain item and a retry gets its own review',
    () async {
      await review();
      model.results.addAll([CommandDecision.safe, CommandDecision.uncertain]);
      service.sftp.uploadGate = Completer<void>();
      final batch = await McpRequestContext().run(
        () => bridge.transferBatch(_clientName, {
          'sessionId': handle.sessionId.value,
          'direction': 'upload',
          'items': [
            for (var i = 0; i < 3; i++)
              {'localPath': local.path, 'remotePath': '/srv/$i'},
          ],
        }),
      );
      expect(batch['stoppedAt'], 1);
      expect(batch['error'], 'sftp_model_uncertain');
      expect(batch['retryable'], isFalse);
      final task = TransferTaskId(
        (batch['queued'] as List).single['taskId'] as String,
      );
      final cancel = bridge.cancelTransfer(
        clientName: _clientName,
        sessionId: handle.sessionId,
        taskId: task,
      );
      service.sftp.uploadGate!.complete();
      await cancel;
      model.failure = StateError('sensitive');
      await expectLater(
        bridge.controlTransfer(_clientName, handle.sessionId, task, 'retry'),
        throwsA(_bridgeException('sftp_model_unavailable')),
      );
      expect(model.operations.map((op) => op['remotePath']), [
        '/srv/0',
        '/srv/1',
        '/srv/0',
      ]);
      expect(modal.uploadCallCount, 0);
    },
  );

  test(
    'consent follows the model and is independent of terminal consent',
    () async {
      await review();
      await guard.saveSettings(
        enabled: true,
        model: 'test',
        dataSharingConsent: true,
      );
      await rename();
      await guard.saveSettings(
        enabled: false,
        model: 'test',
        dataSharingConsent: false,
      );
      await rename();
      await guard.saveSettings(
        enabled: false,
        model: 'test',
        apiKey: 'other-account',
      );
      await expectLater(
        rename(),
        throwsA(_bridgeException('sftp_model_required')),
      );
      await review();
      await guard.saveSettings(enabled: false, model: 'changed');
      await expectLater(
        rename(),
        throwsA(_bridgeException('sftp_model_required')),
      );
      await review();
      await guard.saveSettings(
        enabled: false,
        model: 'changed',
        connection: const CommandDecisionConnection(
          provider: CommandDecisionProvider.local,
          endpoint: 'http://localhost:1234',
        ),
      );
      await expectLater(
        rename(),
        throwsA(_bridgeException('sftp_model_required')),
      );
      expect(model.operations, hasLength(2));
      expect(service.sftp.renames, hasLength(2));
    },
  );

  for (final change in ['policy', 'model', 'grant', 'cancel']) {
    test('$change while reviewing invalidates a safe answer', () async {
      await review();
      model.pending = Completer<CommandDecision>();
      final context = McpRequestContext();
      final checked = expectLater(
        context.run(upload),
        throwsA(switch (change) {
          'cancel' => isA<McpApprovalException>(),
          'grant' => _bridgeException('authorization_required'),
          _ => _bridgeException('sftp_approval_changed'),
        }),
      );
      await model.started.future;
      switch (change) {
        case 'policy':
          await policy.save(McpSftpApprovalMode.bypass);
          await review();
        case 'model':
          await guard.saveSettings(enabled: false, model: 'changed');
        case 'grant':
          await bridge.revokeGrant(handle.grantId);
        case 'cancel':
          context.cancel();
      }
      model.pending!.complete(CommandDecision.safe);
      await checked;
      expect(service.sftp.uploads, isEmpty);
      expect(
        container.read(transferQueueControllerProvider).state.tasks,
        isEmpty,
      );
    });
  }

  test(
    'local blocks run before sharing, corrupt settings cannot enable bypass',
    () async {
      for (final mode in McpSftpApprovalMode.values) {
        await policy.save(mode, consentedModel: await guard.readSettings());
        await expectLater(
          bridge.manageFile(_clientName, {
            'sessionId': handle.sessionId.value,
            'action': 'read',
            'path': '/etc/shadow',
          }),
          throwsA(_bridgeException('command_blocked')),
        );
      }
      await container
          .read(secretStoreProvider)
          .write(McpSftpApproval.storageKey, utf8.encode('{"mode":"bypass"}'));
      await expectLater(
        rename(),
        throwsA(_bridgeException('sftp_approval_unavailable')),
      );
      expect(modal.operations, isEmpty);
      expect(model.operations, isEmpty);
      expect(service.sftp.renames, isEmpty);
    },
  );
}
