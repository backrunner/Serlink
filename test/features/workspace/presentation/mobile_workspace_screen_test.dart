import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/app/serlink_app.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/design_system/design_system.dart';
import 'package:serlink/features/settings/application/app_language_settings.dart';
import 'package:serlink/features/sftp/application/sftp_connection.dart';
import 'package:serlink/features/sftp/domain/sftp_entry.dart';
import 'package:serlink/features/transfers/application/transfer_queue_controller.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/platform_capabilities.dart';

void main() {
  testWidgets('iOS uses the mobile workspace shell', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(bottom: 34);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = SerlinkDatabase(NativeDatabase.memory());
    final transferQueue = TransferQueueController();
    addTearDown(database.close);
    addTearDown(transferQueue.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(
              operatingSystem: 'ios',
              targetPlatform: TargetPlatform.iOS,
            ),
          ),
          serlinkDatabaseProvider.overrideWithValue(database),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          transferQueueControllerProvider.overrideWithValue(transferQueue),
          secretStoreProvider.overrideWithValue(InMemorySecretStore()),
          autoSyncEnabledProvider.overrideWithValue(false),
        ],
        child: const SerlinkApp(),
      ),
    );
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('mobile-workspace-header')),
    );

    expect(
      find.byWidgetPredicate((widget) => widget is FHeader),
      findsOneWidget,
    );
    final headerHeight = tester
        .getRect(find.byKey(const ValueKey('mobile-workspace-header')))
        .height;
    expect(headerHeight, greaterThanOrEqualTo(46));
    expect(headerHeight, lessThanOrEqualTo(64));
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    final bar = tester.getRect(find.byType(CupertinoTabBar));
    expect(bar.height, 49 + 34);
    expect(bar.bottom, 844);
    expect(
      tester.getRect(find.text('Settings')).bottom,
      lessThanOrEqualTo(810),
    );
    expect(find.text('Hosts'), findsWidgets);
    expect(find.text('Sessions'), findsOneWidget);
    expect(find.text('Transfers'), findsOneWidget);
    expect(find.text('Snippets'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Local Shell'), findsNothing);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(find.byType(CupertinoTabBar), findsNothing);
    final mobileScaffold = tester.widget<FScaffold>(find.byType(FScaffold));
    expect(mobileScaffold.resizeToAvoidBottomInset, isFalse);
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pump();
    expect(find.byType(CupertinoTabBar), findsOneWidget);
  });

  for (final language in ['en', 'zh']) {
    for (final scale in [1.0, 1.3]) {
      testWidgets(
        'iOS snack bars fit their text above navigation ($language, $scale)',
        (tester) async {
          tester.platformDispatcher.localesTestValue = [Locale(language)];
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearLocalesTestValue);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(390, 844);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final database = SerlinkDatabase(NativeDatabase.memory());
          final transferQueue = TransferQueueController();
          final privacySettings = _MemoryAppPrivacySettingsRepository(false);
          addTearDown(database.close);
          addTearDown(transferQueue.dispose);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                platformCapabilitiesProvider.overrideWithValue(
                  const PlatformCapabilities(
                    operatingSystem: 'ios',
                    targetPlatform: TargetPlatform.iOS,
                  ),
                ),
                serlinkDatabaseProvider.overrideWithValue(database),
                vaultCryptoConfigProvider.overrideWithValue(
                  const VaultCryptoConfig.testing(),
                ),
                transferQueueControllerProvider.overrideWithValue(
                  transferQueue,
                ),
                secretStoreProvider.overrideWithValue(InMemorySecretStore()),
                appPrivacySettingsRepositoryProvider.overrideWithValue(
                  privacySettings,
                ),
                autoSyncEnabledProvider.overrideWithValue(false),
              ],
              child: const SerlinkApp(),
            ),
          );
          await _pumpUntilFound(
            tester,
            find.byKey(const ValueKey('mobile-workspace-bottom-navigation')),
          );

          await tester.tap(
            find.text(language == 'zh' ? '设置' : 'Settings').last,
          );
          await _pumpUntilFound(
            tester,
            find.byKey(const ValueKey('settings-background-privacy-switch')),
          );

          await tester.tap(
            find.byKey(const ValueKey('settings-background-privacy-switch')),
          );
          await _pumpUntilFound(
            tester,
            find.byKey(const ValueKey('app-toast')),
          );
          await tester.pump(const Duration(milliseconds: 300));

          final message = language == 'zh'
              ? '后台隐私保护已更新'
              : 'Background privacy updated.';
          final text = find.text(message);
          final snackBarTextRect = tester.getRect(text);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: text, matching: find.byType(RichText)),
          );
          final lines = paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: message.length),
              )
              .map((box) => box.top)
              .toSet();
          if (language == 'zh') {
            expect(lines, hasLength(1));
          }
          final toastRect = tester.getRect(
            find.byKey(const ValueKey('app-toast')),
          );
          expect(toastRect.left, greaterThanOrEqualTo(16));
          expect(toastRect.right, lessThanOrEqualTo(390 - 16));
          expect(snackBarTextRect.right, lessThan(toastRect.right - 30));
          expect(find.text('后台隐私保护已更新。'), findsNothing);
          final bottomNavigationRect = tester.getRect(
            find.byKey(const ValueKey('mobile-workspace-bottom-navigation')),
          );
          expect(
            snackBarTextRect.bottom,
            lessThanOrEqualTo(bottomNavigationRect.top),
          );
        },
      );
    }
  }

  testWidgets('iOS transfer tasks support workspace search', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final database = SerlinkDatabase(NativeDatabase.memory());
    final transferQueue = TransferQueueController();
    final connection = _CompletingSftpConnection();
    addTearDown(database.close);
    addTearDown(transferQueue.dispose);

    transferQueue.enqueueUpload(
      connection: connection,
      sourceMachineName: 'MacBook Pro',
      localPath: '/Users/ops/Downloads/release.zip',
      remotePath: '/srv/releases/release.zip',
    );
    transferQueue.enqueueDownload(
      connection: connection,
      sourceMachineName: 'Bastion',
      remotePath: '/var/log/nginx/access.log',
      localPath: '/tmp/access.log',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          platformCapabilitiesProvider.overrideWithValue(
            const PlatformCapabilities(
              operatingSystem: 'ios',
              targetPlatform: TargetPlatform.iOS,
            ),
          ),
          serlinkDatabaseProvider.overrideWithValue(database),
          vaultCryptoConfigProvider.overrideWithValue(
            const VaultCryptoConfig.testing(),
          ),
          transferQueueControllerProvider.overrideWithValue(transferQueue),
          secretStoreProvider.overrideWithValue(InMemorySecretStore()),
          autoSyncEnabledProvider.overrideWithValue(false),
        ],
        child: const SerlinkApp(),
      ),
    );
    await _pumpUntilFound(tester, find.text('Transfers'));

    await tester.tap(find.text('Transfers'));
    await tester.pump(const Duration(milliseconds: 120));
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('mobile-workspace-search-field')),
    );
    await _pumpUntilFound(
      tester,
      find.byKey(const ValueKey('mobile-header-count-badge')),
    );

    expect(
      find.byKey(const ValueKey('mobile-workspace-search-field')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('mobile-header-count-badge')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('clear-transfers-button')),
      findsOneWidget,
    );
    expect(find.text('release.zip'), findsOneWidget);
    expect(find.text('access.log'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('mobile-workspace-search-field')),
      'access',
    );
    await tester.pump();

    expect(find.text('release.zip'), findsNothing);
    expect(find.text('access.log'), findsOneWidget);
    final clearAll = find.byKey(const ValueKey('clear-transfers-button'));
    await tester.tap(clearAll, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(SerlinkDialog), findsNothing);
    await tester.tap(find.byKey(const ValueKey('workspace-clear-search')));
    await tester.pumpAndSettle();
    expect(find.text('release.zip'), findsOneWidget);
    expect(find.text('access.log'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('mobile-workspace-search-field')),
      'missing',
    );
    await _pumpUntilFound(tester, find.text('No Matches'));

    expect(find.text('No Matches'), findsOneWidget);
    expect(
      find.text('No transfer tasks match the current workspace search.'),
      findsOneWidget,
    );
    expect(find.text('release.zip'), findsNothing);
    expect(find.text('access.log'), findsNothing);
  });
}

