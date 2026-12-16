part of 'workspace_smoke_test.dart';

void _jumpHostTests() {
  for (final mobile in [false, true]) {
    testWidgets(
      'jump hosts search and route order on ${mobile ? "iOS" : "desktop"}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = mobile
            ? const Size(375, 667)
            : const Size(920, 720);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final hosts = _MemoryHostRepository();
        for (var i = 0; i < 500; i++) {
          await hosts.save(
            _hostConfig(
              id: 'gw-$i',
              displayName: i == 498 || i == 499
                  ? 'Last gateway'
                  : 'Gateway ${i.toString().padLeft(3, '0')}',
              hostname: 'gw-$i.example.test',
              createdAt: DateTime.utc(2026),
            ),
          );
        }
        await _pumpLockedVaultApp(
          tester,
          hostRepository: hosts,
          capabilities: PlatformCapabilities(
            operatingSystem: mobile ? 'ios' : 'macos',
            targetPlatform: mobile ? TargetPlatform.iOS : TargetPlatform.macOS,
          ),
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();
        });
        await _submitVaultPassphrase(tester, 'correct horse battery staple');
        await tester.pumpAndSettle();
        await _tapAddHost(tester);
        Finder keyed(String key) => find.byKey(ValueKey(key));
        Future<void> tap(String key) async {
          await tester.ensureVisible(keyed(key));
          await tester.pumpAndSettle();
          await tester.tap(keyed(key));
          await tester.pumpAndSettle();
        }

        Future<void> search(String query) async {
          await tester.enterText(keyed('jump-host-search'), query);
          await tester.pumpAndSettle();
        }

        await tester.enterText(
          keyed('host-hostname-field'),
          'app.example.test',
        );
        await tester.enterText(keyed('host-username-field'), 'ops');
        await tester.enterText(keyed('host-display-name-field'), 'Application');
        await tester.enterText(keyed('host-password-field'), 'test-only');
        tester.platformDispatcher.platformBrightnessTestValue = mobile
            ? Brightness.light
            : Brightness.dark;
        if (mobile) tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        await tester.pumpAndSettle();
        expect(keyed('jump-host-option-gw-0'), findsNothing);
        await tap('jump-host-add');
        expect(keyed('jump-host-option-gw-0'), findsOneWidget);
        expect(keyed('jump-host-option-gw-499'), findsNothing);
        if (mobile) {
          tester.view.viewInsets = const FakeViewPadding(bottom: 290);
          await tester.pumpAndSettle();
        }
        await search('missing');
        expect(find.text('No Matches'), findsOneWidget);
        await search('Last gateway');
        for (final i in [498, 499]) {
          expect(
            find.descendant(
              of: keyed('jump-host-option-gw-$i'),
              matching: find.text('ops@gw-$i.example.test:22'),
            ),
            findsOneWidget,
          );
        }
        await search('GW-499.example.test');
        expect(keyed('jump-host-option-gw-499').hitTestable(), findsOneWidget);
        await tap('jump-host-option-gw-499');
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await tap('jump-host-add');
        await search('gw-499.example');
        expect(find.text('No Matches'), findsOneWidget);
        await search('Gateway 012');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();
        await tap('jump-host-add');
        await search('gw-32.example');
        await tap('jump-host-option-gw-32');
        double top(int i) =>
            tester.getTopLeft(keyed('jump-host-selected-gw-$i')).dy;
        expect(top(499), lessThan(top(12)));
        await tap('jump-host-up-gw-12');
        expect(top(12), lessThan(top(499)));
        await tap('jump-host-down-gw-499');
        expect(top(32), lessThan(top(499)));
        await tap('jump-host-remove-gw-12');
        await tap('host-save-button');
        final saved = hosts.hosts.singleWhere(
          (h) => h.displayName == 'Application',
        );
        expect(saved.jumpHostIds, [HostId('gw-32'), HostId('gw-499')]);
        if (!mobile) {
          await tester.enterText(
            keyed('workspace-search-field'),
            'app.example.test',
          );
          await tester.pumpAndSettle();
          await _openHostContextMenu(tester, 'Application');
          await tester.tap(find.text('Edit host'));
          await tester.pumpAndSettle();
          expect(top(32), lessThan(top(499)));
          await tap('jump-host-add');
          await search('app.example.test');
          expect(find.text('No Matches'), findsOneWidget);
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
          await tester.pumpAndSettle();
          expect(keyed('jump-host-search'), findsNothing);
          expect(top(32), lessThan(top(499)));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
