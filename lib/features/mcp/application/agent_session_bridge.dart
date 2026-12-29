import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/dart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../app/app_dependencies.dart';
import '../../../core/ids/entity_id.dart';
import '../../../core/logging/offline_diagnostic_logger.dart';
import '../../../core/security/local_file_security.dart';
import '../../hosts/application/host_store.dart';
import '../../hosts/domain/host.dart';
import '../../security/application/security_modal_service.dart';
import '../../sftp/application/sftp_connection.dart';
import '../../sftp/domain/sftp_entry.dart';
import '../../snippets/application/snippet_write_service.dart';
import '../../snippets/domain/snippet.dart';
import '../../ssh/application/ssh_session_service.dart';
import '../../transfers/application/transfer_queue_controller.dart';
import '../../transfers/domain/transfer_task.dart';
import '../../vault/application/vault_service.dart';
import '../../workspace/application/workspace_tab_controller.dart';
import '../../workspace/domain/workspace_tab.dart';
import '../data/command_output_store.dart';
import '../data/command_risk_policy.dart';
import '../data/mcp_activity_store.dart';
import '../data/system_credential_policy.dart';
import '../domain/agent_grant.dart';
import '../domain/agent_session.dart';
import '../domain/command_risk.dart';
import '../domain/command_task_scope.dart';
import '../domain/mcp_tool_error.dart';
import 'command_decision_guard.dart';
import 'mcp_authorization_service.dart';
import 'mcp_command_approval.dart';
import 'mcp_command_job.dart';
import 'mcp_download_storage.dart';
import 'mcp_host_visibility.dart';
import 'mcp_request_context.dart';

part 'agent_transfers.dart';
part 'agent_operations.dart';
part 'agent_snippets.dart';
part 'agent_batches.dart';
part 'agent_history.dart';

/// Error thrown by [AgentSessionBridge] with a machine-readable [code] such
/// as `vault_locked` or `authorization_denied`. Only allowlisted reasons
/// from [mcpToolError] are returned to clients.
class McpBridgeException implements Exception {
  const McpBridgeException(this.code, [this.detail]);

  final String code;
  final String? detail;

  @override
  String toString() => detail == null ? code : '$code: $detail';
}

class _AgentSessionEntry {
  _AgentSessionEntry({
    required this.handle,
    required this.tabId,
    required this.hostDisplayName,
  });

  AgentSessionHandle handle;
  final WorkspaceTabId tabId;
  final String hostDisplayName;

  Future<void> inputQueue = Future<void>.value();
  bool hasUnsubmittedInput = false;
  int inputGeneration = 0;
  bool ordinaryCommandsAllowed = false;
  ({int local, int remote})? forward;
  bool forwardPending = false;
  CommandTaskScope? taskScope;
  ({bool isolatedShell, String? cwd})? taskScopeContext;
  ({
    String approvalRevision,
    String? modelRevision,
    int vaultGeneration,
    int approvalGeneration,
    int? modelGeneration,
  })?
  commandScopeContext;
}

class _CommandPermit {
  const _CommandPermit(
    this.approval,
    this.model,
    this.vaultGeneration,
    this.approvalGeneration,
    this.modelGeneration,
  );

  final McpCommandApprovalSettings approval;
  final CommandDecisionPermit? model;
  final int vaultGeneration;
  final int approvalGeneration;
  final int? modelGeneration;
}

/// Coordinates MCP agent requests with app-owned SSH terminal sessions:
/// vault checks, per-host grants, opening workspace tabs, and running
/// commands through the live terminal.
///
/// The bridge reads app state through [ref] (workspace tab controller,
/// runtime registry, vault session, host store) so it always acts on the same
/// instances the UI uses. Grant bookkeeping lives in
/// [McpAuthorizationService]; the bridge only queries it and delegates
/// revocation to it.
class AgentSessionBridge {
  AgentSessionBridge({
    required Ref ref,
    required McpAuthorizationService authorization,
    required CommandRiskPolicy riskPolicy,
    required McpCommandApproval commandApproval,
    required SecurityModalService securityModalService,
    CommandDecisionGuard? decisionGuard,
    this.hostAvailable,
    this.attachTimeout = const Duration(minutes: 2),
    this.attachPollInterval = const Duration(milliseconds: 200),
    this.settleQuietPeriod = const Duration(milliseconds: 400),
    this.settlePollInterval = const Duration(milliseconds: 150),
    this.execOutputLines = 100,
    DateTime Function()? now,
    Future<Directory> Function()? downloadDirectory,
    // Named parameters cannot be initializing formals for private fields.
    // ignore: prefer_initializing_formals
  }) : _ref = ref,
       // ignore: prefer_initializing_formals
       _authorization = authorization,
       // ignore: prefer_initializing_formals
       _riskPolicy = riskPolicy,
       // ignore: prefer_initializing_formals
       _commandApproval = commandApproval,
       // ignore: prefer_initializing_formals
       _securityModalService = securityModalService,
       // Named parameters cannot initialize private fields directly.
       // ignore: prefer_initializing_formals
       _decisionGuard = decisionGuard,
       _now = now ?? DateTime.now,
       _downloadDirectory =
           downloadDirectory ??
           (() => mcpDownloadDirectory(ref.read(platformCapabilitiesProvider)));

  bool _observingOutputLifecycle = false;
  void _observeOutputLifecycle() {
    if (_observingOutputLifecycle) return;
    _observingOutputLifecycle = true;
    _ref.listen(vaultSessionControllerProvider, (previous, next) {
      final value = next.value;
      if (value == null ||
          value.vaultState != VaultState.unlocked ||
          previous?.value?.unlockGeneration != value.unlockGeneration) {
        cancelAllCommandJobs();
      }
    });
    _grantChanges = _authorization.watchGrants.listen((_) {
      _batchRuns.removeWhere((_, run) {
        if (_authorization.isValid(run.grant)) return false;
        run.cancel();
        return true;
      });
      for (final entry in _sessions.values) {
        if (!_authorization.grants.any(
          (grant) => grant.grantId == entry.handle.grantId,
        )) {
          _discardCommandJobs(entry.handle.sessionId);
          unawaited(_cancelTransfers(entry.handle.sessionId));
          _releaseForward(entry);
        }
      }
    });
  }

  final Ref _ref;
  final McpAuthorizationService _authorization;
  final CommandRiskPolicy _riskPolicy;
  final McpCommandApproval _commandApproval;
  final SecurityModalService _securityModalService;
  final CommandDecisionGuard? _decisionGuard;
  final DateTime Function() _now;
  final Future<Directory> Function() _downloadDirectory;
  final Map<TransferTaskId, SessionId> _transfers = {};
  final _retried = <TransferTaskId>{};
  final _batchRuns = <String, _BatchRun>{};
  Future<void> _snippetQueue = Future<void>.value();
  final _commandJobs = <String, McpCommandJob>{};
  final _terminalCaptures = <SessionId, CommandOutputStore>{};
  final _captureStarts = <SessionId, Future<CommandOutputStore>>{};
  final _captureErrors = <SessionId>{};
  final _captureChanges = <SessionId, Completer<void>>{};
  StreamSubscription<Object?>? _grantChanges;
  StreamSubscription<Object?>? _terminalInputs;
  int _pendingCommandJobs = 0;
  int _outputEpoch = 0;
  void Function()? _removeOutputObserver;
  bool _disposed = false;

  /// How long [openSession] waits for the SSH channel to attach.
  final Duration attachTimeout;
  final Duration attachPollInterval;

  /// [exec] polls the screen every [settlePollInterval] and considers the
  /// command finished once the last screen lines stayed unchanged for
  /// [settleQuietPeriod]. This is a heuristic: interactive programs and very
  /// chatty commands may settle late or early, so [exec] returns the last
  /// [execOutputLines] screen lines rather than a strict command-output diff.
  final Duration settleQuietPeriod;
  final Duration settlePollInterval;
  final int execOutputLines;

  final Map<SessionId, _AgentSessionEntry> _sessions = {};

  // A takeover invalidates existing sessions, queued opens and in-flight
  // authorizations, even when the user resumes before an await completes.
  final Future<bool> Function(HostId)? hostAvailable;
  final _pausedHosts = <HostId>{};
  final _lastPause = <HostId, int>{};
  int _pauseRevision = 0;

  void _checkHostAvailable(HostId host, int revision) {
    if (_pausedHosts.contains(host) || (_lastPause[host] ?? 0) > revision) {
      throw const McpBridgeException('authorization_required');
    }
  }

  void pauseHost(HostId host) {
    _lastPause[host] = ++_pauseRevision;
    _pausedHosts.add(host);
    for (final run in _batchRuns.values.toList()) {
      if (run.targets.any((target) => target.host == host)) run.cancel();
    }
    for (final entry in _sessions.values.toList()) {
      if (entry.handle.hostId == host) {
        unawaited(
          closeSession(
            entry.handle.sessionId,
            keepConnection: true,
          ).catchError((Object _) {}),
        );
      }
    }
  }

