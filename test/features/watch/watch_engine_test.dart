import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/features/hosts/domain/host.dart';
import 'package:serlink/features/mcp/application/command_decision_guard.dart';
import 'package:serlink/features/mcp/application/mcp_request_context.dart';
import 'package:serlink/features/mcp/domain/command_decision.dart';
import 'package:serlink/features/security/application/security_modal_service.dart';
import 'package:serlink/features/snippets/domain/snippet.dart';
import 'package:serlink/features/ssh/application/known_host_repository.dart';
import 'package:serlink/features/ssh/application/ssh_session_service.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/features/watch/application/watch_controller.dart';
import 'package:serlink/features/watch/application/watch_engine.dart';
import 'package:serlink/features/watch/application/watch_terminal.dart';
import 'package:serlink/features/watch/application/watch_tunnel.dart';
import 'package:serlink/features/watch/data/watch_connection.dart';
import 'package:serlink/features/watch/data/watch_ledger.dart';
import 'package:serlink/features/watch/data/watch_planner.dart';
import 'package:serlink/features/watch/domain/watch_plan.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/platform_capabilities.dart';

import '../../app/vault_reset_fixture.dart';
import 'watch_fixtures.dart';
import 'watch_live_fixtures.dart';
import 'watch_screen_fixture.dart';

final _at = DateTime.utc(2026, 1, 1);
final _host = HostConfig(
  id: HostId('alpha'),
  displayName: 'Alpha',
  hostname: 'host.invalid',
  username: 'alice',
  port: 22,
  authKinds: {HostAuthKind.privateKey},
  tags: {},
  trustState: HostTrustState.trusted,
  identityIds: [],
  startupCommands: ['echo forbidden'],
  jumpHostIds: [],
  createdAt: _at,
  updatedAt: _at,
);
final _pin = KnownHostRecord(
  hostId: _host.id,
  hostname: _host.hostname,
  port: 22,
  algorithm: 'ssh-ed25519',
  fingerprint: 'SHA256:test',
  createdAt: _at,
  updatedAt: _at,
);
CommandSnippet _snippet(String command, {bool confirm = false}) =>
    CommandSnippet(
      id: SnippetId(command),
      name: command,
      command: command,
      tags: {},
      confirmBeforeRun: confirm,
      createdAt: _at,
      updatedAt: _at,
    );

WatchPlan _scope({
  WatchMode mode = WatchMode.onDemand,
  bool repair = false,
  bool auto = false,
  bool takeover = true,
  bool model = true,
  bool triage = false,
  bool share = false,
  int minutes = 60,
}) => WatchPlan(
  host: _host,
  pin: _pin,
  mode: mode,
  minutes: minutes,
  interval: 5,
  check: repair ? _snippet('check-health') : null,
  repair: repair ? _snippet('restore-worker') : null,
  automaticRepair: auto,
  takeover: takeover && mode != WatchMode.approvals,
  mirror: true,
  codex: model && mode != WatchMode.approvals ? '/test/codex' : null,
  triage: triage,
  shareOutput: share,
);

class _Process implements SshCommandProcess {
  _Process(this.exitCode, this.owner);
  final _Transport owner;
  @override
  final int? exitCode;
  @override
  String? get exitSignal => null;
  @override
  Stream<List<int>> get stdout => Stream.value(utf8.encode(owner.stdout));
  @override
  Stream<List<int>> get stderr => const Stream.empty();
  @override
  Future<void> get done => owner.done?.future ?? Future.value();
  @override
  Future<void> closeInput() async {}
  @override
  Future<void> interrupt() async {
    owner.interrupted++;
  }

  @override
  Future<void> write(List<int> bytes) async {
    owner.writes.add(utf8.decode(bytes));
  }

  @override
  Future<void> close() async {
    owner.closed++;
  }
}

