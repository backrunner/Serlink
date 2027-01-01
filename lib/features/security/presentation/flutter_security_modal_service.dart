import 'dart:async';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../mcp/application/mcp_approval_notifications.dart';
import '../../mcp/application/mcp_request_context.dart';

import '../../../design_system/design_system.dart';
import '../../../l10n/l10n.dart';
import '../../snippets/presentation/shell_code_controller.dart';
import '../../ssh/application/ssh_session_service.dart';
import '../../sync/domain/webdav_tls_certificate_details.dart';
import '../application/security_modal_service.dart';

final _notificationControls = RegExp(
  r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]',
);

const double _securityDialogHorizontalPadding = 24;
const double _hostKeyDialogMaxWidth = 520;
const double _hostKeyDialogContentWidth =
    _hostKeyDialogMaxWidth - (_securityDialogHorizontalPadding * 2);
const double _certificateDialogMaxWidth = 608;
const double _certificateDialogContentWidth =
    _certificateDialogMaxWidth - (_securityDialogHorizontalPadding * 2);

class FlutterSecurityModalService
    implements SecurityModalService, AgentOperationApproval {
  FlutterSecurityModalService({
    required GlobalKey<NavigatorState> key,
    this.notifications = const McpApprovalNotifications(),
    this.approvalTimeout = const Duration(seconds: 60),
    this.commandApprovalTimeout,
    this.mirrorCommand,
    // Public named parameters cannot initialize a private field directly.
    // ignore: prefer_initializing_formals
  }) : _key = key;

  final GlobalKey<NavigatorState> _key;
  final McpApprovalNotifications notifications;
  final Duration approvalTimeout;
  final CommandReviewMirror? mirrorCommand;
  final Future<Duration> Function()? commandApprovalTimeout;
  Future<void> _approvalQueue = Future<void>.value();

  @override
  Future<HostKeyDecision> confirmHostKey(HostKeyPrompt prompt) async {
    final context = _key.currentContext;
    if (context == null) {
      return HostKeyDecision.cancel;
    }
    final decision = await showSerlinkDialog<HostKeyDecision>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _HostKeyDialog(prompt: prompt),
    );
    return decision ?? HostKeyDecision.cancel;
  }

  @override
  Future<CertificateTrustDecision> confirmWebDavCertificate(
    WebDavTlsCertificateDetails certificate,
  ) async {
    final context = _key.currentContext;
    if (context == null) {
      return CertificateTrustDecision.cancel;
    }
    final decision = await showSerlinkDialog<CertificateTrustDecision>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _WebDavCertificateDialog(certificate: certificate),
    );
    return decision ?? CertificateTrustDecision.cancel;
  }

  @override
  Future<DestructiveDecision> confirmDestructiveAction(String title) async {
    final context = _key.currentContext;
    if (context == null) {
      return DestructiveDecision.cancel;
    }
    final decision = await showSerlinkDialog<DestructiveDecision>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _DestructiveActionDialog(title: title),
    );
    return decision ?? DestructiveDecision.cancel;
  }

  @override
  Future<ExportDecision> confirmExport(ExportPreview preview) async {
    final context = _key.currentContext;
    if (context == null) {
      return ExportDecision.cancel;
    }
    final decision = await showSerlinkDialog<ExportDecision>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _ExportDialog(preview: preview),
    );
    return decision ?? ExportDecision.cancel;
  }

  @override
  Future<bool> confirmMultilinePaste(String preview) async {
    final context = _key.currentContext;
    if (context == null) {
      return false;
    }
    final decision = await showSerlinkDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _MultilinePasteDialog(preview: preview),
    );
    return decision ?? false;
  }

  @override
  Future<AgentAccessDecision> confirmAgentAccess(
    AgentAccessPrompt prompt,
  ) async {
    final context = _key.currentContext;
    if (context == null || !context.mounted) {
      throw const McpApprovalException('approval_unavailable');
    }
    final l10n = context.l10n;
    return _confirmAgent(
      context: context,
      timeoutReason: 'client_access',
      builder: (context) => _AgentAccessDialog(prompt: prompt),
      denied: AgentAccessDecision.deny,
      allowed: AgentAccessDecision.allow,
      title: prompt.rememberClient
          ? l10n.securityAgentClientAccessTitle
          : prompt.discoveryStrict != null
          ? l10n.securityAgentDiscoveryTitle
          : l10n.securityAgentAccessTitle,
      body: _agentAccessDisclosure(l10n, prompt).join('\n\n'),
      // Data-sharing scopes need the complete disclosure in the app. Alerts
      // still offer Deny / View details; short command approvals remain direct.
      directApproval: false,
    );
  }

  @override
  Future<AgentCommandDecision> confirmAgentCommand(
    AgentCommandPrompt prompt,
  ) async {
    final timeout = await commandApprovalTimeout?.call() ?? approvalTimeout;
    final context = _key.currentContext;
    if (context == null || !context.mounted) {
      throw const McpApprovalException('approval_unavailable');
    }
    final l10n = context.l10n;
    final disconnectRisk = prompt.hasDisconnectRisk;
    final direct =
        !disconnectRisk &&
        prompt.command.length <= 80 &&
        !_notificationControls.hasMatch(
          '${prompt.command}${prompt.clientName}${prompt.hostDisplayName}',
        ) &&
        prompt.clientName.length + prompt.hostDisplayName.length < 60;
    final safeClient = prompt.clientName.replaceAll(_notificationControls, ' ');
    final safeHost = prompt.hostDisplayName.replaceAll(
      _notificationControls,
      ' ',
    );
    final summary = direct ? prompt.command : l10n.mcpApprovalReviewDetails;
    return _confirmAgent(
      context: context,
      timeoutReason: 'command_approval',
      command: prompt,
      builder: (context) => _AgentCommandDialog(prompt: prompt),
      denied: AgentCommandDecision.deny,
      allowed: AgentCommandDecision.allowOnce,
      title: l10n.securityAgentCommandTitle,
      body: disconnectRisk
          ? '${l10n.securityAgentCommandBody(safeClient, safeHost)}\n'
                '${l10n.securityAgentCommandDisconnectWarningTitle}\n$summary'
          : '${l10n.securityAgentCommandBody(safeClient, safeHost)}\n$summary',
      directApproval: direct,
      timeout: timeout,
    );
  }

  @override
  Future<AgentAccessDecision> confirmOperation({
    required String clientName,
    required AgentOperation action,
    required String details,
  }) async {
    final context = _key.currentContext;
    if (context == null || !context.mounted) {
      throw const McpApprovalException('approval_unavailable');
    }
    final l10n = context.l10n;
    final title = switch (action) {
      AgentOperation.batch => l10n.agentOpBatch,
      AgentOperation.snippetList => l10n.agentOpSnippetList,
      AgentOperation.snippetRead => l10n.agentOpSnippetRead,
      AgentOperation.snippetCreate => l10n.agentOpSnippetCreate,
      AgentOperation.snippetUpdate => l10n.agentOpSnippetUpdate,
      AgentOperation.snippetDelete => l10n.agentOpSnippetDelete,
      AgentOperation.fileRead => l10n.agentOpFileRead,
      AgentOperation.fileWrite => l10n.agentOpFileWrite,
      AgentOperation.fileMkdir => l10n.agentOpFileMkdir,
      AgentOperation.fileRename => l10n.agentOpFileRename,
      AgentOperation.fileChmod => l10n.agentOpFileChmod,
      AgentOperation.fileDelete => l10n.agentOpFileDelete,
      AgentOperation.fileRmdir => l10n.agentOpFileRmdir,
      AgentOperation.forward => l10n.agentOpForward,
      AgentOperation.reconnect => l10n.agentOpReconnect,
    };
    return _confirmAgent(
      context: context,
      timeoutReason: 'operation_approval',
      title: title,
      body: l10n.agentOpReview,
      directApproval: false,
      denied: AgentAccessDecision.deny,
      allowed: AgentAccessDecision.allow,
      builder: (context) => SerlinkDialog(
        maxWidth: _hostKeyDialogMaxWidth,
        title: Text(title),
        content: SerlinkScrollView(
          child: SizedBox(
            width: _hostKeyDialogContentWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(clientName.replaceAll(_notificationControls, ' ')),
                const SizedBox(height: 12),
                SelectableText(details, textDirection: TextDirection.ltr),
              ],
            ),
          ),
        ),
        actions: [
          SerlinkTextButton(
            onPressed: () =>
                Navigator.of(context).pop(AgentAccessDecision.deny),
            child: Text(l10n.denyAction),
          ),
          SerlinkFilledButton(
            onPressed: () =>
                Navigator.of(context).pop(AgentAccessDecision.allow),
            child: Text(l10n.allowAction),
          ),
        ],
      ),
    );
  }

  @override
  Future<AgentAccessDecision> confirmAgentUpload(
    AgentUploadPrompt prompt,
  ) async {
    final context = _key.currentContext;
    if (context == null || !context.mounted) {
      throw const McpApprovalException('approval_unavailable');
    }
    final l10n = context.l10n;
    return _confirmAgent(
      context: context,
      timeoutReason: 'upload_approval',
      builder: (context) => _AgentUploadDialog(prompt: prompt),
      denied: AgentAccessDecision.deny,
      allowed: AgentAccessDecision.allow,
      title: l10n.securityAgentUploadTitle,
      body: l10n.securityAgentUploadBody(
        prompt.clientName,
        prompt.hostDisplayName,
      ),
      directApproval: false,
    );
  }

  Future<T> _confirmAgent<T extends Object>({
    required BuildContext context,
    required String timeoutReason,
    required WidgetBuilder builder,
    required T denied,
    required T allowed,
    required String title,
    required String body,
    required bool directApproval,
    Duration? timeout,
    AgentCommandPrompt? command,
  }) async {
    RemoteCommandReview? review;
    var closure = ReviewClosure.cancelled;
    var answeredOnPhone = false;
    final waitingTimeout = timeout ?? approvalTimeout;
    final request = McpRequestContext.current;
    request?.checkActive();
    final result = Completer<T>();
    final id = const Uuid().v4();
    FDialogRoute<T>? route;
    void fail(String code, {String? reason}) {
      if (!result.isCompleted) {
        result.completeError(McpApprovalException(code, reason: reason));
      }
    }

    final watch = Stopwatch()..start();
    final timer = Timer(waitingTimeout, () {
      if (result.isCompleted) return;
      try {
        request?.checkActive();
        fail('approval_timeout', reason: timeoutReason);
      } on Object catch (error, stack) {
        result.completeError(error, stack);
      }
    });
    unawaited(request?.cancelled.then((_) => fail('request_cancelled')));
    final validityTimer = request == null
        ? null
        : Timer.periodic(const Duration(milliseconds: 200), (_) {
            if (result.isCompleted) return;
            try {
              request.checkActive();
            } on Object catch (error, stack) {
              result.completeError(error, stack);
            }
          });
    request?.onWaiting?.call();
    // One active approval at a time: notification details always point to the
    // matching dialog. Queued requests share the same bounded waiting period.
    final previous = _approvalQueue;
    _approvalQueue = previous.then(
      (_) => result.future.then<void>((_) {}, onError: (Object _) {}),
    );
    unawaited(
      previous
          .then((_) async {
            if (result.isCompleted) return;
            if (!context.mounted) {
              fail('request_cancelled');
              return;
            }
            final navigator = Navigator.of(context);
            if (!navigator.mounted) {
              fail('request_cancelled');
              return;
            }
            final l10n = context.l10n;
            route = FDialogRoute<T>(
              style: context.theme.dialogRouteStyle,
              capturedThemes: InheritedTheme.capture(
                from: context,
                to: navigator.context,
              ),
              capturedFTheme: FTheme.capture(
                from: context,
                to: navigator.context,
              ),
              barrierDismissible: false,
              barrierLabel: l10n.denyAction,
              useSafeArea: false,
              builder: (context, animation) => builder(context),
            );
            unawaited(
              navigator.push(route!).then((value) {
                if (!result.isCompleted) result.complete(value ?? denied);
              }),
            );
            if (command != null && request != null) {
              request.checkActive();
              final remaining = waitingTimeout - watch.elapsed;
              if (remaining > Duration.zero) {
                review = mirrorCommand?.call(command, remaining);
                unawaited(
                  review?.answer.then((allow) {
                    if (!result.isCompleted) {
                      answeredOnPhone = true;
                      result.complete(allow ? allowed : denied);
                    }
                  }),
                );
              }
            }
            final action = await notifications.show({
              'id': id,
              'title': title,
              'body': review == null ? body : l10n.mcpApprovalReviewDetails,
              'allow': l10n.allowAction,
              'deny': l10n.denyAction,
              'details': l10n.mcpApprovalDetailsAction,
              'directApproval': directApproval && review == null,
              'timeoutMs': (waitingTimeout - watch.elapsed).inMilliseconds
                  .clamp(1, waitingTimeout.inMilliseconds),
            });
            if (result.isCompleted) return;
            if (action == 'allow' && directApproval && review == null) {
              result.complete(allowed);
            }
            if (action == 'deny') result.complete(denied);
            // Details opens the app; unsupported/denied notifications leave the
            // dialog usable until its existing deadline.
          })
          .catchError((Object error, StackTrace stack) {
            if (!result.isCompleted) result.completeError(error, stack);
          }),
    );
    try {
      final value = await result.future;
      request?.checkActive();
      if (watch.elapsed >= waitingTimeout) {
        throw McpApprovalException('approval_timeout', reason: timeoutReason);
      }
      // Report the local disposition only after the request and its deadline
      // have been rechecked. A previously answered mirror ignores this close.
      if (review != null && !answeredOnPhone) {
        closure = value == denied
            ? ReviewClosure.deniedOnMac
            : ReviewClosure.approvedOnMac;
      }
      return value;
    } on McpApprovalException catch (error) {
      if (error.code == 'approval_timeout') closure = ReviewClosure.timedOut;
      rethrow;
    } finally {
      timer.cancel();
      validityTimer?.cancel();
      review?.withdraw(reason: closure);
      request?.onApprovalFinished?.call();
      final activeRoute = route;
      if (activeRoute != null && activeRoute.isActive) {
        activeRoute.navigator?.removeRoute(activeRoute);
      }
      unawaited(notifications.dismiss(id));
    }
  }
}