  void resumeHost(HostId host) => _pausedHosts.remove(host);
  final StreamController<List<AgentSessionHandle>> _sessionsChanged =
      StreamController<List<AgentSessionHandle>>.broadcast();

  List<AgentSessionHandle> get sessions =>
      List.unmodifiable(_sessions.values.map((entry) => entry.handle));

  /// Emits the current session list on every open/close/state change. New
  /// listeners only see later mutations; read [sessions] for the initial
  /// snapshot.
  Stream<List<AgentSessionHandle>> get watchSessions => _sessionsChanged.stream;

  void _emitSessions() {
    _sessionsChanged.add(sessions);
  }

  List<AgentSessionHandle> sessionsFor(String clientName) {
    _requireUnlockedVault();
    return List.unmodifiable(
      _sessions.values
          .where(
            (entry) =>
                entry.handle.clientName == clientName &&
                _authorization
                        .findValidGrant(
                          clientName: clientName,
                          hostId: entry.handle.hostId,
                          now: _now(),
                          sessionId: entry.handle.borrowed
                              ? entry.handle.sessionId
                              : null,
                        )
                        ?.grantId ==
                    entry.handle.grantId,
          )
          .map((entry) => entry.handle),
    );
  }

  Future<List<HostSummary>> listHosts() {
    final vault = _requireUnlockedVault();
    return _ref.read(hostSummariesProvider(vault.unlockGeneration).future);
  }

  Future<List<Map<String, Object?>>> describeHosts({
    required String clientName,
  }) async {
    final generation = _requireUnlockedVault().unlockGeneration;
    final grant = await _ensureDiscovery(clientName);
    final initialStrict = await _ref
        .read(mcpHostVisibilityProvider)
        .readStrict();
    final hosts = await _ref.read(hostRepositoryProvider).list();
    final strict = await _ref.read(mcpHostVisibilityProvider).readStrict();
    if (_requireUnlockedVault().unlockGeneration != generation) {
      throw const McpBridgeException('vault_locked');
    }
    McpRequestContext.current?.checkActive();
    if (initialStrict != strict ||
        !_authorization.isValid(grant) ||
        (!grant.clientWide && grant.discoveryStrict != strict)) {
      throw const McpBridgeException('authorization_required');
    }
    return [
      for (final host in hosts)
        if (grant.permits(host.id))
          {
            ...McpHostVisibility.describe(host, strict: strict),
            if (!strict && grant.allowedHosts != null)
              'jumpHostIds': [
                for (final id in host.jumpHostIds)
                  if (grant.permits(id)) id.value,
              ],
          },
    ];
  }

  Future<AgentGrant> _ensureDiscovery(String clientName) async {
    final generation = _requireUnlockedVault().unlockGeneration;
    void validate() {
      if (_requireUnlockedVault().unlockGeneration != generation) {
        throw const McpBridgeException('vault_locked');
      }
    }

    final request = McpRequestContext.current;
    request?.validate = validate;
    request?.checkActive();
    final strict = await _ref.read(mcpHostVisibilityProvider).readStrict();
    validate();
    request?.checkActive();
    final grant = await _authorization.ensureDiscoveryGrant(
      clientName: clientName,
      strict: strict,
    );
    McpRequestContext.current?.checkActive();
    if (_requireUnlockedVault().unlockGeneration != generation) {
      throw const McpBridgeException('vault_locked');
    }
    if (grant == null) throw const McpBridgeException('authorization_denied');
    if (!_authorization.isValid(grant)) {
      throw const McpBridgeException('authorization_required');
    }
    request?.authorizedGrantId = grant.grantId;
    return grant;
  }

  /// Lists app-owned remote panes, without reading terminal contents or
  /// exposing endpoint/key metadata. Listing never grants control.
  Future<List<Map<String, Object?>>> listConnections(String clientName) async {
    final vault = _requireUnlockedVault();
    final grant = await _ensureDiscovery(clientName);
    final hosts = await listHosts();
    if (_requireUnlockedVault().unlockGeneration != vault.unlockGeneration) {
      throw const McpBridgeException('vault_locked');
    }
    McpRequestContext.current?.checkActive();
    if (!_authorization.isValid(grant)) {
      throw const McpBridgeException('authorization_required');
    }
    final names = {for (final host in hosts) host.id: host.displayName};
    final workspace = _ref.read(workspaceTabControllerProvider);
    _pruneStaleHandles(workspace);
    return [
      for (final tab in workspace.tabs)
        for (final connection in _connectionsIn(tab))
          if (grant.permits(connection.hostId))
            {
              'sessionId': connection.sessionId.value,
              'tabId': tab.id.value,
              'hostId': connection.hostId.value,
              'displayName': names[connection.hostId] ?? 'Unknown host',
              'kind': connection.kind.name,
              'state': connection.state.name,
              'controlledByThisClient':
                  _sessions[connection.sessionId]?.handle.clientName ==
                  clientName,
              'attachable':
                  connection.state == SessionLifecycleState.connected &&
                  !_sessions.containsKey(connection.sessionId),
            },
    ];
  }

  Iterable<
    ({
      SessionId sessionId,
      HostId hostId,
      AgentSessionKind kind,
      SessionLifecycleState state,
    })
  >
  _connectionsIn(WorkspaceTabState tab) sync* {
    final content = tab.content;
    if (content is SftpTabContent) {
      final hostId = tab.hostId;
      if (hostId != null) {
        yield (
          sessionId: content.sessionId,
          hostId: hostId,
          kind: AgentSessionKind.sftp,
          state: tab.lifecycle,
        );
      }
      return;
    }
    final panes = switch (content) {
      TerminalTabContent(:final panes) => panes,
      LocalTerminalTabContent(:final panes) => panes,
      _ => const <TerminalPaneState>[],
    };
    for (final pane in panes) {
      if (pane.endpoint?.isLocal ?? content is LocalTerminalTabContent) {
        continue;
      }
      final hostId = pane.endpoint?.hostId ?? tab.hostId;
      if (hostId == null) continue;
      yield (
        sessionId: pane.sessionId,
        hostId: hostId,
        kind: AgentSessionKind.terminal,
        state: pane.lifecycle,
      );
    }
  }

  /// Borrows an existing connected pane using remembered client consent.
  /// No SSH authentication or new tab is involved.
  Future<AgentSessionHandle> attachSession({
    required String clientName,
    required SessionId sessionId,
  }) async {
    final vault = _requireUnlockedVault();
    final workspace = _ref.read(workspaceTabControllerProvider);
    _pruneStaleHandles(workspace);
    if (_sessions.containsKey(sessionId)) {
      throw const McpBridgeException('session_in_use');
    }
    final matches = [
      for (final tab in workspace.tabs)
        for (final connection in _connectionsIn(tab))
          if (connection.sessionId == sessionId) (tab, connection),
    ];
    if (matches.isEmpty) throw const McpBridgeException('session_not_found');
    final (tab, connection) = matches.single;
    if (connection.state != SessionLifecycleState.connected) {
      throw const McpBridgeException('session_not_attached');
    }
    final revision = _pauseRevision;
    _checkHostAvailable(connection.hostId, revision);
    if (hostAvailable != null && !await hostAvailable!(connection.hostId)) {
      throw const McpBridgeException('authorization_required');
    }
    final hosts = await listHosts();
    final host = hosts
        .where((host) => host.id == connection.hostId)
        .firstOrNull;
    if (host == null) throw const McpBridgeException('host_not_found');
    void validate() {
      _checkHostAvailable(host.id, revision);
      if (_requireUnlockedVault().unlockGeneration != vault.unlockGeneration) {
        throw const McpBridgeException('vault_locked');
      }
    }

    final request = McpRequestContext.current;
    request?.validate = validate;
    request?.checkActive();
    validate();
    final grant = await _authorization.ensureGrant(
      clientName: clientName,
      hostId: host.id,
      hostDisplayName: host.displayName,
      sessionId: sessionId,
    );
    if (grant == null) throw const McpBridgeException('authorization_denied');
    request?.checkActive();
    validate();
    if (_authorization.findValidGrant(
          clientName: clientName,
          hostId: host.id,
          now: _now(),
          sessionId: sessionId,
        ) !=
        grant) {
      throw const McpBridgeException('authorization_required');
    }
    request?.authorizedGrantId = grant.grantId;
    request?.authorizedHostId = host.id.value;
    request?.authorizedSessionId = sessionId.value;
    if (_sessions.containsKey(sessionId)) {
      throw const McpBridgeException('session_in_use');
    }
    final current = _ref
        .read(workspaceTabControllerProvider)
        .tabs
        .where((candidate) => candidate.id == tab.id)
        .firstOrNull;
    if (current == null || !_connectionsIn(current).contains(connection)) {
      throw const McpBridgeException('session_not_attached');
    }
    final registry = _ref.read(workspaceRuntimeRegistryProvider);
    if (connection.kind == AgentSessionKind.terminal
        ? !registry.hasAttachedTerminal(sessionId)
        : registry.sftpFor(sessionId) == null) {
      throw const McpBridgeException('session_not_attached');
    }
    final handle = AgentSessionHandle(
      sessionId: sessionId,
      hostId: host.id,
      grantId: grant.grantId,
      clientName: clientName,
      state: AgentSessionState.connected,
      openedAt: _now(),
      kind: connection.kind,
      borrowed: true,
    );
    _sessions[sessionId] = _AgentSessionEntry(
      handle: handle,
      tabId: tab.id,
      hostDisplayName: host.displayName,
    );
    _emitSessions();
    return handle;
  }

