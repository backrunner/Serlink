import 'dart:async';

import '../../../core/ids/entity_id.dart';
import '../../mcp/application/command_decision_guard.dart';
import '../../mcp/application/mcp_request_context.dart';
import '../../mcp/data/command_risk_policy.dart';
import '../../security/application/security_modal_service.dart';
import '../data/watch_connection.dart';
import '../data/watch_ledger.dart';
import '../data/watch_planner.dart';
import '../domain/watch_plan.dart';
import '../domain/watch_protocol.dart';
import 'watch_job.dart';
import 'watch_terminal.dart';
import 'watch_tunnel.dart';

class _Review implements RemoteCommandReview {
  _Review(
    this.data,
    this.onFinish,
    this.validate,
    this.expired,
    this.lifetime,
  ) {
    _timer = Timer(lifetime, () => withdraw(reason: ReviewClosure.timedOut));
  }

  final WatchJson data;
  final void Function(_Review, WatchOutcome) onFinish;
  final void Function() validate;
  final bool Function() expired;
  final Duration lifetime;
  final _decision = Completer<bool>();
  late final Timer _timer;
  bool _reminded = false;
  bool timedOut = false;

  @override
  Future<bool> get answer => _decision.future;

  // One reminder for a request with enough time to act. The normal MCP
  // minute includes the time already spent queuing and opening its dialog.
  bool takeReminder(DateTime now) {
    if (_reminded || _decision.isCompleted || lifetime.inSeconds < 45) {
      return false;
    }
    final left = (data['deadline'] as int) - now.millisecondsSinceEpoch;
    if (left > 30000 || left < 10000) return false;
    _reminded = true;
    return true;
  }

  @override
  void withdraw({ReviewClosure reason = ReviewClosure.cancelled}) {
    if (_decision.isCompleted) return;
    final outcome = switch (reason) {
      ReviewClosure.approvedOnMac => WatchOutcome.approved,
      ReviewClosure.deniedOnMac => WatchOutcome.declined,
      ReviewClosure.timedOut => WatchOutcome.expired,
      ReviewClosure.cancelled =>
        expired() ? WatchOutcome.expired : WatchOutcome.stopped,
    };
    // A dialog outcome is metadata only. Withdrawal always closes the
    // remote answer as false, including when the Mac approved locally.
    _finish(false, outcome);
  }

  void decide(bool allow) =>
      _finish(allow, allow ? WatchOutcome.approved : WatchOutcome.declined);

  void _finish(bool allow, WatchOutcome outcome) {
    if (_decision.isCompleted) return;
    _timer.cancel();
    timedOut = outcome == WatchOutcome.expired;
    onFinish(this, outcome);
    _decision.complete(allow);
  }
}

typedef WatchChanged = void Function({bool alert, bool reset});

/// The only owner of a Mac execution lease. There is no API to create,
/// widen, renew or persist a lease from a network message.
class WatchEngine {
  WatchEngine({
    required this.connect,
    required this.ledger,
    required this.guard,
    required this.planner,
    required this.changed,
    required this.canEnroll,
    required this.pauseMcp,
    required this.resumeMcp,
    this.persistPause,
    this.openTunnel,
    this.remind,
    DateTime Function()? clock,
    CommandRiskPolicy? risk,
  }) : _now = clock ?? DateTime.now,
       _policy = risk ?? CommandRiskPolicy();

