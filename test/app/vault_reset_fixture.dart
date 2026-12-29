import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/database/database_recovery.dart';
import 'package:serlink/features/vault/application/vault_service.dart';

// In-memory vaults have no application profile. Give each provider container
// its own quarantine directory, independent of both the OS and the remote.
final useTemporaryDatabaseRecovery = databaseRecoveryServiceProvider
    .overrideWith((_) => temporaryDatabaseRecovery());

Future<DatabaseRecoveryService> temporaryDatabaseRecovery() async {
  final root = await Directory.systemTemp.createTemp('serlink-reset-');
  addTearDown(() => root.delete(recursive: true));
  return DatabaseRecoveryService(
    databaseFile: File('${root.path}/serlink.sqlite'),
    automaticBackupDirectory: Directory('${root.path}/backups'),
    quarantineDirectory: Directory('${root.path}/quarantine'),
  );
}

Future<void> waitForVaultState(
  ProviderContainer container,
  VaultState expected,
) async {
  final reached = Completer<void>();
  final subscription = container.listen(vaultSessionControllerProvider, (
    _,
    next,
  ) {
    if (next.value?.vaultState == expected && !reached.isCompleted) {
      reached.complete();
    }
  }, fireImmediately: true);
  try {
    // Recovery lookup and quarantine can each take up to two seconds.
    await reached.future.timeout(const Duration(seconds: 10));
  } on TimeoutException {
    final state = container.read(vaultSessionControllerProvider).value;
    final autoSync = container.read(autoSyncControllerProvider);
    fail(
      'Expected vault state $expected but found ${state?.vaultState}. '
      'Vault error: ${state?.failureMessage}. Auto-sync phase: ${autoSync.phase}, '
      'failure: ${autoSync.lastFailureMessage}. Details: ${autoSync.lastFailure}.',
    );
  } finally {
    subscription.close();
  }
}
