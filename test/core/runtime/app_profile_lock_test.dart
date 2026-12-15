import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:serlink/core/runtime/app_profile_lock.dart';
import 'package:serlink/core/security/secret_bytes.dart';

void main() {
  test('AppProfileLock acquires, blocks contention, and releases', () async {
    final tempDir = await Directory.systemTemp.createTemp('serlink-lock-');
    addTearDown(() => tempDir.delete(recursive: true));
    final lockFile = File(p.join(tempDir.path, 'nested', 'profile.lock'));

    final lock = AppProfileLock.acquire(lockFile);
    try {
      expect(lock.path, lockFile.path);
      expect(await lockFile.exists(), isTrue);
      // Windows enforces the lock even for another handle in this process.
      if (Platform.isWindows) {
        await expectLater(
          lockFile.readAsString(),
          throwsA(isA<FileSystemException>()),
        );
      }
    } finally {
      await lock.release();
    }

    final contents = await lockFile.readAsString();
    expect(contents, contains('pid=$pid'));
    expect(contents, contains('lockedAt='));

    final reacquired = AppProfileLock.acquire(lockFile);
    await reacquired.release();

    expect(
      AppProfileLockException(lockFile.path).toString(),
      contains(lockFile.path),
    );
  });

  test('AppProfileLock throws AppProfileLockException when path is a directory', () async {
    final tempDir = await Directory.systemTemp.createTemp('serlink-lock-dir-');
    addTearDown(() => tempDir.delete(recursive: true));

    expect(
      () => AppProfileLock.acquire(File(tempDir.path)),
      throwsA(isA<AppProfileLockException>()),
    );
  });

  test('SecretBytes copies unmodifiable bytes and clears on destroy', () {
    final input = [1, 2, 3, 4];
    final secret = SecretBytes(input);
    input[0] = 99;

    final copy = secret.copyBytes();
    expect(copy, [1, 2, 3, 4]);
    expect(() => copy.add(5), throwsUnsupportedError);

    secret.destroy();
    expect(secret.copyBytes, throwsStateError);
  });
}
