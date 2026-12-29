import 'dart:async';
import 'dart:convert';

import '../../mcp/application/command_decision_guard.dart';
import '../../mcp/data/command_risk_policy.dart';
import '../../ssh/application/ssh_session_service.dart';
import '../data/watch_connection.dart';
import '../data/watch_ledger.dart';
import '../domain/watch_plan.dart';
import '../domain/watch_protocol.dart';

class WatchResult {
  const WatchResult(this.exitCode, this.output, this.truncated);
  final int exitCode;
  final String output;
  final bool truncated;
  bool get ok => exitCode == 0;
}

/// Runs a single sh stdin submission. Never retry after a write, including
/// timeout, task cancellation, transport errors and missing exit status.
class WatchJob {
  WatchJob({
    required this.connection,
    required this.guard,
    required this.policy,
    required this.ledger,
    required this.run,
    required this.validate,
    required this.now,
    this.beforeWrite,
    this.timeout = const Duration(minutes: 2),
  });

  final WatchConnection connection;
  final CommandDecisionGuard guard;
  final CommandRiskPolicy policy;
  final WatchLedger ledger;
  final WatchRun run;
  final void Function() validate;
  final void Function()? beforeWrite;
  final DateTime Function() now;
  final Duration timeout;
  final _id = watchId();
  bool _cancelled = false;
  bool _sent = false;
  bool _recording = false;
  bool get submitted => _sent;
  SshCommandProcess? _process;
  final _stopped = Completer<WatchResult>();

  void _check() {
    if (_cancelled) throw const WatchException('stale');
    validate();
  }

  Future<WatchResult> start(String script) async {
    try {
      final result = await Future.any([_execute(script), _stopped.future])
          .timeout(timeout);
      _check();
      await _record(
        result.ok ? WatchOutcome.ok : WatchOutcome.failed,
        result.exitCode,
      );
      return result;
    } on Object catch (error) {
      cancel();
      if (_sent) {
        // A transport close is not confirmation that remote effects stopped.
        await _record(WatchOutcome.unknown).catchError((Object _) {});
        throw const WatchException('unknown');
      }
      if (_recording) {
        await _record(WatchOutcome.blocked).catchError((Object _) {});
      }
      if (error is WatchException) rethrow;
      if (error is CommandDecisionException) {
        throw const WatchException('blocked');
      }
      throw const WatchException('connection');
    } finally {
      _cancelled = true;
      _closeProcess();
    }
  }

  void _closeProcess() {
    final process = _process;
    _process = null;
    if (process != null) {
      unawaited(process.close().catchError((Object _) {}));
    }
  }

  Future<void> _record(WatchOutcome outcome, [int? exit]) => ledger.record(
    WatchReceipt(_id, now().millisecondsSinceEpoch, run, outcome, exit),
  );

  Future<WatchResult> _execute(String script) async {
    _check();
    if (!WatchPlan.reviewable(policy, script)) {
      throw const WatchException('blocked');
    }
    final generation = guard.generation;
    final permit = await guard.check(command: script, script: true);
    _check();
    final ssh = await connection.acquire(_check);
    _check();
    final process = await ssh.openCommand();
    if (_cancelled) {
      unawaited(process.close().catchError((Object _) {}));
      throw const WatchException('stale');
    }
    _process = process;
    _check();
    // Install listeners before writing. Drain after the display cap to
    // avoid holding open the SSH receive window on a verbose command.
    final data = <int>[];
    var truncated = false;
    void collect(List<int> chunk) {
      final remaining = 4096 - data.length;
      if (chunk.length > remaining) truncated = true;
      data.addAll(chunk.take(remaining));
    }

    var streamFailed = false;
    final drain =
        Future.wait([
          process.stdout.forEach(collect),
          process.stderr.forEach(collect),
          process.done,
        ]).then<void>(
          (_) {},
          onError: (Object _) {
            streamFailed = true;
          },
        );
    _recording = true;
    await _record(WatchOutcome.pending);
    _check();
    await guard.validate(permit);
    _check();
    if (guard.generation != generation || streamFailed) {
      throw const WatchException('blocked');
    }
    // The guard, channel and ledger may each take time. The exact approval
    // is required up to submission, never for collecting the result.
    beforeWrite?.call();
    _sent = true;
    await process.write(utf8.encode('$script\n'));
    await process.closeInput();
    await drain;
    final code = process.exitCode;
    if (streamFailed || process.exitSignal != null || code == null) {
      throw const WatchException('unknown');
    }
    return WatchResult(
      code,
      watchPreview(utf8.decode(data, allowMalformed: true), 4096),
      truncated,
    );
  }

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final process = _process;
    if (_sent && process != null) {
      unawaited(process.interrupt().catchError((Object _) {}));
    }
    // Closing a command must never depend on the Keychain acknowledging
    // its interrupted receipt. The transport may stay open for takeover.
    _closeProcess();
    if (!_stopped.isCompleted) {
      _stopped.completeError(const WatchException('stale'));
    }
  }
}
