import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/mcp/application/command_decision_guard.dart';
import 'package:serlink/features/mcp/data/provider_command_decision_model.dart';
import 'package:serlink/features/watch/application/watch_controller.dart';
import 'package:serlink/features/watch/data/watch_pauses.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/secret_store.dart';

import 'watch_screen_fixture.dart';

class _Storage extends InMemorySecretStore {
  bool deny = false;
  bool discard = false;

  @override
  Future<void> write(
    SecretRef ref,
    List<int> value, {
    SecretProtection protection = SecretProtection.deviceLocal,
  }) async {
    if (discard && ref.value.contains('pauses')) return;
    await super.write(ref, value, protection: protection);
  }

  @override
  Future<List<int>?> read(
    SecretRef ref, {
    SecretProtection protection = SecretProtection.deviceLocal,
  }) {
    if (deny && ref.value.contains('pauses')) throw StateError('unavailable');
    return super.read(ref, protection: protection);
  }

  @override
  Future<void> delete(SecretRef ref) {
    if (discard && ref.value.contains('pauses')) return Future.value();
    if (deny && ref.value.contains('pauses')) throw StateError('unavailable');
    return super.delete(ref);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final host = HostId('alpha');
  final other = HostId('beta');
  late _Storage store;
  late WatchController watch;
  late Completer<bool> cloud;
  late Set<HostId> resumed;
  setUp(() {
    cloud = Completer<bool>();
    store = _Storage();
    resumed = {};
    watch = WatchController(
      side: WatchSide.mac,
      platform: TestWatchDevice(),
      secrets: store,
      guard: CommandDecisionGuard(
        secrets: store,
        model: ProviderCommandDecisionModel(),
      ),
      connect: (_, _, _) async => null,
      pauseMcp: (_) {},
      resumeMcp: resumed.add,
      cloudAvailable: () => cloud.future,
    );
    addTearDown(watch.dispose);
  });
  test(
    'paused hosts survive a restart and unpair, with no resume while locked',
    () async {
      await WatchPauses(store, 'A').change(host, true);
      watch.vault(partition: 'A', unlocked: false);
      expect(await watch.mcpAllowed(host), isFalse);
      expect(await watch.mcpAllowed(other), isTrue);
      expect(() => watch.engine!.resume(host), throwsA(isA<WatchException>()));
      await watch.forget();
      expect(await watch.mcpAllowed(host), isFalse);
      watch.vault(partition: 'A', unlocked: true);
      store.deny = true;
      await expectLater(
        watch.engine!.resume(host),
        throwsA(isA<WatchException>()),
      );
      expect(resumed, isEmpty);
      expect(await watch.mcpAllowed(host), isFalse);
      store.deny = false;
      await watch.engine!.resume(host);
      expect(resumed, {host});
      expect(await watch.mcpAllowed(host), isTrue);
      expect(await WatchPauses(store, 'A').load(), isEmpty);
    },
  );
  test(
    'restore failure blocks new connections until a successful retry',
    () async {
      await WatchPauses(store, 'A').change(host, true);
      store.deny = true;
      watch.vault(partition: 'A', unlocked: true);
      expect(await watch.mcpAllowed(other), isFalse);
      expect(watch.pauseError, isTrue);
      store.deny = false;
      await watch.restorePauses();
      expect(await watch.mcpAllowed(other), isTrue);
      expect(await watch.mcpAllowed(host), isFalse);
    },
  );
  test(
    'a silent Keychain failure cannot authorize resuming a paused host',
    () async {
      final list = WatchPauses(store, 'A');
      store.discard = true;
      await expectLater(
        list.change(host, true),
        throwsA(isA<WatchException>()),
      );
      store.discard = false;
      await list.change(host, true);
      watch.vault(partition: 'A', unlocked: true);
      expect(await watch.mcpAllowed(host), isFalse);
      store.discard = true;
      await expectLater(
        watch.engine!.resume(host),
        throwsA(isA<WatchException>()),
      );
      expect(resumed, isEmpty);
      expect(await watch.mcpAllowed(host), isFalse);
      expect(await WatchPauses(store, 'A').load(), {host});
      store.discard = false;
      await watch.engine!.resume(host);
      expect(await watch.mcpAllowed(host), isTrue);
    },
  );

  test('a new vault with unavailable storage cannot display or resume the previous vault pauses', () async {
    await WatchPauses(store, 'A').change(host, true);
    watch.vault(partition: 'A', unlocked: true);
    expect(await watch.mcpAllowed(host), isFalse);
    store.deny = true;
    watch.vault(partition: 'B', unlocked: true);
    expect(await watch.mcpAllowed(other), isFalse);
    expect(watch.engine!.paused, isEmpty);
    expect(watch.pauseError, isTrue);
    store.deny = false;
    await watch.restorePauses();
    expect(await watch.mcpAllowed(host), isTrue);
    expect(await WatchPauses(store, 'A').load(), {host});
  });

  test(
    'queued changes preserve other hosts and reset only clears this vault',
    () async {
      final list = WatchPauses(store, 'A');
      await Future.wait([
        list.change(host, true),
        list.change(other, true),
        list.change(host, false),
      ]);
      await WatchPauses(store, 'B').change(host, true);
      watch.vault(partition: 'A', unlocked: true);
      expect(await watch.mcpAllowed(host), isTrue);
      expect(await watch.mcpAllowed(other), isFalse);
      await watch.clearVault();
      expect(await WatchPauses(store, 'A').load(), isEmpty);
      expect(await WatchPauses(store, 'B').load(), {host});
    },
  );
  test('failed reset keeps host pauses and cancels pending pairing', () async {
    await WatchPauses(store, 'A').change(host, true);
    watch.vault(partition: 'A', unlocked: true);
    expect(await watch.mcpAllowed(other), isTrue);
    await Future<void>.delayed(Duration.zero);
    watch.visible = true;
    final invite = watch.invite();
    await expectLater(
      watch.duringVaultReset(() async {
        await watch.duringVaultReset(() async {
          expect(watch.unlocked, isFalse);
        });
        expect(await watch.mcpAllowed(other), isFalse);
        throw StateError('remote unavailable');
      }),
      throwsStateError,
    );
    expect(watch.unlocked, isTrue);
    expect(await watch.mcpAllowed(other), isTrue);
    expect(await watch.mcpAllowed(host), isFalse);
    expect(await WatchPauses(store, 'A').load(), {host});
    cloud.complete(true);
    await expectLater(invite, throwsA(isA<WatchException>()));
    expect(watch.link.pairing, isFalse);
  });

  test(
    'a fast relock and unlock cancels a pending relay alert check',
    () async {
      watch.vault(partition: 'active', unlocked: true);
      await watch.mcpAllowed(host);
      await Future<void>.delayed(Duration.zero);
      watch.visible = true;
      final invitation = watch.invite(
        relay: 'wss://relay.example.org',
        relayKey: watchId(32),
        worker: true,
        relayAlerts: true,
      );
      watch.locked();
      watch.vault(partition: 'active', unlocked: true);
      cloud.complete(true);
      await expectLater(
        invitation,
        throwsA(isA<WatchException>().having((e) => e.code, 'code', 'stale')),
      );
      expect(watch.link.offering, isFalse);
      expect(watch.link.qr, isNull);
    },
  );

  test(
    'leaving enrollment before CloudKit responds cannot expose a pairing code',
    () async {
      watch.vault(partition: 'A', unlocked: true);
      await watch.mcpAllowed(host);
      await Future<void>.delayed(Duration.zero);
      watch.visible = true;
      final pending = watch.invite();
      watch.hide();
      cloud.complete(true);
      await expectLater(pending, throwsA(isA<WatchException>()));
      expect(watch.link.pairing, isFalse);
      expect(watch.link.qr, isNull);
    },
  );
}