class _WebDavCertificateDialog extends StatelessWidget {
  const _WebDavCertificateDialog({required this.certificate});

  final WebDavTlsCertificateDetails certificate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final changed =
        certificate.expectedFingerprint != null &&
        certificate.expectedFingerprint != certificate.fingerprint;
    return SerlinkDialog(
      maxWidth: _certificateDialogMaxWidth,
      title: Text(
        changed
            ? l10n.securityWebDavCertificateChangedTitle
            : l10n.securityTrustWebDavCertificateTitle,
      ),
      content: SerlinkScrollView(
        child: SizedBox(
          width: _certificateDialogContentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(certificate.endpoint.toString()),
              const SizedBox(height: 12),
              Text(l10n.securityAlgorithmLabel(certificate.algorithm)),
              const SizedBox(height: 8),
              SelectableText(certificate.fingerprint),
              if (certificate.expectedFingerprint != null) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.securityPreviousLabel(certificate.expectedFingerprint!),
                ),
              ],
              const SizedBox(height: 12),
              Text(l10n.securitySubjectLabel(certificate.subject)),
              const SizedBox(height: 8),
              Text(l10n.securityIssuerLabel(certificate.issuer)),
              const SizedBox(height: 8),
              Text(
                l10n.securityValidRangeLabel(
                  _shortUtc(certificate.validFrom),
                  _shortUtc(certificate.validUntil),
                ),
              ),
              if (certificate.requiresClockReview) ...[
                const SizedBox(height: 12),
                SerlinkAlert.warning(
                  message: l10n.securityCertificateClockWarning,
                  compact: true,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () =>
              Navigator.of(context).pop(CertificateTrustDecision.cancel),
          child: Text(l10n.cancelAction),
        ),
        SerlinkFilledButton(
          onPressed: () =>
              Navigator.of(context).pop(CertificateTrustDecision.trustAndSave),
          child: Text(l10n.securityTrustAndSaveAction),
        ),
      ],
    );
  }
}

