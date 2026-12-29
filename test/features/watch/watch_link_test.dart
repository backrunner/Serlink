import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/watch/application/watch_link.dart';
import 'package:serlink/features/watch/data/watch_ledger.dart';
import 'package:serlink/features/watch/data/watch_wire.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/secret_store.dart';

import 'watch_fixtures.dart';

class _Store extends InMemorySecretStore {
  bool retain = false;
  bool dropWrites = false;

  @override
  Future<void> write(
    SecretRef ref,
    List<int> value, {
    SecretProtection protection = SecretProtection.deviceLocal,
  }) async {
    if (!dropWrites) await super.write(ref, value, protection: protection);
  }

  @override
  Future<void> delete(SecretRef ref) async {
    if (!retain) await super.delete(ref);
  }
}

class _Cloud implements BatchSyncProvider {
  final records = <String, List<int>>{};
  bool loseReceipt = false;
  Completer<Map<String, List<int>>>? pendingRead;
  Completer<void>? pendingWrite;
  @override
  Future<void> writeObject(RemoteObjectRef ref, List<int> bytes) async {
    if (pendingWrite != null) await pendingWrite!.future;
    records[ref.path] = bytes;
    if (loseReceipt && ref.path.endsWith('/1')) {
      throw TimeoutException('unknown');
    }
  }

