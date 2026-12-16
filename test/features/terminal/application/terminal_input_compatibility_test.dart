import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  for (final platform in [
    TargetPlatform.macOS,
    TargetPlatform.windows,
    TargetPlatform.linux,
  ]) {
    testWidgets('$platform accepts the first input after foregrounding', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      binding.focusManager.listenToApplicationLifecycleChangesIfSupported();
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final output = <String>[];
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalView(
              Terminal(onOutput: output.add),
              focusNode: focusNode,
              autofocus: true,
            ),
          ),
        ),
      );
      await tester.pump();
      binding.testTextInput.enterText('previous command 你好 🚀');
      await binding.idle();
      output.clear();

      for (final background in [false, true, false]) {
        binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        if (background) {
          binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
          binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        }
        await tester.pump();
        expect(focusNode.hasFocus, isFalse);
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        expect(focusNode.hasFocus, isTrue);
        expect(binding.testTextInput.hasAnyClients, isTrue);

        binding.testTextInput.enterText('a');
        await binding.idle();
        expect(output, ['a']);
        output.clear();
      }
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('foregrounding clears an interrupted IME composition', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    binding.focusManager.listenToApplicationLifecycleChangesIfSupported();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final output = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TerminalView(Terminal(onOutput: output.add), autofocus: true),
        ),
      ),
    );
    await tester.pump();
    binding.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'ni',
        selection: TextSelection.collapsed(offset: 2),
        composing: TextRange(start: 0, end: 2),
      ),
    );
    await tester.pump();
    expect(output, isEmpty);

    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    expect(output, ['\x1b[A']);
    binding.testTextInput.enterText('你');
    await binding.idle();
    expect(output.join(), '\x1b[A你');
    await tester.pumpWidget(const SizedBox.shrink());
    debugDefaultTargetPlatformOverride = null;
  });

  for (final deleteDetection in [false, true]) {
    testWidgets('keyboard reopening resets input (delete=$deleteDetection)', (
      tester,
    ) async {
      final output = <String>[];
      final viewKey = GlobalKey<TerminalViewState>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalView(
              Terminal(onOutput: output.add),
              key: viewKey,
              autofocus: true,
              deleteDetection: deleteDetection,
            ),
          ),
        ),
      );
      await tester.pump();
      final prefix = deleteDetection ? '  ' : '';
      binding.testTextInput.enterText('${prefix}previous command');
      await binding.idle();
      output.clear();

      viewKey.currentState!.closeKeyboard();
      await tester.pump();
      viewKey.currentState!.requestKeyboard();
      await tester.pump();
      binding.testTextInput.enterText('$prefix你🚀');
      await binding.idle();
      expect(output.join(), '你🚀');
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('platform-closed input can reconnect on the next terminal tap', (
    tester,
  ) async {
    final output = <String>[];
    final viewKey = GlobalKey<TerminalViewState>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TerminalView(
            Terminal(onOutput: output.add),
            key: viewKey,
            autofocus: true,
          ),
        ),
      ),
    );
    await tester.pump();
    binding.testTextInput.enterText('previous command');
    await binding.idle();
    output.clear();

    binding.testTextInput.closeConnection();
    await tester.pump();
    expect(viewKey.currentState!.hasInputConnection, isFalse);
    await tester.tap(find.byType(TerminalView));
    await tester.pump();
    expect(viewKey.currentState!.hasInputConnection, isTrue);
    binding.testTextInput.enterText('a');
    await binding.idle();
    expect(output, ['a']);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final platform in [
    TargetPlatform.windows,
    TargetPlatform.linux,
    TargetPlatform.iOS,
    TargetPlatform.macOS,
  ]) {
    testWidgets('$platform forwards screen prefix and TUI control keys', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final output = <String>[];
      final terminal = Terminal(onOutput: output.add);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TerminalView(terminal, autofocus: true)),
        ),
      );
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      for (final key in [
        LogicalKeyboardKey.keyA,
        LogicalKeyboardKey.keyB,
        LogicalKeyboardKey.keyC,
        LogicalKeyboardKey.keyF,
        LogicalKeyboardKey.keyV,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(output.join(), '\x01\x02\x03\x06\x16');
      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('accepts CJK text input through TerminalView', (tester) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TerminalView(terminal, autofocus: true)),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    binding.testTextInput.enterText('你好世界');
    await binding.idle();

    expect(output.join(), '你好世界');
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('accepts emoji text input through TerminalView', (tester) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TerminalView(terminal, autofocus: true)),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    binding.testTextInput.enterText('deploy 🚀');
    await binding.idle();

    expect(output.join(), 'deploy 🚀');
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('accepts combining character text input through TerminalView', (
    tester,
  ) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TerminalView(terminal, autofocus: true)),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    binding.testTextInput.enterText('e\u0301');
    await binding.idle();

    expect(output.join(), 'e\u0301');
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('does not duplicate committed composing text', (tester) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TerminalView(terminal, autofocus: true)),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    binding.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: "'",
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    binding.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: "'",
        selection: TextSelection.collapsed(offset: 1),
      ),
    );
    binding.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: "'d",
        selection: TextSelection.collapsed(offset: 2),
      ),
    );
    await binding.idle();

    expect(output.join(), "'d");
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('passes Flutter view id to text input configuration', (
    tester,
  ) async {
    final terminal = Terminal();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TerminalView(terminal, autofocus: true)),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    final setClientCall = binding.testTextInput.log.lastWhere(
      (call) => call.method == 'TextInput.setClient',
    );
    final args = setClientCall.arguments! as List<Object?>;
    final config = args[1]! as Map<String, Object?>;

    expect(config['viewId'], isNotNull);
    expect(
      config['smartDashesType'],
      SmartDashesType.disabled.index.toString(),
    );
    expect(
      config['smartQuotesType'],
      SmartQuotesType.disabled.index.toString(),
    );
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('allows software keyboard insert interception', (tester) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TerminalView(
            terminal,
            autofocus: true,
            onInsertText: (text) => text == 'a' ? 'A' : text,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    binding.testTextInput.enterText('a');
    await binding.idle();

    expect(output.join(), 'A');
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('detects repeated software keyboard backspace when enabled', (
    tester,
  ) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TerminalView(terminal, autofocus: true, deleteDetection: true),
        ),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    for (var i = 0; i < 3; i += 1) {
      binding.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: ' ',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await binding.idle();
    }

    expect(output.join(), '\x7f\x7f\x7f');
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('keeps software keyboard delete detection opt-in', (
    tester,
  ) async {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TerminalView(terminal, autofocus: true)),
      ),
    );

    await tester.tap(find.byType(TerminalView));
    await tester.pump(const Duration(milliseconds: 200));

    binding.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      ),
    );
    await binding.idle();

    expect(output.join(), isNot(contains('\x7f')));
    await tester.pump(const Duration(milliseconds: 400));
  });

  for (final deleteDetection in [false, true]) {
    testWidgets(
      'iOS paired Return action and newline emit single carriage return in alt-screen TUI (delete=$deleteDetection)',
      (tester) async {
        final output = <String>[];
        final terminal = Terminal(onOutput: output.add);
        terminal.write('\x1b[?1049h');
        expect(terminal.isUsingAltBuffer, isTrue);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TerminalView(
                terminal,
                autofocus: true,
                deleteDetection: deleteDetection,
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TerminalView));
        await tester.pump(const Duration(milliseconds: 200));

        final prefix = deleteDetection ? '  ' : '';
        await tester.testTextInput.receiveAction(TextInputAction.newline);
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: '$prefix\n',
            selection: TextSelection.collapsed(offset: prefix.length + 1),
          ),
        );
        await binding.idle();
        await tester.pump();

        expect(output, ['\r']);
        output.clear();

        final nextBase = deleteDetection ? prefix : '\n';
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: '${nextBase}a',
            selection: TextSelection.collapsed(offset: nextBase.length + 1),
          ),
        );
        await binding.idle();
        expect(output, ['a']);
        output.clear();

        if (deleteDetection) {
          tester.testTextInput.updateEditingValue(
            const TextEditingValue(
              text: ' ',
              selection: TextSelection.collapsed(offset: 1),
            ),
          );
          await binding.idle();
          expect(output, ['\x7f']);
        }

        await tester.pump(const Duration(milliseconds: 400));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'repeated paired iOS Return taps in same frame emit two carriage returns (delete=$deleteDetection)',
      (tester) async {
        final output = <String>[];
        final terminal = Terminal(onOutput: output.add);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TerminalView(
                terminal,
                autofocus: true,
                deleteDetection: deleteDetection,
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TerminalView));
        await tester.pump(const Duration(milliseconds: 200));

        final firstText = deleteDetection ? '  \n' : '\n';
        final secondText = deleteDetection ? '  \n' : '\n\n';
        await tester.testTextInput.receiveAction(TextInputAction.newline);
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: firstText,
            selection: TextSelection.collapsed(offset: firstText.length),
          ),
        );
        await tester.testTextInput.receiveAction(TextInputAction.newline);
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: secondText,
            selection: TextSelection.collapsed(offset: secondText.length),
          ),
        );
        await binding.idle();
        await tester.pump();

        expect(output, ['\r', '\r']);
        await tester.pump(const Duration(milliseconds: 400));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets(
    'action-only software Return emits carriage return without suppressing next-frame newline',
    (tester) async {
      final output = <String>[];
      final terminal = Terminal(onOutput: output.add);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TerminalView(terminal, autofocus: true)),
        ),
      );
      await tester.tap(find.byType(TerminalView));
      await tester.pump(const Duration(milliseconds: 200));

      for (final action in const [
        TextInputAction.newline,
        TextInputAction.done,
        TextInputAction.go,
        TextInputAction.send,
        TextInputAction.unspecified,
      ]) {
        await tester.testTextInput.receiveAction(action);
        await tester.pump();
        expect(output, ['\r']);
        output.clear();
      }

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '\n',
          selection: TextSelection.collapsed(offset: 1),
        ),
      );
      await binding.idle();
      expect(output, ['\r']);
      await tester.pump(const Duration(milliseconds: 400));
    },
  );

  testWidgets(
    'standalone newline insertions emit carriage return and honor lineFeedMode',
    (tester) async {
      final output = <String>[];
      final terminal = Terminal(onOutput: output.add);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: TerminalView(terminal, autofocus: true)),
        ),
      );
      await tester.tap(find.byType(TerminalView));
      await tester.pump(const Duration(milliseconds: 200));

      binding.testTextInput.enterText('\n');
      await binding.idle();
      expect(output, ['\r']);
      output.clear();

      binding.testTextInput.enterText('\n\r\n');
      await binding.idle();
      expect(output, ['\r']);
      output.clear();

      terminal.setLineFeedMode(true);
      binding.testTextInput.enterText('\n\r\n\n');
      await binding.idle();
      expect(output, ['\r\n']);
      output.clear();

      binding.testTextInput.enterText('\n\r\n\n\r\n');
      await binding.idle();
      expect(output, ['\r\n']);
      await tester.pump(const Duration(milliseconds: 400));
    },
  );

  testWidgets('deferred keyboard activation waits for a completed tap', (
    tester,
  ) async {
    final terminal = Terminal();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TerminalView(terminal, deferKeyboardActivation: true),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(TerminalView)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.testTextInput.isVisible, isFalse);

    await gesture.up();
    await tester.pump();

    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pump(const Duration(milliseconds: 400));
  });

  testWidgets('long press selects text without opening the keyboard', (
    tester,
  ) async {
    final terminal = Terminal(maxLines: 200)
      ..write(
        [for (var i = 0; i < 80; i += 1) 'copy terminal line $i\r\n'].join(),
      );
    final controller = TerminalController();
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 240,
            child: TerminalView(
              terminal,
              controller: controller,
              scrollController: scrollController,
              deferKeyboardActivation: true,
            ),
          ),
        ),
      ),
    );
    tester.testTextInput.log.clear();

    final terminalFinder = find.byType(TerminalView);
    final terminalRect = tester.getRect(terminalFinder);
    expect(scrollController.position.maxScrollExtent, greaterThan(0));
    scrollController.jumpTo(scrollController.position.maxScrollExtent / 2);
    await tester.pump();
    final scrollOffsetBeforeLongPress = scrollController.offset;

    await tester.longPressAt(terminalRect.centerLeft + const Offset(24, 0));
    await tester.pump();

    expect(controller.selection, isNotNull);
    expect(scrollController.offset, closeTo(scrollOffsetBeforeLongPress, 0.01));
    expect(tester.testTextInput.isVisible, isFalse);
    expect(
      tester.testTextInput.log.map((call) => call.method),
      isNot(contains('TextInput.show')),
    );
  });

  testWidgets(
    'Android cursor long press waits for Paste and excludes read-only terminals',
    (tester) async {
      final reports = <String>[];
      final terminal = Terminal(onOutput: reports.add);
      final view = GlobalKey<TerminalViewState>();
      var pasteCount = 0;
      Widget app({bool readOnly = false}) => MaterialApp(
        home: Scaffold(
          body: TerminalView(
            terminal,
            key: view,
            readOnly: readOnly,
            deferKeyboardActivation: true,
            onPaste: () async {
              pasteCount++;
            },
          ),
        ),
      );
      await tester.pumpWidget(app());
      terminal.write('\x1b[?1000h\x1b[?1006hprompt> ');
      await tester.pump();
      final render = view.currentState!.renderTerminal;
      final cursor = render.localToGlobal(
        render.getOffset(CellOffset(terminal.buffer.cursorX, 0)) +
            render.cellSize.center(Offset.zero),
      );
      final paste = find.text('Paste');
      await tester.longPressAt(cursor);
      await tester.pumpAndSettle();
      expect(paste, findsOneWidget);
      expect(pasteCount, 0);
      expect(reports, isEmpty);
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.tap(paste);
      await tester.pumpAndSettle();
      expect(pasteCount, 1);
      expect(paste, findsNothing);

      await tester.longPressAt(cursor);
      await tester.pumpAndSettle();
      expect(paste, findsOneWidget);
      await tester.pumpWidget(app(readOnly: true));
      expect(paste, findsNothing);
      await tester.longPressAt(cursor);
      await tester.pumpAndSettle();
      expect(paste, findsNothing);
      expect(pasteCount, 1);
      expect(reports, isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('short and long swipes do not open the keyboard', (tester) async {
    final terminal = Terminal(maxLines: 200)
      ..write([for (var i = 0; i < 80; i += 1) 'line $i\r\n'].join());

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 240,
            child: TerminalView(terminal, deferKeyboardActivation: true),
          ),
        ),
      ),
    );

    final terminalFinder = find.byType(TerminalView);
    await tester.timedDrag(
      terminalFinder,
      const Offset(0, -32),
      const Duration(milliseconds: 80),
    );
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);

    await tester.timedDrag(
      terminalFinder,
      const Offset(0, 140),
      const Duration(milliseconds: 700),
    );
    await tester.pump();

    expect(tester.testTextInput.isVisible, isFalse);
    expect(
      tester.testTextInput.log.map((call) => call.method),
      isNot(contains('TextInput.show')),
    );
  });

  testWidgets('does not apply safe area padding inside TerminalView', (
    tester,
  ) async {
    final terminal = Terminal();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              size: Size(390, 844),
              padding: EdgeInsets.only(top: 59, bottom: 34),
            ),
            child: SizedBox(
              width: 390,
              height: 300,
              child: TerminalView(terminal, padding: EdgeInsets.zero),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final terminalViewState =
        tester.state(find.byType(TerminalView)) as dynamic;
    final firstCellOffset = terminalViewState.renderTerminal.getOffset(
      const CellOffset(0, 0),
    ) as Offset;

    expect(firstCellOffset.dy, 0);
  });

  test('encodes arrow keys with terminal cursor key mode', () {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    terminal.keyInput(TerminalKey.arrowUp);
    terminal.setCursorKeysMode(true);
    terminal.keyInput(TerminalKey.arrowUp);

    expect(output, ['\x1b[A', '\x1bOA']);
  });

  test('reports cursor position using one-based CPR coordinates', () {
    final output = <String>[];
    final terminal = Terminal(onOutput: output.add);

    terminal.write('\x1b[2;3H\x1b[6n');

    expect(output, ['\x1b[2;3R']);
  });

  test('handles forward and backward cursor tab CSI sequences', () {
    final terminal = Terminal();
    terminal.resize(40, 8);

    terminal.write('\x1b[2I');
    expect(terminal.buffer.cursorX, 16);

    terminal.write('\x1b[12G\x1b[Z');
    expect(terminal.buffer.cursorX, 8);
  });

  test('keeps scroll-region buffer lines attached after scroll moves', () {
    final terminal = Terminal(maxLines: 100);
    terminal.resize(20, 8);
    terminal.setMargins(1, 6);

    terminal.scrollUp(1);
    _expectAllBufferLinesAttached(terminal);

    terminal.scrollDown(1);
    _expectAllBufferLinesAttached(terminal);
  });

  test('uses Apple option-arrow sequences on iOS hardware keyboards', () {
    final output = <String>[];
    final terminal = Terminal(
      onOutput: output.add,
      platform: TerminalTargetPlatform.ios,
    );

    terminal.keyInput(TerminalKey.arrowRight, alt: true);
    terminal.keyInput(TerminalKey.arrowLeft, alt: true);

    expect(output, ['\x1bf', '\x1bb']);
  });

  test('does not synthesize escape-prefixed option characters on iOS', () {
    final output = <String>[];
    final terminal = Terminal(
      onOutput: output.add,
      platform: TerminalTargetPlatform.ios,
    );

    final handled = terminal.charInput('a'.codeUnitAt(0), alt: true);

    expect(handled, isFalse);
    expect(output, isEmpty);
  });

  test('mouse protocols and encodings switch without reviving old modes', () {
    final terminal = Terminal()..write('\x1b[?1003h\x1b[?1000h\x1b[?1001l');
    expect(terminal.mouseMode, MouseMode.upDownScroll);
    terminal.write('\x1b[?1000l');
    expect(terminal.mouseMode, MouseMode.none);

    terminal.write('\x1b[?1006h\x1b[?1015h\x1b[?1005l');
    expect(terminal.mouseReportMode, MouseReportMode.urxvt);
    terminal.write('\x1b[?1015l');
    expect(terminal.mouseReportMode, MouseReportMode.normal);
  });

  testWidgets(
    'touch swipes scroll scrollback and never synthesize arrows in alt buffer',
    (tester) async {
      final output = <String>[];
      final terminal = Terminal(maxLines: 200, onOutput: output.add)
        ..write([for (var i = 0; i < 80; i += 1) 'line $i\r\n'].join());
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 390,
              height: 240,
              child: TerminalView(
                terminal,
                scrollController: scrollController,
                deferKeyboardActivation: true,
                simulateScroll: false,
              ),
            ),
          ),
        ),
      );

      final terminalFinder = find.byType(TerminalView);
      final initialOffset = scrollController.offset;
      expect(initialOffset, greaterThan(0));

      // Drag down to scroll up into history; no arrow key escape codes emitted.
      await tester.drag(terminalFinder, const Offset(0, 120));
      await tester.pump();
      expect(scrollController.offset, lessThan(initialOffset));
      expect(output, isEmpty);

      // Switch to 1049 alt screen with mouse tracking off (e.g. tmux mouse off).
      terminal.write('\x1b[?1049h\x1b[?1000l\x1b[?1002l\x1b[?1003l');
      await tester.pump();

      await tester.drag(terminalFinder, const Offset(0, 120));
      await tester.drag(terminalFinder, const Offset(0, -120));
      await tester.pump();
      expect(output, isEmpty);

      // Enable SGR mouse wheel tracking followed by ?1003l (like tmux mouse on).
      terminal.write('\x1b[?1006h\x1b[?1000h\x1b[?1002h\x1b[?1003l');
      await tester.pump();

      await tester.drag(terminalFinder, const Offset(0, 120));
      await tester.pump();
      expect(
        output.any((chunk) => RegExp(r'\x1b\[<64;\d+;\d+M').hasMatch(chunk)),
        isTrue,
        reason: 'expected SGR wheel-up button 64, got $output',
      );
      expect(
        output.any((chunk) => chunk.contains('<68;')),
        isFalse,
        reason: 'must not set Shift bit (68) on wheel-up',
      );

      output.clear();
      await tester.drag(terminalFinder, const Offset(0, -120));
      await tester.pump();
      expect(
        output.any((chunk) => RegExp(r'\x1b\[<65;\d+;\d+M').hasMatch(chunk)),
        isTrue,
        reason: 'expected SGR wheel-down button 65, got $output',
      );
      expect(
        output.any((chunk) => chunk.contains('<69;')),
        isFalse,
        reason: 'must not set Shift bit (69) on wheel-down',
      );

      // Check normal-mode mouse reporting row coordinates use 32 + y (not +1).
      output.clear();
      terminal.write('\x1b[?1006l');
      terminal.mouseInput(
        TerminalMouseButton.wheelUp,
        TerminalMouseButtonState.down,
        const CellOffset(0, 0),
      );
      expect(output, ['\x1b[M`!!']);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'TerminalActions ignores repeated PasteTextIntent while pending',
    (tester) async {
      final terminal = Terminal();
      final completer = Completer<void>();
      var pasteCalls = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TerminalView(
              terminal,
              autofocus: true,
              onPaste: () async {
                pasteCalls += 1;
                await completer.future;
              },
            ),
          ),
        ),
      );
      await tester.pump();

      final context = tester.element(find.byType(Scrollable));
      Actions.invoke(
        context,
        const PasteTextIntent(SelectionChangedCause.keyboard),
      );
      Actions.invoke(
        context,
        const PasteTextIntent(SelectionChangedCause.keyboard),
      );
      await tester.pump();
      expect(pasteCalls, 1);

      completer.complete();
      await tester.pump();

      Actions.invoke(
        context,
        const PasteTextIntent(SelectionChangedCause.keyboard),
      );
      await tester.pump();
      expect(pasteCalls, 2);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

void _expectAllBufferLinesAttached(Terminal terminal) {
  final lines = terminal.buffer.lines as dynamic;
  for (var i = 0; i < terminal.buffer.height; i += 1) {
    expect(lines[i].attached, isTrue, reason: 'line $i should stay attached');
  }
}