class _HostKeyDialog extends StatelessWidget {
  const _HostKeyDialog({required this.prompt});

  final HostKeyPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final changed = prompt.previousFingerprint != null;
    return SerlinkDialog(
      maxWidth: _hostKeyDialogMaxWidth,
      title: Text(
        changed
            ? l10n.securityHostKeyChangedTitle
            : l10n.securityConfirmFingerprintTitle,
      ),
      content: SerlinkScrollView(
        child: SizedBox(
          width: _hostKeyDialogContentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${prompt.hostname}:${prompt.port}'),
              const SizedBox(height: 12),
              Text(l10n.securityAlgorithmLabel(prompt.algorithm)),
              const SizedBox(height: 8),
              SelectableText(prompt.fingerprint),
              if (prompt.previousFingerprint != null) ...[
                const SizedBox(height: 12),
                Text(l10n.securityPreviousLabel(prompt.previousFingerprint!)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(HostKeyDecision.cancel),
          child: Text(l10n.cancelAction),
        ),
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(HostKeyDecision.trustOnce),
          child: Text(l10n.securityTrustOnceAction),
        ),
        SerlinkFilledButton(
          onPressed: () =>
              Navigator.of(context).pop(HostKeyDecision.trustAndSave),
          child: Text(l10n.securityTrustAndSaveAction),
        ),
      ],
    );
  }
}

