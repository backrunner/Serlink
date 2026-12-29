import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/watch/application/watch_link.dart';
import 'package:serlink/features/watch/data/watch_ledger.dart';
import 'package:serlink/features/watch/data/watch_official_relay.dart';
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

class _CheckingWire implements WatchWire {
  final started = Completer<void>();
  final checked = Completer<void>();
  bool closed = false;
  @override
  bool get realtime => true;
  @override
  Stream<List<int>> get incoming => const Stream.empty();
  @override
  Future<void> refresh() {
    if (!started.isCompleted) started.complete();
    return checked.future;
  }

  @override
  Future<void> send(List<int> bytes, {bool alert = false}) async {
    fail('No pairing frame is allowed while checking the relay.');
  }

  @override
  Future<void> close({bool erase = false}) async => closed = true;
}

class _Cloud implements BatchSyncProvider {
  final records = <String, List<int>>{};
  bool loseReceipt = false;
  int alerts = 0;
  Completer<void>? pendingAlert;
  bool failAlert = false;
  Completer<Map<String, List<int>>>? pendingRead;
  Completer<void>? pendingWrite;
  @override
  Future<void> writeObject(RemoteObjectRef ref, List<int> bytes) async {
    if (ref.path.endsWith('/2')) {
      alerts++;
      await pendingAlert?.future;
      if (failAlert) throw StateError('test failure');
    }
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
  test(
    'locking while the relay connects closes the socket and withholds the QR',
    () async {
      final preflight = _CheckingWire();
      final link = WatchLink(
        side: WatchSide.mac,
        crypto: TestSigner(),
        secrets: _Store(),
        readState: () => {},
        dispatch: (_) => fail('no operations before pairing'),
        onRevoked: () {},
        openWire: (route, side) => preflight,
      );
      addTearDown(link.dispose);
      final pending = link.invite(
        'vault',
        relay: 'wss://relay.example.org',
        relayKey: watchId(32),
        worker: true,
      );
      await preflight.started.future;
      expect(link.offering, isTrue);
      expect(link.qr, isNull);
      link.lock();
      expect(preflight.closed, isTrue);
      preflight.checked.complete();
      await pending;
      expect(link.offering, isFalse);
      expect(link.qr, isNull);
      expect(await link.hasPair(), isFalse);
    },
  );

  test('only a new official invitation can issue tickets and a lock invalidates it', () async {
    final pending = Completer<OfficialWatchRoom>();
    var issued = 0;
    final link = WatchLink(
      side: WatchSide.mac,
      crypto: TestSigner(),
      secrets: _Store(),
      readState: () => {},
      dispatch: (_) => fail('no operations before pairing'),
      onRevoked: () {},
      openWire: (_, _) => fail('no late connection after lock'),
      issueRoom: () {
        issued++;
        return pending.future;
      },
    );
    addTearDown(link.dispose);
    for (final worker in [false, true]) {
      await expectLater(
        link.invite(
          'vault',
          relay: WatchRoute.officialRelay,
          relayKey: worker ? watchId(32) : null,
          worker: worker,
        ),
        throwsA(isA<WatchException>()),
      );
    }
    expect(issued, 0);
    Future<void> invite() =>
        link.invite('vault', relay: WatchRoute.officialRelay, worker: true);
    final result = invite();
    expect(link.offering, isTrue);
    await expectLater(invite(), throwsA(isA<WatchException>()));
    expect(issued, 1);
    expect(link.qr, isNull);
    link.lock(erase: true);
    pending.complete(
      OfficialWatchRoom(
        room: watchId(24),
        mac: watchId(32),
        phone: watchId(32),
      ),
    );
    await result;
    expect(link.offering, isFalse);
    expect(link.qr, isNull);
    expect(await link.hasPair(), isFalse);
  });

  late _Cloud cloud;
  late TestSigner signer;
  late _Store macStore;
  late DateTime now;
  late WatchLink mac, phone;
  late List<WatchAction> dispatched;
  late bool revoked;
  late String status;
  String? review;

  setUp(() {
    cloud = _Cloud();
    signer = TestSigner();
    macStore = _Store();
    dispatched = [];
    revoked = false;
    status = 'idle';
    review = null;
    now = DateTime.utc(2026, 12, 29);
    WatchLink build(WatchSide side) => WatchLink(
      side: side,
      crypto: signer,
      secrets: side == WatchSide.mac ? macStore : InMemorySecretStore(),
      clock: () => now,
      readState: () => {
        'status': status,
        if (review != null) 'review': {'id': review},
      },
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

  test('a notification test uses only a random signal and does not hold up an approval', () async {
    final route = WatchRoute(room: watchId(24));
    final wire = CloudWatchWire(route, WatchSide.mac, cloud);
    final phone = CloudWatchWire(route, WatchSide.phone, cloud);
    expect(phone.alerts, isNull);
    final gate = cloud.pendingAlert = Completer<void>();
    final pending = wire.alerts!.test();
    expect(wire.alerts!.canTest, isFalse);
    await expectLater(wire.alerts!.test(), throwsA(isA<WatchException>()));
    await wire.send([1, 2, 3], alert: true);
    await wire.send([4, 5, 6], alert: true);
    expect(cloud.records, {
      watchPath(route, 0): [4, 5, 6],
    });
    expect(cloud.alerts, 1);
    gate.complete();
    await pending;
    await Future<void>.delayed(Duration.zero);
    expect(cloud.alerts, 2);
    expect(cloud.records[watchPath(route, 2)], hasLength(24));
    expect(wire.alerts!.canTest, isFalse);
    expect(wire.alerts!.delayed, isFalse);
    await wire.close(erase: true);
    await phone.close();
    expect(cloud.records, isEmpty);
  });

  test(
    'a failed notification can recover and unpair cancels the queued signal',
    () async {
      final wire = CloudWatchWire(
        WatchRoute(room: watchId(24)),
        WatchSide.mac,
        cloud,
      );
      cloud.failAlert = true;
      await expectLater(wire.alerts!.test(), throwsA(isA<WatchException>()));
      expect(wire.alerts!.delayed, isTrue);
      cloud.failAlert = false;
      await wire.send([1], alert: true);
      await Future<void>.delayed(Duration.zero);
      expect(wire.alerts!.delayed, isFalse);
      final gate = cloud.pendingAlert = Completer<void>();
      await wire.send([2], alert: true);
      await wire.send([3], alert: true);
      expect(cloud.alerts, 3);
      final closing = wire.close(erase: true);
      gate.complete();
      await closing;
      expect(cloud.alerts, 3);
      expect(cloud.records, isEmpty);
    },
  );

  test('a missed push is recovered by a fresh query and reminders target only the pending review', () async {
    await connect();
    phone.lock();
    now = now.add(const Duration(seconds: 46));
    mac.tick(push: true);
    await Future<void>.delayed(Duration.zero);
    review = 'pending';
    mac.publish(alert: true);
    await mac.flush();
    expect(cloud.alerts, 1);
    cloud.records.remove('watch/${mac.room}/2');
    mac.remind('done');
    await mac.flush();
    expect(cloud.alerts, 1);
    mac.remind('pending');
    await mac.flush();
    expect(cloud.alerts, 2);
    cloud.records.remove('watch/${mac.room}/2');
    await phone.unlock();
    await Future<void>.delayed(const Duration(milliseconds: 70));
    expect(phone.remote, isNull);
    // An offline, idle Mac would normally poll at 20s. With a pending
    // approval it sees this foreground query on the next 2s poll.
    now = now.add(const Duration(seconds: 2));
    mac.tick();
    await pump();
    phone.tick(push: true);
    await pump();
    expect(phone.currentStatus, isTrue);
    expect(watchJson(phone.remote!['review'])['id'], 'pending');
    expect(dispatched, isEmpty);
    mac.remind('pending');
    await mac.flush();
    expect(cloud.alerts, 2);
    phone.lock();
    now = now.add(const Duration(seconds: 46));
    mac.remind('pending');
    review = null;
    await mac.flush();
    expect(cloud.alerts, 2);
    expect(dispatched, isEmpty);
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
