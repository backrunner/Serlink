import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/app/serlink_app.dart';
import 'package:serlink/core/logging/offline_diagnostic_logger.dart';
import 'package:serlink/database/database_recovery.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/features/hosts/application/host_write_service.dart';
import 'package:serlink/features/import_export/application/automatic_vault_backup_service.dart';
import 'package:serlink/features/import_export/application/macos_ssh_config_startup_service.dart';
import 'package:serlink/features/settings/application/ssh_config_import_settings.dart';
import 'package:serlink/features/sync/application/sync_field_merge_service.dart';
import 'package:serlink/features/sync/application/sync_run_service.dart';
import 'package:serlink/features/sync/application/sync_settings_service.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/transfers/application/transfer_queue_controller.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/local_device_info.dart';
import 'package:serlink/platform/platform_capabilities.dart';

import '../../../fixtures/memory_ssh_config_import_settings_repository.dart';

void main() {
  testWidgets(
    'reviews sync field conflicts in desktop and narrow layouts and merges chosen values',
    (tester) async {
      final remote = _InMemorySyncProvider();
      final harness = await _pumpUnlockedWorkspace(
        tester,
        remote: remote,
        size: const Size(1280, 900),
      );
      await _configureWebDav(harness.container);

      final hostSummary = await harness.container
          .read(hostWriteServiceProvider)
          .createPasswordHost(
            const PasswordHostDraft(
              displayName: 'Local API',
              hostname: 'local.example.test',
              username: 'ops',
              port: 22,
              password: 'pw',
              tags: {},
            ),
          );
      final host = (await harness.container
          .read(hostRepositoryProvider)
          .read(hostSummary.id))!;
      await harness.container
          .read(syncRunServiceProvider)
          .pushEncryptedSnapshot(remote);
      final vaultRecords = await harness.container
          .read(vaultRecordRepositoryProvider)
          .list();
      final hostRecord = vaultRecords.firstWhere((r) => r.type == 'host');

      final localJson = host.toJson();
      final remoteJson = Map<String, Object?>.of(localJson)
        ..['displayName'] = 'Remote API'
        ..['port'] = 2222;
      final fieldSet = const SyncFieldMergeService().inspect(
        recordId: hostRecord.id,
        recordType: 'host',
        localJson: localJson,
        remoteJson: remoteJson,
      );
      expect(fieldSet.supportsFieldMerge, isTrue);

      final conflict = SyncRecordConflict(
        id: hostRecord.id,
        type: 'host',
        localRevision: hostRecord.revision,
        remoteRevision: 'remote-rev-2',
        title: 'Local API',
        subtitle: 'Host',
        fieldSet: fieldSet,
      );
      harness.container
          .read(syncConflictControllerProvider.notifier)
          .setConflicts([conflict], providerKind: SyncProviderKind.webDav);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      final reviewBtn = find.byKey(
        const ValueKey('settings-sync-conflicts-view-button'),
      );
      await tester.ensureVisible(reviewBtn);
      await tester.pumpAndSettle();
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      expect(find.text('Review sync conflicts'), findsOneWidget);
      expect(find.text('Remote API'), findsOneWidget);

      // Select the remote value for displayName and apply merge.
      await tester.tap(find.text('Remote API'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply merge'));
      await _pumpUntilFound(tester, find.text('Apply selected changes?'));
      expect(find.text('Keep local records?'), findsNothing);
      expect(find.textContaining('replace conflicting fields'), findsOneWidget);
      await tester.tap(find.text('Apply merge').last);
      await tester.pumpAndSettle();

      expect(find.text('Review sync conflicts'), findsNothing);
      expect(harness.container.read(syncConflictControllerProvider), isEmpty);
      final updatedHost = await harness.container
          .read(hostRepositoryProvider)
          .read(host.id);
      expect(updatedHost?.displayName, 'Remote API');
    },
  );

  testWidgets(
    'narrow screens can resolve whole records with explicit confirmation',
    (tester) async {
      final remote = _InMemorySyncProvider();
      final harness = await _pumpUnlockedWorkspace(
        tester,
        remote: remote,
        size: const Size(390, 844),
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
      );
      await _configureWebDav(harness.container);

      await harness.container
          .read(hostWriteServiceProvider)
          .createPasswordHost(
            const PasswordHostDraft(
              displayName: 'Production Key',
              hostname: 'prod.example.test',
              username: 'ops',
              port: 22,
              password: 'pw',
              tags: {},
            ),
          );
      await harness.container
          .read(syncRunServiceProvider)
          .pushEncryptedSnapshot(remote);
      final record =
          (await harness.container.read(vaultRecordRepositoryProvider).list())
              .firstWhere((record) => record.type == 'host');
      final unsupported = SyncRecordConflict(
        id: record.id,
        type: record.type,
        localRevision: record.revision,
        remoteRevision: 'rev-2',
        title: 'Production Key',
        subtitle: 'Host',
        fieldSet: null,
      );
      harness.container
          .read(syncConflictControllerProvider.notifier)
          .setConflicts([unsupported], providerKind: SyncProviderKind.webDav);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      final reviewBtn = find.byKey(
        const ValueKey('settings-sync-conflicts-view-button'),
      );
      await tester.ensureVisible(reviewBtn);
      await tester.pumpAndSettle();
      await tester.tap(reviewBtn);
      await tester.pumpAndSettle();

      expect(find.text('Review sync conflicts'), findsOneWidget);
      expect(find.text('Apply merge'), findsNothing);
      expect(find.text('Production Key'), findsOneWidget);
      await tester.tap(find.text('Use remote'));
      await tester.pumpAndSettle();
      expect(find.text('Use remote records?'), findsOneWidget);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(find.text('Review sync conflicts'), findsOneWidget);
      expect(harness.container.read(syncConflictControllerProvider), [
        unsupported,
      ]);
      await tester.tap(find.text('Keep local'));
      await tester.pumpAndSettle();
      expect(find.text('Keep local records?'), findsOneWidget);
      await tester.tap(find.text('Keep local').last);
      await tester.pumpAndSettle();
      expect(find.text('Review sync conflicts'), findsNothing);
      expect(harness.container.read(syncConflictControllerProvider), isEmpty);
    },
  );

  testWidgets(
    'shows macOS SSH config startup prompt and supports importing with auto-import',
    (tester) async {
      final remote = _InMemorySyncProvider();
      final docReader = _FakeSshConfigDocumentReader('''
Host bastion-new
  HostName 10.20.30.40
  User admin
  Port 2202
''');
      final settingsRepo = MemorySshConfigImportSettingsRepository(
        const SshConfigImportSettings(
          autoImport: false,
          initialScanCompleted: true,
          observedAliases: {'old-host'},
        ),
      );
      final harness = await _pumpUnlockedWorkspace(
        tester,
        remote: remote,
        size: const Size(1024, 900),
        capabilities: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
        ),
        sshConfigReader: docReader,
        sshConfigSettingsRepo: settingsRepo,
      );

      // The startup gate should display the new hosts prompt dialog.
      await _pumpUntilFound(tester, find.text('New SSH config hosts'));
      await tester.tap(
        find.byKey(const ValueKey('ssh-config-prompt-auto-import-switch')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import').last);
      await tester.pumpAndSettle();

      expect(find.text('New SSH config hosts'), findsNothing);
      final hosts = await harness.container.read(hostRepositoryProvider).list();
      expect(hosts.any((h) => h.hostname == '10.20.30.40'), isTrue);
      expect((await settingsRepo.read()).autoImport, isTrue);
    },
  );

  testWidgets(
    'supports skipping macOS SSH config startup prompt and quick Keep local conflict resolution',
    (tester) async {
      final remote = _InMemorySyncProvider();
      final docReader = _FakeSshConfigDocumentReader('''
Host bastion-skip
  HostName 10.20.30.99
  User admin
''');
      final settingsRepo = MemorySshConfigImportSettingsRepository(
        const SshConfigImportSettings(
          autoImport: false,
          initialScanCompleted: true,
          observedAliases: {'old-host'},
        ),
      );
      final harness = await _pumpUnlockedWorkspace(
        tester,
        remote: remote,
        size: const Size(1024, 900),
        capabilities: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
        ),
        sshConfigReader: docReader,
        sshConfigSettingsRepo: settingsRepo,
      );

      await _pumpUntilFound(tester, find.text('New SSH config hosts'));
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('New SSH config hosts'), findsNothing);
      expect(
        (await harness.container.read(hostRepositoryProvider).list()),
        isEmpty,
      );

      // Seed a host and test quick Keep local button on the sync conflict row.
      await _configureWebDav(harness.container);
      final hostSummary = await harness.container
          .read(hostWriteServiceProvider)
          .createPasswordHost(
            const PasswordHostDraft(
              displayName: 'Keep Local Host',
              hostname: 'keep.example.test',
              username: 'ops',
              port: 22,
              password: 'pw',
              tags: {},
            ),
          );
      await harness.container
          .read(syncRunServiceProvider)
          .pushEncryptedSnapshot(remote);
      final hostRecord = (await harness.container
              .read(vaultRecordRepositoryProvider)
              .list())
          .firstWhere((r) => r.type == 'host');
      harness.container
          .read(syncConflictControllerProvider.notifier)
          .setConflicts(
            [
              SyncRecordConflict(
                id: hostRecord.id,
                type: 'host',
                localRevision: hostRecord.revision,
                remoteRevision: 'remote-rev-9',
                title: hostSummary.displayName,
                subtitle: 'Host',
              ),
            ],
            providerKind: SyncProviderKind.webDav,
          );

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Keep local'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep local'));
      await _pumpUntilFound(tester, find.text('Keep local records?'));
      await tester.tap(find.text('Keep local').last);
      await tester.pumpAndSettle();
      expect(harness.container.read(syncConflictControllerProvider), isEmpty);
    },
  );
}