String _shortUtc(DateTime value) {
  return value.toUtc().toIso8601String().split('.').first;
}

class _ExportDialog extends StatelessWidget {
  const _ExportDialog({required this.preview});

  final ExportPreview preview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SerlinkDialog(
      title: Text(preview.title),
      content: SerlinkScrollView(
        child: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                preview.encrypted
                    ? l10n.securityEncryptedExport
                    : l10n.securityUnencryptedExport,
              ),
              if (preview.sensitiveFields.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.securitySensitiveFields(
                    preview.sensitiveFields.join(', '),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(ExportDecision.cancel),
          child: Text(l10n.cancelAction),
        ),
        SerlinkFilledButton(
          onPressed: () => Navigator.of(context).pop(ExportDecision.confirm),
          child: Text(l10n.settingsExportAction),
        ),
      ],
    );
  }
}

class _DestructiveActionDialog extends StatelessWidget {
  const _DestructiveActionDialog({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SerlinkDialog(
      title: Text(title),
      content: Text(l10n.securityCannotBeUndone),
      actions: [
        SerlinkTextButton(
          onPressed: () =>
              Navigator.of(context).pop(DestructiveDecision.cancel),
          child: Text(l10n.cancelAction),
        ),
        SerlinkFilledButton.danger(
          onPressed: () =>
              Navigator.of(context).pop(DestructiveDecision.confirm),
          child: Text(l10n.confirmAction),
        ),
      ],
    );
  }
}

class _MultilinePasteDialog extends StatelessWidget {
  const _MultilinePasteDialog({required this.preview});

