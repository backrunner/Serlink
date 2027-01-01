import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:drift/native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/app/serlink_app.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/design_system/design_system.dart';
import 'package:serlink/features/hosts/application/host_repository.dart';
import 'package:serlink/features/hosts/application/host_store.dart';
import 'package:serlink/features/hosts/application/host_group_repository.dart';
import 'package:serlink/features/hosts/application/host_write_service.dart';
import 'package:serlink/features/hosts/domain/host.dart';
import 'package:serlink/features/identities/application/identity_repository.dart';
import 'package:serlink/features/identities/application/identity_write_service.dart';
import 'package:serlink/features/identities/domain/identity.dart';
import 'package:serlink/features/mcp/domain/agent_session.dart';
import 'package:serlink/features/mcp/application/mcp_server_controller.dart';
import 'package:serlink/features/import_export/application/macos_ssh_config_startup_service.dart';
import 'package:serlink/features/sftp/application/sftp_connection.dart';
import 'package:serlink/features/sftp/application/sftp_failure.dart';
import 'package:serlink/features/sftp/domain/sftp_entry.dart';
import 'package:serlink/features/snippets/application/snippet_write_service.dart';
import 'package:serlink/features/ssh/application/connection_profile_resolver.dart';
import 'package:serlink/features/ssh/application/ssh_session_service.dart';
import 'package:serlink/features/ssh/domain/connection_profile.dart';
import 'package:serlink/features/ssh/application/known_host_repository.dart';
import 'package:serlink/features/ssh/application/ssh_agent_identity_catalog.dart';
import 'package:serlink/features/ssh/data/ssh_agent_client.dart';
import 'package:serlink/features/sync/application/auto_sync_controller.dart';
import 'package:serlink/features/sync/application/sync_delete_tombstone_repository.dart';
import 'package:serlink/features/sync/application/sync_device_service.dart';
import 'package:serlink/features/sync/application/sync_run_service.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/terminal/application/local_terminal_service.dart';
import 'package:serlink/features/terminal/application/terminal_font_discovery.dart';
import 'package:serlink/features/terminal/application/terminal_modifier_latch.dart';
import 'package:serlink/features/transfers/application/transfer_queue_controller.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/features/vault/data/drift_vault_repository.dart';
import 'package:serlink/features/workspace/application/workspace_tab_controller.dart';
import 'package:serlink/features/workspace/domain/workspace_tab.dart';
import 'package:serlink/features/workspace/presentation/workspace_screen.dart';
import 'package:serlink/features/settings/application/app_language_settings.dart';
import 'package:serlink/l10n/l10n.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/document_gateway.dart';
import 'package:serlink/platform/platform_capabilities.dart';
import 'package:xterm/xterm.dart';

import 'fixtures/memory_ssh_config_import_settings_repository.dart';

part 'workspace_smoke_test_fakes.dart';
part 'workspace_smoke_test_snippets.dart';
part 'workspace_smoke_test_host_groups.dart';
part 'workspace_smoke_test_jump_hosts.dart';
part 'workspace_smoke_test_credentials.dart';
part 'workspace_smoke_test_terminal_fonts.dart';
part 'workspace_smoke_test_terminal_paste.dart';
part 'workspace_smoke_test_sftp_mobile.dart';
part 'workspace_smoke_test_agent_control.dart';
part 'workspace_smoke_test_transfer_swipe.dart';
part 'workspace_smoke_test_transfer_menu.dart';

