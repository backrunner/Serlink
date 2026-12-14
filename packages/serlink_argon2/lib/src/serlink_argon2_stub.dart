import 'dart:typed_data';

bool get isNativeAvailable => false;

Future<Uint8List?> tryDeriveKey({
  required List<int> password,
  required List<int> salt,
  required int memoryKiB,
  required int parallelism,
  required int iterations,
  required int hashLength,
  String? libraryPathOverride,
}) async {
  return null;
}
