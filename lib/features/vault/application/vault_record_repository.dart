import '../../../core/ids/entity_id.dart';
import 'vault_service.dart';

abstract interface class VaultRecordRepository {
  Future<void> upsert(VaultRecordEnvelope envelope);
  Future<void> applyBatch({
    Iterable<VaultRecordEnvelope> upserts = const [],
    Iterable<VaultRecordId> deletes = const [],
  });
  Future<VaultRecordEnvelope?> read(VaultRecordId id);
  Future<List<VaultRecordEnvelope>> list({String? type});
  Future<void> delete(VaultRecordId id);
  Future<void> clear();
}

class InMemoryVaultRecordRepository implements VaultRecordRepository {
  final Map<VaultRecordId, VaultRecordEnvelope> _records = {};

  @override
  Future<void> upsert(VaultRecordEnvelope envelope) async {
    _records[envelope.id] = envelope;
  }

  @override
  Future<void> applyBatch({
    Iterable<VaultRecordEnvelope> upserts = const [],
    Iterable<VaultRecordId> deletes = const [],
  }) async {
    for (final id in deletes) {
      _records.remove(id);
    }
    for (final envelope in upserts) {
      _records[envelope.id] = envelope;
    }
  }

  @override
  Future<VaultRecordEnvelope?> read(VaultRecordId id) async {
    return _records[id];
  }

  @override
  Future<List<VaultRecordEnvelope>> list({String? type}) async {
    return [
      for (final record in _records.values)
        if (type == null || record.type == type) record,
    ];
  }

  @override
  Future<void> delete(VaultRecordId id) async {
    _records.remove(id);
  }

  @override
  Future<void> clear() async {
    _records.clear();
  }
}
