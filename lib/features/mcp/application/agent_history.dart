part of 'agent_session_bridge.dart';

extension AgentHistory on AgentSessionBridge {
  Future<Map<String, Object?>> history(
    String client,
    Map<String, dynamic> args,
  ) async {
    final generation = _requireUnlockedVault().unlockGeneration;
    final grant = await _ensureDiscovery(client);
    final store = _ref.read(mcpActivityStoreProvider);
    if (store == null) throw const McpBridgeException('history_unavailable');
    final Map<String, Object?> result;
    try {
      result = await store.page(
        grantId: grant.grantId,
        kind: args['kind'] as String?,
        id: args['id'] as String?,
        before: args['cursor'] as int?,
        limit: args['limit'] as int? ?? 30,
      );
    } on Object {
      throw const McpBridgeException('history_unavailable');
    }
    McpRequestContext.current?.checkActive();
    if (_requireUnlockedVault().unlockGeneration != generation ||
        !_authorization.isValid(grant)) {
      throw const McpBridgeException('authorization_required');
    }
    // An unconfirmed receipt is ambiguous after restart. Never infer success
    // or present an old session ID as authority to resume remote execution.
    for (final row in (result['items'] as List).cast<Map<String, Object?>>()) {
      if (row['kind'] == 'command') {
        final job = _commandJobs[row['id']];
        row['live'] = job != null;
        if (job != null) row.addAll(_commandOutcome(job));
      } else if (row['kind'] == 'batch') {
        final run = _batchRuns[row['id']];
        row['live'] = run != null;
        if (run != null) row.addAll(run.describe());
      }
    }
    return result;
  }

  Map<String, Object?> _commandOutcome(McpCommandJob job) => {
    'state': !job.finished && identical(_commandJobs[job.id], job)
        ? 'running'
        : !job.finished || job.exitCode == null
        ? 'unknown'
        : job.state,
    'exitCode': job.exitCode,
    if (job.failure != null) 'error': job.failure,
    if (job.cancelRequested) 'cancelRequested': true,
    if (job.finishedAt != null) 'finishedAt': job.finishedAt!.toIso8601String(),
  };

  Future<void> _saveReceipt({
    required String client,
    required String grantId,
    required String id,
    required String kind,
    required Map<String, Object?> details,
    required int generation,
    bool initial = false,
  }) async {
    try {
      if (_disposed || _requireUnlockedVault().unlockGeneration != generation) {
        if (initial) throw const McpBridgeException('vault_locked');
        return;
      }
      final store = _ref.read(mcpActivityStoreProvider);
      if (store == null) return;
      await store.save(
        grantId: grantId,
        clientName: client,
        kind: kind,
        id: id,
        details: details,
      );
    } on Object {
      if (initial) throw const McpBridgeException('history_unavailable');
      // Never turn an accepted command into a retryable tool failure. The
      // pre-dispatch receipt remains unknown if its final update was lost.
    }
  }

  Future<void> _saveBatch(_BatchRun run, {bool initial = false}) =>
      _saveReceipt(
        client: run.grant.clientName,
        grantId: run.grant.grantId,
        id: run.id,
        kind: 'batch',
        generation: run.generation,
        initial: initial,
        details: {
          ...run.describe(),
          'state': run.done.isCompleted ? 'finished' : 'unknown',
          'targets': [
            for (final row in run.rows)
              {
                ...row,
                if (const {
                  'starting',
                  'running',
                  'queued',
                  'closed',
                }.contains(row['state']))
                  'state': 'unknown',
              },
          ],
        },
      );
}
