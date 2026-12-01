import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/features/settings/application/ssh_config_import_settings.dart';

void main() {
  test('auto-import controller reads and saves the selected setting', () async {
    final repository = _FakeRepository(
      const SshConfigImportSettings(autoImport: true),
    );
    final container = ProviderContainer(
      overrides: [
        sshConfigImportSettingsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    expect(await container.read(appSshConfigAutoImportProvider.future), isTrue);

    await container
        .read(appSshConfigAutoImportProvider.notifier)
        .setAutoImport(false);

    expect(container.read(appSshConfigAutoImportProvider).value, isFalse);
    expect((await repository.read()).autoImport, isFalse);
  });

  test(
    'auto-import controller restores its previous value when saving fails',
    () async {
      final repository = _ThrowingRepository();
      final container = ProviderContainer(
        overrides: [
          sshConfigImportSettingsRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(
        await container.read(appSshConfigAutoImportProvider.future),
        isFalse,
      );

      await expectLater(
        container
            .read(appSshConfigAutoImportProvider.notifier)
            .setAutoImport(true),
        throwsStateError,
      );
      expect(container.read(appSshConfigAutoImportProvider).value, isFalse);
    },
  );

  test(
    'publishes auto-import changes only after persistence completes',
    () async {
      final repository = _GatedRepository();
      final container = ProviderContainer(
        overrides: [
          sshConfigImportSettingsRepositoryProvider.overrideWithValue(
            repository,
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(
        await container.read(appSshConfigAutoImportProvider.future),
        isFalse,
      );

      final update = container
          .read(appSshConfigAutoImportProvider.notifier)
          .setAutoImport(true);
      await repository.updateStarted.future;

      expect(container.read(appSshConfigAutoImportProvider).value, isFalse);
      repository.allowUpdate.complete();
      await update;

      expect((await repository.read()).autoImport, isTrue);
      expect(container.read(appSshConfigAutoImportProvider).value, isTrue);
    },
  );

  test(
    'FileSshConfigImportSettingsRepository persists, normalizes, and handles corrupt files',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final tempDir = await Directory.systemTemp.createTemp('serlink-ssh-cfg-');
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              null,
            );
        await tempDir.delete(recursive: true);
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => tempDir.path,
          );

      const repo = FileSshConfigImportSettingsRepository();
      final initial = await repo.read();
      expect(initial.autoImport, isFalse);
      expect(initial.initialScanCompleted, isFalse);
      expect(initial.observedAliases, isEmpty);

      await repo.save(
        const SshConfigImportSettings(
          autoImport: true,
          initialScanCompleted: true,
          observedAliases: {'Prod', ' alpha ', ''},
        ),
      );
      final loaded = await repo.read();
      expect(loaded.autoImport, isTrue);
      expect(loaded.initialScanCompleted, isTrue);
      expect(loaded.observedAliases, {'alpha', 'prod'});

      // Concurrent updates serialize cleanly.
      await Future.wait([
        repo.update((s) => s.copyWith(observedAliases: {...s.observedAliases, 'beta'})),
        repo.update((s) => s.copyWith(observedAliases: {...s.observedAliases, 'gamma'})),
      ]);
      final merged = await repo.read();
      expect(merged.observedAliases, {'alpha', 'beta', 'gamma', 'prod'});

      // Corrupt JSON falls back to defaults.
      final file = File(p.join(tempDir.path, 'Serlink', 'ssh-config-import.json'));
      await file.writeAsString('{broken');
      expect((await repo.read()).autoImport, isFalse);

      // Non-Map JSON falls back to defaults.
      await file.writeAsString(jsonEncode(['not-a-map']));
      expect((await repo.read()).autoImport, isFalse);
    },
  );
}

class _FakeRepository implements SshConfigImportSettingsRepository {
  _FakeRepository(this._settings);

  SshConfigImportSettings _settings;

  @override
  Future<SshConfigImportSettings> read() async => _settings;

  @override
  Future<void> save(SshConfigImportSettings settings) async {
    _settings = settings;
  }

  @override
  Future<SshConfigImportSettings> update(
    SshConfigImportSettings Function(SshConfigImportSettings current) transform,
  ) async {
    _settings = transform(_settings);
    return _settings;
  }
}

class _ThrowingRepository implements SshConfigImportSettingsRepository {
  @override
  Future<SshConfigImportSettings> read() async =>
      const SshConfigImportSettings();

  @override
  Future<void> save(SshConfigImportSettings settings) {
    throw StateError('preferences unavailable');
  }

  @override
  Future<SshConfigImportSettings> update(
    SshConfigImportSettings Function(SshConfigImportSettings current) transform,
  ) {
    throw StateError('preferences unavailable');
  }
}

class _GatedRepository implements SshConfigImportSettingsRepository {
  final Completer<void> updateStarted = Completer<void>();
  final Completer<void> allowUpdate = Completer<void>();
  SshConfigImportSettings _settings = const SshConfigImportSettings();

  @override
  Future<SshConfigImportSettings> read() async => _settings;

  @override
  Future<void> save(SshConfigImportSettings settings) async {
    _settings = settings;
  }

  @override
  Future<SshConfigImportSettings> update(
    SshConfigImportSettings Function(SshConfigImportSettings current) transform,
  ) async {
    updateStarted.complete();
    await allowUpdate.future;
    _settings = transform(_settings);
    return _settings;
  }
}
