import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mcp_dart/mcp_dart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../app/app_dependencies.dart';
import '../../../core/ids/entity_id.dart';
import '../../../core/security/local_file_security.dart';
import '../../security/application/security_modal_service.dart';
import '../../sftp/application/sftp_connection.dart';
import '../../sftp/application/sftp_failure.dart';
import '../data/mcp_activity_store.dart';
import '../data/mcp_server_transport.dart';
import '../domain/agent_session.dart';
import '../domain/mcp_contract.dart';
import '../domain/mcp_tool_error.dart';
import 'agent_session_bridge.dart';
import 'agent_skill_installer.dart';
import 'mcp_approval_retries.dart';
import 'mcp_query.dart';
import 'mcp_request_context.dart';

class McpServerState {
  const McpServerState({
    this.running = false,
    this.port,
    this.token,
    this.lastError,
    this.agentSkills = const [],
    this.agentSkillsLoading = false,
  });

  final bool running;
  final int? port;
  final String? token;
  final String? lastError;
  final List<AgentSkillInstallation> agentSkills;
  final bool agentSkillsLoading;

  McpServerState copyWith({
    bool? running,
    int? port,
    String? token,
    String? lastError,
    bool clearError = false,
    List<AgentSkillInstallation>? agentSkills,
    bool? agentSkillsLoading,
  }) {
    return McpServerState(
      running: running ?? this.running,
      port: port ?? this.port,
      token: token ?? this.token,
      lastError: clearError ? null : lastError ?? this.lastError,
      agentSkills: agentSkills ?? this.agentSkills,
      agentSkillsLoading: agentSkillsLoading ?? this.agentSkillsLoading,
    );
  }
}

/// Runs the embedded MCP server that lets external AI agents drive app-owned
/// SSH terminal sessions.
///
/// Started eagerly on platforms where `PlatformCapabilities.mcpServer` is
/// true. On direct (non-App-Store) builds a discovery file with the URL and
/// per-run bearer token is written to the application support directory so a
/// stdio helper can hand the endpoint to MCP clients.
typedef McpServerTransportFactory = McpServerTransport Function({
  required McpServer Function(String sessionId) serverFactory,
  required String bearerToken,
});

class McpServerController extends Notifier<McpServerState> {
  McpServerController({
    McpServerTransportFactory? transportFactory,
    Future<File> Function()? discoveryFile,
  }) : _transportFactory = transportFactory ?? McpServerTransport.new,
       _discoveryFile = discoveryFile ?? _defaultDiscoveryFile;

  static const _uuid = Uuid();
  static const _discoveryFileName = 'mcp-server.json';

  final McpServerTransportFactory _transportFactory;
  final Future<File> Function() _discoveryFile;

  McpServerTransport? _transport;

  /// Live per-session MCP servers, keyed by streamable-HTTP session id.
  /// `RequestHandlerExtra.clientInfo` is null for stable-protocol stateful
  /// sessions, so tool callbacks resolve the client identity through the
  /// per-session server's negotiated version instead.
  final Map<String, McpServer> _serversBySessionId = {};

  /// Chained in-flight lifecycle operation; start/stop are serialized
  /// through it so concurrent calls cannot bind two servers or leak a
  /// transport that finished starting after a stop was requested.
  Future<void> _lifecycle = Future<void>.value();

  /// Intent flag set synchronously before any await, so a stop() landing
  /// mid-start still wins.
  var _wantRunning = false;
  final Map<McpRequestContext, McpServer> _requests = {};
  Future<void> _skillRefresh = Future<void>.value();

  /// Direct builds can maintain user-level skills; sandboxed builds never
  /// inspect or write another application's configuration directories.
  Future<void> refreshAgentSkills({bool synchronize = false}) {
    final run = _skillRefresh.then((_) async {
      if (!ref.mounted ||
          !ref.read(platformCapabilitiesProvider).mcpStdioHelper) {
        return;
      }
      state = state.copyWith(agentSkillsLoading: true);
      try {
        final skills = await ref
            .read(agentSkillInstallerProvider)
            .refresh(
              synchronize: synchronize,
              shouldContinue: () =>
                  ref.mounted && (!synchronize || _wantRunning),
            );
        if (ref.mounted) {
          state = state.copyWith(agentSkills: List.unmodifiable(skills));
        }
      } on Object catch (error) {
        _log('mcp.skills.refresh_failed', details: {'error': '$error'});
      } finally {
        if (ref.mounted) state = state.copyWith(agentSkillsLoading: false);
      }
    });
    _skillRefresh = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }

  @override
  McpServerState build() {
    ref.onDispose(() {
      unawaited(stop());
    });
    if (ref.watch(platformCapabilitiesProvider).mcpServer) {
      unawaited(
        Future<void>.microtask(() {
          if (ref.mounted) {
            unawaited(start());
          }
        }),
      );
    }
    return const McpServerState();
  }

  Future<void> start() {
    _wantRunning = true;
    return _enqueue(_startLocked);
  }

  Future<void> stop() {
    if (ref.mounted) {
      ref.read(agentSessionBridgeProvider).cancelAllCommandJobs();
    }
    _wantRunning = false;
    for (final request in _requests.keys.toList()) {
      request.cancel();
    }
    return _enqueue(_stopLocked);
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final run = _lifecycle.then((_) => action());
    _lifecycle = run;
    return run;
  }

  Future<void> _startLocked() async {
    if (_transport != null || !_wantRunning) {
      return;
    }
    final capabilities = ref.read(platformCapabilitiesProvider);
    if (!capabilities.mcpServer) {
      return;
    }
    // On cold start the platform channel may still be loading package info.
    // A missing or stalled plugin must not prevent the server from starting.
    var version = 'unknown';
    try {
      final info = await ref
          .read(appPackageInfoProvider.future)
          .timeout(const Duration(seconds: 1));
      if (info.version.isNotEmpty) version = info.version;
    } on Object {
      // Leave the version unspecified instead of advertising a stale release.
    }
    if (!ref.mounted || !_wantRunning) return;
    final token = _uuid.v4();
    final bridge = ref.read(agentSessionBridgeProvider);
    final retries = McpApprovalRetries();
    final transport = _transportFactory(
      bearerToken: token,
      serverFactory: (sessionId) {
        final server = _buildServer(bridge, version, retries);
        _serversBySessionId[sessionId] = server;
        // StreamableMcpServer chains factory-set onclose handlers into its
        // own session-cleanup wiring, so this survives Protocol.connect.
        server.server.onclose = () {
          _serversBySessionId.remove(sessionId);
          for (final entry in _requests.entries.toList()) {
            if (identical(entry.value, server)) entry.key.cancel();
          }
        };
        return server;
      },
    );
    try {
      await transport.start();
    } on Object catch (error) {
      if (ref.mounted) {
        state = McpServerState(lastError: '$error');
      }
      _log('mcp.server.start_failed', details: {'error': '$error'});
      return;
    }
    if (!_wantRunning || !ref.mounted) {
      // stop() was requested while the bind was in flight: tear the
      // just-started transport down instead of publishing a running state.
      try {
        await transport.stop();
      } on Object {
        // Best-effort; the server is loopback-only and dies with the app.
      }
      return;
    }
    _transport = transport;
    if (capabilities.mcpStdioHelper) {
      await _writeDiscoveryFile(port: transport.port, token: token);
    }
    if (!ref.mounted) {
      return;
    }
    state = McpServerState(running: true, port: transport.port, token: token);
    _log('mcp.server.start', details: {'port': transport.port});
    await refreshAgentSkills(synchronize: true);
  }

  Future<void> _stopLocked() async {
    final transport = _transport;
    _transport = null;
    _serversBySessionId.clear();
    if (transport != null) {
      try {
        await transport.stop();
      } on Object {
        // Stopping is best-effort; the server is loopback-only and dies with
        // the app anyway.
      }
      _log('mcp.server.stop');
    }
    await _deleteDiscoveryFile();
    if (ref.mounted) {
      state = const McpServerState();
    }
  }