  /// Opens an SSH terminal tab for [hostId] on behalf of [clientName].
  ///
  /// Throws [McpBridgeException] with codes `vault_locked`, `host_not_found`,
  /// `authorization_denied`, `connect_failed`, or `connect_timeout`.
  Future<AgentSessionHandle> openSession({
    required String clientName,
    required HostId hostId,
    AgentSessionKind kind = AgentSessionKind.terminal,
  }) async {
    final revision = _pauseRevision;
    _checkHostAvailable(hostId, revision);
    final vault = _requireUnlockedVault();
    if (hostAvailable != null && !await hostAvailable!(hostId)) {
      throw const McpBridgeException('authorization_required');
    }
    final hosts = await _ref.read(
      hostSummariesProvider(vault.unlockGeneration).future,
    );
    HostSummary? host;
    for (final candidate in hosts) {
      if (candidate.id == hostId) {
        host = candidate;
        break;
      }
    }
    if (host == null) {
      throw const McpBridgeException('host_not_found');
    }
    _checkHostAvailable(hostId, revision);
    final request = McpRequestContext.current;
    request?.validate = () {
      _checkHostAvailable(hostId, revision);
      if (_requireUnlockedVault().unlockGeneration != vault.unlockGeneration) {
        throw const McpBridgeException('vault_locked');
      }
    };
    request?.checkActive();
    final grant = await _authorization.ensureGrant(
      clientName: clientName,
      hostId: hostId,
      hostDisplayName: host.displayName,
    );
    if (grant == null) {
      throw const McpBridgeException('authorization_denied');
    }

    McpRequestContext.current?.checkActive();
    _checkHostAvailable(hostId, revision);
    if (_requireUnlockedVault().unlockGeneration != vault.unlockGeneration) {
      throw const McpBridgeException('vault_locked');
    }
    if (_authorization.findValidGrant(
          clientName: clientName,
          hostId: hostId,
          now: _now(),
        ) !=
        grant) {
      throw const McpBridgeException('authorization_denied');
    }
    request?.authorizedGrantId = grant.grantId;
    request?.authorizedHostId = hostId.value;
    final controller = _ref.read(workspaceTabControllerProvider.notifier);
    final tab = kind == AgentSessionKind.sftp
        ? controller.openSftp(host)
        : await controller.openTerminal(host, reuseFailedTab: false);
    final content = tab?.content;
    final sessionId = switch (content) {
      TerminalTabContent(:final primaryPane)
          when kind == AgentSessionKind.terminal =>
        primaryPane.sessionId,
      SftpTabContent(:final sessionId) when kind == AgentSessionKind.sftp =>
        sessionId,
      _ => null,
    };
    if (tab == null || tab.hostId != hostId || sessionId == null) {
      throw const McpBridgeException(
        'connect_failed',
        'workspace.tab_unavailable',
      );
    }
    final tabId = tab.id;
    final logger = _ref.read(offlineDiagnosticLoggerProvider);
    final details = {'sessionId': sessionId.value, 'hostId': hostId.value};
    void validateConnection() {
      request?.checkActive();
      _checkHostAvailable(hostId, revision);
      if (_requireUnlockedVault().unlockGeneration != vault.unlockGeneration) {
        throw const McpBridgeException('vault_locked');
      }
      if (_authorization.findValidGrant(
            clientName: clientName,
            hostId: hostId,
            now: _now(),
          ) !=
          grant) {
        throw const McpBridgeException('authorization_required');
      }
    }

    try {
      validateConnection();
      await logger.record('mcp.session.open.start', details: details);
      validateConnection();
      request?.onConnecting?.call();
      await _waitForAttach(
        tabId,
        sessionId,
        kind: kind,
        validate: validateConnection,
      );
      validateConnection();
      await logger.record('mcp.session.open.success', details: details);
      // Logging yields too. No await between this check and registering the
      // session, even if the grant was revoked while diagnostics were busy.
      validateConnection();
      final registry = _ref.read(workspaceRuntimeRegistryProvider);
      if (_paneFailure(tabId, sessionId) != null ||
          (kind == AgentSessionKind.terminal
              ? !registry.hasAttachedTerminal(sessionId)
              : registry.sftpFor(sessionId) == null)) {
        throw const McpBridgeException('session_not_attached');
      }
    } on Object catch (error) {
      _closeWorkspaceSession(tabId, sessionId);
      await logger.record(
        'mcp.session.open.failure',
        level: DiagnosticLogLevel.error,
        details: {
          ...details,
          'code': switch (error) {
            McpBridgeException(:final code) => code,
            McpApprovalException(:final code) => code,
            _ => 'connect_failed',
          },
        },
      );
      rethrow;
    }
    final handle = AgentSessionHandle(
      sessionId: sessionId,
      hostId: hostId,
      grantId: grant.grantId,
      clientName: clientName,
      state: AgentSessionState.connected,
      openedAt: _now(),
      kind: kind,
    );
    _sessions[sessionId] = _AgentSessionEntry(
      handle: handle,
      tabId: tabId,
      hostDisplayName: host.displayName,
    );
    _emitSessions();
    return handle;
  }

  SftpConnection _requireSftp(
    String clientName,
    SessionId sessionId, {
    bool checkRequest = true,
  }) {
    final entry = _requireAuthorizedSession(clientName, sessionId);
    if (entry.handle.kind != AgentSessionKind.sftp) {
      throw const McpBridgeException('not_sftp_session');
    }
    final tab = _ref
        .read(workspaceTabControllerProvider)
        .tabs
        .where((tab) => tab.id == entry.tabId)
        .firstOrNull;
    final connection = _ref
        .read(workspaceRuntimeRegistryProvider)
        .sftpFor(sessionId);
    if (tab?.lifecycle != SessionLifecycleState.connected ||
        connection == null) {
      throw const McpBridgeException('session_not_attached');
    }
    if (checkRequest) McpRequestContext.current?.checkActive();
    return connection;
  }

  static void _validateRemotePath(String path) {
    if (!p.posix.isAbsolute(path) ||
        path.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const McpBridgeException('invalid_remote_path');
    }
  }

  // MCP file commands can read the same bytes without starting a shell.
  // Apply this only to sources. Metadata and writes keep their existing gates.
  static void _checkReadSource(String path, {bool directory = false}) {
    if (isSystemCredentialPath(path, directory: directory)) {
      throw const McpBridgeException(
        'command_blocked',
        'system_credential_read',
      );
    }
  }

  Future<List<Map<String, Object?>>> listSftp({
    required String clientName,
    required SessionId sessionId,
    required String path,
  }) async {
    _validateRemotePath(path);
    final entries = await _requireSftp(clientName, sessionId).list(path);
    _requireSftp(clientName, sessionId);
    return [
      for (final entry in entries)
        {
          'name': entry.name,
          'path': entry.path,
          'type': entry.type.name,
          if (entry.permissions != null)
            'permissions': entry.permissions!.normalizedOctal,
          if (entry.owner != null) 'owner': entry.owner,
          if (entry.group != null) 'group': entry.group,
          'size': entry.size,
          'modifiedAt': entry.modifiedAt?.toUtc().toIso8601String(),
        },
    ];
  }

