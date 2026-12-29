import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/features/watch/watch_screen_fixture.dart';

/// Native layout with test-only in-memory data. Only the QR encoder uses the
/// real watch channel. This never enrolls a phone or opens an SSH connection.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  Future<void> capture(WidgetTester tester, String name) async {
    const folder = String.fromEnvironment('SERLINK_WATCH_MAC_CAPTURE');
    if (folder.isEmpty) return;
    final layer = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('watch-view')),
    );
    final image = await layer.toImage(pixelRatio: 1.5);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$folder/mac-$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  }

  testWidgets('Mac shows a native QR and removes it on lock', (tester) async {
    final h = WatchScreenHarness();
    await h.prepare(tester, phone: false, paired: false);
    await h.show(tester, language: 'zh', native: true);
    await capture(tester, 'pairing');
    await tapWatchControl(tester, 'watch-qr');
    await pumpWatchView(tester);
    expect(h.controller.link.qr, isNotNull);
    expect(find.byType(Image), findsOneWidget);
    h.controller.locked();
    await pumpWatchView(tester);
    expect(h.controller.link.qr, isNull);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  }, skip: !Platform.isMacOS);

  for (final locale in ['zh', 'en', 'ja']) {
    testWidgets('Mac enrollment and approval scope in $locale', (tester) async {
      final h = WatchScreenHarness();
      await h.prepare(tester, phone: false);
      await h.show(
        tester,
        language: locale,
        dark: locale == 'ja',
        native: true,
      );
      await tapWatchControl(tester, 'watch-setup');
      await tapWatchControl(tester, 'watch-host');
      final field = find.descendant(
        of: find.byKey(const ValueKey('watch-search')),
        matching: find.byType(EditableText),
      );
      // Opening the picker should be enough to start typing on the Mac.
      expect(
        tester.widget<EditableText>(field).focusNode.hasFocus,
        isTrue,
        reason:
            'Search focus on $locale (app ${tester.binding.lifecycleState})',
      );
      await tester.enterText(field, 'node-1287.test');
      await pumpWatchView(tester);
      expect(
        tester.widget<EditableText>(field).controller.text,
        'node-1287.test',
      );
      final match = find.text('worker@node-1287.test:22');
      expect(match.hitTestable(), findsOneWidget);
      await tester.tap(match);
      await pumpWatchView(tester);
      await capture(tester, '$locale-choose');
      await tapWatchControl(tester, 'watch-mode-onDemand');
      await tapWatchControl(tester, 'watch-next');
      expect(find.text('uptime && df -Pk /'), findsOneWidget);
      await capture(tester, '$locale-permissions');
      await tapWatchControl(tester, 'watch-next');
      expect(find.text('SHA256:fixture'), findsOneWidget);
      expect(find.text('worker@node-1287.test:22'), findsOneWidget);
      await capture(tester, '$locale-review');
      h.controller.locked();
      await pumpWatchView(tester);
      expect(find.text('worker@node-1287.test:22'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }, skip: !Platform.isMacOS);
  }
}
