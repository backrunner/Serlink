part of 'agent_session_bridge.dart';

class _BatchRun {
  _BatchRun(this.grant, this.generation, this.targets, this.pauseRevision);
  final int pauseRevision;
  final AgentGrant grant;
  final int generation;
  final List<({HostId host, SessionId? session})> targets;
  final id = const Uuid().v4();
  final pending = <McpRequestContext>{};
  final jobs = <McpCommandJob>{};
  final opened = <_AgentSessionEntry>{};
  final done = Completer<void>();
  int completedCount = 0;
  var progress = Completer<void>();

  void targetFinished() {
    completedCount++;
    progress.complete();
    progress = Completer<void>();
  }

  late final rows = [
    for (final target in targets)
      <String, Object?>{
        'hostId': target.host.value,
        'state': 'queued',
        if (target.session != null) 'sessionId': target.session!.value,
      },
  ];
  bool stopped = false;
  void cancel() {
    stopped = true;
    for (final request in pending.toList()) {
      request.cancel();
    }
    for (final job in jobs) {
      if (!job.finished) unawaited(job.cancel());
    }
  }

  Map<String, Object?> describe() => {
    'batchId': id,
    'dispatchFinished': done.isCompleted,
    'completedCount': completedCount,
    'stopped': stopped,
    'targets': [
      for (final row in rows) {...row},
    ],
  };
}

