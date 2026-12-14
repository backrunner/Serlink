import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/core/security/local_file_security.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink_argon2/serlink_argon2.dart';

Future<String?> _findPosixCCompiler() async {
  if (Platform.isWindows) {
    return null;
  }
  for (final candidate in const ['clang', 'cc', 'gcc']) {
    try {
      final result = await Process.run(candidate, const ['--version']);
      if (result.exitCode == 0) {
        return candidate;
      }
    } on Object {
      continue;
    }
  }
  return null;
}

void main() {
  group('Native C11 Argon2id FFI', () {
    Directory? tempDir;
    String? libraryPath;
    String? skipReason;

    setUpAll(() async {
      final compiler = await _findPosixCCompiler();
      if (compiler == null) {
        skipReason = 'No POSIX C compiler available in this test environment.';
        return;
      }
      final sourceFile = File('packages/serlink_argon2/src/serlink_argon2.c');
      expect(sourceFile.existsSync(), isTrue);

      tempDir = await Directory.systemTemp.createTemp('serlink-argon2-test-');
      final ext = Platform.isMacOS ? 'dylib' : 'so';
      final outputPath = '${tempDir!.path}/libserlink_argon2.$ext';
      final compile = await Process.run(compiler, [
        '-std=c11',
        '-O3',
        '-Wall',
        '-Wextra',
        '-Wpedantic',
        '-Werror',
        '-shared',
        '-fPIC',
        '-pthread',
        sourceFile.path,
        '-o',
        outputPath,
      ]);
      expect(
        compile.exitCode,
        0,
        reason:
            'C compilation failed:\n${compile.stdout}\n${compile.stderr}',
      );
      libraryPath = outputPath;
    });

    tearDownAll(() async {
      if (tempDir != null && await tempDir!.exists()) {
        await tempDir!.delete(recursive: true);
      }
    });

    test('matches cryptography Argon2id bit-for-bit for production KDF params', () async {
      if (skipReason != null) {
        markTestSkipped(skipReason!);
        return;
      }
      final password = 'correct horse battery staple 🔐';
      final salt = List<int>.generate(32, (i) => (i * 13 + 7) & 0xFF);
      const kdf = VaultKdfConfig.argon2idDesktop();

      final nativeKey = await SerlinkArgon2.tryDeriveKey(
        password: utf8.encode(password),
        salt: salt,
        memoryKiB: kdf.memoryKiB,
        parallelism: kdf.parallelism,
        iterations: kdf.iterations,
        hashLength: kdf.hashLength,
        libraryPathOverride: libraryPath,
      );
      final dartKey = await Argon2id(
        memory: kdf.memoryKiB,
        parallelism: kdf.parallelism,
        iterations: kdf.iterations,
        hashLength: kdf.hashLength,
      ).deriveKeyFromPassword(password: password, nonce: salt);

      expect(nativeKey, isNotNull);
      expect(nativeKey, orderedEquals(await dartKey.extractBytes()));
    });

    test('matches cryptography Argon2id across edge-case parameters', () async {
      if (skipReason != null) {
        markTestSkipped(skipReason!);
        return;
      }
      final cases = <({
        String name,
        String password,
        List<int> salt,
        int memoryKiB,
        int parallelism,
        int iterations,
        int hashLength,
      })>[
        (
          name: 'testing params p=1',
          password: 'pass',
          salt: List<int>.generate(16, (i) => i),
          memoryKiB: 64,
          parallelism: 1,
          iterations: 1,
          hashLength: 32,
        ),
        (
          name: '4 lanes multi-pass',
          password: 'four-lane-secret',
          salt: List<int>.generate(32, (i) => 255 - i),
          memoryKiB: 256,
          parallelism: 4,
          iterations: 3,
          hashLength: 32,
        ),
        (
          name: 'non-multiple-of-4p memory',
          password: 'odd-memory-test',
          salt: List<int>.generate(24, (i) => i * 3),
          memoryKiB: 100,
          parallelism: 3,
          iterations: 2,
          hashLength: 32,
        ),
        (
          name: 'short 16-byte hash',
          password: 'short-tag',
          salt: List<int>.generate(16, (i) => i + 1),
          memoryKiB: 128,
          parallelism: 2,
          iterations: 2,
          hashLength: 16,
        ),
        (
          name: 'exact 64-byte hash',
          password: 'exact-64-tag',
          salt: List<int>.generate(16, (i) => i + 2),
          memoryKiB: 128,
          parallelism: 2,
          iterations: 2,
          hashLength: 64,
        ),
        (
          name: '72-byte hash (H-prime multi-block non-64-aligned)',
          password: 'long-tag-72',
          salt: List<int>.generate(16, (i) => i + 3),
          memoryKiB: 128,
          parallelism: 2,
          iterations: 2,
          hashLength: 72,
        ),
        (
          name: '128-byte hash (H-prime multi-block)',
          password: 'long-tag-128',
          salt: List<int>.generate(16, (i) => i + 4),
          memoryKiB: 128,
          parallelism: 2,
          iterations: 2,
          hashLength: 128,
        ),
        (
          name: 'long password and salt (>128-byte BLAKE2b block)',
          password: 'P' * 300,
          salt: List<int>.generate(200, (i) => (i * 7) & 0xFF),
          memoryKiB: 128,
          parallelism: 2,
          iterations: 2,
          hashLength: 32,
        ),
        (
          name: 'empty password',
          password: '',
          salt: List<int>.generate(16, (i) => i + 5),
          memoryKiB: 64,
          parallelism: 1,
          iterations: 2,
          hashLength: 32,
        ),
        (
          name: 'large segment (>128 blocks per segment for Argon2i counter > 1)',
          password: 'argon2i-multi-counter',
          salt: List<int>.generate(32, (i) => i + 9),
          memoryKiB: 2048,
          parallelism: 2,
          iterations: 2,
          hashLength: 32,
        ),
      ];

      for (final c in cases) {
        final nativeKey = await SerlinkArgon2.tryDeriveKey(
          password: utf8.encode(c.password),
          salt: c.salt,
          memoryKiB: c.memoryKiB,
          parallelism: c.parallelism,
          iterations: c.iterations,
          hashLength: c.hashLength,
          libraryPathOverride: libraryPath,
        );
        final dartKey = await Argon2id(
          memory: c.memoryKiB,
          parallelism: c.parallelism,
          iterations: c.iterations,
          hashLength: c.hashLength,
        ).deriveKeyFromPassword(password: c.password, nonce: c.salt);

        expect(
          nativeKey,
          orderedEquals(await dartKey.extractBytes()),
          reason: 'Mismatch on case: ${c.name}',
        );
      }
    });

    test('rejects invalid Argon2id parameters with SerlinkArgon2Exception', () async {
      if (skipReason != null) {
        markTestSkipped(skipReason!);
        return;
      }
      await expectLater(
        SerlinkArgon2.tryDeriveKey(
          password: utf8.encode('pass'),
          salt: List<int>.filled(16, 1),
          memoryKiB: 64,
          parallelism: 0,
          iterations: 1,
          hashLength: 32,
          libraryPathOverride: libraryPath,
        ),
        throwsA(isA<SerlinkArgon2Exception>()),
      );
      await expectLater(
        SerlinkArgon2.tryDeriveKey(
          password: utf8.encode('pass'),
          salt: List<int>.filled(16, 1),
          memoryKiB: 4,
          parallelism: 1,
          iterations: 1,
          hashLength: 32,
          libraryPathOverride: libraryPath,
        ),
        throwsA(isA<SerlinkArgon2Exception>()),
      );
      await expectLater(
        SerlinkArgon2.tryDeriveKey(
          password: utf8.encode('pass'),
          salt: List<int>.filled(16, 1),
          memoryKiB: 64,
          parallelism: 1,
          iterations: 1,
          hashLength: 3,
          libraryPathOverride: libraryPath,
        ),
        throwsA(isA<SerlinkArgon2Exception>()),
      );
    });

    test('native C vault and pure-Dart vault are mutually interoperable', () async {
      if (skipReason != null) {
        markTestSkipped(skipReason!);
        return;
      }
      const passphrase = 'interoperable-vault-passphrase';
      const config = VaultCryptoConfig(
        kdf: VaultKdfConfig(
          algorithm: 'argon2id',
          memoryKiB: 2048,
          parallelism: 2,
          iterations: 2,
          hashLength: 32,
        ),
      );

      // 1. Initialize and encrypt with native C FFI.
      final nativeVault = InMemoryVaultService(
        config: config,
        nativeArgon2LibraryPath: libraryPath,
      );
      final initFromNative = await nativeVault.initialize(
        passphrase: passphrase,
      );
      final secretPayload = utf8.encode('{"hostname":"native-to-dart.test"}');
      final nativeEnvelope = await nativeVault.encryptRecord(
        id: VaultRecordId('host:1'),
        type: 'host',
        plaintext: secretPayload,
      );

      // 2. Unlock and decrypt with pure-Dart fallback.
      final dartVault = InMemoryVaultService(
        config: config,
        header: initFromNative.header,
      );
      await dartVault.unlock(passphrase: passphrase);
      expect(await dartVault.decryptRecord(nativeEnvelope), secretPayload);

      // 3. Encrypt with pure-Dart and decrypt with native C FFI after re-unlock.
      final dartPayload = utf8.encode('{"hostname":"dart-to-native.test"}');
      final dartEnvelope = await dartVault.encryptRecord(
        id: VaultRecordId('host:2'),
        type: 'host',
        plaintext: dartPayload,
      );

      await nativeVault.lock();
      await expectLater(
        nativeVault.decryptRecord(dartEnvelope),
        throwsA(
          isA<VaultException>().having((e) => e.code, 'code', 'vault.locked'),
        ),
      );
      await nativeVault.unlock(passphrase: passphrase);
      expect(await nativeVault.decryptRecord(dartEnvelope), dartPayload);
    });
  });

  test('LocalFileSecurity enforces private permissions idempotently', () async {
    if (Platform.isWindows || Platform.isIOS) {
      return;
    }
    final tempDir = await Directory.systemTemp.createTemp('serlink-sec-test-');
    addTearDown(() => tempDir.delete(recursive: true));
    final privateDir = Directory('${tempDir.path}/vault');
    final privateFile = File('${privateDir.path}/serlink.sqlite');

    await LocalFileSecurity.preparePrivateDirectory(privateDir);
    await LocalFileSecurity.restrictFile(privateFile);

    expect((await FileStat.stat(privateDir.path)).mode & 0x1FF, 0x1C0);
    expect((await FileStat.stat(privateFile.path)).mode & 0x1FF, 0x180);

    // Calling a second time keeps the exact same permissions without error.
    await LocalFileSecurity.preparePrivateDirectory(privateDir);
    await LocalFileSecurity.restrictExistingFile(privateFile);
    expect((await FileStat.stat(privateDir.path)).mode & 0x1FF, 0x1C0);
    expect((await FileStat.stat(privateFile.path)).mode & 0x1FF, 0x180);
  });
}
