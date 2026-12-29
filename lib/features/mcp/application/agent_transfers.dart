part of 'agent_session_bridge.dart';

/// Enumerate metadata only before approval. Never follow links inside a tree
/// or discover more files after the user has approved the manifest.
class _UploadSource {
  _UploadSource(this.original, this.path, this.kind);
  final String original;
  final String path;
  final TransferItemKind kind;
  final files = <String, FileStat>{};
  final folders = <String>[];
  int bytes = 0;

  static Future<_UploadSource> inspect(
    String local,
    TransferItemKind kind,
    void Function() validate,
  ) async {
    try {
      AgentSessionBridge._checkReadSource(local);
      final path = await File(local).resolveSymbolicLinks();
      AgentSessionBridge._checkReadSource(path);
      final source = _UploadSource(local, path, kind);
      final stat = await FileStat.stat(path);
      if (kind == TransferItemKind.file) {
        if (stat.type != FileSystemEntityType.file) {
          throw const McpBridgeException('local_file_required');
        }
        source.files['payload'] = stat;
        source.bytes = stat.size;
      } else {
        if (stat.type != FileSystemEntityType.directory ||
            p.dirname(path) == path) {
          throw const McpBridgeException('invalid_local_path');
        }
        await for (final entry in Directory(
          path,
        ).list(recursive: true, followLinks: false)) {
          validate();
          McpRequestContext.current?.checkActive();
          AgentSessionBridge._checkReadSource(entry.path);
          final rel = p.relative(entry.path, from: path);
          if (source.files.length + source.folders.length >= 4096 ||
              entry is Link ||
              RegExp(r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]')
                  .hasMatch(rel)) {
            throw const McpBridgeException('invalid_upload_tree');
          }
          if (entry is Directory) {
            source.folders.add(rel);
            continue;
          }
          final info = await entry.stat();
          if (info.type != FileSystemEntityType.file) {
            throw const McpBridgeException('invalid_upload_tree');
          }
          source.files[rel] = info;
          source.bytes += info.size;
        }
      }
      return source;
    } on FileSystemException {
      throw const McpBridgeException('local_file_unavailable');
    }
  }

  Future<TransferUploadSnapshot> freeze(void Function() validate) async {
    final dir = await Directory.systemTemp.createTemp('serlink-mcp-upload-');
    Future<void> cleanup() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    }

    var accepted = false;
    try {
      await LocalFileSecurity.preparePrivateDirectory(dir);
      final isTree = kind == TransferItemKind.directory;
      final root = isTree
          ? await Directory(p.join(dir.path, 'payload')).create()
          : dir;
      for (final rel in folders) {
        validate();
        await Directory(p.join(root.path, rel)).create(recursive: true);
      }
      if (await File(original).resolveSymbolicLinks() != path) {
        throw const McpBridgeException('local_file_changed');
      }
      for (final entry in files.entries) {
        validate();
        final input = File(isTree ? p.join(path, entry.key) : path);
        final expected = entry.value;
        Future<void> check() async {
          final stat = await input.stat();
          if (stat.type != FileSystemEntityType.file ||
              stat.size != expected.size ||
              stat.modified != expected.modified ||
              stat.changed != expected.changed ||
              await input.resolveSymbolicLinks() != input.path) {
            throw const McpBridgeException('local_file_changed');
          }
        }

        await check();
        final copy = await input.copy(p.join(root.path, entry.key));
        await check();
        if (await copy.length() != expected.size) {
          throw const McpBridgeException('local_file_changed');
        }
        await copy.setLastModified(expected.modified);
      }
      validate();
      accepted = true;
      return (path: p.join(dir.path, 'payload'), dispose: cleanup);
    } on FileSystemException {
      throw const McpBridgeException('local_file_unavailable');
    } finally {
      if (!accepted) await cleanup();
    }
  }
}