Future<void> _pumpUntilFound(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 30; attempt += 1) {
    await tester.pump(const Duration(milliseconds: 20));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
}

class _MemoryAppPrivacySettingsRepository
    implements AppPrivacySettingsRepository {
  _MemoryAppPrivacySettingsRepository(this._protectBackground);

  bool _protectBackground;

  @override
  Future<bool> readProtectBackground() async {
    return _protectBackground;
  }

  @override
  Future<void> saveProtectBackground(bool enabled) async {
    _protectBackground = enabled;
  }
}

class _CompletingSftpConnection implements SftpConnection {
  @override
  Future<void> get done => Future.value();

  @override
  Future<void> chmod(String path, SftpPermissions permissions) async {
    throw UnimplementedError();
  }

  @override
  Future<void> close() async {}

  @override
  Future<void> deleteDirectory(String path, {required bool recursive}) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteFile(String path) async {
    throw UnimplementedError();
  }

  @override
  Stream<TransferProgress> download({
    required TransferTaskId taskId,
    required TransferItemKind itemKind,
    required String remotePath,
    required String localPath,
  }) {
    return Stream<TransferProgress>.value(
      TransferProgress(
        taskId: taskId,
        state: TransferState.completed,
        transferredBytes: 1024,
        totalBytes: 1024,
      ),
    );
  }

  @override
  Future<List<SftpEntry>> list(String path) async {
    throw UnimplementedError();
  }

  @override
  Future<void> mkdir(String path) async {
    throw UnimplementedError();
  }

  @override
  Future<SftpFilePreview> readTextPreview(
    String path, {
    int maxBytes = defaultSftpPreviewBytes,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> rename(String oldPath, String newPath) async {
    throw UnimplementedError();
  }

  @override
  Stream<TransferProgress> upload({
    required TransferTaskId taskId,
    required TransferItemKind itemKind,
    required String localPath,
    required String remotePath,
  }) {
    return Stream<TransferProgress>.value(
      TransferProgress(
        taskId: taskId,
        state: TransferState.completed,
        transferredBytes: 1024,
        totalBytes: 1024,
      ),
    );
  }

  @override
  Future<void> writeTextFile(String path, String contents) async {
    throw UnimplementedError();
  }
}