class _Shell implements SshShellSession {
  final closed = Completer<void>();
  @override
  Future<void> get done => closed.future;
  @override
  Stream<List<int>> get stdout => const Stream.empty();
  @override
  Stream<List<int>> get stderr => const Stream.empty();
  @override
  Future<void> close() async => closed.complete();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Ledger extends WatchLedger {
  _Ledger(super.secrets);
  Completer<void>? pending;
  @override
  Future<void> record(WatchReceipt item) {
    final gate = pending;
    if (gate == null) return super.record(item);
    return gate.future.then((_) => super.record(item));
  }
}

class _Transport implements SshManagedConnection {
  final shell = _Shell();
  final writes = <String>[];
  String stdout = 'private text\n';
  var opened = 0, closed = 0, interrupted = 0;
  final exits = <int?>[];
  Completer<void>? opening, done;
  @override
  Future<SshCommandProcess> openCommand() async {
    opened++;
    await opening?.future;
    return _Process(exits.isEmpty ? 0 : exits.removeAt(0), this);
  }

  @override
  Future<SshShellSession> openTerminal() async => shell;
  @override
  Future<bool> probe() async => true;
  @override
  Future<void> close() async {}
}

class _Lease implements WatchConnection {
  final ssh = _Transport();
  bool closed = false;
  @override
  String get username => 'observer';
  @override
  Set<VaultRecordId> get dependencies => {VaultRecordId('host:alpha')};
  @override
  Future<SshManagedConnection> acquire(void Function() validate) async {
    validate();
    return ssh;
  }

  @override
  void close() {
    closed = true;
  }
}

class _Planner implements WatchPlanner {
  int calls = 0;
  WatchProposal proposal = const WatchProposal(
    'Look at disk pressure',
    'df -h',
  );
  WatchJson? evidence;
  @override
  Future<WatchProposal> propose(
    String executable,
    String task,
    WatchJson evidence,
  ) async {
    calls++;
    this.evidence = evidence;
    return proposal;
  }

  @override
  void cancel() {}
}

class _Model implements CommandDecisionModel {
  CommandDecision decision = CommandDecision.safe;
  @override
  Future<CommandDecision> assess({
    required String command,
    required String model,
    required String apiKey,
    CommandDecisionConnection connection = const CommandDecisionConnection(),
  }) async => decision;
}

Future<void> _turn() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late WatchEngine engine;
  late _Lease lease;
  late _Ledger ledger;
  late _Transport ssh;
  late DateTime now;
  late _Planner planner;
  late _Model model;
  late InMemorySecretStore store;
  late bool unlocked;
  late bool pauseStorageUnavailable;
  late Set<HostId> paused;
  late List<String> reminders;
  void activate() => engine.handle(WatchAction.activate, {'minutes': 15});
  void inspect() => engine.handle(WatchAction.inspect, {});
  void assign() => engine.handle(WatchAction.assign, {'task': '检查磁盘空间'});
  void answer(bool allow) {
    final review = watchJson(engine.snapshot()['review']);
    engine.handle(allow ? WatchAction.allow : WatchAction.deny, {
      'id': review['id'],
      'digest': review['digest'],
    });
  }