extension AgentBatches on AgentSessionBridge {
  Future<Map<String, Object?>> batchExec(
    String client,
    Map<String, dynamic> args,
  ) async {
    final pauseRevision = _pauseRevision;
    final generation = _requireUnlockedVault().unlockGeneration;
    final grant = await _ensureDiscovery(client);
    final hostIds = (args['hostIds'] as List?)?.cast<String>();
    final sessionIds = (args['sessionIds'] as List?)?.cast<String>();
    final ids = hostIds ?? sessionIds;
    if ((hostIds != null && sessionIds != null) ||
        ids == null ||
        ids.isEmpty ||
        ids.length > 16 ||
        ids.toSet().length != ids.length) {
      throw const McpBridgeException('invalid_arguments');
    }
    final hosts = {
      for (final host in await listHosts()) host.id: host.displayName,
    };
    final targets = <({HostId host, SessionId? session})>[];
    final entries = <_AgentSessionEntry>[];
    for (final id in ids) {
      final session = sessionIds == null ? null : SessionId(id);
      final entry = session == null
          ? null
          : _requireAuthorizedSession(client, session);
      if (entry != null) {
        _requireConnectedPane(session!);
        entries.add(entry);
      }
      final host = entry?.handle.hostId ?? HostId(id);
      if (!hosts.containsKey(host) ||
          !grant.covers(host, _now(), sessionId: session)) {
        throw const McpBridgeException('host_not_found');
      }
      if (targets.any((t) => t.host == host)) {
        throw const McpBridgeException('invalid_arguments');
      }
      targets.add((host: host, session: session));
    }
    // After launch a persisted pause may exist before this bridge has any
    // sessions. Resolve every target before starting even the first worker.
    final available = hostAvailable;
    if (available != null) {
      for (final target in targets) {
        _checkHostAvailable(target.host, pauseRevision);
        if (!await available(target.host)) {
          throw const McpBridgeException('authorization_required');
        }
      }
    }
    final run = _BatchRun(grant, generation, targets, pauseRevision);
    void validate() {
      _checkBatch(run);
      for (final entry in entries) {
        if (!identical(_sessions[entry.handle.sessionId], entry)) {
          throw const McpBridgeException('session_not_found');
        }
      }
    }

    validate();
    final preview = [
      for (final target in targets)
        {
          'hostId': target.host.value,
          'displayName': hosts[target.host],
          if (target.session != null) 'sessionId': target.session!.value,
        },
    ];
    if (args['preview'] != false) return {'preview': true, 'targets': preview};
    final command = args['command'] as String;
    final concurrency = (args['concurrency'] as int? ?? 2).clamp(1, 4);
    final cwd = args['cwd'] as String?;
    final stop = args['stopOnFailure'] as bool? ?? true;
    // Reject a blocked batch before prompting or opening any target. Each
    // worker rechecks policy and grant state when its turn arrives.
    _checkLocalBlocks(command, cwd: cwd);
    if (_batchRuns.length >= 16) throw const McpBridgeException('batch_limit');
    await _approveOperation(
      client,
      AgentOperation.batch,
      [
        for (final item in preview) jsonEncode(item),
        if (cwd != null) jsonEncode({'cwd': cwd}),
        jsonEncode({'concurrency': concurrency, 'stopOnFailure': stop}),
        command,
      ].join('\n'),
      validate,
    );
    if (_batchRuns.length >= 16) throw const McpBridgeException('batch_limit');
    await _saveBatch(run, initial: true);
    McpRequestContext.current?.checkActive();
    validate();
    if (_batchRuns.length >= 16) throw const McpBridgeException('batch_limit');
    _observeOutputLifecycle();
    _batchRuns[run.id] = run;
    // New request contexts ensure each pending approval has its own validator.
    // All submission paths still pass through startCommand and its policy.
    var next = 0;
    Future<void> worker() async {
      while (!run.stopped && next < targets.length) {
        final index = next++;
        final target = targets[index];
        final row = run.rows[index];
        final request = McpRequestContext();
        run.pending.add(request);
        try {
          await request.run(() async {
            validate();
            row['state'] = 'starting';
            var session = target.session;
            if (session == null) {
              final handle = await openSession(
                clientName: client,
                hostId: target.host,
              );
              session = handle.sessionId;
              row['sessionId'] = session.value;
              run.opened.add(_requireAuthorizedSession(client, session));
            }
            request.checkActive();
            validate();
            final page = await _startJob(
              clientName: client,
              sessionId: session,
              command: command,
              batchId: run.id,
              accepted: (job) {
                run.jobs.add(job);
                row['commandId'] = job.id;
                row['state'] = 'running';
                // Preserve the command ID even if the app closes mid-batch.
                unawaited(_saveBatch(run));
              },
              cwd: cwd,
              wait: Duration.zero,
              maxChars: 1,
            );
            final id = page['commandId']! as String;
            final job = _commandJobs[id];
            if (job == null) {
              throw const McpBridgeException('command_not_found');
            }
            if (run.stopped && request.isCancelled) await job.cancel();
            await job.settled;
            row['state'] = job.finished ? job.state : 'unknown';
            row['exitCode'] = job.exitCode;
            if (job.failure != null) row['error'] = job.failure;
            if (stop && (job.failure != null || job.exitCode != 0)) {
              run.stopped = true;
            }
          });
        } on Object catch (error) {
          if (row['commandId'] != null && request.isCancelled) {
            for (final active in run.jobs.where(
              (job) => job.id == row['commandId'],
            )) {
              await active.cancel();
            }
          }
          row['state'] = row['commandId'] == null ? 'error' : 'unknown';
          row['error'] = switch (error) {
            McpBridgeException(:final code) => code,
            McpApprovalException(:final code) => code,
            _ => 'internal_error',
          };
          if (stop ||
              error is McpApprovalException ||
              const {
                'command_denied',
                'command_blocked',
                'authorization_denied',
                'authorization_required',
                'vault_locked',
              }.contains(row['error'])) {
            run.stopped = true;
          }
        } finally {
          run.pending.remove(request);
          run.targetFinished();
          unawaited(_saveBatch(run));
        }
      }
    }

    unawaited(
      Future.wait([for (var i = 0; i < concurrency; i++) worker()])
          .then<void>((_) {
            for (final row in run.rows) {
              if (row['state'] == 'queued') row['state'] = 'skipped';
            }
            run.done.complete();
            unawaited(_saveBatch(run));
          }),
    );
    return run.describe();
  }