extension AgentTransfers on AgentSessionBridge {
  Future<Map<String, Object?>> transferBatch(
    String client,
    Map<String, dynamic> args,
  ) async {
    final session = SessionId(args['sessionId'] as String);
    final connection = _requireSftp(client, session);
    final upload = args['direction'] == 'upload';
    final items = (args['items'] as List).cast<Map<String, dynamic>>();
    final destinations = <String>{};
    if (items.isEmpty || items.length > 16) {
      throw const McpBridgeException('invalid_arguments');
    }
    for (final item in items) {
      final path = item['remotePath'] as String;
      AgentSessionBridge._validateRemotePath(path);
      if (!destinations.add(p.posix.normalize(path)) ||
          upload != (item['localPath'] != null)) {
        throw const McpBridgeException('invalid_arguments');
      }
    }
    final accepted = <Map<String, Object?>>[];
    for (final item in items) {
      try {
        if (!identical(connection, _requireSftp(client, session))) {
          throw const McpBridgeException('session_not_attached');
        }
        final kind = TransferItemKind.values.byName(
          item['itemKind'] as String? ?? 'file',
        );
        final path = item['remotePath'] as String;
        accepted.add(
          upload
              ? await uploadSftp(
                  clientName: client,
                  sessionId: session,
                  localPath: item['localPath'] as String,
                  remotePath: path,
                  itemKind: kind,
                )
              : await downloadSftp(
                  clientName: client,
                  sessionId: session,
                  remotePath: path,
                  itemKind: kind,
                ),
        );
      } on Object catch (error) {
        if (accepted.isEmpty) rethrow;
        // The entire request must never become retryable after acceptance.
        _requireAuthorizedSession(client, session);
        return {
          'queued': accepted,
          'stoppedAt': accepted.length,
          'error': switch (error) {
            McpBridgeException(:final code) => code,
            McpApprovalException(:final code) => code,
            _ => 'internal_error',
          },
          'retryable': false,
        };
      }
    }
    return {'queued': accepted};
  }

  Future<void> _cancelTransfers([SessionId? session]) async {
    if (_transfers.isEmpty) return;
    final queue = _ref.read(transferQueueControllerProvider);
    final ids = <TransferTaskId>[
      for (final item in _transfers.entries)
        if (session == null || item.value == session) item.key,
    ];
    // Detach every queued item in the same turn before awaiting active streams.
    for (final id in ids) {
      _transfers.remove(id);
      _retried.remove(id);
    }
    await Future.wait([
      for (final id in ids) queue.cancel(id).catchError((Object _) {}),
    ]);
  }

  /// Recheck immediately before enqueue. The user can delete a task or
  /// clear the queue while a retry approval or local snapshot is pending.
  void _checkPreviousTransfer(TransferTaskId? id, _AgentSessionEntry entry) {
    if (id == null) return;
    final state = _ref.read(transferQueueControllerProvider).state;
    final parent = state.byId(id);
    if (parent == null ||
        parent.agentGrantId != entry.handle.grantId ||
        parent.sourceHostId != entry.handle.hostId) {
      throw const McpBridgeException('transfer_not_found');
    }
    if (!_retried.contains(id) ||
        state.tasks.any((item) => item.previousTaskId == id)) {
      throw const McpBridgeException('invalid_transfer_state');
    }
  }

  bool _recoverable(TransferTask task, _AgentSessionEntry entry) =>
      task.agentGrantId == entry.handle.grantId &&
      task.sourceHostId == entry.handle.hostId &&
      !_transfers.containsKey(task.id) &&
      const [
        TransferState.failed,
        TransferState.canceled,
        TransferState.completed,
      ].contains(task.state);

  Future<List<Map<String, Object?>>> transferHistory(
    String client,
    SessionId session,
  ) async {
    final entry = _requireAuthorizedSession(client, session);
    if (entry.handle.kind != AgentSessionKind.sftp) {
      throw const McpBridgeException('not_sftp_session');
    }
    final queue = _ref.read(transferQueueControllerProvider);
    await queue.restorePersistedTasks();
    McpRequestContext.current?.checkActive();
    if (!identical(_requireAuthorizedSession(client, session), entry)) {
      throw const McpBridgeException('session_not_attached');
    }
    final tasks = queue.state.tasks;
    final successors = {
      for (final task in tasks)
        if (task.previousTaskId != null &&
            task.agentGrantId == entry.handle.grantId &&
            task.sourceHostId == entry.handle.hostId)
          task.previousTaskId: task.id.value,
    };
    return [
      for (final task in tasks.reversed)
        if (_transfers[task.id] == session || _recoverable(task, entry))
          {
            ..._transferDetails(task),
            'historical': _transfers[task.id] != session,
            'successorTaskId': ?successors[task.id],
          },
    ];
  }

  List<Map<String, Object?>> listTransfers(String client, SessionId session) {
    _requireAuthorizedSession(client, session);
    final tasks = _ref.read(transferQueueControllerProvider).state.tasks;
    return [
      for (final task in tasks.reversed)
        if (_transfers[task.id] == session) _transferDetails(task),
    ];
  }