  void _log(String event, {Map<String, Object?> details = const {}}) {
    if (!ref.mounted) {
      return;
    }
    unawaited(
      ref.read(offlineDiagnosticLoggerProvider).record(event, details: details),
    );
  }

  static Future<File> _defaultDiscoveryFile() async {
    final supportDir = await getApplicationSupportDirectory();
    return File('${supportDir.path}/$_discoveryFileName');
  }

  Future<void> _writeDiscoveryFile({
    required int port,
    required String token,
  }) async {
    try {
      final file = await _discoveryFile();
      final type = FileSystemEntity.typeSync(file.path, followLinks: false);
      if (type == FileSystemEntityType.link) {
        throw StateError('discovery file is a symbolic link');
      }
      // Create an empty private destination first. Besides preserving the
      // permission invariant, this keeps the write path compatible with
      // custom File implementations used by platform tests.
      await LocalFileSecurity.restrictFile(file);
      await file.writeAsString(
        jsonEncode({
          'url': 'http://127.0.0.1:$port/mcp',
          'token': token,
          'pid': pid,
        }),
        flush: true,
      );
    } on Object catch (error) {
      _log('mcp.server.discovery_file_failed', details: {'error': '$error'});
    }
  }

  Future<void> _deleteDiscoveryFile() async {
    try {
      final file = await _discoveryFile();
      if (await file.exists()) {
        await file.delete();
      }
    } on Object {
      // Best-effort cleanup; a stale file points at a dead port and token.
    }
  }