  final WatchTunnel Function(String id)? openTunnel;
  WatchTunnel? _tunnel;
  final WatchConnect connect;
  final WatchLedger ledger;
  final CommandDecisionGuard guard;
  final WatchPlanner planner;
  final WatchChanged changed;
  final void Function(String reviewId)? remind;
  final bool Function() canEnroll;
  final void Function(HostId) pauseMcp, resumeMcp;
  final Future<void> Function(HostId host, bool paused)? persistPause;
  final DateTime Function() _now;
  final CommandRiskPolicy _policy;
  WatchPlan? _plan;
  WatchPlan? get plan => _plan;
  WatchConnection? _connection;
  Completer<void>? _cancel;
  Timer? _timer;
  int _generation = 0;
  int _operation = 0;
  int _mcpRevision = 0;
  WatchJob? _job;
  _Review? _review;
  final _elapsed = Stopwatch();
  DateTime? _start, _end, _next, _activeUntil;
  Duration? _activeLimit;
  bool _arming = false;
  bool _busy = false;
  bool _manual = false;
  bool _halted = false;
  bool _repaired = false;
  bool _triaged = false;
  bool _disposed = false;
  int _failures = 0;
  int _checks = 0;
  int _passed = 0;
  String? _activity, _error, _summary, _task, _output;
  bool _truncated = false;
  int? _lastExit;
  int? _lastCheck;
  final _paused = <HostId, String>{};
  final _unsavedPauses = <HostId>{};
  bool pauseUnsaved(HostId host) => _unsavedPauses.contains(host);
  int _pauseRevision = 0;
  Map<HostId, String> get paused => Map.unmodifiable(_paused);
  bool get armed => _plan != null;
  bool get arming => _arming;
  bool get busy => _busy;
  bool get manual => _manual;
  DateTime? get end => _end;

  bool get _expired =>
      _end == null ||
      !_now().isBefore(_end!) ||
      _now().isBefore(_start!.subtract(watchClockTolerance)) ||
      _elapsed.elapsed >= Duration(minutes: _plan!.minutes);

  bool get _active =>
      !_arming &&
      armed &&
      !_expired &&
      !_halted &&
      !_plan!.approvalsOnly &&
      (_plan!.mode == WatchMode.continuous ||
          _activeUntil != null &&
              _now().isBefore(_activeUntil!) &&
              _elapsed.elapsed < _activeLimit!);

  WatchJson snapshot() => {
    'phase': !armed
        ? 'idle'
        : arming
        ? 'arming'
        : _halted
        ? 'halted'
        : _manual
        ? 'manual'
        : _plan!.approvalsOnly
        ? 'approvals'
        : _active
        ? 'active'
        : 'standby',
    if (armed) ...{
      'plan': _plan!.describe(),
      'end': _end!.millisecondsSinceEpoch,
      'user': _connection?.username ?? _plan!.account ?? _plan!.host.username,
      'busy': busy,
      'pausedByUser': _manual,
      'repaired': _repaired,
      if (_next != null) 'next': _next!.millisecondsSinceEpoch,
      if (_activeUntil != null) 'until': _activeUntil!.millisecondsSinceEpoch,
      if (_review != null) 'review': _review!.data,
      if (_activity != null) 'activity': _activity,
      if (_task != null) 'task': _task,
      if (_summary != null) 'summary': _summary,
      if (_lastExit != null) 'exit': _lastExit,
      if (_lastCheck != null) 'checked': _lastCheck,
      if (_output != null) 'output': _output,
      'truncated': _truncated,
    },
    'checks': _checks,
    'passed': _passed,
    'paused': _paused.length,
    if (_unsavedPauses.isNotEmpty) 'pauseSaveFailed': true,
    if (_error != null) 'error': _error,
    'log': [for (final receipt in ledger.rows) receipt.toJson()],
  };

  void _notify({bool alert = false, bool reset = false}) {
    if (!_disposed) changed(alert: alert, reset: reset);
  }

  void _record(WatchRun run, WatchOutcome outcome) {
    final generation = _generation;
    final receipt = WatchReceipt(
      watchId(),
      _now().millisecondsSinceEpoch,
      run,
      outcome,
      null,
    );
    unawaited(
      ledger
          .record(receipt)
          .then(
            (_) {
              if (!_disposed) _notify();
            },
            onError: (Object _) {
              if (_disposed || generation != _generation) return;
              _error = 'ledger';
              _notify(alert: true);
            },
          ),
    );
  }

