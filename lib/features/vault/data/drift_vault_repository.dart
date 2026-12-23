import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/ids/entity_id.dart';
import '../../../database/serlink_database.dart';
import '../application/vault_record_repository.dart';
import '../application/vault_service.dart';

abstract interface class VaultHeaderStore {
  Future<void> save(VaultHeader header);
  Future<VaultHeader?> read();
  Future<void> clear();
}

class QuarantinedVaultRecord {
  const QuarantinedVaultRecord({
    required this.envelope,
    required this.quarantinedAt,
    required this.reason,
  });

  final VaultRecordEnvelope envelope;
  final DateTime quarantinedAt;
  final String reason;
}

abstract interface class VaultRecordQuarantineRepository {
  Future<void> quarantine({
    required VaultRecordEnvelope envelope,
    required String reason,
  });
  Future<List<QuarantinedVaultRecord>> list();
}

class DriftVaultHeaderStore implements VaultHeaderStore {
  DriftVaultHeaderStore(this._database);

  static const _primaryHeaderId = 'default';

  final SerlinkDatabase _database;

  @override
  Future<void> save(VaultHeader header) async {
    await _database
        .into(_database.vaultHeaders)
        .insertOnConflictUpdate(
          VaultHeadersCompanion.insert(
            id: _primaryHeaderId,
            json: jsonEncode(header.toJson()),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Future<VaultHeader?> read() async {
    final row = await (_database.select(
      _database.vaultHeaders,
    )..where((table) => table.id.equals(_primaryHeaderId))).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return VaultHeader.fromJson(jsonDecode(row.json) as Map<String, Object?>);
  }

  @override
  Future<void> clear() async {
    await (_database.delete(
      _database.vaultHeaders,
    )..where((table) => table.id.equals(_primaryHeaderId))).go();
  }
}

class DriftVaultRecordRepository implements VaultRecordRepository {
  DriftVaultRecordRepository(this._database);

  final SerlinkDatabase _database;

  @override
  Future<void> upsert(VaultRecordEnvelope envelope) async {
    await _database
        .into(_database.encryptedRecords)
        .insertOnConflictUpdate(_toCompanion(envelope, DateTime.now().toUtc()));
  }

  @override
  Future<void> applyBatch({
    Iterable<VaultRecordEnvelope> upserts = const [],
    Iterable<VaultRecordId> deletes = const [],
  }) async {
    final upsertList = upserts.toList(growable: false);
    final upsertIds = {for (final envelope in upsertList) envelope.id.value};
    final deleteIds = [
      for (final id in deletes)
        if (!upsertIds.contains(id.value)) id.value,
    ];
    if (upsertList.isEmpty && deleteIds.isEmpty) {
      return;
    }
    final now = DateTime.now().toUtc();
    const deleteChunkSize = 500;
    await _database.transaction(() async {
      await _database.batch((batch) {
        for (
          var offset = 0;
          offset < deleteIds.length;
          offset += deleteChunkSize
        ) {
          final chunk = deleteIds
              .skip(offset)
              .take(deleteChunkSize)
              .toList(growable: false);
          batch.deleteWhere(
            _database.encryptedRecords,
            (table) => table.id.isIn(chunk),
          );
        }
        if (upsertList.isNotEmpty) {
          batch.insertAllOnConflictUpdate(_database.encryptedRecords, [
            for (final envelope in upsertList) _toCompanion(envelope, now),
          ]);
        }
      });
    });
  }

  EncryptedRecordsCompanion _toCompanion(
    VaultRecordEnvelope envelope,
    DateTime updatedAt,
  ) {
    return EncryptedRecordsCompanion.insert(
      id: envelope.id.value,
      type: envelope.type,
      schemaVersion: envelope.schemaVersion,
      revision: envelope.revision,
      nonce: envelope.nonce is Uint8List
          ? envelope.nonce as Uint8List
          : Uint8List.fromList(envelope.nonce),
      mac: envelope.mac is Uint8List
          ? envelope.mac as Uint8List
          : Uint8List.fromList(envelope.mac),
      associatedData: envelope.associatedData is Uint8List
          ? envelope.associatedData as Uint8List
          : Uint8List.fromList(envelope.associatedData),
      ciphertext: envelope.ciphertext is Uint8List
          ? envelope.ciphertext as Uint8List
          : Uint8List.fromList(envelope.ciphertext),
      updatedAt: updatedAt,
    );
  }

  @override
  Future<VaultRecordEnvelope?> read(VaultRecordId id) async {
    final row = await (_database.select(
      _database.encryptedRecords,
    )..where((table) => table.id.equals(id.value))).getSingleOrNull();
    return row == null ? null : _toEnvelope(row);
  }

  @override
  Future<List<VaultRecordEnvelope>> list({String? type}) async {
    final query = _database.select(_database.encryptedRecords);
    if (type != null) {
      query.where((table) => table.type.equals(type));
    }
    query.orderBy([
      (table) => OrderingTerm.asc(table.type),
      (table) => OrderingTerm.asc(table.id),
    ]);
    final rows = await query.get();
    return [for (final row in rows) _toEnvelope(row)];
  }

  @override
  Future<void> delete(VaultRecordId id) async {
    await (_database.delete(
      _database.encryptedRecords,
    )..where((table) => table.id.equals(id.value))).go();
  }

  @override
  Future<void> clear() async {
    await _database.delete(_database.encryptedRecords).go();
  }
}

class DriftVaultRecordQuarantineRepository
    implements VaultRecordQuarantineRepository {
  DriftVaultRecordQuarantineRepository(this._database);

  final SerlinkDatabase _database;

  @override
  Future<void> quarantine({
    required VaultRecordEnvelope envelope,
    required String reason,
  }) async {
    await _database
        .into(_database.quarantinedRecords)
        .insertOnConflictUpdate(
          QuarantinedRecordsCompanion.insert(
            id: envelope.id.value,
            type: envelope.type,
            schemaVersion: envelope.schemaVersion,
            revision: envelope.revision,
            nonce: Uint8List.fromList(envelope.nonce),
            mac: Uint8List.fromList(envelope.mac),
            associatedData: Uint8List.fromList(envelope.associatedData),
            ciphertext: Uint8List.fromList(envelope.ciphertext),
            quarantinedAt: DateTime.now().toUtc(),
            reason: reason,
          ),
        );
  }

  @override
  Future<List<QuarantinedVaultRecord>> list() async {
    final query = _database.select(_database.quarantinedRecords)
      ..orderBy([
        (table) => OrderingTerm.desc(table.quarantinedAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [
      for (final row in rows)
        QuarantinedVaultRecord(
          envelope: VaultRecordEnvelope(
            id: VaultRecordId(row.id),
            type: row.type,
            schemaVersion: row.schemaVersion,
            revision: row.revision,
            nonce: row.nonce.asUnmodifiableView(),
            mac: row.mac.asUnmodifiableView(),
            associatedData: row.associatedData.asUnmodifiableView(),
            ciphertext: row.ciphertext.asUnmodifiableView(),
          ),
          quarantinedAt: row.quarantinedAt,
          reason: row.reason,
        ),
    ];
  }
}

VaultRecordEnvelope _toEnvelope(EncryptedRecordRow row) {
  return VaultRecordEnvelope(
    id: VaultRecordId(row.id),
    type: row.type,
    schemaVersion: row.schemaVersion,
    revision: row.revision,
    nonce: row.nonce.asUnmodifiableView(),
    mac: row.mac.asUnmodifiableView(),
    associatedData: row.associatedData.asUnmodifiableView(),
    ciphertext: row.ciphertext.asUnmodifiableView(),
  );
}
