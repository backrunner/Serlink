import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iOS copies selected text and pastes at the terminal cursor', (
    tester,
  ) async {
    final reports = <String>[];
    final terminal = Terminal(onOutput: reports.add);
    final view = GlobalKey<TerminalViewState>();
    final controller = TerminalController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: TerminalView(
              terminal,
              key: view,
              controller: controller,
              deferKeyboardActivation: true,
              padding: const EdgeInsets.all(12),
            ),
          ),
        ),
      ),
    );
    terminal.write('\x1b[?1000h\x1b[?1006hfirst chosen word\r\n第二行 done');
    await tester.pump();

    final render = view.currentState!.renderTerminal;
    Offset cell(int column, int row) => render.localToGlobal(
      render.getOffset(CellOffset(column, row)) +
          render.cellSize.center(Offset.zero),
    );
    final copy = find.text('Copy');
    await tester.longPressAt(cell(7, 0));
    await tester.pumpAndSettle();
    expect(copy, findsOneWidget);
    expect(view.currentState!.hasInputConnection, isFalse);
    expect(terminal.buffer.getText(controller.selection!), 'chosen');

    final endHandle = find.byKey(const ValueKey(TextSelectionHandleType.right));
    await tester.dragFrom(
      tester.getCenter(endHandle),
      cell(6, 1) - cell(12, 0),
    );
    await tester.pumpAndSettle();
    final startHandle = find.byKey(
      const ValueKey(TextSelectionHandleType.left),
    );
    await tester.dragFrom(
      tester.getCenter(startHandle),
      cell(2, 0) - cell(6, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(
      (await Clipboard.getData(Clipboard.kTextPlain))?.text,
      'rst chosen word\n第二行',
    );
    expect(controller.selection, isNull);
    expect(copy, findsNothing);

    await tester.tapAt(cell(2, 0));
    await tester.pump(kDoubleTapMinTime);
    await tester.tapAt(cell(2, 0));
    await tester.pumpAndSettle();
    expect(copy, findsOneWidget);
    expect(view.currentState!.hasInputConnection, isFalse);
    expect(reports, isEmpty);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect((await Clipboard.getData(Clipboard.kTextPlain))?.text, 'first');

    // Both halves of a wide character belong to the same word.
    await tester.longPressAt(cell(3, 1));
    await tester.pumpAndSettle();
    expect(terminal.buffer.getText(controller.selection!), '第二行');
    // Ending the selection inside 二 includes the whole character.
    final grip = tester.getCenter(endHandle);
    final drag = await tester.startGesture(grip);
    await drag.moveBy(const Offset(60, 0));
    await tester.pump();
    await drag.moveTo(grip + cell(3, 1) - cell(6, 1));
    await drag.up();
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect((await Clipboard.getData(Clipboard.kTextPlain))?.text, '第二');

    final paste = find.text('Paste');
    await tester.longPressAt(
      cell(terminal.buffer.cursorX, terminal.buffer.absoluteCursorY),
    );
    await tester.pumpAndSettle();
    expect(paste, findsOneWidget);
    expect(copy, findsNothing);
    expect(endHandle, findsNothing);
    expect(view.currentState!.hasInputConnection, isFalse);
    expect(reports, isEmpty);
    await tester.tap(paste);
    await tester.pumpAndSettle();
    expect(reports, ['第二']);
    expect(paste, findsNothing);
    reports.clear();

    // Moving the shell cursor invalidates a paste menu opened at the old prompt.
    await tester.longPressAt(
      cell(terminal.buffer.cursorX + 2, terminal.buffer.absoluteCursorY),
    );
    await tester.pumpAndSettle();
    expect(paste, findsOneWidget);
    terminal.write('\r\nnew prompt> ');
    await tester.pumpAndSettle();
    expect(paste, findsNothing);

    // A prompt can hide its cursor and never echo the pasted input.
    terminal.write('\r\n\x1b[?25lPassword: ');
    await tester.pump();
    final row = terminal.buffer.absoluteCursorY;
    await tester.longPressAt(cell(2, row));
    await tester.pumpAndSettle();
    expect(copy, findsOneWidget);
    expect(paste, findsOneWidget);
    expect(reports, isEmpty);
    await tester.tap(paste);
    await tester.pumpAndSettle();
    expect(reports, ['第二']);
    expect(controller.selection, isNull);
    expect(terminal.buffer.currentLine.getText(), 'Password: ');
    expect(view.currentState!.hasInputConnection, isFalse);
    reports.clear();

    await tester.longPressAt(cell(5, row + 3));
    await tester.pumpAndSettle();
    expect(copy, findsNothing);
    expect(paste, findsOneWidget);
    expect(reports, isEmpty);
    await tester.tap(paste);
    await tester.pumpAndSettle();
    expect(reports, ['第二']);
    expect(view.currentState!.hasInputConnection, isFalse);
    reports.clear();

    await tester.tapAt(cell(2, 0));
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(view.currentState!.hasInputConnection, isTrue);
    expect(reports, ['\x1b[<0;3;1M', '\x1b[<0;3;1m']);
  }, skip: !Platform.isIOS);

  testWidgets('iOS copies a Vim insert-mode screen while input is active', (
    tester,
  ) async {
    final reports = <String>[];
    final terminal = Terminal(onOutput: reports.add)..resize(28, 10);
    final view = GlobalKey<TerminalViewState>();
    final controller = TerminalController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 100),
                Expanded(
                  child: ClipRect(
                    child: TerminalView(
                      terminal,
                      key: view,
                      controller: controller,
                      deferKeyboardActivation: true,
                      simulateScroll: false,
                      autoResize: false,
                      padding: const EdgeInsets.all(12),
                    ),
                  ),
                ),
                const SizedBox(height: 70),
              ],
            ),
          ),
        ),
      ),
    );
    view.currentState!.requestKeyboard();
    await tester.pumpAndSettle();
    expect(view.currentState!.hasInputConnection, isTrue);
    terminal.write(_vimInsertScreen);
    await tester.pumpAndSettle();
    expect(terminal.isUsingAltBuffer, isTrue);
    expect(terminal.buffer.cursorX, 1);
    expect(terminal.buffer.cursorY, 0);
    expect(terminal.buffer.lines[9].getText().trimRight(), '-- INSERT --');
    reports.clear(); // Ignore Vim's initial terminal capability queries.

    final render = view.currentState!.renderTerminal;
    Offset cell(int x, int y) => render.localToGlobal(
      render.getOffset(CellOffset(x, y)) + render.cellSize.center(Offset.zero),
    );
    final copy = find.text('Copy').hitTestable();
    await tester.longPressAt(cell(1, 0));
    await tester.pumpAndSettle();
    expect(copy, findsOneWidget);
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect((await Clipboard.getData(Clipboard.kTextPlain))?.text, 'vimTop');

    final drag = await tester.startGesture(cell(0, 1));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 80));
    await drag.moveTo(cell(6, 2));
    await drag.up();
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(
      (await Clipboard.getData(Clipboard.kTextPlain))?.text,
      '    indented 中文\n    third',
    );
    expect(controller.selection, isNull);
    expect(reports, isEmpty);
    expect(view.currentState!.hasInputConnection, isTrue);
  }, skip: !Platform.isIOS);
}

