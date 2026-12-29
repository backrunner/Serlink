import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show listEquals;

import '../../../platform/secret_store.dart';
import '../domain/watch_protocol.dart';

enum WatchRun { check, repair, verify, proposal, manual, mcp, shift, terminal }

enum WatchOutcome {
  pending,
  ok,
  failed,
  interrupted,
  blocked,
  declined,
  approved,
  expired,
  stopped,
  takeover,
  started,
  changed,
  unavailable,
  activated,
  recovered,
  unknown,
}

class WatchReceipt {
  WatchReceipt(this.id, this.at, this.run, this.outcome, this.exit);
  final String id;
  final int at;
  final WatchRun run;
  final WatchOutcome outcome;
  final int? exit;

  // A decision is distinct from the eventual result of executing a job.
  // These combinations also recognize approval receipts from older Macs.
  bool get isApproval =>
      (run == WatchRun.mcp ||
          run == WatchRun.proposal ||
          run == WatchRun.repair) &&
      (outcome == WatchOutcome.approved ||
          outcome == WatchOutcome.declined ||
          outcome == WatchOutcome.expired ||
          outcome == WatchOutcome.stopped);

  WatchJson toJson() => {
    'id': id,
    'at': at,
    'run': run.name,
    'outcome': outcome.name,
    if (exit != null) 'exit': exit,
  };

  static WatchReceipt parse(WatchJson entry) => WatchReceipt(
    watchString(entry['id']),
    watchInt(entry['at']),
    WatchRun.values.byName(watchString(entry['run'])),
    WatchOutcome.values.byName(watchString(entry['outcome'])),
    entry['exit'] as int?,
  );
}

/// Small per-pair device-local receipt history. Intentionally has no host,
/// command, model text, credential, objective or terminal output fields.
class WatchLedger {
  WatchLedger(this._secrets);
  static const historyLimit = 24;
  static const approvalLimit = 8;
  final SecretStore _secrets;
  SecretRef? _ref;
  Future<void> _tail = Future.value();
  List<WatchReceipt> _rows = const [];
  List<WatchReceipt> get rows => List.unmodifiable(_rows);
  bool _ready = false;
  bool get ready => _ready && _ref != null;
  Future<void> get settled => _tail;

  Future<void> bind(String? room, {bool erase = false}) async {
    _ready = false;
    final old = _ref;
    _ref = null;
    _rows = const [];
    if (erase && old != null) {
      await _tail;
      await _secrets.delete(old);
    }
    if (room == null) return;
    final key = SecretRef('serlink.watch.log.1.${watchDigest(room)}');
    _ref = key;
    try {
      await _tail;
      final raw = await _secrets.read(key);
      if (_ref != key) return;
      if (raw != null) {
        final stored = jsonDecode(utf8.decode(raw)) as List;
        _rows = [
          for (final row in stored.take(historyLimit)) _restore(watchJson(row)),
        ];
      }
      _ready = true;
    } on Object {
      // Keep the reference so revocation can erase even unreadable receipts.
      if (_ref == key) _ready = false;
      throw const WatchException('ledger');
    }
  }

  // A pending operation from a prior process cannot be assumed to have
  // failed or succeeded, and must never be resumed.
  WatchReceipt _restore(WatchJson row) {
    final item = WatchReceipt.parse(row);
    return item.outcome == WatchOutcome.pending
        ? WatchReceipt(item.id, item.at, item.run, WatchOutcome.unknown, null)
        : item;
  }

  Future<void> record(WatchReceipt item) {
    final ref = ready ? _ref : null;
    final operation = _tail.then((_) async {
      if (ref == null || _ref != ref) throw const WatchException('ledger');
      final rows = [item, ..._rows.where((e) => e.id != item.id)];
      if (rows.length > historyLimit) {
        // Keep recent decisions through unattended periods with many checks,
        // without growing the Keychain item or changing its wire format.
        if (rows.last.isApproval &&
            rows.where((r) => r.isApproval).length <= approvalLimit) {
          rows.removeAt(rows.lastIndexWhere((r) => !r.isApproval));
        } else {
          rows.removeLast();
        }
      }
      try {
        final encoded = utf8.encode(jsonEncode(rows));
        await _secrets.write(ref, encoded);
        if (!listEquals(encoded, await _secrets.read(ref))) {
          throw const WatchException('ledger');
        }
      } on Object {
        throw const WatchException('ledger');
      }
      if (_ref == ref) _rows = rows;
    });
    _tail = operation.catchError((Object _) {});
    return operation;
  }
}