  setUp(() async {
    now = _at;
    unlocked = true;
    pauseStorageUnavailable = false;
    lease = _Lease();
    ssh = lease.ssh;
    planner = _Planner();
    paused = {};
    reminders = [];
    store = InMemorySecretStore();
    model = _Model();
    ledger = _Ledger(store);
    await ledger.bind('room');
    engine = WatchEngine(
      ledger: ledger,
      guard: CommandDecisionGuard(secrets: store, model: model),
      planner: planner,
      remind: reminders.add,
      changed: ({alert = false, reset = false}) {},
      persistPause: (host, pause) async {
        if (pauseStorageUnavailable) throw const WatchException('pauses');
      },
      pauseMcp: paused.add,
      resumeMcp: paused.remove,
      clock: () => now,
      canEnroll: () => unlocked,
      connect: (plan, check, cancel) async {
        check();
        return plan.approvalsOnly ? null : lease;
      },
    );
    addTearDown(engine.dispose);
  });
  for (final origin in ['local', 'remote']) {
    test('$origin reset revokes a retained watch before quarantine', () async {
      final database = SerlinkDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final recovery = await temporaryDatabaseRecovery();
      final started = Completer<void>();
      final resume = Completer<void>();
      final watch = WatchController(
        side: WatchSide.mac,
        platform: TestWatchDevice(),
        planner: planner,
        secrets: store,
        guard: CommandDecisionGuard(secrets: store, model: model),
        pauseMcp: paused.add,
        resumeMcp: paused.remove,
        connect: (_, _, _) async => lease,
      );
      addTearDown(watch.dispose);
      final container = ProviderContainer(
        overrides: [
          serlinkDatabaseProvider.overrideWithValue(database),
          secretStoreProvider.overrideWithValue(store),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(
              operatingSystem: 'macos',
              targetPlatform: TargetPlatform.macOS,
            ),
          ),
          cloudKitAvailabilityCheckProvider.overrideWithValue(
            () async => false,
          ),
          watchControllerProvider.overrideWithValue(watch),
          databaseRecoveryServiceProvider.overrideWith((_) async {
            started.complete();
            await resume.future;
            return recovery;
          }),
        ],
      );
      addTearDown(container.dispose);
      await container.read(vaultSessionControllerProvider.future);
      final session = container.read(vaultSessionControllerProvider.notifier);
      await session.initialize(passphrase: 'passphrase');
      container
          .read(watchControllerProvider)
          .vault(partition: 'test', unlocked: true);
      expect(await watch.mcpAllowed(_host.id), isTrue);
      final executor = watch.engine!;
      await executor.ledger.bind('test');
      await executor.arm(_scope());
      executor.handle(WatchAction.activate, {'minutes': 15});
      expect(executor.armed, isTrue);
      final pending = origin == 'remote'
          ? session.applyRemoteReset()
          : session.resetVault().then((error) => expect(error, isNull));
      try {
        await started.future.timeout(const Duration(seconds: 5));
        expect(
          () => executor.handle(WatchAction.inspect, {}),
          throwsA(isA<WatchException>()),
        );
        expect(lease.closed, isTrue);
        expect(await watch.mcpAllowed(_host.id), isFalse);
        await expectLater(
          executor.arm(_scope()),
          throwsA(isA<WatchException>()),
        );
      } finally {
        resume.complete();
        await pending;
      }
      expect(ssh.writes, isEmpty);
      expect(executor.armed, isFalse);
      expect(session.service.state, VaultState.uninitialized);
    });
  }

  test(
    'activation is short, cannot be extended and survives ordinary vault lock',
    () async {
      await engine.arm(_scope());
      unlocked = false;
      engine.vaultLocked();
      expect(inspect, throwsA(isA<WatchException>()));
      activate();
      expect(activate, throwsA(isA<WatchException>()));
      inspect();
      await _turn();
      expect(ssh.writes, ['uptime && df -Pk /\n']);
      now = now.add(const Duration(minutes: 15));
      expect(inspect, throwsA(isA<WatchException>()));
      engine.tick();
      expect(engine.snapshot()['phase'], 'standby');
      expect(engine.snapshot()['output'], isNull);
      activate();
      now = now.add(const Duration(hours: 1));
      engine.tick();
      expect(lease.closed, isTrue);
      expect(engine.armed, isFalse);
      expect(activate, throwsA(isA<WatchException>()));
    },
  );

  for (final action in ['stop', 'takeover', 'changed', 'guard', 'expiry']) {
    test('no late SSH write after $action while channel opens', () async {
      ssh.opening = Completer<void>();
      await engine.arm(_scope());
      activate();
      inspect();
      await _turn();
      expect(ssh.opened, 1);
      switch (action) {
        case 'stop':
          engine.handle(WatchAction.stop, {});
        case 'takeover':
          engine.handle(WatchAction.takeover, {});
        case 'changed':
          engine.recordsChanged({VaultRecordId('host:alpha')});
        case 'guard':
          await engine.guard.saveSettings(enabled: false, model: 'jev-1.13.0');
        case 'expiry':
          now = now.add(const Duration(hours: 1));
      }
      ssh.opening!.complete();
      await _turn();
      expect(ssh.writes, isEmpty);
      expect(ssh.closed, 1);
    });
  }

  test(
    'guard rejection and blocked proposals cannot be overridden on phone',
    () async {
      await engine.guard.saveSettings(
        enabled: true,
        model: 'clef',
        dataSharingConsent: true,
        connection: const CommandDecisionConnection(
          provider: CommandDecisionProvider.local,
          endpoint: 'http://localhost',
        ),
      );
      model.decision = CommandDecision.dangerous;
      await engine.arm(_scope());
      activate();
      inspect();
      await _turn();
      expect(engine.snapshot()['error'], 'blocked');
      planner.proposal = const WatchProposal('unsafe', 'rm -rf /');
      assign();
      await _turn();
      expect(engine.snapshot()['review'], isNull);
      expect(engine.snapshot()['error'], 'blocked');
      expect(ssh.opened, 0);
    },
  );

  test(
    'an unseen proposal expires once and leaves a private decision receipt',
    () async {
      await engine.arm(_scope());
      activate();
      assign();
      await _turn();
      final pending = watchJson(engine.snapshot()['review']);
      now = now.add(const Duration(minutes: 2, seconds: 29));
      engine.tick();
      expect(reminders, isEmpty);
      now = now.add(const Duration(seconds: 1));
      engine.tick();
      engine.tick();
      expect(reminders, [pending['id']]);
      now = now.add(const Duration(seconds: 30));
      engine.tick();
      await _turn();
      await ledger.settled;
      expect(engine.snapshot()['review'], isNull);
      expect(ssh.writes, isEmpty);
      expect(engine.snapshot()['error'], 'expired');
      final receipts = ledger.rows.where((e) => e.isApproval);
      expect(receipts.single.run, WatchRun.proposal);
      expect(receipts.single.outcome, WatchOutcome.expired);
      expect(
        ledger.rows.where((r) => r.outcome == WatchOutcome.declined),
        isEmpty,
      );
      expect(
        () => engine.handle(WatchAction.allow, pending),
        throwsA(isA<WatchException>()),
      );
      expect(jsonEncode(receipts.single), isNot(contains(pending['command'])));
      expect(ssh.writes, isEmpty);
    },
  );

  test('routine checks preserve the eight newest approval results within a bounded ledger', () async {
    final at = now.millisecondsSinceEpoch;
    for (var n = 0; n < 12; n++) {
      await ledger.record(
        WatchReceipt('a$n', at + n, WatchRun.mcp, WatchOutcome.expired, null),
      );
    }
    for (var n = 0; n < 55; n++) {
      await ledger.record(
        WatchReceipt(
          'check$n',
          at + 30 + n,
          WatchRun.check,
          WatchOutcome.ok,
          0,
        ),
      );
    }
    final restored = WatchLedger(store);
    await restored.bind('room');
    expect(restored.rows, hasLength(24));
    expect(restored.rows.first.id, 'check54');
    expect(restored.rows.where((row) => row.isApproval).map((r) => r.id), [
      'a11',
      'a10',
      'a9',
      'a8',
      'a7',
      'a6',
      'a5',
      'a4',
    ]);
    await restored.bind(null, erase: true);
    await restored.bind('room');
    expect(restored.rows, isEmpty);
  });

  test('one proposal is bound to exact command, rejects stale replies, no output sharing by default', () async {
    await engine.arm(_scope());
    activate();
    inspect();
    await _turn();
    assign();
    await _turn();
    expect(planner.evidence!.containsKey('excerpt'), isFalse);
    final review = watchJson(engine.snapshot()['review']);
    expect(review['command'], 'df -h');
    expect(
      () => engine.handle(WatchAction.allow, {
        'id': review['id'],
        'digest': 'other',
      }),
      throwsA(isA<WatchException>()),
    );
    expect(ssh.writes, hasLength(1));
    answer(true);
    await _turn();
    expect(ssh.writes.last, 'df -h\n');
    expect(
      () => engine.handle(WatchAction.allow, review),
      throwsA(isA<WatchException>()),
    );
    assign();
    await _turn();
    expect(
      () => engine.handle(WatchAction.allow, review),
      throwsA(isA<WatchException>()),
    );
    answer(false);
    await _turn();
    expect(ssh.writes, hasLength(2));
    final history = WatchLedger(store);
    await history.bind('room');
    final text = jsonEncode(history.rows);
    expect(text, contains('declined'));
    for (final private in [
      'df -h',
      'private text',
      'alpha',
      '检查',
      'observer',
    ]) {
      expect(text, isNot(contains(private)));
    }
  });
  for (final repair in [false, true]) {
    test(
      'expired approval cannot write after delayed ${repair ? "recheck" : "channel open"}',
      () async {
        await engine.arm(_scope(repair: repair));
        activate();
        if (repair) {
          ssh.exits.addAll([1, 1, 1]);
          inspect();
          await _turn();
          inspect();
        } else {
          assign();
        }
        await _turn();
        ssh.opening = Completer<void>();
        answer(true);
        await _turn();
        now = now.add(const Duration(minutes: 3));
        ssh.opening!.complete();
        await _turn();
        expect(ssh.writes, repair ? List.filled(3, 'check-health\n') : isEmpty);
        expect(engine.snapshot()['error'], 'stale');
        expect(
          jsonEncode(engine.snapshot()['log']),
          isNot(contains('pending')),
        );
      },
    );
  }
  test('a submitted command can still report after approval expiry', () async {
    ssh.done = Completer<void>();
    await engine.arm(_scope());
    activate();
    assign();
    await _turn();
    answer(true);
    await _turn();
    expect(ssh.writes, hasLength(1));
    now = now.add(const Duration(minutes: 4));
    ssh.done!.complete();
    await _turn();
    expect(engine.snapshot()['exit'], 0);
  });
  for (final standby in [false, true]) {
    test(
      'takeover cannot extend a short activation from standby=$standby',
      () async {
        await engine.arm(_scope());
        if (!standby) activate();
        now = now.add(const Duration(minutes: 14));
        engine.handle(WatchAction.takeover, {});
        void run() => engine.handle(WatchAction.manual, {'command': 'pwd'});
        run();
        await _turn();
        now = now.add(Duration(minutes: standby ? 15 : 1));
        expect(run, throwsA(isA<WatchException>()));
        engine.tick();
        expect(engine.armed, isFalse);
        expect(ssh.writes, ['pwd\n']);
        expect(paused, {_host.id});
      },
    );
  }
  test(
    'pending receipts from a previous process are shown as unknown',
    () async {
      await engine.ledger.record(
        WatchReceipt(
          'unconfirmed',
          10,
          WatchRun.check,
          WatchOutcome.pending,
          null,
        ),
      );
      final history = WatchLedger(store);
      await history.bind('room');
      expect(history.rows.single.outcome, WatchOutcome.unknown);
      expect(ssh.writes, isEmpty);
    },
  );
  test('unknown completion suspends periodic work and never replays', () async {
    ssh.exits.add(null);
    await engine.arm(
      _scope(mode: WatchMode.continuous, repair: true, auto: true),
    );
    await _turn();
    expect(engine.snapshot()['phase'], 'halted');
    expect(engine.snapshot()['error'], 'unknown');
    now = now.add(const Duration(minutes: 11));
    engine.tick();
    await _turn();
    expect(ssh.writes, hasLength(1));
    expect(inspect, throwsA(isA<WatchException>()));
  });

  test('repair only after repeated confirmed failures, fresh recheck and follow-up, once per lease', () async {
    ssh.exits.addAll([1, 1, 1, 0, 0, 1, 1]);
    await engine.arm(
      _scope(mode: WatchMode.continuous, repair: true, auto: true),
    );
    await _turn();
    expect(ssh.writes, ['check-health\n']);
    for (var i = 0; i < 3; i++) {
      now = now.add(const Duration(minutes: 5));
      engine.tick();
      await _turn();
    }
    expect(ssh.writes, [
      'check-health\n',
      'check-health\n',
      'check-health\n',
      'restore-worker\n',
      'check-health\n',
      'check-health\n',
      'check-health\n',
    ]);
    expect(engine.snapshot()['checks'], 6);
    expect(engine.snapshot()['passed'], 1);
  });
  test('delayed approval never repairs a recovered host', () async {
    ssh.exits.addAll([1, 1, 0]);
    await engine.arm(_scope(repair: true));
    activate();
    inspect();
    await _turn();
    inspect();
    await _turn();
    expect(watchJson(engine.snapshot()['review'])['source'], 'repair');
    answer(true);
    await _turn();
    expect(ssh.writes, ['check-health\n', 'check-health\n', 'check-health\n']);
    expect(engine.snapshot()['error'], isNull);
  });

  test(
    'takeover closes the command channel before a delayed receipt',
    () async {
      ssh.done = Completer<void>();
      await engine.arm(_scope());
      activate();
      inspect();
      await _turn();
      expect(ssh.writes, hasLength(1));
      final gate = ledger.pending = Completer<void>();
      engine.handle(WatchAction.takeover, {});
      await _turn();
      final closed = ssh.closed;
      ledger.pending = null;
      gate.complete();
      ssh.done!.complete();
      await _turn();
      expect(closed, 1);
      expect(ssh.closed, 1);
      expect(ssh.interrupted, 1);
    },
  );

  test('phone exit closes the PTY before waiting on receipt storage', () async {
    final pair = await pairDevices(now, TestSigner());
    final id = watchId();
    final fromMac = LiveFixtureWire();
    final fromPhone = LiveFixtureWire();
    final mac = WatchTunnel(id, pair.mac.pair, fromMac, () => now);
    final phone = WatchTunnel(id, pair.phone.pair, fromPhone, () => now);
    addTearDown(() {
      mac.close(send: false);
      phone.close(send: false);
      pair.phone.pair.close();
      pair.mac.pair.close();
    });
    fromPhone.forward = mac.receive;
    fromMac.forward = phone.receive;
    final ready = phone.messages.firstWhere((data) => data['op'] == 'ready');
    final served = serveWatchTerminal(
      tunnel: mac,
      connection: lease,
      guard: engine.guard,
      ledger: ledger,
      validate: () {},
      now: () => now,
    );
    await ready.timeout(const Duration(seconds: 2));
    expect(ssh.shell.closed.isCompleted, isFalse);
    final gate = ledger.pending = Completer<void>();
    phone.close();
    await mac.done.timeout(const Duration(seconds: 2));
    await _turn();
    final closed = ssh.shell.closed.isCompleted;
    ledger.pending = null;
    gate.complete();
    await served;
    expect(closed, isTrue);
    expect(ledger.rows.first.outcome, WatchOutcome.stopped);
  });

  test('takeover interrupts active work, fences the host and accepts only manual tasks', () async {
    ssh.done = Completer<void>();
    await engine.arm(_scope());
    activate();
    inspect();
    await _turn();
    engine.handle(WatchAction.takeover, {});
    await _turn();
    expect(ssh.interrupted, 1);
    expect(engine.snapshot()['error'], 'unknown');
    expect(paused, {_host.id});
    expect(inspect, throwsA(isA<WatchException>()));
    expect(assign, throwsA(isA<WatchException>()));
    expect(() => engine.resume(_host.id), throwsA(isA<WatchException>()));
    ssh.done!.complete();
    engine.handle(WatchAction.manual, {'command': 'pwd'});
    await _turn();
    expect(ssh.writes.last, 'pwd\n');
    engine.stop();
    expect(paused, isNotEmpty);
    await engine.resume(_host.id);
    expect(paused, isEmpty);
  });

  test(
    'pause storage warnings survive stop and retry without granting MCP access',
    () async {
      await engine.arm(_scope());
      pauseStorageUnavailable = true;
      engine.handle(WatchAction.takeover, {});
      await _turn();
      expect(engine.pauseUnsaved(_host.id), isTrue);
      expect(engine.snapshot()['pauseSaveFailed'], isTrue);
      engine.stop();
      engine.reset();
      expect(engine.snapshot()['pauseSaveFailed'], isTrue);
      expect(paused, {_host.id});
      await expectLater(
        engine.retryPause(_host.id),
        throwsA(isA<WatchException>()),
      );
      pauseStorageUnavailable = false;
      await engine.retryPause(_host.id);
      expect(engine.pauseUnsaved(_host.id), isFalse);
      expect(engine.snapshot()['pauseSaveFailed'], isNull);
      expect(paused, {_host.id});
      await engine.resume(_host.id);
      expect(paused, isEmpty);
    },
  );
  SshSessionPeer peer({String user = 'alice', String? pin}) => SshSessionPeer(
    HostKeyPrompt(
      hostId: _host.id,
      hostname: _host.hostname,
      port: _host.port,
      algorithm: _pin.algorithm,
      fingerprint: pin ?? _pin.fingerprint,
    ),
    user,
  );

  test('MCP records local, remote and missed outcomes without treating a close as consent', () async {
    await engine.arm(_scope(mode: WatchMode.approvals));
    const prompt = AgentCommandPrompt(
      clientName: 'tool',
      hostDisplayName: 'Alpha',
      command: 'id',
      ruleDescription: 'standard_approval',
    );
    final active = peer();
    final context = McpRequestContext()
      ..authorizedGrantId = 'grant'
      ..authorizedHostId = _host.id.value
      ..authorizedSessionId = 'session'
      ..activePeer = () => active;
    await context.run(() async {
      RemoteCommandReview next() =>
          engine.mirrorCommand(prompt, const Duration(seconds: 25))!;
      for (final reason in ReviewClosure.values) {
        final closed = next();
        closed.withdraw(reason: reason);
        closed.withdraw(reason: ReviewClosure.approvedOnMac);
        expect(await closed.answer, isFalse);
        expect(context.validateRemoteApproval, isNull);
      }
      final denied = next();
      answer(false);
      denied.withdraw();
      expect(await denied.answer, isFalse);
      final missed = next();
      now = now.add(const Duration(seconds: 26));
      engine.tick();
      expect(await missed.answer, isFalse);
      expect(context.validateRemoteApproval, isNull);
      expect(reminders, isEmpty);
      await ledger.settled;
      expect(ledger.rows.where((r) => r.isApproval).map((r) => r.outcome), [
        WatchOutcome.expired,
        WatchOutcome.declined,
        WatchOutcome.expired,
        WatchOutcome.declined,
        WatchOutcome.approved,
        WatchOutcome.stopped,
      ]);
      expect(ssh.writes, isEmpty);
    });
  });

  test('MCP mirrors only a verified request on this host and rechecks after approval', () async {
    await engine.arm(_scope(mode: WatchMode.approvals));
    const prompt = AgentCommandPrompt(
      clientName: 'tool',
      hostDisplayName: 'Alpha',
      command: 'id',
      ruleDescription: 'standard_approval',
    );
    RemoteCommandReview? mirror() =>
        engine.mirrorCommand(prompt, const Duration(seconds: 15));
    expect(mirror(), isNull);
    final context = McpRequestContext()
      ..authorizedGrantId = 'grant'
      ..authorizedHostId = 'other'
      ..authorizedSessionId = 'session';
    await context.run(() async {
      expect(mirror(), isNull);
      context.authorizedHostId = _host.id.value;
      expect(mirror(), isNull);
      context.activePeer = () => peer(user: 'root');
      expect(mirror(), isNull);
      context.activePeer = () => peer(pin: 'SHA256:new');
      expect(mirror(), isNull);
      var active = peer();
      context.activePeer = () => active;
      final review = mirror()!;
      expect(watchJson(engine.snapshot()['review'])['user'], 'alice');
      answer(true);
      expect(await review.answer, isTrue);
      context.validateRemoteApproval!();
      active = peer();
      expect(
        context.validateRemoteApproval!,
        throwsA(isA<McpApprovalException>()),
      );
      final fresh = mirror()!;
      answer(true);
      expect(await fresh.answer, isTrue);
      context.validateRemoteApproval!();
      engine.vaultLocked();
      expect(engine.armed, isFalse);
      expect(
        context.validateRemoteApproval!,
        throwsA(isA<McpApprovalException>()),
      );
    });
  });
  test('previews reserve space for the ellipsis and keep Unicode intact', () {
    expect(watchPreview('a😀bc', 3), 'a…');
    expect(watchPreview('a😀bc', 4), 'a😀…');
    expect(watchPreview('ab', 1), '…');
    expect(watchPreview('abc', 0), '');
  });
  test(
    'explicit output sharing filters sensitive lines and limits model context',
    () async {
      ssh.stdout = 'TOKEN=private example\n${'abcd ' * 2000}';
      await engine.arm(_scope(share: true));
      activate();
      inspect();
      await _turn();
      assign();
      await _turn();
      final excerpt = planner.evidence!['excerpt'] as String;
      expect(excerpt, startsWith('[redacted]'));
      expect(excerpt.length, lessThanOrEqualTo(1800));
      expect(engine.snapshot()['truncated'], isTrue);
      engine.stop();
      expect(engine.snapshot()['output'], isNull);
    },
  );
  test(
    'isolated CLI planner uses stdin only, no inherited keys or mutable tools',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'serlink-cli-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final cli = File('${directory.path}/codex');
      await cli.writeAsString(r'''
#!/bin/sh
set -eu
case "$*" in
  *--sandbox*read-only*--ignore-user-config*--no-subagents*--disable*shell_tool*--disable*plugins*--output-schema*) ;;
  *) exit 9 ;;
esac
test -z "${OPENAI_API_KEY:-}"
case "$*" in *task-from-stdin*) exit 8 ;; esac
grep -q 'task-from-stdin'
printf '%s' '{"summary":"fixture","command":"uptime"}'
''');
      await Process.run('/bin/chmod', ['700', cli.path]);
      final result = await CodexWatchPlanner().propose(
        cli.path,
        'task-from-stdin',
        {},
      );
      expect(result.command, 'uptime');
    },
    skip: Platform.isWindows ? 'The CLI fixture uses a POSIX shell.' : false,
  );
  test('Codex accepts only proposals and runs without tools or user rules', () {
    final arguments = CodexWatchPlanner.arguments('result.json');
    expect(
      arguments,
      containsAllInOrder([
        '--sandbox',
        'read-only',
        '--ignore-user-config',
        '--ignore-rules',
        '--no-subagents',
      ]),
    );
    for (final tool in [
      'shell_tool',
      'unified_exec',
      'hooks',
      'plugins',
      'computer_use',
    ]) {
      final index = arguments.indexOf(tool);
      expect(index, greaterThan(0));
      expect(arguments[index - 1], '--disable');
    }
    expect(arguments, contains('mcp_servers={}'));
    expect(arguments, contains('project_doc_max_bytes=0'));
    final launch = CodexWatchPlanner.launchCommand(
      '/usr/local/bin/codex',
      'result.json',
    );
    if (Platform.isMacOS) {
      expect(launch.take(2), ['/usr/bin/sandbox-exec', '-p']);
      expect(launch[2], contains('deny file-read'));
      expect(launch[3], '/usr/local/bin/codex');
    }
    expect(arguments.last, '-');
    expect(
      WatchProposal.parse('{"summary":"ok","command":"uptime"}').command,
      'uptime',
    );
    expect(
      () => WatchProposal.parse(
        '{"summary":"test","command":"date","tool":"other"}',
      ),
      throwsA(isA<WatchException>()),
    );
  });
}
