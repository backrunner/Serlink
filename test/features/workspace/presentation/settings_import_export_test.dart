import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/app/serlink_app.dart';
import 'package:serlink/core/logging/offline_diagnostic_logger.dart';
import 'package:serlink/database/database_recovery.dart';
import 'package:serlink/database/serlink_database.dart';
import 'package:serlink/design_system/design_system.dart';
import 'package:serlink/features/hosts/application/host_write_service.dart';
import 'package:serlink/features/import_export/application/automatic_vault_backup_service.dart';
import 'package:serlink/features/security/application/security_modal_service.dart';
import 'package:serlink/features/transfers/application/transfer_queue_controller.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/platform/document_gateway.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/local_device_info.dart';
import 'package:serlink/platform/platform_capabilities.dart';

const _samplePrivateKey = '''
-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAMwAAAAtzc2gtZW
QyNTUxOQAAACB8xA1uY7M4lN1qQ5mF0S2aM4r1wQ2k8J3tP9sR4vX6KgAAAJg=
-----END OPENSSH PRIVATE KEY-----
''';

const _sampleCertificate =
    'ssh-ed25519-cert-v01@openssh.com aGVsbG8= deploy@example';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Serlink',
      packageName: 'top.backrunner.serlink',
      version: '1.0.0',
      buildNumber: '5',
      buildSignature: '',
    );
  });

  testWidgets(
    'exports backup, diagnostics, host metadata, OpenSSH config, and identity metadata',
    (tester) async {
      final gateway = _FakeDocumentGateway();
      final harness = await _pumpUnlockedSettings(tester, gateway: gateway);

      // 1. Export host metadata when no hosts exist shows empty snack.
      await _selectDataExchangeAction(tester, 'Export host metadata');
      expect(find.textContaining('No hosts'), findsOneWidget);

      // Seed a host for host/OpenSSH export flows.
      await harness.container
          .read(hostWriteServiceProvider)
          .createPasswordHost(
            const PasswordHostDraft(
              displayName: 'Prod API',
              hostname: 'api.example.test',
              username: 'deploy',
              port: 2222,
              password: 'pw',
              tags: {'prod'},
            ),
          );
      await tester.pumpAndSettle();

      // 2. Export vault backup.
      await _selectDataExchangeAction(tester, 'Export encrypted backup');
      await _pumpUntilFound(tester, find.text('Export encrypted backup?'));
      await tester.tap(find.text('Export').last);
      await tester.pumpAndSettle();
      expect(
        gateway.exportedBytes.any(
          (e) => e.suggestedName == 'serlink-vault-backup.srlkvault',
        ),
        isTrue,
      );

      // 3. Export diagnostic bundle.
      await _selectDataExchangeAction(tester, 'Export diagnostic logs');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(
        gateway.exportedBytes.any(
          (e) => e.suggestedName.startsWith('serlink-diagnostics-'),
        ),
        isTrue,
      );

      // 4. Export host metadata via host selection dialog (Clear all -> Select all -> Export).
      await _selectDataExchangeAction(tester, 'Export host metadata');
      await _pumpUntilFound(tester, find.text('Export host metadata?'));
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export').last);
      await tester.pumpAndSettle();
      expect(
        gateway.exportedBytes.any(
          (e) => e.suggestedName == 'serlink-host-metadata.json',
        ),
        isTrue,
      );

      // 5. Export OpenSSH config via host selection + security modal.
      await _selectDataExchangeAction(tester, 'Export OpenSSH config');
      await _pumpUntilFound(tester, find.text('Export OpenSSH config?'));
      await tester.tap(find.text('Export').last);
      await tester.pumpAndSettle();
      expect(
        gateway.exportedStrings.any(
          (e) => e.suggestedName == 'serlink-openssh-config.sshconfig',
        ),
        isTrue,
      );

      // 6. Export identity metadata via security modal.
      await _selectDataExchangeAction(tester, 'Export identity metadata');
      await tester.pumpAndSettle();
      expect(
        gateway.exportedBytes.any(
          (e) => e.suggestedName == 'serlink-identity-metadata.json',
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'export picker filters lazily and preserves selections outside the search',
    (tester) async {
      final gateway = _FakeDocumentGateway();
      final harness = await _pumpUnlockedSettings(tester, gateway: gateway);
      final service = harness.container.read(hostWriteServiceProvider);
      for (var index = 0; index < 18; index++) {
        await service.createPasswordHost(
          PasswordHostDraft(
            displayName: index < 2 ? 'Same name' : 'Node $index',
            hostname: 'node-$index.example.test',
            username: 'ops',
            port: 22,
            password: 'pw',
            tags: {if (index < 2) 'production'},
          ),
        );
      }
      await tester.pumpAndSettle();

      final button = find.byKey(
        const ValueKey('settings-data-exchange-button'),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final details = find.byKey(
        const ValueKey('data-exchange-details-button'),
      );
      final hint = find.text('Host names, addresses, tags, and options.');
      expect(hint, findsNothing);
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(hint, findsOneWidget);
      await tester.tap(details);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export host metadata'));
      await tester.pumpAndSettle();

      final search = find.byKey(const ValueKey('export-host-filter'));
      final confirm = find.byKey(const ValueKey('export-host-confirm'));
      expect(
        find.byType(SerlinkCheckboxListTile).evaluate().length,
        lessThan(18),
      );
      expect(find.text('Export (18)'), findsOneWidget);
      await tester.tap(find.text('Clear all'));
      await tester.pumpAndSettle();
      expect(tester.widget<SerlinkFilledButton>(confirm).onPressed, isNull);
      await tester.enterText(search, 'PRODUCTION');
      await tester.pumpAndSettle();
      expect(find.text('Same name'), findsNWidgets(2));
      await tester.tap(find.text('Select matches'));
      await tester.pumpAndSettle();
      expect(find.text('Export (2)'), findsOneWidget);
      await tester.enterText(search, 'node-1.example');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear matches'));
      await tester.pumpAndSettle();
      expect(find.text('Export (1)'), findsOneWidget);
      await tester.enterText(search, 'no-such-host');
      await tester.pumpAndSettle();
      expect(find.text('No Matches'), findsOneWidget);
      expect(find.text('Export (1)'), findsOneWidget);

      tester.view.physicalSize = const Size(390, 650);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await tester.ensureVisible(search);
      await tester.pumpAndSettle();
      await tester.enterText(search, 'node-0.example');
      await tester.pumpAndSettle();
      final row = find.widgetWithText(SerlinkCheckboxListTile, 'Same name');
      expect(tester.widget<SerlinkCheckboxListTile>(row).value, isTrue);
      expect(confirm.hitTestable(), findsOneWidget);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      final exported = utf8.decode(gateway.exportedBytes.single.bytes);
      expect(exported, contains('node-0.example.test'));
      expect(exported, isNot(contains('node-1.example.test')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'imports OpenSSH config, known_hosts, OpenSSH certificate, and vault backup',
    (tester) async {
      final memoryFiles = <String, Uint8List>{
        '/mock/config': Uint8List.fromList(
          '''
Host web-prod
  HostName 10.0.1.5
  User ubuntu
  Port 2200
  UnknownDirective1 yes
  UnknownDirective2 yes
  UnknownDirective3 yes
  UnknownDirective4 yes
'''.codeUnits,
        ),
        '/mock/empty.config': Uint8List.fromList('# empty\n'.codeUnits),
        '/mock/known_hosts': Uint8List.fromList(
          '10.0.1.5 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMockKeyDataForKnownHostsTest1234567890ab\n'
              .codeUnits,
        ),
        '/mock/id_ed25519': Uint8List.fromList(_samplePrivateKey.codeUnits),
        '/mock/id_ed25519-cert.pub': Uint8List.fromList(
          _sampleCertificate.codeUnits,
        ),
      };

      await IOOverrides.runZoned(() async {
        final gateway = _FakeDocumentGateway();
        final harness = await _pumpUnlockedSettings(tester, gateway: gateway);

        // 1. Empty OpenSSH config shows no-importable snack.
        gateway.pickQueue.add(
          const PickedLocalDocument(
            name: 'empty.config',
            path: '/mock/empty.config',
          ),
        );
        await _selectDataExchangeAction(tester, 'Import OpenSSH config');
        await tester.pumpAndSettle();

        // 2. Valid OpenSSH config with warnings shows preview dialog and imports.
        gateway.pickQueue.add(
          const PickedLocalDocument(name: 'config', path: '/mock/config'),
        );
        await _selectDataExchangeAction(tester, 'Import OpenSSH config');
        await _pumpUntilFound(tester, find.text('Import OpenSSH config?'));
        await tester.tap(find.text('Import').last);
        await tester.pumpAndSettle();

        final hosts = await harness.container.read(hostRepositoryProvider).list();
        expect(hosts.any((h) => h.hostname == '10.0.1.5'), isTrue);

        // 3. Import known_hosts.
        gateway.pickQueue.add(
          const PickedLocalDocument(
            name: 'known_hosts',
            path: '/mock/known_hosts',
          ),
        );
        await _selectDataExchangeAction(tester, 'Import known_hosts');
        await _pumpUntilFound(tester, find.text('Import known_hosts?'));
        await tester.tap(find.text('Import').last);
        await tester.pumpAndSettle();

        // 4. Import OpenSSH certificate (tests passphrase whitespace validation + confirm).
        gateway.pickQueue.addAll(const [
          PickedLocalDocument(name: 'id_ed25519', path: '/mock/id_ed25519'),
          PickedLocalDocument(
            name: 'id_ed25519-cert.pub',
            path: '/mock/id_ed25519-cert.pub',
          ),
        ]);
        await _selectDataExchangeAction(tester, 'Import OpenSSH certificate');
        await _pumpUntilFound(
          tester,
          find.text('Import OpenSSH certificate?'),
        );
        await tester.enterText(
          find.byKey(const ValueKey('openssh-cert-passphrase-field')),
          ' leading ',
        );
        await tester.tap(find.text('Import').last);
        await tester.pumpAndSettle();
        // Validation error keeps dialog open.
        expect(find.text('Import OpenSSH certificate?'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('openssh-cert-passphrase-field')),
          'valid-pass',
        );
        await tester.enterText(
          find.byKey(const ValueKey('openssh-cert-username-field')),
          'deploy',
        );
        await tester.tap(find.text('Import').last);
        await tester.pumpAndSettle();
        expect(find.text('Import OpenSSH certificate?'), findsNothing);

        // 5. Import vault backup from a real exported backup bundle.
        final bundle = await harness.container
            .read(vaultBackupServiceProvider)
            .exportBackup();
        memoryFiles['/mock/backup.srlkvault'] = Uint8List.fromList(
          bundle.toBytes(),
        );
        gateway.pickQueue.add(
          const PickedLocalDocument(
            name: 'backup.srlkvault',
            path: '/mock/backup.srlkvault',
          ),
        );
        await _selectDataExchangeAction(tester, 'Import encrypted backup');
        await _pumpUntilFound(tester, find.text('Import encrypted backup?'));
        await tester.tap(find.text('Import').last);
        await tester.pumpAndSettle();
      }, createFile: (path) => _InMemoryTestFile(path, memoryFiles));
    },
  );
}

class _Harness {
  const _Harness({required this.container, required this.database});
  final ProviderContainer container;
  final SerlinkDatabase database;
}

Future<_Harness> _pumpUnlockedSettings(
  WidgetTester tester, {
  required _FakeDocumentGateway gateway,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1280, 900);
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
            operatingSystem: 'linux',
            targetPlatform: TargetPlatform.linux,
          ),
        ),
        serlinkDatabaseProvider.overrideWithValue(database),
        vaultCryptoConfigProvider.overrideWithValue(
          const VaultCryptoConfig.testing(),
        ),
        cloudKitAvailabilityCheckProvider.overrideWithValue(() async => false),
        cloudKitSyncChangesProvider.overrideWith((_) => const Stream.empty()),
        localDeviceInfoProvider.overrideWithValue(const _FakeLocalDeviceInfo()),
        offlineDiagnosticLoggerProvider.overrideWithValue(
          _NoopDiagnosticLogger(),
        ),
        automaticVaultBackupServiceProvider.overrideWith(
          (ref) async => _DisabledBackupService(),
        ),
        documentGatewayProvider.overrideWithValue(gateway),
        securityModalServiceProvider.overrideWithValue(
          _AutoConfirmSecurityModalService(),
        ),
        transferQueueControllerProvider.overrideWithValue(transferQueue),
        secretStoreProvider.overrideWithValue(InMemorySecretStore()),
        autoSyncEnabledProvider.overrideWithValue(false),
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
  await tester.tap(find.text('I have saved it'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
  return _Harness(container: container, database: database);
}

Future<void> _selectDataExchangeAction(
  WidgetTester tester,
  String title,
) async {
  final button = find.byKey(const ValueKey('settings-data-exchange-button'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();

  final target = find.text(title);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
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

class _FakeDocumentGateway extends DocumentGateway {
  _FakeDocumentGateway()
    : super(
        capabilities: const PlatformCapabilities(
          operatingSystem: 'linux',
          targetPlatform: TargetPlatform.linux,
        ),
      );

  final List<({String suggestedName, Uint8List bytes})> exportedBytes = [];
  final List<({String suggestedName, String contents})> exportedStrings = [];
  final List<PickedLocalDocument?> pickQueue = [];

  @override
  Future<bool> exportBytes({
    required Uint8List bytes,
    required String suggestedName,
    List<XTypeGroup> acceptedTypeGroups = const <XTypeGroup>[],
    String? mimeType,
    bool restrictPermissions = true,
  }) async {
    exportedBytes.add((suggestedName: suggestedName, bytes: bytes));
    return true;
  }

  @override
  Future<bool> exportString({
    required String contents,
    required String suggestedName,
    List<XTypeGroup> acceptedTypeGroups = const <XTypeGroup>[],
    String mimeType = 'text/plain',
    bool restrictPermissions = true,
  }) async {
    exportedStrings.add((suggestedName: suggestedName, contents: contents));
    return true;
  }

  @override
  Future<PickedLocalDocument?> pickUploadFile({
    List<XTypeGroup> acceptedTypeGroups = const <XTypeGroup>[],
    String? confirmButtonText,
  }) async {
    if (pickQueue.isEmpty) return null;
    return pickQueue.removeAt(0);
  }
}

class _AutoConfirmSecurityModalService implements SecurityModalService {
  @override
  Future<ExportDecision> confirmExport(ExportPreview preview) async =>
      ExportDecision.confirm;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

  @override
  Future<List<DiagnosticLogFile>> readLogFiles() async => const [];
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

class _InMemoryTestFile implements File {
  _InMemoryTestFile(this.path, this._store);

  @override
  final String path;
  final Map<String, Uint8List> _store;

  @override
  Future<Uint8List> readAsBytes() async {
    final data = _store[path];
    if (data == null) {
      throw FileSystemException('Not found', path);
    }
    return data;
  }

  @override
  Future<String> readAsString({Encoding encoding = utf8}) async {
    return encoding.decode(await readAsBytes());
  }

  @override
  bool existsSync() => _store.containsKey(path);

  @override
  Future<bool> exists() async => _store.containsKey(path);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