  void _checkBatch(_BatchRun run) {
    _checkBatchOwner(run);
    for (final target in run.targets) {
      _checkHostAvailable(target.host, run.pauseRevision);
    }
  }

  // A takeover permanently fences submissions and output from this batch.
  // Its owner can still check completion, cancel and release its resources.
  void _checkBatchOwner(_BatchRun run) {
    if (_disposed ||
        _requireUnlockedVault().unlockGeneration != run.generation ||
        !_authorization.isValid(run.grant)) {
      throw const McpBridgeException('authorization_required');
    }
  }

  Future<Object> batchControl(String client, Map<String, dynamic> args) async {
    _requireUnlockedVault();
    if (args['action'] == 'list') {
      return [
        for (final run in _batchRuns.values)
          if (run.grant.clientName == client &&
              _authorization.isValid(run.grant))
            run.describe(),
      ];
    }
    final run = _batchRuns[args['batchId']];
    if (run == null || run.grant.clientName != client) {
      throw const McpBridgeException('batch_not_found');
    }
    _checkBatchOwner(run);
    switch (args['action']) {
      case 'cancel':
        run.cancel();
      case 'release':
        if (!run.done.isCompleted ||
            run.jobs.any(
              (job) => !job.finished && _commandJobs.containsKey(job.id),
            )) {
          throw const McpBridgeException('command_still_running');
        }
        _batchRuns.remove(run.id);
        for (final job in run.jobs) {
          if (identical(_commandJobs[job.id], job)) {
            await releaseCommand(
              clientName: client,
              sessionId: job.sessionId,
              commandId: job.id,
            );
          }
        }
        for (final entry in run.opened) {
          final session = entry.handle.sessionId;
          if (identical(_sessions[session], entry) &&
              !_commandJobs.values.any((job) => job.sessionId == session)) {
            await closeSession(session, clientName: client);
          }
        }
        return {'released': true};
      case 'status':
        final output = args['includeOutput'] == true;
        if (output) _checkBatch(run);
        final request = McpRequestContext.current;
        final wait = (args['waitMs'] as int? ?? 0).clamp(0, 30000);
        final after = args['afterCompleted'] as int?;
        if (after != null && (after < 0 || after > run.completedCount)) {
          throw const McpBridgeException('invalid_arguments');
        }
        if (wait > 0 &&
            !run.done.isCompleted &&
            (after == null || after == run.completedCount)) {
          await Future.any<void>([
            run.done.future,
            if (after != null) run.progress.future,
            if (request != null) request.cancelled,
          ]).timeout(Duration(milliseconds: wait), onTimeout: () {});
        }
        request?.checkActive();
        _checkBatchOwner(run);
        if (!identical(_batchRuns[run.id], run)) {
          throw const McpBridgeException('batch_not_found');
        }
        if (output) {
          _checkBatch(run);
          // Freeze the header and rows together. Other workers can advance
          // while the first output page is being decrypted.
          final snapshot = run.describe();
          final results = <Map<String, Object?>>[];
          for (final row
              in (snapshot['targets'] as List).cast<Map<String, Object?>>()) {
            final job = _commandJobs[row['commandId']];
            if (job == null) {
              results.add({
                ...row,
                if (row['commandId'] != null) 'outputUnavailable': true,
              });
              continue;
            }
            final page = await commandStatus(
              clientName: client,
              sessionId: job.sessionId,
              commandId: job.id,
              maxChars: (args['maxChars'] as int? ?? 2048).clamp(1, 4096),
            );
            results.add({
              ...row,
              for (final key in [
                'output',
                'nextCursor',
                'hasMore',
                'outputTruncated',
              ])
                key: page[key],
            });
          }
          _checkBatch(run);
          return {...snapshot, 'targets': results};
        }
      default:
        throw const McpBridgeException('invalid_arguments');
    }
    return run.describe();
  }
}