  Future<Map<String, Object?>> waitTransfer(
    String client,
    SessionId session,
    TransferTaskId id,
    int waitMs,
  ) async {
    Map<String, Object?> read() =>
        transferStatus(clientName: client, sessionId: session, taskId: id);
    final initial = read();
    if (waitMs <= 0 ||
        !const ['queued', 'running', 'paused'].contains(initial['state'])) {
      return initial;
    }
    final changed = Completer<void>();
    final queue = _ref.read(transferQueueControllerProvider);
    final subscription = queue.changes.listen((state) {
      final task = state.byId(id);
      if (!changed.isCompleted &&
          (task == null ||
              task.state.name != initial['state'] ||
              task.transferredBytes != initial['transferredBytes'])) {
        changed.complete();
      }
    });
    final request = McpRequestContext.current;
    try {
      await Future.any<void>([
        changed.future,
        if (request != null) request.cancelled,
      ]).timeout(
        Duration(milliseconds: waitMs.clamp(1, 30000)),
        onTimeout: () {},
      );
      request?.checkActive();
      return read();
    } finally {
      await subscription.cancel();
    }
  }

  Future<Map<String, Object?>> controlTransfer(
    String client,
    SessionId session,
    TransferTaskId id,
    String action, {
    String? sha256,
  }) async {
    final entry = _requireAuthorizedSession(client, session);
    final queue = _ref.read(transferQueueControllerProvider);
    final continuing = action == 'continue';
    if (continuing || action == 'retry') {
      final connection = _requireSftp(client, session);
      await queue.restorePersistedTasks();
      if (!identical(entry, _requireAuthorizedSession(client, session)) ||
          !identical(connection, _requireSftp(client, session))) {
        throw const McpBridgeException('session_not_attached');
      }
      final task = queue.state.byId(id);
      if (task == null ||
          (_transfers[id] != session && !_recoverable(task, entry))) {
        throw const McpBridgeException('transfer_not_found');
      }
      if (![
            TransferState.failed,
            TransferState.canceled,
          ].contains(task.state) ||
          _retried.contains(id) ||
          queue.state.tasks.any((item) => item.previousTaskId == id)) {
        throw const McpBridgeException('invalid_transfer_state');
      }
      final upload = task.direction == TransferDirection.upload;
      if (continuing) {
        if (task.itemKind != TransferItemKind.file ||
            connection is! SftpResumable) {
          throw const McpBridgeException('resume_unavailable');
        }
        if (upload
            ? sha256 != null
            : !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(sha256 ?? '')) {
          throw const McpBridgeException('invalid_arguments');
        }
      }
      _retried.add(id);
      try {
        if (continuing && !upload) {
          final root = await _downloadDirectory();
          final parent = Directory(p.dirname(task.localPath));
          if (p.dirname(parent.path) != p.normalize(root.path) ||
              !p.basename(parent.path).startsWith('Serlink-') ||
              await FileSystemEntity.type(parent.path, followLinks: false) !=
                  FileSystemEntityType.directory ||
              await FileSystemEntity.type(task.localPath, followLinks: false) !=
                  FileSystemEntityType.file) {
            throw const McpBridgeException('resume_unavailable');
          }
        }
        if (!identical(entry, _requireAuthorizedSession(client, session)) ||
            !identical(connection, _requireSftp(client, session)) ||
            queue.state.byId(id) != task) {
          throw const McpBridgeException('session_not_attached');
        }
        final partial = continuing
            ? (previousLocalPath: task.localPath, sha256: sha256?.toLowerCase())
            : null;
        final result = upload
            ? await uploadSftp(
                clientName: client,
                sessionId: session,
                localPath: task.localPath,
                remotePath: task.remotePath,
                itemKind: task.itemKind,
                previousTaskId: id,
                continuation: partial,
              )
            : await downloadSftp(
                clientName: client,
                sessionId: session,
                remotePath: task.remotePath,
                itemKind: task.itemKind,
                previousTaskId: id,
                continuation: partial,
              );
        return {...result, 'previousTaskId': id.value};
      } finally {
        _retried.remove(id);
      }
    }
    transferStatus(clientName: client, sessionId: session, taskId: id);
    final task = queue.state.byId(id)!;
    if (action == 'pause' && task.state == TransferState.running) {
      await queue.pause(id);
    } else if (action == 'resume' && task.state == TransferState.paused) {
      await queue.resume(id);
    } else {
      throw const McpBridgeException('invalid_transfer_state');
    }
    return transferStatus(clientName: client, sessionId: session, taskId: id);
  }
}