  /// Downloads into a fresh private directory in the channel's storage. Never overwrites
  /// an agent-selected local path or returns remote file contents through MCP.
  Future<Map<String, Object?>> downloadSftp({
    required String clientName,
    required SessionId sessionId,
    required String remotePath,
    TransferItemKind itemKind = TransferItemKind.file,
    TransferTaskId? previousTaskId,
    SftpContinuation? continuation,
  }) async {
    _validateRemotePath(remotePath);
    final name = p.posix.basename(remotePath);
    if (name == '.' || name == '..' || name == '/' || name.contains('\\')) {
      throw const McpBridgeException('invalid_remote_path');
    }
    final entry = _requireAuthorizedSession(clientName, sessionId);
    final original = _requireSftp(clientName, sessionId);
    final generation = _requireUnlockedVault().unlockGeneration;
    _checkReadSource(
      remotePath,
      directory: itemKind == TransferItemKind.directory,
    );
    final root = await _downloadDirectory();
    _requireSftp(clientName, sessionId);
    await root.create(recursive: true);
    final directory = await root.createTemp('Serlink-');
    await LocalFileSecurity.preparePrivateDirectory(directory);
    final file = File(p.join(directory.path, name));
    if (itemKind == TransferItemKind.file) {
      await LocalFileSecurity.restrictFile(file);
    } else {
      await LocalFileSecurity.preparePrivateDirectory(Directory(file.path));
    }
    final connection = _requireSftp(clientName, sessionId);
    if (!identical(connection, original) ||
        !identical(entry, _sessions[sessionId]) ||
        _requireUnlockedVault().unlockGeneration != generation) {
      throw const McpBridgeException('session_not_attached');
    }
    _checkPreviousTransfer(previousTaskId, entry);
    final taskId = _ref
        .read(transferQueueControllerProvider)
        .enqueueDownload(
          itemKind: itemKind,
          connection: connection,
          agentGrantId: entry.handle.grantId,
          previousTaskId: previousTaskId,
          continuation: continuation,
          sourceHostId: entry.handle.hostId,
          sourceMachineName: entry.hostDisplayName,
          remotePath: remotePath,
          localPath: file.path,
        );
    _observeOutputLifecycle();
    _transfers[taskId] = sessionId;
    return {'taskId': taskId.value, 'localPath': file.path};
  }

  /// Uploads an approved snapshot of one local file or directory.
  /// The dialog discloses both paths and replacement of an existing target.
  Future<Map<String, Object?>> uploadSftp({
    required String clientName,
    required SessionId sessionId,
    required String localPath,
    required String remotePath,
    TransferItemKind itemKind = TransferItemKind.file,
    TransferTaskId? previousTaskId,
    SftpContinuation? continuation,
  }) async {
    _validateRemotePath(remotePath);
    if (p.posix.basename(remotePath) == '/' ||
        remotePath.endsWith('/') ||
        ['.', '..'].contains(p.posix.basename(remotePath))) {
      throw const McpBridgeException('invalid_remote_path');
    }
    if (!p.isAbsolute(localPath) ||
        localPath.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
      throw const McpBridgeException('invalid_local_path');
    }
    final entry = _requireAuthorizedSession(clientName, sessionId);
    final vaultGeneration = _requireUnlockedVault().unlockGeneration;
    final connection = _requireSftp(clientName, sessionId);
    void validate() {
      if (_requireUnlockedVault().unlockGeneration != vaultGeneration) {
        throw const McpBridgeException('authorization_required');
      }
      if (!identical(
            _requireSftp(clientName, sessionId, checkRequest: false),
            connection,
          ) ||
          !identical(_sessions[sessionId], entry)) {
        throw const McpBridgeException('session_not_attached');
      }
    }

    final request = McpRequestContext.current;
    request?.validate = validate;
    _observeOutputLifecycle();
    final source = await _UploadSource.inspect(localPath, itemKind, validate);
    final sourcePath = source.path;
    validate();
    final decision = await _securityModalService.confirmAgentUpload(
      AgentUploadPrompt(
        clientName: clientName,
        hostDisplayName: entry.hostDisplayName,
        localPath: sourcePath,
        remotePath: remotePath,
        sizeBytes: source.bytes,
        continuation: continuation != null,
        directoryFiles: itemKind == TransferItemKind.directory
            ? [
                for (final folder in source.folders) '$folder/',
                ...source.files.keys,
              ]
            : null,
      ),
    );
    request?.checkActive();
    validate();
    if (decision != AgentAccessDecision.allow) {
      throw const McpBridgeException('upload_denied');
    }
    final snapshot = await source.freeze(() {
      validate();
      request?.checkActive();
    });
    final TransferTaskId taskId;
    try {
      validate();
      request?.checkActive();
      _checkPreviousTransfer(previousTaskId, entry);
      taskId = _ref
          .read(transferQueueControllerProvider)
          .enqueueUpload(
            connection: connection,
            agentGrantId: entry.handle.grantId,
            previousTaskId: previousTaskId,
            continuation: continuation,
            sourceHostId: entry.handle.hostId,
            sourceMachineName: entry.hostDisplayName,
            localPath: sourcePath,
            remotePath: remotePath,
            itemKind: itemKind,
            snapshot: snapshot,
          );
    } on Object {
      await snapshot.dispose();
      rethrow;
    }
    _transfers[taskId] = sessionId;
    return {
      'taskId': taskId.value,
      'localPath': sourcePath,
      'remotePath': remotePath,
    };
  }

  Map<String, Object?> transferStatus({
    required String clientName,
    required SessionId sessionId,
    required TransferTaskId taskId,
  }) {
    _requireAuthorizedSession(clientName, sessionId);
    if (_transfers[taskId] != sessionId) {
      throw const McpBridgeException('transfer_not_found');
    }
    final task = _ref.read(transferQueueControllerProvider).state.byId(taskId);
    if (task == null) throw const McpBridgeException('transfer_not_found');
    return _transferDetails(task);
  }

  Map<String, Object?> _transferDetails(TransferTask task) {
    return {
      'taskId': task.id.value,
      'state': task.state.name,
      'localPath': task.localPath,
      'remotePath': task.remotePath,
      'direction': task.direction.name,
      'itemKind': task.itemKind.name,
      'previousTaskId': ?task.previousTaskId?.value,
      'resumedFromBytes': ?task.resumedFromBytes,
      'createdAt': task.createdAt.toUtc().toIso8601String(),
      'bytesPerSecond': task.bytesPerSecond,
      'etaMs': task.eta?.inMilliseconds,
      'transferredBytes': task.transferredBytes,
      'totalBytes': task.totalBytes,
      if (task.failure != null) 'error': task.failure!.code,
    };
  }

  Future<void> cancelTransfer({
    required String clientName,
    required SessionId sessionId,
    required TransferTaskId taskId,
  }) async {
    transferStatus(
      clientName: clientName,
      sessionId: sessionId,
      taskId: taskId,
    );
    await _ref.read(transferQueueControllerProvider).cancel(taskId);
  }

  /// Sends [command] to the session and returns the settled screen text.
  ///
  /// Output heuristic: after the last screen lines stay unchanged for
  /// [settleQuietPeriod] (polled every [settlePollInterval], capped by
  /// [timeout]), the last [execOutputLines] screen lines are returned. This
  /// covers typical command output including the echoed command itself; it
  /// does not isolate the exact bytes the command produced.
  Future<String> exec({
    required String clientName,
    required SessionId sessionId,
    required String command,
    Duration timeout = const Duration(seconds: 10),
  }) async =>
      (await _terminalCommand(
            clientName: clientName,
            sessionId: sessionId,
            command: command,
            timeout: timeout,
          ))['screen']!
          as String;

  Future<Map<String, Object?>> _terminalCommand({
    required String clientName,
    required SessionId sessionId,
    required String command,
    required Duration timeout,
    int? maxChars,
  }) async {
    final entry = _requireAuthorizedSession(clientName, sessionId);
    final generation = entry.inputGeneration;
    return _serializeInput(entry, () async {
      final capture = maxChars == null
          ? null
          : await _captureOutput(clientName, sessionId);
      if (entry.inputGeneration != generation) {
        throw const McpBridgeException(
          'command_blocked',
          'command_input_interrupted',
        );
      }
      _requireAuthorizedSession(clientName, sessionId);
      _requireConnectedPane(sessionId);
      final permit = await _enforceRiskPolicy(
        clientName: clientName,
        entry: entry,
        command: command,
      );
      await _validateBeforeSend(permit);
      _validateExecutionState(clientName, sessionId, entry, permit, generation);
      final cursor = capture?.length;
      final sent = _ref
          .read(workspaceRuntimeRegistryProvider)
          .sendTerminalInput(sessionId, '$command\r');
      if (!sent) {
        throw const McpBridgeException('session_not_attached');
      }
      entry.hasUnsubmittedInput = false;
      await _waitForOutputSettled(sessionId, timeout: timeout);
      _requireAuthorizedSession(clientName, sessionId);
      final screen = _readScreenText(sessionId, lines: execOutputLines);
      if (cursor == null || maxChars == null) return {'screen': screen};
      final page = await readOutput(
        clientName: clientName,
        sessionId: sessionId,
        cursor: cursor,
        maxChars: maxChars,
      );
      return {
        ...page,
        'screen': screen,
        'mode': 'terminal',
        'completionKnown': false,
        'note': 'Quiet output is not proof of completion. Continue reading with nextCursor; use mode=job for exit status.',
      };
    });
  }