void main() {
  _snippetPickerTests();
  _hostGroupTests();
  _jumpHostTests();
  _credentialSelectionTests();
  _terminalFontTests();
  _terminalPasteTests();
  _sftpMobileTests();
  _agentControlTests();
  _mobileTransferSwipeTests();
  _desktopTransferMenuTests();
  testWidgets(
    'AI Watch is accessible from locked iPhone without unlocking its vault',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SerlinkApp)),
      );
      expect(
        container.read(vaultSessionControllerProvider).value?.vaultState,
        VaultState.locked,
      );
      await tester.tap(find.byKey(const ValueKey('watch-phone-entry')));
      await tester.pumpAndSettle();
      final scan = find.byKey(const ValueKey('watch-scan'));
      expect(scan, findsOneWidget);
      final before = tester.element(scan);
      final cover = find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.icon == Icons.lock_outline &&
            widget.size == 42,
      );
      // An OS prompt (camera or biometrics) briefly deactivates the app.
      // Watch always covers its contents, even with global privacy off.
      expect(cover, findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(cover, findsOneWidget);
      expect(container.read(watchControllerProvider).visible, isTrue);
      expect(container.read(watchControllerProvider).approvals, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(cover, findsNothing);
      expect(tester.element(scan), same(before));
      expect(
        container.read(vaultSessionControllerProvider).value?.vaultState,
        VaultState.locked,
      );
      await tester.tap(find.byIcon(Icons.close).last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('watch-scan')), findsNothing);
      expect(container.read(watchControllerProvider).visible, isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'iPhone approval bell remains available on unlocked Hosts and Settings',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');
      await tester.pumpAndSettle();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SerlinkApp)),
      );
      final watch = container.read(watchControllerProvider);
      expect(
        container.read(vaultSessionControllerProvider).value?.vaultState,
        VaultState.unlocked,
      );
      expect(find.byKey(const ValueKey('add-host-button')), findsOneWidget);
      for (final settings in [false, true]) {
        if (settings) {
          await tester.tap(find.text('Settings'));
          await tester.pumpAndSettle();
        }
        final bell = find.byKey(const ValueKey('watch-phone-entry'));
        expect(tester.getSize(bell).width, greaterThanOrEqualTo(44));
        await tester.tap(bell);
        await tester.pumpAndSettle();
        expect(watch.approvals, isTrue);
        expect(watch.link.paired, isFalse);
        expect(find.byKey(const ValueKey('watch-scan')), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close).last);
        await tester.pumpAndSettle();
        expect(watch.approvals, isFalse);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'iOS snippet editor uses navigation actions and credentials open in a dialog',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Snippets'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('add-snippet-button')));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoNavigationBar), findsOneWidget);
      expect(
        tester
            .getRect(find.byKey(const ValueKey('snippet-save-button')))
            .bottom,
        lessThan(100),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey('snippet-cancel-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage').first);
      await tester.pumpAndSettle();
      final addCredential = find.byKey(
        const ValueKey('credentials-add-button'),
      );
      final managerButton = tester.element(addCredential);
      await tester.tap(addCredential);
      await tester.pumpAndSettle();
      final editor = find.byKey(const ValueKey('credential-editor-dialog'));
      expect(
        find.descendant(of: editor, matching: find.byType(FDialog)),
        findsOneWidget,
      );
      expect(find.byType(CupertinoNavigationBar), findsNothing);
      expect(
        tester
            .getRect(find.byKey(const ValueKey('credential-save-button')))
            .bottom,
        lessThan(844),
      );
      expect(tester.takeException(), isNull);
      await tester.enterText(
        find.byKey(const ValueKey('credential-display-name-field')),
        'First credential',
      );
      await tester.enterText(
        find.byKey(const ValueKey('credential-password-field')),
        'test-only',
      );
      await tester.tap(find.byKey(const ValueKey('credential-save-button')));
      await tester.pumpAndSettle();
      expect(find.text('First credential'), findsOneWidget);
      expect(tester.element(addCredential), same(managerButton));
      await tester.tap(_byTooltipLabel('Edit credential'));
      await tester.pumpAndSettle();
      expect(editor, findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('credential-display-name-field')),
        'Renamed credential',
      );
      await tester.tap(find.byKey(const ValueKey('credential-save-button')));
      await tester.pumpAndSettle();
      expect(editor, findsNothing);
      expect(find.text('Renamed credential'), findsOneWidget);
      expect(tester.element(addCredential), same(managerButton));
    },
  );

  testWidgets('iOS settings align rows and use full size native controls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final language = find.byKey(const ValueKey('settings-language-select'));
    final toggle = find.byKey(const ValueKey('settings-local-unlock-switch'));
    expect(tester.getRect(language).height, greaterThanOrEqualTo(44));
    expect(tester.getRect(toggle).height, greaterThanOrEqualTo(44));
    expect(find.byType(CupertinoSwitch), findsWidgets);
    final titleLeft = tester.getRect(find.text('Language')).left;
    for (final label in ['Vault', 'Biometric unlock', 'Background privacy']) {
      expect(tester.getRect(find.text(label)).left, titleLeft);
    }
    // Group headings sit outside the rows, without another column of icons.
    expect(find.byIcon(Icons.tune_outlined), findsNothing);
    final webDav = find.text('WebDAV');
    final hint = tester.element(webDav).l10n.syncWebDavNotConfiguredSubtitle;
    expect(find.text(hint), findsNothing);
    await tester.longPress(webDav);
    await tester.pumpAndSettle();
    expect(find.text(hint), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await tester.tap(language);
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoActionSheet), findsOneWidget);
    expect(find.text('Simplified Chinese'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final mobile in [false, true]) {
    testWidgets(
      '${mobile ? 'mobile' : 'desktop'} searches are independent and reset on lock',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = mobile
            ? const Size(375, 667)
            : const Size(900, 650);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await _pumpLockedVaultApp(
          tester,
          hostRepository: _DelayedHostRepository([
            _hostConfig(
              id: 'search-host',
              displayName: 'Production',
              hostname: 'production.example.test',
              createdAt: DateTime.utc(2026),
            ),
          ])..completeList(),
          capabilities: PlatformCapabilities(
            operatingSystem: mobile ? 'ios' : 'macos',
            targetPlatform: mobile ? TargetPlatform.iOS : TargetPlatform.macOS,
          ),
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SerlinkApp)),
        );
        final controller = container.read(
          workspaceTabControllerProvider.notifier,
        );
        final search = find.byKey(
          ValueKey(
            mobile ? 'mobile-workspace-search-field' : 'workspace-search-field',
          ),
        );
        Future<void> visit(WorkspaceArea area) async {
          controller.selectArea(area);
          await tester.pumpAndSettle();
        }

        expect(search, findsNothing);
        await visit(WorkspaceArea.snippets);
        expect(search, findsNothing);
        expect(
          find.byKey(const ValueKey('vault-passphrase-field')),
          findsOneWidget,
        );
        await _submitVaultPassphrase(tester, 'correct horse battery staple');
        await tester.pumpAndSettle();
        if (mobile) {
          expect(search, findsNothing);
          expect(
            find.byKey(const ValueKey('mobile-header-count-badge')),
            findsNothing,
          );
        } else {
          expect(container.read(watchControllerProvider).unlocked, isTrue);
        }
        await container
            .read(snippetWriteServiceProvider)
            .create(
              SnippetDraft(name: 'Check uptime', command: 'uptime', tags: {}),
            );
        await tester.pumpAndSettle();
        String query() =>
            tester.widget<SerlinkTextField>(search).controller!.text;
        await tester.enterText(search, 'uptime');
        await visit(WorkspaceArea.hosts);
        expect(query(), isEmpty);
        await tester.enterText(search, 'production');
        await visit(WorkspaceArea.snippets);
        expect(query(), 'uptime');
        final clear = find.byKey(const ValueKey('workspace-clear-search'));
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(query(), isEmpty);
        expect(
          tester.widget<SerlinkTextField>(search).focusNode!.hasFocus,
          isTrue,
        );
        await tester.enterText(search, 'uptime');
        await visit(WorkspaceArea.hosts);
        expect(query(), 'production');
        await visit(WorkspaceArea.settings);
        await tester.ensureVisible(find.text('Lock'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lock'));
        await tester.pumpAndSettle();
        if (!mobile) {
          expect(container.read(watchControllerProvider).unlocked, isFalse);
        }
        await visit(WorkspaceArea.hosts);
        expect(search, findsNothing);
        await _submitVaultPassphrase(tester, 'correct horse battery staple');
        await tester.pumpAndSettle();
        expect(query(), isEmpty);
        await visit(WorkspaceArea.snippets);
        expect(query(), isEmpty);
      },
    );

    testWidgets(
      '${mobile ? 'mobile' : 'desktop'} pages fit with enlarged localized text',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = mobile
            ? const Size(375, 667)
            : const Size(800, 600);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await _pumpLockedVaultApp(
          tester,
          hostRepository: _DelayedHostRepository([
            HostConfig.fromJson({
              ..._hostConfig(
                id: 'review-host',
                displayName: 'Production application server',
                hostname: 'application.production.internal',
                createdAt: DateTime.utc(2026),
              ).toJson(),
              'tags': [
                'production-with-a-long-environment-label',
                'ap-southeast-1',
              ],
              'trustState': 'changed',
            }),
          ])..completeList(),
          capabilities: PlatformCapabilities(
            operatingSystem: mobile ? 'ios' : 'macos',
            targetPlatform: mobile ? TargetPlatform.iOS : TargetPlatform.macOS,
          ),
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
        await _submitVaultPassphrase(tester, 'correct horse battery staple');
        await tester.pumpAndSettle();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(SerlinkApp)),
        );
        final controller = container.read(
          workspaceTabControllerProvider.notifier,
        );
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        for (final brightness in Brightness.values) {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          for (final locale in AppLocalizations.supportedLocales) {
            tester.platformDispatcher.localesTestValue = [locale];
            for (final area in WorkspaceArea.values) {
              controller.selectArea(area);
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: '${area.name}, $locale, ${brightness.name}',
              );
            }
            controller.selectArea(WorkspaceArea.hosts);
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(const ValueKey('add-host-button')));
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'host form, $locale, ${brightness.name}',
            );
            await tester.tap(
              find.text(
                tester.element(find.byType(SerlinkDialog)).l10n.cancelAction,
              ),
            );
            await tester.pumpAndSettle();
          }
        }
      },
    );
  }

  testWidgets('settings prompts vault creation when iCloud has no vault', (
    tester,
  ) async {
    final database = SerlinkDatabase(NativeDatabase.memory());
    final transferQueue = TransferQueueController();
    addTearDown(database.close);
    addTearDown(transferQueue.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serlinkDatabaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(
              operatingSystem: 'macos',
              targetPlatform: TargetPlatform.macOS,
            ),
          ),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          cloudKitAvailabilityCheckProvider.overrideWithValue(
            () => Future.value(true),
          ),
          cloudKitSyncProviderFactoryProvider.overrideWithValue(
            () => _EmptySyncProvider(),
          ),
          cloudKitSyncChangesProvider.overrideWith((_) => const Stream.empty()),
          transferQueueControllerProvider.overrideWithValue(transferQueue),
          secretStoreProvider.overrideWithValue(InMemorySecretStore()),
          appPackageInfoProvider.overrideWith((ref) async {
            return _testPackageInfo();
          }),
        ],
        child: const SerlinkApp(),
      ),
    );

    await _pumpUntilFound(tester, find.text('Create Vault'));
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('iCloud'), findsOneWidget);
    expect(find.text('create a vault to start syncing'), findsOneWidget);
    expect(find.text('unlock the vault to continue syncing'), findsNothing);
    expect(
      find.byKey(const ValueKey('settings-ssh-config-auto-import-switch')),
      findsOneWidget,
    );
  });

  testWidgets('workspace creates vault and shows empty hosts', (tester) async {
    final database = SerlinkDatabase(NativeDatabase.memory());
    final sshService = _FakeSshSessionService();
    final transferQueue = TransferQueueController();
    final secretStore = InMemorySecretStore();
    String? copiedRecoveryKey;
    addTearDown(database.close);
    addTearDown(transferQueue.dispose);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          final arguments = call.arguments as Map<Object?, Object?>;
          copiedRecoveryKey = arguments['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serlinkDatabaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(
              operatingSystem: 'windows',
              targetPlatform: TargetPlatform.windows,
            ),
          ),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          sshSessionServiceProvider.overrideWithValue(sshService),
          transferQueueControllerProvider.overrideWithValue(transferQueue),
          secretStoreProvider.overrideWithValue(secretStore),
          autoSyncEnabledProvider.overrideWithValue(false),
          cloudKitAvailabilityCheckProvider.overrideWithValue(
            () => Future.value(false),
          ),
          appPackageInfoProvider.overrideWith((ref) async {
            return _testPackageInfo();
          }),
        ],
        child: const SerlinkApp(),
      ),
    );
    await _pumpUntilFound(tester, find.text('Create Vault'));

    expect(find.text('Create Vault'), findsWidgets);
    expect(
      tester
          .widget<SerlinkTextField>(
            find.byKey(const ValueKey('vault-passphrase-field')),
          )
          .focusNode
          ?.hasFocus,
      isTrue,
    );

    await tester.enterText(
      find.byKey(const ValueKey('vault-passphrase-field')),
      'correct horse battery staple',
    );
    await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Recovery Key'), findsOneWidget);
    expect(find.byKey(const ValueKey('recovery-key-warning')), findsOneWidget);
    expect(find.textContaining('shown only once'), findsOneWidget);
    expect(find.textContaining('cannot retrieve it'), findsOneWidget);
    expect(find.text('Copy Recovery Key'), findsOneWidget);
    expect(find.text('I have saved it'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('recovery-key-copy-button')));
    await tester.pumpAndSettle();
    expect(copiedRecoveryKey, startsWith('SRLK-RK1-'));
    expect(find.text('Copied'), findsOneWidget);

    await tester.tap(find.text('I have saved it'));
    await tester.pumpAndSettle();

    expect(find.text('No Hosts'), findsOneWidget);
    expect(
      find.text('Import SSH config or add hosts to start a session.'),
      findsOneWidget,
    );
    expect(find.text('Files'), findsNothing);
    expect(
      find.byKey(const ValueKey('workspace-search-field')),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('workspace-search-field')), findsNothing);
    expect(
      find.byKey(const ValueKey('settings-vault-recovery-button')),
      findsNothing,
    );
    expect(find.text('Recover / Reset'), findsNothing);
    expect(find.text('Lock'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -260));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Configure'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Configure'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('webdav-endpoint-field')),
      'http://dav.local/webdav',
    );
    await tester.enterText(
      find.byKey(const ValueKey('webdav-username-field')),
      'sync-user',
    );
    await tester.enterText(
      find.byKey(const ValueKey('webdav-password-field')),
      'sync-password',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('webdav-enabled-row')),
    );
    await tester.tap(find.byKey(const ValueKey('webdav-enabled-row')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('webdav-save-button')),
    );
    await tester.tap(find.byKey(const ValueKey('webdav-save-button')));
    await tester.pumpAndSettle();
    expect(find.text('Use HTTP WebDAV?'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Allow HTTP'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.textContaining('dav.local/serlink'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('settings-data-exchange-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Import / Export'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('settings-data-exchange-button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Export OpenSSH config'), findsOneWidget);
    expect(find.text('Export identity metadata'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('data-exchange-close-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();

    await _tapAddHost(tester);

    expect(find.text('Display name (optional)'), findsOneWidget);
    expect(find.text('Same as hostname'), findsOneWidget);
    expect(find.text('Leave blank to use the hostname.'), findsNothing);
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey('host-display-name-field')))
          .dy,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey('host-hostname-field'))).dy,
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Production Bastion',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'bastion.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await _expandHostStartupSection(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-startup-commands-field')),
      'tmux attach || tmux',
    );
    expect(
      tester
          .widget<SerlinkTextField>(
            find.byKey(const ValueKey('host-password-field')),
          )
          .obscureText,
      isTrue,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('host-password-visibility-toggle')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('host-password-visibility-toggle')),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SerlinkTextField>(
            find.byKey(const ValueKey('host-password-field')),
          )
          .obscureText,
      isFalse,
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Production Bastion'), findsOneWidget);
    expect(find.text('ops@bastion.internal:22'), findsOneWidget);

    await _openHostContextMenu(tester, 'Production Bastion');
    await tester.tap(find.text('Edit host'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Host'), findsOneWidget);
    expect(find.text('tmux attach || tmux'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Renamed Bastion',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'renamed.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-startup-commands-field')),
      'pwd\ncd /srv/app',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Renamed Bastion'), findsOneWidget);
    expect(find.text('ops@renamed.internal:22'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('add-host-button')));
    await tester.pumpAndSettle();
    expect(find.text('Direct connection'), findsOneWidget);
    final addJumpHost = find.byKey(const ValueKey('jump-host-add'));
    await tester.ensureVisible(addJumpHost);
    await tester.pumpAndSettle();
    await tester.tap(addJumpHost);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('jump-host-results')),
        matching: find.text('Renamed Bastion'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Jump hosts'), findsOneWidget);
    expect(addJumpHost, findsNothing);
    await tester.tap(find.widgetWithText(SerlinkTextButton, 'Cancel'));
    await tester.pumpAndSettle();

    await _openHostContextMenu(tester, 'Renamed Bastion');
    await tester.tap(find.text('Delete host'));
    await tester.pumpAndSettle();
    expect(find.text('Delete host?'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No Hosts'), findsOneWidget);

    await _tapAddHost(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Production Bastion',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'bastion.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await _expandHostStartupSection(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-startup-commands-field')),
      'tmux attach || tmux',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terminal').first);
    await tester.pumpAndSettle();
    await tester.pump();
    expect(sshService.shell.writes, contains('tmux attach || tmux\n'));

    await tester.tap(_byTooltipLabel('Split right'));
    await tester.pumpAndSettle();
    expect(_byTooltipLabel('Close active pane'), findsNothing);
    expect(find.textContaining('Connected'), findsNothing);

    await tester.tap(_byTooltipLabel('Manage port forwarding'));
    await tester.pumpAndSettle();
    expect(find.text('Port Forwarding'), findsOneWidget);
    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Remote'), findsOneWidget);
    expect(find.text('SOCKS Proxy'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkTextButton, 'Close'));
    await tester.pumpAndSettle();

    await tester.tap(_byTooltipLabel('Open SFTP tab'));
    await tester.pumpAndSettle();
    expect(find.text('app.env'), findsOneWidget);
    expect(find.text('.hidden.env'), findsNothing);
    expect(find.textContaining('deploy:ops'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('sftp-hidden-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('.hidden.env'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sftp-hidden-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('.hidden.env'), findsNothing);

    await tester.tap(find.text('app.env'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PORT=8080'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('remote-file-editor')),
      'PORT=9090\n',
    );
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('app.env'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PORT=9090'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkTextButton, 'Cancel'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('sftp-search-field')),
      'app',
    );
    await tester.pumpAndSettle();
    expect(find.text('app.env'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('sftp-search-field')),
      'missing',
    );
    await tester.pumpAndSettle();
    expect(find.text('No Matches'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('sftp-search-field')), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('sftp-new-folder-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('text-input-Folder name')),
      'releases',
    );
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Create'));
    await tester.pumpAndSettle();
    expect(find.text('releases'), findsOneWidget);
    final rootListCountAfterCreate = sshService.sftp.listCounts['/'] ?? 0;

    await tester.tap(find.text('releases'));
    await tester.pumpAndSettle();
    expect(find.text('Empty Folder'), findsOneWidget);
    expect(find.text('/releases'), findsOneWidget);
    expect(sshService.sftp.listCounts['/releases'], 1);

    await tester.tap(find.byKey(const ValueKey('sftp-parent-button')));
    await tester.pumpAndSettle();
    expect(find.text('/'), findsOneWidget);
    expect(find.text('releases'), findsOneWidget);
    expect(sshService.sftp.listCounts['/'], rootListCountAfterCreate);

    await tester.tap(find.byKey(const ValueKey('sftp-path-display')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('sftp-path-field')),
      '/releases',
    );
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('/releases'), findsOneWidget);
    expect(find.text('Empty Folder'), findsOneWidget);
    expect(sshService.sftp.listCounts['/releases'], 2);

    await tester.tap(find.byKey(const ValueKey('sftp-path-display')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('sftp-path-field')), '/');
    await tester.testTextInput.receiveAction(TextInputAction.go);
    await tester.pumpAndSettle();
    expect(find.text('/'), findsOneWidget);
    expect(find.text('releases'), findsOneWidget);
    final rootListCountAfterPathInput = sshService.sftp.listCounts['/'] ?? 0;
    expect(rootListCountAfterPathInput, rootListCountAfterCreate + 1);

    await tester.tap(_byTooltipLabel('Refresh'));
    await tester.pumpAndSettle();
    expect(sshService.sftp.listCounts['/'], rootListCountAfterPathInput + 1);

    await tester.tap(_byTooltipLabel('Rename').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('text-input-New name')),
      'archive',
    );
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Rename'));
    await tester.pumpAndSettle();
    expect(find.text('archive'), findsOneWidget);

    await tester.tap(_byTooltipLabel('Change permissions').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('text-input-Permissions (octal or symbolic)')),
      'rwx------',
    );
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Apply'));
    await tester.pumpAndSettle();
    expect(find.textContaining('rwx------'), findsOneWidget);

    await tester.tap(_byTooltipLabel('Move').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('text-input-Target path')),
      '/archive-moved',
    );
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Move'));
    await tester.pumpAndSettle();
    expect(find.text('archive-moved'), findsOneWidget);

    await tester.tap(_byTooltipLabel('Delete').first);
    await tester.pumpAndSettle();
    expect(find.text('Delete archive-moved?'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('archive-moved'), findsNothing);

    transferQueue.enqueueDownload(
      connection: sshService.sftp,
      remotePath: '/app.env',
      localPath: '/tmp/app.env',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transfers'));
    await tester.pumpAndSettle();
    expect(find.text('app.env'), findsOneWidget);
    expect(find.text('completed'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Security'), findsOneWidget);
    expect(find.text('Sync'), findsWidgets);
    expect(find.text('WebDAV'), findsOneWidget);
    expect(find.text('Known hosts'), findsOneWidget);
    expect(find.text('Credentials'), findsOneWidget);

    await tester.ensureVisible(find.text('Lock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lock'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();

    expect(find.text('Unlock Vault'), findsWidgets);
  });

  testWidgets('new hosts can select saved OpenSSH certificate credentials', (
    tester,
  ) async {
    final hosts = _MemoryHostRepository();
    final identity = IdentityConfig(
      id: IdentityId('prod-certificate'),
      displayName: 'Production certificate',
      kind: IdentityKind.openSshCertificate,
      usernameHint: 'deploy',
      certificatePrincipal: 'deploy@prod',
      createdAt: DateTime.utc(2026, 7, 23),
      updatedAt: DateTime.utc(2026, 7, 23),
    );
    final identities = _MemoryIdentityRepository([identity]);

    await _pumpLockedVaultApp(
      tester,
      hostRepository: hosts,
      identityRepository: identities,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _tapAddHost(tester);

    await tester.ensureVisible(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(find.text(identity.displayName), findsOneWidget);
    expect(find.textContaining(identity.certificatePrincipal!), findsOneWidget);

    await tester.ensureVisible(find.text(identity.displayName));
    await tester.pumpAndSettle();
    await tester.tap(find.text(identity.displayName));
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'prod.example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'deploy',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    expect(hosts.hosts.single.identityIds, [identity.id]);
    expect(hosts.hosts.single.authKinds, {HostAuthKind.openSshCertificate});
  });

  testWidgets('host form deletes unlinked credentials from the context menu', (
    tester,
  ) async {
    final now = DateTime.utc(2026, 8, 29);
    final hosts = _MemoryHostRepository();
    hosts.hosts.add(
      HostConfig(
        id: HostId('linked-host'),
        displayName: 'Linked Host',
        hostname: 'linked.internal',
        username: 'ops',
        port: 22,
        authKinds: const {HostAuthKind.password},
        tags: const {},
        trustState: HostTrustState.unknown,
        identityIds: [IdentityId('linked-credential')],
        startupCommands: const [],
        jumpHostIds: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
    final linkedIdentity = IdentityConfig(
      id: IdentityId('linked-credential'),
      displayName: 'Linked credential',
      kind: IdentityKind.password,
      createdAt: now,
      updatedAt: now,
    );
    final freeIdentity = IdentityConfig(
      id: IdentityId('free-credential'),
      displayName: 'Free credential',
      kind: IdentityKind.password,
      createdAt: now,
      updatedAt: now,
    );
    final identities = _MemoryIdentityRepository([
      freeIdentity,
      linkedIdentity,
    ]);

    await _pumpLockedVaultApp(
      tester,
      hostRepository: hosts,
      identityRepository: identities,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _tapAddHost(tester);

    await tester.ensureVisible(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    // A credential still linked to a host cannot be deleted.
    await tester.tap(
      find.text(linkedIdentity.displayName),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete credential'));
    await tester.pumpAndSettle();
    expect(find.textContaining('still linked to'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Close'));
    await tester.pumpAndSettle();
    expect(await identities.read(linkedIdentity.id), isNotNull);
    expect(find.text(linkedIdentity.displayName), findsOneWidget);

    // An unlinked credential is deleted after confirmation.
    await tester.tap(
      find.text(freeIdentity.displayName),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete credential'));
    await tester.pumpAndSettle();
    expect(find.text('Delete credential?'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(await identities.read(freeIdentity.id), isNull);
    expect(find.text(freeIdentity.displayName), findsNothing);
  });

  testWidgets('host form creates credentials through password input', (
    tester,
  ) async {
    final hosts = _MemoryHostRepository();
    final identities = _MemoryIdentityRepository(const []);

    await _pumpLockedVaultApp(
      tester,
      hostRepository: hosts,
      identityRepository: identities,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _tapAddHost(tester);

    await tester.ensureVisible(find.text('Saved'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('credential-add-button')), findsNothing);
    expect(
      find.textContaining('save the host without credentials'),
      findsNothing,
    );
    await tester.tap(find.text('Password'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      's3cret',
    );

    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'deploy.example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'deploy',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    final created = (await identities.list()).single;
    expect(created.kind, IdentityKind.password);
    expect(hosts.hosts.single.identityIds, [created.id]);
  });

  testWidgets('settings can add a credential with a generated key pair', (
    tester,
  ) async {
    final hosts = _MemoryHostRepository();
    final identities = _MemoryIdentityRepository(const []);

    await _pumpLockedVaultApp(
      tester,
      hostRepository: hosts,
      identityRepository: identities,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Credentials'));
    await tester.pumpAndSettle();

    // Open the credential manager from the Credentials settings row.
    final credentialsDy = tester.getCenter(find.text('Credentials')).dy;
    final manageButtons = find.text('Manage');
    var target = manageButtons.first;
    var bestDistance = double.infinity;
    for (var index = 0; index < manageButtons.evaluate().length; index += 1) {
      final candidate = manageButtons.at(index);
      final distance = (tester.getCenter(candidate).dy - credentialsDy).abs();
      if (distance < bestDistance) {
        bestDistance = distance;
        target = candidate;
      }
    }
    await tester.tap(target);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('credentials-add-button')));
    await tester.pumpAndSettle();
    expect(find.text('Add Credential'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('credential-display-name-field')),
      'Generated key',
    );
    await tester.tap(find.text('Private Key'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('credential-generate-key-button')),
    );
    await tester.pumpAndSettle();

    // Show the public key for deployment while keeping private material hidden.
    expect(find.textContaining('ssh-ed25519 '), findsOneWidget);
    expect(find.textContaining('SHA256:'), findsOneWidget);
    expect(find.byKey(const ValueKey('host-private-key-field')), findsNothing);
    expect(find.text('Private key loaded'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('credential-save-button')));
    await tester.pumpAndSettle();

    final created = (await identities.list()).single;
    expect(created.displayName, 'Generated key');
    expect(created.kind, IdentityKind.privateKey);
    expect(created.secretRecordId, isNotNull);
    expect(created.publicKeyFingerprint, startsWith('SHA256:'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    final secret = await container
        .read(identityWriteServiceProvider)
        .readSecretMaterial(created);
    expect(secret?.privateKeyPem, contains('BEGIN OPENSSH PRIVATE KEY'));
    expect(find.text('Generated key'), findsOneWidget);
  });

  testWidgets('iOS offers Biometric unlock after vault creation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = SerlinkDatabase(NativeDatabase.memory());
    final transferQueue = TransferQueueController();
    final secretStore = InMemorySecretStore();
    addTearDown(database.close);
    addTearDown(transferQueue.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serlinkDatabaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const _IOSWithoutCloudKitCapabilities(),
          ),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          transferQueueControllerProvider.overrideWithValue(transferQueue),
          secretStoreProvider.overrideWithValue(secretStore),
          autoSyncEnabledProvider.overrideWithValue(false),
        ],
        child: const SerlinkApp(),
      ),
    );
    await _pumpUntilFound(tester, find.text('Create Vault'));

    await tester.enterText(
      find.byKey(const ValueKey('vault-passphrase-field')),
      'correct horse battery staple',
    );
    await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
    await _pumpUntilFound(tester, find.text('Recovery Key'));
    expect(tester.takeException(), isNull);

    expect(find.text('Recovery Key'), findsOneWidget);
    expect(find.text('Enable biometric unlock?'), findsNothing);

    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    final recoveryKey = find.byKey(const ValueKey('recovery-key-value'));
    await tester.ensureVisible(recoveryKey);
    await tester.pumpAndSettle();
    expect(recoveryKey.hitTestable(), findsOneWidget);
    expect(find.text('Copy').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('I have saved it'));
    tester.platformDispatcher.clearTextScaleFactorTestValue();
    tester.view.physicalSize = const Size(390, 844);
    await _pumpUntilFound(tester, find.text('Enable biometric unlock?'));
    expect(tester.takeException(), isNull);

    expect(find.text('Enable biometric unlock?'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Enable'));
    await _pumpUntil(
      tester,
      () =>
          container
              .read(vaultSessionControllerProvider)
              .value
              ?.localUnlockAvailable ==
          true,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(
      find.text('Biometric unlock enabled. Lock the vault to use biometrics.'),
      findsOneWidget,
    );
    final session = container.read(vaultSessionControllerProvider).value;
    expect(session?.localUnlockAvailable, isTrue);
  });

  testWidgets('sftp prompts for a default folder when root is unavailable', (
    tester,
  ) async {
    final database = SerlinkDatabase(NativeDatabase.memory());
    final transferQueue = TransferQueueController();
    final secretStore = InMemorySecretStore();
    final bootstrapVault = InMemoryVaultService(
      config: const VaultCryptoConfig.testing(),
    );
    final initialized = await bootstrapVault.initialize(
      passphrase: 'correct horse battery staple',
    );
    await DriftVaultHeaderStore(database).save(initialized.header);
    final records = DriftVaultRecordRepository(database);
    final hosts = EncryptedHostRepository(
      vault: bootstrapVault,
      records: records,
    );
    final identities = EncryptedIdentityRepository(
      vault: bootstrapVault,
      records: records,
    );
    final hostWriteService = HostWriteService(
      hosts: hosts,
      identities: identities,
      knownHosts: EncryptedKnownHostRepository(
        vault: bootstrapVault,
        records: records,
      ),
      tombstones: EncryptedSyncDeleteTombstoneRepository(
        vault: bootstrapVault,
        records: records,
      ),
      records: records,
      vault: bootstrapVault,
    );
    final host = await hostWriteService.createPasswordHost(
      const PasswordHostDraft(
        displayName: 'Restricted SFTP',
        hostname: 'restricted.internal',
        port: 22,
        username: 'ops',
        password: 'server-password',
        tags: {},
      ),
    );
    final sshService = _FakeSshSessionService()..sftp.deniedListPaths.add('/');

    addTearDown(database.close);
    addTearDown(transferQueue.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          serlinkDatabaseProvider.overrideWithValue(database),
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(
              operatingSystem: 'windows',
              targetPlatform: TargetPlatform.windows,
            ),
          ),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          sshSessionServiceProvider.overrideWithValue(sshService),
          transferQueueControllerProvider.overrideWithValue(transferQueue),
          secretStoreProvider.overrideWithValue(secretStore),
          autoSyncEnabledProvider.overrideWithValue(false),
          appPackageInfoProvider.overrideWith((ref) async {
            return _testPackageInfo();
          }),
        ],
        child: const SerlinkApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _pumpUntilFound(tester, find.text('Restricted SFTP'));

    await tester.tap(find.text('SFTP').first);
    await tester.pumpAndSettle();
    expect(find.text('Choose SFTP Start Folder'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('sftp-default-directory-field')),
      '/home/ops',
    );
    await tester.tap(
      find.byKey(const ValueKey('sftp-default-directory-submit-button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('/home/ops'), findsOneWidget);
    expect(find.text('home.env'), findsOneWidget);
    expect((await hosts.read(host.id))!.sftpDefaultDirectory, '/home/ops');
  });

  testWidgets('vault unlock exposes recovery code after repeated failures', (
    tester,
  ) async {
    final harness = await _pumpLockedVaultApp(tester);

    expect(find.text('Unlock Vault'), findsWidgets);
    expect(
      find.byKey(const ValueKey('vault-recovery-code-button')),
      findsNothing,
    );

    await _submitVaultPassphrase(
      tester,
      'wrong passphrase',
      expectSuccess: false,
    );
    expect(
      find.byKey(const ValueKey('vault-recovery-code-button')),
      findsNothing,
    );

    await _submitVaultPassphrase(tester, 'still wrong', expectSuccess: false);
    expect(
      find.byKey(const ValueKey('vault-recovery-code-button')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('vault-recovery-code-button')));
    await tester.pumpAndSettle();
    expect(find.text('Recovery Code'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('vault-recovery-code-field')),
      harness.recoveryKey.value,
    );
    await tester.tap(
      find.byKey(const ValueKey('vault-recovery-unlock-button')),
    );
    await _pumpUntilFound(tester, find.text('No Hosts'));
  });

  testWidgets('vault unlock keeps locked state while submitting', (
    tester,
  ) async {
    await _pumpLockedVaultApp(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    final unlockFuture = container
        .read(vaultSessionControllerProvider.notifier)
        .unlock(passphrase: 'correct horse battery staple');
    final pendingState = container.read(vaultSessionControllerProvider);

    expect(pendingState.hasValue, isTrue);
    expect(pendingState.isLoading, isFalse);
    expect(pendingState.requireValue.vaultState, VaultState.locked);
    expect(pendingState.requireValue.isBusy, isTrue);

    await unlockFuture;
    await tester.pumpAndSettle();
    expect(find.text('No Hosts'), findsOneWidget);
  });

  testWidgets('vault reset requires typed confirmation from recovery dialog', (
    tester,
  ) async {
    await _pumpLockedVaultApp(tester);

    await _submitVaultPassphrase(
      tester,
      'wrong passphrase',
      expectSuccess: false,
    );
    await _submitVaultPassphrase(tester, 'still wrong', expectSuccess: false);
    await tester.tap(find.byKey(const ValueKey('vault-recovery-code-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('vault-reset-entry-button')));
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Reset Vault'), findsOneWidget);
    expect(find.text('Reset Vault Permanently'), findsOneWidget);
    expect(
      find.text(
        'If this vault is synced, other devices using the same synced vault will also be reset and cleared.',
      ),
      findsOneWidget,
    );

    final resetButton = find.byKey(
      const ValueKey('vault-reset-confirm-button'),
    );
    expect(tester.widget<SerlinkFilledButton>(resetButton).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('vault-reset-confirmation-field')),
      'reset vault',
    );
    await tester.pump();
    expect(tester.widget<SerlinkFilledButton>(resetButton).onPressed, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('vault-reset-confirmation-field')),
      'RESET VAULT',
    );
    await tester.pump();
    expect(
      tester.widget<SerlinkFilledButton>(resetButton).onPressed,
      isNotNull,
    );
  });

  testWidgets('settings exposes recovery and reset while vault is locked', (
    tester,
  ) async {
    await _pumpLockedVaultApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final recoveryButton = find.byKey(
      const ValueKey('settings-vault-recovery-button'),
    );
    expect(recoveryButton, findsOneWidget);

    await tester.tap(recoveryButton);
    await tester.pumpAndSettle();
    expect(find.text('Recovery Code'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('vault-reset-entry-button')));
    await tester.pumpAndSettle();
    expect(find.text('Reset Vault'), findsOneWidget);
    expect(find.text('Reset Vault Permanently'), findsOneWidget);
  });

  testWidgets('settings shows Biometric unlock controls after enabling', (
    tester,
  ) async {
    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'windows',
        targetPlatform: TargetPlatform.windows,
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('vault-passphrase-field')),
      'correct horse battery staple',
    );
    await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
    await _pumpUntil(
      tester,
      () => find
          .byKey(const ValueKey('vault-passphrase-field'))
          .evaluate()
          .isEmpty,
    );

    await tester.tap(find.text('Settings'));
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('settings-local-unlock-switch')),
    );
    await tester.tap(
      find.byKey(const ValueKey('settings-local-unlock-switch')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enable biometric unlock?'), findsOneWidget);

    await tester.tap(find.widgetWithText(SerlinkFilledButton, 'Enable'));
    await tester.pumpAndSettle();
    expect(
      find.text('Biometric unlock enabled. Lock the vault to use biometrics.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lock'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('settings-local-unlock-button')),
    );

    expect(
      find.byKey(const ValueKey('settings-local-unlock-button')),
      findsOneWidget,
    );
    expect(find.text('Use biometrics'), findsOneWidget);
  });

  testWidgets('mobile settings controls stay compact and readable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'android',
        targetPlatform: TargetPlatform.android,
      ),
      syncDevices: [
        SyncDeviceMetadata(
          id: 'mobile-device',
          displayName: 'Pixel Fold',
          platform: 'android',
          createdAt: DateTime.utc(2026, 6, 1),
          lastSeenAt: DateTime.utc(2026, 6, 28),
        ),
        SyncDeviceMetadata(
          id: 'desktop-device',
          displayName: 'Studio Mac',
          platform: 'macos',
          createdAt: DateTime.utc(2026, 6, 2),
          lastSeenAt: DateTime.utc(2026, 6, 29),
        ),
      ],
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    container.read(syncConflictControllerProvider.notifier).setConflicts([
      SyncRecordConflict(
        id: VaultRecordId('host:mobile-conflict'),
        type: 'host',
        localRevision: 'local',
        remoteRevision: 'remote',
        title: 'Mobile conflict host',
        subtitle: 'Host - host:mobile-conflict',
      ),
    ], providerKind: SyncProviderKind.webDav);
    await tester.pump();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    final languageSelect = find.byKey(
      const ValueKey('settings-language-select'),
    );
    expect(languageSelect, findsOneWidget);
    final selectRect = tester.getRect(languageSelect);
    expect(selectRect.width, greaterThanOrEqualTo(108));
    expect(selectRect.width, lessThanOrEqualTo(116));
    expect(selectRect.height, lessThanOrEqualTo(42));
    final languageIconRect = tester.getRect(
      find.byKey(const ValueKey('settings-language-icon')),
    );
    expect(
      (selectRect.center.dy - languageIconRect.center.dy).abs(),
      lessThanOrEqualTo(4),
    );

    await tester.tap(languageSelect);
    await tester.pumpAndSettle();
    final chineseOption = find.text('Simplified Chinese');
    expect(chineseOption, findsOneWidget);
    expect(tester.getRect(chineseOption).width, greaterThan(96));
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();

    final localUnlockSwitch = find.byKey(
      const ValueKey('settings-local-unlock-switch'),
    );
    await tester.ensureVisible(localUnlockSwitch);
    await tester.pumpAndSettle();
    expect(localUnlockSwitch, findsOneWidget);
    final switchRect = tester.getRect(localUnlockSwitch);
    expect(switchRect.width, lessThanOrEqualTo(38));
    expect(switchRect.height, lessThanOrEqualTo(26));
    final localUnlockTitleRect = tester.getRect(find.text('Biometric unlock'));
    expect(
      (switchRect.center.dy - localUnlockTitleRect.center.dy).abs(),
      lessThanOrEqualTo(16),
    );

    final syncConflictButton = find.byKey(
      const ValueKey('settings-sync-conflicts-view-button'),
    );
    await tester.ensureVisible(syncConflictButton);
    await tester.pumpAndSettle();
    expect(syncConflictButton, findsOneWidget);
    expect(
      find.descendant(of: syncConflictButton, matching: find.text('View')),
      findsOneWidget,
    );
    expect(find.text('Use remote'), findsNothing);
    expect(find.text('Keep local'), findsNothing);

    final syncDevicesViewButton = find.byKey(
      const ValueKey('settings-sync-devices-view-button'),
    );
    await tester.ensureVisible(syncDevicesViewButton);
    await tester.pumpAndSettle();
    expect(syncDevicesViewButton, findsOneWidget);
    expect(find.text('2 devices registered.'), findsOneWidget);
    expect(find.textContaining('Last writer'), findsNothing);
    expect(
      find.byKey(const ValueKey('settings-sync-devices-reset-button')),
      findsNothing,
    );
    final devicesViewRect = tester.getRect(syncDevicesViewButton);
    expect(devicesViewRect.width, lessThanOrEqualTo(92));
    expect(devicesViewRect.height, lessThanOrEqualTo(32));

    await tester.tap(syncDevicesViewButton);
    await tester.pumpAndSettle();
    expect(find.text('Sync Devices'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sync-devices-dialog-reset-button')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings desktop layout matches golden', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 960);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'macos',
        targetPlatform: TargetPlatform.macOS,
      ),
      syncDevices: [
        SyncDeviceMetadata(
          id: 'desktop-device',
          displayName: 'Studio Mac',
          platform: 'macos',
          createdAt: DateTime.utc(2026, 6, 2),
          lastSeenAt: DateTime.utc(2026, 6, 29),
        ),
        SyncDeviceMetadata(
          id: 'mobile-device',
          displayName: 'Pixel Fold',
          platform: 'android',
          createdAt: DateTime.utc(2026, 6, 1),
          lastSeenAt: DateTime.utc(2026, 6, 28),
        ),
      ],
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings-columns')), findsOneWidget);
    expect(
      tester.getRect(find.byIcon(Icons.tune_outlined)).center.dx,
      tester.getRect(find.byIcon(Icons.language_outlined)).center.dx,
    );
    expect(
      tester.getRect(find.text('General')).left,
      tester.getRect(find.text('Language')).left,
    );

    final autoImport = tester.widget<SerlinkSwitch>(
      find.descendant(
        of: find.byKey(
          const ValueKey('settings-ssh-config-auto-import-switch'),
        ),
        matching: find.byType(SerlinkSwitch),
      ),
    );
    expect(autoImport.onChanged, isNotNull);
    expect(autoImport.value, isFalse);
    await _expectMacOsGolden('goldens/settings_desktop.png');

    final syncDevicesViewButton = find.byKey(
      const ValueKey('settings-sync-devices-view-button'),
    );
    await tester.ensureVisible(syncDevicesViewButton);
    await tester.pumpAndSettle();
    await tester.tap(syncDevicesViewButton);
    await tester.pumpAndSettle();

    await _expectMacOsGolden('goldens/settings_sync_devices_dialog.png');

    // Narrow desktop window: rows switch to the compact layout, controls must
    // stay right-aligned and the language select must not balloon in width.
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('settings-columns')), findsNothing);
    await _expectMacOsGolden('goldens/settings_compact.png');

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.view.physicalSize = const Size(1280, 960);
    await tester.pumpAndSettle();
    await _expectMacOsGolden('goldens/settings_desktop_dark.png');

    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.view.physicalSize = const Size(1280, 960);
    for (final locale in [
      const Locale('en'),
      const Locale('zh'),
      const Locale('ja'),
    ]) {
      tester.platformDispatcher.localesTestValue = [locale];
      await tester.pumpAndSettle();
      // Large text uses the full width, including when the window is wide.
      expect(find.byKey(const ValueKey('settings-columns')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const ValueKey('settings-about-version-label')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('background privacy screen is off by default', (tester) async {
    await _pumpLockedVaultApp(tester);

    expect(find.text('Unlock Vault'), findsWidgets);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(find.text('Unlock Vault'), findsWidgets);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
  });

  testWidgets('background privacy screen covers app when enabled', (
    tester,
  ) async {
    await _pumpLockedVaultApp(tester, protectBackground: true);

    expect(find.text('Unlock Vault'), findsWidgets);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    // The overlay covers the UI while the app subtree stays mounted.
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.icon == Icons.lock_outline &&
            widget.size == 42,
      ),
      findsOneWidget,
    );
    expect(find.text('Unlock Vault'), findsWidgets);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.icon == Icons.lock_outline &&
            widget.size == 42,
      ),
      findsNothing,
    );
    expect(find.text('Unlock Vault'), findsWidgets);
  });

  testWidgets('iOS keeps an SSH session open across brief backgrounding', (
    tester,
  ) async {
    final sshService = _FakeSshSessionService();
    final host = HostSummary(
      id: HostId('background-host'),
      displayName: 'Background Host',
      hostname: 'background.internal',
      username: 'ops',
      port: 22,
      authKinds: const {HostAuthKind.password},
      tags: const {},
      trustState: HostTrustState.trusted,
      createdAt: DateTime.utc(2026),
    );
    final resolver = StaticConnectionProfileResolver({
      host.id: StaticConnectionProfile(
        hostId: host.id,
        hostname: host.hostname,
        port: host.port,
        username: host.username,
        authMethods: [staticPasswordAuth('secret')],
      ),
    });
    await _pumpLockedVaultApp(
      tester,
      capabilities: const _IOSWithoutCloudKitCapabilities(),
      sshService: sshService,
      connectionProfileResolver: resolver,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    final controller = container.read(workspaceTabControllerProvider.notifier);
    await controller.openTerminal(host);
    await _pumpUntil(
      tester,
      () =>
          container.read(workspaceTabControllerProvider).activeTab?.lifecycle ==
          SessionLifecycleState.connected,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();

    expect(
      container.read(workspaceTabControllerProvider).activeTab?.lifecycle,
      SessionLifecycleState.connected,
    );
    expect(sshService.shell._done.isCompleted, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 30));
    expect(sshService.shell._done.isCompleted, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(
      container.read(workspaceTabControllerProvider).activeTab?.lifecycle,
      SessionLifecycleState.connected,
    );
    expect(sshService.shell._done.isCompleted, isFalse);
  });

  testWidgets('settings runtime exports diagnostic logs', (tester) async {
    await _pumpLockedVaultApp(tester);
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();

    expect(find.text('Diagnostic logs'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings-diagnostic-log-export-button')),
      findsOneWidget,
    );
    expect(find.text('Debug logging'), findsNothing);
    expect(find.text('Crash reporting'), findsNothing);
  });

  testWidgets('settings shows app version in the footer', (tester) async {
    await _pumpLockedVaultApp(tester);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('settings-about-version-label')),
    );
    await tester.pumpAndSettle();

    final versionLabelFinder = find.byKey(
      const ValueKey('settings-about-version-label'),
    );
    // Windows and Linux also show the brand in the sidebar title bar.
    final appTitle = find.descendant(
      of: find.ancestor(of: versionLabelFinder, matching: find.byType(Wrap)),
      matching: find.text('Serlink'),
    );
    expect(appTitle, findsOneWidget);
    expect(find.text('GitHub'), findsOneWidget);
    expect(find.text('https://github.com/backrunner/serlink'), findsNothing);
    expect(
      find.byKey(const ValueKey('settings-about-github-button')),
      findsOneWidget,
    );
    final versionLabel = find.byKey(
      const ValueKey('settings-about-version-label'),
    );
    expect(versionLabel, findsOneWidget);
    expect(find.text('Version 1.2.3 (45)'), findsOneWidget);
    final appTitleRect = tester.getRect(appTitle);
    final versionRect = tester.getRect(versionLabel);
    expect(versionRect.left, greaterThan(appTitleRect.right));
    expect(versionRect.center.dy, closeTo(appTitleRect.center.dy, 4));
  });

  testWidgets(
    'macOS App Store distribution hides local-only host affordances',
    (tester) async {
      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
          distribution: SerlinkDistribution.appStore,
        ),
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');

      await _pumpUntilFound(
        tester,
        find.byKey(const ValueKey('workspace-search-field')),
      );
      expect(_byTooltipLabel('Open local terminal tab'), findsNothing);
      expect(
        find.byKey(const ValueKey('workspace-search-field')),
        findsOneWidget,
      );

      await _tapAddHost(tester);

      expect(find.byKey(const ValueKey('host-password-field')), findsOneWidget);
      expect(find.text('Agent'), findsNothing);
      expect(
        find.byKey(const ValueKey('host-ssh-config-writeback-switch')),
        findsNothing,
      );
    },
  );

  testWidgets('macOS Direct add host defaults SSH config writeback off', (
    tester,
  ) async {
    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'macos',
        targetPlatform: TargetPlatform.macOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await _tapAddHost(tester);

    final writebackSwitch = find.byKey(
      const ValueKey('host-ssh-config-writeback-switch'),
    );
    expect(writebackSwitch, findsOneWidget);
    expect(
      tester.widget<SerlinkSwitchListTile>(writebackSwitch).value,
      isFalse,
    );
  });

  testWidgets('macOS Direct imported host keeps SSH config writeback on', (
    tester,
  ) async {
    final hosts = _DelayedHostRepository([
      _hostConfig(
        id: 'imported-host',
        displayName: 'Imported Host',
        hostname: 'imported.example.test',
        createdAt: DateTime.utc(2026, 7, 23),
        writeBackToSshConfig: true,
      ),
    ]);
    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'macos',
        targetPlatform: TargetPlatform.macOS,
      ),
      hostRepository: hosts,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _pumpUntil(tester, () => hosts.listRequested);
    hosts.completeList();
    await _pumpUntilFound(tester, find.text('Imported Host'));

    await _openHostContextMenu(tester, 'Imported Host');
    await tester.tap(find.text('Edit host'));
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('host-ssh-config-writeback-switch')),
    );
    await _pumpUntil(
      tester,
      () => tester
          .widget<SerlinkSwitchListTile>(
            find.byKey(const ValueKey('host-ssh-config-writeback-switch')),
          )
          .value,
    );

    expect(
      tester
          .widget<SerlinkSwitchListTile>(
            find.byKey(const ValueKey('host-ssh-config-writeback-switch')),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('iOS host form uses top actions and avoids the keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    final headerAddHostButton = find.byKey(const ValueKey('add-host-button'));
    expect(headerAddHostButton, findsOneWidget);
    await tester.tap(headerAddHostButton);
    await tester.pumpAndSettle();

    final formFrame = find.byKey(const ValueKey('host-form-scroll-frame'));
    expect(formFrame, findsOneWidget);
    final frameRect = tester.getRect(formFrame);
    expect(frameRect.left, lessThan(24));
    expect(frameRect.width, greaterThanOrEqualTo(348));
    expect(frameRect.height, greaterThan(440));
    expect(frameRect.height, greaterThan(600));
    expect(find.byType(CupertinoNavigationBar), findsOneWidget);
    expect(find.byType(CupertinoTextField), findsWidgets);
    final save = find.byKey(const ValueKey('host-save-button'));
    final cancel = find.text('Cancel');
    expect(tester.getRect(save).bottom, lessThan(frameRect.top));
    expect(tester.getRect(save).center.dy, tester.getRect(cancel).center.dy);
    expect(tester.getRect(save).height, greaterThanOrEqualTo(44));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final password = find.byKey(const ValueKey('host-password-field'));
    await tester.ensureVisible(password);
    await tester.pumpAndSettle();
    expect(tester.getRect(password).bottom, lessThanOrEqualTo(544));
    expect(tester.getRect(save).bottom, lessThan(100));
    expect(tester.takeException(), isNull);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
  });

  testWidgets('iOS list header actions live in the mobile title bar', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    expect(find.byKey(const ValueKey('add-host-button')), findsOneWidget);
    final addHostRect = tester.getRect(
      find.byKey(const ValueKey('add-host-button')),
    );
    expect(addHostRect.width, 44);
    expect(addHostRect.height, 44);
    final headerTitleRow = find.byKey(
      const ValueKey('mobile-header-title-row'),
    );
    final headerTitle = find.descendant(
      of: headerTitleRow,
      matching: find.text('Hosts'),
    );
    expect(headerTitle, findsOneWidget);

    await tester.tap(find.text('Sessions'));
    await tester.pumpAndSettle();

    final newSessionButton = find.byKey(
      const ValueKey('mobile-new-session-button'),
    );
    expect(newSessionButton, findsOneWidget);
    final newSessionRect = tester.getRect(newSessionButton);
    expect(newSessionRect.width, 44);
    expect(newSessionRect.height, 44);

    await tester.tap(find.text('Snippets'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('add-snippet-button')), findsOneWidget);
    expect(find.text('No Snippets'), findsOneWidget);
    expect(
      find.text('Add command snippets to reuse frequent terminal commands.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('empty-add-snippet-button')),
      findsOneWidget,
    );
  });

  testWidgets('iOS host row long press and swipe are exclusive', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await tester.tap(find.byKey(const ValueKey('add-host-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Swipe Delete Host',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'swipe-delete.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    expect(find.text('Swipe Delete Host'), findsOneWidget);
    final hostRow = find.ancestor(
      of: find.text('Swipe Delete Host'),
      matching: find.byType(ListRow),
    );
    expect(hostRow, findsOneWidget);
    final hostTopGap =
        tester.getRect(hostRow).top -
        tester
            .getRect(find.byKey(const ValueKey('mobile-workspace-search-bar')))
            .bottom;
    expect(hostTopGap, inInclusiveRange(6, 10));

    await tester.tap(find.text('Sessions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hosts'));
    await tester.pump();

    expect(find.text('Loading encrypted host records'), findsNothing);
    expect(find.text('Swipe Delete Host'), findsOneWidget);
    await tester.pumpAndSettle();

    await tester.tap(
      find.text('Swipe Delete Host'),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit host'), findsNothing);
    expect(find.text('Delete host'), findsNothing);

    await tester.longPress(find.text('Swipe Delete Host'));
    await tester.pumpAndSettle();
    final menu = find.byType(CupertinoActionSheet);
    expect(menu, findsOneWidget);
    expect(find.byKey(const ValueKey('mobile-host-edit-button')), findsNothing);
    await tester.tap(
      find.descendant(of: menu, matching: find.text('Edit host')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit Host'), findsOneWidget);
    await tester.tap(find.widgetWithText(SerlinkTextButton, 'Cancel'));
    await tester.pumpAndSettle();

    for (final keyPrefix in ['terminal', 'sftp']) {
      final buttonRect = tester.getRect(
        find.byKey(ValueKey('mobile-host-$keyPrefix-button')),
      );
      final iconRect = tester.getRect(
        find.byKey(ValueKey('mobile-host-$keyPrefix-icon')),
      );
      expect(buttonRect.width, 44);
      expect(buttonRect.height, 44);
      expect(
        (buttonRect.center.dx - iconRect.center.dx).abs(),
        lessThanOrEqualTo(0.5),
      );
      expect(
        (buttonRect.center.dy - iconRect.center.dy).abs(),
        lessThanOrEqualTo(0.5),
      );
    }

    await tester.drag(find.text('Swipe Delete Host'), const Offset(-130, 0));
    await tester.pumpAndSettle();
    final editButton = find.byKey(const ValueKey('mobile-host-edit-button'));
    final editIcon = find.byKey(const ValueKey('mobile-host-edit-icon'));
    final deleteButton = find.byKey(
      const ValueKey('mobile-host-delete-button'),
    );
    final deleteIcon = find.byKey(const ValueKey('mobile-host-delete-icon'));
    expect(editButton, findsOneWidget);
    expect(editIcon, findsOneWidget);
    expect(deleteButton, findsOneWidget);
    expect(deleteIcon, findsOneWidget);
    await tester.longPressAt(tester.getCenter(hostRow));
    await tester.pumpAndSettle();
    expect(menu, findsNothing);
    expect(editButton, findsOneWidget);
    expect(
      find.descendant(of: editButton, matching: find.text('Edit host')),
      findsNothing,
    );
    expect(
      find.descendant(of: deleteButton, matching: find.text('Delete')),
      findsNothing,
    );
    final editButtonRect = tester.getRect(editButton);
    final editIconRect = tester.getRect(editIcon);
    final deleteButtonRect = tester.getRect(deleteButton);
    final deleteIconRect = tester.getRect(deleteIcon);
    final swipedHostRowRect = tester.getRect(hostRow);
    final hostEditGap = editButtonRect.left - swipedHostRowRect.right;
    final editDeleteGap = deleteButtonRect.left - editButtonRect.right;
    expect(editButtonRect.width, 44);
    expect(editButtonRect.height, 44);
    expect(deleteButtonRect.width, 44);
    expect(deleteButtonRect.height, 44);
    expect(editButtonRect.center.dx, lessThan(deleteButtonRect.center.dx));
    expect(hostEditGap, moreOrLessEquals(editDeleteGap, epsilon: 0.5));
    expect(hostEditGap, moreOrLessEquals(SerlinkSpacing.sm, epsilon: 0.5));
    expect(
      tester.widget<SerlinkPressable>(editButton).borderRadius,
      SerlinkRadii.dialog,
    );
    expect(
      tester.widget<SerlinkPressable>(deleteButton).borderRadius,
      SerlinkRadii.dialog,
    );
    expect(
      (editButtonRect.center.dx - editIconRect.center.dx).abs(),
      lessThanOrEqualTo(0.5),
    );
    expect(
      (editButtonRect.center.dy - editIconRect.center.dy).abs(),
      lessThanOrEqualTo(0.5),
    );
    expect(
      (deleteButtonRect.center.dx - deleteIconRect.center.dx).abs(),
      lessThanOrEqualTo(0.5),
    );
    expect(
      (deleteButtonRect.center.dy - deleteIconRect.center.dy).abs(),
      lessThanOrEqualTo(0.5),
    );

    await tester.tap(editButton);
    await tester.pumpAndSettle();

    expect(find.text('Edit Host'), findsOneWidget);

    await tester.tap(find.widgetWithText(SerlinkTextButton, 'Cancel'));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Swipe Delete Host'), const Offset(-130, 0));
    await tester.pumpAndSettle();

    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Delete host?'), findsOneWidget);
    expect(find.text('Swipe Delete Host'), findsOneWidget);
  });

  testWidgets('iOS SFTP pane keeps controls within the viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await _tapAddHost(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Mobile SFTP',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'mobile.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    await tester.tap(_byTooltipLabel('SFTP'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('sftp-path-display')), findsOneWidget);
    expect(find.byKey(const ValueKey('sftp-search-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('sftp-hidden-toggle')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('sftp-new-folder-button')),
      findsOneWidget,
    );
    expect(find.text('app.env'), findsOneWidget);
    expect(find.textContaining('rw-r-----'), findsOneWidget);
    final listRect = tester.getRect(
      find.byKey(const ValueKey('sftp-entry-list')),
    );
    expect(
      tester.getTopLeft(find.text('app.env')).dy - listRect.top,
      lessThan(20),
    );

    for (final finder in [
      find.byKey(const ValueKey('sftp-path-display')),
      find.byKey(const ValueKey('sftp-search-field')),
      find.byKey(const ValueKey('sftp-hidden-toggle')),
      find.byKey(const ValueKey('sftp-new-folder-button')),
      find.text('app.env'),
    ]) {
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(390));
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS terminal accessory sends control sequences to shell', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sshService = _FakeSshSessionService();

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
      sshService: sshService,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await _tapAddHost(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Mobile Terminal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'terminal.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    await tester.tap(_byTooltipLabel('Terminal'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('terminal-viewport-clip')),
      findsOneWidget,
    );
    sshService.shell.writes.clear();

    await tester.tap(find.byKey(const ValueKey('terminal-key-tab')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-insert')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-delete')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-arrow-up')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-arrow-left')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-page-up')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-page-down')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-ctrl')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-arrow-right')));
    await tester.tap(
      find.byKey(const ValueKey('terminal-key-function-toggle')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('terminal-key-f1')));
    await tester.tap(find.byKey(const ValueKey('terminal-key-f12')));
    await tester.pump();

    expect(sshService.shell.writes, [
      terminalControlInputSequence(
        TerminalControlInputKey.tab,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.insert,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.delete,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.arrowUp,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.arrowLeft,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.pageUp,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.pageDown,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.arrowRight,
        const TerminalModifierLatch(ctrl: true),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.f1,
        const TerminalModifierLatch(),
      ),
      terminalControlInputSequence(
        TerminalControlInputKey.f12,
        const TerminalModifierLatch(),
      ),
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS terminal soft keyboard backspace reaches shell', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final sshService = _FakeSshSessionService();

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
      sshService: sshService,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await _tapAddHost(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Mobile Backspace',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'backspace.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    await tester.tap(_byTooltipLabel('Terminal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    final terminalView = tester.widget<TerminalView>(find.byType(TerminalView));
    expect(terminalView.keyboardType, TextInputType.text);
    final setClientCall = tester.testTextInput.log.lastWhere(
      (call) => call.method == 'TextInput.setClient',
    );
    final setClientConfig =
        (setClientCall.arguments! as List<Object?>)[1]! as Map<String, Object?>;
    expect(
      (setClientConfig['inputType']! as Map<String, Object?>)['name'],
      'TextInputType.text',
    );
    expect(
      setClientConfig['smartDashesType'],
      SmartDashesType.disabled.index.toString(),
    );
    expect(
      setClientConfig['smartQuotesType'],
      SmartQuotesType.disabled.index.toString(),
    );

    final keyboardButton = find.byKey(const ValueKey('terminal-key-keyboard'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: keyboardButton,
        matching: find.byIcon(Icons.keyboard_hide_outlined),
      ),
      findsOneWidget,
    );

    await tester.tap(keyboardButton);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isFalse);

    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: keyboardButton,
        matching: find.byIcon(Icons.keyboard_outlined),
      ),
      findsOneWidget,
    );

    await tester.tap(keyboardButton);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);

    terminalView.terminal.write('\x1b[?1049h');
    await tester.pump();
    expect(terminalView.terminal.isUsingAltBuffer, isTrue);
    sshService.shell.writes.clear();

    await tester.tap(find.byKey(const ValueKey('terminal-key-ctrl')));
    await tester.pump();
    tester.testTextInput.enterText('  j');
    await tester.idle();
    expect(sshService.shell.writes, ['\n']);
    sshService.shell.writes.clear();

    await tester.testTextInput.receiveAction(TextInputAction.newline);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '  \n',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await tester.idle();
    await tester.pump();
    expect(sshService.shell.writes, ['\r']);
    sshService.shell.writes.clear();

    await tester.tap(find.byKey(const ValueKey('terminal-key-alt')));
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.newline);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '  \n',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await tester.idle();
    await tester.pump();
    expect(sshService.shell.writes, ['\x1b\r']);
    sshService.shell.writes.clear();

    for (var i = 0; i < 2; i += 1) {
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: ' ',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await tester.idle();
    }
    await tester.pump();

    expect(sshService.shell.writes, ['\x7f', '\x7f']);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
    'iOS terminal tabs scroll without drag and use overflow actions',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');

      await _tapAddHost(tester);
      await tester.enterText(
        find.byKey(const ValueKey('host-display-name-field')),
        'Mobile Split',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-hostname-field')),
        'split.internal',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-username-field')),
        'ops',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-password-field')),
        'server-password',
      );
      await tester.tap(find.byKey(const ValueKey('host-save-button')));
      await tester.pumpAndSettle();

      await tester.tap(_byTooltipLabel('Terminal'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hosts'));
      await tester.pumpAndSettle();
      await tester.tap(_byTooltipLabel('Terminal'));
      await tester.pumpAndSettle();

      final tabStrip = tester.widget<ListView>(
        find.byKey(const ValueKey('workspace-tab-strip')),
      );
      expect(tabStrip.scrollDirection, Axis.horizontal);
      final tabFinders = find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value != 'workspace-tab-strip' &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'workspace-tab-',
            ),
      );
      expect(tabFinders, findsNWidgets(2));
      for (final tab in tabFinders.evaluate()) {
        expect(
          find.ancestor(
            of: find.byWidget(tab.widget),
            matching: find.byWidgetPredicate((widget) => widget is Draggable),
          ),
          findsNothing,
        );
      }

      final overflowButton = find.byKey(
        const ValueKey('terminal-toolbar-overflow-button'),
      );
      expect(overflowButton, findsOneWidget);
      final newSession = find.byKey(
        const ValueKey('mobile-new-session-button'),
      );
      expect(
        tester.getCenter(overflowButton).dx,
        moreOrLessEquals(tester.getCenter(newSession).dx),
      );
      expect(tester.getSize(overflowButton), const Size.square(44));
      final splitRight = find.byKey(
        const ValueKey('terminal-split-right-button'),
      );
      final splitDown = find.byKey(
        const ValueKey('terminal-split-down-button'),
      );
      expect(splitRight, findsNothing);
      expect(splitDown, findsNothing);
      expect(_byTooltipLabel('Close pane'), findsNothing);

      await tester.tap(overflowButton);
      await tester.pumpAndSettle();
      expect(splitRight, findsOneWidget);
      expect(splitDown, findsOneWidget);

      final splitRightTarget = find.descendant(
        of: splitRight,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox && widget.decoration is ShapeDecoration,
        ),
      );
      final splitDownTarget = find.descendant(
        of: splitDown,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox && widget.decoration is ShapeDecoration,
        ),
      );
      expect(splitRightTarget, findsOneWidget);
      expect(splitDownTarget, findsOneWidget);
      final menuItemGap =
          tester.getRect(splitDownTarget).top -
          tester.getRect(splitRightTarget).bottom;
      expect(menuItemGap, greaterThanOrEqualTo(4));

      await tester.tap(find.byKey(const ValueKey('terminal-settings-button')));
      await tester.pumpAndSettle();

      final settingsSheet = find.byKey(
        const ValueKey('terminal-settings-sheet'),
      );
      final settingsScrollFrame = find.byKey(
        const ValueKey('terminal-settings-scroll-frame'),
      );
      expect(find.byType(FDialog), findsNothing);
      expect(settingsSheet, findsOneWidget);
      expect(settingsScrollFrame, findsOneWidget);
      expect(
        tester.getCenter(find.text('Save for host')).dy,
        moreOrLessEquals(tester.getCenter(find.text('Done')).dy, epsilon: 1),
      );
      final settingsSheetRect = tester.getRect(settingsSheet);
      expect(settingsSheetRect.top, greaterThanOrEqualTo(59));
      expect(settingsSheetRect.bottom, lessThanOrEqualTo(844));
      expect(
        tester.getSize(settingsScrollFrame).height,
        lessThanOrEqualTo(500),
      );

      for (final (width, textScale) in [
        (320.0, 1.0),
        (320.0, 1.5),
        (430.0, 1.0),
      ]) {
        tester.view.physicalSize = Size(width, 844);
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        await tester.pumpAndSettle();
        expect(
          tester.getCenter(find.text('Save for host')).dy,
          moreOrLessEquals(tester.getCenter(find.text('Done')).dy, epsilon: 1),
        );
        expect(tester.getRect(find.text('Done')).right, lessThan(width));
        expect(tester.takeException(), isNull);
      }
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(844, 390);
      tester.view.padding = const FakeViewPadding(
        left: 44,
        right: 25,
        bottom: 21,
      );
      tester.view.viewPadding = const FakeViewPadding(
        left: 44,
        right: 25,
        bottom: 21,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(overflowButton).dx,
        moreOrLessEquals(tester.getCenter(newSession).dx),
      );
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
      await tester.pumpAndSettle();
      await tester.tap(overflowButton);
      await tester.pumpAndSettle();

      await tester.tap(splitRight);
      await tester.pumpAndSettle();
      expect(_byTooltipLabel('Close pane'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('iOS terminal accessory arranges navigation keys in two rows', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    await _tapAddHost(tester);
    await tester.enterText(
      find.byKey(const ValueKey('host-display-name-field')),
      'Mobile Terminal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-hostname-field')),
      'terminal.internal',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-username-field')),
      'ops',
    );
    await tester.enterText(
      find.byKey(const ValueKey('host-password-field')),
      'server-password',
    );
    await tester.tap(find.byKey(const ValueKey('host-save-button')));
    await tester.pumpAndSettle();

    await tester.tap(_byTooltipLabel('Terminal'));
    await tester.pumpAndSettle();

    final bar = tester.getRect(
      find.byKey(const ValueKey('terminal-accessory-bar')),
    );
    expect(bar.height, lessThanOrEqualTo(72));
    final barDecoration =
        tester
                .widget<DecoratedBox>(
                  find.byKey(const ValueKey('terminal-accessory-bar')),
                )
                .decoration
            as BoxDecoration;
    final barBorder = barDecoration.border! as Border;
    expect(barBorder.top.width, barBorder.bottom.width);
    expect(barBorder.top.color, barBorder.bottom.color);

    final ctrl = _rectForKey(tester, 'terminal-key-ctrl');
    final tab = _rectForKey(tester, 'terminal-key-tab');
    expect(ctrl.center.dy, lessThan(tab.center.dy));

    final insert = _rectForKey(tester, 'terminal-key-insert');
    final delete = _rectForKey(tester, 'terminal-key-delete');
    final home = _rectForKey(tester, 'terminal-key-home');
    final end = _rectForKey(tester, 'terminal-key-end');
    expect(insert.center.dy, closeTo(delete.center.dy, 1));
    expect(home.center.dy, closeTo(end.center.dy, 1));
    expect(insert.center.dy, lessThan(home.center.dy));
    expect(insert.center.dx, closeTo(home.center.dx, 1));
    expect(delete.center.dx, closeTo(end.center.dx, 1));

    final arrowUp = _rectForKey(tester, 'terminal-key-arrow-up');
    final arrowLeft = _rectForKey(tester, 'terminal-key-arrow-left');
    final arrowDown = _rectForKey(tester, 'terminal-key-arrow-down');
    final arrowRight = _rectForKey(tester, 'terminal-key-arrow-right');

    expect(arrowUp.center.dy, lessThan(arrowDown.center.dy));
    expect(arrowUp.center.dx, closeTo(arrowDown.center.dx, 1));
    expect(arrowLeft.center.dx, lessThan(arrowDown.center.dx));
    expect(arrowDown.center.dx, lessThan(arrowRight.center.dx));
    expect(arrowLeft.center.dy, closeTo(arrowDown.center.dy, 1));
    expect(arrowRight.center.dy, closeTo(arrowDown.center.dy, 1));

    final pageUp = _rectForKey(tester, 'terminal-key-page-up');
    final pageDown = _rectForKey(tester, 'terminal-key-page-down');
    expect(pageUp.center.dy, closeTo(pageDown.center.dy, 1));
    expect(pageUp.center.dx, lessThan(pageDown.center.dx));
    expect(pageDown.right, lessThanOrEqualTo(390));

    expect(find.byKey(const ValueKey('terminal-key-f1')), findsNothing);
    await tester.tap(
      find.byKey(const ValueKey('terminal-key-function-toggle')),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('terminal-key-f1')), findsOneWidget);
    expect(find.byKey(const ValueKey('terminal-key-f12')), findsOneWidget);

    final f1 = _rectForKey(tester, 'terminal-key-f1');
    final f7 = _rectForKey(tester, 'terminal-key-f7');
    final f12 = _rectForKey(tester, 'terminal-key-f12');
    expect(f1.center.dy, lessThan(f7.center.dy));
    expect(f1.center.dx, closeTo(f7.center.dx, 1));
    expect(f12.right, lessThanOrEqualTo(390));

    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'hosts show loading while encrypted records initialize after unlock',
    (tester) async {
      final database = SerlinkDatabase(NativeDatabase.memory());
      final transferQueue = TransferQueueController();
      final secretStore = InMemorySecretStore();
      final bootstrapVault = InMemoryVaultService(
        config: const VaultCryptoConfig.testing(),
      );
      final initialized = await bootstrapVault.initialize(
        passphrase: 'correct horse battery staple',
      );
      await DriftVaultHeaderStore(database).save(initialized.header);
      await DriftVaultRecordRepository(database).upsert(
        await bootstrapVault.encryptRecord(
          id: VaultRecordId('loading-test-record'),
          type: 'test',
          plaintext: utf8.encode('secret'),
        ),
      );
      final now = DateTime.utc(2026);
      final hosts = _DelayedHostRepository([
        HostConfig(
          id: HostId('persisted-host'),
          displayName: 'Persisted Bastion',
          hostname: 'persisted.internal',
          username: 'ops',
          port: 22,
          authKinds: const {HostAuthKind.password},
          tags: const {},
          trustState: HostTrustState.unknown,
          identityIds: const [],
          startupCommands: const [],
          jumpHostIds: const [],
          createdAt: now,
          updatedAt: now,
        ),
      ]);

      addTearDown(database.close);
      addTearDown(transferQueue.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            serlinkDatabaseProvider.overrideWithValue(database),
            platformCapabilitiesProvider.overrideWithValue(
              const PlatformCapabilities(
                operatingSystem: 'windows',
                targetPlatform: TargetPlatform.windows,
              ),
            ),
            vaultCryptoConfigProvider.overrideWithValue(
              const VaultCryptoConfig.testing(),
            ),
            hostRepositoryProvider.overrideWithValue(hosts),
            sshSessionServiceProvider.overrideWithValue(
              _FakeSshSessionService(),
            ),
            transferQueueControllerProvider.overrideWithValue(transferQueue),
            secretStoreProvider.overrideWithValue(secretStore),
            autoSyncEnabledProvider.overrideWithValue(false),
            cloudKitAvailabilityCheckProvider.overrideWithValue(
              () async => false,
            ),
            appPackageInfoProvider.overrideWith((ref) async {
              return _testPackageInfo();
            }),
          ],
          child: const SerlinkApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('vault-passphrase-field')),
        'correct horse battery staple',
      );
      await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
      await _pumpUntil(tester, () => hosts.listRequested);
      await tester.pump();

      expect(find.text('Loading encrypted host records'), findsOneWidget);
      expect(find.text('Loading encrypted host records.'), findsNothing);
      expect(find.byType(SerlinkLoadingIndicator), findsOneWidget);
      expect(find.text('No Hosts'), findsNothing);

      hosts.completeList();
      await _pumpUntilFound(tester, find.text('Persisted Bastion'));

      expect(find.text('Persisted Bastion'), findsOneWidget);
      expect(find.text('ops@persisted.internal:22'), findsOneWidget);
    },
  );

  testWidgets('sidebar retains scroll positions and clears locked content', (
    tester,
  ) async {
    final hosts = _DelayedHostRepository([
      for (var i = 0; i < 30; i++)
        _hostConfig(
          id: 'retained-$i',
          displayName: 'Retained Host $i',
          hostname: 'host-$i.internal',
          createdAt: DateTime.utc(2026, 1, 1).add(Duration(minutes: i)),
        ),
    ])..completeList();
    await _pumpLockedVaultApp(tester, hostRepository: hosts);
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await tester.pumpAndSettle();

    final hostList = find.byType(AnimatedList);
    final listState = tester.state(hostList);
    final hostScroll = tester.state<ScrollableState>(
      find.descendant(of: hostList, matching: find.byType(Scrollable)),
    );
    await tester.drag(hostList, const Offset(0, -500));
    await tester.pumpAndSettle();
    final hostOffset = hostScroll.position.pixels;
    expect(hostOffset, greaterThan(0));

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(AnimatedList), findsNothing);
    final version = find.byKey(const ValueKey('settings-about-version-label'));
    await tester.ensureVisible(version);
    await tester.pumpAndSettle();
    final settingsScroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const PageStorageKey('settings-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final settingsOffset = settingsScroll.position.pixels;
    expect(settingsOffset, greaterThan(0));

    await tester.tap(find.text('Hosts'));
    await tester.pump();
    expect(tester.state(hostList), same(listState));
    expect(hostScroll.position.pixels, hostOffset);
    expect(find.byType(SerlinkLoadingIndicator), findsNothing);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(settingsScroll.position.pixels, settingsOffset);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    await container.read(vaultSessionControllerProvider.notifier).lock();
    await tester.pumpAndSettle();
    expect(find.byType(AnimatedList, skipOffstage: false), findsNothing);
    expect(
      find.byKey(const ValueKey('vault-passphrase-field'), skipOffstage: false),
      findsNothing,
    );
    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('vault-passphrase-field')),
      'unfinished passphrase',
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hosts'));
    await tester.pump();
    expect(
      tester
          .widget<SerlinkTextField>(
            find.byKey(const ValueKey('vault-passphrase-field')),
          )
          .controller
          ?.text,
      isEmpty,
    );
    expect(find.byType(EntranceFade), findsNothing);
  });

  testWidgets('sidebar retains terminal state and restores keyboard focus', (
    tester,
  ) async {
    final localTerminal = _FakeLocalTerminalService();
    await _pumpLockedVaultApp(tester, localTerminal: localTerminal);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    await container
        .read(workspaceTabControllerProvider.notifier)
        .openLocalTerminal();
    await tester.pumpAndSettle();
    final terminalView = find.byType(TerminalView);
    final terminalState = tester.state(terminalView);
    final focus = tester.widget<TerminalView>(terminalView).focusNode!;
    expect(focus.hasFocus, isTrue);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
    expect(focus.canRequestFocus, isFalse);
    expect(find.byType(TerminalView), findsNothing);
    localTerminal.shells.single.writes.clear();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    expect(localTerminal.shells.single.writes, isEmpty);

    await tester.tap(find.text('Sessions'));
    await tester.pump();
    await tester.pump();
    expect(tester.state(terminalView), same(terminalState));
    expect(focus.hasFocus, isTrue);
    expect(localTerminal.shells, hasLength(1));
  });

  for (final grouped in [false, true]) {
    testWidgets(
      'hosts entrance animation plays once per unlock (grouped: $grouped)',
      (tester) async {
        final now = DateTime.utc(2026);
        final hosts = _DelayedHostRepository([
          _hostConfig(
            id: 'animated-host',
            groupId: grouped ? 'Production' : null,
            displayName: 'Animated Bastion',
            hostname: 'animated.internal',
            createdAt: now,
          ),
          _hostConfig(
            id: 'animated-db',
            displayName: 'Animated Database',
            hostname: 'db.internal',
            createdAt: now.subtract(const Duration(days: 1)),
          ),
        ])..completeList();

        await _pumpLockedVaultApp(tester, hostRepository: hosts);
        await _submitVaultPassphrase(tester, 'correct horse battery staple');
        await _pumpUntilFound(tester, find.text('Animated Bastion'));

        expect(find.byType(EntranceFade), findsNWidgets(grouped ? 4 : 2));
        if (grouped) {
          final header = find.ancestor(
            of: find.byKey(const ValueKey('host-group-Production')),
            matching: find.byType(EntranceFade),
          );
          final row = find.ancestor(
            of: find.text('Animated Bastion'),
            matching: find.byType(EntranceFade),
          );
          final ungrouped = find.ancestor(
            of: find.byKey(const ValueKey('host-group-')),
            matching: find.byType(EntranceFade),
          );
          expect(header, findsOneWidget);
          expect(ungrouped, findsOneWidget);
          await tester.pump(const Duration(milliseconds: 40));
          await tester.pump(const Duration(milliseconds: 80));
          double opacity(Finder entrance) => tester
              .widget<Opacity>(
                find
                    .descendant(of: entrance, matching: find.byType(Opacity))
                    .first,
              )
              .opacity;
          expect(opacity(header), allOf(greaterThan(0), lessThan(1)));
          expect(
            opacity(row),
            allOf(greaterThan(0), lessThan(opacity(header))),
          );
          expect(opacity(ungrouped), lessThan(opacity(row)));
        }

        await tester.tap(find.text('Sessions'));
        await tester.pumpAndSettle();
        expect(find.byType(EntranceFade), findsNothing);

        await tester.tap(find.text('Hosts'));
        await tester.pump();

        expect(find.text('Animated Bastion'), findsOneWidget);
        expect(find.text('Animated Database'), findsOneWidget);
        expect(find.byType(EntranceFade), findsNothing);
      },
    );
  }

  testWidgets('synced hosts animate into the existing list', (tester) async {
    final now = DateTime.utc(2026);
    final hosts = _DelayedHostRepository([
      _hostConfig(
        id: 'local-host',
        displayName: 'Local Bastion',
        hostname: 'local.internal',
        createdAt: now,
      ),
    ])..completeList();

    await _pumpLockedVaultApp(tester, hostRepository: hosts);
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _pumpUntilFound(tester, find.text('Local Bastion'));
    await tester.pumpAndSettle();

    final syncedHost = _hostConfig(
      id: 'synced-host',
      displayName: 'Synced Bastion',
      hostname: 'synced.internal',
      createdAt: now.add(const Duration(minutes: 1)),
    );
    hosts.add(syncedHost);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    container
        .read(vaultRecordChangeBusProvider)
        .notify(
          VaultRecordChange(
            kind: VaultRecordChangeKind.upsert,
            id: VaultRecordId('host:${syncedHost.id.value}'),
            type: 'host',
            origin: VaultRecordChangeOrigin.remoteSync,
          ),
        );

    await _pumpUntilFound(tester, find.text('Synced Bastion'));
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Synced Bastion'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, greaterThan(0));
    expect(fade.opacity.value, lessThan(1));
    expect(find.text('Local Bastion'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text('Synced Bastion'),
        matching: find.byType(EntranceFade),
      ),
      findsNothing,
    );

    await tester.pump(const Duration(milliseconds: 240));
    expect(fade.opacity.value, 1);
  });

  testWidgets('hosts can be sorted from the header menu', (tester) async {
    final hosts = _DelayedHostRepository([
      _hostConfig(
        id: 'zulu',
        displayName: 'Zulu Jump',
        hostname: 'zulu.internal',
        createdAt: DateTime.utc(2026, 6, 18, 10),
        lastConnectedAt: DateTime.utc(2026, 6, 20),
      ),
      _hostConfig(
        id: 'alpha',
        displayName: 'Alpha Bastion',
        hostname: 'alpha.internal',
        createdAt: DateTime.utc(2026, 6, 18, 12),
        lastConnectedAt: DateTime.utc(2026, 6, 21),
      ),
      _hostConfig(
        id: 'mid',
        displayName: 'Mid Recently Added',
        hostname: 'mid.internal',
        createdAt: DateTime.utc(2026, 6, 18, 14),
      ),
    ]);

    await _pumpLockedVaultApp(tester, hostRepository: hosts);
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _pumpUntil(tester, () => hosts.listRequested);
    hosts.completeList();
    await _pumpUntilFound(tester, find.text('Mid Recently Added'));

    _expectTextVerticalOrder(tester, [
      'Mid Recently Added',
      'Alpha Bastion',
      'Zulu Jump',
    ]);

    await tester.tap(find.byKey(const ValueKey('sort-hosts-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sort by name'));
    await tester.pumpAndSettle();

    _expectTextVerticalOrder(tester, [
      'Alpha Bastion',
      'Mid Recently Added',
      'Zulu Jump',
    ]);

    await tester.tap(find.byKey(const ValueKey('sort-hosts-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sort by last connection'));
    await tester.pumpAndSettle();

    _expectTextVerticalOrder(tester, [
      'Alpha Bastion',
      'Zulu Jump',
      'Mid Recently Added',
    ]);
  });

  testWidgets('desktop hosts header orders search, filter, terminal, and add', (
    tester,
  ) async {
    final hosts = _DelayedHostRepository([
      _hostConfig(
        id: 'alpha',
        displayName: 'Alpha Bastion',
        hostname: 'alpha.internal',
        createdAt: DateTime.utc(2026, 6, 18, 10),
      ),
    ]);

    await _pumpLockedVaultApp(tester, hostRepository: hosts);
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    await _pumpUntil(tester, () => hosts.listRequested);
    hosts.completeList();
    await _pumpUntilFound(tester, find.text('Alpha Bastion'));

    final search = tester.getRect(
      find.byKey(const ValueKey('workspace-search-field')),
    );
    final filter = tester.getRect(
      find.byKey(const ValueKey('sort-hosts-button')),
    );
    final localTerminal = tester.getRect(
      find.byKey(const ValueKey('open-local-terminal-button')),
    );
    final add = tester.getRect(find.byKey(const ValueKey('add-host-button')));
    final mainSurface = tester.getRect(find.byType(WorkspaceScreen));

    expect(search.center.dx, lessThan(filter.center.dx));
    expect(filter.center.dx, lessThan(localTerminal.center.dx));
    expect(localTerminal.center.dx, lessThan(add.center.dx));
    expect(mainSurface.right - add.right, lessThanOrEqualTo(28));
  });

  testWidgets('terminal tab drag can merge into another tab viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final localTerminal = _FakeLocalTerminalService();
    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'macos',
        targetPlatform: TargetPlatform.macOS,
      ),
      localTerminal: localTerminal,
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    final controller = container.read(workspaceTabControllerProvider.notifier);
    await controller.openLocalTerminal();
    await _pumpUntil(tester, () => localTerminal.shells.length == 1);
    await tester.pumpAndSettle();

    var state = container.read(workspaceTabControllerProvider);
    final onlyTabFinder = find.byKey(
      ValueKey('workspace-tab-${state.tabs.single.id.value}'),
    );
    expect(onlyTabFinder, findsOneWidget);
    expect(
      find.ancestor(
        of: onlyTabFinder,
        matching: find.byWidgetPredicate((widget) => widget is Draggable),
      ),
      findsNothing,
    );

    await controller.openLocalTerminal();
    await _pumpUntil(tester, () => localTerminal.shells.length == 2);
    await tester.pumpAndSettle();

    state = container.read(workspaceTabControllerProvider);
    final targetTab = state.tabs.first;
    final sourceTab = state.tabs.last;

    final sourceTabFinder = find.byKey(
      ValueKey('workspace-tab-${sourceTab.id.value}'),
    );
    final targetTabFinder = find.byKey(
      ValueKey('workspace-tab-${targetTab.id.value}'),
    );
    expect(sourceTabFinder, findsOneWidget);
    expect(targetTabFinder, findsOneWidget);

    final sourceCenter = tester.getCenter(sourceTabFinder);
    final targetCenter = tester.getCenter(targetTabFinder);
    final gesture = await tester.startGesture(sourceCenter);
    await tester.pump();
    await gesture.moveTo(targetCenter);
    await _pumpUntil(
      tester,
      () =>
          container.read(workspaceTabControllerProvider).activeTabId ==
          targetTab.id,
    );
    await tester.pump();

    final viewport = tester.getRect(
      find.byKey(const ValueKey('terminal-viewport-clip')),
    );
    final dropPoint = viewport.centerRight - const Offset(32, 0);
    await gesture.moveTo(dropPoint);
    await tester.pump();
    expect(
      find.byKey(const ValueKey('terminal-pane-drop-preview-right')),
      findsOneWidget,
    );

    await gesture.up();
    await tester.pumpAndSettle();

    state = container.read(workspaceTabControllerProvider);
    expect(state.tabs, hasLength(1));
    expect(state.activeTabId, targetTab.id);
    final content = state.tabs.single.content as LocalTerminalTabContent;
    expect(content.panes, hasLength(2));
    expect(content.activePane, 1);
    expect(content.layout, isA<TerminalPaneSplit>());
  });

  testWidgets('vault unlock error resets after switching workspace tabs', (
    tester,
  ) async {
    await _pumpLockedVaultApp(tester);
    final l10n = lookupSerlinkLocalizations(AppLanguage.english);

    await _submitVaultPassphrase(
      tester,
      'wrong passphrase',
      expectSuccess: false,
    );
    await _submitVaultPassphrase(tester, 'still wrong', expectSuccess: false);
    expect(find.text(l10n.vaultInvalidPassphraseError), findsOneWidget);
    expect(
      find.byKey(const ValueKey('vault-recovery-code-button')),
      findsOneWidget,
    );

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hosts'));
    await tester.pumpAndSettle();

    expect(find.text('Unlock Vault'), findsWidgets);
    expect(find.text(l10n.vaultInvalidPassphraseError), findsNothing);
    expect(
      find.byKey(const ValueKey('vault-recovery-code-button')),
      findsNothing,
    );
  });

  testWidgets('split pane paste stays bound to its original connection', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var clipboard = Completer<Map<String, Object?>>();
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      return call.method == 'Clipboard.getData' ? clipboard.future : null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    final localTerminal = _FakeLocalTerminalService();
    await _pumpLockedVaultApp(
      tester,
      localTerminal: localTerminal,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'macos',
        targetPlatform: TargetPlatform.macOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    final controller = container.read(workspaceTabControllerProvider.notifier);
    await controller.openLocalTerminal();
    await _pumpUntil(tester, () => localTerminal.shells.length == 1);
    final tabId = container.read(workspaceTabControllerProvider).tabs.single.id;
    controller.enableTerminalSplit(tabId, axis: Axis.horizontal);
    await tester.pumpAndSettle();
    expect(localTerminal.shells, hasLength(2));
    final firstPane = find.descendant(
      of: find.byType(TerminalView).first,
      matching: find.byType(Scrollable),
    );
    void pasteInFirstPane() => Actions.invoke(
      tester.element(firstPane),
      const PasteTextIntent(SelectionChangedCause.keyboard),
    );
    await tester.tap(
      firstPane,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    clipboard.complete({'text': 'first pane'});
    await tester.pumpAndSettle();
    expect(localTerminal.shells.first.writes, ['first pane']);
    expect(localTerminal.shells.last.writes, isEmpty);
    final firstView = tester.widget<TerminalView>(
      find.byType(TerminalView).first,
    );
    expect(firstView.focusNode!.hasFocus, isTrue);

    // Switching to menu mode applies immediately, also to an unfocused pane.
    await container
        .read(terminalPasteSettingsProvider.notifier)
        .updatePreferences(rightClick: TerminalRightClick.menu);
    await tester.pumpAndSettle();
    clipboard = Completer<Map<String, Object?>>()
      ..complete({'text': 'second pane'});
    await tester.tap(
      find.byType(TerminalView).last,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(localTerminal.shells.last.writes, isEmpty);
    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();
    expect(localTerminal.shells.first.writes, ['first pane']);
    expect(localTerminal.shells.last.writes, ['second pane']);
    expect(
      tester
          .widget<TerminalView>(find.byType(TerminalView).last)
          .focusNode!
          .hasFocus,
      isTrue,
    );

    clipboard = Completer<Map<String, Object?>>();
    pasteInFirstPane();
    controller.reconnectTerminalPane(tabId, 0);
    // Stream cancellation can finish outside the widget binding's fake clock.
    for (var i = 0; i < 10 && localTerminal.shells.length < 3; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pump();
    expect(localTerminal.shells, hasLength(3));
    clipboard.complete({'text': 'stale clipboard'});
    await tester.pumpAndSettle();
    expect(localTerminal.shells.first.writes, ['first pane']);
    expect(localTerminal.shells.last.writes, isEmpty);
  });

  testWidgets(
    'iOS terminal paste ignores concurrent triggers during slow remote clipboard read',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sshService = _FakeSshSessionService();
      var clipboardReads = 0;
      Completer<Map<String, Object?>>? pendingClipboard;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          clipboardReads += 1;
          return pendingClipboard!.future;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
        sshService: sshService,
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');

      await _tapAddHost(tester);
      await tester.enterText(
        find.byKey(const ValueKey('host-display-name-field')),
        'Universal Paste',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-hostname-field')),
        'paste.internal',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-username-field')),
        'ops',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-password-field')),
        'server-password',
      );
      await tester.tap(find.byKey(const ValueKey('host-save-button')));
      await tester.pumpAndSettle();

      await tester.tap(_byTooltipLabel('Terminal'));
      await tester.pumpAndSettle();
      sshService.shell.writes.clear();

      pendingClipboard = Completer<Map<String, Object?>>();
      final pasteKey = find.byKey(const ValueKey('terminal-key-paste'));
      await tester.tap(pasteKey);
      await tester.pump();
      expect(clipboardReads, 1);
      expect(
        find.descendant(
          of: pasteKey,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      // Additional taps and Cmd+V shortcut while the remote clipboard fetch is
      // still pending must not trigger extra reads or writes.
      await tester.tap(pasteKey);
      final terminalContext = tester.element(
        find.descendant(
          of: find.byType(TerminalView),
          matching: find.byType(Scrollable),
        ),
      );
      Actions.invoke(
        terminalContext,
        const PasteTextIntent(SelectionChangedCause.keyboard),
      );
      await tester.pump();
      expect(clipboardReads, 1);
      expect(sshService.shell.writes, isEmpty);

      pendingClipboard.complete(<String, Object?>{'text': 'uname -a'});
      await tester.pumpAndSettle();

      expect(sshService.shell.writes, ['uname -a']);
      expect(
        find.descendant(
          of: pasteKey,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );

      // Once completed, another paste works normally.
      pendingClipboard = Completer<Map<String, Object?>>()
        ..complete(<String, Object?>{'text': 'pwd'});
      await tester.tap(pasteKey);
      await tester.pumpAndSettle();
      expect(sshService.shell.writes, ['uname -a', 'pwd']);
      expect(clipboardReads, 2);

      sshService.shell._stdout.add(utf8.encode('\r\n\x1b[?25lPassword: '));
      await tester.pumpAndSettle();
      final terminal = tester.widget<TerminalView>(find.byType(TerminalView));
      final render = tester
          .state<TerminalViewState>(find.byType(TerminalView))
          .renderTerminal;
      final row = terminal.terminal.buffer.absoluteCursorY;
      await tester.longPressAt(
        render.localToGlobal(
          render.getOffset(CellOffset(2, row)) +
              render.cellSize.center(Offset.zero),
        ),
      );
      await tester.pumpAndSettle();
      expect(clipboardReads, 2);
      expect(find.text('Copy'), findsOneWidget);
      pendingClipboard = Completer<Map<String, Object?>>()
        ..complete(<String, Object?>{'text': ' test value '});
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(clipboardReads, 3);
      expect(sshService.shell.writes, ['uname -a', 'pwd', ' test value ']);
      expect(terminal.controller!.selection, isNull);
      expect(terminal.terminal.buffer.currentLine.getText(), 'Password: ');
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'iOS terminal snippet picker shows empty state and top-right add button',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final sshService = _FakeSshSessionService();
      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
        sshService: sshService,
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');

      await _tapAddHost(tester);
      await tester.enterText(
        find.byKey(const ValueKey('host-display-name-field')),
        'Snippet Picker',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-hostname-field')),
        'snippets.internal',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-username-field')),
        'ops',
      );
      await tester.enterText(
        find.byKey(const ValueKey('host-password-field')),
        'server-password',
      );
      await tester.tap(find.byKey(const ValueKey('host-save-button')));
      await tester.pumpAndSettle();

      await tester.tap(_byTooltipLabel('Terminal'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('terminal-key-snippets')));
      await tester.pumpAndSettle();

      final emptyState = find.byKey(
        const ValueKey('terminal-snippets-empty-state'),
      );
      final addButton = find.byKey(
        const ValueKey('terminal-snippet-add-button'),
      );
      expect(emptyState, findsOneWidget);
      expect(find.text('No Snippets'), findsOneWidget);
      expect(
        find.text('Add command snippets to reuse frequent terminal commands.'),
        findsOneWidget,
      );
      expect(addButton, findsOneWidget);
      expect(
        find.widgetWithText(SerlinkFilledButton, 'Add snippet'),
        findsNothing,
      );

      final titleRect = tester.getRect(
        find.descendant(
          of: find.byType(SerlinkDialog),
          matching: find.text('Snippets'),
        ),
      );
      final addRect = tester.getRect(addButton);
      expect(addRect.left, greaterThan(titleRect.left));
      expect(addRect.bottom, lessThan(tester.getRect(emptyState).top));

      await tester.tap(addButton);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('snippet-command-field')),
        'uptime',
      );
      await tester.enterText(
        find.byKey(const ValueKey('snippet-name-field')),
        'System uptime',
      );
      await tester.tap(find.byKey(const ValueKey('snippet-save-button')));
      await tester.pumpAndSettle();

      expect(emptyState, findsNothing);
      expect(find.text('System uptime'), findsOneWidget);
      expect(find.text('uptime'), findsOneWidget);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SerlinkApp)),
      );
      await container.read(vaultSessionControllerProvider.notifier).lock();
      await tester.pumpAndSettle();
      expect(addButton, findsNothing);
      expect(find.text('System uptime'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<_LockedVaultHarness> _pumpLockedVaultApp(
  WidgetTester tester, {
  PlatformCapabilities? capabilities,
  _FakeSshSessionService? sshService,
  ConnectionProfileResolver? connectionProfileResolver,
  LocalTerminalService? localTerminal,
  HostRepository? hostRepository,
  IdentityRepository? identityRepository,
  List<SyncDeviceMetadata>? syncDevices,
  bool protectBackground = false,
  AppLanguageSettingsRepository? languageRepository,
  TerminalFontDiscovery? fontDiscovery,
  DocumentGateway? documentGateway,
  SshAgentIdentityLoader? agentIdentityLoader,
  SshAgentEndpointLoader? agentEndpointLoader,
}) async {
  final database = SerlinkDatabase(NativeDatabase.memory());
  final transferQueue = TransferQueueController();
  final secretStore = InMemorySecretStore();
  final privacySettings = _MemoryAppPrivacySettingsRepository(
    protectBackground,
  );
  final resolvedSshService = sshService ?? _FakeSshSessionService();
  final resolvedCapabilities =
      capabilities ??
      const PlatformCapabilities(
        operatingSystem: 'windows',
        targetPlatform: TargetPlatform.windows,
      );
  final bootstrapVault = InMemoryVaultService(
    config: const VaultCryptoConfig.testing(),
  );
  final initialized = await bootstrapVault.initialize(
    passphrase: 'correct horse battery staple',
  );
  await DriftVaultHeaderStore(database).save(initialized.header);
  await DriftVaultRecordRepository(database).upsert(
    await bootstrapVault.encryptRecord(
      id: VaultRecordId('test-record'),
      type: 'test',
      plaintext: utf8.encode('secret'),
    ),
  );

  addTearDown(database.close);
  addTearDown(transferQueue.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        platformCapabilitiesProvider.overrideWithValue(resolvedCapabilities),
        // Widget/golden tests must not bind a real HTTP server or synchronize
        // skills into the developer's global agent configuration directories.
        mcpServerControllerProvider.overrideWith(_NoopMcpServerController.new),
        if (documentGateway != null)
          documentGatewayProvider.overrideWithValue(documentGateway),
        if (agentIdentityLoader != null)
          sshAgentIdentityLoaderProvider.overrideWithValue(agentIdentityLoader),
        if (agentEndpointLoader != null)
          sshAgentEndpointLoaderProvider.overrideWithValue(agentEndpointLoader),
        if (languageRepository != null)
          appLanguageSettingsRepositoryProvider.overrideWithValue(
            languageRepository,
          ),
        if (fontDiscovery != null)
          terminalFontDiscoveryProvider.overrideWithValue(fontDiscovery),
        if (resolvedCapabilities.cloudKitSync) ...[
          cloudKitAvailabilityCheckProvider.overrideWithValue(
            () async => false,
          ),
          cloudKitSyncProviderFactoryProvider.overrideWithValue(
            () => _EmptySyncProvider(),
          ),
        ],
        cloudKitSyncChangesProvider.overrideWith((_) => const Stream.empty()),
        serlinkDatabaseProvider.overrideWithValue(database),
        vaultCryptoConfigProvider.overrideWithValue(
          const VaultCryptoConfig.testing(),
        ),
        if (hostRepository != null)
          hostRepositoryProvider.overrideWithValue(hostRepository),
        if (identityRepository != null)
          identityRepositoryProvider.overrideWithValue(identityRepository),
        if (syncDevices != null)
          syncKnownDevicesProvider.overrideWith((ref) async => syncDevices),
        sshSessionServiceProvider.overrideWithValue(resolvedSshService),
        if (connectionProfileResolver != null)
          connectionProfileResolverProvider.overrideWithValue(
            connectionProfileResolver,
          ),
        if (localTerminal != null)
          localTerminalServiceProvider.overrideWithValue(localTerminal),
        transferQueueControllerProvider.overrideWithValue(transferQueue),
        secretStoreProvider.overrideWithValue(secretStore),
        appPrivacySettingsRepositoryProvider.overrideWithValue(privacySettings),
        terminalPasteSettingsRepositoryProvider.overrideWithValue(
          _MemoryTerminalPasteSettingsRepository(),
        ),
        sshConfigImportSettingsRepositoryProvider.overrideWithValue(
          MemorySshConfigImportSettingsRepository(),
        ),
        macOsSshConfigStartupProvider.overrideWith(
          _NoopMacOsSshConfigStartupController.new,
        ),
        macOsSshConfigWritebackProvider.overrideWith(
          _NoopMacOsSshConfigWritebackController.new,
        ),
        autoSyncEnabledProvider.overrideWithValue(false),
        appPackageInfoProvider.overrideWith((ref) async {
          return _testPackageInfo();
        }),
      ],
      child: const SerlinkApp(),
    ),
  );
  await tester.pumpAndSettle();

  return _LockedVaultHarness(
    database: database,
    recoveryKey: initialized.recoveryKey,
  );
}

class _NoopMcpServerController extends McpServerController {
  @override
  McpServerState build() => const McpServerState();

  @override
  Future<void> refreshAgentSkills({bool synchronize = false}) async {}
}

class _NoopMacOsSshConfigStartupController
    extends MacOsSshConfigStartupController {
  @override
  MacOsSshConfigStartupState build() {
    return const MacOsSshConfigStartupState.idle();
  }
}

class _NoopMacOsSshConfigWritebackController
    extends MacOsSshConfigWritebackController {
  @override
  MacOsSshConfigWritebackState build() {
    return const MacOsSshConfigWritebackState.idle();
  }
}

PackageInfo _testPackageInfo() {
  return PackageInfo(
    appName: 'Serlink',
    packageName: 'com.alkinum.serlink',
    version: '1.2.3',
    buildNumber: '45',
  );
}

Future<void> _submitVaultPassphrase(
  WidgetTester tester,
  String passphrase, {
  bool expectSuccess = true,
}) async {
  await tester.enterText(
    find.byKey(const ValueKey('vault-passphrase-field')),
    passphrase,
  );
  await tester.tap(find.byKey(const ValueKey('vault-submit-button')));
  if (!expectSuccess) {
    await tester.pumpAndSettle();
    return;
  }
  final container = ProviderScope.containerOf(
    tester.element(find.byType(SerlinkApp)),
  );
  for (var attempt = 0; attempt < 100; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 50));
    final session = container.read(vaultSessionControllerProvider).value;
    if (session?.vaultState == VaultState.unlocked) {
      return;
    }
    if (session?.failureMessage case final failure?) {
      fail('Vault unlock failed: $failure');
    }
  }
  final session = container.read(vaultSessionControllerProvider).value;
  fail(
    'Timed out waiting for vault unlock. '
    'state=${session?.vaultState} busy=${session?.isBusy}',
  );
}

Future<void> _tapAddHost(WidgetTester tester) async {
  final headerAddHost = find.byKey(const ValueKey('add-host-button'));
  final emptyAddHost = find.byKey(const ValueKey('empty-add-host-button'));
  await _pumpUntil(
    tester,
    () =>
        headerAddHost.evaluate().isNotEmpty ||
        emptyAddHost.evaluate().isNotEmpty,
  );
  await tester.tap(
    headerAddHost.evaluate().isNotEmpty ? headerAddHost : emptyAddHost,
  );
  await tester.pumpAndSettle();
}

Future<void> _expandHostStartupSection(WidgetTester tester) async {
  if (find
      .byKey(const ValueKey('host-startup-commands-field'))
      .evaluate()
      .isNotEmpty) {
    return;
  }
  final startup = find.text('Startup');
  await tester.ensureVisible(startup);
  await tester.pumpAndSettle();
  await tester.tap(startup);
  await tester.pumpAndSettle();
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 50));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  fail('Timed out waiting for $finder');
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() predicate) async {
  for (var attempt = 0; attempt < 100; attempt += 1) {
    if (predicate()) {
      return;
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  fail('Timed out waiting for predicate to become true');
}

Future<void> _openHostContextMenu(WidgetTester tester, String hostName) async {
  await tester.tap(find.text(hostName), buttons: kSecondaryMouseButton);
  await tester.pumpAndSettle();
}

Finder _byTooltipLabel(String label) => find.bySemanticsLabel(label);

Rect _rectForKey(WidgetTester tester, String key) {
  return tester.getRect(find.byKey(ValueKey<String>(key)));
}

void _expectTextVerticalOrder(WidgetTester tester, List<String> labels) {
  final tops = [
    for (final label in labels) tester.getTopLeft(find.text(label)).dy,
  ];
  for (var index = 0; index < tops.length - 1; index += 1) {
    expect(tops[index], lessThan(tops[index + 1]));
  }
}

HostConfig _hostConfig({
  required String id,
  required String displayName,
  required String hostname,
  required DateTime createdAt,
  DateTime? lastConnectedAt,
  String? groupId,
  bool writeBackToSshConfig = false,
}) {
  return HostConfig(
    id: HostId(id),
    displayName: displayName,
    hostname: hostname,
    username: 'ops',
    port: 22,
    authKinds: const {HostAuthKind.password},
    tags: const {},
    trustState: HostTrustState.trusted,
    identityIds: const [],
    startupCommands: const [],
    jumpHostIds: const [],
    createdAt: createdAt,
    updatedAt: createdAt,
    lastConnectedAt: lastConnectedAt,
    groupId: groupId,
    writeBackToSshConfig: writeBackToSshConfig,
  );
}

class _DelayedHostRepository implements HostRepository {
  _DelayedHostRepository(this._hosts);

  final List<HostConfig> _hosts;
  final Completer<void> _listReady = Completer<void>();
  final Completer<void> _listRequested = Completer<void>();

  bool get listRequested => _listRequested.isCompleted;

  void add(HostConfig host) {
    _hosts.add(host);
  }

  void completeList() {
    if (!_listReady.isCompleted) {
      _listReady.complete();
    }
  }

  @override
  Future<void> save(HostConfig host) {
    throw UnimplementedError();
  }

  @override
  Future<HostConfig?> read(HostId id) async {
    for (final host in _hosts) {
      if (host.id == id) {
        return host;
      }
    }
    return null;
  }

  @override
  Future<List<HostConfig>> list() async {
    if (!_listRequested.isCompleted) {
      _listRequested.complete();
    }
    await _listReady.future;
    return _hosts;
  }

  @override
  Future<void> delete(HostId id) {
    throw UnimplementedError();
  }
}

/// Goldens are rendered with macOS fonts; Windows and Linux text differs.
Future<void> _expectMacOsGolden(String name) async {
  if (!Platform.isMacOS) {
    return;
  }
  await expectLater(find.byType(SerlinkApp), matchesGoldenFile(name));
}
