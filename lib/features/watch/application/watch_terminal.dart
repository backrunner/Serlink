import 'dart:async';

import '../../mcp/application/command_decision_guard.dart';
import '../../ssh/application/ssh_session_service.dart';
import '../data/watch_connection.dart';
import '../data/watch_ledger.dart';
import '../domain/watch_protocol.dart';
import 'watch_tunnel.dart';

/// A human-only PTY. Never connected to a planner or exposed as an MCP
/// session. A configured command decision model requires isolated commands.
Future<void> serveWatchTerminal({
  required WatchTunnel tunnel,
  required WatchConnection connection,
  required CommandDecisionGuard guard,
  required WatchLedger ledger,
  required void Function() validate,
  required DateTime Function() now,
}) async {
  final generation = guard.generation;
  final receipt = watchId();
  Future<void> record(WatchOutcome outcome) => ledger.record(
    WatchReceipt(
      receipt,
      now().millisecondsSinceEpoch,
      WatchRun.terminal,
      outcome,
      null,
    ),
  );

  void check() {
    validate();
    if (!tunnel.live || guard.generation != generation) {
      throw const WatchException('blocked');
    }
  }

  SshShellSession? shell;
  final subscriptions = <StreamSubscription<Object?>>[];
  Timer? timer;
  var recorded = false;
  var opened = false;
  var ended = false;
  try {
    final allowed = await tunnel.challenge();
    check();
    if (!allowed || (await guard.readSettings()).enabled) {
      throw const WatchException('blocked');
    }
    check();
    final ssh = await connection.acquire(check);
    check();
    await record(WatchOutcome.pending);
    recorded = true;
    check();
    opened = true;
    final pending = ssh.openTerminal();
    final session = await pending.timeout(
      const Duration(seconds: 12),
      onTimeout: () {
        unawaited(
          pending.then((late) => late.close()).catchError((Object _) {}),
        );
        throw const WatchException('connection');
      },
    );
    shell = session;
    check();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      try {
        check();
      } on Object {
        tunnel.close();
      }
    });
    final finished = session.done.then(
      (_) => tunnel.close(),
      onError: (Object _) => tunnel.close(),
    );
    unawaited(finished);
    var queued = 0;
    Future<void> tail = Future.value();
    subscriptions.add(
      tunnel.messages.listen((message) {
        if (++queued > 8) {
          tunnel.close();
          return;
        }
        tail = tail
            .then((_) async {
              check();
              if (!tunnel.ready) return;
              if (message['op'] == 'bytes') {
                final bytes = watchDecode(message['data']);
                if (bytes.length > 4096) throw const WatchException('blocked');
                await session.write(bytes);
              } else if (message['op'] == 'resize') {
                await session.resize(
                  columns: watchInt(message['columns']).clamp(2, 400),
                  rows: watchInt(message['rows']).clamp(2, 300),
                );
              }
            })
            .catchError((Object _) {
              tunnel.close();
            })
            .whenComplete(() => queued--);
      }),
    );
    tunnel.accept();
    for (final stream in [session.stdout, session.stderr]) {
      subscriptions.add(
        stream.listen(tunnel.write, onError: (Object _) => tunnel.close()),
      );
    }
    await tunnel.done;
    ended = true;
  } finally {
    // Release the PTY immediately, even if writing the final receipt stalls.
    timer?.cancel();
    tunnel.close();
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(shell?.close().catchError((Object _) {}));
    if (ended) {
      await record(WatchOutcome.stopped);
    } else if (recorded) {
      await record(opened ? WatchOutcome.interrupted : WatchOutcome.blocked)
          .catchError((Object _) {});
    }
  }
}
