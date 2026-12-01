import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/secret_store.dart';

void main() {
  test(
    'FlutterSecureStorageSecretStore reads, writes, falls back to legacy, and deletes',
    () async {
      final storage = _FakeSecureStorage();
      final auth = _FakeLocalAuth(
        canCheck: true,
        biometrics: [BiometricType.fingerprint],
      );
      final store = FlutterSecureStorageSecretStore(
        storage: storage,
        localAuth: auth,
      );

      final ref = SecretRef('vault.unlock.key');
      expect(await store.read(ref), isNull);
      expect(await store.contains(ref), isFalse);

      await store.write(ref, [1, 2, 3, 4]);
      expect(await store.contains(ref), isTrue);
      expect(await store.read(ref), [1, 2, 3, 4]);

      // Biometric protection writes/reads with biometric options.
      final bioRef = SecretRef('vault.bio.key');
      await store.write(
        bioRef,
        [9, 8, 7],
        protection: SecretProtection.biometricCurrentSet,
      );
      expect(
        await store.read(
          bioRef,
          protection: SecretProtection.biometricCurrentSet,
        ),
        [9, 8, 7],
      );
      expect(
        await store.contains(
          bioRef,
          protection: SecretProtection.biometricCurrentSet,
        ),
        isTrue,
      );

      // Legacy fallback on deviceLocal read/contains.
      final legacyRef = SecretRef('vault.legacy.key');
      storage.legacyValues[legacyRef.value] = 'AQID'; // [1, 2, 3]
      expect(await store.contains(legacyRef), isTrue);
      expect(await store.read(legacyRef), [1, 2, 3]);

      await store.delete(legacyRef);
      expect(storage.legacyValues.containsKey(legacyRef.value), isFalse);
      await store.delete(ref);
      expect(await store.contains(ref), isFalse);
    },
  );

  test('capabilities reports biometric gate across Apple platforms and errors', () async {
    final storage = _FakeSecureStorage();
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final withBio = FlutterSecureStorageSecretStore(
      storage: storage,
      localAuth: _FakeLocalAuth(
        canCheck: true,
        biometrics: [BiometricType.face],
      ),
    );
    expect((await withBio.capabilities()).biometricGate, isTrue);

    final noCheck = FlutterSecureStorageSecretStore(
      storage: storage,
      localAuth: _FakeLocalAuth(canCheck: false),
    );
    expect((await noCheck.capabilities()).biometricGate, isFalse);

    final missingPlugin = FlutterSecureStorageSecretStore(
      storage: storage,
      localAuth: _FakeLocalAuth(error: MissingPluginException()),
    );
    expect((await missingPlugin.capabilities()).biometricGate, isFalse);

    final platformError = FlutterSecureStorageSecretStore(
      storage: storage,
      localAuth: _FakeLocalAuth(error: PlatformException(code: 'err')),
    );
    expect((await platformError.capabilities()).biometricGate, isFalse);

    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect((await withBio.capabilities()).biometricGate, isFalse);
  });
}

class _FakeSecureStorage implements FlutterSecureStorage {
  final Map<String, String> values = {};
  final Map<String, String> legacyValues = {};

  bool _isLegacy(IOSOptions? iOptions, MacOsOptions? mOptions) =>
      iOptions != null &&
      iOptions.accessibility == KeychainAccessibility.unlocked &&
      (iOptions.accessControlFlags.isEmpty) &&
      mOptions != null &&
      mOptions.accessibility == KeychainAccessibility.unlocked &&
      (mOptions.accessControlFlags.isEmpty);

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (_isLegacy(iOptions as IOSOptions?, mOptions as MacOsOptions?)) {
      return legacyValues[key];
    }
    return values[key];
  }

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (_isLegacy(iOptions as IOSOptions?, mOptions as MacOsOptions?)) {
      return legacyValues.containsKey(key);
    }
    return values.containsKey(key);
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (_isLegacy(iOptions as IOSOptions?, mOptions as MacOsOptions?)) {
      legacyValues.remove(key);
    } else {
      values.remove(key);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocalAuth implements LocalAuthentication {
  _FakeLocalAuth({
    this.canCheck = false,
    this.biometrics = const [],
    this.error,
  });

  final bool canCheck;
  final List<BiometricType> biometrics;
  final Object? error;

  @override
  Future<bool> get canCheckBiometrics async {
    if (error != null) throw error!;
    return canCheck;
  }

  @override
  Future<List<BiometricType>> getAvailableBiometrics() async {
    if (error != null) throw error!;
    return biometrics;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