  McpServer _buildServer(
    AgentSessionBridge bridge,
    String version,
    McpApprovalRetries retries,
  ) {
    final server = McpServer(
      Implementation(name: 'serlink', version: version),
      options: const McpServerOptions(
        protocol: McpProtocol.stable,
        instructions: serlinkMcpInstructions,
      ),
    );

    Future<CallToolResult> guard(
      String toolName,
      Future<Object?> Function(String clientName) run,
      RequestHandlerExtra extra, {
      ({String tool, Map<String, dynamic> args})? approvalCall,
    }) async {
      // extra.clientInfo is null for stable-protocol stateful sessions in
      // mcp_dart, so resolve the identity negotiated by this session's own
      // McpServer instance first.
      final clientName =
          _serversBySessionId[extra.sessionId]?.server
              .getClientVersion()
              ?.name ??
          extra.clientInfo?.name ??
          'unknown';
      var progress = 0;
      Timer? progressTimer;
      var waitingMessage =
          'Waiting for approval in Serlink (up to 60 seconds).';
      void sendWaiting() {
        final token = extra.meta?['progressToken'];
        if (token == null || extra.signal.aborted) return;
        unawaited(
          extra
              .sendNotification(
                JsonRpcNotification(
                  method: Method.notificationsProgress,
                  params: {
                    'progressToken': token,
                    'progress': ++progress,
                    'message': waitingMessage,
                  },
                ),
              )
              .catchError((Object _) {}),
        );
      }

      final request = McpRequestContext(
        onApprovalFinished: () {
          progressTimer?.cancel();
          progressTimer = null;
        },
        onWaiting: () {
          waitingMessage =
              'Waiting for approval in Serlink (up to 60 seconds).';
          sendWaiting();
          progressTimer ??= Timer.periodic(
            const Duration(seconds: 10),
            (_) => sendWaiting(),
          );
        },
        onConnecting: () {
          waitingMessage =
              'Connecting in Serlink; SSH Agent authentication may '
              'require approval in your password manager (up to 120 seconds).';
          sendWaiting();
          progressTimer ??= Timer.periodic(
            const Duration(seconds: 10),
            (_) => sendWaiting(),
          );
        },
      );
      _requests[request] = server;
      final subscription = extra.signal.onAbort.listen((_) => request.cancel());
      if (extra.signal.aborted || !_wantRunning) request.cancel();
      var timedOut = false;
      final elapsed = Stopwatch()..start();
      var outcome = 'error';
      final history = ref.read(mcpActivityStoreProvider);
      String? currentGrant() => ref
          .read(mcpAuthorizationServiceProvider)
          .grants
          .where((g) => g.clientName == clientName)
          .firstOrNull
          ?.grantId;
      final partition = history?.unlockedVaultId;
      final grantAtStart = partition == null ? null : currentGrant();
      final ids = <String, String>{};
      String? failure;
      CallToolResult failed(
        String code, {
        String? reason,
        int? retriesRemaining,
      }) {
        final result = mcpToolError(
          code,
          reason: reason,
          retriesRemaining: retriesRemaining,
        );
        failure = result.structuredContent?['code'] as String?;
        return result;
      }

      try {
        final payload = await request.run(() async {
          request.checkActive();
          return run(clientName);
        });
        if (payload is Map) {
          for (final key in ['batchId', 'taskId', 'commandId', 'sessionId']) {
            if (payload[key] case final String value) ids[key] = value;
          }
        }
        outcome = payload is Map && payload['stoppedAt'] != null
            ? 'partial'
            : 'returned';
        return CallToolResult.fromContent([
          TextContent(text: jsonEncode(payload)),
        ]);
      } on McpApprovalException catch (error) {
        if (error.code == 'approval_timeout' && approvalCall != null) {
          if (extra.signal.aborted || !_wantRunning) {
            return failed('request_cancelled');
          }
          timedOut = true;
          final remaining = retries.record(
            clientName,
            approvalCall.tool,
            approvalCall.args,
            timedOut: true,
          );
          return failed(
            error.code,
            reason: error.reason,
            retriesRemaining: remaining,
          );
        }
        return failed(error.code, reason: error.reason);
      } on McpBridgeException catch (error) {
        return failed(error.code, reason: error.detail);
      } on SftpFailureException catch (error) {
        return failed(error.failure.code.id);
      } on FileSystemException {
        return failed('local_file_unavailable');
      } on Object {
        return failed('internal_error');
      } finally {
        // Fixed operation names and aggregate timing only. Never log client
        // arguments, snippet source, paths, output or transport credentials.
        _log(
          'mcp.tool',
          details: {
            'tool': toolName,
            'outcome': outcome,
            'elapsedMs': elapsed.elapsedMilliseconds,
          },
        );
        if (history != null &&
            ref.mounted &&
            toolName != 'serlink_history' &&
            partition != null &&
            partition == history.unlockedVaultId) {
          // Only verified session IDs, response IDs and public errors. Never
          // persist raw tool input, local paths or command/snippet text.
          final grant = request.authorizedGrantId ?? grantAtStart;
          if (toolName != 'serlink_batch_exec' &&
              toolName != 'serlink_batch_control') {
            if (request.authorizedHostId case final host?) ids['hostId'] = host;
            if (request.authorizedSessionId case final session?) {
              ids['sessionId'] = session;
            }
          }
          unawaited(
            history
                .save(
                  clientName: clientName,
                  grantId: grant ?? '',
                  kind: 'tool',
                  details: {
                    'tool': toolName,
                    'action': ?_activityAction(toolName, approvalCall?.args),
                    'outcome': outcome,
                    ...ids,
                    'error': ?failure,
                    'elapsedMs': elapsed.elapsedMilliseconds,
                  },
                )
                .catchError((Object _) {}),
          );
        }
        progressTimer?.cancel();
        await subscription.cancel();
        _requests.remove(request);
        if (!timedOut && approvalCall != null) {
          retries.record(
            clientName,
            approvalCall.tool,
            approvalCall.args,
            timedOut: false,
          );
        }
      }
    }

    void registerApprovalTool(
      String name,
      Future<Object?> Function(String clientName, Map<String, dynamic> args)
      run,
    ) {
      serlinkMcpTools[name]!.register(
        server,
        callback: (args, extra) => guard(
          name,
          (clientName) => run(clientName, args),
          extra,
          approvalCall: (tool: name, args: args),
        ),
      );
    }

    registerApprovalTool('serlink_history', bridge.history);
    registerApprovalTool(
      'serlink_list_snippets',
      (client, args) async => mcpListResult(
        await bridge.listSnippets(client),
        args,
        alwaysPage: true,
      ),
    );
    for (final item in {
      'get': AgentOperation.snippetRead,
      'create': AgentOperation.snippetCreate,
      'update': AgentOperation.snippetUpdate,
      'delete': AgentOperation.snippetDelete,
    }.entries) {
      registerApprovalTool(
        'serlink_${item.key}_snippet',
        (client, args) => bridge.editSnippet(client, item.value, args),
      );
    }
    registerApprovalTool('serlink_run_snippet', bridge.runSnippet);
    registerApprovalTool(
      'serlink_list_transfers',
      (client, args) async => mcpListResult(
        args['includeHistory'] == true
            ? await bridge.transferHistory(
                client,
                SessionId(args['sessionId'] as String),
              )
            : bridge.listTransfers(
                client,
                SessionId(args['sessionId'] as String),
              ),
        args,
        alwaysPage: true,
      ),
    );
    for (final action in ['pause', 'resume', 'retry', 'continue']) {
      registerApprovalTool(
        'serlink_transfer_$action',
        (client, args) => bridge.controlTransfer(
          client,
          SessionId(args['sessionId'] as String),
          TransferTaskId(args['taskId'] as String),
          action,
          sha256: args['sha256'] as String?,
        ),
      );
    }
    registerApprovalTool('serlink_sftp_manage', bridge.manageFile);
    registerApprovalTool('serlink_sftp_batch', bridge.transferBatch);
    registerApprovalTool(
      'serlink_reconnect_session',
      (client, args) =>
          bridge.reconnect(client, SessionId(args['sessionId'] as String)),
    );
    registerApprovalTool('serlink_local_forward', bridge.forward);
    registerApprovalTool('serlink_batch_exec', bridge.batchExec);
    registerApprovalTool('serlink_batch_control', bridge.batchControl);

    registerApprovalTool('serlink_list_hosts', (clientName, args) async {
      try {
        return mcpListResult(
          await bridge.describeHosts(clientName: clientName),
          args,
        );
      } on McpApprovalException {
        rethrow;
      } on McpBridgeException {
        rethrow;
      } on Object {
        throw const McpBridgeException('host_metadata_unavailable');
      }
    });

    registerApprovalTool('serlink_open_session', (clientName, args) async {
      final handle = await bridge.openSession(
        clientName: clientName,
        hostId: HostId(args['hostId'] as String),
        kind: AgentSessionKind.values.byName(
          args['kind'] as String? ?? 'terminal',
        ),
      );
      var screen = '';
      try {
        if (handle.kind == AgentSessionKind.terminal) {
          screen = await bridge.readScreen(
            clientName: clientName,
            sessionId: handle.sessionId,
          );
        }
      } on McpBridgeException {
        // Initial screen read is best-effort.
      }
      return {
        'sessionId': handle.sessionId.value,
        'hostId': handle.hostId.value,
        'state': handle.state.name,
        'kind': handle.kind.name,
        'borrowed': handle.borrowed,
        'screen': screen,
      };
    });

    registerApprovalTool(
      'serlink_list_connections',
      (clientName, _) => bridge.listConnections(clientName),
    );
    registerApprovalTool('serlink_attach_session', (clientName, args) async {
      final handle = await bridge.attachSession(
        clientName: clientName,
        sessionId: SessionId(args['sessionId'] as String),
      );
      return {
        'sessionId': handle.sessionId.value,
        'hostId': handle.hostId.value,
        'state': handle.state.name,
        'kind': handle.kind.name,
        'borrowed': handle.borrowed,
      };
    });

    serlinkMcpTools['serlink_sftp_list']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_sftp_list',
        (clientName) async => mcpListResult(
          await bridge.listSftp(
            clientName: clientName,
            sessionId: SessionId(args['sessionId'] as String),
            path: args['path'] as String,
          ),
          args,
        ),
        extra,
      ),
    );
    serlinkMcpTools['serlink_sftp_download']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_sftp_download',
        (clientName) => bridge.downloadSftp(
          itemKind: _transferKind(args),
          clientName: clientName,
          sessionId: SessionId(args['sessionId'] as String),
          remotePath: args['remotePath'] as String,
        ),
        extra,
      ),
    );
    registerApprovalTool(
      'serlink_sftp_upload',
      (clientName, args) => bridge.uploadSftp(
        itemKind: _transferKind(args),
        clientName: clientName,
        sessionId: SessionId(args['sessionId'] as String),
        localPath: args['localPath'] as String,
        remotePath: args['remotePath'] as String,
      ),
    );
    serlinkMcpTools['serlink_transfer_status']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_transfer_status',
        (clientName) => bridge.waitTransfer(
          clientName,
          SessionId(args['sessionId'] as String),
          TransferTaskId(args['taskId'] as String),
          args['waitMs'] as int? ?? 0,
        ),
        extra,
      ),
    );
    serlinkMcpTools['serlink_transfer_cancel']!.register(
      server,
      callback: (args, extra) =>
          guard('serlink_transfer_cancel', (clientName) async {
            await bridge.cancelTransfer(
              clientName: clientName,
              sessionId: SessionId(args['sessionId'] as String),
              taskId: TransferTaskId(args['taskId'] as String),
            );
            return {'ok': true};
          }, extra),
    );

    registerApprovalTool('serlink_exec', (clientName, args) async {
      final timeoutMs = args['timeoutMs'] as num?;
      final command = args['command'] as String;
      final sessionId = SessionId(args['sessionId'] as String);
      final mode = args['mode'] as String? ?? 'terminal';
      if (mode == 'job') {
        return _commandResponse(
          args,
          await bridge.startCommand(
            clientName: clientName,
            sessionId: sessionId,
            command: command,
            cwd: args['cwd'] as String?,
            wait: Duration(
              milliseconds: (timeoutMs?.toInt() ?? 1000).clamp(0, 30000),
            ),
            maxChars: (args['maxChars'] as num?)?.toInt() ?? 65536,
          ),
        );
      }
      if (mode != 'terminal') {
        throw const McpBridgeException('invalid_execution_mode');
      }
      if (utf8.encode(command).length > 8192) {
        throw const McpBridgeException(
          'command_requires_job_mode',
          'Resubmit the identical command with mode=job and an explicit cwd; terminal input has shell-dependent line limits',
        );
      }
      if (args['cwd'] != null) {
        throw const McpBridgeException('cwd_requires_job_mode');
      }
      final output = await bridge.execWithOutput(
        clientName: clientName,
        sessionId: sessionId,
        command: command,
        maxChars: (args['maxChars'] as num?)?.toInt() ?? 65536,
        timeout: Duration(
          milliseconds: (timeoutMs?.toInt() ?? 10000).clamp(500, 120000),
        ),
      );
      return _commandResponse(args, output);
    });

    serlinkMcpTools['serlink_list_commands']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_list_commands',
        (clientName) async => bridge.listCommands(
          clientName: clientName,
          sessionId: SessionId(args['sessionId'] as String),
        ),
        extra,
      ),
    );

    serlinkMcpTools['serlink_command_status']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_command_status',
        (clientName) async => _commandResponse(
          args,
          await bridge.commandStatus(
            clientName: clientName,
            sessionId: SessionId(args['sessionId'] as String),
            commandId: args['commandId'] as String,
            commandSource: args['view'] == 'command',
            cursor: (args['cursor'] as num?)?.toInt() ?? 0,
            maxChars: (args['maxChars'] as num?)?.toInt() ?? 65536,
            wait: Duration(
              milliseconds: ((args['waitMs'] as num?)?.toInt() ?? 1000).clamp(
                0,
                30000,
              ),
            ),
          ),
        ),
        extra,
      ),
    );
    serlinkMcpTools['serlink_command_cancel']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_command_cancel',
        (clientName) => bridge.cancelCommand(
          clientName: clientName,
          sessionId: SessionId(args['sessionId'] as String),
          commandId: args['commandId'] as String,
        ),
        extra,
      ),
    );
    serlinkMcpTools['serlink_command_release']!.register(
      server,
      callback: (args, extra) =>
          guard('serlink_command_release', (clientName) async {
            await bridge.releaseCommand(
              clientName: clientName,
              sessionId: SessionId(args['sessionId'] as String),
              commandId: args['commandId'] as String,
            );
            return {'ok': true};
          }, extra),
    );

    serlinkMcpTools['serlink_read_output']!.register(
      server,
      callback: (args, extra) => guard(
        'serlink_read_output',
        (clientName) => bridge.readOutput(
          clientName: clientName,
          sessionId: SessionId(args['sessionId'] as String),
          cursor: (args['cursor'] as num?)?.toInt() ?? 0,
          maxChars: (args['maxChars'] as num?)?.toInt() ?? 65536,
          wait: Duration(
            milliseconds: ((args['waitMs'] as num?)?.toInt() ?? 1000).clamp(
              0,
              30000,
            ),
          ),
        ),
        extra,
      ),
    );

    serlinkMcpTools['serlink_read_screen']!.register(
      server,
      callback: (args, extra) =>
          guard('serlink_read_screen', (clientName) async {
            final lines = args['lines'] as num?;
            final screen = await bridge.readScreen(
              clientName: clientName,
              sessionId: SessionId(args['sessionId'] as String),
              lines: lines?.toInt() ?? 50,
            );
            return {'screen': screen};
          }, extra),
    );

    registerApprovalTool('serlink_send_input', (clientName, args) async {
      await bridge.sendInput(
        clientName: clientName,
        sessionId: SessionId(args['sessionId'] as String),
        text: args['text'] as String,
      );
      return {'ok': true};
    });

    serlinkMcpTools['serlink_close_session']!.register(
      server,
      callback: (args, extra) =>
          guard('serlink_close_session', (clientName) async {
            await bridge.closeSession(
              SessionId(args['sessionId'] as String),
              clientName: clientName,
              keepConnection: args['keepConnection'] as bool? ?? false,
            );
            return {'ok': true};
          }, extra),
    );

    serlinkMcpTools['serlink_list_sessions']!.register(
      server,
      callback: (args, extra) =>
          guard('serlink_list_sessions', (clientName) async {
            return [
              for (final handle in bridge.sessionsFor(clientName))
                {
                  'sessionId': handle.sessionId.value,
                  'hostId': handle.hostId.value,
                  'state': handle.state.name,
                  'kind': handle.kind.name,
                  'borrowed': handle.borrowed,
                  'clientName': handle.clientName,
                  'openedAt': handle.openedAt.toUtc().toIso8601String(),
                },
            ];
          }, extra),
    );

    return server;
  }
}

