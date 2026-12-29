import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'package:serlink/features/watch/data/watch_platform.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';

// The native P-256 operation is tested separately. Use a real asymmetric
// signature here so the simulator exercises signing the exact transmitted bytes.
class TestSigner implements WatchSigner {
  final _algorithm = Ed25519();
  int signs = 0;
  bool reject = false;
  @override
  Future<({Uint8List publicKey, Uint8List handle})> generate() async {
    final key = await _algorithm.newKeyPair();
    return (
      publicKey: Uint8List.fromList([
        4,
        ...(await key.extractPublicKey()).bytes,
        ...List<int>.filled(32, 0),
      ]),
      handle: Uint8List.fromList(await key.extractPrivateKeyBytes()),
    );
  }

  @override
  Future<Uint8List> sign(
    Uint8List handle,
    Uint8List message,
    String reason,
  ) async {
    signs++;
    if (reject) throw const WatchException('biometry');
    final signature = await _algorithm.sign(
      message,
      keyPair: await _algorithm.newKeyPairFromSeed(handle),
    );
    return Uint8List.fromList(signature.bytes);
  }

  @override
  Future<bool> verify(
    Uint8List publicKey,
    Uint8List message,
    Uint8List signature,
  ) {
    return _algorithm.verify(
      message,
      signature: Signature(
        signature,
        publicKey: SimplePublicKey(
          publicKey.sublist(1, 33),
          type: KeyPairType.ed25519,
        ),
      ),
    );
  }
}

class SigningWatchDevice extends WatchPlatform {
  final signer = TestSigner();
  final removedAlerts = <String>[];
  @override
  Future<bool> alerts(
    String room, {
    required bool enabled,
    String? body,
  }) async {
    if (!enabled) removedAlerts.add(room);
    return true;
  }

  @override
  void listen(Future<void> Function(MethodCall)? handler) {}
  @override
  Future<bool> ready() async => false;
  @override
  Future<void> viewing(bool value) async {}
  @override
  Future<void> active(bool value) async {}
  @override
  Future<({Uint8List publicKey, Uint8List handle})> generate() =>
      signer.generate();
  @override
  Future<Uint8List> sign(Uint8List key, Uint8List message, String reason) =>
      signer.sign(key, message, reason);
  @override
  Future<bool> verify(Uint8List key, Uint8List message, Uint8List signature) =>
      signer.verify(key, message, signature);
}

Future<({WatchCandidate phone, WatchCandidate mac})> pairDevices(
  DateTime now,
  TestSigner signer, {
  WatchRoute? route,
  String? phoneTicket,
}) async {
  final offer = await WatchOffer.create(
    route ?? WatchRoute(room: watchId(24)),
    now,
    phoneTicket: phoneTicket,
  );
  final key = await signer.generate();
  final phone = await WatchCandidate.scan(
    WatchInvitation.read(offer.invitation.qr, now),
    publicKey: key.publicKey,
    keyHandle: key.handle,
    crypto: signer,
    reason: 'enroll',
  );
  final mac = await offer.accept(phone.join, now, signer);
  offer.close();
  return (phone: phone, mac: mac);
}