class _Harness {
  const _Harness({required this.container, required this.database});
  final ProviderContainer container;
  final SerlinkDatabase database;
}

Future<_Harness> _pumpUnlockedWorkspace(
  WidgetTester tester, {
  required _InMemorySyncProvider remote,
  required Size size,
  PlatformCapabilities capabilities = const PlatformCapabilities(
    operatingSystem: 'linux',
    targetPlatform: TargetPlatform.linux,
  ),
  OpenSshConfigDocumentReader? sshConfigReader,
  SshConfigImportSettingsRepository? sshConfigSettingsRepo,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final database = SerlinkDatabase(NativeDatabase.memory());
  final transferQueue = TransferQueueController();
  addTearDown(database.close);
  addTearDown(transferQueue.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(capabilities),
        serlinkDatabaseProvider.overrideWithValue(database),
        vaultCryptoConfigProvider.overrideWithValue(
          const VaultCryptoConfig.testing(),
        ),
        cloudKitAvailabilityCheckProvider.overrideWithValue(() async => false),
        cloudKitSyncChangesProvider.overrideWith((_) => const Stream.empty()),
        webDavSyncProviderFactoryProvider.overrideWithValue(
          (_) async => remote,
        ),
        localDeviceInfoProvider.overrideWithValue(const _FakeLocalDeviceInfo()),
        offlineDiagnosticLoggerProvider.overrideWithValue(
          _NoopDiagnosticLogger(),
        ),
        automaticVaultBackupServiceProvider.overrideWith(
          (ref) async => _DisabledBackupService(),
        ),
        transferQueueControllerProvider.overrideWithValue(transferQueue),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        autoSyncEnabledProvider.overrideWithValue(false),
        if (sshConfigReader != null)
          macOsOpenSshConfigDocumentReaderProvider.overrideWithValue(
            sshConfigReader,
          ),
        if (sshConfigSettingsRepo != null)
          sshConfigImportSettingsRepositoryProvider.overrideWithValue(
            sshConfigSettingsRepo,
          ),
      ],
      child: const SerlinkApp(),
    ),
  );
  await _pumpUntilFound(tester, find.text('Create Vault'));

  final container = ProviderScope.containerOf(
    tester.element(find.byType(SerlinkApp)),
  );
  await container.read(vaultSessionControllerProvider.future);
  await container
      .read(vaultSessionControllerProvider.notifier)
      .initialize(passphrase: 'test passphrase');
  await _pumpUntilFound(tester, find.text('I have saved it'));
  await tester.ensureVisible(find.text('I have saved it'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('I have saved it'), warnIfMissed: false);
  await tester.pumpAndSettle();
  if (find.text('Not now').evaluate().isNotEmpty) {
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
  }
  if (find.text('Cancel').evaluate().isNotEmpty) {
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
  }

  return _Harness(container: container, database: database);
}

