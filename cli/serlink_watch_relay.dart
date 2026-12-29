// Loopback-only relay. Publish through an authenticated TLS reverse proxy
// with WebSocket upgrades. See docs/watch.md for up-front setup and limits.
import 'dart:async';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import 'package:serlink/features/watch/domain/watch_protocol.dart';

Future<void> main(List<String> arguments) async {
  final key = Platform.environment['SERLINK_RELAY_KEY'];
  final port = int.tryParse(Platform.environment['PORT'] ?? '8789');
  if (key == null ||
      port == null ||
      port < 1 ||
      port > 65535 ||
      arguments.isNotEmpty) {
    stderr.writeln(
      'Set SERLINK_RELAY_KEY (32 bytes, unpadded base64url) and optionally PORT.',
    );
    exitCode = 64;
    return;
  }
  try {
    watchDecode(key, length: 32);
  } on Object {
    stderr.writeln('Invalid relay key format.');
    exitCode = 64;
    return;
  }
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  WatchRelay(key).serve(server);
  stdout.writeln('Serlink relay listening on loopback port ${server.port}.');
}

/// No account database, plaintext, routing queries, push credentials or
/// message history. A disconnected peer must re-fetch state from its Mac.
class WatchRelay {
  WatchRelay(this._key);
  final String _key;
  final _clients = <String, WebSocket?>{};
  static final _path = RegExp(r'^/watch/v1/([a-zA-Z0-9_-]{32})/(phone|mac)$');

  void serve(HttpServer server) {
    server.idleTimeout = const Duration(seconds: 12);
    server.listen(
      (request) => unawaited(_handle(request)),
      onError: (Object _) {},
    );
  }

  Future<void> _handle(HttpRequest request) async {
    try {
      final match = _path.firstMatch(request.uri.path);
      final bearer = request.headers[HttpHeaders.authorizationHeader];
      if (request.method != 'GET' ||
          match == null ||
          request.uri.hasQuery ||
          request.headers['origin'] != null ||
          !WebSocketTransformer.isUpgradeRequest(request) ||
          bearer == null ||
          bearer.length != 1 ||
          !bearer.single.startsWith('Bearer ') ||
          bearer.single.length != 50 ||
          Mac(bearer.single.substring(7).codeUnits) !=
              Mac((await WatchRoute.ticketFor(_key, match[1]!)).codeUnits)) {
        request.response.statusCode = HttpStatus.forbidden;
        await request.response.close();
        return;
      }
      final room = match[1]!;
      final side = match[2]!;
      final id = '$room/$side';
      final peer = '$room/${side == 'mac' ? 'phone' : 'mac'}';
      if (_clients.containsKey(id) || _clients.length >= 256) {
        request.response.statusCode = HttpStatus.conflict;
        await request.response.close();
        return;
      }
      _clients[id] = null;
      try {
        final ws = await WebSocketTransformer.upgrade(
          request,
          compression: CompressionOptions.compressionOff,
          maxPayloadLength: watchMaxFrame,
        );
        ws.pingInterval = const Duration(seconds: 15);
        _clients[id] = ws;
        final rate = Stopwatch()..start();
        var count = 0;
        var bytes = 0;
        await for (final Object? message in ws) {
          if (rate.elapsedMilliseconds >= 1000) {
            count = 0;
            bytes = 0;
            rate.reset();
          }
          if (message is! List<int> ||
              message.isEmpty ||
              ++count > 64 ||
              (bytes += message.length) > 512 * 1024) {
            await ws.close(WebSocketStatus.policyViolation);
            break;
          }
          _clients[peer]?.add(message);
        }
      } finally {
        _clients.remove(id);
      }
    } on Object {
      // Do not log URLs, authorization headers or peer-supplied data.
      try {
        await request.response.close();
      } on Object {
        // Already closed or upgraded.
      }
    }
  }
}
