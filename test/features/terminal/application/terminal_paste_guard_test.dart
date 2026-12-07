import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/terminal/application/terminal_paste_guard.dart';

void main() {
  group('TerminalPasteGuard', () {
    test('does not require confirmation for normal enter key output', () {
      expect(TerminalPasteGuard.needsConfirmation('ls -la\r'), isFalse);
    });

    test('requires confirmation for bracketed multiline paste', () {
      expect(
        TerminalPasteGuard.needsConfirmation('\x1b[200~ls\npwd\x1b[201~'),
        isTrue,
      );
    });

    test(
      'does not treat a single pasted line with trailing newline as multiline',
      () {
        expect(
          TerminalPasteGuard.needsConfirmation('\x1b[200~ls -la\n\x1b[201~'),
          isFalse,
        );
      },
    );

    test('checks all pasted lines when the text contains a delimiter', () {
      const data = '\x1b[200~first\x1b[201~\nsecond\x1b[201~';
      expect(TerminalPasteGuard.needsConfirmation(data), isTrue);
      expect(TerminalPasteGuard.preview(data), contains('second'));
    });

    test('strips bracketed paste delimiters from preview', () {
      expect(
        TerminalPasteGuard.preview('\x1b[200~ls\r\npwd\x1b[201~'),
        'ls\npwd',
      );
    });
  });
}