Future<void> _configureWebDav(ProviderContainer container) async {
  await container
      .read(syncSettingsServiceProvider)
      .saveWebDav(
        const WebDavSyncSettingsDraft(
          enabled: true,
          endpoint: 'https://dav.example.test/webdav',
          basePath: '/serlink',
          username: 'ops',
          password: 'secret',
        ),
      );
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 20));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder');
}

class _FakeSshConfigDocumentReader implements OpenSshConfigDocumentReader {
  _FakeSshConfigDocumentReader(this._contents);

  final String _contents;

  @override
  Future<OpenSshConfigDocument?> read() async =>
      OpenSshConfigDocument(path: '/Users/ops/.ssh/config', contents: _contents);
}

class _FakeLocalDeviceInfo extends LocalDeviceInfo {
  const _FakeLocalDeviceInfo();
  @override
  Future<String?> displayName() async => null;
}

class _NoopDiagnosticLogger extends OfflineDiagnosticLogger {
  @override
  Future<void> record(
    String event, {
    DiagnosticLogLevel level = DiagnosticLogLevel.info,
    Map<String, Object?> details = const {},
  }) async {}
}

class _DisabledBackupService extends AutomaticVaultBackupService {
  _DisabledBackupService()
    : super(
        recovery: DatabaseRecoveryService(
          databaseFile: File('unused.db'),
          automaticBackupDirectory: Directory('unused-backups'),
          quarantineDirectory: Directory('unused-quarantine'),
        ),
      );

