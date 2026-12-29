import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';

import 'watch_fixtures.dart';

void main() {
  late DateTime now;
  late TestSigner signer;
  setUp(() {
    now = DateTime.utc(2026, 12, 29);
    signer = TestSigner();
  });

  test('Worker registrations are private to each endpoint after restoring the pair', () async {
    final room = watchId(24);
    final signal = watchId(24);
    final key = watchId(32);
    final mac = await WatchRoute.ticketFor(
      key,
      room,
      workerSide: WatchSide.mac,
    );
    final phone = await WatchRoute.ticketFor(
      key,
      room,
      workerSide: WatchSide.phone,
    );
    expect(mac, isNot(phone));
    expect(mac, isNot(await WatchRoute.ticketFor(key, room)));
    final route = WatchRoute(
      room: room,
      relay: 'wss://relay.example.org:443',
      ticket: mac,
      worker: true,
      relayAlertRoom: signal,
    );
    await expectLater(
      WatchOffer.create(route, now),
      throwsA(isA<WatchException>()),
    );
    await expectLater(
      WatchOffer.create(route, now, phoneTicket: mac),
      throwsA(isA<WatchException>()),
    );
    final offer = await WatchOffer.create(route, now, phoneTicket: phone);
    final scanned = WatchInvitation.read(offer.invitation.qr, now);
    expect(scanned.route.ticket, phone);
    expect(scanned.route.alertRoom, signal);
    expect(jsonEncode(scanned.route.toJson()), isNot(contains(mac)));
    expect(jsonEncode(scanned.route.toJson()), isNot(contains(key)));
    offer.close();
    final clients = await pairDevices(
      now,
      signer,
      route: route,
      phoneTicket: phone,
    );
    expect(clients.phone.code, clients.mac.code);
    for (final client in [clients.phone, clients.mac]) {
      final data = await client.pair.serialize('partition');
      final isMac = client.pair.side == WatchSide.mac;
      expect(utf8.decode(data), isNot(contains(isMac ? phone : mac)));
      expect(utf8.decode(data), isNot(contains(key)));
      final restored = WatchPair.restore(data, client.pair.side, 'partition');
      final local = restored.route;
      expect(local.worker, isTrue);
      expect(local.ticket, isMac ? mac : phone);
      expect(local.alertRoom, signal);
      final proof = await local.authorization(client.pair.side, now);
      expect(proof, startsWith('Serlink-V2 ${now.millisecondsSinceEpoch}.'));
      expect(proof, isNot(contains(local.ticket!)));
      expect(proof, isNot(await local.authorization(client.pair.side, now)));
      client.pair.close();
      restored.close();
    }
  });

  test(
    'only locally entered HTTPS origins can be converted to secure WebSockets',
    () {
      expect(
        WatchRoute.normalizeRelay(' https://My-Room.Example.org/ '),
        'wss://my-room.example.org',
      );
      expect(
        WatchRoute.normalizeRelay('wss://[::1]:9443/'),
        'wss://[::1]:9443',
      );
      for (final url in [
        'ws://example.org',
        'http://example.org',
        'https://example.org/room',
        'wss://admin:pw@example.org',
        'wss://example.org:0',
        'wss://example.org:65536',
        'wss://./',
        'https://example.org/..',
        'https://example.org#token',
        'https://example.org?secret',
        'https://a%2fb',
        'wss://example..org',
        'wss://@example.org',
        'wss://example.org/\nother',
        'wss://example.org//',
      ]) {
        expect(WatchRoute.normalizeRelay(url), isNull, reason: url);
      }
      final room = watchId(24);
      expect(
        () => WatchRoute(
          room: room,
          relay: 'wss://example.org',
          ticket: watchId(32),
          relayAlertRoom: room,
        ),
        throwsA(isA<WatchException>()),
      );
      expect(() => watchDecode('x'), throwsA(isA<WatchException>()));
    },
  );

  test(
    'both devices see the same comparison and open only peer frames',
    () async {
      final peers = await pairDevices(now, signer);
      expect(peers.mac.code, matches(r'^\d{8}$'));
      expect(peers.mac.code, peers.phone.code);
      final data = await peers.mac.pair.seal({'test': 'sensitive action'});
      expect(
        utf8.decode(data, allowMalformed: true),
        isNot(contains('sensitive action')),
      );
      expect(await peers.phone.pair.open(data), {'test': 'sensitive action'});
      await expectLater(peers.mac.pair.open(data), throwsA(anything));
      final unrelated = await pairDevices(now, signer);
      await expectLater(unrelated.phone.pair.open(data), throwsA(anything));
      data[16] ^= 1;
      await expectLater(peers.phone.pair.open(data), throwsA(anything));
      peers.mac.pair.close();
      await expectLater(
        peers.mac.pair.seal({}),
        throwsA(isA<WatchException>()),
      );
    },
  );

  test(
    'room ticket is bound to a room and no relay operator key is shared',
    () async {
      final room = watchId(24);
      final secret = watchId(32);
      final ticket = await WatchRoute.ticketFor(secret, room);
      expect(await WatchRoute.ticketFor(secret, watchId(24)), isNot(ticket));
      final route = WatchRoute(
        room: room,
        relay: 'wss://relay.example.org:9443',
        ticket: ticket,
      );
      final offer = await WatchOffer.create(route, now);
      expect(
        jsonEncode(offer.invitation.route.toJson()),
        isNot(contains(secret)),
      );
      final peers = await pairDevices(now, signer, route: route);
      expect(peers.mac.code, peers.phone.code);
      for (final url in [
        'ws://relay',
        'https://relay',
        'wss://a:b@relay',
        'wss://relay/route',
        'wss://relay?debug',
        'wss://relay#x',
        'wss://',
        'wss://a b',
      ]) {
        expect(WatchRoute.validRelay(url), isFalse, reason: url);
      }
    },
  );

  test(
    'expired, malformed and wrong-room invitations are not accepted',
    () async {
      final offer = await WatchOffer.create(WatchRoute(room: watchId(24)), now);
      expect(
        () => WatchInvitation.read(
          offer.invitation.qr,
          now.add(watchInvitationLifetime),
        ),
        throwsA(isA<WatchException>()),
      );
      expect(
        () => WatchInvitation.read('secret', now),
        throwsA(isA<WatchException>()),
      );
      final other = await pairDevices(now, signer);
      await expectLater(
        offer.accept(other.phone.join, now, signer),
        throwsA(isA<WatchException>()),
      );
    },
  );

  test('the enrollment signature is bound to both the invitation and the phone key', () async {
    final route = WatchRoute(room: watchId(24));
    final offer = await WatchOffer.create(route, now);
    final other = await WatchOffer.create(route, now);
    final key = await signer.generate();
    final candidate = await WatchCandidate.scan(
      offer.invitation,
      publicKey: key.publicKey,
      keyHandle: key.handle,
      crypto: signer,
      reason: 'pair',
    );
    await expectLater(
      other.accept(candidate.join, now, signer),
      throwsA(isA<WatchException>()),
    );
    await expectLater(
      offer.accept({...candidate.join, 'phone': watchId(32)}, now, signer),
      throwsA(isA<WatchException>()),
    );
    final mac = await offer.accept(candidate.join, now, signer);
    expect(mac.code, candidate.code);
    mac.pair.close();
    candidate.pair.close();
    offer.close();
    other.close();
  });

  test('keychain entries are side- and vault-specific', () async {
    final peers = await pairDevices(now, signer);
    final saved = await peers.mac.pair.serialize('vault A');
    final restored = WatchPair.restore(saved, WatchSide.mac, 'vault A');
    expect(await restored.open(await peers.phone.pair.seal({'read': true})), {
      'read': true,
    });
    expect(
      () => WatchPair.restore(saved, WatchSide.mac, 'vault B'),
      throwsA(isA<WatchException>()),
    );
    expect(
      () => WatchPair.restore(saved, WatchSide.phone, 'vault A'),
      throwsA(isA<WatchException>()),
    );
  });

  test(
    'a signed one-shot decision is bound to content, epoch, room and deadline',
    () async {
      final peers = await pairDevices(now, signer);
      final gate = WatchIntentGate();
      Future<WatchJson> issue() => WatchIntent.sign(
        pair: peers.phone.pair,
        crypto: signer,
        epoch: gate.epoch,
        previous: null,
        action: WatchAction.allow,
        arguments: {'digest': 'fixed'},
        now: now,
        reason: 'test',
        id: watchId(),
      );
      Future<WatchIntent> send(WatchJson payload) =>
          gate.consume(peers.mac.pair, signer, payload, () => now);
      final signed = await issue();
      final tampered = {
        ...signed,
        'data': watchEncode(
          utf8.encode(
            utf8
                .decode(watchDecode(signed['data']))
                .replaceAll('fixed', 'changed'),
          ),
        ),
      };
      await expectLater(send(tampered), throwsA(isA<WatchException>()));
      expect((await send(signed)).action, WatchAction.allow);
      await expectLater(send(signed), throwsA(isA<WatchException>()));
      final prior = await issue();
      gate.reset();
      await expectLater(send(prior), throwsA(isA<WatchException>()));
      final old = await issue();
      now = now.add(watchIntentLifetime);
      await expectLater(send(old), throwsA(isA<WatchException>()));
      final concurrent = await issue();
      final results = await Future.wait([
        for (var i = 0; i < 3; i++)
          send(concurrent).then((_) => true, onError: (Object _) => false),
      ]);
      expect(results.where((ok) => ok), hasLength(1));
    },
  );
}
