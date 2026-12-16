import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/features/terminal/application/local_terminal_service.dart';
import 'package:serlink/features/terminal/application/terminal_adapter.dart';
import 'package:serlink/features/terminal/data/flutter_pty_local_terminal_service.dart';
import 'package:xterm/xterm.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'right-click supplies silent Bash read without submitting or echoing',
    (tester) async {
      const value = r' test $x\中文 ';
      final service = FlutterPtyLocalTerminalService(
        profileResolver: () => const LocalShellProfile(
          executable: '/bin/bash',
          arguments: [
            '--noprofile',
            '--norc',
            '-c',
            r"printf '\033[?25l'; IFS= read -rs -p 'Password: ' input; "
                r'if [[ "$input" == "$1" ]]; then echo matched; else echo mismatch; fi',
            'serlink-test',
            value,
          ],
        ),
      );
      final terminal = Terminal();
      final adapter = TerminalAdapter(
        terminal: terminal,
        session: await service.openShell(),
      )..attach();
      addTearDown(adapter.close);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalView(
              terminal,
              // Exercise the session write without accessing the user's clipboard.
              onPaste: () => adapter.paste(value),
            ),
          ),
        ),
      );

      Future<void> waitFor(String marker) async {
        for (var i = 0; i < 100; i++) {
          await tester.pump(const Duration(milliseconds: 50));
          if (terminal.buffer.getText().contains(marker)) return;
        }
        fail('Timed out waiting for $marker');
      }

      await waitFor('Password: ');
      await tester.tap(
        find.byType(TerminalView),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(terminal.buffer.getText().trim(), 'Password:');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await waitFor('matched');
      expect(terminal.buffer.getText(), isNot(contains(value)));
    },
    skip: !Platform.isMacOS && !Platform.isLinux,
  );
}
