part of 'workspace_smoke_test.dart';

class _MemoryTerminalPasteSettingsRepository
    implements TerminalPasteSettingsRepository {
  TerminalPasteSettings settings = const TerminalPasteSettings();

  @override
  Future<TerminalPasteSettings> readTerminalPaste() async => settings;

  @override
  Future<void> saveTerminalPaste(TerminalPasteSettings value) async {
    settings = value;
  }
}

void _terminalPasteTests() {
  testWidgets(
    'macOS terminal paste preferences control right-click and Cmd+V independently',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1280, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var reads = 0;
      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          return {'text': 'paste ${++reads}'};
        }
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final ssh = _FakeSshSessionService();
      final host = _hostConfig(
        id: 'paste-test',
        displayName: 'Paste test',
        hostname: 'paste.example.test',
        createdAt: DateTime.utc(2026),
      );
      await _pumpLockedVaultApp(
        tester,
        sshService: ssh,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'macos',
          targetPlatform: TargetPlatform.macOS,
        ),
        hostRepository: _MemoryHostRepository()..hosts.add(host),
        connectionProfileResolver: StaticConnectionProfileResolver({
          host.id: StaticConnectionProfile(
            hostId: host.id,
            hostname: host.hostname,
            port: 22,
            username: host.username,
            authMethods: [staticPasswordAuth('fixture-only')],
          ),
        }),
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SerlinkApp)),
      );
      final modes = container.read(terminalPasteSettingsProvider.notifier);
      final picker = find.byKey(const ValueKey('terminal-right-click-select'));
      final toggle = find.byKey(
        const ValueKey('terminal-paste-shortcut-switch'),
      );
      Future<void> choose(String label) async {
        await tester.ensureVisible(picker);
        await tester.pumpAndSettle();
        await tester.tap(picker);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SerlinkSelect<TerminalRightClick>>(picker).value,
        TerminalRightClick.paste,
      );
      await choose('Show menu');
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final saved = await container
          .read(terminalPasteSettingsRepositoryProvider)
          .readTerminalPaste();
      expect(saved.rightClick, TerminalRightClick.menu);
      expect(saved.shortcut, isFalse);

      final tabs = container.read(workspaceTabControllerProvider.notifier);
      unawaited(tabs.openTerminal(host.toSummary()));
      await _pumpUntil(
        tester,
        () =>
            tabs.state.activeTab?.lifecycle == SessionLifecycleState.connected,
      );
      await tester.pumpAndSettle();
      final view = find.byType(TerminalView);
      final terminal = tester.widget<TerminalView>(view).terminal;
      terminal.write('\x1b[?25lPassword: ');
      await tester.pumpAndSettle();
      ssh.shell.writes.clear();
      Future<void> rightClick([Offset? point]) async {
        await tester.tapAt(
          point ?? tester.getCenter(view),
          kind: PointerDeviceKind.mouse,
          buttons: kSecondaryMouseButton,
        );
        await tester.pumpAndSettle();
      }

      Future<void> cmdV() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
      }

      await tester.tap(view);
      await tester.pumpAndSettle();
      expect(tester.widget<TerminalView>(view).focusNode!.hasFocus, isTrue);
      await cmdV();
      expect(ssh.shell.writes, isEmpty);
      await rightClick();
      expect(find.text('Paste'), findsOneWidget);
      expect(find.text('Copy'), findsNothing);
      expect(find.text('⌘V'), findsNothing);
      expect(reads, 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Paste'), findsNothing);
      expect(ssh.shell.writes, isEmpty);
      await rightClick();
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(ssh.shell.writes, ['paste 1']);
      expect(terminal.buffer.getText(), isNot(contains('paste 1')));
      await cmdV();
      expect(reads, 1);

      await tester.tap(find.byKey(const ValueKey('terminal-settings-button')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SerlinkSelect<TerminalRightClick>>(picker).value,
        TerminalRightClick.menu,
      );
      await choose('Off');
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(view);
      await tester.pumpAndSettle();
      await rightClick();
      expect(find.text('Paste'), findsNothing);
      expect(reads, 1);
      await cmdV();
      expect(ssh.shell.writes, ['paste 1', 'paste 2']);

      final render = tester.state<TerminalViewState>(view).renderTerminal;
      Offset cell(int x) => render.localToGlobal(
        render.getOffset(CellOffset(x, 0)) +
            render.cellSize.center(Offset.zero),
      );
      final selection = await tester.startGesture(
        cell(0),
        kind: PointerDeviceKind.mouse,
      );
      await selection.moveTo(cell(4));
      await tester.pump();
      await selection.moveTo(cell(7));
      await selection.up();
      await tester.pumpAndSettle();
      final range = tester.widget<TerminalView>(view).controller!.selection!;
      final selected = terminal.buffer.getText(range);
      expect(selected, isNotEmpty);
      for (final mode in TerminalRightClick.values) {
        await modes.updatePreferences(rightClick: mode);
        await tester.pumpAndSettle();
        copied = null;
        await rightClick(cell(range.begin.x));
        expect(find.text('Copy'), findsOneWidget);
        expect(
          find.text('Paste'),
          mode == TerminalRightClick.menu ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('⌘V'),
          mode == TerminalRightClick.menu ? findsOneWidget : findsNothing,
        );
        await tester.tap(find.text('Copy'));
        await tester.pumpAndSettle();
        expect(copied, selected);
        expect(reads, 2);
      }
      await modes.updatePreferences(
        rightClick: TerminalRightClick.paste,
        shortcut: false,
      );
      await tester.pumpAndSettle();
      await rightClick();
      await cmdV();
      expect(ssh.shell.writes, ['paste 1', 'paste 2', 'paste 3']);
      expect(reads, 3);
      await modes.updatePreferences(
        rightClick: TerminalRightClick.menu,
        shortcut: true,
      );
      await tester.pumpAndSettle();
      await rightClick();
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      await cmdV();
      expect(ssh.shell.writes.skip(3), ['paste 4', 'paste 5']);

      // A remote X10 program reports only the press, never open a local menu
      // on its release or read the clipboard.
      terminal.write('\x1b[?1006h\x1b[?9h');
      await tester.pump();
      await rightClick();
      expect(find.text('Paste'), findsNothing);
      expect(ssh.shell.writes.last, startsWith('\x1b[<2;'));
      expect(reads, 5);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  testWidgets(
    'iOS workspace copies terminal text via overlay menu, accessory key, Cmd+C and OSC 52',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 59, bottom: 34);
      tester.view.viewPadding = const FakeViewPadding(top: 59, bottom: 34);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? copied;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        if (call.method == 'Clipboard.getData') {
          return {'text': copied ?? ''};
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      final ssh = _FakeSshSessionService();
      final host = _hostConfig(
        id: 'ios-copy-test',
        displayName: 'iOS copy test',
        hostname: 'ios-copy.example.test',
        createdAt: DateTime.utc(2026),
      );
      await _pumpLockedVaultApp(
        tester,
        sshService: ssh,
        capabilities: const _IOSWithoutCloudKitCapabilities(),
        languageRepository: _FontReviewLanguageRepository(AppLanguage.english),
        hostRepository: _MemoryHostRepository()..hosts.add(host),
        connectionProfileResolver: StaticConnectionProfileResolver({
          host.id: StaticConnectionProfile(
            hostId: host.id,
            hostname: host.hostname,
            port: 22,
            username: host.username,
            authMethods: [staticPasswordAuth('fixture-only')],
          ),
        }),
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');

      final container = ProviderScope.containerOf(
        tester.element(find.byType(SerlinkApp)),
      );
      final tabs = container.read(workspaceTabControllerProvider.notifier);
      unawaited(tabs.openTerminal(host.toSummary()));
      await _pumpUntil(
        tester,
        () =>
            tabs.state.activeTab?.lifecycle == SessionLifecycleState.connected,
      );
      tabs.selectArea(WorkspaceArea.sessions);
      await tester.pumpAndSettle();

      // Simulate open iOS software keyboard during vim edit mode.
      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pumpAndSettle();

      final viewFinder = find.byType(TerminalView);
      final viewState = tester.state<TerminalViewState>(viewFinder);
      final terminalWidget = tester.widget<TerminalView>(viewFinder);
      final terminal = terminalWidget.terminal;
      final controller = terminalWidget.controller!;
      Future<void> cmdCopy() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
        await tester.pumpAndSettle();
      }

      ssh.shell.emitStdout(
        '\x1b[?1049h\x1b[?1002h\x1b[?1006h'
        '\x1b[1;1HvimToken secondLine\r\n'
        'searchTarget value\r\n'
        '-- INSERT --\x1b[1;2H',
      );
      await tester.pumpAndSettle();
      ssh.shell.writes.clear();

      final render = viewState.renderTerminal;
      Offset cell(int x, int y) => render.localToGlobal(
        render.getOffset(CellOffset(x, y)) +
            render.cellSize.center(Offset.zero),
      );

      // 1. Touch long-press on row 0 under vim cursor copies via Overlay menu.
      await tester.longPressAt(cell(1, 0));
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copied, 'vimToken');
      expect(controller.selection, isNull);

      // Dismissing the software keyboard must leave focused shortcuts usable.
      viewState.requestKeyboard();
      await tester.pumpAndSettle();
      expect(viewState.hasInputConnection, isTrue);
      await tester.tap(find.byKey(const ValueKey('terminal-key-keyboard')));
      await tester.pumpAndSettle();
      expect(viewState.hasInputConnection, isFalse);
      expect(terminalWidget.focusNode!.hasFocus, isTrue);
      await tester.longPressAt(cell(3, 2));
      await tester.pumpAndSettle();
      await cmdCopy();
      expect(copied, 'INSERT');
      expect(viewState.hasInputConnection, isFalse);
      await tester.tap(find.byKey(const ValueKey('terminal-key-copy')));
      await tester.pumpAndSettle();
      expect(find.text('Copy'), findsNothing);
      expect(controller.selection, isNull);

      // 2. Mobile accessory bar Copy button copies search-selected matches.
      await tester.tap(find.byKey(const ValueKey('terminal-key-search')));
      await tester.pumpAndSettle();
      final searchField = find.byKey(const ValueKey('terminal-search-field'));
      expect(find.text('No results'), findsNothing);
      await tester.enterText(searchField, 'notfound');
      await tester.pumpAndSettle();
      expect(find.text('No results'), findsOneWidget);
      await tester.enterText(searchField, 'searchTarget');
      await tester.pumpAndSettle();
      expect(controller.selection, isNotNull);
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'searchTarget',
          selection: TextSelection(baseOffset: 0, extentOffset: 6),
        ),
      );
      await tester.pump();
      await cmdCopy();
      expect(copied, 'search');
      await tester.tap(find.byKey(const ValueKey('terminal-key-copy')));
      await tester.pumpAndSettle();
      expect(copied, 'searchTarget');
      expect(controller.selection, isNull);

      // Close search and unfocus so the terminal has no focus, then verify
      // hardware Cmd+C still copies an active touch selection.
      await tester.tap(find.byKey(const ValueKey('terminal-key-search')));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(terminalWidget.focusNode!.hasFocus, isFalse);

      await tester.longPressAt(cell(11, 0));
      await tester.pumpAndSettle();
      expect(terminal.buffer.getText(controller.selection!), 'secondLine');
      await cmdCopy();
      expect(copied, 'secondLine');

      // Leaving Vim must not allow the old selection to copy shell text.
      ssh.shell.emitStdout('\x1b[?1049l');
      await tester.pumpAndSettle();
      expect(controller.selection, isNull);
      expect(find.text('Copy'), findsNothing);

      final oscPayload = base64Encode(utf8.encode('yanked from vim'));
      final request = '\x1b]52;c;$oscPayload\x07';
      final prompt = find.text('Copy text from this terminal?');
      ssh.shell.emitStdout('\x1b]52;c;?\x07\x1b]52;c;\x07');
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
      expect(copied, 'secondLine');

      // Remote output needs an explicit local decision. A second request
      // cannot replace the text being reviewed or stack another dialog.
      ssh.shell.emitStdout('$request\x1b]52;c;b3RoZXI=\x07');
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);
      expect(find.text('"yanked from vim"'), findsOneWidget);
      expect(copied, 'secondLine');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
      expect(copied, 'secondLine');

      tabs.selectArea(WorkspaceArea.hosts);
      await tester.pumpAndSettle();
      ssh.shell.emitStdout(request);
      await tester.pumpAndSettle();
      expect(prompt, findsNothing);
      expect(copied, 'secondLine');
      tabs.selectArea(WorkspaceArea.sessions);
      await tester.pumpAndSettle();

      ssh.shell.emitStdout(request);
      await tester.pumpAndSettle();
      expect(prompt, findsOneWidget);
      await tester.tap(find.text('Copy'));
      await tester.pumpAndSettle();
      expect(copied, 'yanked from vim');

      // The preview and both decisions must remain usable on small phones.
      tester.view.resetViewInsets();
      tester.view.physicalSize = const Size(320, 568);
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final longText = base64Encode(utf8.encode('Vim 中文\n' * 200));
      for (final language in AppLanguage.values.where(
        (l) => l.locale != null,
      )) {
        await container
            .read(appLanguageProvider.notifier)
            .setLanguage(language);
        await tester.pumpAndSettle();
        final labels = AppLocalizations.of(tester.element(viewFinder));
        ssh.shell.emitStdout('\x1b]52;c;$longText\x07');
        await tester.pumpAndSettle();
        expect(find.text(labels.terminalCopyRequestTitle), findsOneWidget);
        expect(find.text(labels.copyAction).hitTestable(), findsOneWidget);
        await tester.tap(find.text(labels.cancelAction));
        await tester.pumpAndSettle();
        expect(copied, 'yanked from vim');
      }
      expect(ssh.shell.writes, isEmpty);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