  Future<CommandOutputStore> _captureOutput(
    String clientName,
    SessionId sessionId,
  ) async {
    _requireAuthorizedSession(clientName, sessionId);
    _observeOutputLifecycle();
    final existing = _terminalCaptures[sessionId];
    if (existing != null) return existing;
    final pending = _captureStarts[sessionId];
    if (pending != null) return pending;
    final epoch = _outputEpoch;
    final start = () async {
      final capture = await CommandOutputStore.create();
      try {
        _requireAuthorizedSession(clientName, sessionId);
        if (_disposed || epoch != _outputEpoch) {
          throw const McpBridgeException('session_not_found');
        }
        _terminalCaptures[sessionId] = capture;
        final registry = _ref.read(workspaceRuntimeRegistryProvider);
        final observer = _captureTerminalText;
        registry.outputObserver = observer;
        _removeOutputObserver = () {
          if (registry.outputObserver == observer) {
            registry.outputObserver = null;
          }
        };
        return capture;
      } on Object {
        await capture.dispose();
        rethrow;
      }
    }();
    _captureStarts[sessionId] = start;
    try {
      return await start;
    } finally {
      _captureStarts.remove(sessionId);
    }
  }

  Future<void> _captureTerminalText(SessionId sessionId, String text) async {
    final capture = _terminalCaptures[sessionId];
    if (capture == null || _captureErrors.contains(sessionId)) return;
    try {
      await capture.append(text);
    } on Object {
      _captureErrors.add(sessionId);
    }
    final changed = _captureChanges.remove(sessionId);
    if (changed != null && !changed.isCompleted) changed.complete();
  }

  Future<Map<String, Object?>> execWithOutput({
    required String clientName,
    required SessionId sessionId,
    required String command,
    Duration timeout = const Duration(seconds: 10),
    int maxChars = CommandOutputStore.pageSize,
  }) async {
    return _terminalCommand(
      clientName: clientName,
      sessionId: sessionId,
      command: command,
      timeout: timeout,
      maxChars: maxChars,
    );
  }

  Future<Map<String, Object?>> readOutput({
    required String clientName,
    required SessionId sessionId,
    int cursor = 0,
    int maxChars = CommandOutputStore.pageSize,
    Duration wait = Duration.zero,
  }) async {
    final capture = await _captureOutput(clientName, sessionId);
    McpRequestContext.current?.checkActive();
    if (cursor == capture.length && wait > Duration.zero) {
      final changed = _captureChanges.putIfAbsent(
        sessionId,
        Completer<void>.new,
      );
      await Future.any<void>([
        changed.future,
        Future<void>.delayed(
          Duration(milliseconds: wait.inMilliseconds.clamp(0, 30000)),
        ),
        if (McpRequestContext.current != null)
          McpRequestContext.current!.cancelled,
      ]);
    }
    McpRequestContext.current?.checkActive();
    try {
      final page = await capture.read(cursor: cursor, maxChars: maxChars);
      _requireAuthorizedSession(clientName, sessionId);
      if (!identical(_terminalCaptures[sessionId], capture)) {
        throw const McpBridgeException('session_not_found');
      }
      return {
        'sessionId': sessionId.value,
        'output': page.text,
        'cursor': page.cursor,
        'nextCursor': page.nextCursor,
        'totalChars': capture.length,
        'hasMore': page.nextCursor < capture.length,
        'outputTruncated':
            capture.truncated || _captureErrors.contains(sessionId),
        'outputLimitBytes': capture.maxBytes,
        'completionKnown': false,
        if (_captureErrors.contains(sessionId))
          'error': 'command_output_unavailable',
      };
    } on FormatException {
      throw const McpBridgeException('invalid_output_cursor');
    }
  }

  /// A managed script uses a fresh sh process on the same authenticated SSH
  /// connection. It does not inherit the interactive terminal's cwd/environment.
  Future<Map<String, Object?>> startCommand({
    required String clientName,
    required SessionId sessionId,
    required String command,
    String? cwd,
    Duration wait = const Duration(seconds: 1),
    int maxChars = CommandOutputStore.pageSize,
  }) async {
    return _startJob(
      clientName: clientName,
      sessionId: sessionId,
      command: command,
      cwd: cwd,
      wait: wait,
      maxChars: maxChars,
    );
  }

  Future<Map<String, Object?>> _startJob({
    String? batchId,
    CommandSnippet? snippet,
    void Function(McpCommandJob job)? accepted,
    required String clientName,
    required SessionId sessionId,
    required String command,
    String? cwd,
    Duration wait = const Duration(seconds: 1),
    int maxChars = CommandOutputStore.pageSize,
  }) async {
    final entry = _requireAuthorizedSession(clientName, sessionId);
    final generation = entry.inputGeneration;
    final epoch = _outputEpoch;
    _observeOutputLifecycle();
    if (cwd != null &&
        (cwd.length > 4096 ||
            cwd.contains(RegExp(r'[\x00-\x1f\x7f]')) ||
            cwd.isEmpty)) {
      throw const McpBridgeException('invalid_working_directory');
    }
    // Reserve only while opening. An accepted job owns its slot and
    // lifetime independently of the caller waiting for the first page.
    final commandId = await _serializeInput(entry, () async {
      _requireAuthorizedSession(clientName, sessionId);
      _requireConnectedPane(sessionId);
      final service = _ref.read(sshSessionServiceProvider);
      if (service is! SshCommandService) {
        throw const McpBridgeException('command_jobs_unavailable');
      }
      if (_commandJobs.length + _pendingCommandJobs >= 16) {
        throw const McpBridgeException(
          'command_job_limit',
          'release completed jobs before starting more',
        );
      }
      _pendingCommandJobs++;
      CommandOutputStore? output;
      SshCommandProcess? process;
      McpCommandJob? job;
      try {
        final permit = await _enforceRiskPolicy(
          clientName: clientName,
          entry: entry,
          command: command,
          isolatedShell: true,
          forceConfirm: snippet?.confirmBeforeRun ?? false,
          cwd: cwd,
        );
        output = await CommandOutputStore.create();
        await _validateBeforeSend(permit);
        _validateExecutionState(
          clientName,
          sessionId,
          entry,
          permit,
          generation,
        );
        final opening = (service as SshCommandService).openCommand(
          sessionId: sessionId,
          cwd: cwd,
        );
        try {
          process = await opening.timeout(const Duration(seconds: 15));
        } on Object {
          unawaited(
            opening.then(
              (lateProcess) => lateProcess.close(),
              onError: (Object _) {},
            ),
          );
          rethrow;
        }
        await _validateBeforeSend(permit);
        _validateExecutionState(
          clientName,
          sessionId,
          entry,
          permit,
          generation,
        );
        if (_disposed || epoch != _outputEpoch) {
          throw const McpBridgeException('command_start_cancelled');
        }
        final registry = _ref.read(workspaceRuntimeRegistryProvider);
        _terminalInputs ??= registry.terminalInputs.listen((event) {
          if (event.text == '\x03') {
            for (final active in _commandJobs.values.where(
              (job) => job.sessionId == event.sessionId,
            )) {
              unawaited(active.cancel());
            }
          }
        });
        job = McpCommandJob(
          id: const Uuid().v4(),
          sessionId: sessionId,
          process: process,
          output: output,
          commandBytes: utf8.encode(command).length,
          privateSource: snippet != null,
          cwd: cwd,
          display: (text) => registry.writeTerminal(sessionId, text),
        );
        final receipt = <String, Object?>{
          'commandId': job.id,
          'hostId': entry.handle.hostId.value,
          'sessionId': sessionId.value,
          'startedAt': job.startedAt.toIso8601String(),
          'batchId': ?batchId,
          if (snippet != null) 'snippetId': snippet.id.value,
        };
        final tracked = job;
        Future<void> persist({bool initial = false}) => _saveReceipt(
          client: clientName,
          grantId: entry.handle.grantId,
          id: tracked.id,
          kind: 'command',
          generation: permit.vaultGeneration,
          initial: initial,
          details: {
            ...receipt,
            if (initial) 'state': 'unknown' else ..._commandOutcome(tracked),
          },
        );
        await persist(initial: true);
        if (snippet != null) {
          await _checkedSnippet(snippet.id, _revision(snippet));
        }
        _validateExecutionState(
          clientName,
          sessionId,
          entry,
          permit,
          generation,
        );
        if (_disposed || epoch != _outputEpoch) {
          throw const McpBridgeException('command_start_cancelled');
        }
        _commandJobs[job.id] = job;
        final preview = snippet != null
            ? '[Snippet ${snippet.id.value}]'
            : command.length <= 2048
            ? command
            : '${command.substring(0, 1024)}\n…\n${command.substring(command.length - 512)}';
        registry.writeTerminal(
          sessionId,
          '\r\n[Serlink command ${job.id}]\r\n${preview.replaceAll(RegExp(r'(?<!\r)\n'), '\r\n')}\r\n',
        );
        job.start(
          command,
          validateInput: () {
            McpRequestContext.current?.validateRemoteApproval?.call();
            _validatePolicyGenerations(
              permit.approvalGeneration,
              permit.modelGeneration,
            );
            if (_disposed ||
                epoch != _outputEpoch ||
                _requireUnlockedVault().unlockGeneration !=
                    permit.vaultGeneration ||
                !identical(
                  _requireAuthorizedSession(clientName, sessionId),
                  entry,
                )) {
              throw const McpBridgeException('authorization_required');
            }
          },
        );
        unawaited(job.settled.then((_) => persist()));
        accepted?.call(job);
        return job.id;
      } on Object catch (error) {
        if (job != null) {
          _commandJobs.remove(job.id);
          await job.dispose();
        } else {
          await process?.close();
          await output?.dispose();
        }
        if (error is McpBridgeException || error is McpApprovalException) {
          rethrow;
        }
        throw const McpBridgeException('command_start_failed');
      } finally {
        _pendingCommandJobs--;
      }
    });
    return commandStatus(
      clientName: clientName,
      sessionId: sessionId,
      commandId: commandId,
      maxChars: maxChars,
      wait: wait,
    );
  }

