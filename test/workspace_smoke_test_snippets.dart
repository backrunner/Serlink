part of 'workspace_smoke_test.dart';

void _snippetPickerTests() {
  testWidgets('mobile snippet tags use one line and editing stays accessible', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpLockedVaultApp(
      tester,
      capabilities: const PlatformCapabilities(
        operatingSystem: 'ios',
        targetPlatform: TargetPlatform.iOS,
      ),
    );
    await _submitVaultPassphrase(tester, 'correct horse battery staple');
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SerlinkApp)),
    );
    final snippet = await container
        .read(snippetWriteServiceProvider)
        .create(
          SnippetDraft(
            name: 'A long name for a command with many tags',
            command: 'pwd',
            tags: {for (var i = 0; i < 30; i++) 'long-tag-$i'},
          ),
        );
    await tester.tap(find.text('Snippets'));
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text(snippet.name)).maxLines, 2);
    final tags = tester.widget<Text>(
      find.byKey(ValueKey('snippet-tags-${snippet.id.value}')),
    );
    expect(tags.maxLines, 1);
    expect(tags.data, contains('long-tag-29'));
    final menu = find.byKey(ValueKey('snippet-actions-${snippet.id.value}'));
    expect(tester.getSize(menu).height, greaterThanOrEqualTo(44));
    await tester.tap(menu);
    await tester.pumpAndSettle();
    expect(find.text('Edit snippet'), findsOneWidget);
    await tester.tap(find.text('Delete snippet'));
    await tester.pumpAndSettle();
    expect(find.text('Delete snippet?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(menu, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'iOS snippet search preserves the exact command and stays open on cancel',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 667);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ssh = _FakeSshSessionService();
      await _pumpLockedVaultApp(
        tester,
        capabilities: const PlatformCapabilities(
          operatingSystem: 'ios',
          targetPlatform: TargetPlatform.iOS,
        ),
        sshService: ssh,
      );
      await _submitVaultPassphrase(tester, 'correct horse battery staple');
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SerlinkApp)),
      );
      final service = container.read(snippetWriteServiceProvider);
      for (var i = 0; i < 32; i++) {
        await service.create(SnippetDraft(name: 'Test $i', command: 'echo $i'));
      }
      const command = 'echo "a  b"\npwd';
      final snippet = await service.create(
        SnippetDraft(
          name: 'Report',
          command: command,
          tags: {for (var i = 0; i < 30; i++) 'long-tag-$i', 'unique'},
        ),
      );
      Finder keyed(String key) => find.byKey(ValueKey(key));
      Future<void> tap(String key) async {
        await tester.ensureVisible(keyed(key));
        await tester.pumpAndSettle();
        await tester.tap(keyed(key));
        await tester.pumpAndSettle();
      }

      await _tapAddHost(tester);
      await tester.enterText(keyed('host-hostname-field'), 'snippet.test');
      await tester.enterText(keyed('host-username-field'), 'ops');
      await tester.enterText(keyed('host-password-field'), 'test-only');
      await tap('host-save-button');
      await tester.tap(_byTooltipLabel('Terminal'));
      await tester.pumpAndSettle();
      await tap('terminal-key-snippets');
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      tester.view.viewInsets = const FakeViewPadding(bottom: 270);
      await tester.pumpAndSettle();
      final field = keyed('terminal-snippet-search');
      await tester.enterText(field, 'unknown');
      await tester.pumpAndSettle();
      expect(find.text('No Matches'), findsOneWidget);
      await tester.enterText(field, ' unique ');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('Report'), findsOneWidget);
      expect(ssh.shell.writes, isEmpty);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tap('terminal-snippet-run-${snippet.id.value}');
      expect(
        find.descendant(
          of: find.byType(SerlinkAlert),
          matching: find.text(command),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Report'), findsOneWidget);
      expect(find.text('Test 0'), findsNothing);
      expect(ssh.shell.writes, isEmpty);
      await tap('terminal-snippet-insert-${snippet.id.value}');
      expect(field, findsNothing);
      expect(ssh.shell.writes, [command]);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
