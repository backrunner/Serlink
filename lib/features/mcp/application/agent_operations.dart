part of 'agent_session_bridge.dart';

extension AgentOperations on AgentSessionBridge {
  Future<void> _approveOperation(
    String client,
    AgentOperation operation,
    String details,
    void Function() validate,
  ) async {
    final modal = _securityModalService;
    if (modal is! AgentOperationApproval) {
      throw const McpBridgeException('approval_unavailable');
    }
    final request = McpRequestContext.current;
    request?.checkActive();
    validate();
    final decision = await (modal as AgentOperationApproval).confirmOperation(
      clientName: client,
      action: operation,
      details: details,
    );
    request?.checkActive();
    validate();
    if (decision != AgentAccessDecision.allow) {
      throw const McpBridgeException('operation_denied');
    }
  }

  Future<Map<String, Object?>> manageFile(
    String client,
    Map<String, dynamic> args,
  ) async {
    final session = SessionId(args['sessionId'] as String);
    final action = args['action'] as String;
    final path = args['path'] as String;
    final dest = args['destination'] as String?;
    final contents = args['text'] as String?;
    final mode = args['mode'] as String?;
    final expected = (args['sha256'] as String?)?.toLowerCase();
    for (final name in [path, ?dest]) {
      AgentSessionBridge._validateRemotePath(name);
      if (name == '/' ||
          p.posix.normalize(name) != name ||
          RegExp(r'[\u202a-\u202e\u2066-\u2069]').hasMatch(name)) {
        throw const McpBridgeException('invalid_remote_path');
      }
    }
    final access = _SftpAccess(this, client, session);
    final connection = access.connection;
    final validate = access.check;
    final operation = switch (action) {
      'read' => AgentOperation.fileRead,
      'write' when contents != null && utf8.encode(contents).length <= 65536 =>
        AgentOperation.fileWrite,
      'mkdir' => AgentOperation.fileMkdir,
      'rename' when dest != null && dest != path => AgentOperation.fileRename,
      'chmod' when mode != null && RegExp(r'^[0-7]{3}$').hasMatch(mode) =>
        AgentOperation.fileChmod,
      'delete' => AgentOperation.fileDelete,
      'rmdir' => AgentOperation.fileRmdir,
      'sha256' => null,
      _ => throw const McpBridgeException('invalid_arguments'),
    };
    if (expected != null && action != 'rename' && action != 'sha256') {
      throw const McpBridgeException('invalid_arguments');
    }
    if (action == 'read' || action == 'sha256' || expected != null) {
      AgentSessionBridge._checkReadSource(path);
    }
    // Only explicitly selected metadata may leave the device for review.
    final maxBytes = action == 'read'
        ? (args['maxBytes'] as int? ?? 16384).clamp(1, 65536)
        : null;
    final atomic = args['atomic'] == true;
    await access.approve(
      {
        'action': action,
        'remotePath': path,
        'maxBytes': ?maxBytes,
        if (action == 'rename') ...{
          'destination': dest!,
          'atomic': atomic,
          'verifyChecksum': expected != null,
        },
        if (action == 'chmod') 'mode': mode!,
        if (action == 'write') 'sizeBytes': utf8.encode(contents!).length,
      },
      confirm: operation == null
          ? null
          : () {
              final details = [
                access.entry.hostDisplayName,
                path,
                if (action == 'rename') '→ $dest',
                if (action == 'chmod') mode!,
                if (action == 'write') contents!,
                if (expected != null) 'SHA-256  $expected',
              ].join('\n');
              return _approveOperation(client, operation, details, validate);
            },
    );
    await access.revalidate();
    validate();
    if (action == 'sha256' || expected != null || atomic) {
      if (connection is! SftpVerification) {
        throw const McpBridgeException('sftp_unsupported');
      }
      final verified = connection as SftpVerification;
      if (atomic &&
          (action != 'rename' ||
              expected == null ||
              !await verified.supportsAtomicRename)) {
        throw const McpBridgeException('sftp_unsupported');
      }
      validate();
      final hash = await verified.sha256(path, validate);
      validate();
      if (expected != null && hash != expected) {
        throw const McpBridgeException('checksum_mismatch');
      }
      if (action == 'sha256') return {'sha256': hash};
      await access.revalidate();
    }
    validate();
    switch (operation) {
      case AgentOperation.fileRead:
        final preview = await connection.readTextPreview(
          path,
          maxBytes: maxBytes!,
        );
        validate();
        return {
          'isText': preview.isText,
          'truncated': preview.truncated,
          'bytesRead': preview.bytesRead,
          if (preview.isText) 'text': preview.text,
        };
      case AgentOperation.fileWrite:
        await connection.writeTextFile(path, contents!);
      case AgentOperation.fileMkdir:
        await connection.mkdir(path);
      case AgentOperation.fileRename:
        await connection.rename(path, dest!);
      case AgentOperation.fileChmod:
        await connection.chmod(path, SftpPermissions.fromOctal(mode!));
      case AgentOperation.fileDelete:
        await connection.deleteFile(path);
      case AgentOperation.fileRmdir:
        await connection.deleteDirectory(path, recursive: false);
      default:
        throw const McpBridgeException('invalid_arguments');
    }
    return {'ok': true, 'action': action};
  }

