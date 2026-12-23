import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import '../serlink_argon2.dart';

const String _libName = 'serlink_argon2';
const String _symbolName = 'serlink_argon2id_hash';

DynamicLibrary? _cachedDefaultLibrary;
_Argon2idHashDart? _cachedDefaultHashFn;

typedef _Argon2idHashNative = Int32 Function(
  Pointer<Uint8> password,
  Size passwordLen,
  Pointer<Uint8> salt,
  Size saltLen,
  Uint32 iterations,
  Uint32 memoryKiB,
  Uint32 parallelism,
  Pointer<Uint8> outHash,
  Size outHashLen,
);

typedef _Argon2idHashDart = int Function(
  Pointer<Uint8> password,
  int passwordLen,
  Pointer<Uint8> salt,
  int saltLen,
  int iterations,
  int memoryKiB,
  int parallelism,
  Pointer<Uint8> outHash,
  int outHashLen,
);

bool? _defaultLibraryAvailable;

bool get isNativeAvailable =>
    _defaultLibraryAvailable ??= _resolveDefaultHashFn() != null;

_Argon2idHashDart? _resolveDefaultHashFn() {
  final cached = _cachedDefaultHashFn;
  if (cached != null) {
    return cached;
  }
  final lib = _cachedDefaultLibrary ??= _tryOpenDefaultLibrary();
  if (lib == null) {
    return null;
  }
  final fn = lib.lookupFunction<_Argon2idHashNative, _Argon2idHashDart>(
    _symbolName,
  );
  _cachedDefaultHashFn = fn;
  return fn;
}

DynamicLibrary? _tryOpenDefaultLibrary() {
  try {
    if (Platform.isMacOS || Platform.isIOS) {
      final lib = DynamicLibrary.open('$_libName.framework/$_libName');
      if (lib.providesSymbol(_symbolName)) {
        return lib;
      }
    } else if (Platform.isAndroid || Platform.isLinux) {
      final lib = DynamicLibrary.open('lib$_libName.so');
      if (lib.providesSymbol(_symbolName)) {
        return lib;
      }
    } else if (Platform.isWindows) {
      final lib = DynamicLibrary.open('$_libName.dll');
      if (lib.providesSymbol(_symbolName)) {
        return lib;
      }
    }
  } on Object {
    // Fall through to process lookup and then pure-Dart fallback.
  }

  try {
    final processLib = DynamicLibrary.process();
    if (processLib.providesSymbol(_symbolName)) {
      return processLib;
    }
  } on Object {
    // Native symbols are not linked into the current process.
  }

  return null;
}

Future<Uint8List?> tryDeriveKey({
  required List<int> password,
  required List<int> salt,
  required int memoryKiB,
  required int parallelism,
  required int iterations,
  required int hashLength,
  String? libraryPathOverride,
}) async {
  if (libraryPathOverride == null && !isNativeAvailable) {
    return null;
  }

  final passwordBytes = Uint8List.fromList(password);
  final saltBytes = Uint8List.fromList(salt);
  try {
    return await Isolate.run(() {
      return _deriveKeySync(
        passwordBytes: passwordBytes,
        saltBytes: saltBytes,
        memoryKiB: memoryKiB,
        parallelism: parallelism,
        iterations: iterations,
        hashLength: hashLength,
        libraryPathOverride: libraryPathOverride,
      );
    });
  } finally {
    passwordBytes.fillRange(0, passwordBytes.length, 0);
  }
}

Uint8List? _deriveKeySync({
  required Uint8List passwordBytes,
  required Uint8List saltBytes,
  required int memoryKiB,
  required int parallelism,
  required int iterations,
  required int hashLength,
  String? libraryPathOverride,
}) {
  final _Argon2idHashDart? hashFn;
  if (libraryPathOverride != null) {
    final lib = DynamicLibrary.open(libraryPathOverride);
    hashFn = lib.lookupFunction<_Argon2idHashNative, _Argon2idHashDart>(
      _symbolName,
    );
  } else {
    hashFn = _resolveDefaultHashFn();
  }
  if (hashFn == null) {
    return null;
  }

  final passwordPtr = passwordBytes.isEmpty
      ? nullptr.cast<Uint8>()
      : calloc<Uint8>(passwordBytes.length);
  final saltPtr = saltBytes.isEmpty
      ? nullptr.cast<Uint8>()
      : calloc<Uint8>(saltBytes.length);
  final outPtr = hashLength <= 0
      ? nullptr.cast<Uint8>()
      : calloc<Uint8>(hashLength);

  try {
    if (passwordBytes.isNotEmpty) {
      passwordPtr.asTypedList(passwordBytes.length).setAll(0, passwordBytes);
    }
    if (saltBytes.isNotEmpty) {
      saltPtr.asTypedList(saltBytes.length).setAll(0, saltBytes);
    }

    final status = hashFn(
      passwordPtr,
      passwordBytes.length,
      saltPtr,
      saltBytes.length,
      iterations,
      memoryKiB,
      parallelism,
      outPtr,
      hashLength,
    );
    if (status != 0) {
      throw SerlinkArgon2Exception(
        status,
        'Native Argon2id key derivation failed with code $status.',
      );
    }
    return Uint8List.fromList(outPtr.asTypedList(hashLength));
  } finally {
    if (passwordPtr != nullptr) {
      passwordPtr
          .asTypedList(passwordBytes.length)
          .fillRange(0, passwordBytes.length, 0);
      calloc.free(passwordPtr);
    }
    if (saltPtr != nullptr) {
      calloc.free(saltPtr);
    }
    if (outPtr != nullptr) {
      outPtr.asTypedList(hashLength).fillRange(0, hashLength, 0);
      calloc.free(outPtr);
    }
    passwordBytes.fillRange(0, passwordBytes.length, 0);
  }
}