TransferItemKind _transferKind(Map<String, dynamic> args) =>
    TransferItemKind.values.byName(args['itemKind'] as String? ?? 'file');

Map<String, Object?> _commandResponse(
  Map<String, dynamic> args,
  Map<String, Object?> response,
) {
  if (args['compact'] != true) return response;
  const fields = {
    'commandId',
    'state',
    'finished',
    'exitCode',
    'exitSignal',
    'output',
    'nextCursor',
    'hasMore',
    'outputTruncated',
    'completionKnown',
    'cancelRequested',
    'error',
  };
  return {
    for (final entry in response.entries)
      if (fields.contains(entry.key)) entry.key: entry.value,
  };
}

/// An operation name makes multi-action tools auditable. Never copy arbitrary
/// caller-provided fields or reuse the raw tool argument map.
String? _activityAction(String tool, Map<String, dynamic>? args) {
  final value = switch (tool) {
    'serlink_exec' => args?['mode'] ?? 'terminal',
    'serlink_sftp_batch' => args?['direction'],
    'serlink_batch_exec' => args?['preview'] == false ? 'run' : 'preview',
    'serlink_sftp_manage' ||
    'serlink_batch_control' ||
    'serlink_local_forward' => args?['action'],
    _ => null,
  };
  const labels = {
    'terminal',
    'job',
    'upload',
    'download',
    'run',
    'preview',
    'read',
    'sha256',
    'write',
    'mkdir',
    'rename',
    'chmod',
    'delete',
    'rmdir',
    'list',
    'status',
    'cancel',
    'release',
    'start',
    'stop',
  };
  return value is String && labels.contains(value) ? value : null;
}
