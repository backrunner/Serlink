import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/app/serlink_app.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/core/logging/offline_diagnostic_logger.dart';
import 'package:serlink/database/database_recovery.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/design_system/design_system.dart';
import 'package:serlink/features/import_export/application/automatic_vault_backup_service.dart';
import 'package:serlink/features/settings/application/app_language_settings.dart';
import 'package:serlink/features/sync/application/auto_sync_controller.dart';
import 'package:serlink/features/sync/application/sync_run_service.dart';
import 'package:serlink/features/sync/application/sync_settings_service.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/transfers/application/transfer_queue_controller.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_record_repository.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/features/vault/data/drift_vault_repository.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/local_device_info.dart';
import 'package:serlink/platform/platform_capabilities.dart';

void main() {
  testWidgets(
    'iCloud mismatch repair on iOS mobile requires explicit choice and confirmation to restore remote vault',
    (tester) async {
      final cloudKitRemote = _InMemorySyncProvider(SyncProviderKind.cloudKit);
      final harness = await _pumpWorkspace(
        tester,
        platform: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
        viewportSize: const Size(375, 667),
        textScaleFactor: 1.5,
        cloudKitAvailable: true,
        cloudKitRemote: cloudKitRemote,
      );
      await _seedRemoteVault(cloudKitRemote, recordId: 'host:icloud-remote');
      final remoteVaultId = cloudKitRemote.manifest!.vaultId;
      await harness.container
          .read(syncSettingsServiceProvider)
          .saveCloudKit(true);
      harness.container.invalidate(cloudKitSyncSettingsProvider);
      await harness.container.read(cloudKitSyncSettingsProvider.future);

      await _openSettings(tester);
      harness.container
          .read(autoSyncControllerProvider.notifier)
          .requestSync(delay: Duration.zero);
      await _pumpUntilSyncFailed(tester, harness.container);
      await _scrollToFinder(
        tester,
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      expect(find.text('Resolve'), findsOneWidget);

      // Step 1 cancel leaves both local and remote intact.
      await tester.tap(
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      expect(
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(
        harness.container
            .read(vaultSessionControllerProvider)
            .requireValue
            .vaultState,
        VaultState.unlocked,
      );
      expect(cloudKitRemote.manifest?.vaultId, remoteVaultId);

      // Step 2 cancel also leaves both local and remote intact.
      await tester.tap(
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Restore this device from the remote vault?'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(
        harness.container
            .read(vaultSessionControllerProvider)
            .requireValue
            .vaultState,
        VaultState.unlocked,
      );

      // Confirming both steps adopts the remote vault and locks this device.
      await tester.tap(
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          SerlinkFilledButton,
          'Restore This Device from Remote',
        ),
      );
      await _pumpUntilVaultState(tester, harness.container, VaultState.locked);
      await tester.pumpAndSettle();

      final locked = harness.container
          .read(vaultSessionControllerProvider)
          .requireValue;
      expect(locked.vaultState, VaultState.locked);
      expect(locked.notice, VaultSessionNotice.cloudKitRemoteVaultAdopted);
      expect(
        harness.container.read(autoSyncControllerProvider).lastFailure,
        isNull,
      );

      // Unlocking with the remote passphrase pulls the remote snapshot.
      await tester.tap(find.text('Hosts').last);
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('vault-passphrase-field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('vault-passphrase-field')),
        'remote passphrase',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('vault-submit-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
      await _pumpUntilVaultState(
        tester,
        harness.container,
        VaultState.unlocked,
      );

      final restored = await DriftVaultRecordRepository(
        harness.database,
      ).read(VaultRecordId('host:icloud-remote'));
      expect(restored, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iCloud mismatch repair on macOS can replace remote only after second confirmation',
    (tester) async {
      final cloudKitRemote = _InMemorySyncProvider(SyncProviderKind.cloudKit);
      final harness = await _pumpWorkspace(
        tester,
        platform: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
        ),
        cloudKitAvailable: true,
        cloudKitRemote: cloudKitRemote,
      );
      final localVaultId = syncVaultId(
        harness.container
            .read(vaultSessionControllerProvider.notifier)
            .service
            .header!,
      );
      await _seedRemoteVault(cloudKitRemote, recordId: 'host:icloud-remote');
      final remoteVaultId = cloudKitRemote.manifest!.vaultId;
      await harness.container
          .read(syncSettingsServiceProvider)
          .saveCloudKit(true);
      harness.container.invalidate(cloudKitSyncSettingsProvider);
      await harness.container.read(cloudKitSyncSettingsProvider.future);

      await _openSettings(tester);
      harness.container
          .read(autoSyncControllerProvider.notifier)
          .requestSync(delay: Duration.zero);
      await _pumpUntilSyncFailed(tester, harness.container);
      await _scrollToFinder(
        tester,
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );

      // Cancel at the second confirmation keeps remote vault intact.
      await tester.tap(
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Replace the remote vault?'), findsOneWidget);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(cloudKitRemote.manifest?.vaultId, remoteVaultId);

      // Confirm at the second confirmation replaces remote with local vault.
      await tester.tap(
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Replace'));
      await _pumpUntilGone(
        tester,
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await tester.pumpAndSettle();

      expect(cloudKitRemote.manifest?.vaultId, localVaultId);
      expect(
        harness.container
            .read(vaultSessionControllerProvider)
            .requireValue
            .vaultState,
        VaultState.unlocked,
      );
    },
  );

  testWidgets(
    'WebDAV mismatch repair on desktop can restore this device from remote',
    (tester) async {
      final webDavRemote = _InMemorySyncProvider(SyncProviderKind.webDav);
      final harness = await _pumpWorkspace(
        tester,
        platform: const PlatformCapabilities(
          operatingSystem: 'linux',
          targetPlatform: TargetPlatform.linux,
        ),
        cloudKitAvailable: false,
        webDavRemote: webDavRemote,
      );
      await _seedRemoteVault(webDavRemote, recordId: 'host:webdav-remote');
      await harness.container
          .read(syncSettingsServiceProvider)
          .saveWebDav(
            const WebDavSyncSettingsDraft(
              endpoint: 'https://dav.example.test/webdav',
              username: 'sync-user',
              password: 'sync-password',
              basePath: '/serlink',
              enabled: true,
            ),
          );
      harness.container.invalidate(webDavSyncSettingsProvider);
      await harness.container.read(webDavSyncSettingsProvider.future);

      await _openSettings(tester);
      harness.container
          .read(autoSyncControllerProvider.notifier)
          .requestSync(delay: Duration.zero);
      await _pumpUntilSyncFailed(tester, harness.container);
      await _scrollToFinder(
        tester,
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );

      await tester.tap(
        find.byKey(const ValueKey('settings-sync-repair-button')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          SerlinkFilledButton,
          'Restore This Device from Remote',
        ),
      );
      await _pumpUntilVaultState(tester, harness.container, VaultState.locked);
      await tester.pumpAndSettle();

      final locked = harness.container
          .read(vaultSessionControllerProvider)
          .requireValue;
      expect(locked.notice, VaultSessionNotice.webDavRemoteVaultAdopted);

      await tester.tap(find.text('Hosts'));
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('vault-passphrase-field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('vault-passphrase-field')),
        'remote passphrase',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('vault-submit-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
      await _pumpUntilVaultState(
        tester,
        harness.container,
        VaultState.unlocked,
      );

      final restored = await DriftVaultRecordRepository(
        harness.database,
      ).read(VaultRecordId('host:webdav-remote'));
      expect(restored, isNotNull);
    },
  );

  testWidgets(
    'enabling iCloud sync prompts to choose when iCloud holds another vault',
    (tester) async {
      final cloudKitRemote = _InMemorySyncProvider(SyncProviderKind.cloudKit);
      final harness = await _pumpWorkspace(
        tester,
        platform: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
        ),
        cloudKitAvailable: true,
        cloudKitRemote: cloudKitRemote,
      );
      await _seedRemoteVault(cloudKitRemote, recordId: 'host:icloud-toggle');
      await harness.container
          .read(syncSettingsServiceProvider)
          .saveCloudKit(false);
      harness.container.invalidate(cloudKitSyncSettingsProvider);
      await harness.container.read(cloudKitSyncSettingsProvider.future);

      await _openSettings(tester);
      await _scrollToFinder(
        tester,
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );

      // Cancelling leaves iCloud disabled.
      await tester.tap(
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(
        (await harness.container
                .read(syncSettingsServiceProvider)
                .readCloudKit())
            ?.enabled,
        isFalse,
      );

      // Confirming Restore enables iCloud and adopts the remote vault.
      await tester.tap(
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          SerlinkFilledButton,
          'Restore This Device from Remote',
        ),
      );
      await _pumpUntilVaultState(tester, harness.container, VaultState.locked);
      await tester.pumpAndSettle();

      expect(
        (await harness.container
                .read(syncSettingsServiceProvider)
                .readCloudKit())
            ?.enabled,
        isTrue,
      );
      expect(
        harness.container
            .read(vaultSessionControllerProvider)
            .requireValue
            .notice,
        VaultSessionNotice.cloudKitRemoteVaultAdopted,
      );
    },
  );

  testWidgets(
    'enabling iCloud sync can replace remote vault only after second confirmation',
    (tester) async {
      final cloudKitRemote = _InMemorySyncProvider(SyncProviderKind.cloudKit);
      final harness = await _pumpWorkspace(
        tester,
        platform: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
        ),
        cloudKitAvailable: true,
        cloudKitRemote: cloudKitRemote,
      );
      final localVaultId = syncVaultId(
        harness.container
            .read(vaultSessionControllerProvider.notifier)
            .service
            .header!,
      );
      await _seedRemoteVault(cloudKitRemote, recordId: 'host:icloud-replace');
      final remoteVaultId = cloudKitRemote.manifest!.vaultId;
      await harness.container
          .read(syncSettingsServiceProvider)
          .saveCloudKit(false);
      harness.container.invalidate(cloudKitSyncSettingsProvider);
      await harness.container.read(cloudKitSyncSettingsProvider.future);

      await _openSettings(tester);
      await _scrollToFinder(
        tester,
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );

      // Step 2 cancel keeps iCloud disabled and remote untouched.
      await tester.tap(
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(cloudKitRemote.manifest?.vaultId, remoteVaultId);
      expect(
        (await harness.container
                .read(syncSettingsServiceProvider)
                .readCloudKit())
            ?.enabled,
        isFalse,
      );

      // Confirming both steps enables iCloud and overwrites remote.
      await tester.tap(
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Replace'));
      await _pumpUntilGone(tester, find.text('Replace the remote vault?'));
      await tester.pumpAndSettle();

      expect(cloudKitRemote.manifest?.vaultId, localVaultId);
      expect(
        (await harness.container
                .read(syncSettingsServiceProvider)
                .readCloudKit())
            ?.enabled,
        isTrue,
      );
    },
  );

  testWidgets(
    'enabling iCloud while local vault is locked only offers restoring from remote',
    (tester) async {
      final cloudKitRemote = _InMemorySyncProvider(SyncProviderKind.cloudKit);
      final harness = await _pumpWorkspace(
        tester,
        platform: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
        viewportSize: const Size(375, 667),
        cloudKitAvailable: true,
        cloudKitRemote: cloudKitRemote,
      );
      await _seedRemoteVault(cloudKitRemote, recordId: 'host:locked-remote');
      await harness.container
          .read(syncSettingsServiceProvider)
          .saveCloudKit(false);
      harness.container.invalidate(cloudKitSyncSettingsProvider);
      await harness.container.read(cloudKitSyncSettingsProvider.future);
      await harness.container
          .read(vaultSessionControllerProvider.notifier)
          .lock();
      await tester.pumpAndSettle();

      await _openSettings(tester);
      await _scrollToFinder(
        tester,
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );
      await tester.tap(
        find.byKey(const ValueKey('settings-icloud-sync-switch')),
      );
      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      expect(
        find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(
          SerlinkFilledButton,
          'Restore This Device from Remote',
        ),
      );
      await _pumpUntilGone(
        tester,
        find.text('Restore this device from the remote vault?'),
      );
      await tester.pumpAndSettle();

      expect(
        harness.container
            .read(vaultSessionControllerProvider)
            .requireValue
            .notice,
        VaultSessionNotice.cloudKitRemoteVaultAdopted,
      );
    },
  );

  for (final localeCase in [
    (
      name: 'Chinese',
      language: AppLanguage.simplifiedChinese,
      settingsTab: '设置',
      restoreButton: '用远程保险库恢复本机',
    ),
    (
      name: 'Japanese',
      language: AppLanguage.japanese,
      settingsTab: '設定',
      restoreButton: 'リモートのボールトでこのデバイスを復元',
    ),
  ]) {
    testWidgets(
      'mismatch choice and confirmation dialogs fit narrow mobile viewport with large text in ${localeCase.name}',
      (tester) async {
        final cloudKitRemote = _InMemorySyncProvider(SyncProviderKind.cloudKit);
        final harness = await _pumpWorkspace(
          tester,
          platform: const PlatformCapabilities(
            operatingSystem: 'ios',
            targetPlatform: TargetPlatform.iOS,
          ),
          viewportSize: const Size(375, 667),
          textScaleFactor: 1.5,
          language: localeCase.language,
          cloudKitAvailable: true,
          cloudKitRemote: cloudKitRemote,
        );
        await _seedRemoteVault(cloudKitRemote, recordId: 'host:i18n-remote');
        await harness.container
            .read(syncSettingsServiceProvider)
            .saveCloudKit(false);
        harness.container.invalidate(cloudKitSyncSettingsProvider);
        await harness.container.read(cloudKitSyncSettingsProvider.future);
        await tester.pumpAndSettle();

        await tester.tap(find.text(localeCase.settingsTab).last);
        await tester.pumpAndSettle();
        await _scrollToFinder(
          tester,
          find.byKey(const ValueKey('settings-icloud-sync-switch')),
        );
        await tester.tap(
          find.byKey(const ValueKey('settings-icloud-sync-switch')),
        );
        await _pumpUntilFound(
          tester,
          find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
        );
        expect(find.text(localeCase.restoreButton), findsOneWidget);
        expect(
          find.byKey(const ValueKey('sync-remote-mismatch-replace-button')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(
          find.byKey(const ValueKey('sync-remote-mismatch-restore-button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(SerlinkFilledButton, localeCase.restoreButton),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}

Future<void> _seedRemoteVault(
  _InMemorySyncProvider remote, {
  required String recordId,
}) async {
  final remoteVault = InMemoryVaultService(
    config: const VaultCryptoConfig.testing(),
  );
  await remoteVault.initialize(passphrase: 'remote passphrase');
  final remoteRecords = InMemoryVaultRecordRepository();
  await remoteRecords.upsert(
    await remoteVault.encryptRecord(
      id: VaultRecordId(recordId),
      type: 'host',
      plaintext: utf8.encode('{"hostname":"remote.example.test"}'),
    ),
  );
  await SyncRunService(
    vault: remoteVault,
    records: remoteRecords,
  ).pushEncryptedSnapshot(remote);
}

class _SyncMismatchHarness {
  const _SyncMismatchHarness({required this.container, required this.database});

  final ProviderContainer container;
  final SerlinkDatabase database;
}

Future<_SyncMismatchHarness> _pumpWorkspace(
  WidgetTester tester, {
  required PlatformCapabilities platform,
  Size viewportSize = const Size(1280, 900),
  double textScaleFactor = 1.0,
  AppLanguage language = AppLanguage.english,
  required bool cloudKitAvailable,
  _InMemorySyncProvider? cloudKitRemote,
  _InMemorySyncProvider? webDavRemote,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = viewportSize;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final database = SerlinkDatabase(NativeDatabase.memory());
  final transferQueue = TransferQueueController();
  addTearDown(database.close);
  addTearDown(transferQueue.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(platform),
        appLanguageProvider.overrideWith(() => _FixedLanguageController(language)),
        serlinkDatabaseProvider.overrideWithValue(database),
        vaultCryptoConfigProvider.overrideWithValue(
          const VaultCryptoConfig.testing(),
        ),
        cloudKitAvailabilityCheckProvider.overrideWithValue(
          () async => cloudKitAvailable,
        ),
        if (cloudKitRemote != null)
          cloudKitSyncProviderFactoryProvider.overrideWithValue(
            () => cloudKitRemote,
          ),
        if (webDavRemote != null)
          webDavSyncProviderFactoryProvider.overrideWithValue(
            (_) async => webDavRemote,
          ),
        syncSettingsServiceProvider.overrideWith(
          (ref) => _FakeSyncSettingsService(
            settings: ref.watch(syncSettingsRepositoryProvider),
            cloudKitSettings: ref.watch(cloudKitSyncSettingsRepositoryProvider),
            secrets: ref.watch(secretStoreProvider),
            cloudKitAvailable: cloudKitAvailable,
            webDavRemote: webDavRemote,
          ),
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
        autoSyncEnabledProvider.overrideWithValue(true),
      ],
      child: const SerlinkApp(),
    ),
  );
  await _pumpUntilFound(
    tester,
    find.byKey(const ValueKey('vault-passphrase-field')),
  );

  final element = tester.element(find.byType(SerlinkApp));
  final container = ProviderScope.containerOf(element);
  await container.read(vaultSessionControllerProvider.future);
  await container
      .read(vaultSessionControllerProvider.notifier)
      .initialize(passphrase: 'local passphrase');
  final dismissLabel = switch (language) {
    AppLanguage.simplifiedChinese => '我已保存',
    AppLanguage.japanese => '保存しました',
    _ => 'I have saved it',
  };
  await _pumpUntilFound(tester, find.text(dismissLabel));
  await tester.ensureVisible(find.text(dismissLabel));
  await tester.pumpAndSettle();
  await tester.tap(find.text(dismissLabel));
  await tester.pumpAndSettle();
  // On iOS, creating a vault offers Face ID unlock right after the recovery
  // key dialog; dismiss that prompt so the test starts on the workspace.
  final cancelLabel = switch (language) {
    AppLanguage.simplifiedChinese => '取消',
    AppLanguage.japanese => 'キャンセル',
    _ => 'Cancel',
  };
  if (platform.isIOS && find.byType(SerlinkDialog).evaluate().isNotEmpty) {
    await tester.tap(find.text(cancelLabel).last);
    await tester.pumpAndSettle();
  }
  if (textScaleFactor != 1.0) {
    tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
    await tester.pumpAndSettle();
  }

  return _SyncMismatchHarness(container: container, database: database);
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.text('Settings').last);
  await tester.pumpAndSettle();
}

Future<void> _scrollToFinder(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 20; attempt += 1) {
    if (finder.evaluate().isNotEmpty) {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      return;
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
  }
  await _pumpUntilFound(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _pumpUntilSyncFailed(
  WidgetTester tester,
  ProviderContainer container,
) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 20));
    final status = container.read(autoSyncControllerProvider);
    if (status.phase == AutoSyncPhase.failed && status.lastFailure != null) {
      await tester.pumpAndSettle();
      return;
    }
  }
  fail('Timed out waiting for auto-sync failure');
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

Future<void> _pumpUntilGone(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 20));
    if (finder.evaluate().isEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder to disappear');
}

Future<void> _pumpUntilVaultState(
  WidgetTester tester,
  ProviderContainer container,
  VaultState expected,
) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 20));
    final state = container.read(vaultSessionControllerProvider).requireValue;
    if (state.vaultState == expected || state.failureMessage != null) {
      return;
    }
  }
  fail('Timed out waiting for vault state $expected');
}

class _FixedLanguageController extends AppLanguageController {
  _FixedLanguageController(this._language);

  final AppLanguage _language;

  @override
  Future<AppLanguage> build() async => _language;
}

class _FakeSyncSettingsService extends SyncSettingsService {
  _FakeSyncSettingsService({
    required super.settings,
    required super.cloudKitSettings,
    required super.secrets,
    required super.cloudKitAvailable,
    this.webDavRemote,
  });

  final SyncProvider? webDavRemote;

  @override
  Future<SyncProvider> buildWebDavProviderFromDraft(
    WebDavSyncSettingsDraft draft,
  ) async {
    await super.buildWebDavProviderFromDraft(draft);
    if (webDavRemote != null) {
      return webDavRemote!;
    }
    return super.buildWebDavProviderFromDraft(draft);
  }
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

class _InMemorySyncProvider implements SyncProvider {
  _InMemorySyncProvider(this._kind);

  final SyncProviderKind _kind;
  RemoteManifest? manifest;
  final Map<String, List<int>> objects = {};

  @override
  Future<ProviderCapabilities> capabilities() async {
    return ProviderCapabilities(
      kind: _kind,
      supportsConditionalWrites: true,
      requiresTls: false,
    );
  }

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
    final current = manifest;
    final unchanged = current == null
        ? expectedCurrent == null
        : expectedCurrent != null && _sameBytes(current, expectedCurrent);
    if (!unchanged) {
      throw const SyncProviderException(
        'sync.provider.conflict',
        'Remote sync data changed while syncing.',
      );
    }
    manifest = value;
  }

  @override
  Future<List<RemoteObjectRef>> listRecordObjects({String? prefix}) async {
    final refs = [
      for (final path in objects.keys)
        if (prefix == null || path.startsWith(prefix)) RemoteObjectRef(path),
    ]..sort((a, b) => a.path.compareTo(b.path));
    return refs;
  }

  @override
  Future<List<int>> readObject(RemoteObjectRef ref) async {
    final bytes = objects[ref.path];
    if (bytes == null) {
      throw const SyncProviderException(
        'sync.provider.not_found',
        'Sync object was not found.',
      );
    }
    return bytes;
  }

  @override
  Future<void> writeObject(RemoteObjectRef ref, List<int> bytes) async {
    objects[ref.path] = List<int>.of(bytes);
  }

  @override
  Future<void> deleteObject(RemoteObjectRef ref) async {
    objects.remove(ref.path);
  }

  static bool _sameBytes(RemoteManifest a, RemoteManifest b) {
    final aBytes = a.toBytes();
    final bBytes = b.toBytes();
    if (aBytes.length != bBytes.length) {
      return false;
    }
    for (var i = 0; i < aBytes.length; i += 1) {
      if (aBytes[i] != bBytes[i]) {
        return false;
      }
    }
    return true;
  }
}