  @override
  Future<Map<String, List<int>>> readObjects(
    Iterable<RemoteObjectRef> refs,
  ) async =>
      pendingRead?.future ??
      {
        for (final ref in refs)
          if (records[ref.path] != null) ref.path: records[ref.path]!,
      };
  @override
  Future<void> deleteObjects(Iterable<RemoteObjectRef> refs) async {
    for (final ref in refs) {
      records.remove(ref.path);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Cloud cloud;
  late TestSigner signer;
  late _Store macStore;
  late DateTime now;
  late WatchLink mac, phone;
  late List<WatchAction> dispatched;
  late bool revoked;
  late String status;

  setUp(() {
    cloud = _Cloud();
    signer = TestSigner();
    macStore = _Store();
    dispatched = [];
    revoked = false;
    status = 'idle';
    now = DateTime.utc(2026, 12, 29);
    WatchLink build(WatchSide side) => WatchLink(
      side: side,
      crypto: signer,
      secrets: side == WatchSide.mac ? macStore : InMemorySecretStore(),
      clock: () => now,
      readState: () => {'status': status},
      onRevoked: () => revoked = true,
      dispatch: (intent) {
        if (intent.action == WatchAction.manual) {
          throw const WatchException('blocked');
        }
        dispatched.add(intent.action);
        if (intent.action == WatchAction.stop) mac.invalidate();
      },
      openWire: (route, side) => CloudWatchWire(route, side, cloud),
    );
    mac = build(WatchSide.mac);
    phone = build(WatchSide.phone);
  });
  tearDown(() {
    mac.dispose();
    phone.dispose();
  });

  Future<void> pump() =>
      Future<void>.delayed(const Duration(milliseconds: 302));
  Future<void> connect() async {
    await mac.invite('partition');
    await phone.join(WatchInvitation.read(mac.qr!, now), 'pair');
    expect(signer.signs, 1);
    signer.signs = 0;
    await pump();
    mac.tick(push: true);
    await pump();
    expect(mac.comparison, isNotNull);
    expect(mac.comparison, phone.comparison);
    expect(mac.paired, isFalse);
    expect(await phone.hasPair(), isFalse);
    await mac.confirm();
    await pump();
    phone.tick(push: true);
    await pump();
    expect(phone.paired, isTrue);
    mac.tick(push: true);
    await pump();
    phone.tick(push: true);
    await pump();
    expect(mac.online, isTrue);
    expect(phone.online, isTrue);
    expect(phone.remote, {'status': 'idle'});
  }

  testWidgets('stalled reads release the poll and ignore late results', (
    tester,
  ) async {
    final route = WatchRoute(room: watchId(24));
    final wire = CloudWatchWire(route, WatchSide.phone, cloud);
    final slot = watchPath(route, WatchSide.mac.index);
    final seen = <List<int>>[];
    wire.incoming.listen(seen.add);
    final stalled = cloud.pendingRead = Completer<Map<String, List<int>>>();
    Object? failure;
    unawaited(
      wire.refresh().catchError((Object error) {
        failure = error;
      }),
    );
    await tester.pump(const Duration(seconds: 13));
    expect(failure, isA<TimeoutException>());
    cloud.pendingRead = null;
    cloud.records[slot] = [2];
    await wire.refresh();
    stalled.complete({
      slot: [1],
    });
    await tester.pump();
    await wire.close();
    expect(seen, [
      [2],
    ]);
  });

  test('a blocked write cannot build an unbounded backlog', () async {
    final route = WatchRoute(room: watchId(24));
    final wire = CloudWatchWire(route, WatchSide.mac, cloud);
    final stalled = cloud.pendingWrite = Completer<void>();
    final first = wire.send([1]);
    final next = wire.send([2]);
    final overflow = expectLater(
      wire.send([3]),
      throwsA(isA<WatchException>()),
    );
    await Future<void>.delayed(Duration.zero);
    expect(cloud.records, isEmpty);
    stalled.complete();
    await Future.wait([first, next, overflow]);
    expect(cloud.records.values.single, [2]);
    await wire.send([4]);
    expect(cloud.records.values.single, [4]);
    await wire.close();
  });

  test(
    'missing receipts cannot authorize dispatch or replace history',
    () async {
      final ledger = WatchLedger(macStore);
      await ledger.bind('test');
      final receipt = WatchReceipt(
        watchId(),
        now.millisecondsSinceEpoch,
        WatchRun.check,
        WatchOutcome.pending,
        null,
      );
      macStore.dropWrites = true;
      await expectLater(ledger.record(receipt), throwsA(isA<WatchException>()));
      expect(ledger.rows, isEmpty);
      macStore.dropWrites = false;
      await ledger.record(receipt);
      macStore.dropWrites = true;
      await expectLater(
        ledger.record(
          WatchReceipt(
            receipt.id,
            receipt.at,
            WatchRun.check,
            WatchOutcome.ok,
            0,
          ),
        ),
        throwsA(isA<WatchException>()),
      );
      expect(ledger.rows.single.outcome, WatchOutcome.pending);
    },
  );

  test('a discarded Keychain write does not confirm a pairing', () async {
    await mac.invite('partition');
    await phone.join(WatchInvitation.read(mac.qr!, now), 'pair');
    await pump();
    mac.tick(push: true);
    await pump();
    expect(mac.comparison, isNotNull);
    macStore.dropWrites = true;
    await expectLater(mac.confirm(), throwsA(isA<WatchException>()));
    expect(mac.paired, isFalse);
    expect(await mac.hasPair(), isFalse);
    macStore.dropWrites = false;
    await mac.confirm();
    expect(mac.paired, isTrue);
    expect(await mac.hasPair(), isTrue);
  });

  test(
    'failed enrollment biometrics cannot publish a join or persist a pair',
    () async {
      await mac.invite('partition');
      signer.reject = true;
      await expectLater(
        phone.join(WatchInvitation.read(mac.qr!, now), 'pair'),
        throwsA(isA<WatchException>()),
      );
      expect(cloud.records, isEmpty);
      expect(phone.pairing, isFalse);
      expect(await phone.hasPair(), isFalse);
      mac.lock();
    },
  );

  test(
    'a confirmed pairing exchanges a state and exact action receipt',
    () async {
      await connect();
      await phone.request(WatchAction.inspect, {}, 'reason');
      await expectLater(
        phone.request(WatchAction.inspect, {}, 'reason'),
        throwsA(isA<WatchException>()),
      );
      expect(phone.waiting, isTrue);
      expect(dispatched, isEmpty);
      mac.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect]);
      expect(phone.waiting, isTrue);
      phone.tick(push: true);
      await pump();
      expect(phone.waiting, isFalse);
      expect(phone.error, isNull);
      expect(signer.signs, 1);
      expect(cloud.records, hasLength(2));
      status = 'approval';
      mac.publish(alert: true);
      await pump();
      phone.tick(push: true);
      await pump();
      expect(cloud.records, hasLength(3));
      expect(cloud.records['watch/${phone.room}/2'], hasLength(24));
      expect(phone.remote!['status'], 'approval');
      mac.lock();
      phone.lock();
    },
  );