  Future<void> arm(WatchPlan scope) async {
    if (_disposed ||
        !canEnroll() ||
        armed ||
        !ledger.ready ||
        _paused.containsKey(scope.host.id)) {
      throw const WatchException('scope');
    }
    scope.validate(_policy);
    final advisor = planner;
    if (advisor is CodexWatchPlanner && scope.codex != null) {
      advisor.bind(scope.codex!);
    }
    final generation = ++_generation;
    _plan = scope;
    _arming = true;
    _checks = _passed = _failures = 0;
    _error = null;
    _repaired = _triaged = false;
    _cancel = Completer<void>();
    _start = _now();
    _end = _start!.add(Duration(minutes: scope.minutes));
    _elapsed
      ..reset()
      ..start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    _notify(reset: true);
    void validate() {
      if (_disposed || generation != _generation || !canEnroll() || _expired) {
        throw const WatchException('stale');
      }
    }

    try {
      final connection = await connect(scope, validate, _cancel!.future);
      try {
        validate();
        if (connection == null && !scope.approvalsOnly) {
          throw const WatchException('connection');
        }
        _connection = connection;
      } on Object {
        connection?.close();
        rethrow;
      }
      await ledger.record(
        WatchReceipt(
          watchId(),
          _now().millisecondsSinceEpoch,
          WatchRun.shift,
          WatchOutcome.started,
          null,
        ),
      );
      validate();
      _arming = false;
      if (scope.mode == WatchMode.continuous) _next = _now();
      _notify(reset: true);
      tick();
    } on Object catch (error) {
      if (_generation == generation) {
        final code = error is WatchException ? error.code : 'connection';
        stop(outcome: WatchOutcome.unavailable, error: code);
        throw WatchException(code);
      }
    }
  }

  void tick() {
    if (!armed) return;
    if (_expired) {
      stop(outcome: WatchOutcome.expired);
      return;
    }
    if (_activeUntil != null &&
        (!_now().isBefore(_activeUntil!) ||
            _elapsed.elapsed >= _activeLimit!)) {
      if (_manual) {
        stop(outcome: WatchOutcome.expired);
        return;
      }
      final interrupted = _job?.submitted == true;
      _interrupt();
      if (interrupted) {
        _halted = true;
        _error = 'unknown';
      }
      _failures = 0;
      _activeUntil = null;
      _activeLimit = null;
      _record(
        WatchRun.shift,
        interrupted ? WatchOutcome.interrupted : WatchOutcome.expired,
      );
      _notify(reset: true, alert: interrupted);
    }
    if (_review case final review?) {
      try {
        review.validate();
      } on Object {
        review.withdraw();
      }
      if (review.takeReminder(_now())) {
        remind?.call(review.data['id'] as String);
      }
    }
    if (_active &&
        !_manual &&
        !busy &&
        _review == null &&
        _next != null &&
        !_now().isBefore(_next!)) {
      _launch('check', _inspect);
    }
  }

  void vaultLocked() {
    _mcpRevision++;
    if (_arming || _plan?.approvalsOnly == true) {
      stop(outcome: WatchOutcome.changed);
    } else if (_review?.data['source'] == 'mcp') {
      _review?.withdraw();
    }
  }

  void recordsChanged(Set<VaultRecordId> records) {
    if (!armed) return;
    final relevant = _connection?.dependencies ?? _plan!.records;
    if (_arming || records.isEmpty || records.any(relevant.contains)) {
      stop(outcome: WatchOutcome.changed, error: 'changed');
    }
  }

  void _interrupt() {
    _operation++;
    _tunnel?.close();
    _tunnel = null;
    _review?.withdraw();
    _job?.cancel();
    _job = null;
    planner.cancel();
    _busy = false;
    _activity = _summary = _task = _output = null;
    _lastExit = null;
    _truncated = false;
    _next = null;
  }

