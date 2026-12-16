import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/l10n/l10n.dart';
import 'package:xterm/xterm.dart';

void main() {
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
  }
}