  final String preview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lineCount = preview.split('\n').length;
    final codeController = ShellCodeController(text: preview);
    final code = codeController.buildTextSpan(
      context: context,
      style: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        height: 1.6,
        color: context.tokens.textPrimary,
      ),
      withComposing: false,
    );
    codeController.dispose();
    return SerlinkDialog(
      title: Text(l10n.securityPasteMultipleLinesTitle),
      content: SerlinkScrollView(
        child: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.securityPasteMultipleLinesBody(lineCount)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 240),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: context.tokens.surfaceSunken,
                  borderRadius: SerlinkRadii.control,
                ),
                child: SerlinkScrollView(
                  padding: const EdgeInsets.all(SerlinkSpacing.md),
                  child: SelectableText.rich(
                    code,
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelAction),
        ),
        SerlinkFilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.pasteAction),
        ),
      ],
    );
  }
}

/// Use the same scope and lifetime for the notification and full dialog.
List<String> _agentAccessDisclosure(
  AppLocalizations l10n,
  AgentAccessPrompt prompt,
) {
  final (request, scope) = switch (prompt) {
    AgentAccessPrompt(rememberClient: true) => (
      l10n.securityAgentClientAccessBody(prompt.clientName),
      l10n.securityAgentClientAccessScope,
    ),
    AgentAccessPrompt(discoveryStrict: final strict?) => (
      l10n.securityAgentDiscoveryBody(prompt.clientName),
      strict
          ? l10n.securityAgentDiscoveryStrict
          : l10n.securityAgentDiscoveryFull,
    ),
    AgentAccessPrompt(existingSessionId: != null) => (
      l10n.securityAgentAttachBody(prompt.clientName, prompt.hostDisplayName),
      l10n.securityAgentAttachWarning,
    ),
    _ => (
      l10n.securityAgentAccessBody(prompt.clientName, prompt.hostDisplayName),
      l10n.securityAgentAccessWarning,
    ),
  };
  return [
    request,
    scope,
    prompt.rememberClient
        ? l10n.securityAgentClientAccessRemember
        : l10n.securityAgentTemporaryAccess,
    l10n.securityAgentSharingWarning,
  ];
}

