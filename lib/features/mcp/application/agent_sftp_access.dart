part of 'agent_session_bridge.dart';

/// One decision per file operation, bound to the original session and policy.
/// Status, cancellation and control of already accepted work do not use this.
class _SftpAccess {
  _SftpAccess(this.bridge, this.client, this.session)
    : entry = bridge._requireAuthorizedSession(client, session),
      connection = bridge._requireSftp(client, session),
      vaultGeneration = bridge._requireUnlockedVault().unlockGeneration,
      policy = bridge._ref.read(mcpSftpApprovalProvider),
      request = McpRequestContext.current {
    generation = policy.generation;
    request?.validate = _validate;
  }

  final AgentSessionBridge bridge;
  final String client;
  final SessionId session;
  final _AgentSessionEntry entry;
  final SftpConnection connection;
  final int vaultGeneration;
  final McpSftpApproval policy;
  final McpRequestContext? request;
  late final int generation;
  late final McpSftpApprovalSettings settings;
  int? _modelGeneration;
  CommandDecisionPermit? _permit;

  void _validate() {
    if (bridge._requireUnlockedVault().unlockGeneration != vaultGeneration) {
      throw const McpBridgeException('authorization_required');
    }
    if (!identical(
          bridge._requireSftp(client, session, checkRequest: false),
          connection,
        ) ||
        !identical(bridge._sessions[session], entry)) {
      throw const McpBridgeException('session_not_attached');
    }
    if (policy.generation != generation ||
        (_modelGeneration != null &&
            _modelGeneration != bridge._decisionGuard?.generation)) {
      throw const McpBridgeException('sftp_approval_changed');
    }
  }

  void check() {
    final context = request;
    if (context == null) {
      _validate();
    } else {
      context.checkActive();
    }
  }

  Future<void> approve(
    Map<String, Object> metadata, {
    Future<void> Function()? confirm,
  }) async {
    check();
    try {
      settings = await policy.read();
      check();
      switch (settings.mode) {
        case McpSftpApprovalMode.standard:
          await confirm?.call();
        case McpSftpApprovalMode.bypass:
          break;
        case McpSftpApprovalMode.model:
          final guard = bridge._decisionGuard;
          if (guard == null) {
            throw const McpBridgeException('sftp_model_unavailable');
          }
          _modelGeneration = guard.generation;
          _permit = await guard.checkSftp(
            operation: metadata,
            consent: settings.modelConsent!,
            validate: check,
          );
      }
      check();
    } on CommandDecisionException catch (error) {
      throw McpBridgeException(error.code);
    }
  }

  /// Re-read persisted revisions after prompts, model calls or local staging.
  /// Call check() synchronously at dispatch too, to catch concurrent saves.
  Future<void> revalidate() async {
    check();
    try {
      if (_permit case final permit?) {
        await bridge._decisionGuard!.validate(permit);
      }
      if ((await policy.read()).revision != settings.revision) {
        throw const McpBridgeException('sftp_approval_changed');
      }
    } on CommandDecisionException catch (error) {
      throw McpBridgeException(switch (error.code) {
        'command_guard_changed' => 'sftp_approval_changed',
        'command_guard_unavailable' => 'sftp_model_unavailable',
        _ => error.code,
      });
    }
  }
}