  List<Map<String, Object?>> listCommands({
    required String clientName,
    required SessionId sessionId,
  }) {
    _requireAuthorizedSession(clientName, sessionId);
    return [
      for (final job in _commandJobs.values.where(
        (job) => job.sessionId == sessionId,
      ))
        {
          'commandId': job.id,
          'state': job.state,
          'finished': job.finished,
          'exitCode': job.exitCode,
          'cwd': job.cwd,
          'commandBytes': job.commandBytes,
          'totalChars': job.output.length,
          'outputTruncated': job.output.truncated,
          'startedAt': job.startedAt.toIso8601String(),
        },
    ];
  }

  Future<Map<String, Object?>> commandStatus({
    required String clientName,
    required SessionId sessionId,
    required String commandId,
    int cursor = 0,
    int maxChars = CommandOutputStore.pageSize,
    Duration wait = Duration.zero,
    bool commandSource = false,
  }) async {
    _requireAuthorizedSession(clientName, sessionId);
    final job = _commandJobs[commandId];
    if (job == null || job.sessionId != sessionId) {
      throw const McpBridgeException('command_not_found');
    }
    if (commandSource && job.privateSource) {
      throw const McpBridgeException('snippet_source_private');
    }
    McpRequestContext.current?.checkActive();
    try {
      final result = await Future.any([
        job.read(
          cursor: cursor,
          maxChars: maxChars,
          commandSource: commandSource,
          wait: Duration(milliseconds: wait.inMilliseconds.clamp(0, 30000)),
        ),
        if (McpRequestContext.current != null)
          McpRequestContext.current!.cancelled.then<Map<String, Object?>>((_) {
            McpRequestContext.current!.checkActive();
            throw const McpApprovalException('request_cancelled');
          }),
      ]);
      McpRequestContext.current?.checkActive();
      _requireAuthorizedSession(clientName, sessionId);
      if (!identical(_commandJobs[commandId], job)) {
        throw const McpBridgeException('command_not_found');
      }
      return result;
    } on FormatException {
      throw const McpBridgeException('invalid_output_cursor');
    }
  }

  Future<Map<String, Object?>> cancelCommand({
    required String clientName,
    required SessionId sessionId,
    required String commandId,
  }) async {
    _requireAuthorizedSession(clientName, sessionId);
    final job = _commandJobs[commandId];
    if (job == null || job.sessionId != sessionId) {
      throw const McpBridgeException('command_not_found');
    }
    await job.cancel();
    return commandStatus(
      clientName: clientName,
      sessionId: sessionId,
      commandId: commandId,
    );
  }

  Future<void> releaseCommand({
    required String clientName,
    required SessionId sessionId,
    required String commandId,
  }) async {
    _requireAuthorizedSession(clientName, sessionId);
    final job = _commandJobs[commandId];
    if (job == null || job.sessionId != sessionId) {
      throw const McpBridgeException('command_not_found');
    }
    if (!job.finished) throw const McpBridgeException('command_still_running');
    _commandJobs.remove(commandId);
    await job.dispose();
  }

  void _discardCommandJobs(SessionId sessionId) {
    final capture = _terminalCaptures.remove(sessionId);
    if (capture != null) unawaited(capture.dispose().catchError((Object _) {}));
    _captureErrors.remove(sessionId);
    final changed = _captureChanges.remove(sessionId);
    if (changed != null && !changed.isCompleted) changed.complete();
    final jobs = _commandJobs.values
        .where((job) => job.sessionId == sessionId)
        .toList();
    for (final job in jobs) {
      _commandJobs.remove(job.id);
      unawaited(job.dispose().catchError((Object _) {}));
    }
  }

  /// Invalidate all work owned by the agent server on stop or vault lock.
  void cancelAllCommandJobs() {
    if (!_disposed) {
      unawaited(_cancelTransfers());
      for (final entry in _sessions.values) {
        _releaseForward(entry);
      }
    }
    for (final run in _batchRuns.values) {
      run.cancel();
    }
    _batchRuns.clear();
    _outputEpoch++;
    for (final sessionId in _terminalCaptures.keys.toList()) {
      _discardCommandJobs(sessionId);
    }
    for (final job in _commandJobs.values.toList()) {
      _commandJobs.remove(job.id);
      unawaited(job.dispose().catchError((Object _) {}));
    }
  }

  Future<String> readScreen({
    required String clientName,
    required SessionId sessionId,
    int lines = 50,
  }) async {
    _requireAuthorizedSession(clientName, sessionId);
    return _readScreenText(sessionId, lines: lines);
  }

  /// Accept whole submitted commands or Ctrl-C only, in both approval modes.
  /// Partial keystrokes, history/editing controls and bare Enter cannot be
  /// reliably assessed as commands in arbitrary shells or interactive programs.
  Future<void> sendInput({
    required String clientName,
    required SessionId sessionId,
    required String text,
  }) async {
    final entry = _requireAuthorizedSession(clientName, sessionId);
    // Interrupts must not wait behind a model request or long-running exec.
    // Invalidate queued/pending submissions so a late safe result cannot run.
    if (text == '\x03') {
      McpRequestContext.current?.checkActive();
      _requireConnectedPane(sessionId);
      McpRequestContext.current?.checkActive();
      final sent = _ref
          .read(workspaceRuntimeRegistryProvider)
          .sendTerminalInput(sessionId, text);
      if (!sent) throw const McpBridgeException('session_not_attached');
      entry.inputGeneration += 1;
      entry.hasUnsubmittedInput = false;
      return;
    }
    final generation = entry.inputGeneration;
    return _serializeInput(entry, () async {
      if (entry.inputGeneration != generation) {
        throw const McpBridgeException(
          'command_blocked',
          'command_input_interrupted',
        );
      }
      _requireAuthorizedSession(clientName, sessionId);
      _requireConnectedPane(sessionId);
      final permit = await _enforceRiskPolicy(
        clientName: clientName,
        entry: entry,
        command: text,
        rawInput: true,
      );
      await _validateBeforeSend(permit);
      _validateExecutionState(clientName, sessionId, entry, permit, generation);
      final sent = _ref
          .read(workspaceRuntimeRegistryProvider)
          .sendTerminalInput(sessionId, text);
      if (!sent) throw const McpBridgeException('session_not_attached');
      if (text.isNotEmpty) {
        final newline = text.lastIndexOf('\n');
        final carriageReturn = text.lastIndexOf('\r');
        final lastSubmit = newline > carriageReturn ? newline : carriageReturn;
        entry.hasUnsubmittedInput = lastSubmit < text.length - 1;
      }
    });
  }

