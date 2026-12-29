import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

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
      await h.prepare(tester, phone: true);
      h.wire.state = watchScreenStatus(review: true);
      final review = h.wire.state['review']! as Map<String, Object?>;
      if (locale == 'zh') {
        h.wire.state['task'] = '检查日志分区的空间占用，先别清理。';
        review['reason'] = '先确认分区剩余空间和应用日志大小。以下命令只读取用量。';
      } else if (locale == 'ja') {
        h.wire.state['task'] = 'ログ領域の使用量を調べて。削除はしないでください。';
        review['reason'] = 'まず空き容量とアプリのログのサイズを確認します。';
      }
      await h.show(
        tester,
        language: locale,
        dark: locale == 'ja',
        native: true,
      );
      await tapWatchControl(tester, 'watch-authenticate');
      await pumpWatchView(tester);
      expect(
        find.text('df -h /var/log && du -sh /var/log/app'),
        findsOneWidget,
      );
      await screenshot('review');
      await tapWatchControl(tester, 'watch-allow');
      expect(h.wire.actions.single['args'], {
        'id': 'decision',
        'digest': 'binding',
      });
      h.wire.state = watchScreenStatus();
      await h.wire.update();
      await pumpWatchView(tester);
      await screenshot('watch');
      await tapWatchControl(tester, 'watch-inspect');
      expect(h.wire.actions.last['action'], 'inspect');
      expect(h.controller.link.waiting, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }, skip: !Platform.isIOS);
  }
}
