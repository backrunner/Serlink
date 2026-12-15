import 'dart:collection';
import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

import '../domain/mcp_tool_error.dart';

/// A stateless HTTP client can use a different MCP session for every attempt.
/// Track consecutive timeouts by client and identical call across sessions.
/// Never retain arguments (including command source or file paths).
class McpApprovalRetries {
  final _recent = <Hash, ({int remaining, Duration at})>{};
  final _clock = Stopwatch()..start();

  /// Each response authorizes at most one fresh request. Success, cancellation,
  /// denial or exhaustion ends the sequence. A new user task can start afresh.
  int record(
    String client,
    String tool,
    Map<String, dynamic> args, {
    required bool timedOut,
  }) {
    if (!timedOut && _recent.isEmpty) return 0;
    final now = _clock.elapsed;
    // Forget abandoned sequences after the relay's request lifetime.
    _recent.removeWhere(
      (_, entry) => now - entry.at >= const Duration(minutes: 15),
    );
    // Canonicalize nested objects too. Batch order matters, JSON field
    // order and MCP request/progress IDs do not.
    Object? canonical(Object? value) => switch (value) {
      Map<Object?, Object?> data => SplayTreeMap<String, Object?>.from({
        for (final e in data.entries) e.key as String: canonical(e.value),
      }),
      List<Object?> items => items.map(canonical).toList(),
      _ => value,
    };
    final bytes = utf8.encode(jsonEncode([client, tool, canonical(args)]));
    final key = const DartSha256().hashSync(bytes);
    final previous = _recent.remove(key);
    if (!timedOut) return 0;
    final remaining = previous == null
        ? maxApprovalRetries
        : previous.remaining - 1;
    if (remaining > 0) {
      if (_recent.length >= 256) _recent.remove(_recent.keys.first);
      _recent[key] = (remaining: remaining, at: now);
    }
    return remaining;
  }
}