class _AgentAccessDialog extends StatelessWidget {
  const _AgentAccessDialog({required this.prompt});

  final AgentAccessPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SerlinkDialog(
      maxWidth: _hostKeyDialogMaxWidth,
      title: Text(
        prompt.rememberClient
            ? l10n.securityAgentClientAccessTitle
            : prompt.discoveryStrict != null
            ? l10n.securityAgentDiscoveryTitle
            : l10n.securityAgentAccessTitle,
      ),
      content: SerlinkScrollView(
        child: SizedBox(
          width: _hostKeyDialogContentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, paragraph) in _agentAccessDisclosure(
                l10n,
                prompt,
              ).indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
                  child: Text(
                    paragraph,
                    style: index == 0
                        ? TextStyle(
                            fontWeight: FontWeight.w600,
                            color: context.tokens.textPrimary,
                          )
                        : null,
                  ),
                ),
              if (prompt.hostId.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(l10n.securityAgentAccessHostIdLabel(prompt.hostId)),
              ],
              if (prompt.existingSessionId case final id?) ...[
                const SizedBox(height: 8),
                Text(l10n.securityAgentSessionIdLabel(id)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(AgentAccessDecision.deny),
          child: Text(l10n.denyAction),
        ),
        SerlinkFilledButton(
          onPressed: () => Navigator.of(context).pop(AgentAccessDecision.allow),
          child: Text(
            prompt.rememberClient
                ? l10n.securityAgentRememberAction
                : l10n.allowAction,
          ),
        ),
      ],
    );
  }
}

class _AgentUploadDialog extends StatelessWidget {
  const _AgentUploadDialog({required this.prompt});

  final AgentUploadPrompt prompt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SerlinkDialog(
      maxWidth: _hostKeyDialogMaxWidth,
      title: Text(l10n.securityAgentUploadTitle),
      content: SerlinkScrollView(
        child: SizedBox(
          width: _hostKeyDialogContentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.securityAgentUploadBody(
                  prompt.clientName,
                  prompt.hostDisplayName,
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.securityAgentUploadSource),
              SelectableText(
                prompt.localPath,
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 8),
              Text(l10n.securityAgentUploadDestination),
              SelectableText(
                prompt.remotePath,
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 8),
              Text(l10n.securityAgentUploadSize(prompt.sizeBytes)),
              const SizedBox(height: 12),
              if (prompt.directoryFiles case final files?) ...[
                Text(l10n.agentOpTree),
                SelectableText(
                  files.join('\n'),
                  textDirection: TextDirection.ltr,
                ),
              ] else if (prompt.continuation)
                Text(l10n.agentContinueUpload)
              else
                Text(l10n.securityAgentUploadWarning),
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(AgentAccessDecision.deny),
          child: Text(l10n.denyAction),
        ),
        SerlinkFilledButton(
          onPressed: () => Navigator.of(context).pop(AgentAccessDecision.allow),
          child: Text(l10n.uploadAction),
        ),
      ],
    );
  }
}

class _AgentCommandDialog extends StatefulWidget {
  const _AgentCommandDialog({required this.prompt});

  final AgentCommandPrompt prompt;

  @override
  State<_AgentCommandDialog> createState() => _AgentCommandDialogState();
}

