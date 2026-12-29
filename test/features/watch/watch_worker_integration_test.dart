import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/hosts/domain/host.dart';
import 'package:serlink/features/mcp/application/command_decision_guard.dart';
import 'package:serlink/features/mcp/application/mcp_request_context.dart';
import 'package:serlink/features/mcp/data/provider_command_decision_model.dart';
import 'package:serlink/features/security/application/security_modal_service.dart';
import 'package:serlink/features/ssh/application/known_host_repository.dart';
import 'package:serlink/features/ssh/application/ssh_session_service.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/watch/application/watch_controller.dart';
import 'package:serlink/features/watch/data/watch_wire.dart';
import 'package:serlink/features/watch/domain/watch_plan.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';

import 'watch_fixtures.dart';
import 'watch_tls_fixture.dart';

class _Signals implements BatchSyncProvider {
  final writes = <String, List<int>>{};
  final deleted = <String>[];
  int attempts = 0;
  Completer<void>? gate;
  @override
  Future<void> writeObject(RemoteObjectRef ref, List<int> bytes) async {
    attempts++;
    writes[ref.path] = bytes;
    await gate?.future;
  }

  @override
  Future<void> deleteObjects(Iterable<RemoteObjectRef> refs) async {
    deleted.addAll(refs.map((ref) => ref.path));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _until(bool Function() condition) async {
  final age = Stopwatch()..start();
  while (!condition()) {
    if (age.elapsed > const Duration(seconds: 10)) {
      fail('Worker pairing or delivery timed out.');
    }
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}

WatchPlan _scope() {
  final now = DateTime.now();
  final host = HostConfig(
    id: HostId('watch-fixture'),
    displayName: 'Demo',
    hostname: 'demo.invalid',
    username: 'alice',
    port: 22,
    authKinds: {HostAuthKind.privateKey},
    tags: {},
    trustState: HostTrustState.trusted,
    identityIds: [],
    startupCommands: [],
    jumpHostIds: [],
    createdAt: now,
    updatedAt: now,
  );
  final pin = KnownHostRecord(
    hostId: host.id,
    hostname: host.hostname,
    port: host.port,
    algorithm: 'ssh-ed25519',
    fingerprint: 'SHA256:test',
    createdAt: now,
    updatedAt: now,
  );
  return WatchPlan(
    host: host,
    pin: pin,
    mode: WatchMode.approvals,
    minutes: 15,
    mirror: true,
  );
}

WatchController _client(WatchSide side, _Signals signals) {
  final secrets = InMemorySecretStore();
  return WatchController(
    side: side,
    platform: SigningWatchDevice(),
    secrets: secrets,
    guard: CommandDecisionGuard(
      secrets: secrets,
      model: ProviderCommandDecisionModel(),
    ),
    connect: (plan, _, _) async {
      expect(plan.approvalsOnly, isTrue);
      return null;
    },
    pauseMcp: (_) {},
    resumeMcp: (_) {},
    cloudAvailable: () async => true,
    openWire: (route, side) =>
        RelayWatchWire(route, side, notifications: signals),
  )..visible = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'paired controllers review a live MCP decision through a local Cloudflare Worker',
    () async {
      if (!File('workers/watch-relay/.build/worker.js').existsSync() ||
          !Directory('workers/watch-relay/node_modules/miniflare')
              .existsSync()) {
        fail(
          'Install dependencies and run pnpm test in workers/watch-relay first.',
        );
      }
      final secret = watchId(32);
      late String cert, key;
      final (_, trust) = await watchTestCertificates(
        onFiles: (leaf, pem) {
          cert = leaf;
          key = pem;
        },
      );
      final process = await Process.start(
        'node',
        ['test/serve.mjs'],
        workingDirectory: 'workers/watch-relay',
        includeParentEnvironment: false,
        environment: {'PATH': Platform.environment['PATH']!},
      );
      final drained = process.stderr.drain<void>();
      addTearDown(() async {
        await process.stdin.close();
        await process.exitCode.timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            process.kill();
            return -1;
          },
        );
        await drained;
      });
      process.stdin.writeln(
        jsonEncode({'cert': cert, 'key': key, 'secret': secret}),
      );
      final origin = await process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .firstWhere((line) => line.startsWith('wss://'))
          .timeout(const Duration(seconds: 12));
      await HttpOverrides.runWithHttpOverrides(
        () => _exerciseRelay(origin, secret),
        WatchLocalTrust(trust),
      );
    },
    timeout: const Timeout(Duration(minutes: 1)),
    skip: Platform.environment['SERLINK_TEST_WATCH_WORKER'] != '1'
        ? 'Run pnpm test in workers/watch-relay and set SERLINK_TEST_WATCH_WORKER=1.'
        : false,
  );

