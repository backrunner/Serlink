import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/watch/data/watch_wire.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';

import '../../../cli/serlink_watch_relay.dart';
import 'watch_fixtures.dart';
import 'watch_tls_fixture.dart';

void main() {
  test('real WSS clients reject an untrusted TLS peer and redirects and exchange binary traffic', () async {
    final (tls, trust) = await watchTestCertificates();
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      tls,
    );
    final redirect = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      tls,
    );
    final key = watchId(32);
    final room = watchId(24);
    final ticket = await WatchRoute.ticketFor(key, room);
    WatchRoute route(int port) =>
        WatchRoute(room: room, relay: 'wss://127.0.0.1:$port', ticket: ticket);
    WatchRelay(key).serve(server);
    var redirects = 0;
    redirect.listen((req) {
      redirects++;
      req.response.redirect(
        Uri.parse('https://127.0.0.1:${server.port}${req.uri.path}'),
      );
    }, onError: (Object _) {});
    final wires = <RelayWatchWire>[];
    addTearDown(() async {
      for (final wire in wires) {
        await wire.close();
      }
      await server.close(force: true);
      await redirect.close(force: true);
    });
    RelayWatchWire wire(int port, WatchSide side) {
      final wire = RelayWatchWire(route(port), side);
      wires.add(wire);
      return wire;
    }

    await expectLater(
      wire(server.port, WatchSide.mac).refresh(),
      throwsA(isA<WatchException>()),
    );
    final zone = Zone.current;
    await HttpOverrides.runZoned(() async {
      final probe = HttpClient(context: trust);
      final r = await probe.getUrl(
        Uri.parse('https://127.0.0.1:${server.port}/check'),
      );
      expect((await r.close()).statusCode, 403);
      probe.close(force: true);
      await expectLater(
        wire(redirect.port, WatchSide.mac).refresh(),
        throwsA(isA<WatchException>()),
      );
      expect(redirects, 1);
      final mac = wire(server.port, WatchSide.mac);
      final phone = wire(server.port, WatchSide.phone);
      await mac.refresh();
      await phone.refresh();
      final received = phone.incoming.first.timeout(const Duration(seconds: 4));
      await mac.send([1, 2, 3]);
      expect(await received, [1, 2, 3]);
      final reply = mac.incoming.first.timeout(const Duration(seconds: 4));
      final socket = phone.connection!;
      phone.sendLive(socket, [2, 3, 4]);
      expect(await reply, [2, 3, 4]);
      await phone.close();
      expect(
        () => phone.sendLive(socket, [2, 3]),
        throwsA(isA<WatchException>()),
      );
    }, createHttpClient: (_) => zone.run(() => HttpClient(context: trust)));
  }, skip: !File('/usr/bin/openssl').existsSync());

  test(
    'loopback upstream requires a room ticket and only forwards to that peer',
    () async {
      final key = watchId(32);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      WatchRelay(key).serve(server);
      final sockets = <WebSocket>[];
      addTearDown(() async {
        for (final socket in sockets) {
          unawaited(socket.close().then<void>((_) {}));
        }
        await server.close(force: true);
      });
      final room = watchId(24);
      final ticket = await WatchRoute.ticketFor(key, room);
      Future<WebSocket> connect(
        String id,
        String side,
        String credential, {
        bool browser = false,
      }) async {
        final ws = await WebSocket.connect(
          'ws://127.0.0.1:${server.port}/watch/v1/$id/$side',
          headers: {
            'Authorization': 'Bearer $credential',
            if (browser) 'Origin': 'https://example.com',
          },
        );
        sockets.add(ws);
        return ws;
      }

      await expectLater(
        connect(room, 'mac', watchId(32)),
        throwsA(isA<WebSocketException>()),
      );
      await expectLater(
        connect(watchId(24), 'mac', ticket),
        throwsA(isA<WebSocketException>()),
      );
      await expectLater(
        connect(room, 'mac', ticket, browser: true),
        throwsA(isA<WebSocketException>()),
      );
      final mac = await connect(room, 'mac', ticket);
      await expectLater(
        connect(room, 'mac', ticket),
        throwsA(isA<WebSocketException>()),
      );
      final phone = await connect(room, 'phone', ticket);
      final pair = await pairDevices(DateTime.now(), TestSigner());
      final sealed = await pair.mac.pair.seal({'read': 'uptime'});
      mac.add(sealed);
      final frame =
          await phone.first.timeout(const Duration(seconds: 2)) as Uint8List;
      expect(await pair.phone.pair.open(frame), {'read': 'uptime'});
    },
  );
}