  test(
    'a lost probe response can be recovered without resubmitting a command',
    () async {
      await connect();
      await phone.request(WatchAction.inspect, {}, 'reason');
      mac.tick(push: true);
      await mac.flush();
      await pump();
      phone.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect]);
      final path = 'watch/${phone.room}/0';
      // Reopen the paired phone. Drop the first reply completely.
      phone.lock();
      cloud.records.remove(path);
      await phone.unlock();
      await pump();
      mac.tick(push: true);
      await pump();
      expect(cloud.records.remove(path), isNotNull);
      expect(phone.online, isFalse);
      now = now.add(const Duration(seconds: 6));
      phone.tick(push: true);
      await pump();
      status = 'recovered';
      mac.tick(push: true);
      await pump();
      phone.tick(push: true);
      await pump();
      expect(phone.online, isTrue);
      expect(phone.remote, {'status': 'recovered'});
      expect(dispatched, [WatchAction.inspect]);
    },
  );

  test(
    'a delayed action cannot run after a newer action from the same state',
    () async {
      await connect();
      final outbox = 'watch/${phone.room}/1';
      await phone.request(WatchAction.assign, {'task': 'first'}, 'assign');
      final delayed = cloud.records.remove(outbox)!;
      now = now.add(const Duration(seconds: 31));
      phone.tick(push: true);
      await pump();
      expect(phone.error, 'unknown');
      await phone.request(WatchAction.inspect, {}, 'inspect');
      mac.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect]);
      cloud.records[outbox] = delayed;
      mac.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect]);
      phone.tick(push: true);
      await pump();
      expect(phone.waiting, isFalse);
      expect(phone.error, isNull);
      // A fresh command can follow the actual receipt.
      await phone.request(WatchAction.assign, {'task': 'third'}, 'assign');
      mac.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect, WatchAction.assign]);
    },
  );

  test(
    'emergency stop can supersede an accepted but unacknowledged action',
    () async {
      await connect();
      await phone.request(WatchAction.inspect, {}, 'inspect');
      mac.tick(push: true);
      await pump();
      expect(phone.waiting, isTrue);
      await phone.request(WatchAction.stop, {}, 'stop');
      mac.tick(push: true);
      await pump();
      phone.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect, WatchAction.stop]);
      expect(phone.waiting, isFalse);
      expect(phone.error, isNull);
    },
  );

  test(
    'lost result remains unknown, never auto-replays after restart',
    () async {
      await connect();
      await phone.request(WatchAction.assign, {'text': 'inspect'}, 'reason');
      final action = cloud.records['watch/${phone.room}/1']!;
      mac.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.assign]);
      // Simulate a genuinely lost response, as opposed to a late one.
      cloud.records.remove('watch/${phone.room}/0');
      now = now.add(const Duration(seconds: 31));
      phone.tick();
      await pump();
      expect(phone.error, 'unknown');
      expect(signer.signs, 1);
      mac.lock();
      cloud.records['watch/${phone.room}/1'] = action;
      await mac.unlock(partition: 'partition');
      await pump();
      expect(dispatched, [WatchAction.assign]);
      phone.lock();
      expect(phone.remote, isNull);
      await phone.unlock();
      await pump();
      expect(
        phone.online,
        isFalse,
        reason: 'cached snapshots need a fresh probe',
      );
      phone.lock();
      mac.lock();
    },
  );

  test(
    'invalidation rejects queued approval, new stop waits for its own ack',
    () async {
      await connect();
      await phone.request(WatchAction.allow, {'id': 'one'}, 'reason');
      mac.invalidate();
      mac.tick(push: true);
      await pump();
      expect(dispatched, isEmpty);
      phone.tick(push: true);
      await pump();
      expect(phone.waiting, isTrue);
      await phone.request(WatchAction.stop, {}, 'reason');
      mac.tick(push: true);
      await pump();
      phone.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.stop]);
      expect(phone.waiting, isFalse);
      await mac.forget();
      await pump();
      expect(cloud.records, isEmpty);
      expect(revoked, isTrue);
      expect(await mac.hasPair(), isFalse);
      phone.lock();
    },
  );

  test(
    'a signed disconnect revokes the Mac before removing the local key',
    () async {
      await connect();
      await phone.request(WatchAction.disconnect, {}, 'revoke');
      expect(phone.paired, isTrue);
      expect(await phone.hasPair(), isTrue);
      mac.tick(push: true);
      await pump();
      expect(revoked, isTrue);
      expect(mac.paired, isFalse);
      expect(await mac.hasPair(), isFalse);
      expect(phone.paired, isTrue);
      expect(dispatched, isEmpty);
      phone.tick(push: true);
      await pump();
      expect(phone.paired, isFalse);
      expect(await phone.hasPair(), isFalse);
      expect(cloud.records, isEmpty);
    },
  );

  test(
    'a retained device key prevents the disconnect acknowledgement',
    () async {
      await connect();
      macStore.retain = true;
      await phone.request(WatchAction.disconnect, {}, 'revoke');
      mac.tick(push: true);
      await pump();
      phone.tick(push: true);
      await pump();
      expect(mac.paired, isFalse);
      expect(revoked, isTrue);
      expect(mac.error, 'pair');
      expect(await mac.hasPair(), isTrue);
      expect(phone.waiting, isTrue);
      expect(await phone.hasPair(), isTrue);
      macStore.retain = false;
      await mac.forget();
      expect(await mac.hasPair(), isFalse);
    },
  );

  test(
    'a late matching receipt clears uncertainty without another action',
    () async {
      await connect();
      await phone.request(WatchAction.inspect, {}, 'inspect');
      mac.tick(push: true);
      await pump();
      now = now.add(const Duration(seconds: 31));
      phone.tick(push: true);
      expect(phone.waiting, isFalse);
      expect(phone.error, 'unknown');
      await pump();
      expect(phone.error, isNull);
      expect(dispatched, [WatchAction.inspect]);
      expect(signer.signs, 1);
    },
  );

  test(
    'ambiguous write waits for the original receipt and never retries',
    () async {
      await connect();
      cloud.loseReceipt = true;
      await phone.request(WatchAction.inspect, {}, 'reason');
      expect(phone.waiting, isTrue);
      expect(phone.error, 'unknown');
      expect(signer.signs, 1);
      mac.tick(push: true);
      await pump();
      phone.tick(push: true);
      await pump();
      expect(dispatched, [WatchAction.inspect]);
      expect(phone.waiting, isFalse);
      expect(phone.error, isNull);
      expect(signer.signs, 1);
    },
  );

  test('biometric cancellation cannot send, rejected actions and stale state fail closed', () async {
    await connect();
    signer.reject = true;
    await expectLater(
      phone.request(WatchAction.assign, {}, 'reason'),
      throwsA(isA<WatchException>()),
    );
    expect(phone.waiting, isFalse);
    signer.reject = false;
    await phone.request(WatchAction.manual, {}, 'reason');
    mac.tick(push: true);
    await pump();
    phone.tick(push: true);
    await pump();
    expect(phone.error, 'blocked');
    now = now.add(const Duration(seconds: 46));
    await expectLater(
      phone.request(WatchAction.allow, {}, 'reason'),
      throwsA(isA<WatchException>()),
    );
    expect(dispatched, isEmpty);
    phone.lock();
    mac.lock();
  });
}