  void stop({WatchOutcome outcome = WatchOutcome.stopped, String? error}) {
    if (!armed) return;
    final unknown = _job?.submitted ?? false;
    _generation++;
    _timer?.cancel();
    _timer = null;
    _elapsed.stop();
    _interrupt();
    _cancel?.complete();
    _cancel = null;
    _connection?.close();
    _connection = null;
    _plan = null;
    _end = _start = _activeUntil = null;
    _activeLimit = null;
    _lastCheck = null;
    _arming = _manual = _halted = false;
    _error = unknown ? 'unknown' : error;
    _record(WatchRun.shift, unknown ? WatchOutcome.interrupted : outcome);
    _notify(reset: true, alert: unknown || outcome != WatchOutcome.stopped);
  }

  void reset() {
    stop();
    _error = null;
    _checks = _passed = 0;
    _notify(reset: true);
  }

  void dispose() {
    _disposed = true;
    stop();
  }

  void restorePauses(Set<HostId> ids) {
    _pauseRevision++;
    _unsavedPauses.clear();
    for (final host in _paused.keys.where((id) => !ids.contains(id))) {
      resumeMcp(host);
    }
    _paused.clear();
    for (final id in ids) {
      _paused[id] = id.value;
    }
    _notify();
  }

  Future<void> resume(HostId host) {
    if (_disposed ||
        !canEnroll() ||
        _plan?.host.id == host ||
        !_paused.containsKey(host)) {
      throw const WatchException('scope');
    }
    final revision = _pauseRevision;
    final save = persistPause?.call(host, false);
    void release() {
      if (_disposed ||
          revision != _pauseRevision ||
          !_paused.containsKey(host)) {
        return;
      }
      resumeMcp(host);
      _paused.remove(host);
      _unsavedPauses.remove(host);
      _notify();
    }

    if (save != null) return save.then((_) => release());
    release();
    return Future.value();
  }

  Future<void> _savePause(HostId host) async {
    final revision = _pauseRevision;
    bool current() =>
        !_disposed && revision == _pauseRevision && _paused.containsKey(host);
    try {
      await persistPause?.call(host, true);
      if (current() && _unsavedPauses.remove(host)) _notify();
    } on Object {
      if (current()) {
        _unsavedPauses.add(host);
        _notify(alert: true);
      }
    }
  }

  Future<void> retryPause(HostId host) async {
    if (_disposed || !canEnroll() || !_unsavedPauses.contains(host)) {
      throw const WatchException('scope');
    }
    await _savePause(host);
    if (_unsavedPauses.contains(host)) throw const WatchException('pauses');
  }

  void _takeover() {
    final scope = _plan!;
    final submitted = _job?.submitted == true;
    _interrupt();
    _manual = true;
    _halted = false;
    // Taking over an active on-demand shift cannot extend it. From standby
    // only the explicitly confirmed short manual window is available.
    if (scope.mode == WatchMode.onDemand &&
        scope.takeover &&
        _activeUntil == null) {
      _activate(15);
    }
    _error = submitted || _error == 'unknown' ? 'unknown' : null;
    _paused[scope.host.id] = scope.name;
    pauseMcp(scope.host.id);
    unawaited(_savePause(scope.host.id));
    _record(WatchRun.shift, WatchOutcome.takeover);
    _notify(reset: true);
  }

  void _activate(int minutes) {
    final duration = Duration(minutes: minutes);
    final through = _now().add(duration);
    _activeUntil = through.isBefore(_end!) ? through : _end;
    _activeLimit = _elapsed.elapsed + duration;
  }

