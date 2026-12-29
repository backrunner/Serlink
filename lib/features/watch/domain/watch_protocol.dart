import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

typedef WatchJson = Map<String, Object?>;

// Keep a frame small enough to review on a phone. No vault records, usernames
// or transport credentials belong in the cleartext routing header.
const watchMaxFrame = 128 * 1024;
const watchMaxBody = 92 * 1024;
const watchInvitationLifetime = Duration(minutes: 3);
const watchIntentLifetime = Duration(seconds: 60);
const watchClockTolerance = Duration(seconds: 15);

enum WatchSide { mac, phone }

enum WatchAction {
  allow,
  deny,
  activate,
  inspect,
  assign,
  stop,
  takeover,
  manual,
  terminal,
  disconnect;

  // A user must still be able to interrupt the watch when a previous
  // receipt was lost. These actions cannot submit a command.
  bool get interrupts => this == stop || this == takeover || this == disconnect;
}

class WatchException implements Exception {
  const WatchException(this.code);
  final String code;
  @override
  String toString() => 'WatchException($code)';
}

String watchEncode(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

Uint8List watchDecode(Object? encoded, {int? length}) {
  if (encoded is! String ||
      encoded.length % 4 == 1 ||
      !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(encoded)) {
    throw const WatchException('frame');
  }
  final bytes = base64Url.decode(base64Url.normalize(encoded));
  if ((length != null && bytes.length != length) ||
      watchEncode(bytes) != encoded) {
    throw const WatchException('frame');
  }
  return bytes;
}

String watchId([int size = 18]) {
  final random = Random.secure();
  return watchEncode(List<int>.generate(size, (_) => random.nextInt(256)));
}

String watchDigest(Object? data) => watchEncode(
  const DartSha256().hashSync(utf8.encode(jsonEncode(data))).bytes,
);

WatchJson watchJson(Object? value) {
  if (value is! WatchJson) throw const WatchException('frame');
  return value;
}

String watchString(Object? value, {int limit = 128}) {
  if (value is! String || value.isEmpty || value.length > limit) {
    throw const WatchException('frame');
  }
  return value;
}

int watchInt(Object? value) {
  if (value is! int) throw const WatchException('frame');
  return value;
}

bool watchFresh(int issued, DateTime now, Duration age) {
  final difference = now.millisecondsSinceEpoch - issued;
  return difference >= -watchClockTolerance.inMilliseconds &&
      difference < age.inMilliseconds;
}

/// A Worker invitation contains only the phone's role ticket. The two
/// devices persist their own credential, never the operator's root secret.
class WatchRoute {
  WatchRoute({
    required this.room,
    this.relay,
    this.ticket,
    this.worker = false,
    this.relayAlertRoom,
  }) {
    watchDecode(room, length: 24);
    if (relay == null && ticket == null && !worker && relayAlertRoom == null) {
      return;
    }
    if (relay == null || ticket == null || !validRelay(relay!)) {
      throw const WatchException('relay');
    }
    watchDecode(ticket, length: 32);
    if (relayAlertRoom != null) {
      watchDecode(relayAlertRoom, length: 24);
      if (relayAlertRoom == room) throw const WatchException('relay');
    }
  }

  static const officialHost = 'relay.serlink.alkinum.com';
  static const officialRelay = 'wss://$officialHost';
  bool get official => worker && relay == officialRelay;

  static bool validRelay(String address) {
    // Reject ambiguous authorities and paths before Uri normalizes them.
    if (address.length > 384) return false;
    final origin = RegExp(
      r'^wss://([A-Za-z0-9.-]+|\[[0-9A-Fa-f:.]+\])(?::([0-9]{1,5}))?/?$',
    ).firstMatch(address);
    if (origin == null) return false;
    // Dart treats :0 as the default for schemes other than HTTP(S).
    final port = origin[2];
    if (port != null && (int.parse(port) == 0 || int.parse(port) > 65535)) {
      return false;
    }
    final url = Uri.tryParse(address);
    if (url == null || url.host.isEmpty) return false;
    if (origin[1]!.startsWith('[')) return true;
    return url.host.length <= 253 &&
        url.host
            .split('.')
            .every(
              (label) =>
                  label.isNotEmpty &&
                  label.length <= 63 &&
                  !label.startsWith('-') &&
                  !label.endsWith('-'),
            );
  }

  // Wrangler prints an HTTPS origin. Only convert the scheme for a secure
  // origin entered locally. Invitations always require an explicit WSS URL.
  static String? normalizeRelay(String address) {
    final value = address.trim().replaceFirst(RegExp('^https://'), 'wss://');
    if (!validRelay(value)) return null;
    final uri = Uri.parse(value);
    return 'wss://${uri.authority}';
  }

  final String room;
  final String? relay;
  final String? ticket;
  final bool worker;
  final String? relayAlertRoom;
  bool get cloud => relay == null;
  String? get alertRoom => cloud ? room : relayAlertRoom;

  static Future<String> _mac(String key, String message) async {
    final secret = SecretKey(watchDecode(key, length: 32));
    try {
      return watchEncode(
        (await Hmac.sha256().calculateMac(
          utf8.encode(message),
          secretKey: secret,
        )).bytes,
      );
    } finally {
      secret.destroy();
    }
  }

  static Future<String> ticketFor(
    String key,
    String room, {
    WatchSide? workerSide,
  }) => _mac(
    key,
    workerSide == null
        ? 'serlink-watch-relay/v1/$room'
        : 'serlink-watch-relay/v2/$room/${workerSide.name}',
  );

  Future<String> authorization(WatchSide side, DateTime now) async {
    if (cloud) throw const WatchException('relay');
    if (!worker) return 'Bearer $ticket';
    final endpoint = Uri.parse(relay!);
    final host = endpoint.replace(scheme: 'https').authority;
    final time = now.millisecondsSinceEpoch;
    final nonce = watchId();
    final proof = await _mac(
      ticket!,
      'serlink-watch-connect/v2/$host/$room/${side.name}/$time/$nonce',
    );
    return 'Serlink-V2 $time.$nonce.$proof';
  }

  WatchJson toJson() => {
    'room': room,
    if (!cloud) ...{'relay': relay, 'ticket': ticket},
    if (worker) 'worker': true,
    if (relayAlertRoom != null) 'alerts': relayAlertRoom,
  };
  factory WatchRoute.fromJson(WatchJson json) => WatchRoute(
    room: watchString(json['room']),
    relay: json['relay'] as String?,
    ticket: json['ticket'] as String?,
    worker: json['worker'] as bool? ?? false,
    relayAlertRoom: json['alerts'] as String?,
  );
}

class WatchInvitation {
  WatchInvitation._(this.route, this.publicKey, this.issued);
  static const _prefix = 'serlink-watch:1:';
  final WatchRoute route;
  final String publicKey;
  final int issued;
  bool active(DateTime now) => watchFresh(issued, now, watchInvitationLifetime);
  String get qr =>
      _prefix +
      watchEncode(
        utf8.encode(
          jsonEncode({...route.toJson(), 'mac': publicKey, 'issued': issued}),
        ),
      );
  static WatchInvitation read(String qr, DateTime now) {
    if (qr.length > 1400 || !qr.startsWith(_prefix)) {
      throw const WatchException('invitation');
    }
    final data = watchJson(
      jsonDecode(utf8.decode(watchDecode(qr.substring(_prefix.length)))),
    );
    final result = WatchInvitation._(
      WatchRoute.fromJson(data),
      watchString(data['mac']),
      watchInt(data['issued']),
    );
    watchDecode(result.publicKey, length: 32);
    if (result.qr != qr || !result.active(now)) {
      throw const WatchException('invitation');
    }
    return result;
  }
}

/// The QR authenticates the Mac's ephemeral public key. The user must also
/// compare the transcript on both screens before the Mac saves any phone key.
/// A photograph alone does not contain a decryption or approval key.
class WatchOffer {
  WatchOffer._(this.invitation, this._key, this._macRoute);
  final WatchRoute _macRoute;
  final WatchInvitation invitation;
  final SimpleKeyPair _key;

  static Future<WatchOffer> create(
    WatchRoute route,
    DateTime now, {
    String? phoneTicket,
  }) async {
    if (route.worker != (phoneTicket != null) ||
        route.worker && phoneTicket == route.ticket) {
      throw const WatchException('relay');
    }
    final publicRoute = route.worker
        ? WatchRoute(
            room: route.room,
            relay: route.relay,
            ticket: phoneTicket,
            worker: true,
            relayAlertRoom: route.relayAlertRoom,
          )
        : route;
    final key = await X25519().newKeyPair();
    return WatchOffer._(
      WatchInvitation._(
        publicRoute,
        watchEncode((await key.extractPublicKey()).bytes),
        now.millisecondsSinceEpoch,
      ),
      key,
      route,
    );
  }

  Future<WatchCandidate> accept(
    WatchJson join,
    DateTime now,
    WatchSigner crypto,
  ) async {
    if (!invitation.active(now) ||
        join['room'] != invitation.route.room ||
        join['type'] != 'join') {
      throw const WatchException('invitation');
    }
    final phone = watchString(join['phone']);
    final signer = watchString(join['signer']);
    watchDecode(phone, length: 32);
    if (!await crypto.verify(
      watchDecode(signer, length: 65),
      _pairingMessage(invitation, phone, signer),
      watchDecode(join['proof'], length: 64),
    )) {
      throw const WatchException('invitation');
    }
    return WatchCandidate._derive(
      invitation,
      _key,
      phone,
      signer,
      null,
      localRoute: _macRoute,
    );
  }

  void close() => _key.destroy();
}

// Prove possession of the signing key before showing anything to the Mac.
// The comparison on both displays still authenticates the user's choice.
Uint8List _pairingMessage(
  WatchInvitation invitation,
  String phone,
  String signer,
) => utf8.encode(
  jsonEncode(['serlink-watch-enroll/v1', invitation.qr, phone, signer]),
);

class WatchCandidate {
  WatchCandidate._(this.pair, this.code, this.join);
  final WatchPair pair;
  final String code;
  final WatchJson join;

  static Future<WatchCandidate> scan(
    WatchInvitation invitation, {
    required Uint8List publicKey,
    required Uint8List keyHandle,
    required WatchSigner crypto,
    required String reason,
  }) async {
    final key = await X25519().newKeyPair();
    try {
      final phone = watchEncode((await key.extractPublicKey()).bytes);
      final signer = watchEncode(publicKey);
      final proof = await crypto.sign(
        keyHandle,
        _pairingMessage(invitation, phone, signer),
        reason,
      );
      final candidate = await _derive(
        invitation,
        key,
        phone,
        signer,
        watchEncode(keyHandle),
      );
      candidate.join['proof'] = watchEncode(proof);
      return candidate;
    } finally {
      key.destroy();
    }
  }

  static Future<WatchCandidate> _derive(
    WatchInvitation invitation,
    SimpleKeyPair key,
    String phone,
    String signer,
    String? handle, {
    WatchRoute? localRoute,
  }) async {
    watchDecode(signer, length: 65); // Secure Enclave P-256 X9.63 public key
    final transcript = ['serlink-watch/v1', invitation.qr, phone, signer];
    final salt = watchDecode(watchDigest(transcript), length: 32);
    final remoteKey = watchDecode(
      handle == null ? phone : invitation.publicKey,
      length: 32,
    );
    final shared = await X25519().sharedSecretKey(
      keyPair: key,
      remotePublicKey: SimplePublicKey(remoteKey, type: KeyPairType.x25519),
    );
    try {
      if ((await shared.extractBytes()).every((b) => b == 0)) {
        throw const WatchException('invitation');
      }
      final root = await Hkdf(hmac: Hmac.sha256(), outputLength: 32).deriveKey(
        secretKey: shared,
        nonce: salt,
        info: utf8.encode('Serlink Watch paired devices v1'),
      );
      final codeBytes = (await Hmac.sha256().calculateMac(
        utf8.encode('Serlink Watch compare v1'),
        secretKey: root,
      )).bytes;
      final code =
          (ByteData.sublistView(Uint8List.fromList(codeBytes)).getUint32(0) %
                  100000000)
              .toString()
              .padLeft(8, '0');
      return WatchCandidate._(
        WatchPair._(localRoute ?? invitation.route, signer, handle, root),
        code,
        {
          'type': 'join',
          'room': invitation.route.room,
          'phone': phone,
          'signer': signer,
        },
      );
    } finally {
      shared.destroy();
    }
  }
}

class WatchPair {
  WatchPair._(this.route, this.signer, this.keyHandle, this._secret);
  final WatchRoute route;
  final String signer;
  final String? keyHandle;
  final SecretKey _secret;
  final _aead = AesGcm.with256bits();
  WatchSide get side => keyHandle == null ? WatchSide.mac : WatchSide.phone;
  bool _closed = false;
  void close() {
    _closed = true;
    _secret.destroy();
  }

  Future<List<int>> serialize(String partition) async => utf8.encode(
    jsonEncode({
      'v': 1,
      ...route.toJson(),
      'signer': signer,
      'key': watchEncode(await _secret.extractBytes()),
      'handle': keyHandle,
      'partition': partition,
    }),
  );

  factory WatchPair.restore(List<int> bytes, WatchSide side, String partition) {
    final row = watchJson(jsonDecode(utf8.decode(bytes)));
    if (row['v'] != 1 ||
        row['partition'] != partition ||
        (side == WatchSide.phone) != (row['handle'] != null)) {
      throw const WatchException('pair');
    }
    watchDecode(row['signer'], length: 65);
    if (row['handle'] != null) watchDecode(row['handle']);
    return WatchPair._(
      WatchRoute.fromJson(row),
      row['signer'] as String,
      row['handle'] as String?,
      SecretKey(watchDecode(row['key'], length: 32)),
    );
  }

  List<int> _context(WatchSide sender) =>
      utf8.encode('serlink-watch/v1/${route.room}/${sender.name}');

  Future<Uint8List> seal(WatchJson message) async {
    final data = utf8.encode(jsonEncode(message));
    if (_closed || data.length > watchMaxBody) {
      throw const WatchException('frame');
    }
    final box = await _aead.encrypt(
      data,
      secretKey: _secret,
      aad: _context(side),
    );
    if (_closed) throw const WatchException('pair');
    return box.concatenation();
  }

  Future<WatchJson> open(List<int> bytes) async {
    if (_closed || bytes.length > watchMaxFrame || bytes.length < 28) {
      throw const WatchException('frame');
    }
    final box = SecretBox.fromConcatenation(
      bytes,
      nonceLength: _aead.nonceLength,
      macLength: _aead.macAlgorithm.macLength,
    );
    final data = await _aead.decrypt(
      box,
      secretKey: _secret,
      aad: _context(side == WatchSide.mac ? WatchSide.phone : WatchSide.mac),
    );
    if (_closed || data.length > watchMaxBody) {
      throw const WatchException('frame');
    }
    return watchJson(jsonDecode(utf8.decode(data)));
  }
}

abstract interface class WatchSigner {
  Future<({Uint8List publicKey, Uint8List handle})> generate();
  Future<Uint8List> sign(Uint8List handle, Uint8List message, String reason);
  Future<bool> verify(
    Uint8List publicKey,
    Uint8List message,
    Uint8List signature,
  );
}

/// The signed bytes are parsed exactly once on the Mac. A new execution
/// epoch on restart, cancellation or scope change invalidates every old intent.
class WatchIntent {
  const WatchIntent._(this.id, this.previous, this.action, this.arguments);
  final String? previous;
  final String id;
  final WatchAction action;
  final WatchJson arguments;

  static Future<WatchJson> sign({
    required WatchPair pair,
    required WatchSigner crypto,
    required String epoch,
    required String? previous,
    required WatchAction action,
    required WatchJson arguments,
    required DateTime now,
    required String reason,
    required String id,
  }) async {
    final message = utf8.encode(
      jsonEncode({
        'purpose': 'serlink-watch-action/v1',
        'room': pair.route.room,
        'epoch': epoch,
        'previous': previous,
        'id': id,
        'issued': now.millisecondsSinceEpoch,
        'action': action.name,
        'args': arguments,
      }),
    );
    if (message.length > 16384) throw const WatchException('frame');
    final proof = await crypto.sign(
      watchDecode(pair.keyHandle),
      message,
      reason,
    );
    return {
      'type': 'intent',
      'data': watchEncode(message),
      'proof': watchEncode(proof),
    };
  }
}

class WatchIntentGate {
  String epoch = watchId();
  final _recent = <String, int>{};
  int _highWater = 0;
  void reset() {
    epoch = watchId();
    _recent.clear();
    _highWater = 0;
  }

  Future<WatchIntent> consume(
    WatchPair pair,
    WatchSigner crypto,
    WatchJson envelope,
    DateTime Function() clock,
  ) async {
    final data = watchDecode(envelope['data']);
    if (data.length > 16384 ||
        !await crypto.verify(
          watchDecode(pair.signer, length: 65),
          data,
          watchDecode(envelope['proof'], length: 64),
        )) {
      throw const WatchException('invalid');
    }
    final value = watchJson(jsonDecode(utf8.decode(data)));
    final now = clock();
    final issued = watchInt(value['issued']);
    final id = watchString(value['id']);
    watchDecode(id, length: 18);
    if (now.millisecondsSinceEpoch + watchClockTolerance.inMilliseconds <
            _highWater ||
        value['purpose'] != 'serlink-watch-action/v1' ||
        value['room'] != pair.route.room ||
        value['epoch'] != epoch ||
        !watchFresh(issued, now, watchIntentLifetime)) {
      throw const WatchException('stale');
    }
    _highWater = max(_highWater, now.millisecondsSinceEpoch);
    _recent.removeWhere(
      (_, time) =>
          now.millisecondsSinceEpoch - time >
          (watchIntentLifetime + watchClockTolerance).inMilliseconds,
    );
    if (_recent.containsKey(id) || _recent.length >= 128) {
      throw const WatchException('replay');
    }
    _recent[id] = issued;
    return WatchIntent._(
      id,
      value['previous'] == null ? null : watchString(value['previous']),
      WatchAction.values.byName(watchString(value['action'])),
      watchJson(value['args']),
    );
  }
}