  Future<Map<String, Object?>> reconnect(
    String client,
    SessionId session,
  ) async {
    final entry = _requireAuthorizedSession(client, session);
    final gen = _requireUnlockedVault().unlockGeneration;
    void validate() {
      if (gen != _requireUnlockedVault().unlockGeneration ||
          !identical(entry, _requireAuthorizedSession(client, session))) {
        throw const McpBridgeException('authorization_required');
      }
      if (![
        AgentSessionState.failed,
        AgentSessionState.disconnected,
      ].contains(entry.handle.state)) {
        throw const McpBridgeException('session_in_use');
      }
    }

    await _approveOperation(
      client,
      AgentOperation.reconnect,
      entry.hostDisplayName,
      validate,
    );
    final controller = _ref.read(workspaceTabControllerProvider.notifier);
    if (entry.handle.kind == AgentSessionKind.sftp) {
      controller.reconnect(entry.tabId);
    } else {
      final content = _ref
          .read(workspaceTabControllerProvider)
          .tabs
          .firstWhere((t) => t.id == entry.tabId)
          .content;
      final panes = switch (content) {
        TerminalTabContent(:final panes) => panes,
        LocalTerminalTabContent(:final panes) => panes,
        _ => throw const McpBridgeException('session_not_found'),
      };
      final index = panes.indexWhere((p) => p.sessionId == session);
      if (index < 0) throw const McpBridgeException('session_not_found');
      controller.reconnectTerminalPane(entry.tabId, index);
    }
    final deadline = _now().add(attachTimeout);
    while (true) {
      McpRequestContext.current?.checkActive();
      if (!identical(entry, _requireAuthorizedSession(client, session)) ||
          gen != _requireUnlockedVault().unlockGeneration) {
        throw const McpBridgeException('authorization_required');
      }
      if (entry.handle.state == AgentSessionState.connected) {
        return {'sessionId': session.value, 'state': 'connected'};
      }
      final failure = _paneFailure(entry.tabId, session);
      if (failure != null) {
        throw McpBridgeException(
          'connect_failed',
          mcpConnectionReason(failure),
        );
      }
      if (!_now().isBefore(deadline)) {
        throw const McpBridgeException('connect_timeout');
      }
      await Future<void>.delayed(attachPollInterval);
    }
  }

  void _releaseForward(_AgentSessionEntry entry) {
    if (entry.forward == null) return;
    entry.forward = null;
    unawaited(
      _ref
          .read(sshSessionServiceProvider)
          .stopLocalForward(sessionId: entry.handle.sessionId)
          .catchError((Object _) {}),
    );
  }

  Future<Map<String, Object?>> forward(
    String client,
    Map<String, dynamic> args,
  ) async {
    final session = SessionId(args['sessionId'] as String);
    final entry = _requireAuthorizedSession(client, session);
    final gen = _requireUnlockedVault().unlockGeneration;
    _observeOutputLifecycle();
    final epoch = entry.inputGeneration;
    void validate() {
      McpRequestContext.current?.checkActive();
      if (gen != _requireUnlockedVault().unlockGeneration ||
          entry.inputGeneration != epoch ||
          !identical(entry, _requireAuthorizedSession(client, session)) ||
          entry.handle.borrowed) {
        throw const McpBridgeException('authorization_required');
      }
      _requireConnectedPane(session);
    }

    validate();
    final service = _ref.read(sshSessionServiceProvider);
    if (entry.forwardPending) throw const McpBridgeException('session_in_use');
    entry.forwardPending = true;
    try {
      switch (args['action']) {
        case 'start':
          final local = args['localPort'] as int?;
          final remote = args['remotePort'] as int?;
          if (local == null ||
              remote == null ||
              local < 1024 ||
              local > 65535 ||
              remote < 1 ||
              remote > 65535) {
            throw const McpBridgeException('invalid_arguments');
          }
          if (entry.forward != null) {
            throw const McpBridgeException('session_in_use');
          }
          await _approveOperation(
            client,
            AgentOperation.forward,
            '${entry.hostDisplayName}\n127.0.0.1:$local → 127.0.0.1:$remote',
            validate,
          );
          await service.startLocalForward(
            sessionId: session,
            localPort: local,
            remoteHost: '127.0.0.1',
            remotePort: remote,
          );
          try {
            validate();
            entry.forward = (local: local, remote: remote);
          } on Object {
            await service.stopLocalForward(sessionId: session);
            rethrow;
          }
        case 'stop':
          if (entry.forward != null) {
            await service.stopLocalForward(sessionId: session);
          }
          entry.forward = null;
        case 'status':
          break;
        default:
          throw const McpBridgeException('invalid_arguments');
      }
      return {
        'active': entry.forward != null,
        'localPort': entry.forward?.local,
        'remotePort': entry.forward?.remote,
      };
    } finally {
      entry.forwardPending = false;
    }
  }
}
