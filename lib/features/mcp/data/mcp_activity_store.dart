import 'dart:convert';

import 'package:cryptography/dart.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/ids/entity_id.dart';
import '../../../database/serlink_database.dart';
import '../../vault/application/vault_service.dart';

/// The production app supplies its local database. Tests and previews without
/// a vault never open the user's profile.
final mcpActivityStoreProvider = Provider<McpActivityStore?>((_) => null);

/// Encrypted, installation-local receipts. A grant rotation also rotates the
/// lookup key. No scripts, output, tool arguments or file paths belong here.
class McpActivityStore {
  McpActivityStore({
    required this.vault,
    required this.database,
    this.toolLimit = 2000,
    this.taskLimit = 500,
  });
  final VaultService Function() vault;
  final SerlinkDatabase database;
  final int toolLimit;
  final int taskLimit;
  Future<void> _writes = Future.value();
  bool _writeFailed = false;
  bool get writeFailed => _writeFailed;
  Future<void> get flushed => _writes;

  String get vaultId =>
      unlockedVaultId ??
      (throw const VaultException('vault.locked', 'Vault is locked.'));

  String? get unlockedVaultId {
    final service = vault();
    if (service.state != VaultState.unlocked || service.header == null) {
      return null;
    }
    return base64Url.encode(service.header!.passphraseSalt).replaceAll('=', '');
  }

  static String _owner(String grantId) =>
      base64Url.encode(const DartSha256().hashSync(utf8.encode(grantId)).bytes);

  Future<void> _serialize(Future<void> Function() operation) {
    final result = _writes.then((_) => operation());
    _writes = result.catchError((Object _) {
      _writeFailed = true;
    });
    return result;
  }

  Future<void> save({
    required String grantId,
    required String clientName,
    required String kind,
    required Map<String, Object?> details,
    String? id,
  }) async {
    final partition = vaultId;
    final owner = _owner(grantId);
    final key = id ?? const Uuid().v4();
    final data = utf8.encode(
      jsonEncode({
        ...details,
        'id': key,
        'kind': kind,
        'owner': owner,
        'client': clientName,
        'recordedAt': DateTime.now().toUtc().toIso8601String(),
      }),
    );
    await _serialize(() async {
      if (partition != vaultId) throw StateError('Vault changed');
      final envelope = await vault().encryptRecord(
        id: VaultRecordId('mcp_activity:$key'),
        type: 'mcp_activity',
        plaintext: data,
      );
      if (partition != vaultId) throw StateError('Vault changed');
      await database.transaction(() async {
        await database.customStatement(
          'INSERT INTO local_mcp_activity (vault_id,owner,kind,record_id,envelope_json) '
          'VALUES (?,?,?,?,?) ON CONFLICT (vault_id,record_id) DO UPDATE SET '
          'envelope_json=excluded.envelope_json WHERE owner=excluded.owner AND kind=excluded.kind',
          [partition, owner, kind, key, jsonEncode(envelope.toJson())],
        );
        // Keyset pagination remains stable when a job's final receipt replaces
        // the pending one or new requests arrive during a history read.
        await database.customStatement(
          'DELETE FROM local_mcp_activity WHERE vault_id=? AND kind=? AND seq <= '
          '(SELECT seq FROM local_mcp_activity WHERE vault_id=? AND kind=? '
          'ORDER BY seq DESC LIMIT 1 OFFSET ?)',
          [
            partition,
            kind,
            partition,
            kind,
            kind == 'tool' ? toolLimit : taskLimit,
          ],
        );
      });
    });
  }

  /// A missing grantId is reserved for the local settings UI.
  Future<Map<String, Object?>> page({
    String? grantId,
    String? kind,
    String? id,
    int? before,
    int limit = 30,
  }) async {
    final partition = vaultId;
    await flushed;
    final owner = grantId == null ? null : _owner(grantId);
    final filters = [
      'vault_id=?',
      if (owner != null) 'owner=?',
      if (kind != null) 'kind=?',
      if (id != null) 'record_id=?',
      if (before != null) 'seq < ?',
    ];
    final count = limit.clamp(1, 100);
    final rows = await database
        .customSelect(
          'SELECT * FROM local_mcp_activity WHERE ${filters.join(" AND ")} ORDER BY seq DESC LIMIT ?',
          variables: [
            Variable(partition),
            if (owner != null) Variable(owner),
            if (kind != null) Variable(kind),
            if (id != null) Variable(id),
            if (before != null) Variable(before),
            Variable(count + 1),
          ],
        )
        .get();
    final items = <Map<String, Object?>>[];
    var incomplete = _writeFailed;
    for (final row in rows.take(count)) {
      if (partition != vaultId) throw StateError('Vault changed');
      try {
        final envelope = VaultRecordEnvelope.fromJson(
          jsonDecode(row.read<String>('envelope_json')) as Map<String, Object?>,
        );
        final record = jsonDecode(
          utf8.decode(await vault().decryptRecord(envelope)),
        ) as Map<String, Object?>;
        if (envelope.type != 'mcp_activity' ||
            envelope.id.value != 'mcp_activity:${record['id']}' ||
            record['id'] != row.read<String>('record_id') ||
            record['kind'] != row.read<String>('kind') ||
            record['owner'] != row.read<String>('owner') ||
            (owner != null && owner != record['owner'])) {
          throw const FormatException('Activity receipt mismatch');
        }
        record.remove('owner');
        if (grantId != null) record.remove('client');
        items.add(record);
      } on Object {
        // A broken receipt must never leak data or obscure other outcomes.
        if (partition != vaultId) rethrow;
        incomplete = true;
      }
    }
    if (partition != vaultId) throw StateError('Vault changed');
    return {
      'items': items,
      'hasMore': rows.length > count,
      if (rows.length > count) 'nextCursor': rows[count - 1].read<int>('seq'),
      if (incomplete) 'incomplete': true,
    };
  }

  Future<void> clear() => _clear(vaultId, requireUnlocked: true);

  /// Reset can also be initiated from the locked vault recovery screen.
  Future<void> clearForVaultReset(String partition) =>
      _clear(partition, requireUnlocked: false);

  Future<void> _clear(String partition, {required bool requireUnlocked}) {
    return _serialize(() async {
      if (requireUnlocked && partition != vaultId) {
        throw StateError('Vault changed');
      }
      await database.customStatement(
        'DELETE FROM local_mcp_activity WHERE vault_id=?',
        [partition],
      );
      _writeFailed = false;
    });
  }
}
