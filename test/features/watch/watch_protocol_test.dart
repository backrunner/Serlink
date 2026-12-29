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