  void handle(WatchAction action, WatchJson args) {
    final scope = _plan;
    if (!armed || _expired || scope == null) {
      throw const WatchException('stale');
    }
    if (action == WatchAction.stop) {
      stop();
      return;
    }
    if (_arming) throw const WatchException('busy');
    if (action == WatchAction.takeover) {
      if (_manual) throw const WatchException('stale');
      _takeover();
      return;
    }
    if (action == WatchAction.allow || action == WatchAction.deny) {
      final review = _review;
      if (review == null ||
          args['id'] != review.data['id'] ||
          args['digest'] != review.data['digest']) {
        throw const WatchException('stale');
      }
      review.validate();
      review.decide(action == WatchAction.allow);
      return;
    }
    if (busy || _review != null) throw const WatchException('busy');
    if (action == WatchAction.activate &&
        scope.mode == WatchMode.onDemand &&
        !_manual &&
        !_halted &&
        _activeUntil == null) {
      final minutes = watchInt(args['minutes']);
      if (!const [15, 30].contains(minutes)) {
        throw const WatchException('scope');
      }
      _activate(minutes);
      _record(WatchRun.shift, WatchOutcome.activated);
      _notify(reset: true);
      return;
    }
    if (!_active) throw const WatchException('scope');
    if (action == WatchAction.inspect && !_manual) {
      _launch('check', _inspect);
    } else if (action == WatchAction.assign &&
        !_manual &&
        scope.codex != null) {
      final task = watchString(args['task'], limit: 1000);
      if (task.trim().isEmpty || watchUnsafeText(task, multiline: true)) {
        throw const WatchException('scope');
      }
      _launch('thinking', (id) => _advise(id, task));
    } else if (action == WatchAction.terminal &&
        _manual &&
        scope.interactive &&
        openTunnel != null) {
      final tunnel = openTunnel!(watchString(args['id']));
      _tunnel = tunnel;
      _launch('terminal', (id) async {
        try {
          await serveWatchTerminal(
            tunnel: tunnel,
            connection: _connection!,
            guard: guard,
            ledger: ledger,
            validate: () => _ensure(id),
            now: _now,
          );
        } finally {
          if (_tunnel == tunnel) _tunnel = null;
        }
      });
    } else if (action == WatchAction.manual && _manual && scope.takeover) {
      final script = watchString(args['command'], limit: 4096);
      if (!WatchPlan.reviewable(_policy, script)) {
        throw const WatchException('blocked');
      }
      _launch('manual', (id) async {
        await _run(id, WatchRun.manual, script);
      });
    } else {
      throw const WatchException('scope');
    }
  }

  RemoteCommandReview? mirrorCommand(
    AgentCommandPrompt prompt,
    Duration remaining,
  ) {
    final request = McpRequestContext.current;
    final scope = _plan;
    if (request == null ||
        request.authorizedHostId != scope?.host.id.value ||
        request.authorizedSessionId == null ||
        request.authorizedGrantId == null ||
        scope == null ||
        !scope.reviewsMcp ||
        !canEnroll() ||
        _manual ||
        _arming ||
        _halted ||
        _expired ||
        _review != null ||
        busy ||
        prompt.rawInput ||
        prompt.hasDisconnectRisk ||
        remaining <= Duration.zero ||
        !WatchPlan.reviewable(_policy, prompt.command) ||
        [
          prompt.clientName,
          prompt.hostDisplayName,
          prompt.ruleDescription,
          ?prompt.workingDirectory,
        ].any((v) => v.length > 512 || watchUnsafeText(v))) {
      return null;
    }
    // A borrowed terminal can predate a change to the saved host. Bind
    // approval to the transport that actually authenticated, even if a
    // reconnect later reuses the same session ID and server fingerprint.
    final peer = request.activePeer?.call();
    if (peer == null ||
        peer.username.isEmpty ||
        peer.username != scope.host.username ||
        !WatchSshConnection.matches(scope.pin, peer.hostKey)) {
      return null;
    }
    final generation = _generation;
    final revision = _mcpRevision;
    final session = request.authorizedSessionId;
    final grant = request.authorizedGrantId;
    final review = _offer(
      source: 'mcp',
      command: prompt.command,
      remaining: remaining,
      context: {
        'client': prompt.clientName,
        'user': peer.username,
        'host': prompt.hostDisplayName,
        'isolated': prompt.isolatedShell,
        if (prompt.workingDirectory != null) 'cwd': prompt.workingDirectory,
        'rule': prompt.ruleDescription,
      },
      binding: [session, grant],
      check: () {
        if (_disposed ||
            !canEnroll() ||
            generation != _generation ||
            revision != _mcpRevision ||
            _manual ||
            request.authorizedHostId != scope.host.id.value ||
            request.authorizedSessionId != session ||
            request.authorizedGrantId != grant ||
            !identical(request.activePeer?.call(), peer)) {
          throw const McpApprovalException('request_cancelled');
        }
        request.checkActive();
      },
    );
    unawaited(
      review.answer.then((allowed) {
        if (!allowed) return;
        request.validateRemoteApproval = () {
          try {
            review.validate();
          } on Object {
            throw const McpApprovalException('request_cancelled');
          }
        };
      }),
    );
    return review;
  }

