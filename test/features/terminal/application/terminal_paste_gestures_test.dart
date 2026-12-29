import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/l10n/l10n.dart';
import 'package:xterm/xterm.dart';

void main() {
  testWidgets('a failed or delayed clipboard write preserves the selection', (
    tester,
  ) async {
    final terminal = Terminal()..write('one two');
    final buffer = terminal.buffer;
    final controller = TerminalController();
    addTearDown(controller.dispose);
    final messenger = tester.binding.defaultBinaryMessenger;
    final waiting = Completer<void>();
    var attempts = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        if (attempts++ == 0) throw PlatformException(code: 'unavailable');
        await waiting.future;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    controller.setSelection(
      buffer.createAnchor(0, 0),
      buffer.createAnchor(3, 0),
    );
    expect(
      await controller.copySelection(buffer, clearAfterCopy: true),
      isFalse,
    );
    expect(buffer.getText(controller.selection!), 'one');
    final pending = controller.copySelection(buffer, clearAfterCopy: true);
    controller.setSelection(
      buffer.createAnchor(4, 0),
      buffer.createAnchor(7, 0),
    );
    waiting.complete();
    expect(await pending, isTrue);
    expect(buffer.getText(controller.selection!), 'two');
  });

  testWidgets(
    'a delayed menu action cannot paste into a replacement terminal',
    (tester) async {
      final choice = Completer<Intent?>();
      var menus = 0;
      var pastes = 0;
      Widget app(Terminal terminal) => MaterialApp(
        home: Scaffold(
          body: TerminalView(
            terminal,
            onLocalSecondaryTap: (_, _) {
              menus++;
              return choice.future;
            },
            onPaste: () async {
              pastes++;
            },
          ),
        ),
      );
      await tester.pumpWidget(app(Terminal()));
      await tester.tap(
        find.byType(TerminalView),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      expect(menus, 1);
      await tester.pumpWidget(app(Terminal()));
      choice.complete(const PasteTextIntent(SelectionChangedCause.toolbar));
      await tester.pumpAndSettle();
      expect(pastes, 0);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'right-click pastes once on release and respects terminal mouse reporting',
    (tester) async {
      final output = <String>[];
      final terminal = Terminal(onOutput: output.add);
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var pastes = 0;
      Widget app({bool readOnly = false}) => MaterialApp(
        home: Scaffold(
          body: TerminalView(
            terminal,
            focusNode: focus,
            readOnly: readOnly,
            onPaste: () async {
              pastes++;
              terminal.paste(' test input ');
            },
          ),
        ),
      );
      await tester.pumpWidget(app());
      terminal.write('\x1b[?25lPassword: ');
      final view = find.byType(TerminalView);
      Future<void> click([int button = kSecondaryMouseButton]) async {
        await tester.tap(view, kind: PointerDeviceKind.mouse, buttons: button);
        await tester.pump();
      }

      final press = await tester.startGesture(
        tester.getCenter(view),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await tester.pump(kPressTimeout);
      expect(pastes, 0);
      await press.up();
      await tester.pump();
      expect(output, [' test input ']);
      expect(focus.hasFocus, isTrue);
      expect(terminal.buffer.getText(), isNot(contains('test input')));

      output.clear();
      await click(kMiddleMouseButton);
      expect(output, isEmpty);
      terminal.write('\x1b[?1006h\x1b[?9h');
      await click();
      expect(output.single, startsWith('\x1b[<2;'));
      output.clear();
      terminal.write('\x1b[?1000h');
      await click();
      await click(kMiddleMouseButton);
      expect(output, [
        startsWith('\x1b[<2;'),
        startsWith('\x1b[<2;'),
        startsWith('\x1b[<1;'),
        startsWith('\x1b[<1;'),
      ]);
      terminal.write('\x1b[?1000l');
      await tester.pumpWidget(app(readOnly: true));
      await click();
      expect(pastes, 1);
    },
    variant: TargetPlatformVariant.desktop(),
  );

  testWidgets(
    'the iOS menu follows the visible pane and expires with its buffer',
    (tester) async {
      final terminal = Terminal();
      final controller = TerminalController();
      final view = GlobalKey<TerminalViewState>();
      Widget app({required bool visible}) => MaterialApp(
        home: Scaffold(
          body: Offstage(
            offstage: !visible,
            child: TickerMode(
              enabled: visible,
              child: TerminalView(
                terminal,
                key: view,
                controller: controller,
                deferKeyboardActivation: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(visible: true));
      terminal.write('shell\x1b[?1049h\x1b[1;1Heditor');
      await tester.pumpAndSettle();
      final render = view.currentState!.renderTerminal;
      final point = render.localToGlobal(render.cellSize.center(Offset.zero));
      final copy = find.text('Copy', skipOffstage: false).hitTestable();
      await tester.longPressAt(point);
      await tester.pumpAndSettle();
      expect(copy, findsOneWidget);
      await tester.pumpWidget(app(visible: false));
      await tester.pumpAndSettle();
      expect(copy, findsNothing);
      await tester.pumpWidget(app(visible: true));
      await tester.pumpAndSettle();
      terminal.write('\x1b[5;1Hfirst second');
      await tester.pumpAndSettle();
      await tester.longPressAt(point + Offset(0, 4 * render.lineHeight));
      await tester.pumpAndSettle();
      final grip = tester.getCenter(
        find.byKey(const ValueKey(TextSelectionHandleType.right)),
      );
      final drag = await tester.startGesture(grip);
      final width = render.cellSize.width;
      await drag.moveBy(Offset(5 * width, 0));
      await tester.pump();
      terminal.write('\x1b[S');
      await tester.pump();
      await drag.moveTo(grip + Offset(7 * width, -render.lineHeight));
      await drag.up();
      await tester.pumpAndSettle();
      expect(terminal.buffer.getText(controller.selection!), 'first second');
      expect(copy, findsOneWidget);
      terminal.write('\x1b[?1049l');
      await tester.pumpAndSettle();
      expect(copy, findsNothing);
      expect(controller.selection, isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.stylus]) {
    testWidgets(
      'iOS slow reverse $kind drag includes both ends without a TUI click',
      (tester) async {
        final output = <String>[];
        final terminal = Terminal(onOutput: output.add);
        final controller = TerminalController();
        final view = GlobalKey<TerminalViewState>();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TerminalView(
                terminal,
                key: view,
                controller: controller,
                deferKeyboardActivation: true,
              ),
            ),
          ),
        );
        terminal.write(
          '\x1b[?1049h\x1b[?1000h\x1b[?1006h中文 abcde\r\nabc\r\ndef',
        );
        await tester.pumpAndSettle();
        final render = view.currentState!.renderTerminal;
        Offset cell(int x, [int y = 0]) => render.localToGlobal(
          render.getOffset(CellOffset(x, y)) +
              render.cellSize.center(Offset.zero),
        );
        final pointer = await tester.startGesture(cell(9), kind: kind);
        await tester.pump(kPressTimeout + const Duration(milliseconds: 50));
        await pointer.moveTo(cell(1));
        await tester.pump();
        await pointer.up();
        await tester.pumpAndSettle();
        expect(find.text('Copy').hitTestable(), findsOneWidget);
        expect(terminal.buffer.getText(controller.selection!), '中文 abcde');
        expect(output, isEmpty);
        controller.clearSelection();
        await tester.pumpAndSettle();
        final acrossRows = await tester.startGesture(cell(4), kind: kind);
        await acrossRows.moveTo(cell(2, 2));
        await acrossRows.up();
        await tester.pumpAndSettle();
        expect(find.text('Copy').hitTestable(), findsOneWidget);
        expect(
          terminal.buffer.getText(controller.selection!),
          ' abcde\nabc\ndef',
        );
        expect(output, isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'iOS offers Paste on a hidden-cursor prompt and blank rows ($locale)',
      (tester) async {
        final output = <String>[];
        final terminal = Terminal(onOutput: output.add);
        final controller = TerminalController();
        final view = GlobalKey<TerminalViewState>();
        Widget app({bool readOnly = false}) => MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.5,
              child: SizedBox(
                width: 320,
                height: 240,
                child: TerminalView(
                  terminal,
                  key: view,
                  controller: controller,
                  deferKeyboardActivation: true,
                  readOnly: readOnly,
                  onPaste: () async => terminal.paste('test value'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(app());
        terminal.write('\x1b[?25l\x1b[?1000h\x1b[?1006hPassword: ');
        await tester.pumpAndSettle();
        final labels = CupertinoLocalizations.of(view.currentContext!);
        final paste = find.text(labels.pasteButtonLabel);
        final copy = find.text(labels.copyButtonLabel);
        final render = view.currentState!.renderTerminal;
        Future<void> press(int x, int y) async {
          await tester.longPressAt(
            render.localToGlobal(
              render.getOffset(CellOffset(x, y)) +
                  render.cellSize.center(Offset.zero),
            ),
          );
          await tester.pumpAndSettle();
        }

        await press(2, 0);
        expect(copy, findsOneWidget);
        expect(paste, findsOneWidget);
        expect(terminal.buffer.getText(controller.selection!), 'Password');
        expect(output, isEmpty);
        await tester.tap(paste);
        await tester.pumpAndSettle();
        expect(output, ['test value']);
        expect(paste, findsNothing);
        expect(copy, findsNothing);
        expect(view.currentState!.hasInputConnection, isFalse);

        await press(4, 4);
        expect(paste, findsOneWidget);
        expect(copy, findsNothing);
        terminal.write('\r\nNext: ');
        await tester.pumpAndSettle();
        expect(paste, findsNothing);
        await press(2, 1);
        expect(paste, findsOneWidget);
        terminal.write('moved');
        await tester.pumpAndSettle();
        expect(paste, findsNothing);
        expect(copy, findsOneWidget);
        await tester.pumpWidget(app(readOnly: true));
        await press(2, 0);
        expect(copy, findsOneWidget);
        expect(paste, findsNothing);
        await press(4, 4);
        expect(paste, findsNothing);
        expect(output, ['test value']);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'iOS copies in clipped vim edit mode with top safe area and open keyboard ($locale)',
      (tester) async {
        String? copied;
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          if (call.method == 'Clipboard.getData') {
            return {'text': copied ?? ''};
          }
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );

        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 844);
        tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
        tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
        tester.view.viewInsets = const FakeViewPadding(bottom: 336);
        addTearDown(tester.view.resetPadding);
        addTearDown(tester.view.resetViewPadding);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final output = <String>[];
        final terminal = Terminal(onOutput: output.add);
        final controller = TerminalController();
        final view = GlobalKey<TerminalViewState>();
        // Simulate MobileWorkspaceScreen where FHeader sits above a clipped
        // terminal pane without stripping MediaQuery.padding.top from children,
        // and the software keyboard + 70pt accessory bar compress the viewport.
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: MediaQuery.withClampedTextScaling(
                minScaleFactor: 1.5,
                child: Column(
                  children: [
                    const SizedBox(height: 157),
                    Expanded(
                      child: ClipRect(
                        child: TerminalView(
                          terminal,
                          key: view,
                          controller: controller,
                          deferKeyboardActivation: true,
                          simulateScroll: false,
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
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
        // Enter vim alternate screen with mouse tracking and visible cursor on
        // row 0 word ('alpha'), plus indented code, CJK text, and status line.
        terminal.write(
          '\x1b[?1049h\x1b[?1000h\x1b[?1002h\x1b[?1006h'
          '\x1b[1;1Halpha /etc/ssh\r\n'
          '  indented=1\r\n'
          '中文宽字 ok\r\n'
          '-- INSERT --'
          '\x1b[1;3H',
        );
        await tester.pumpAndSettle();

        final labels = CupertinoLocalizations.of(view.currentContext!);
        final copy = find.text(labels.copyButtonLabel);
        final paste = find.text(labels.pasteButtonLabel);
        final render = view.currentState!.renderTerminal;
        Offset cell(int x, int y) => render.localToGlobal(
          render.getOffset(CellOffset(x, y)) +
              render.cellSize.center(Offset.zero),
        );

        // 1. Long-press directly on the cell under vim's visible cursor on row 0:
        // selects 'alpha', shows Copy + Paste in Overlay, and tapping Copy hits
        // the button instead of falling through to clearSelection().
        expect(terminal.buffer.cursorX, 2);
        expect(terminal.buffer.cursorY, 0);
        await tester.longPressAt(cell(2, 0));
        await tester.pumpAndSettle();
        expect(terminal.buffer.getText(controller.selection!), 'alpha');
        expect(copy, findsOneWidget);
        expect(paste, findsOneWidget);
        expect(output, isEmpty);
        await tester.tap(copy);
        await tester.pumpAndSettle();
        expect(copied, 'alpha');
        expect(controller.selection, isNull);
        expect(copy, findsNothing);

        // 2. Long-press on punctuation run (`--` in `-- INSERT --`).
        await tester.longPressAt(cell(0, 3));
        await tester.pumpAndSettle();
        expect(terminal.buffer.getText(controller.selection!), '--');
        await tester.tap(copy);
        await tester.pumpAndSettle();
        expect(copied, '--');

        // 3. Long-press starting on leading indentation spaces and drag across
        // multiple lines down to `-- INSERT --`.
        final gesture = await tester.startGesture(cell(0, 1));
        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        await gesture.moveTo(cell(8, 3));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
        expect(
          terminal.buffer.getText(controller.selection!),
          '  indented=1\n中文宽字 ok\n-- INSERT',
        );
        expect(copy, findsOneWidget);
        // Copy toolbar stays above the keyboard + bottom obstruction.
        expect(tester.getRect(copy).bottom, lessThanOrEqualTo(844 - 336));
        await tester.tap(copy);
        await tester.pumpAndSettle();
        expect(copied, '  indented=1\n中文宽字 ok\n-- INSERT');

        // 4. Handle crossing across double-width CJK characters.
        await tester.longPressAt(cell(1, 2));
        await tester.pumpAndSettle();
        expect(terminal.buffer.getText(controller.selection!), '中文宽字');
        final startHandle = find.byKey(
          const ValueKey(TextSelectionHandleType.left),
        );
        // Drag the start handle past the end of '中文宽字' onto 'ok'.
        final handleDrag = await tester.startGesture(
          tester.getCenter(startHandle),
        );
        await handleDrag.moveTo(
          tester.getCenter(startHandle) + (cell(11, 2) - cell(0, 2)),
        );
        await tester.pump();
        await handleDrag.up();
        await tester.pumpAndSettle();
        await tester.tap(copy);
        await tester.pumpAndSettle();
        expect(copied, ' ok');

        // 5. Stylus / pointer drag on iOS opens the Copy toolbar on release.
        final stylus = await tester.startGesture(
          cell(0, 0),
          kind: PointerDeviceKind.stylus,
        );
        await stylus.moveTo(cell(4, 0));
        await tester.pump();
        await stylus.up();
        await tester.pumpAndSettle();
        expect(copy, findsOneWidget);
        await tester.tap(copy);
        await tester.pumpAndSettle();
        expect(copied, 'alpha');
        expect(output, isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }
}