  @override
  Future<DatabaseBackupEntry> createSnapshot({required String reason}) {
    throw UnimplementedError('automatic backups are disabled in tests');
  }
}

class _InMemorySyncProvider implements SyncProvider {
  RemoteManifest? manifest;
  final Map<String, List<int>> objects = {};

  @override
  Future<ProviderCapabilities> capabilities() async => const ProviderCapabilities(
    kind: SyncProviderKind.webDav,
    supportsConditionalWrites: false,
    requiresTls: true,
  );

  @override
  Future<RemoteManifest?> readManifest() async => manifest;

  @override
  Future<void> writeManifest(RemoteManifest value) async {
    manifest = value;
  }

  @override
  Future<void> writeManifestIfUnchanged(
    RemoteManifest value,
    RemoteManifest? expectedCurrent,
  ) async {
    manifest = value;
  }

  @override
  Future<List<RemoteObjectRef>> listRecordObjects({String? prefix}) async => [
    for (final path in objects.keys)
      if (prefix == null || path.startsWith(prefix)) RemoteObjectRef(path),
  ];

  @override
  Future<List<int>> readObject(RemoteObjectRef ref) async {
    final data = objects[ref.path];
    if (data == null) {
      throw const SyncProviderException('sync.provider.not_found', 'Missing');
    }
    return data;
  }

  @override
  Future<void> writeObject(RemoteObjectRef ref, List<int> bytes) async {
    objects[ref.path] = List<int>.of(bytes);
  }

  @override
  Future<void> deleteObject(RemoteObjectRef ref) async {
    objects.remove(ref.path);
  }
}
