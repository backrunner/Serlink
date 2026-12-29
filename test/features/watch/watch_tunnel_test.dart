import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/watch/application/watch_tunnel.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';

import 'watch_fixtures.dart';
import 'watch_live_fixtures.dart';

void main() {
  late String id;
  late DateTime now;
  late WatchTunnel mac, phone;
  late LiveFixtureWire fromMac, fromPhone;
  late WatchPair sender;
  late List<WatchJson> onMac;
  late Completer<void> ready;
  Future<void> settle() => Future<void>.delayed(Duration.zero);
  Future<void> start() async {
    expect(await mac.challenge(), isTrue);
    mac.accept();
    await ready.future.timeout(const Duration(seconds: 1));
    expect(mac.ready && phone.ready, isTrue);
  }

  setUp(() async {
    now = DateTime.now();
    final pair = await pairDevices(now, TestSigner());
    id = watchId();
    fromMac = LiveFixtureWire();
    fromPhone = LiveFixtureWire();
    sender = pair.phone.pair;
    mac = WatchTunnel(id, pair.mac.pair, fromMac, () => now);
    phone = WatchTunnel(id, sender, fromPhone, () => now);
    onMac = [];
    ready = Completer<void>();
    mac.messages.listen(onMac.add);
    phone.messages.listen((data) {
      if (data['op'] == 'ready') ready.complete();
    });
    fromPhone.forward = mac.receive;
    fromMac.forward = phone.receive;
    addTearDown(() {
      mac.close(send: false);
      phone.close(send: false);
      sender.close();
      pair.mac.pair.close();
    });
  });

  test(
    'requires a live challenge, ignores duplicate input and closes on a gap',
    () async {
      phone.write([1, 2, 3]);
      phone.resize(12, 34);
      expect(fromPhone.frames, isEmpty);
      await start();
      phone.resize(5000, 0);
      await settle();
      expect(onMac.single['columns'], 400);
      expect(onMac.single['rows'], 2);
      mac.receive(fromPhone.frames.last);
      await settle();
      expect(onMac, hasLength(1));
      fromPhone.forward = null;
      phone.resize(30, 12);
      phone.resize(32, 24);
      await settle();
      mac.receive(fromPhone.frames.last);
      await mac.done.timeout(const Duration(seconds: 1));
      await phone.done.timeout(const Duration(seconds: 1));
      expect(onMac, hasLength(1));
    },
  );

  test(
    'a new physical connection cannot inherit a session or buffered input',
    () async {
      await start();
      final count = fromPhone.frames.length;
      phone.write(utf8.encode('private'));
      fromPhone.connection = Object();
      expect(phone.ready, isFalse);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(fromPhone.frames, hasLength(count));
      expect(onMac, isEmpty);
      phone.close();
      expect(fromPhone.frames, hasLength(count));
    },
  );

  for (final failure in ['stale', 'invalid', 'overflow']) {
    test('close before delivering $failure terminal input', () async {
      await start();
      if (failure == 'overflow') {
        phone.write(List.filled(4097, 0));
      } else {
        fromPhone.forward = null;
        phone.resize(50, 10);
        await settle();
        final bytes = fromPhone.frames.last.toList();
        if (failure == 'stale') {
          now = now.add(const Duration(seconds: 9));
        } else {
          bytes.last ^= 1;
        }
        mac.receive(bytes);
      }
      await mac.done.timeout(const Duration(seconds: 1));
      expect(onMac, isEmpty);
    });
  }
  test('frames for a different terminal cannot be spliced into it', () async {
    await start();
    mac.receive(
      await sender.seal({
        'type': 'live',
        'session': watchId(),
        'seq': 2,
        'issued': now.millisecondsSinceEpoch,
        'op': 'bytes',
        'data': watchEncode([66]),
      }),
    );
    await settle();
    expect(onMac, isEmpty);
    expect(mac.ready, isTrue);
    phone.resize(80, 24);
    await settle();
    expect(onMac.single['op'], 'resize');
  });
}
