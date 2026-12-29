import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/design_system/design_system.dart';

import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/secret_store.dart';

import 'watch_screen_fixture.dart';

class _LockedHistory extends InMemorySecretStore {
  bool locked = true;

  @override
  Future<List<int>?> read(
    SecretRef ref, {
    SecretProtection protection = SecretProtection.deviceLocal,
  }) {
    if (locked && ref.value.contains('watch.log.')) throw StateError('locked');
    return super.read(ref, protection: protection);
  }
}

void main() {
  for (final language in ['en', 'zh', 'ja']) {
    testWidgets(
      'phone review, approval and background lock at 320pt in $language',
      (tester) async {
        final h = WatchScreenHarness();
        await h.prepare(tester, phone: true);
        h.wire.state = watchScreenStatus(review: true);
        await h.show(
          tester,
          language: language,
          scale: 1.5,
          dark: language != 'zh',
          size: const Size(320, 568),
        );
        expect(h.controller.link.paired, isFalse);
        await tapWatchControl(tester, 'watch-authenticate');
        expect(h.controller.link.online, isTrue);
        expect(
          find.byKey(const ValueKey('watch-exact-command')),
          findsOneWidget,
        );
        expect(
          find.text('df -h /var/log && du -sh /var/log/app'),
          findsOneWidget,
        );
        await tapWatchControl(tester, 'watch-allow');
        expect(h.platform.prompts, 1);
        expect(h.wire.actions.single['action'], 'allow');
        expect(h.wire.actions.single['args'], {
          'id': 'decision',
          'digest': 'binding',
        });
        expect(h.controller.link.waiting, isFalse);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await pumpWatchView(tester);
        expect(h.controller.link.paired, isFalse);
        expect(h.controller.status, isNull);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await pumpWatchView(tester);
        expect(find.text('Edge gateway'), findsNothing);
        expect(
          find.byKey(const ValueKey('watch-authenticate')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
    testWidgets('pairing entry fits on small screens in $language', (
      tester,
    ) async {
      final h = WatchScreenHarness();
      await h.prepare(tester, phone: true, paired: false);
      await h.show(
        tester,
        language: language,
        scale: 1.6,
        size: const Size(320, 568),
      );
      expect(find.byKey(const ValueKey('watch-scan')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
  testWidgets('retry restores the Mac history without recreating the pair', (
    tester,
  ) async {
    final store = _LockedHistory();
    final h = WatchScreenHarness(store: store);
    await h.prepare(tester, phone: false);
    await h.show(tester, language: 'zh');
    final room = h.controller.link.room;
    expect(room, isNotNull);
    expect(h.controller.canConfigure, isFalse);
    expect(h.controller.error, 'ledger');
    store.locked = false;
    await tapWatchControl(tester, 'watch-retry-ledger');
    expect(h.controller.canConfigure, isTrue);
    expect(h.controller.link.room, room);
    expect(h.controller.error, isNull);
    expect(find.byKey(const ValueKey('watch-retry-ledger')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('phone sends objective, shows exact command and takes control', (
    tester,
  ) async {
    final h = WatchScreenHarness();
    await h.prepare(tester, phone: true);
    h.wire.state = watchScreenStatus();
    await h.show(tester, language: 'zh');
    await tapWatchControl(tester, 'watch-authenticate');
    await tapWatchControl(tester, 'watch-inspect');
    expect(h.wire.actions.single['action'], 'inspect');
    final input = find.descendant(
      of: find.byKey(const ValueKey('watch-task-input')),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(input);
    await tester.enterText(input, '检查磁盘');
    await pumpWatchView(tester);
    await tapWatchControl(tester, 'watch-assign');
    expect(h.wire.actions.last['args'], {'task': '检查磁盘'});
    await tapWatchControl(tester, 'watch-takeover');
    await tester.tap(find.text('确认'));
    await pumpWatchView(tester);
    expect(h.wire.actions.last['action'], 'takeover');
    h.wire.state = watchScreenStatus(phase: 'manual');
    await h.wire.update();
    await pumpWatchView(tester);
    expect(find.byKey(const ValueKey('watch-task-input')), findsNothing);
    final command = find.descendant(
      of: find.byKey(const ValueKey('watch-manual-input')),
      matching: find.byType(EditableText),
    );
    await tester.ensureVisible(command);
    await tester.enterText(command, 'pwd');
    await pumpWatchView(tester);
    await tester.tap(find.text('核对并执行'));
    await pumpWatchView(tester);
    await tester.tap(find.text('确认'));
    await pumpWatchView(tester);
    expect(h.wire.actions.last['args'], {'command': 'pwd'});
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
    'long output collapses and paired phone can manage alerts and revoke',
    (tester) async {
      final h = WatchScreenHarness();
      await h.prepare(tester, phone: true);
      final long = List.generate(80, (i) => 'fixture $i').join('\n');
      h.wire.state = watchScreenStatus()..['output'] = long;
      await h.show(
        tester,
        language: 'zh',
        scale: 1.55,
        size: const Size(320, 568),
      );
      await tapWatchControl(tester, 'watch-authenticate');
      expect(find.text(long), findsNothing);
      await tapWatchControl(tester, 'watch-expand-output');
      expect(find.text(long), findsOneWidget);
      await tapWatchControl(tester, 'watch-expand-output');
      await tapWatchControl(tester, 'watch-alerts');
      expect(h.platform.notifications, isTrue);
      await tapWatchControl(tester, 'watch-alerts');
      expect(h.platform.notifications, isFalse);
      await tapWatchControl(tester, 'watch-disconnect');
      await tester.tap(find.text('确认'));
      await pumpWatchView(tester);
      expect(h.wire.actions.single['action'], 'disconnect');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('short grants show the real deadline without a longer option', (
    tester,
  ) async {
    final h = WatchScreenHarness();
    await h.prepare(tester, phone: true);
    h.wire.state = watchScreenStatus(phase: 'standby')
      ..['end'] = DateTime.now()
          .add(const Duration(minutes: 4))
          .millisecondsSinceEpoch;
    await h.show(tester, language: 'en');
    await tapWatchControl(tester, 'watch-authenticate');
    expect(find.textContaining('Activate until'), findsOneWidget);
    expect(find.byKey(const ValueKey('watch-activate-30')), findsNothing);
    await tapWatchControl(tester, 'watch-activate-15');
    expect(h.wire.actions.single['action'], 'activate');
    expect(h.wire.actions.single['args'], {'minutes': 15});
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('changing the target resets manual access before review', (
    tester,
  ) async {
    final h = WatchScreenHarness();
    await h.prepare(tester, phone: false);
    await h.show(tester, language: 'en');
    await tapWatchControl(tester, 'watch-setup');
    Future<void> host(int index) async {
      await tapWatchControl(tester, 'watch-host');
      final input = find.descendant(
        of: find.byKey(const ValueKey('watch-search')),
        matching: find.byType(EditableText),
      );
      await tester.enterText(input, 'node-$index.test');
      await pumpWatchView(tester);
      await tester.tap(find.text('worker@node-$index.test:22'));
      await pumpWatchView(tester);
    }

    await host(12);
    await tapWatchControl(tester, 'watch-mode-onDemand');
    await tapWatchControl(tester, 'watch-next');
    final toggle = find.descendant(
      of: find.byKey(const ValueKey('watch-manual-toggle')),
      matching: find.byType(SerlinkSwitch),
    );
    await tester.ensureVisible(toggle);
    await pumpWatchView(tester);
    expect(tester.widget<SerlinkSwitch>(toggle).value, isFalse);
    await tester.tap(toggle);
    await pumpWatchView(tester);
    expect(tester.widget<SerlinkSwitch>(toggle).value, isTrue);
    await tapWatchControl(tester, 'watch-back');
    await host(87);
    await tapWatchControl(tester, 'watch-next');
    expect(tester.widget<SerlinkSwitch>(toggle).value, isFalse);
    expect(find.text('worker@node-87.test:22'), findsOneWidget);
    expect(
      find.textContaining('separate private key in Credentials'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Mac enrollment uses lazy host search and drops private editors on vault lock',
    (tester) async {
      final h = WatchScreenHarness();
      await h.prepare(tester, phone: false);
      await h.show(
        tester,
        language: 'en',
        scale: 1.5,
        size: const Size(800, 600),
      );
      await tapWatchControl(tester, 'watch-setup');
      await tapWatchControl(tester, 'watch-host');
      expect(find.text('Compute').evaluate().length, lessThan(30));
      final field = find.descendant(
        of: find.byKey(const ValueKey('watch-search')),
        matching: find.byType(EditableText),
      );
      final input = tester.widget<EditableText>(field);
      expect(input.focusNode.hasFocus, isTrue);
      await tester.enterText(field, 'absent.invalid');
      await pumpWatchView(tester);
      expect(find.text('Compute'), findsNothing);
      expect(input.focusNode.hasFocus, isTrue);
      await tester.enterText(field, 'NODE-1287.test');
      await pumpWatchView(tester);
      expect(find.text('Compute'), findsOneWidget);
      await tester.tap(find.text('worker@node-1287.test:22'));
      await pumpWatchView(tester);
      await tapWatchControl(tester, 'watch-mode-continuous');
      await tapWatchControl(tester, 'watch-next');
      expect(find.text('uptime && df -Pk /'), findsOneWidget);
      await tapWatchControl(tester, 'watch-next');
      expect(find.text('SHA256:fixture'), findsOneWidget);
      expect(find.text('worker@node-1287.test:22'), findsOneWidget);
      h.controller.locked();
      await pumpWatchView(tester);
      expect(find.text('worker@node-1287.test:22'), findsNothing);
      expect(find.byKey(const ValueKey('watch-start')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
