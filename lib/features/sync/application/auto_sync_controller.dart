import 'dart:async';

import '../../../core/ids/entity_id.dart';
import '../../vault/application/vault_record_repository.dart';
import '../../vault/application/vault_service.dart';
import '../domain/sync_provider.dart';
import 'sync_device_service.dart';
import 'sync_record_scope.dart';

enum VaultRecordChangeKind { upsert, delete }

enum VaultRecordChangeOrigin { local, remoteSync }

final _vaultRecordChangeOriginZoneKey = Object();

VaultRecordChangeOrigin get _currentVaultRecordChangeOrigin {
  return Zone.current[_vaultRecordChangeOriginZoneKey]
          as VaultRecordChangeOrigin? ??
      VaultRecordChangeOrigin.local;
}

Future<T> runWithVaultRecordChangeOrigin<T>(
  VaultRecordChangeOrigin origin,
  Future<T> Function() action,
) {
  return runZoned(
    action,
    zoneValues: {_vaultRecordChangeOriginZoneKey: origin},
  );
}

class VaultRecordChange {
  const VaultRecordChange({
    required this.kind,
    required this.id,
    this.type,
    this.origin = VaultRecordChangeOrigin.local,
  });

  final VaultRecordChangeKind kind;
  final VaultRecordId id;
  final String? type;
  final VaultRecordChangeOrigin origin;
}

class VaultRecordChangeBus {
  final StreamController<VaultRecordChange> _controller =
      StreamController<VaultRecordChange>.broadcast(sync: true);

  Stream<VaultRecordChange> get stream => _controller.stream;

  void notify(VaultRecordChange change) {
    if (!_controller.isClosed) {
      _controller.add(change);
    }
  }

  Future<void> close() async {
    await _controller.close();
  }
}

class NotifyingVaultRecordRepository implements VaultRecordRepository {
  const NotifyingVaultRecordRepository({
    required this.inner,
    required this.changes,
  });

  final VaultRecordRepository inner;
  final VaultRecordChangeBus changes;

  @override
  Future<void> upsert(VaultRecordEnvelope envelope) async {
    await inner.upsert(envelope);
    if (_shouldNotifyRecordChange(envelope.id, envelope.type)) {
      changes.notify(
        VaultRecordChange(
          kind: VaultRecordChangeKind.upsert,
          id: envelope.id,
          type: envelope.type,
          origin: _currentVaultRecordChangeOrigin,
        ),
      );
    }
  }

  @override
  Future<void> applyBatch({
    Iterable<VaultRecordEnvelope> upserts = const [],
    Iterable<VaultRecordId> deletes = const [],
  }) async {
    final upsertList = upserts.toList(growable: false);
    final upsertIds = {for (final envelope in upsertList) envelope.id};
    final deleteIdList = [
      for (final id in deletes)
        if (!upsertIds.contains(id)) id,
    ];
    if (upsertList.isEmpty && deleteIdList.isEmpty) {
      return;
    }
    final deletedRecords = <VaultRecordEnvelope>[];
    if (deleteIdList.isNotEmpty) {
      if (deleteIdList.length == 1) {
        final existing = await inner.read(deleteIdList.single);
        if (existing != null) {
          deletedRecords.add(existing);
        }
      } else {
        final deleteSet = deleteIdList.toSet();
        for (final existing in await inner.list()) {
          if (deleteSet.contains(existing.id)) {
            deletedRecords.add(existing);
          }
        }
      }
    }
    await inner.applyBatch(upserts: upsertList, deletes: deleteIdList);
    final origin = _currentVaultRecordChangeOrigin;
    for (final deleted in deletedRecords) {
      if (_shouldNotifyRecordChange(deleted.id, deleted.type)) {
        changes.notify(
          VaultRecordChange(
            kind: VaultRecordChangeKind.delete,
            id: deleted.id,
            type: deleted.type,
            origin: origin,
          ),
        );
      }
    }
    for (final envelope in upsertList) {
      if (_shouldNotifyRecordChange(envelope.id, envelope.type)) {
        changes.notify(
          VaultRecordChange(
            kind: VaultRecordChangeKind.upsert,
            id: envelope.id,
            type: envelope.type,
            origin: origin,
          ),
        );
      }
    }
  }

  @override
  Future<VaultRecordEnvelope?> read(VaultRecordId id) {
    return inner.read(id);
  }

  @override
  Future<List<VaultRecordEnvelope>> list({String? type}) {
    return inner.list(type: type);
  }

  @override
  Future<void> delete(VaultRecordId id) async {
    final existing = await inner.read(id);
    if (existing == null) {
      return;
    }
    await inner.delete(id);
    if (_shouldNotifyRecordChange(id, existing.type)) {
      changes.notify(
        VaultRecordChange(
          kind: VaultRecordChangeKind.delete,
          id: id,
          type: existing.type,
          origin: _currentVaultRecordChangeOrigin,
        ),
      );
    }
  }

  @override
  Future<void> clear() async {
    final records = await inner.list();
    await inner.clear();
    for (final record in records) {
      if (_shouldNotifyRecordChange(record.id, record.type)) {
        changes.notify(
          VaultRecordChange(
            kind: VaultRecordChangeKind.delete,
            id: record.id,
            type: record.type,
            origin: _currentVaultRecordChangeOrigin,
          ),
        );
      }
    }
  }
}

enum AutoSyncPhase { disabled, idle, scheduled, syncing, conflicts, failed }

class AutoSyncStatus {
  const AutoSyncStatus({
    required this.phase,
    this.lastCompletedAt,
    this.lastFailedAt,
    this.lastFailureMessage,
    this.lastFailure,
    this.lastProviderKind,
    this.conflictCount = 0,
    this.recordsUploaded = 0,
    this.recordsDownloaded = 0,
  });

  const AutoSyncStatus.disabled() : this(phase: AutoSyncPhase.disabled);

  final AutoSyncPhase phase;
  final DateTime? lastCompletedAt;
  final DateTime? lastFailedAt;
  final String? lastFailureMessage;
  final Object? lastFailure;
  final SyncProviderKind? lastProviderKind;
  final int conflictCount;
  final int recordsUploaded;
  final int recordsDownloaded;

  bool get enabled => phase != AutoSyncPhase.disabled;

  AutoSyncStatus copyWith({
    AutoSyncPhase? phase,
    DateTime? lastCompletedAt,
    DateTime? lastFailedAt,
    String? lastFailureMessage,
    Object? lastFailure,
    SyncProviderKind? lastProviderKind,
    bool clearFailure = false,
    int? conflictCount,
    int? recordsUploaded,
    int? recordsDownloaded,
  }) {
    return AutoSyncStatus(
      phase: phase ?? this.phase,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      lastFailedAt: clearFailure ? null : lastFailedAt ?? this.lastFailedAt,
      lastFailureMessage: clearFailure
          ? null
          : lastFailureMessage ?? this.lastFailureMessage,
      lastFailure: clearFailure ? null : lastFailure ?? this.lastFailure,
      lastProviderKind: clearFailure
          ? null
          : lastProviderKind ?? this.lastProviderKind,
      conflictCount: conflictCount ?? this.conflictCount,
      recordsUploaded: recordsUploaded ?? this.recordsUploaded,
      recordsDownloaded: recordsDownloaded ?? this.recordsDownloaded,
    );
  }
}

bool _shouldNotifyRecordChange(VaultRecordId id, String type) {
  return !isLocalOnlySyncRecord(id: id, type: type) &&
      type != EncryptedSyncDeviceRepository.recordType &&
      type != 'sync_tombstone' &&
      type != 'sync_manifest';
}
