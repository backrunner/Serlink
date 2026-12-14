import 'dart:typed_data';

import 'src/serlink_argon2_stub.dart'
    if (dart.library.ffi) 'src/serlink_argon2_ffi.dart' as impl;

class SerlinkArgon2Exception implements Exception {
  const SerlinkArgon2Exception(this.code, this.message);

  final int code;
  final String message;

  @override
  String toString() => 'SerlinkArgon2Exception($code): $message';
}

/// Native C11 RFC 9106 Argon2id FFI bridge.
///
/// Returns `null` when the native library is not available in the current
/// runtime (for example, `flutter test` or web), allowing callers to fall back
/// transparently to a pure-Dart RFC 9106 implementation.
class SerlinkArgon2 {
  const SerlinkArgon2._();

  static bool get isNativeAvailable => impl.isNativeAvailable;

  static Future<Uint8List?> tryDeriveKey({
    required List<int> password,
    required List<int> salt,
    required int memoryKiB,
    required int parallelism,
    required int iterations,
    required int hashLength,
    String? libraryPathOverride,
  }) {
    return impl.tryDeriveKey(
      password: password,
      salt: salt,
      memoryKiB: memoryKiB,
      parallelism: parallelism,
      iterations: iterations,
      hashLength: hashLength,
      libraryPathOverride: libraryPathOverride,
    );
  }
}
