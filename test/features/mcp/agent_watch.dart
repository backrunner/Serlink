part of 'agent_session_bridge_test.dart';

void _watchTests() {
  test('remembered client consent cannot bypass an earlier takeover', () async {
    var available = true;
    final container = _container(
      service: _EchoSshSessionService(),
      modal: _FakeSecurityModalService(),
      hostAvailable: (host) async => available,
    );
    addTearDown(container.dispose);
    final bridge = await _bridge(container);
    final handle = await _openSession(bridge);
    await bridge.closeSession(handle.sessionId, keepConnection: true);
    available = false;
    await expectLater(
      _openSession(bridge),
      throwsA(_bridgeException('authorization_required')),
    );
    await expectLater(
      bridge.attachSession(
        clientName: _clientName,
        sessionId: handle.sessionId,
      ),
      throwsA(_bridgeException('authorization_required')),
    );
    expect(bridge.sessions, isEmpty);
  });

  test(
    'phone takeover fences late jobs and new opens on the selected host',
    () async {
      final service = _EchoSshSessionService()
        ..commandOpenGate = Completer<void>();
      final container = _container(
        service: service,
        modal: _FakeSecurityModalService(),
      );
      addTearDown(container.dispose);
      final bridge = await _bridge(container);
      final handle = await _openSession(bridge);
      final job = bridge.startCommand(
        clientName: _clientName,
        sessionId: handle.sessionId,
        command: 'echo no',
        wait: Duration.zero,
      );
      final rejected = expectLater(job, throwsA(isA<McpBridgeException>()));
      while (service.commands.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 2));
      }
      bridge.pauseHost(handle.hostId);
      expect(bridge.sessions, isEmpty);
      await expectLater(
        bridge.openSession(clientName: _clientName, hostId: handle.hostId),
        throwsA(_bridgeException('authorization_required')),
      );
      bridge.resumeHost(handle.hostId);
      service.commandOpenGate!.complete();
      await rejected;
      expect(service.commands.single.bytes, isEmpty);
      expect(service.commands.single.closed, isTrue);
      expect((await _openSession(bridge)).hostId, handle.hostId);
    },
  );

  test(
    'an open cancelled during its final await never attaches a session',
    () async {
      final request = McpRequestContext();
      final container = _container(
        service: _EchoSshSessionService(),
        modal: _FakeSecurityModalService(),
        logger: _OnOpenLog(request),
      );
      addTearDown(container.dispose);
      final bridge = await _bridge(container);
      await expectLater(
        request.run(() => _openSession(bridge)),
        throwsA(
          isA<McpApprovalException>().having(
            (e) => e.code,
            'code',
            'request_cancelled',
          ),
        ),
      );
      expect(bridge.sessions, isEmpty);
    },
  );

  test(
    'restored pause preflights every batch target before any submission',
    () async {
      final paused = HostSummary(
        id: HostId('paused'),
        displayName: 'Paused',
        hostname: 'paused.invalid',
        username: 'ops',
        port: 22,
        authKinds: const {HostAuthKind.password},
        tags: const {},
        trustState: HostTrustState.trusted,
        createdAt: DateTime.utc(2026),
      );
      final service = _EchoSshSessionService();
      final container = _container(
        service: service,
        modal: _FakeSecurityModalService(),
        inventory: [_host, paused],
        hostAvailable: (host) async => host != paused.id,
      );
      addTearDown(container.dispose);
      final bridge = await _bridge(container);
      for (final preview in [true, false]) {
        await expectLater(
          bridge.batchExec(_clientName, {
            'hostIds': [_host.id.value, paused.id.value],
            'command': 'true',
            'preview': preview,
          }),
          throwsA(_bridgeException('authorization_required')),
        );
      }
      expect(bridge.sessions, isEmpty);
      expect(service.commands, isEmpty);
    },
  );

  test(
    'takeover cancels a batch but leaves the owner able to clean it up',
    () async {
      final service = _EchoSshSessionService();
      final container = _container(
        service: service,
        modal: _FakeSecurityModalService(),
      );
      addTearDown(container.dispose);
      final bridge = await _bridge(container);
      final handle = await _openSession(bridge);
      final run = await bridge.batchExec(_clientName, {
        'sessionIds': [handle.sessionId.value],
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
      expect(service.commands.single.inputClosed, isTrue);
      bridge.pauseHost(handle.hostId);
      await service.commands.single.finish(130);
      final key = {'batchId': run['batchId']};
      final status = await bridge.batchControl(_clientName, {
        ...key,
        'action': 'status',
        'waitMs': 3000,
      }) as Map;
      expect(status['dispatchFinished'], isTrue);
      expect(status['stopped'], isTrue);
      await expectLater(
        bridge.batchControl('other', {...key, 'action': 'release'}),
        throwsA(_bridgeException('batch_not_found')),
      );
      bridge.resumeHost(handle.hostId);
      await expectLater(
        bridge.batchControl(_clientName, {
          ...key,
          'action': 'status',
          'includeOutput': true,
        }),
        throwsA(_bridgeException('authorization_required')),
      );
      expect(
        await bridge.batchControl(_clientName, {...key, 'action': 'release'}),
        {'released': true},
      );
      expect(
        await bridge.batchControl(_clientName, {'action': 'list'}),
        isEmpty,
      );
      expect(service.commands, hasLength(1));
    },
  );

  for (final changed in [false, true]) {
    test(
      'a phone approval is valid for one command on the same transport, changed=$changed',
      () async {
        final service = _VisibleSession()..commandOpenGate = Completer<void>();
        final store = InMemorySecretStore();
        final ledger = WatchLedger(store);
        await ledger.bind('fixture');
        final engine = WatchEngine(
          connect: (scope, _, _) async => null,
          ledger: ledger,
          guard: CommandDecisionGuard(
            secrets: store,
            model: ProviderCommandDecisionModel(),
          ),
          planner: CodexWatchPlanner(),
          changed: ({alert = false, reset = false}) {},
          canEnroll: () => true,
          pauseMcp: (_) {},
          resumeMcp: (_) {},
        );
        addTearDown(engine.dispose);
        final target = service.live.hostKey;
        await engine.arm(
          WatchPlan(
            host: _metadataHost,
            pin: KnownHostRecord(
              hostId: target.hostId,
              hostname: target.hostname,
              port: target.port,
              fingerprint: target.fingerprint,
              algorithm: target.algorithm,
              createdAt: DateTime.utc(2026),
              updatedAt: DateTime.utc(2026),
            ),
            mode: WatchMode.approvals,
            minutes: 15,
          ),
        );
        final modal = _WatchModal(engine);
        final container = _container(
          service: service,
          modal: modal,
          bypass: false,
          secrets: store,
        );
        addTearDown(container.dispose);
        final bridge = await _bridge(container);
        final handle = await _openSession(bridge);
        Future<Object> start() => McpRequestContext().run(
          () => bridge.startCommand(
            clientName: _clientName,
            sessionId: handle.sessionId,
            command: 'echo confirmed',
            cwd: '/tmp',
            wait: Duration.zero,
          ),
        );
        final first = start();
        final rejected = changed
            ? expectLater(first, throwsA(isA<McpApprovalException>()))
            : null;
        await modal.commandStarted.future.timeout(const Duration(seconds: 3));
        final review = watchJson(engine.snapshot()['review']);
        expect(review['user'], _host.username);
        expect(review['client'], _clientName);
        expect(review['command'], 'echo confirmed');
        expect(review['isolated'], isTrue);
        expect(review['cwd'], '/tmp');
        expect(service.commands, isEmpty);
        engine.handle(WatchAction.allow, review);
        final startWait = Stopwatch()..start();
        while (service.commands.isEmpty &&
            startWait.elapsed < const Duration(seconds: 3)) {
          await Future<void>.delayed(const Duration(milliseconds: 2));
        }
        expect(service.commands.single.bytes, isEmpty);
        if (changed) service.live = _VisibleSession.peer();
        service.commandOpenGate!.complete();
        if (changed) {
          await rejected;
          expect(service.commands.single.closed, isTrue);
          expect(service.commands.single.bytes, isEmpty);
          return;
        }
        await first;
        expect(utf8.decode(service.commands.single.bytes), 'echo confirmed\n');
        await service.commands.single.finish(0);
        modal.commandStarted = Completer<void>();
        final second = expectLater(
          start(),
          throwsA(_bridgeException('command_denied')),
        );
        await modal.commandStarted.future.timeout(const Duration(seconds: 3));
        final current = watchJson(engine.snapshot()['review']);
        expect(current['id'], isNot(review['id']));
        expect(
          () => engine.handle(WatchAction.allow, review),
          throwsA(isA<WatchException>()),
        );
        engine.handle(WatchAction.deny, current);
        await second;
        expect(service.commands, hasLength(1));
      },
    );
  }
}

class _OnOpenLog extends OfflineDiagnosticLogger {
  _OnOpenLog(this.request);
  final McpRequestContext request;

  @override
  Future<void> record(
    String event, {
    DiagnosticLogLevel level = DiagnosticLogLevel.info,
    Map<String, Object?> details = const {},
  }) async {
    if (event == 'mcp.session.open.success') request.cancel();
  }
}

class _VisibleSession extends _EchoSshSessionService
    implements SshSessionPeerService {
  static SshSessionPeer peer() => SshSessionPeer(
    HostKeyPrompt(
      hostId: _host.id,
      hostname: _host.hostname,
      port: _host.port,
      algorithm: 'ssh-ed25519',
      fingerprint: 'SHA256:fixture',
    ),
    _host.username,
  );
  SshSessionPeer live = peer();
  @override
  SshSessionPeer peerFor(SessionId sessionId) => live;
}

class _WatchModal extends _FakeSecurityModalService {
  _WatchModal(this.engine);
  final WatchEngine engine;
  @override
  Future<AgentCommandDecision> confirmAgentCommand(
    AgentCommandPrompt prompt,
  ) async {
    final review = engine.mirrorCommand(prompt, const Duration(seconds: 10));
    commandStarted.complete();
    if (review == null) return AgentCommandDecision.deny;
    return await review.answer
        ? AgentCommandDecision.allowOnce
        : AgentCommandDecision.deny;
  }
}
