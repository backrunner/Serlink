import 'dart:async';

import 'package:mcp_dart/mcp_dart.dart';
import 'package:serlink/features/mcp/domain/mcp_contract.dart';
import 'package:serlink/features/mcp/domain/mcp_tool_error.dart';

import 'app_connection.dart';

/// Both macOS packaging scripts pass the enclosing app's marketing version.
const serlinkMcpVersion = String.fromEnvironment(
  'SERLINK_APP_VERSION',
  defaultValue: 'dev',
);

/// Standalone stdio MCP server with a lazy connection to the desktop backend.
/// Initialization, discovery, ping and tool enumeration are all local. Only a
/// validated tool call can connect to or launch the app.
class SerlinkMcpRelay {
  SerlinkMcpRelay._(this._connection, this._log)
    : _localServer = McpServer(
        const Implementation(name: 'serlink', version: serlinkMcpVersion),
        options: const McpServerOptions(
          protocol: McpProtocol.stable,
          instructions: serlinkMcpInstructions,
        ),
      );

  final SerlinkAppConnection _connection;
  final McpServer _localServer;
  final void Function(String message) _log;
  final Completer<void> _doneCompleter = Completer<void>();
  bool _closed = false;

  /// Starts serving immediately, without reading discovery or contacting the
  /// app. The helper owns [connection] and closes it when the client leaves.
  static Future<SerlinkMcpRelay> start({
    required Transport clientSideTransport,
    required SerlinkAppConnection connection,
    void Function(String message)? log,
  }) async {
    final relay = SerlinkMcpRelay._(connection, log ?? ((_) {}));
    for (final tool in serlinkMcpTools.values) {
      tool.register(
        relay._localServer,
        callback: (args, extra) => relay._callTool(tool.name, args, extra),
      );
    }
    relay._localServer.server.onclose = () => unawaited(relay.close());
    // Unsupported requests are rejected locally by the SDK. Notifications
    // never establish a backend connection; this includes cancellations,
    // whose request ids belong to the client-facing protocol session.
    try {
      await relay._localServer.connect(clientSideTransport);
    } on Object {
      await relay.close();
      rethrow;
    }
    return relay;
  }

  Future<void> get done => _doneCompleter.future;

  Future<void> close() async {
    if (_closed) {
      return;
    }
    _closed = true;
    try {
      await _connection.close();
    } on Object {
      _log('serlink-mcp: error closing backend connection');
    }
    try {
      await _localServer.close();
    } on Object {
      _log('serlink-mcp: error closing helper');
    } finally {
      _doneCompleter.complete();
    }
  }

  Future<CallToolResult> _callTool(
    String name,
    Map<String, dynamic> args,
    RequestHandlerExtra extra,
  ) async {
    final McpClient remote;
    try {
      remote = await _connection.connect(
        _localServer.server.getClientVersion() ??
            extra.clientInfo ??
            const Implementation(
              name: 'serlink-mcp',
              version: serlinkMcpVersion,
            ),
      );
    } on TimeoutException {
      return mcpToolError('connect_timeout', reason: 'app_start_timeout');
    } on Object {
      return mcpToolError('app_unavailable');
    }

    final progressToken = extra.meta?['progressToken'];
    try {
      // Preserve request metadata and progress tokens across the two protocol
      // sessions. The SDK assigns fresh request ids on the backend connection.
      final result = await remote.request(
        JsonRpcRequest(
          id: extra.requestId,
          method: Method.toolsCall,
          params: {'name': name, 'arguments': args},
          meta: extra.meta,
        ),
        CallToolResult.fromJson,
        RequestOptions(
          // Allow the maximum ten-minute command approval plus access,
          // connection and output waits. Client cancellation still propagates.
          signal: extra.signal,
          timeout: const Duration(minutes: 15),
          maxTotalTimeout: const Duration(minutes: 15),
          onprogress: progressToken == null
              ? null
              : (progress) {
                  unawaited(
                    extra
                        .sendNotification(
                          JsonRpcNotification(
                            method: Method.notificationsProgress,
                            params: {
                              'progressToken': progressToken,
                              'progress': progress.progress,
                              if (progress.total != null)
                                'total': progress.total,
                              if (progress.message != null)
                                'message': progress.message,
                            },
                          ),
                        )
                        .catchError((Object _) {
                          _log('serlink-mcp: failed to forward progress');
                        }),
                  );
                },
        ),
      );
      if (!result.isError) return result;
      // A separately installed desktop backend may still send free-form
      // exceptions. Only preserve known codes, never forward its raw error.
      final fields = result.structuredContent;
      if (fields?['code'] case final String code) {
        final reason = fields?['reason'];
        final remaining = fields?['retriesRemaining'];
        return mcpToolError(
          code,
          reason: reason is String ? reason : null,
          retriesRemaining: fields?['retryable'] == true && remaining is int
              ? remaining
              : 0,
        );
      }
      if (result.content case [TextContent(:final text)]) {
        if (!result.hasStructuredContent && text == 'approval_timeout') {
          // Older servers delegate the entire retry count to the caller.
          return result;
        }
        final parts = text.split(': ');
        final safe = mcpToolError(
          parts.first,
          reason: parts.elementAtOrNull(1),
        );
        // Keep the wire representation and metadata of legacy bare codes.
        if (!result.hasStructuredContent &&
            safe.structuredContent!['code'] == text) {
          return result;
        }
        return safe;
      }
      return mcpToolError('internal_error');
    } on Object {
      if (extra.signal.aborted) return mcpToolError('request_cancelled');
      try {
        await _connection.invalidate(remote);
      } on Object {
        _log('serlink-mcp: failed to close the lost backend connection');
      }
      return mcpToolError('app_connection_lost');
    }
  }
}