// Captured from a 28x10 xterm-256color PTY with Vim, mouse=a and startinsert.
// The cursor is on the second character of the first row.
const _vimInsertScreen =
    '\x1b[?1049h\x1b[>4;2m\x1b[?1h\x1b=\x1b[?2004h\x1b[?1004h\x1b[1;10r'
    '\x1b[?12h\x1b[?12l\x1b[22;2t\x1b[22;1t\x1b[27m\x1b[23m\x1b[29m\x1b[m'
    '\x1b[H\x1b[2J\x1b[?25l\x1b[10;1H"sample.txt"\r<le.txt" 3L, 49B'
    '\x1b[?1006;1000h\x1b[?1002h\x1b[2;1H▽\x1b[6n\x1b[2;1H  \x1b[3;1H'
    '\x1bPzz\x1b\\\x1b[0%m\x1b[6n\x1b[3;1H           \x1b[1;1H\x1b[>c'
    '\x1b[1;1HvimTop sample\r\n    indented 中文\x1b[2;18H\x1b[K'
    '\x1b[3;1H    third line\x1b[3;15H\x1b[K\x1b[4;1H'
    '\x1b[94m~                           '
    '\x1b[5;1H~                           '
    '\x1b[6;1H~                           '
    '\x1b[7;1H~                           '
    '\x1b[8;1H~                           '
    '\x1b[9;1H~                           \x1b[1;2H\x1b[?25h\x1b[?25l'
    '\x1b[m\x1b[10;1H\x1b[1m-- INSERT --\x1b[m\x1b[10;14H\x1b[K\x1b[1;2H'
    '\x1b[?4m\x1b[?25h';
