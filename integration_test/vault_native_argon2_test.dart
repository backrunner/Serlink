import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink_argon2/serlink_argon2.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('loads bundled native Argon2id FFI library and unlocks vault', (
    tester,
  ) async {
    expect(
      SerlinkArgon2.isNativeAvailable,
      isTrue,
      reason:
          'Expected bundled serlink_argon2 native library to load on '
          '${Platform.operatingSystem}.',
    );

    const kdf = VaultKdfConfig.argon2idDesktop();
    const passphrase = 'serlink-ios-integration-passphrase';
    final salt = List<int>.generate(32, (i) => (i * 17 + 3) & 0xFF);

    final swNative = Stopwatch()..start();
    final nativeBytes = await SerlinkArgon2.tryDeriveKey(
      password: utf8.encode(passphrase),
      salt: salt,
      memoryKiB: kdf.memoryKiB,
      parallelism: kdf.parallelism,
      iterations: kdf.iterations,
      hashLength: kdf.hashLength,
    );
    swNative.stop();

    final swDart = Stopwatch()..start();
    final dartKey = await Argon2id(
      memory: kdf.memoryKiB,
      parallelism: kdf.parallelism,
      iterations: kdf.iterations,
      hashLength: kdf.hashLength,
    ).deriveKeyFromPassword(password: passphrase, nonce: salt);
    swDart.stop();

    expect(nativeBytes, isNotNull);
    expect(nativeBytes, orderedEquals(await dartKey.extractBytes()));

    // Full VaultService round-trip with production Argon2id parameters.
    final vault = InMemoryVaultService(config: const VaultCryptoConfig());
    final initialized = await vault.initialize(passphrase: passphrase);
    final payload = utf8.encode('{"hostname":"ios-verify.example.test"}');
    final envelope = await vault.encryptRecord(
      id: VaultRecordId('host:ios-verify'),
      type: 'host',
      plaintext: payload,
    );

    await vault.lock();
    final swUnlock = Stopwatch()..start();
    await vault.unlock(passphrase: passphrase);
    swUnlock.stop();

    expect(await vault.decryptRecord(envelope), orderedEquals(payload));
    expect(vault.header?.kdf.memoryKiB, kdf.memoryKiB);
    expect(vault.header?.kdf.parallelism, kdf.parallelism);
    expect(vault.header?.kdf.iterations, kdf.iterations);
    expect(initialized.recoveryKey.value, startsWith('SRLK-RK1-'));

    // ignore: avoid_print
    print(
      'Native Argon2id (${Platform.operatingSystem}): '
      'native=${swNative.elapsedMilliseconds}ms, '
      'dart=${swDart.elapsedMilliseconds}ms, '
      'vaultUnlock=${swUnlock.elapsedMilliseconds}ms',
    );
  });
}
