import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/app/app_theme.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/security/application/security_modal_service.dart';
import 'package:serlink/features/security/presentation/flutter_security_modal_service.dart';
import 'package:serlink/features/ssh/application/ssh_session_service.dart';
import 'package:serlink/features/sync/domain/webdav_tls_certificate_details.dart';
import 'package:serlink/l10n/l10n.dart';
import 'package:serlink/features/mcp/application/mcp_approval_notifications.dart';
import 'package:serlink/features/mcp/application/mcp_request_context.dart';

const double _expectedHostKeyDialogDesktopWidth = 520;

void main() {
  const prompt = AgentAccessPrompt(
    clientName: 'agent',
    hostDisplayName: 'host',
    hostId: 'host-1',
  );

  testWidgets('unavailable approval UI is distinct from a user denial', (
    tester,
  ) async {
    final service = FlutterSecurityModalService(
      key: GlobalKey<NavigatorState>(),
    );
    await expectLater(
      service.confirmAgentAccess(prompt),
      throwsA(
        isA<McpApprovalException>().having(
          (e) => e.code,
          'code',
          'approval_unavailable',
        ),
      ),
    );
  });

  testWidgets(
    'snippet access and directory disclosure require the full dialog',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      final notifications = _Notifications();
      await tester.pumpWidget(_TestApp(navigatorKey: key));
      final modal = FlutterSecurityModalService(
        key: key,
        notifications: notifications,
      );
      final request = modal.confirmOperation(
        clientName: 'test-client',
        action: AgentOperation.snippetRead,
        details: 'echo test',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Share the full snippet with the agent'),
        findsOneWidget,
      );
      expect(find.text('echo test'), findsOneWidget);
      expect(notifications.requests.single['directApproval'], isFalse);
      await tester.tap(find.text('Deny'));
      await tester.pumpAndSettle();
      expect(await request, AgentAccessDecision.deny);
      final upload = modal.confirmAgentUpload(
        const AgentUploadPrompt(
          clientName: 'test-client',
          hostDisplayName: 'host',
          localPath: '/local',
          remotePath: '/remote',
          sizeBytes: 5,
          directoryFiles: ['.hidden', 'report'],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('hidden files'), findsOneWidget);
      expect(find.textContaining('.hidden'), findsOneWidget);
      await tester.tap(find.text('Deny'));
      await tester.pumpAndSettle();
      expect(await upload, AgentAccessDecision.deny);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('upload expiry identifies the pre-transfer approval', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
      approvalTimeout: const Duration(seconds: 2),
    );
    final result = service.confirmAgentUpload(
      const AgentUploadPrompt(
        clientName: 'agent',
        hostDisplayName: 'host',
        localPath: '/tmp/source',
        remotePath: '/tmp/target',
        sizeBytes: 1,
      ),
    );
    final expectation = expectLater(
      result,
      throwsA(
        isA<McpApprovalException>()
            .having((e) => e.code, 'code', 'approval_timeout')
            .having((e) => e.reason, 'reason', 'upload_approval'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await expectation;
    expect(notifications.dismissed, hasLength(1));
  });

  testWidgets('remembered client approval discloses scope and persistence', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
    );
    final result = service.confirmAgentAccess(
      const AgentAccessPrompt(
        clientName: 'agent',
        hostDisplayName: 'Host',
        hostId: 'host',
        rememberClient: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Remember agent access'), findsOneWidget);
    expect(find.textContaining('on all hosts'), findsOneWidget);
    expect(find.textContaining('across app restarts'), findsOneWidget);
    expect(find.textContaining('AI provider'), findsOneWidget);
    expect(find.textContaining('expires when Serlink quits'), findsNothing);
    expect(
      notifications.requests.single['body'],
      contains('across app restarts'),
    );
    expect(
      notifications.requests.single['body'],
      isNot(contains('expires when Serlink quits')),
    );
    expect(notifications.requests.single['directApproval'], false);
    await tester.tap(find.text('Allow and remember'));
    await tester.pumpAndSettle();
    expect(await result, AgentAccessDecision.allow);
  });

  for (final allow in [false, true]) {
    testWidgets(
      'upload discloses both paths and replacement before ${allow ? 'approval' : 'denial'}',
      (tester) async {
        final key = GlobalKey<NavigatorState>();
        final notifications = _Notifications();
        await tester.pumpWidget(_TestApp(navigatorKey: key));
        final service = FlutterSecurityModalService(
          key: key,
          notifications: notifications,
        );
        final result = service.confirmAgentUpload(
          const AgentUploadPrompt(
            clientName: 'agent',
            hostDisplayName: 'host',
            localPath: '/tmp/package.zip',
            remotePath: '/srv/package.zip',
            sizeBytes: 123,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('/tmp/package.zip'), findsOneWidget);
        expect(find.text('/srv/package.zip'), findsOneWidget);
        expect(find.text('Size: 123 bytes'), findsOneWidget);
        expect(
          find.textContaining('replaces any existing file'),
          findsOneWidget,
        );
        expect(notifications.requests.single['directApproval'], false);
        notifications.actions.single.complete('allow');
        await tester.pumpAndSettle();
        expect(find.text('Agent upload request'), findsOneWidget);
        await tester.tap(find.text(allow ? 'Upload' : 'Deny'));
        await tester.pumpAndSettle();
        expect(
          await result,
          allow ? AgentAccessDecision.allow : AgentAccessDecision.deny,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final scope in ['discovery', 'connection']) {
    testWidgets(
      '$scope consent discloses sharing and requires the full dialog',
      (tester) async {
        final key = GlobalKey<NavigatorState>();
        final notifications = _Notifications();
        await tester.pumpWidget(_TestApp(navigatorKey: key));
        final service = FlutterSecurityModalService(
          key: key,
          notifications: notifications,
        );
        final result = service.confirmAgentAccess(
          AgentAccessPrompt(
            clientName: 'agent',
            hostDisplayName: 'host',
            hostId: scope == 'discovery' ? '' : 'host-1',
            discoveryStrict: scope == 'discovery' ? false : null,
            existingSessionId: scope == 'connection' ? 'session-1' : null,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('AI provider'), findsOneWidget);
        expect(
          find.textContaining('expires when Serlink quits'),
          findsOneWidget,
        );
        expect(find.textContaining('across app restarts'), findsNothing);
        expect(notifications.requests.single['directApproval'], false);
        expect(
          find.textContaining(
            scope == 'discovery'
                ? 'Startup commands and stored credentials are excluded'
                : 'existing terminal buffer',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Deny'));
        await tester.pumpAndSettle();
        expect(await result, AgentAccessDecision.deny);
      },
    );
  }

  testWidgets('access approval requires the full disclosure in the app', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
    );
    final result = service.confirmAgentAccess(prompt);
    await tester.pumpAndSettle();
    expect(find.text('Agent access request'), findsOneWidget);
    notifications.actions.single.complete('allow');
    await tester.pumpAndSettle();
    expect(find.text('Agent access request'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(await result, AgentAccessDecision.allow);
    expect(find.text('Agent access request'), findsNothing);
    expect(notifications.dismissed, [notifications.requests.single['id']]);
  });

  testWidgets(
    'command timeout is refreshed per request and keeps active deadlines',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      final notifications = _Notifications();
      var timeout = const Duration(minutes: 2);
      await tester.pumpWidget(_TestApp(navigatorKey: key));
      final service = FlutterSecurityModalService(
        key: key,
        notifications: notifications,
        commandApprovalTimeout: () async => timeout,
      );
      const command = AgentCommandPrompt(
        clientName: 'agent',
        hostDisplayName: 'host',
        command: 'pwd',
        ruleDescription: 'standard_approval',
      );
      final first = service.confirmAgentCommand(command);
      final firstExpectation = expectLater(
        first,
        throwsA(
          isA<McpApprovalException>()
              .having((error) => error.code, 'code', 'approval_timeout')
              .having((error) => error.reason, 'reason', 'command_approval'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        notifications.requests.single['timeoutMs'],
        inInclusiveRange(119000, 120000),
      );
      timeout = const Duration(seconds: 30);
      await tester.pump(const Duration(seconds: 61));
      expect(find.text('Agent command confirmation'), findsOneWidget);
      await tester.pump(const Duration(seconds: 60));
      await tester.pumpAndSettle();
      await firstExpectation;
      notifications.actions.first.complete('allow');
      await tester.pumpAndSettle();
      final second = service.confirmAgentCommand(command);
      final secondExpectation = expectLater(
        second,
        throwsA(
          isA<McpApprovalException>().having(
            (error) => error.code,
            'code',
            'approval_timeout',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        notifications.requests.last['timeoutMs'],
        inInclusiveRange(29000, 30000),
      );
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      await secondExpectation;
      expect(notifications.dismissed, hasLength(2));
      expect(find.text('Agent command confirmation'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('timeout removes approval and ignores a late notification', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
      approvalTimeout: const Duration(seconds: 2),
    );
    final result = service.confirmAgentAccess(prompt);
    final expectation = expectLater(
      result,
      throwsA(
        isA<McpApprovalException>()
            .having((e) => e.code, 'code', 'approval_timeout')
            .having((e) => e.reason, 'reason', 'client_access'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await expectation;
    expect(find.text('Agent access request'), findsNothing);
    expect(notifications.dismissed, hasLength(1));
    notifications.actions.single.complete('allow');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelling a queued request does not unblock a later approval', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
    );
    final first = service.confirmAgentAccess(prompt);
    final scope = McpRequestContext();
    final second = scope.run(() => service.confirmAgentAccess(prompt));
    final expectation = expectLater(
      second,
      throwsA(isA<McpApprovalException>()),
    );
    final third = service.confirmAgentAccess(prompt);
    await tester.pumpAndSettle();
    scope.cancel();
    await tester.pumpAndSettle();
    await expectation;
    expect(notifications.requests, hasLength(1));
    notifications.actions.first.complete('deny');
    await tester.pumpAndSettle();
    expect(await first, AgentAccessDecision.deny);
    expect(notifications.requests, hasLength(2));
    notifications.actions.last.complete('allow');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    expect(await third, AgentAccessDecision.allow);
  });

  testWidgets('request cancellation withdraws a visible approval', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
    );
    final scope = McpRequestContext();
    final result = scope.run(() => service.confirmAgentAccess(prompt));
    final expectation = expectLater(
      result,
      throwsA(
        isA<McpApprovalException>().having(
          (e) => e.code,
          'code',
          'request_cancelled',
        ),
      ),
    );
    await tester.pumpAndSettle();
    scope.cancel();
    await tester.pumpAndSettle();
    await expectation;
    notifications.actions.single.complete('allow');
    await tester.pumpAndSettle();
    expect(find.text('Agent access request'), findsNothing);
    expect(notifications.dismissed, hasLength(1));
  });

  for (final decision in ['phone', 'Allow Once', 'Deny']) {
    testWidgets(
      'one-shot phone review and local dialog resolve once via $decision',
      (tester) async {
        final key = GlobalKey<NavigatorState>();
        final notifications = _Notifications();
        final review = _Mirror();
        String? mirrored;
        Duration? deadline;
        await tester.pumpWidget(_TestApp(navigatorKey: key));
        final service = FlutterSecurityModalService(
          key: key,
          notifications: notifications,
          mirrorCommand: (prompt, remaining) {
            mirrored = prompt.command;
            deadline = remaining;
            return review;
          },
        );
        final result = McpRequestContext().run(
          () => service.confirmAgentCommand(
            const AgentCommandPrompt(
              clientName: 'agent',
              hostDisplayName: 'host',
              command: 'id',
              ruleDescription: 'standard_approval',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(mirrored, 'id');
        expect(deadline, greaterThan(Duration.zero));
        final remoteFirst = decision == 'phone';
        if (remoteFirst) {
          review.decision.complete(true);
        } else {
          await tester.tap(find.text(decision));
        }
        await tester.pumpAndSettle();
        expect(
          await result,
          decision == 'Deny'
              ? AgentCommandDecision.deny
              : AgentCommandDecision.allowOnce,
        );
        expect(review.closure, switch (decision) {
          'phone' => ReviewClosure.cancelled,
          'Allow Once' => ReviewClosure.approvedOnMac,
          _ => ReviewClosure.deniedOnMac,
        });
        if (!remoteFirst) review.decision.complete(true);
        notifications.actions.single.complete('allow');
        await tester.pumpAndSettle();
        expect(find.text('Agent command confirmation'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('long commands cannot be approved from a notification', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
    );
    final result = service.confirmAgentCommand(
      AgentCommandPrompt(
        clientName: 'agent',
        hostDisplayName: 'host',
        command: 'sudo ${'x' * 100}',
        ruleDescription: 'sudo',
      ),
    );
    await tester.pumpAndSettle();
    expect(notifications.requests.single['directApproval'], isFalse);
    notifications.actions.single.complete('allow');
    await tester.pumpAndSettle();
    expect(find.text('Agent command confirmation'), findsOneWidget);
    await tester.tap(find.text('Deny'));
    await tester.pumpAndSettle();
    expect(await result, AgentCommandDecision.deny);
  });

  testWidgets('short commands still allow one execution from notifications', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final notifications = _Notifications();
    await tester.pumpWidget(_TestApp(navigatorKey: key));
    final service = FlutterSecurityModalService(
      key: key,
      notifications: notifications,
    );
    final result = service.confirmAgentCommand(
      const AgentCommandPrompt(
        clientName: 'agent',
        hostDisplayName: 'host',
        command: 'sudo ls',
        ruleDescription: 'sudo',
      ),
    );
    await tester.pumpAndSettle();
    expect(notifications.requests.single['directApproval'], true);
    notifications.actions.single.complete('allow');
    await tester.pumpAndSettle();
    expect(await result, AgentCommandDecision.allowOnce);
    expect(find.text('Agent command confirmation'), findsNothing);
  });

  testWidgets('certificate details scroll on a narrow enlarged viewport', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 600);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));
    final decision = FlutterSecurityModalService(key: navigatorKey)
        .confirmWebDavCertificate(
          WebDavTlsCertificateDetails(
            endpoint: Uri.parse('https://dav.example.test/a/long/sync/path'),
            fingerprint: 'SHA256:${'abcdef0123456789' * 4}',
            expectedFingerprint: 'SHA256:${'0123456789abcdef' * 4}',
            algorithm: 'SHA256',
            subject: 'CN=dav.example.test, O=Example Organization',
            issuer: 'CN=Example Certificate Authority',
            validFrom: DateTime.utc(2026),
            validUntil: DateTime.utc(2027),
            reason: 'untrusted',
          ),
        );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final issuer = find.text('Issuer: CN=Example Certificate Authority');
    await tester.ensureVisible(issuer);
    await tester.pumpAndSettle();
    expect(issuer.hitTestable(), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await expectLater(decision, completion(CertificateTrustDecision.cancel));
  });

  testWidgets('host key confirmation blocks until user chooses a decision', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmHostKey(
      HostKeyPrompt(
        hostId: HostId('host-1'),
        hostname: 'bastion.internal',
        port: 22,
        algorithm: 'ssh-ed25519',
        fingerprint: 'MD5:aa:bb:cc',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Confirm Fingerprint'), findsOneWidget);
    expect(find.text('bastion.internal:22'), findsOneWidget);
    expect(find.text('MD5:aa:bb:cc'), findsOneWidget);

    await tester.tap(find.text('Trust Once'));
    await tester.pumpAndSettle();

    await expectLater(decisionFuture, completion(HostKeyDecision.trustOnce));
  });

  testWidgets('host key dialog uses compact desktop width', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    unawaited(
      service.confirmHostKey(
        HostKeyPrompt(
          hostId: HostId('host-1'),
          hostname: 'bastion.internal',
          port: 22,
          algorithm: 'ssh-ed25519',
          fingerprint: 'MD5:aa:bb:cc',
        ),
      ),
    );
    await tester.pumpAndSettle();

    final dialog = tester.widget<FDialog>(find.byType(FDialog));
    expect(dialog.constraints.maxWidth, _expectedHostKeyDialogDesktopWidth);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  testWidgets('host key changed dialog defaults to cancel', (tester) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmHostKey(
      HostKeyPrompt(
        hostId: HostId('host-1'),
        hostname: 'bastion.internal',
        port: 22,
        algorithm: 'ssh-ed25519',
        fingerprint: 'MD5:new',
        previousFingerprint: 'MD5:old',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Host Key Changed'), findsOneWidget);
    expect(find.text('Previous: MD5:old'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await expectLater(decisionFuture, completion(HostKeyDecision.cancel));
  });

  testWidgets('multiline paste dialog returns true only after Paste', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmMultilinePaste('ls\npwd');
    await tester.pumpAndSettle();

    expect(find.text('Paste multiple lines?'), findsOneWidget);
    expect(
      find.text('2 lines will be sent to the active terminal.'),
      findsOneWidget,
    );
    expect(find.text('ls\npwd'), findsOneWidget);

    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();

    await expectLater(decisionFuture, completion(isTrue));
  });

  testWidgets('webdav certificate dialog saves trust only after confirmation', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmWebDavCertificate(
      WebDavTlsCertificateDetails(
        endpoint: Uri.parse('https://dav.example.test'),
        fingerprint: 'SHA256:abc',
        algorithm: 'SHA256',
        subject: 'CN=dav.example.test',
        issuer: 'CN=Local CA',
        validFrom: DateTime.utc(2026),
        validUntil: DateTime.utc(2027),
        reason: 'untrusted',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trust WebDAV Certificate?'), findsOneWidget);
    expect(find.text('SHA256:abc'), findsOneWidget);
    expect(find.text('Subject: CN=dav.example.test'), findsOneWidget);

    await tester.tap(find.text('Trust and Save'));
    await tester.pumpAndSettle();

    await expectLater(
      decisionFuture,
      completion(CertificateTrustDecision.trustAndSave),
    );
  });

  testWidgets('export dialog returns confirm when Export is chosen', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmExport(
      const ExportPreview(
        title: 'Export encrypted backup?',
        encrypted: true,
        sensitiveFields: ['vault header', 'encrypted records'],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Export encrypted backup?'), findsOneWidget);
    expect(find.text('Encrypted export'), findsOneWidget);

    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();

    await expectLater(decisionFuture, completion(ExportDecision.confirm));
  });

  testWidgets('agent access dialog allows access only after Allow', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmAgentAccess(
      const AgentAccessPrompt(
        clientName: 'claude-code',
        hostDisplayName: 'Bastion',
        hostId: 'host-1',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Agent access request'), findsOneWidget);
    expect(
      find.textContaining('claude-code wants to open a session on Bastion.'),
      findsOneWidget,
    );
    expect(find.text('Host ID: host-1'), findsOneWidget);

    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();

    await expectLater(decisionFuture, completion(AgentAccessDecision.allow));
  });

  testWidgets('agent access dialog denies access when Deny is chosen', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmAgentAccess(
      const AgentAccessPrompt(
        clientName: 'claude-code',
        hostDisplayName: 'Bastion',
        hostId: 'host-1',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Deny'));
    await tester.pumpAndSettle();

    await expectLater(decisionFuture, completion(AgentAccessDecision.deny));
  });

  testWidgets('agent command dialog shows flagged command and allows once', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmAgentCommand(
      const AgentCommandPrompt(
        clientName: 'claude-code',
        hostDisplayName: 'Bastion',
        command: 'rm -rf /var/tmp/build',
        ruleDescription: 'recursive force delete',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Agent command confirmation'), findsOneWidget);
    expect(
      find.text('claude-code wants to run a command on Bastion.'),
      findsOneWidget,
    );
    expect(find.text('Flagged: recursive force delete'), findsOneWidget);
    expect(find.text('rm -rf /var/tmp/build'), findsOneWidget);

    await tester.tap(find.text('Allow Once'));
    await tester.pumpAndSettle();

    await expectLater(
      decisionFuture,
      completion(AgentCommandDecision.allowOnce),
    );
  });

  testWidgets(
    'session approval discloses connection scope and returns session consent',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_TestApp(navigatorKey: key));
      final service = FlutterSecurityModalService(key: key);
      final result = service.confirmAgentCommand(
        const AgentCommandPrompt(
          clientName: 'codex',
          hostDisplayName: 'Bastion',
          command: 'git status --short',
          ruleDescription: 'standard_approval',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('on this connection until it is released'),
        findsOneWidget,
      );
      expect(find.text('Allow for Session'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('agent-command-allow-session')),
      );
      await tester.pumpAndSettle();
      expect(await result, AgentCommandDecision.allowSession);
    },
  );

  for (final locale in [
    const Locale('en'),
    const Locale('zh'),
    const Locale('ja'),
  ]) {
    testWidgets(
      'project task approval discloses scope on a narrow viewport ($locale)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey<NavigatorState>();
        await tester.pumpWidget(_TestApp(navigatorKey: key, locale: locale));
        final l10n = AppLocalizations.of(key.currentContext!);
        final service = FlutterSecurityModalService(key: key);
        final result = service.confirmAgentCommand(
          const AgentCommandPrompt(
            clientName: 'codex',
            hostDisplayName: 'Bastion',
            command: 'pwd',
            ruleDescription: 'standard_approval',
            isolatedShell: true,
            workingDirectory: '/srv/app',
            taskDirectory: '/srv/app',
          ),
        );
        await tester.pumpAndSettle();
        final disclosure = find.text(l10n.securityAgentTaskScope('/srv/app'));
        expect(disclosure, findsOneWidget);
        final button = find.byKey(const ValueKey('agent-command-allow-task'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(await result, AgentCommandDecision.allowTask);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'long script review pages the full source and discloses its working directory',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(_TestApp(navigatorKey: key));
      final service = FlutterSecurityModalService(key: key);
      final result = service.confirmAgentCommand(
        AgentCommandPrompt(
          clientName: 'codex',
          hostDisplayName: 'Bastion',
          command: '#${'x' * 17000}\necho tail-marker',
          ruleDescription: 'standard_approval',
          allowSession: false,
          isolatedShell: true,
          workingDirectory: '/srv/jobs',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Runs in a separate sh process in /srv/jobs'),
        findsOneWidget,
      );
      SelectableText code() => tester.widget<SelectableText>(
        find.descendant(
          of: find.byKey(const ValueKey('agent-command-code-block')),
          matching: find.byType(SelectableText),
        ),
      );
      expect(code().textSpan!.toPlainText().length, lessThanOrEqualTo(16384));
      expect(code().textSpan!.toPlainText(), isNot(contains('tail-marker')));
      final next = find.byKey(const ValueKey('agent-command-next-page'));
      await tester.ensureVisible(next);
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(code().textSpan!.toPlainText(), contains('tail-marker'));
      await tester.tap(find.byKey(const ValueKey('agent-command-allow-once')));
      await tester.pumpAndSettle();
      expect(await result, AgentCommandDecision.allowOnce);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('mandatory command approval does not offer session bypass', (
    tester,
  ) async {
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_TestApp(navigatorKey: navigatorKey));

    final service = FlutterSecurityModalService(key: navigatorKey);
    final decisionFuture = service.confirmAgentCommand(
      const AgentCommandPrompt(
        clientName: 'claude-code',
        hostDisplayName: 'Bastion',
        command: 'rm -rf /var/tmp/build',
        ruleDescription: 'recursive force delete',
        allowSession: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Allow for Session'), findsNothing);
    expect(
      find.byKey(const ValueKey('agent-command-disconnect-warning')),
      findsNothing,
    );
    await tester.tap(find.text('Allow Once'));
    await tester.pumpAndSettle();

    await expectLater(
      decisionFuture,
      completion(AgentCommandDecision.allowOnce),
    );
  });

  for (final locale in [
    const Locale('en'),
    const Locale('zh'),
    const Locale('ja'),
  ]) {
    testWidgets(
      'disconnect-risk commands warn in dialog and require in-app review ($locale)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final key = GlobalKey<NavigatorState>();
        final notifications = _Notifications();
        await tester.pumpWidget(_TestApp(navigatorKey: key, locale: locale));
        final l10n = AppLocalizations.of(key.currentContext!);
        final service = FlutterSecurityModalService(
          key: key,
          notifications: notifications,
        );
        final decisionFuture = service.confirmAgentCommand(
          const AgentCommandPrompt(
            clientName: 'claude-code',
            hostDisplayName: 'Bastion',
            command: 'systemctl stop sshd',
            ruleDescription: 'remote_access_lockout',
            allowSession: false,
            disconnectRisk: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('agent-command-disconnect-warning')),
          findsOneWidget,
        );
        expect(
          find.text(l10n.securityAgentCommandDisconnectWarningTitle),
          findsOneWidget,
        );
        expect(
          find.text(l10n.securityAgentCommandDisconnectWarningBody),
          findsOneWidget,
        );
        // Short disconnect-risk commands must not silently approve via notification.
        expect(notifications.requests.single['directApproval'], isFalse);
        expect(
          notifications.requests.single['body'] as String,
          contains(l10n.securityAgentCommandDisconnectWarningTitle),
        );
        notifications.actions.single.complete('allow');
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('agent-command-disconnect-warning')),
          findsOneWidget,
        );

        final allowOnce = find.byKey(
          const ValueKey('agent-command-allow-once'),
        );
        await tester.ensureVisible(allowOnce);
        await tester.tap(allowOnce);
        await tester.pumpAndSettle();

        expect(await decisionFuture, AgentCommandDecision.allowOnce);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

class _TestApp extends StatelessWidget {
  const _TestApp({required this.navigatorKey, this.locale});

  final GlobalKey<NavigatorState> navigatorKey;
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: locale,
      navigatorKey: navigatorKey,
      theme: SerlinkTheme.dark(),
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        FLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => FTheme(
        data: SerlinkTheme.foruiDark(),
        platform: FPlatformVariant.macOS,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const Scaffold(body: SizedBox.shrink()),
    );
  }
}

class _Mirror implements RemoteCommandReview {
  final decision = Completer<bool>();
  ReviewClosure? closure;
  @override
  Future<bool> get answer => decision.future;
  @override
  void withdraw({ReviewClosure reason = ReviewClosure.cancelled}) {
    closure = reason;
  }
}

class _Notifications extends McpApprovalNotifications {
  final requests = <Map<String, Object>>[];
  final actions = <Completer<String?>>[];
  final dismissed = <String>[];
  @override
  Future<String?> show(Map<String, Object> request) {
    requests.add(request);
    final action = Completer<String?>();
    actions.add(action);
    return action.future;
  }

  @override
  Future<void> dismiss(String id) async {
    dismissed.add(id);
  }
}
