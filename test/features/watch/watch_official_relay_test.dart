import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/watch/data/watch_official_relay.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';

/// Capture the exact production URL, then send only to the loopback fixture.
/// The app itself has no configurable ticket issuer or trust override.
class _Loopback extends HttpOverrides {
  _Loopback(this.port);
  final int port;
  final urls = <Uri>[];
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _Client(super.createHttpClient(context), this);
}

class _Client implements HttpClient {
  _Client(this.client, this.loopback);
  final HttpClient client;
  final _Loopback loopback;
  @override
  set connectionTimeout(Duration? value) => client.connectionTimeout = value;
  @override
  set autoUncompress(bool value) => client.autoUncompress = value;
  @override
  void close({bool force = false}) => client.close(force: force);
  @override
  Future<HttpClientRequest> postUrl(Uri url) {
    loopback.urls.add(url);
    return client.postUrl(Uri.http('127.0.0.1:${loopback.port}', url.path));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final data = <String, Object>{
    'version': 2,
    'room': watchId(24),
    'mac': watchId(32),
    'phone': watchId(32),
  };

  Future<OfficialWatchRoom> request(
    String body, {
    int status = 201,
    bool json = true,
    bool chunked = false,
  }) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final network = _Loopback(server.port);
    var calls = 0;
    server.listen((req) async {
      calls++;
      expect(req.method, 'POST');
      expect(req.headers.value('X-Serlink-Enroll'), '2');
      expect(req.headers.value('authorization'), isNull);
      expect(req.headers.value('cookie'), isNull);
      expect(req.headers.value('accept-encoding'), 'identity');
      expect(req.contentLength, 0);
      await req.drain<void>();
      final response = req.response;
      response.statusCode = status;
      if (status == 303) response.headers.set('location', '/redirect');
      response.headers.contentType = json ? ContentType.json : ContentType.text;
      final bytes = utf8.encode(body);
      if (!chunked) response.contentLength = bytes.length;
      response.add(bytes);
      await response.close();
    });
    try {
      return await HttpOverrides.runWithHttpOverrides(
        requestOfficialWatchRoom,
        network,
      );
    } finally {
      await server.close(force: true);
      expect(calls, 1);
      expect(
        network.urls.single.toString(),
        'https://relay.serlink.alkinum.com/watch/v2/rooms',
      );
    }
  }

  test(
    'fixed HTTPS issuer needs neither a credential nor an identifier',
    () async {
      final result = await request(jsonEncode(data), chunked: true);
      expect(result.room, data['room']);
      expect(result.mac, data['mac']);
      expect(result.phone, data['phone']);
    },
  );

  test('never follows redirects, accepts an alternate origin or exposes error bodies', () async {
    final error = throwsA(
      isA<WatchException>().having((e) => e.code, 'code', 'officialRelay'),
    );
    for (final status in [200, 303, 401, 503]) {
      await expectLater(request(jsonEncode(data), status: status), error);
    }
    await expectLater(request(jsonEncode(data), json: false), error);
    await expectLater(request('invalid json'), error);
    for (final chunked in [false, true]) {
      await expectLater(
        request(jsonEncode(data) + ' ' * 1024, chunked: chunked),
        error,
      );
    }
    for (final patch in [
      {'version': 1},
      {'relay': 'wss://example.org'},
      {'room': watchId(23)},
      {'mac': watchId(31)},
      {'mac': data['phone']},
      {'phone': null},
      {'phone': '${data['phone']}='},
    ]) {
      await expectLater(request(jsonEncode({...data, ...patch})), error);
    }
    await expectLater(
      request('busy', status: 429),
      throwsA(isA<WatchException>().having((e) => e.code, 'code', 'relayBusy')),
    );
  });

  test('only the exact v2 endpoint is labeled official', () {
    bool official(String address, {bool worker = true}) => WatchRoute(
      relay: address,
      worker: worker,
      room: watchId(24),
      ticket: watchId(32),
    ).official;
    expect(official(WatchRoute.officialRelay), isTrue);
    expect(official(WatchRoute.officialRelay, worker: false), isFalse);
    expect(official('${WatchRoute.officialRelay}.example.org'), isFalse);
    expect(official('${WatchRoute.officialRelay}:8443'), isFalse);
  });
}