  // Explicitly opt in to one real room. Use system TLS, ephemeral keys,
  // a fictitious host, in-memory alerts and a simulated command decision.
  if (Platform.environment['SERLINK_TEST_OFFICIAL_RELAY'] == '1') {
    test(
      'official Serlink relay pairs, reconnects, reviews and unpairs',
      () => HttpOverrides.runWithHttpOverrides(
        () => _exerciseRelay(WatchRoute.officialRelay, null),
        _SystemTrust(),
      ),
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}

class _SystemTrust extends HttpOverrides {}

Future<void> _exerciseRelay(String origin, String? secret) async {
  final signals = _Signals();
  final desktop = _client(WatchSide.mac, signals);
  final mobile = _client(WatchSide.phone, signals);
  final mac = desktop.link;
  final phone = mobile.link;
  final engine = desktop.engine!;
  final scope = _scope();
  desktop.vault(partition: 'vault', unlocked: true);
  await _until(() => !desktop.loading);
  try {
    if (secret != null) {
      await expectLater(
        desktop.invite(relay: origin, relayKey: watchId(32), worker: true),
        throwsA(
          isA<WatchException>().having((e) => e.code, 'code', 'relayConnect'),
        ),
      );
      expect(mac.qr, isNull);
    }
    await desktop.invite(
      relay: origin,
      relayKey: secret,
      worker: true,
      relayAlerts: true,
    );
    final invitation = WatchInvitation.read(mac.qr!, DateTime.now());
    expect(invitation.route.worker, isTrue);
    expect(invitation.route.official, secret == null);
    if (secret != null) {
      expect(jsonEncode(invitation.route.toJson()), isNot(contains(secret)));
    }
    await mobile.pair(invitation, 'pair');
    await _until(() => mac.comparison != null);
    expect(mac.comparison, phone.comparison);
    await mac.confirm();
    await _until(() => mac.online && phone.online);
    expect(mac.room == phone.room, isTrue);
    expect(mac.alertRoom == phone.alertRoom, isTrue);
    expect(mac.alertRoom == mac.room, isFalse);
    // Exercise the encrypted live channel without starting a shell.
    final session = watchId();
    final fromMac = mac.openTunnel(session);
    final fromPhone = phone.openTunnel(session);
    try {
      final input = fromMac.messages.firstWhere((m) => m['op'] == 'bytes');
      final output = fromPhone.messages.firstWhere((m) => m['op'] == 'bytes');
      expect(await fromMac.challenge(), isTrue);
      fromMac.accept();
      await _until(() => fromMac.ready && fromPhone.ready);
      const marker = 'Serlink transport test';
      fromPhone.write(utf8.encode(marker));
      final block = List<int>.generate(12288, (i) => i % 251);
      fromMac.write(block);
      const wait = Duration(seconds: 10);
      expect(
        watchDecode((await input.timeout(wait))['data']),
        utf8.encode(marker),
      );
      expect(watchDecode((await output.timeout(wait))['data']), block);
    } finally {
      fromPhone.close();
      fromMac.close();
    }

    // Restoring uses distinct device tickets. A phone credential
    // cannot reopen the Mac side and vice versa.
    mobile.seal();
    mac.lock();
    await desktop.loadPair();
    await mobile.loadPair(authenticate: true);
    await _until(() => desktop.canConfigure && mac.online && phone.online);
    await engine.arm(scope);
    expect(mac.worker, isTrue);
    expect(phone.worker, isTrue);
    mac.publish(alert: true);
    await mac.flush();
    expect(signals.writes, isEmpty);
    final room = mac.alertRoom!;
    final ref = 'watch/$room/2';
    await desktop.testAlerts();
    expect(signals.writes.keys, [ref]);
    final testSignal = signals.writes[ref]!;
    expect(testSignal, hasLength(24));
    expect(mac.canTestAlerts, isFalse);
    expect(phone.canTestAlerts, isFalse);
    expect(engine.snapshot()['review'], isNull);
    await expectLater(mobile.testAlerts(), throwsA(isA<WatchException>()));
    expect(signals.attempts, 1);
    final peer = SshSessionPeer(
      HostKeyPrompt(
        hostId: scope.host.id,
        hostname: scope.host.hostname,
        port: scope.host.port,
        algorithm: scope.pin.algorithm,
        fingerprint: scope.pin.fingerprint,
      ),
      scope.host.username,
    );
    final context = McpRequestContext()
      ..authorizedGrantId = 'fixture-grant'
      ..authorizedHostId = scope.host.id.value
      ..authorizedSessionId = 'fixture-session'
      ..activePeer = () => peer;
    await context.run(() async {
      const prompt = AgentCommandPrompt(
        clientName: 'fixture',
        hostDisplayName: 'Demo',
        command: 'id',
        ruleDescription: 'standard_approval',
      );
      RemoteCommandReview decision() =>
          engine.mirrorCommand(prompt, const Duration(seconds: 45))!;
      WatchJson current() => watchJson(phone.remote!['review']);
      Future<void> answer(WatchAction action, WatchJson data) async {
        await mobile.request(action, {
          'id': data['id'],
          'digest': data['digest'],
        }, 'confirm');
        await _until(() => !phone.waiting);
      }

      // No push, no open socket and a missed deadline. The Mac
      // must answer a new connection with history, never a live job.
      mobile.seal();
      final missed = engine.mirrorCommand(
        prompt,
        const Duration(milliseconds: 900),
      )!;
      await mac.flush();
      expect(signals.attempts, 2);
      expect(signals.writes[ref], isNot(equals(testSignal)));
      expect(await missed.answer, isFalse);
      await engine.ledger.settled;
      await mac.flush();
      await mobile.loadPair(authenticate: true);
      await _until(() => phone.online && phone.remote != null);
      expect(phone.remote!['review'], isNull);
      final last = watchJson((phone.remote!['log'] as List).first);
      expect(last['run'], 'mcp');
      expect(last['outcome'], 'expired');
      expect(last.keys.toSet(), {'id', 'run', 'outcome', 'at'});
      expect(context.validateRemoteApproval, isNull);

      // The approval originates at the real Mac engine while the
      // phone has no socket. The simulated Apple write never blocks
      // the encrypted command, signature or receipt.
      mobile.seal();
      signals.gate = Completer<void>();
      final first = decision();
      await mac.flush().timeout(const Duration(seconds: 2));
      expect(signals.writes.keys, [ref]);
      expect(signals.attempts, 3);
      expect(signals.writes[ref], hasLength(24));
      expect(
        utf8.decode(signals.writes[ref]!),
        matches(r'^[a-zA-Z0-9_-]{24}$'),
      );
      expect(context.validateRemoteApproval, isNull);
      await mobile.loadPair(authenticate: true);
      await _until(() => phone.online && phone.remote?['review'] != null);
      final firstReview = current();
      expect(firstReview['source'], 'mcp');
      expect(firstReview['command'], prompt.command);
      // An alert queued behind a stalled write must not wake the
      // phone a second time after the decision was already made.
      mac.publish(alert: true);
      await mac.flush();
      expect(signals.attempts, 3);
      await answer(WatchAction.deny, firstReview);
      expect(await first.answer, isFalse);
      await mac.flush();
      expect(context.validateRemoteApproval, isNull);
      signals.gate!.completeError(StateError('Apple service unavailable'));
      await _until(() => mac.alertDelayed);
      expect(signals.attempts, 3);
      await mac.flush();
      await _until(() => phone.alertDelayed);
      expect(phone.online, isTrue);
      signals.gate = null;
      final second = decision();
      await _until(
        () =>
            phone.remote?['review'] != null &&
            current()['id'] != firstReview['id'],
      );
      final secondReview = current();
      await answer(WatchAction.allow, firstReview);
      expect(phone.error, 'stale');
      expect(context.validateRemoteApproval, isNull);
      expect(current()['id'], secondReview['id']);
      await answer(WatchAction.allow, {
        ...secondReview,
        'digest': firstReview['digest'],
      });
      expect(phone.error, 'stale');
      expect(context.validateRemoteApproval, isNull);
      expect(mac.alertDelayed, isFalse);
      expect(phone.alertDelayed, isFalse);
      await answer(WatchAction.allow, secondReview);
      expect(await second.answer, isTrue);
      context.validateRemoteApproval!();
      await _until(() => phone.remote?['review'] == null);
      await engine.ledger.settled;
      await mac.flush();
      await _until(
        () =>
            watchJson((phone.remote!['log'] as List).first)['outcome'] ==
            'approved',
      );
      final results = (phone.remote!['log'] as List)
          .map(watchJson)
          .where((r) => r['run'] == 'mcp')
          .map((r) => r['outcome']);
      expect(results, ['approved', 'declined', 'expired']);
      expect(signals.writes.keys, [ref]);
    });
    await mobile.request(WatchAction.disconnect, {}, 'disconnect');
    await _until(
      () => !phone.paired && !mac.paired && signals.deleted.contains(ref),
    );
    expect((mobile.platform as SigningWatchDevice).removedAlerts, [room]);
    expect((desktop.platform as SigningWatchDevice).removedAlerts, [room]);
    expect(engine.armed, isFalse);
    expect(await mac.hasPair(), isFalse);
    expect(await phone.hasPair(), isFalse);
  } finally {
    if (signals.gate?.isCompleted == false) signals.gate!.complete();
    mobile.dispose();
    desktop.dispose();
  }
}