  Future<T> _serializeInput<T>(
    _AgentSessionEntry entry,
    Future<T> Function() operation,
  ) {
    final result = entry.inputQueue.then((_) => operation());
    entry.inputQueue = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<void> _validateBeforeSend(_CommandPermit permit) async {
    try {
      if (permit.model != null) {
        await _decisionGuard!.validate(permit.model!);
      }
      await _commandApproval.validate(permit.approval);
    } on CommandDecisionException catch (error) {
      throw McpBridgeException('command_blocked', error.code);
    }
  }

  // Keep this synchronous and adjacent to sendTerminalInput: neither policy
  // changes nor Ctrl-C can slip between the final check and the terminal write.
  void _validateExecutionState(
    String clientName,
    SessionId sessionId,
    _AgentSessionEntry entry,
    _CommandPermit permit,
    int generation,
  ) {
    _validatePolicyGenerations(
      permit.approvalGeneration,
      permit.modelGeneration,
    );
    McpRequestContext.current?.checkActive();
    McpRequestContext.current?.validateRemoteApproval?.call();
    // Model requests and confirmation dialogs are asynchronous. Never send
    // after a grant was revoked, the vault locked, or the pane closed meanwhile.
    if (_requireUnlockedVault().unlockGeneration != permit.vaultGeneration) {
      throw const McpBridgeException('vault_locked');
    }
    if (!identical(_requireAuthorizedSession(clientName, sessionId), entry)) {
      throw const McpBridgeException('session_not_found');
    }
    _requireConnectedPane(sessionId);
    if (entry.inputGeneration != generation) {
      throw const McpBridgeException(
        'command_blocked',
        'command_input_interrupted',
      );
    }
  }

  void _validatePolicyGenerations(
    int approvalGeneration,
    int? modelGeneration,
  ) {
    if (_commandApproval.generation != approvalGeneration) {
      throw const McpBridgeException(
        'command_blocked',
        'command_approval_changed',
      );
    }
    if (_decisionGuard?.generation != modelGeneration) {
      throw const McpBridgeException(
        'command_blocked',
        'command_guard_changed',
      );
    }
  }

  /// Closes the workspace pane that hosts [sessionId] and forgets the
  /// handle. Unknown session ids are a no-op so agents can safely retry
  /// cleanup. When the tab hosts other panes, only the agent pane is closed
  /// so user-owned sibling panes survive.
  Future<void> closeSession(
    SessionId sessionId, {
    String? clientName,
    bool keepConnection = false,
  }) async {
    final existing = _sessions[sessionId];
    if (existing != null &&
        clientName != null &&
        existing.handle.clientName != clientName) {
      throw const McpBridgeException('authorization_required');
    }
    _discardCommandJobs(sessionId);
    final entry = _sessions.remove(sessionId);
    if (entry == null) return;
    _emitSessions();
    await _cancelTransfers(sessionId);
    if (entry.forward != null) {
      await _ref
          .read(sshSessionServiceProvider)
          .stopLocalForward(sessionId: sessionId);
    }
    if (entry.handle.borrowed || keepConnection) return;
    _closeWorkspaceSession(entry.tabId, sessionId);
  }

  void _closeWorkspaceSession(WorkspaceTabId tabId, SessionId sessionId) {
    final workspace = _ref.read(workspaceTabControllerProvider);
    for (final tab in workspace.tabs) {
      if (tab.id != tabId) {
        continue;
      }
      final content = tab.content;
      if (content is TerminalTabContent && content.panes.length > 1) {
        for (var index = 0; index < content.panes.length; index += 1) {
          if (content.panes[index].sessionId == sessionId) {
            _ref
                .read(workspaceTabControllerProvider.notifier)
                .closeTerminalPane(tabId, index);
            return;
          }
        }
      }
      if (!_workspaceHasSession(workspace, tabId, sessionId)) return;
      _ref.read(workspaceTabControllerProvider.notifier).closeTab(tabId);
      return;
    }
  }

  /// Drops handles whose workspace tab or pane no longer exists (e.g. the
  /// user closed the tab manually). Emits a session-list change when
  /// anything was removed.
  void reconcileWithWorkspace(WorkspaceState workspace) {
    var changed = _pruneStaleHandles(workspace);
    for (final tab in workspace.tabs) {
      for (final connection in _connectionsIn(tab)) {
        final entry = _sessions[connection.sessionId];
        if (entry == null) continue;
        final state = switch (connection.state) {
          SessionLifecycleState.connected => AgentSessionState.connected,
          SessionLifecycleState.failed => AgentSessionState.failed,
          SessionLifecycleState.idle ||
          SessionLifecycleState.disconnected ||
          SessionLifecycleState.disconnecting => AgentSessionState.disconnected,
          _ => AgentSessionState.connecting,
        };
        if (entry.handle.state == state) continue;
        entry.handle = entry.handle.copyWith(state: state);
        // Reconnection must not carry forward shell-specific permissions.
        if (state != AgentSessionState.connected) {
          entry.forward = null;
          entry.inputGeneration++;
          entry.ordinaryCommandsAllowed = false;
          entry.taskScope = null;
          entry.hasUnsubmittedInput = false;
        }
        changed = true;
      }
    }
    if (changed) _emitSessions();
  }

  bool _pruneStaleHandles(WorkspaceState workspace) {
    final stale = [
      for (final entry in _sessions.entries)
        if (!_workspaceHasSession(workspace, entry.value.tabId, entry.key))
          entry.key,
    ];
    for (final sessionId in stale) {
      _discardCommandJobs(sessionId);
      unawaited(_cancelTransfers(sessionId));
      _releaseForward(_sessions[sessionId]!);
      _sessions.remove(sessionId);
    }
    return stale.isNotEmpty;
  }

  bool _workspaceHasSession(
    WorkspaceState workspace,
    WorkspaceTabId tabId,
    SessionId sessionId,
  ) {
    for (final tab in workspace.tabs) {
      if (tab.id != tabId) {
        continue;
      }
      final content = tab.content;
      if (content is SftpTabContent) return content.sessionId == sessionId;
      return _connectionsIn(tab).any((c) => c.sessionId == sessionId);
    }
    return false;
  }

  /// Closes the session-list broadcast stream. Called by the provider on
  /// dispose; the bridge must not be used afterwards.
  void dispose() {
    _disposed = true;
    _removeOutputObserver?.call();
    _removeOutputObserver = null;
    cancelAllCommandJobs();
    unawaited(_grantChanges?.cancel());
    unawaited(_terminalInputs?.cancel());
    unawaited(_sessionsChanged.close());
  }

  /// Revokes a grant; in-flight sessions stay open but their next call fails
  /// with `authorization_required`.
  Future<void> revokeGrant(String grantId) async {
    await _authorization.revokeGrant(grantId);
  }

  _AgentSessionEntry _requireAuthorizedSession(
    String clientName,
    SessionId sessionId,
  ) {
    // Lazy backstop for reconcileWithWorkspace: drop handles whose tab or
    // pane vanished since the last workspace notification.
    _pruneStaleHandles(_ref.read(workspaceTabControllerProvider));
    final entry = _sessions[sessionId];
    if (entry == null) {
      throw const McpBridgeException('session_not_found');
    }
    if (entry.handle.clientName != clientName) {
      throw const McpBridgeException('authorization_required');
    }
    _requireUnlockedVault();
    _checkHostAvailable(entry.handle.hostId, _pauseRevision);
    final grant = _authorization.findValidGrant(
      clientName: clientName,
      hostId: entry.handle.hostId,
      now: _now(),
      sessionId: entry.handle.borrowed ? sessionId : null,
    );
    if (grant == null || grant.grantId != entry.handle.grantId) {
      throw const McpBridgeException('authorization_required');
    }
    final request = McpRequestContext.current;
    request?.authorizedGrantId = grant.grantId;
    request?.authorizedHostId = entry.handle.hostId.value;
    request?.authorizedSessionId = entry.handle.sessionId.value;
    return entry;
  }

  /// Throws `session_not_attached` unless the pane hosting [sessionId] still
  /// exists and is `connected`. The runtime registry keeps dead adapters
  /// around after a disconnect, so its `sendTerminalInput` returning true is
  /// not proof the session is alive.
  void _requireConnectedPane(SessionId sessionId) {
    for (final tab in _ref.read(workspaceTabControllerProvider).tabs) {
      final content = tab.content;
      final panes = switch (content) {
        TerminalTabContent(:final panes) => panes,
        LocalTerminalTabContent(:final panes) => panes,
        _ => const <TerminalPaneState>[],
      };
      for (final pane in panes) {
        if (pane.sessionId == sessionId) {
          if (pane.lifecycle != SessionLifecycleState.connected) {
            throw const McpBridgeException(
              'session_not_attached',
              'terminal pane is no longer connected',
            );
          }
          return;
        }
      }
    }
    throw const McpBridgeException(
      'session_not_attached',
      'terminal pane for the session no longer exists',
    );
  }

  VaultSessionState _requireUnlockedVault() {
    final vault = _ref.read(vaultSessionControllerProvider).value;
    if (vault == null || vault.vaultState != VaultState.unlocked) {
      throw const McpBridgeException('vault_locked');
    }
    return vault;
  }

  CommandRiskAssessment _checkLocalBlocks(
    String command, {
    String? cwd,
    bool rawInput = false,
    bool script = true,
  }) {
    try {
      McpCommandApproval.validateInput(
        command,
        rawInput: rawInput,
        script: script,
      );
    } on CommandDecisionException catch (error) {
      throw McpBridgeException('command_blocked', error.code);
    }
    if (!script && utf8.encode(command).length > 8192) {
      throw const McpBridgeException('command_requires_job_mode');
    }
    final assessment = _riskPolicy.assess(
      command,
      destructiveOnly: true,
      cwd: cwd,
    );
    if (assessment.level == CommandRiskLevel.blocked) {
      throw McpBridgeException('command_blocked', assessment.matchedRule);
    }
    return assessment;
  }

  Future<_CommandPermit> _enforceRiskPolicy({
    required String clientName,
    required _AgentSessionEntry entry,
    required String command,
    bool rawInput = false,
    bool isolatedShell = false,
    bool forceConfirm = false,
    String? cwd,
  }) async {
    final request = McpRequestContext.current;
    final generation = entry.inputGeneration;
    final vaultGeneration = _requireUnlockedVault().unlockGeneration;
    final approvalGeneration = _commandApproval.generation;
    final modelGeneration = _decisionGuard?.generation;
    request?.activePeer = () {
      final ssh = _ref.read(sshSessionServiceProvider);
      if (ssh is SshSessionPeerService) {
        return (ssh as SshSessionPeerService).peerFor(entry.handle.sessionId);
      }
      return null;
    };
    request?.validate = () {
      _validatePolicyGenerations(approvalGeneration, modelGeneration);
      if (_requireUnlockedVault().unlockGeneration != vaultGeneration) {
        throw const McpBridgeException('vault_locked');
      }
      final sessionId = entry.handle.sessionId;
      if (!identical(_requireAuthorizedSession(clientName, sessionId), entry)) {
        throw const McpBridgeException('session_not_found');
      }
      _requireConnectedPane(sessionId);
      if (generation != entry.inputGeneration) {
        throw const McpBridgeException(
          'command_blocked',
          'command_input_interrupted',
        );
      }
    };
    request?.checkActive();
    final effectiveCwd = isolatedShell ? cwd : null;
    final standardAssessment = _checkLocalBlocks(
      command,
      cwd: effectiveCwd,
      script: isolatedShell,
      rawInput: rawInput,
    );
    late final McpCommandApprovalSettings approval;
    CommandDecisionPermit? modelPermit;
    try {
      if (entry.hasUnsubmittedInput) {
        throw const CommandDecisionException('command_input_reset_required');
      }
      approval = await _commandApproval.read();
      modelPermit = await _decisionGuard?.check(
        command: command,
        rawInput: rawInput,
        hasUnsubmittedInput: entry.hasUnsubmittedInput,
        script: isolatedShell,
      );
    } on CommandDecisionException catch (error) {
      throw McpBridgeException('command_blocked', error.code);
    }
    request?.checkActive();
    final assessment = approval.bypass
        ? _riskPolicy.assess(command, bypass: true, cwd: effectiveCwd)
        : standardAssessment;
    if (assessment.level == CommandRiskLevel.blocked) {
      throw McpBridgeException('command_blocked', assessment.matchedRule);
    }
    final permit = _CommandPermit(
      approval,
      modelPermit,
      vaultGeneration,
      approvalGeneration,
      modelGeneration,
    );
    final scopeContext = (
      approvalRevision: approval.revision,
      modelRevision: modelPermit?.revision,
      vaultGeneration: vaultGeneration,
      approvalGeneration: approvalGeneration,
      modelGeneration: modelGeneration,
    );
    if (entry.commandScopeContext != scopeContext) {
      entry.ordinaryCommandsAllowed = false;
      entry.taskScope = null;
      entry.commandScopeContext = scopeContext;
    }
    final taskContext = (isolatedShell: isolatedShell, cwd: cwd);
    if (entry.taskScopeContext != taskContext) {
      entry.taskScope = null;
      entry.taskScopeContext = taskContext;
    }
    // Session grants waive only ordinary approval. Hard blocks, fresh model
    // judgments and dangerous-command confirmation always run first.
    final ordinary = !forceConfirm && assessment.level == CommandRiskLevel.safe;
    // A project grant may cover known ordinary file writes, never deletion,
    // opaque evaluation, system changes, or any hard block. The model already
    // assessed this exact source above, even when a task grant is remembered.
    final task = isolatedShell && ordinary
        ? CommandTaskScope.fromCommand(command, cwd)
        : null;
    if (task != null && entry.taskScope?.directory == task.directory) {
      return permit;
    }
    if (ordinary && (approval.bypass || entry.ordinaryCommandsAllowed)) {
      return permit;
    }
    final rule = assessment.matchedRule ?? 'standard_approval';
    final decision = await _securityModalService.confirmAgentCommand(
      AgentCommandPrompt(
        clientName: clientName,
        hostDisplayName: entry.hostDisplayName,
        command: command,
        ruleDescription: rule,
        allowSession: ordinary,
        rawInput: rawInput,
        isolatedShell: isolatedShell,
        workingDirectory: cwd,
        taskDirectory: task?.directory,
        disconnectRisk: assessment.disconnectRisk,
      ),
    );
    if ((decision == AgentCommandDecision.allowSession && ordinary) ||
        (decision == AgentCommandDecision.allowTask && task != null)) {
      // A cancelled/stale approval must not seed a future session permission.
      await _validateBeforeSend(permit);
      _validateExecutionState(
        clientName,
        entry.handle.sessionId,
        entry,
        permit,
        generation,
      );
      if (decision == AgentCommandDecision.allowTask) {
        entry.taskScope = task;
      } else {
        entry.ordinaryCommandsAllowed = true;
      }
    } else if (decision != AgentCommandDecision.allowOnce) {
      throw McpBridgeException('command_denied', rule);
    }
    return permit;
  }

  Future<void> _waitForAttach(
    WorkspaceTabId tabId,
    SessionId sessionId, {
    AgentSessionKind kind = AgentSessionKind.terminal,
    void Function()? validate,
  }) async {
    final registry = _ref.read(workspaceRuntimeRegistryProvider);
    final deadline = _now().add(attachTimeout);
    while (true) {
      McpRequestContext.current?.checkActive();
      validate?.call();
      final failure = _paneFailure(tabId, sessionId);
      if (failure == 'ssh_agent.sign_timed_out') {
        throw const McpApprovalException(
          'approval_timeout',
          reason: 'ssh_agent.sign_timed_out',
        );
      }
      if (failure != null) {
        throw McpBridgeException(
          'connect_failed',
          mcpConnectionReason(failure),
        );
      }
      if (kind == AgentSessionKind.sftp
          ? registry.sftpFor(sessionId) != null
          : registry.hasAttachedTerminal(sessionId)) {
        return;
      }
      if (!_now().isBefore(deadline)) {
        if (_ref
            .read(workspaceTabControllerProvider.notifier)
            .isAgentSigningPending(sessionId)) {
          throw const McpApprovalException(
            'approval_timeout',
            reason: 'ssh_agent.sign_timed_out',
          );
        }
        throw const McpBridgeException('connect_timeout');
      }
      await Future<void>.delayed(attachPollInterval);
    }
  }

  /// Never forward a workspace message or diagnostic to MCP.
  String? _paneFailure(WorkspaceTabId tabId, SessionId sessionId) {
    for (final tab in _ref.read(workspaceTabControllerProvider).tabs) {
      if (tab.id != tabId) {
        continue;
      }
      final content = tab.content;
      if (content is SftpTabContent && content.sessionId == sessionId) {
        if (tab.lifecycle == SessionLifecycleState.failed) {
          return tab.failure?.code ?? 'connection.failed';
        }
        if (tab.lifecycle == SessionLifecycleState.disconnected ||
            tab.lifecycle == SessionLifecycleState.disconnecting) {
          return 'session.disconnected';
        }
        return null;
      }
      if (content is! TerminalTabContent) {
        return 'workspace.pane_closed';
      }
      for (final pane in content.panes) {
        if (pane.sessionId != sessionId) {
          continue;
        }
        switch (pane.lifecycle) {
          case SessionLifecycleState.failed:
            return pane.failure?.code ?? 'connection.failed';
          case SessionLifecycleState.idle:
          case SessionLifecycleState.disconnected:
          case SessionLifecycleState.disconnecting:
            return 'session.disconnected';
          case SessionLifecycleState.resolvingProfile:
          case SessionLifecycleState.connecting:
          case SessionLifecycleState.verifyingHostKey:
          case SessionLifecycleState.authenticating:
          case SessionLifecycleState.connected:
          case SessionLifecycleState.reconnecting:
            return null;
        }
      }
      return 'workspace.pane_closed';
    }
    return 'workspace.tab_closed';
  }

  Future<void> _waitForOutputSettled(
    SessionId sessionId, {
    required Duration timeout,
  }) async {
    final deadline = _now().add(timeout);
    var last = _readScreenText(sessionId, lines: 30);
    var changedAt = _now();
    while (true) {
      await Future<void>.delayed(settlePollInterval);
      final current = _readScreenText(sessionId, lines: 30);
      final now = _now();
      if (current != last) {
        last = current;
        changedAt = now;
      } else if (now.difference(changedAt) >= settleQuietPeriod) {
        return;
      }
      if (!now.isBefore(deadline)) {
        return;
      }
    }
  }

  String _readScreenText(SessionId sessionId, {required int lines}) {
    final terminal = _ref
        .read(workspaceRuntimeRegistryProvider)
        .terminalFor(sessionId);
    if (terminal == null) {
      throw const McpBridgeException(
        'terminal_not_found',
        'no terminal buffer exists for this session',
      );
    }
    final buffer = terminal.lines;
    final count = buffer.length;
    final start = count > lines ? count - lines : 0;
    final texts = <String>[
      for (var index = start; index < count; index += 1)
        buffer[index].getText().trimRight(),
    ];
    while (texts.isNotEmpty && texts.last.isEmpty) {
      texts.removeLast();
    }
    return texts.join('\n');
  }
}