  _Review _offer({
    required String source,
    required String command,
    required void Function() check,
    WatchJson context = const {},
    List<Object?> binding = const [],
    Duration remaining = const Duration(minutes: 3),
  }) {
    if (_review != null) throw const WatchException('busy');
    final start = _now();
    final elapsed = Stopwatch()..start();
    var until = start.add(remaining);
    if (until.isAfter(_end!)) until = _end!;
    if (source != 'mcp' &&
        _activeUntil != null &&
        until.isAfter(_activeUntil!)) {
      until = _activeUntil!;
    }
    final data = <String, Object?>{
      'id': watchId(),
      'source': source,
      'command': command,
      'deadline': until.millisecondsSinceEpoch,
      ...context,
    };
    data['digest'] = watchDigest([
      _plan!.host.revision,
      _plan!.pin.fingerprint,
      _connection?.username,
      binding,
      data,
    ]);
    final lifetime = until.difference(start);
    bool expired() => !_now().isBefore(until) || elapsed.elapsed >= lifetime;
    final review = _Review(
      data,
      (review, outcome) {
        if (identical(_review, review)) {
          _review = null;
          _record(switch (source) {
            'mcp' => WatchRun.mcp,
            'codex' => WatchRun.proposal,
            _ => WatchRun.repair,
          }, outcome);
          _notify();
        }
      },
      () {
        if (!armed || _expired || expired()) {
          throw const WatchException('stale');
        }
        check();
      },
      expired,
      lifetime,
    );
    _review = review;
    _notify(alert: true);
    return review;
  }

  void _ensure(int id) {
    if (_disposed || id != _operation || !_active || !_busy) {
      throw const WatchException('stale');
    }
  }

  void _launch(String activity, Future<void> Function(int id) run) {
    if (busy || !_active) throw const WatchException('busy');
    final id = ++_operation;
    _busy = true;
    _error = null;
    _summary = _task = null;
    _activity = activity;
    _notify();
    unawaited(() async {
      var alert = false;
      try {
        await run(id);
        if (_activity != 'check' || _error != null) alert = true;
      } on Object catch (error) {
        if (_operation != id) return;
        _error = error is WatchException ? error.code : 'unavailable';
        _failures = 0;
        if (_error == 'unknown' ||
            _error == 'ledger' ||
            _error == 'connection' && !_plan!.dedicated) {
          _halted = true;
          _next = null;
        }
        if (_error != 'unknown' &&
            _error != 'declined' &&
            _error != 'expired') {
          _record(
            WatchRun.shift,
            _error == 'blocked'
                ? WatchOutcome.blocked
                : WatchOutcome.unavailable,
          );
        }
        alert = true;
      } finally {
        if (_operation == id) {
          _busy = false;
          _activity = null;
          if (_plan?.mode == WatchMode.continuous &&
              _active &&
              !_manual &&
              (activity == 'check' || _next == null)) {
            _next = _now().add(Duration(minutes: _plan!.interval));
          }
          _notify(alert: alert);
        }
      }
    }());
  }

  Future<WatchResult> _run(
    int id,
    WatchRun kind,
    String script, {
    _Review? approval,
  }) async {
    _ensure(id);
    _activity = kind.name;
    _lastExit = null;
    _output = null;
    _truncated = false;
    final job = WatchJob(
      connection: _connection!,
      guard: guard,
      policy: _policy,
      ledger: ledger,
      run: kind,
      validate: () => _ensure(id),
      beforeWrite: approval?.validate,
      now: _now,
    );
    _job = job;
    _notify();
    try {
      final result = await job.start(script);
      _ensure(id);
      _lastExit = result.exitCode;
      _output = result.output;
      _truncated = result.truncated;
      if (kind == WatchRun.check || kind == WatchRun.verify) {
        _lastCheck = _now().millisecondsSinceEpoch;
        _checks++;
        if (result.ok) _passed++;
      }
      return result;
    } finally {
      if (_job == job) _job = null;
    }
  }

