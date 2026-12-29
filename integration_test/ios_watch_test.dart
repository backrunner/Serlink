import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/l10n/l10n.dart';

import '../test/features/watch/watch_screen_fixture.dart';

/// Native layout with an in-memory paired peer and a test signer. Does not
/// contact a user's Keychain, SSH hosts, CloudKit, relay or external model.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final locale in ['zh', 'en', 'ja']) {
    testWidgets('iPhone Watch review and receipt in $locale', (tester) async {
      Future<void> screenshot(String name) async {
        if (!const bool.fromEnvironment('SERLINK_WATCH_CAPTURE')) return;
        await tester.runAsync(() async {
          final bytes = await binding.takeScreenshot('$locale-$name');
          final root = await getTemporaryDirectory();
          final file = File('${root.path}/watch-qa/$locale-$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes);
          debugPrint('watch-qa/$locale-$name.png');
          await Future<void>.delayed(const Duration(milliseconds: 700));
        });
      }

      final h = WatchScreenHarness();
      final alertRoom = watchId(24);
      await h.prepare(
        tester,
        phone: true,
        route: locale == 'zh'
            ? WatchRoute(
                room: watchId(24),
                relay: WatchRoute.officialRelay,
                ticket: watchId(32),
                worker: true,
                relayAlertRoom: alertRoom,
              )
            : null,
      );
      h.wire.state = watchScreenStatus(review: true);
      final review = h.wire.state['review']! as Map<String, Object?>;
      if (locale == 'zh') {
        h.wire.state['task'] = '检查日志分区的空间占用，先别清理。';
        review['reason'] = '先确认分区剩余空间和应用日志大小。以下命令只读取用量。';
      } else if (locale == 'ja') {
        h.wire.state['task'] = 'ログ領域の使用量を調べて。削除はしないでください。';
        review['reason'] = 'まず空き容量とアプリのログのサイズを確認します。';
      }
      h.controller.showApprovals(true);
      await h.show(
        tester,
        language: locale,
        dark: locale == 'ja',
        native: true,
      );
      final l = tester
          .element(find.byKey(const ValueKey('watch-authenticate')))
          .l10n;
      expect(find.text(l.watchInboxLocked), findsOneWidget);
      expect(h.wire.pings, 0);
      await tapWatchControl(tester, 'watch-authenticate');
      await pumpWatchView(tester);
      expect(h.platform.notifications, isFalse);
      expect(
        find.byKey(const ValueKey('watch-review-history')),
        findsOneWidget,
      );
      expect(
        find.text('df -h /var/log && du -sh /var/log/app'),
        findsOneWidget,
      );
      final command = tester.getRect(
        find.byKey(const ValueKey('watch-exact-command')),
      );
      final approval = tester.getRect(
        find.byKey(const ValueKey('watch-allow')),
      );
      expect(approval.right, closeTo(command.right, 1));
      await screenshot('review');
      await tapWatchControl(tester, 'watch-allow');
      expect(h.wire.actions.single['args'], {
        'id': 'decision',
        'digest': 'binding',
      });
      final now = DateTime.now().millisecondsSinceEpoch;
      h.wire.state = watchScreenStatus()
        ..['log'] = [
          {'id': 'new', 'at': now, 'run': 'proposal', 'outcome': 'approved'},
          {
            'id': 'missed',
            'at': now - 950000,
            'run': 'mcp',
            'outcome': 'expired',
          },
          {
            'id': 'old',
            'at': now - 1800000,
            'run': 'repair',
            'outcome': 'declined',
          },
        ];
      await h.wire.update();
      await pumpWatchView(tester);
      expect(find.byKey(const ValueKey('watch-allow')), findsNothing);
      expect(find.text(l.watchInboxEmpty), findsOneWidget);
      expect(find.text(l.watchExpired), findsOneWidget);
      await screenshot('inbox');
      await tapWatchControl(tester, 'watch-refresh');
      await pumpWatchView(tester);
      expect(h.wire.pings, greaterThan(1));
      expect(h.wire.actions, hasLength(1));
      await tester.tap(find.text(l.watchOverview));
      await pumpWatchView(tester);
      expect(h.controller.approvals, isFalse);
      if (locale == 'zh') {
        expect(find.text(l.watchOfficial), findsOneWidget);
        expect(find.text(WatchRoute.officialRelay), findsOneWidget);
        expect(h.roomsIssued, 0);
      }
      await screenshot('watch');
      if (locale == 'zh') {
        expect(h.platform.notifications, isFalse);
        await tapWatchControl(tester, 'watch-alerts');
        expect(h.platform.alertRoom, alertRoom);
        expect(h.platform.notifications, isTrue);
        await screenshot('alerts');
        await tapWatchControl(tester, 'watch-alerts');
        expect(h.platform.notifications, isFalse);
        expect(h.wire.actions, hasLength(1));
      }
      await tapWatchControl(tester, 'watch-inspect');
      expect(h.wire.actions.last['action'], 'inspect');
      expect(h.controller.link.waiting, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }, skip: !Platform.isIOS);
  }
}
