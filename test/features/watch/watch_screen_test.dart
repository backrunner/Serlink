import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/design_system/design_system.dart';
import 'package:serlink/features/sync/domain/sync_provider.dart';
import 'package:serlink/features/watch/data/watch_wire.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/l10n/l10n.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/secret_store.dart';

import 'watch_screen_fixture.dart';

class _SignalStore implements BatchSyncProvider {
  final sent = <String, List<int>>{};
  @override
  Future<void> writeObject(RemoteObjectRef ref, List<int> bytes) async {
    sent[ref.path] = bytes;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
  testWidgets('official relay only checks iCloud if alerts are opted in', (
    tester,
  ) async {
    final h = WatchScreenHarness();
    await h.prepare(tester, phone: false, paired: false);
    await h.show(tester, language: 'zh');
    final alerts = find.descendant(
      of: find.byKey(const ValueKey('watch-relay-alerts')),
      matching: find.byType(SerlinkSwitch),
    );
    await tester.ensureVisible(alerts);
    await pumpWatchView(tester);
    await tester.tap(alerts);
    await pumpWatchView(tester);
    h.cloudReady = false;
    await tapWatchControl(tester, 'watch-qr');
    expect(h.roomsIssued, 0);
    expect(h.controller.link.qr, isNull);
    h.cloudReady = true;
    await tapWatchControl(tester, 'watch-qr');
    final route = WatchInvitation.read(
      h.controller.link.qr!,
      DateTime.now(),
    ).route;
    expect(h.cloudChecks, 2);
    expect(h.roomsIssued, 1);
    expect(route.official, isTrue);
    expect(route.alertRoom, isNotNull);
    expect(route.alertRoom, isNot(route.room));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a relay with alerts disabled never checks CloudKit subscriptions',
    (tester) async {
      final h = WatchScreenHarness();
      await h.prepare(
        tester,
        phone: true,
        route: WatchRoute(
          room: watchId(24),
          relay: 'wss://relay.example.org',
          ticket: watchId(32),
          worker: true,
        ),
      );
      await h.show(tester, language: 'zh');
      await tapWatchControl(tester, 'watch-authenticate');
      expect(h.controller.link.online, isTrue);
      expect(h.platform.checks, 0);
      expect(find.byKey(const ValueKey('watch-alerts')), findsNothing);
      expect(h.wire.actions, isEmpty);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'reconnecting the relay requires a reply on the new socket before showing an empty inbox',
    (tester) async {
      final h = WatchScreenHarness();
      await h.prepare(
        tester,
        phone: true,
        route: WatchRoute(
          room: watchId(24),
          relay: 'wss://relay.example.org',
          ticket: watchId(32),
        ),
      );
      final wire = h.wire as WatchScreenRelay;
      h.controller.showApprovals(true);
      wire.state = {'phase': 'idle', 'log': []};
      await h.show(tester, language: 'zh');
      await tapWatchControl(tester, 'watch-authenticate');
      final l = tester
          .element(find.byKey(const ValueKey('watch-refresh')))
          .l10n;
      expect(find.text(l.watchInboxEmpty), findsOneWidget);
      expect(find.text(l.watchNoReviews), findsOneWidget);
      wire.replyToPings = false;
      await tapWatchControl(tester, 'watch-refresh');
      final oldChallenge = wire.echo;
      expect(find.text(l.watchInboxWaiting), findsOneWidget);
      expect(find.text(l.watchNoReviews), findsNothing);
      wire.connection = Object();
      await wire.update();
      await pumpWatchView(tester);
      expect(h.controller.link.currentStatus, isFalse);
      expect(find.text(l.watchInboxEmpty), findsNothing);
      h.controller.link.tick();
      await pumpWatchView(tester);
      final newChallenge = wire.echo;
      expect(newChallenge, isNot(oldChallenge));
      wire.echo = oldChallenge;
      await wire.update();
      await pumpWatchView(tester);
      expect(h.controller.link.currentStatus, isFalse);
      expect(find.text(l.watchInboxEmpty), findsNothing);
      wire.echo = newChallenge;
      wire.state = {'phase': 'idle', 'error': 'ledger'};
      await wire.update();
      await pumpWatchView(tester);
      expect(find.text(l.watchInboxEmpty), findsOneWidget);
      expect(find.text(l.watchLedgerError), findsOneWidget);
      expect(find.text(l.watchNoReviews), findsNothing);
      wire.state = watchScreenStatus(review: true);
      await wire.update();
      await pumpWatchView(tester);
      expect(find.byKey(const ValueKey('watch-allow')), findsOneWidget);
      expect(wire.actions, isEmpty);
      expect(h.platform.prompts, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'the Mac can test alerts once without issuing a command or a real review',
    (tester) async {
      final h = WatchScreenHarness();
      final signals = _SignalStore();
      final room = watchId(24);
      await h.prepare(tester, phone: false, route: WatchRoute(room: room));
      h.wire.alerts = WatchAlerts(signals, room);
      await h.show(tester, language: 'zh');
      expect(signals.sent, isEmpty);
      await tapWatchControl(tester, 'watch-test-alert');
      expect(signals.sent.keys, ['watch/$room/2']);
      expect(signals.sent.values.single, hasLength(24));
      expect(find.textContaining('测试已提交到 iCloud'), findsOneWidget);
      expect(h.controller.link.canTestAlerts, isFalse);
      expect(h.controller.status?['review'], isNull);
      expect(h.wire.actions, isEmpty);
      h.controller.locked();
      await pumpWatchView(tester);
      expect(find.byKey(const ValueKey('watch-test-alert')), findsNothing);
      await expectLater(
        h.controller.testAlerts(),
        throwsA(isA<WatchException>()),
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a notification cold launch can only show the locked view', (
    tester,
  ) async {
    final h = WatchScreenHarness();
    h.platform.openedByNotification = true;
    await h.prepare(tester, phone: true);
    await tester.pump();
    var opens = 0;
    h.controller.openView = () => opens++;
    await h.platform.handler!(const MethodCall('open'));
    await pumpWatchView(tester);
    expect(opens, 1);
    await h.show(tester, language: 'zh');
    expect(find.byKey(const ValueKey('watch-authenticate')), findsOneWidget);
    expect(h.controller.link.paired, isFalse);
    expect(h.platform.prompts, 0);
    expect(h.wire.actions, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('opening Watch manually consumes a queued notification tap', (
    tester,
  ) async {
    final h = WatchScreenHarness();
    await h.prepare(tester, phone: true);
    await h.platform.handler!(const MethodCall('open'));
    h.controller.visible = true;
    h.controller.hide();
    var opens = 0;
    h.controller.openView = () => opens++;
    await pumpWatchView(tester);
    expect(opens, 0);
    expect(h.platform.prompts, 0);
    expect(h.wire.actions, isEmpty);
  });

  for (final revoked in [true, false]) {
    testWidgets(
      'a permission prompt may outlive the paired view, revoked=$revoked',
      (tester) async {
        final h = WatchScreenHarness();
        await h.prepare(tester, phone: true);
        await h.show(tester, language: 'en');
        await tapWatchControl(tester, 'watch-authenticate');
        h.platform.permission = Completer<void>();
        await tapWatchControl(tester, 'watch-alerts');
        expect(h.platform.alertChanges, [true]);
        h.controller.seal();
        if (revoked) await h.controller.forget();
        await pumpWatchView(tester);
        h.platform.permission!.complete();
        await pumpWatchView(tester);
        expect(h.platform.notifications, !revoked);
        expect(h.platform.alertChanges.last, !revoked);
        expect(h.wire.actions, isEmpty);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  for (final language in ['en', 'zh', 'ja']) {
    testWidgets(
      'iPhone shows the actual relay before any connection in $language',
      (tester) async {
        final h = WatchScreenHarness();
        await h.prepare(tester, phone: true, paired: false);
        await h.show(
          tester,
          language: language,
          scale: 1.5,
          size: const Size(320, 568),
        );
        final l = tester.element(find.byKey(const ValueKey('watch-scan'))).l10n;
        for (final address in [
          WatchRoute.officialRelay,
          '${WatchRoute.officialRelay}.example.org',
        ]) {
          final offer = await WatchOffer.create(
            WatchRoute(
              room: watchId(24),
              relay: address,
              worker: true,
              ticket: watchId(32),
            ),
            DateTime.now(),
            phoneTicket: watchId(32),
          );
          h.platform.scanResult = offer.invitation.qr;
          offer.close();
          await tapWatchControl(tester, 'watch-scan');
          final official = address == WatchRoute.officialRelay;
          expect(
            find.text(official ? l.watchOfficial : l.watchWorker),
            findsOneWidget,
          );
          expect(find.text(address), findsOneWidget);
          expect(h.openedRoute, isNull);
          await tester.ensureVisible(find.text(l.cancelAction));
          await tester.tap(find.text(l.cancelAction));
          await pumpWatchView(tester);
          expect(h.controller.link.pairing, isFalse);
        }
        expect(h.roomsIssued, 0);
        expect(h.cloudChecks, 0);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'official relay is an explicit keyless pairing with optional alerts in $language',
      (tester) async {
        final h = WatchScreenHarness();
        await h.prepare(tester, phone: false, paired: false);
        h.cloudReady = false;
        await h.show(
          tester,
          language: language,
          scale: 1.5,
          size: const Size(320, 568),
        );
        final card = find.byKey(const ValueKey('watch-choose-route'));
        final l = tester.element(card).l10n;
        final alerts = find.descendant(
          of: find.byKey(const ValueKey('watch-relay-alerts')),
          matching: find.byType(SerlinkSwitch),
        );
        expect(find.text(l.watchOfficial), findsOneWidget);
        expect(find.textContaining(WatchRoute.officialHost), findsOneWidget);
        expect(find.byKey(const ValueKey('watch-relay-key')), findsNothing);
        expect(find.byKey(const ValueKey('watch-relay-address')), findsNothing);
        expect(tester.widget<SerlinkSwitch>(alerts).value, isFalse);
        expect(h.roomsIssued, 0);
        expect(h.cloudChecks, 0);
        await chooseWatchRoute(tester, 'cloud');
        expect(alerts, findsNothing);
        await chooseWatchRoute(tester, 'official');
        expect(h.roomsIssued, 0);
        h.issueError = const WatchException('relayBusy');
        await tapWatchControl(tester, 'watch-qr');
        expect(h.controller.link.qr, isNull);
        expect(h.openedRoute, isNull);
        expect(find.text(l.watchOfficialBusy), findsWidgets);
        h.issueError = null;
        await tapWatchControl(tester, 'watch-qr');
        expect(h.roomsIssued, 2);
        expect(h.cloudChecks, 0);
        final invitation = WatchInvitation.read(
          h.controller.link.qr!,
          DateTime.now(),
        );
        expect(invitation.route.official, isTrue);
        expect(invitation.route.alertRoom, isNull);
        expect(invitation.route.room, h.issued!.room);
        expect(invitation.route.ticket, h.issued!.phone);
        expect(h.openedRoute!.ticket, h.issued!.mac);
        expect(h.controller.link.official, isTrue);
        expect(
          find.byKey(const ValueKey('watch-pairing-address')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'setup keeps the Worker key private and alerts optional in $language',
      (tester) async {
        final h = WatchScreenHarness();
        await h.prepare(tester, phone: false, paired: false);
        await h.show(
          tester,
          language: language,
          scale: 1.5,
          size: const Size(320, 568),
        );
        await chooseWatchRoute(tester, 'worker');
        Finder input(String key) => find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(EditableText),
        );
        final address = input('watch-relay-address');
        final secret = input('watch-relay-key');
        final alerts = find.descendant(
          of: find.byKey(const ValueKey('watch-relay-alerts')),
          matching: find.byType(SerlinkSwitch),
        );
        expect(
          find.byKey(const ValueKey('watch-worker-guide')),
          findsOneWidget,
        );
        expect(tester.widget<EditableText>(secret).obscureText, isTrue);
        expect(tester.widget<SerlinkSwitch>(alerts).value, isFalse);
        Future<void> enterKey() async {
          await tester.ensureVisible(secret);
          await tester.enterText(secret, watchId(32));
          // Allow the focused text field to scroll into view first.
          await pumpWatchView(tester);
        }

        await tester.enterText(address, 'https://relay.example.org/?debug');
        await enterKey();
        await tapWatchControl(tester, 'watch-qr');
        expect(h.controller.link.qr, isNull);
        expect(h.cloudChecks, 0);
        expect(tester.widget<EditableText>(secret).controller.text, isEmpty);
        await tester.enterText(address, 'https://relay.example.org');
        await enterKey();
        await tester.ensureVisible(alerts);
        await pumpWatchView(tester);
        await tester.tap(alerts);
        await pumpWatchView(tester);
        expect(tester.widget<SerlinkSwitch>(alerts).value, isTrue);
        h.cloudReady = false;
        await tapWatchControl(tester, 'watch-qr');
        expect(h.cloudChecks, 1);
        expect(h.controller.link.qr, isNull);
        await enterKey();
        await chooseWatchRoute(tester, 'relay');
        expect(find.byKey(const ValueKey('watch-worker-guide')), findsNothing);
        expect(tester.widget<EditableText>(secret).controller.text, isEmpty);
        expect(tester.widget<SerlinkSwitch>(alerts).value, isFalse);
        await chooseWatchRoute(tester, 'worker');
        await tester.enterText(address, 'https://relay.example.org/');
        await enterKey();
        await tapWatchControl(tester, 'watch-qr');
        expect(h.cloudChecks, 1);
        expect(h.controller.link.worker, isTrue);
        final invitation = WatchInvitation.read(
          h.controller.link.qr!,
          DateTime.now(),
        );
        expect(invitation.route.relay, 'wss://relay.example.org');
        expect(invitation.route.alertRoom, isNull);
        expect(
          find.byKey(const ValueKey('watch-pairing-address')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets(
      'missed push, manual refresh, expiry and recent decisions at 320pt in $language',
      (tester) async {
        final h = WatchScreenHarness();
        await h.prepare(
          tester,
          phone: true,
          route: WatchRoute(
            room: watchId(24),
            relay: 'wss://relay.example.org',
            ticket: watchId(32),
            worker: true,
          ),
        );
        h.controller.showApprovals(true);
        h.wire.replyToPings = false;
        h.wire.state = watchScreenStatus(review: true);
        await h.show(
          tester,
          language: language,
          size: const Size(320, 568),
          scale: 1.55,
          dark: language == 'ja',
        );
        final l = tester
            .element(find.byKey(const ValueKey('watch-authenticate')))
            .l10n;
        expect(find.text(l.watchInboxLocked), findsOneWidget);
        expect(h.wire.pings, 0);
        expect(find.byKey(const ValueKey('watch-exact-command')), findsNothing);
        await tapWatchControl(tester, 'watch-authenticate');
        expect(h.wire.pings, 1);
        expect(find.text(l.watchInboxWaiting), findsOneWidget);
        expect(find.text(l.watchInboxEmpty), findsNothing);
        expect(find.byKey(const ValueKey('watch-allow')), findsNothing);
        // No OS notification was delivered. The Mac answers our own challenge.
        await h.wire.update();
        await pumpWatchView(tester);
        expect(h.controller.link.currentStatus, isTrue);
        expect(
          find.byKey(const ValueKey('watch-exact-command')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('watch-review-history')),
          findsOneWidget,
        );
        expect(find.text(l.watchNoReviews), findsOneWidget);
        expect(find.byKey(const ValueKey('watch-inspect')), findsNothing);
        expect(h.platform.checks, 0);
        expect(h.platform.prompts, 0);
        expect(h.wire.actions, isEmpty);
        watchJson(h.wire.state['review'])['deadline'] =
            DateTime.now().millisecondsSinceEpoch - 1000;
        await h.wire.update();
        await pumpWatchView(tester);
        expect(find.text(l.watchReviewExpired), findsOneWidget);
        expect(find.byKey(const ValueKey('watch-allow')), findsNothing);
        expect(find.byKey(const ValueKey('watch-exact-command')), findsNothing);
        h.wire.state = {
          'phase': 'idle',
          'log': [
            for (final outcome in [
              'expired',
              'approved',
              'declined',
              'stopped',
            ])
              {
                'id': outcome,
                'at': DateTime.now().millisecondsSinceEpoch,
                'run': 'mcp',
                'outcome': outcome,
              },
            {
              'id': 'non-approval',
              'at': 0,
              'run': 'shift',
              'outcome': 'expired',
            },
            {'id': 'other', 'at': 0, 'run': 'check', 'outcome': 'failed'},
          ],
        };
        await h.wire.update();
        await pumpWatchView(tester);
        expect(find.text(l.watchInboxEmpty), findsOneWidget);
        expect(find.text(l.watchExpired), findsOneWidget);
        expect(find.text(l.watchReviewDenied), findsOneWidget);
        expect(find.text(l.watchReviewClosed), findsOneWidget);
        expect(find.text(l.watchApproved), findsOneWidget);
        expect(find.text(l.watchCheck), findsNothing);
        await tapWatchControl(tester, 'watch-refresh');
        expect(h.wire.pings, 2);
        expect(find.text(l.watchInboxWaiting), findsOneWidget);
        expect(find.text(l.watchInboxEmpty), findsNothing);
        h.wire.state = watchScreenStatus(review: true);
        await h.wire.update();
        await pumpWatchView(tester);
        await tapWatchControl(tester, 'watch-deny');
        expect(h.wire.actions.single['action'], 'deny');
        expect(h.platform.prompts, 1);
        h.controller.seal();
        await pumpWatchView(tester);
        expect(
          find.byKey(const ValueKey('watch-review-history')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('watch-exact-command')), findsNothing);
        expect(h.controller.status, isNull);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('relay approval alerts require explicit consent in $language', (
      tester,
    ) async {
      final h = WatchScreenHarness();
      final room = watchId(24);
      await h.prepare(
        tester,
        phone: true,
        route: WatchRoute(
          room: watchId(24),
          relay: 'wss://relay.example.org',
          ticket: watchId(32),
          worker: true,
          relayAlertRoom: room,
        ),
      );
      h.wire.state = watchScreenStatus(review: true);
      await h.show(
        tester,
        language: language,
        scale: 1.55,
        dark: language == 'ja',
        size: const Size(320, 568),
      );
      await h.platform.handler!(const MethodCall('open'));
      await pumpWatchView(tester);
      expect(h.controller.link.paired, isFalse);
      expect(h.platform.checks, 0);
      await tapWatchControl(tester, 'watch-authenticate');
      expect(h.controller.link.worker, isTrue);
      expect(h.platform.notifications, isFalse);
      expect(h.platform.alertRoom, isNull);
      await tapWatchControl(tester, 'watch-alerts');
      expect(h.platform.alertRoom, room);
      expect(h.platform.notifications, isTrue);
      final l = tester.element(find.byKey(const ValueKey('watch-alerts'))).l10n;
      expect(h.platform.alertBody, l.watchReviewAlertBody);
      final before = h.platform.checks;
      await tapWatchControl(tester, 'watch-check-alerts');
      expect(h.platform.checks, before + 1);
      expect(h.platform.alertChanges, [true]);
      h.wire.state['alertDelayed'] = true;
      await h.wire.update();
      await pumpWatchView(tester);
      expect(find.text(l.watchRelayAlertDelayed), findsOneWidget);
      expect(h.controller.link.online, isTrue);
      h.wire.state.remove('alertDelayed');
      await h.wire.update();
      await pumpWatchView(tester);
      expect(find.text(l.watchRelayAlertDelayed), findsNothing);
      expect(h.platform.prompts, 0);
      await h.platform.handler!(const MethodCall('open'));
      await pumpWatchView(tester);
      expect(h.wire.actions, isEmpty);
      await tapWatchControl(tester, 'watch-alerts');
      expect(h.platform.notifications, isFalse);
      h.platform.denied = true;
      await tapWatchControl(tester, 'watch-alerts');
      expect(find.byKey(const ValueKey('watch-alerts')), findsNothing);
      await tapWatchControl(tester, 'watch-notification-settings');
      expect(h.platform.settingsOpened, 1);
      expect(h.platform.notifications, isFalse);
      expect(h.wire.actions, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });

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
        final command = tester.getRect(
          find.byKey(const ValueKey('watch-exact-command')),
        );
        final allow = tester.getRect(find.byKey(const ValueKey('watch-allow')));
        final deny = tester.getRect(find.byKey(const ValueKey('watch-deny')));
        expect(allow.right, closeTo(command.right, 1));
        if (deny.bottom <= allow.top) {
          expect(deny.right, closeTo(allow.right, 1));
        } else {
          expect(deny.right, lessThan(allow.left));
        }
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
    expect(h.controller.link.readState()['error'], 'ledger');
    expect(h.controller.link.readState().containsKey('log'), isFalse);
    store.locked = false;
    await tapWatchControl(tester, 'watch-retry-ledger');
    expect(h.controller.canConfigure, isTrue);
    expect(h.controller.link.readState()['log'], isEmpty);
    expect(h.controller.link.readState()['error'], isNull);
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
    final explanation = find.text(tester.element(toggle).l10n.watchManualHint);
    expect(explanation, findsNothing);
    await tester.tap(toggle);
    await pumpWatchView(tester);
    expect(tester.widget<SerlinkSwitch>(toggle).value, isTrue);
    expect(explanation, findsOneWidget);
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