  Future<void> _inspect(int id) async {
    final scope = _plan!;
    final result = await _run(id, WatchRun.check, scope.healthCommand);
    _ensure(id);
    if (result.ok) {
      _failures = 0;
      return;
    }
    // Only an explicit health exit 1 counts towards repair. Unknown status,
    // missing tools, command guard errors and network loss never count.
    _failures = result.exitCode == 1 ? _failures + 1 : 0;
    _error = 'unhealthy';
    if (_failures < 2) return;
    if (!_repaired && scope.repair != null) {
      _repaired = true;
      final script = scope.repair!.command;
      final approval = scope.automaticRepair
          ? null
          : await _reviewScript(id, 'repair', script);
      final latest = await _run(id, WatchRun.verify, scope.healthCommand);
      _ensure(id);
      if (latest.ok) {
        _failures = 0;
        _error = null;
        _record(WatchRun.verify, WatchOutcome.recovered);
        return;
      }
      if (latest.exitCode != 1) return;
      final repair = await _run(
        id,
        WatchRun.repair,
        script,
        approval: approval,
      );
      _ensure(id);
      if (!repair.ok) return;
      final after = await _run(id, WatchRun.verify, scope.healthCommand);
      _ensure(id);
      if (after.ok) {
        _failures = 0;
        _error = null;
        _record(WatchRun.verify, WatchOutcome.recovered);
        return;
      }
    }
    if (!_triaged && scope.triage && scope.codex != null) {
      _triaged = true;
      await _advise(
        id,
        'Diagnose repeated health check failures. Suggest one safe diagnostic step.',
      );
    }
  }

  Future<_Review> _reviewScript(int id, String source, String script) async {
    _ensure(id);
    if (!WatchPlan.reviewable(_policy, script)) {
      throw const WatchException('blocked');
    }
    _activity = 'review';
    final review = _offer(
      source: source,
      command: script,
      check: () => _ensure(id),
      context: {
        'isolated': true,
        'rule': _policy.assess(script).matchedRule ?? 'standard_approval',
        if (source == 'codex') 'reason': _summary,
      },
    );
    if (!await review.answer) {
      throw WatchException(review.timedOut ? 'expired' : 'declined');
    }
    review.validate();
    return review;
  }

  Future<void> _advise(int id, String task) async {
    _ensure(id);
    final scope = _plan!;
    _task = task;
    _activity = 'thinking';
    _notify();
    final proposal = await planner.propose(scope.codex!, task, {
      if (_lastExit != null) 'previousExit': _lastExit,
      'checks': _checks,
      'passed': _passed,
      if (scope.shareOutput && _output != null)
        'excerpt': watchModelExcerpt(_output!),
    });
    _ensure(id);
    _summary = proposal.summary;
    if (proposal.command.isEmpty) {
      _record(WatchRun.proposal, WatchOutcome.ok);
      return;
    }
    final approval = await _reviewScript(id, 'codex', proposal.command);
    _ensure(id);
    await _run(id, WatchRun.proposal, proposal.command, approval: approval);
  }
}

/// Best effort only. Sharing is off by default even with these exclusions.
String watchModelExcerpt(String output) {
  if (output.contains('PRIVATE KEY')) return '[redacted]';
  final sensitive = RegExp(
    r'(pass(word|phrase)?|secret|token|api[-_ ]?key|cookie|authorization|bearer|://[^ /]+@|[a-zA-Z0-9+/=_-]{32,})',
    caseSensitive: false,
  );
  return watchPreview(
    output
        .split('\n')
        .map((line) => sensitive.hasMatch(line) ? '[redacted]' : line)
        .join('\n'),
    1800,
  );
}