class _AgentCommandDialogState extends State<_AgentCommandDialog> {
  static const _pageSize = 16384;
  int _page = 0;
  AgentCommandPrompt get prompt => widget.prompt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    var start = (_page * _pageSize).clamp(0, prompt.command.length);
    var end = (start + _pageSize).clamp(0, prompt.command.length);
    if (start > 0 &&
        start < prompt.command.length &&
        prompt.command.codeUnitAt(start) >= 0xdc00 &&
        prompt.command.codeUnitAt(start) <= 0xdfff) {
      start--;
    }
    if (end > start &&
        end < prompt.command.length &&
        prompt.command.codeUnitAt(end - 1) >= 0xd800 &&
        prompt.command.codeUnitAt(end - 1) <= 0xdbff) {
      end--;
    }
    final codeController = ShellCodeController(
      text: prompt.command.substring(start, end),
    );
    final code = codeController.buildTextSpan(
      context: context,
      style: TextStyle(
        fontFamily: 'JetBrainsMono Nerd Font Mono',
        fontFamilyFallback: const ['Menlo', 'Consolas', 'monospace'],
        fontSize: 13,
        height: 1.6,
        color: context.tokens.textPrimary,
      ),
      withComposing: false,
    );
    codeController.dispose();
    return SerlinkDialog(
      maxWidth: _hostKeyDialogMaxWidth,
      title: Text(l10n.securityAgentCommandTitle),
      content: SerlinkScrollView(
        child: SizedBox(
          width: _hostKeyDialogContentWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.securityAgentCommandBody(
                  prompt.clientName,
                  prompt.hostDisplayName,
                ),
              ),
              if (prompt.isolatedShell) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.securityAgentCommandJobContext(
                    prompt.workingDirectory ?? '~',
                  ),
                ),
              ],
              const SizedBox(height: 8),
              if (prompt.ruleDescription != 'standard_approval')
                Text(
                  l10n.securityAgentCommandRuleLabel(prompt.ruleDescription),
                ),
              if (prompt.hasDisconnectRisk) ...[
                const SizedBox(height: 12),
                SerlinkAlert.warning(
                  key: const ValueKey('agent-command-disconnect-warning'),
                  compact: true,
                  title: l10n.securityAgentCommandDisconnectWarningTitle,
                  message: l10n.securityAgentCommandDisconnectWarningBody,
                ),
              ],
              const SizedBox(height: 12),
              Container(
                key: const ValueKey('agent-command-code-block'),
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 240),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: context.tokens.surfaceSunken,
                  border: Border.all(color: context.tokens.borderSubtle),
                  borderRadius: SerlinkRadii.control,
                ),
                child: SerlinkScrollView(
                  padding: const EdgeInsets.all(SerlinkSpacing.md),
                  child: SelectableText.rich(
                    code,
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ),
              if (prompt.command.length > _pageSize) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SerlinkIconButton(
                      key: const ValueKey('agent-command-previous-page'),
                      onPressed: _page == 0
                          ? null
                          : () => setState(() => _page--),
                      tooltip: MaterialLocalizations.of(context)
                          .previousPageTooltip,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      '${_page + 1} / ${(prompt.command.length / _pageSize).ceil()}',
                    ),
                    SerlinkIconButton(
                      key: const ValueKey('agent-command-next-page'),
                      onPressed:
                          (_page + 1) * _pageSize >= prompt.command.length
                          ? null
                          : () => setState(() => _page++),
                      tooltip: MaterialLocalizations.of(context)
                          .nextPageTooltip,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
              if (prompt.allowSession && !prompt.hasDisconnectRisk) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.securityAgentSessionScope,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.tokens.textSecondary),
                ),
              ],
              if (prompt.taskDirectory != null) ...[
                const SizedBox(height: 12),
                Text(
                  l10n.securityAgentTaskScope(prompt.taskDirectory!),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: context.tokens.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(AgentCommandDecision.deny),
          key: const ValueKey('agent-command-deny'),
          child: Text(l10n.denyAction),
        ),
        if (prompt.allowSession && !prompt.hasDisconnectRisk)
          SerlinkOutlinedButton(
            key: const ValueKey('agent-command-allow-session'),
            onPressed: () =>
                Navigator.of(context).pop(AgentCommandDecision.allowSession),
            child: Text(l10n.securityAgentAllowSessionAction),
          ),
        if (prompt.taskDirectory != null)
          SerlinkOutlinedButton(
            key: const ValueKey('agent-command-allow-task'),
            onPressed: () =>
                Navigator.of(context).pop(AgentCommandDecision.allowTask),
            child: Text(l10n.securityAgentAllowTaskAction),
          ),
        if (prompt.hasDisconnectRisk)
          SerlinkFilledButton.danger(
            key: const ValueKey('agent-command-allow-once'),
            onPressed: () =>
                Navigator.of(context).pop(AgentCommandDecision.allowOnce),
            child: Text(l10n.securityAgentAllowOnceAction),
          )
        else
          SerlinkFilledButton(
            key: const ValueKey('agent-command-allow-once'),
            onPressed: () =>
                Navigator.of(context).pop(AgentCommandDecision.allowOnce),
            child: Text(l10n.securityAgentAllowOnceAction),
          ),
      ],
    );
  }
}
