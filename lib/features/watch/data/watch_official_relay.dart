import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/watch_protocol.dart';

/// Transport credentials only. The pairing keys are generated on the devices.
final class OfficialWatchRoom {
  OfficialWatchRoom({
    required this.room,
    required this.mac,
    required this.phone,
  }) {
    watchDecode(room, length: 24);
    watchDecode(mac, length: 32);
    watchDecode(phone, length: 32);
    if (mac == phone) throw const WatchException('officialRelay');
  }

  final String room;
  final String mac;
  final String phone;
}

typedef WatchRoomIssuer = Future<OfficialWatchRoom> Function();

/// Called only on the Mac after the user requests a QR code. No parameters,
/// cookies, device IDs or key material are sent to the issuer.
Future<OfficialWatchRoom> requestOfficialWatchRoom() async {
  final client = HttpClient()
    ..autoUncompress = false
    ..connectionTimeout = const Duration(seconds: 7);
  try {
    return await _request(client).timeout(const Duration(seconds: 10));
  } on WatchException catch (error) {
    if (error.code == 'relayBusy') rethrow;
    throw const WatchException('officialRelay');
  } on Object {
    // Do not surface the response body, headers or network exceptions.
    throw const WatchException('officialRelay');
  } finally {
    client.close(force: true);
  }
}

Future<OfficialWatchRoom> _request(HttpClient client) async {
  final request = await client.postUrl(
    Uri.https(WatchRoute.officialHost, '/watch/v2/rooms'),
  );
  request
    ..followRedirects = false
    ..contentLength = 0
    ..headers.set('X-Serlink-Enroll', '2')
    ..headers.set(HttpHeaders.acceptHeader, 'application/json')
    ..headers.set(HttpHeaders.acceptEncodingHeader, 'identity')
    ..headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  final response = await request.close();
  if (response.statusCode == HttpStatus.tooManyRequests) {
    throw const WatchException('relayBusy');
  }
  const limit = 1024;
  if (response.statusCode != HttpStatus.created ||
      response.headers.contentType?.mimeType != 'application/json' ||
      response.contentLength > limit) {
    throw const WatchException('officialRelay');
  }
  final bytes = <int>[];
  await for (final chunk in response) {
    if (bytes.length + chunk.length > limit) {
      throw const WatchException('officialRelay');
    }
    bytes.addAll(chunk);
  }
  final data = watchJson(jsonDecode(utf8.decode(bytes)));
  if (data.length != 4 || watchInt(data['version']) != 2) {
    throw const WatchException('officialRelay');
  }
  return OfficialWatchRoom(
    room: watchString(data['room']),
    mac: watchString(data['mac']),
    phone: watchString(data['phone']),
  );
}
