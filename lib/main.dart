import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app_dependencies.dart';
import 'app/serlink_app.dart';
import 'features/mcp/data/mcp_activity_store.dart';
import 'features/transfers/application/transfer_task_repository.dart';
import 'features/transfers/data/encrypted_transfer_task_repository.dart';
import 'platform/app_window.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString(
      'assets/fonts/jetbrains_mono_nerd/OFL.txt',
    );
    final nerdFontsLicense = await rootBundle.loadString(
      'assets/fonts/jetbrains_mono_nerd/NERD_FONTS_LICENSE.txt',
    );
    yield LicenseEntryWithLineBreaks([
      'JetBrainsMono Nerd Font Mono',
    ], '$license\n\n$nerdFontsLicense');
  });

  final app = ProviderScope(
    overrides: [
      mcpActivityStoreProvider.overrideWith(
        (ref) => McpActivityStore(
          vault: () =>
              ref.read(vaultSessionControllerProvider.notifier).service,
          database: ref.watch(serlinkDatabaseProvider),
        ),
      ),
      transferTaskRepositoryProvider.overrideWith((ref) {
        return EncryptedTransferTaskRepository.lazy(
          // Avoid building a vault dependency while vault initialization is
          // restoring transfer history.
          vault: () =>
              ref.read(vaultSessionControllerProvider.notifier).service,
          database: ref.watch(serlinkDatabaseProvider),
        );
      }),
    ],
    child: const SerlinkApp(),
  );
  _runSerlinkApp(app);
}

void _runSerlinkApp(Widget app) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(AppWindow.activate());
  });
  runApp(app);
}
