import 'dart:async';
import 'dart:convert';

import '../../../core/logging/offline_diagnostic_logger.dart';
import '../../../core/ids/entity_id.dart';
import '../../vault/application/vault_record_repository.dart';
import '../../vault/application/vault_service.dart';
import '../domain/sync_provider.dart';
import 'auto_sync_controller.dart';
import 'sync_delete_tombstone_repository.dart';
import 'sync_device_service.dart';
import 'sync_exceptions.dart';
import 'sync_field_merge_service.dart';
import 'sync_record_baseline_repository.dart';
import 'sync_compatibility.dart';
import 'sync_record_scope.dart';
import 'sync_settings_service.dart';

export 'sync_exceptions.dart';

class SyncRunResult {
  const SyncRunResult({
    required this.recordsUploaded,
    this.recordsDownloaded = 0,
    this.recordsUnchanged = 0,
    required this.headerUploaded,
    required this.completedAt,
    this.writerDevice,
    this.remoteDevice,
  });

  final int recordsUploaded;
  final int recordsDownloaded;
  final int recordsUnchanged;
  final bool headerUploaded;
  final DateTime completedAt;
  final SyncDeviceMetadata? writerDevice;
  final SyncDeviceMetadata? remoteDevice;
}

class SyncRecordConflict {
  const SyncRecordConflict({
    required this.id,
    required this.type,
    required this.localRevision,
    required this.remoteRevision,
    required this.title,
    required this.subtitle,
    this.fieldSet,
  });

  final VaultRecordId id;
  final String type;
  final String localRevision;
  final String remoteRevision;
  final String title;
  final String subtitle;
  final SyncConflictFieldSet? fieldSet;
}

class SyncPullResult {
  const SyncPullResult({
    required this.recordsDownloaded,
    required this.recordsUnchanged,
    required this.conflicts,
    this.remoteDevice,
    this.remoteManifest,
    this.verifiedRemoteRecords = const {},
  });

  final Map<String, VaultRecordEnvelope> verifiedRemoteRecords;

  final int recordsDownloaded;
  final int recordsUnchanged;
  final List<SyncRecordConflict> conflicts;
  final SyncDeviceMetadata? remoteDevice;
  final RemoteManifest? remoteManifest;

  bool get hasConflicts => conflicts.isNotEmpty;
}

class SyncMergedConflict {
  const SyncMergedConflict({required this.conflict, required this.mergedJson});

  final SyncRecordConflict conflict;
  final Map<String, Object?> mergedJson;
}

enum SyncConflictResolution { keepLocal, useRemote }

enum _SyncConflictPolicy { report, useRemote, useLatest }

enum _RemoteCompatibilityPolicy { strict, repairHeader }

enum _RecordSource { local, remote }

class RemoteResetMarker {
  const RemoteResetMarker({
    required this.vaultId,
    required this.resetAt,
    this.schemaVersion = 1,
  });

  final int schemaVersion;
  final String vaultId;
  final DateTime resetAt;

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'vaultId': vaultId,
      'resetAt': resetAt.toUtc().toIso8601String(),
    };
  }

  factory RemoteResetMarker.fromJson(Map<String, Object?> json) {
    return RemoteResetMarker(
      schemaVersion: json['schemaVersion'] as int? ?? 1,
      vaultId: json['vaultId'] as String,
      resetAt: DateTime.parse(json['resetAt'] as String),
    );
  }

  List<int> toBytes() => utf8.encode(jsonEncode(toJson()));

  factory RemoteResetMarker.fromBytes(List<int> bytes) {
    try {
      return RemoteResetMarker.fromJson(
        jsonDecode(utf8.decode(bytes)) as Map<String, Object?>,
      );
    } on Object {
      throw const SyncRunException(
        'sync.remote_reset_marker_invalid',
        'Remote vault reset marker is invalid.',
      );
    }
  }
}

class SyncRunService {
  SyncRunService({
    required VaultService vault,
    required VaultRecordRepository records,
    SyncDeviceService? devices,
    SyncFieldMergeService? fieldMerge,
    SyncRecordBaselineRepository? baselines,
    Future<bool> Function()? localDataHealthy,
    DiagnosticLogger diagnosticLogger = const NoopDiagnosticLogger(),
  }) : this._(
         vault,
         records,
         devices,
         fieldMerge ?? const SyncFieldMergeService(),
         baselines ?? InMemorySyncRecordBaselineRepository(),
         localDataHealthy,
         diagnosticLogger,
       );

  SyncRunService._(
    this._vault,
    this._records,
    this._devices,
    this._fieldMerge,
    this._baselines,
    this._localDataHealthy,
    this._diagnosticLogger,
  );

  final VaultService _vault;
  final VaultRecordRepository _records;
  final SyncDeviceService? _devices;
  final SyncFieldMergeService _fieldMerge;
  final SyncRecordBaselineRepository _baselines;
  final Future<bool> Function()? _localDataHealthy;
  final DiagnosticLogger _diagnosticLogger;

  Future<T> _runLoggedSyncOperation<T>(
    String operation,
    SyncProvider provider,
    Future<T> Function() run, {
    Map<String, Object?> startDetails = const {},
    Map<String, Object?> Function(T result)? resultDetails,
  }) async {
    final baseDetails = {
      ...await _syncProviderDetails(provider),
      ...startDetails,
    };
    await _diagnosticLogger.record(
      'sync.$operation.start',
      details: baseDetails,
    );
    try {
      final result = await run();
      await _diagnosticLogger.record(
        'sync.$operation.success',
        details: {
          ...baseDetails,
          if (resultDetails != null) ...resultDetails(result),
        },
      );
      return result;
    } on Object catch (error) {
      await _diagnosticLogger.record(
        'sync.$operation.failure',
        level: DiagnosticLogLevel.error,
        details: {...baseDetails, ..._syncErrorDetails(error)},
      );
      rethrow;
    }
  }

  Future<Map<String, Object?>> _syncProviderDetails(
    SyncProvider provider,
  ) async {
    try {
      final capabilities = await provider.capabilities();
      return {
        'providerKind': capabilities.kind.name,
        'supportsConditionalWrites': capabilities.supportsConditionalWrites,
        'requiresTls': capabilities.requiresTls,
      };
    } on Object {
      return {'providerType': provider.runtimeType.toString()};
    }
  }

  Map<String, Object?> _syncRunResultDetails(SyncRunResult result) {
    return {
      'recordsUploaded': result.recordsUploaded,
      'recordsDownloaded': result.recordsDownloaded,
      'recordsUnchanged': result.recordsUnchanged,
      'headerUploaded': result.headerUploaded,
      'hasWriterDevice': result.writerDevice != null,
      'hasRemoteDevice': result.remoteDevice != null,
    };
  }

  Map<String, Object?> _syncPullResultDetails(SyncPullResult result) {
    return {
      'recordsDownloaded': result.recordsDownloaded,
      'recordsUnchanged': result.recordsUnchanged,
      'conflicts': result.conflicts.length,
      'hasRemoteManifest': result.remoteManifest != null,
      'hasRemoteDevice': result.remoteDevice != null,
    };
  }

  Map<String, Object?> _syncErrorDetails(Object error) {
    return switch (error) {
      SyncRunConflictException(:final code, :final conflicts) => {
        'errorType': 'SyncRunConflictException',
        'code': code,
        'conflicts': conflicts.length,
      },
      SyncRunException(:final code) => {
        'errorType': 'SyncRunException',
        'code': code,
      },
      SyncProviderException(:final code, :final statusCode) => {
        'errorType': 'SyncProviderException',
        'code': code,
        ...statusCode == null ? const {} : {'statusCode': statusCode},
      },
      _ => {'errorType': error.runtimeType.toString()},
    };
  }

  Future<RemoteResetMarker?> readRemoteResetMarker(
    SyncProvider provider,
  ) async {
    final header = _vault.header;
    if (header == null) {
      return null;
    }
    try {
      final marker = RemoteResetMarker.fromBytes(
        await provider.readObject(resetMarkerRef),
      );
      return marker.vaultId == syncVaultId(header) ? marker : null;
    } on SyncProviderException catch (error) {
      if (error.code == 'sync.provider.not_found') {
        return null;
      }
      rethrow;
    }
  }

  Future<bool> isRemoteReset(SyncProvider provider) async {
    return await readRemoteResetMarker(provider) != null;
  }

  Future<void> publishRemoteReset(SyncProvider provider) async {
    await _runLoggedSyncOperation<void>(
      'remote_reset.publish',
      provider,
      () async {
        final header = _vault.header;
        if (header == null) {
          throw const SyncRunException(
            'sync.vault_header_missing',
            'Vault header is missing.',
          );
        }
        final manifest = await provider.readManifest();
        if (manifest == null || manifest.vaultId != syncVaultId(header)) {
          return;
        }
        await _ensureExpectedRemoteCompatible(provider, manifest);
        await provider.writeObject(
          resetMarkerRef,
          RemoteResetMarker(
            vaultId: syncVaultId(header),
            resetAt: DateTime.now().toUtc(),
          ).toBytes(),
        );
        await _clearRemoteSnapshot(provider);
        final baselineContext = await _syncBaselineContext(provider);
        await _baselines.clearForVault(
          providerKind: baselineContext.providerKind,
          vaultId: baselineContext.vaultId,
        );
      },
    );
  }

  Future<SyncRunResult> syncEncryptedSnapshot(
    SyncProvider provider, {
    bool reportConflicts = false,
  }) async {
    return _runLoggedSyncOperation(
      'run',
      provider,
      () async {
        for (var attempt = 0; attempt < 2; attempt += 1) {
          try {
            return await _syncEncryptedSnapshotOnce(
              provider,
              reportConflicts: reportConflicts,
            );
          } on SyncProviderException catch (error) {
            if (attempt == 0 && _isRemoteManifestWriteConflict(error)) {
              continue;
            }
            rethrow;
          }
        }
        throw const SyncRunException(
          'sync.provider.conflict',
          'Remote sync data changed while syncing.',
        );
      },
      startDetails: {'reportConflicts': reportConflicts},
      resultDetails: _syncRunResultDetails,
    );
  }

  Future<SyncRunResult> _syncEncryptedSnapshotOnce(
    SyncProvider provider, {
    required bool reportConflicts,
  }) {
    return _runWithRecordCryptoCache(() async {
      if (await isRemoteReset(provider)) {
        throw const SyncRunException(
          'sync.remote_vault_reset',
          'Remote vault was reset.',
        );
      }
      final pull = await pullEncryptedSnapshot(
        provider,
        missingManifestOk: true,
        reportConflicts: reportConflicts,
        skipRemoteResetCheck: true,
      );
      if (pull.hasConflicts) {
        throw SyncRunConflictException(pull.conflicts);
      }
      final localDeviceRegistered = await _localSyncDeviceRegistered();
      if (localDeviceRegistered &&
          pull.remoteManifest != null &&
          await _remoteSnapshotMatchesLocal(provider, pull.remoteManifest!)) {
        return SyncRunResult(
          recordsUploaded: 0,
          recordsDownloaded: pull.recordsDownloaded,
          recordsUnchanged: pull.recordsUnchanged,
          headerUploaded: false,
          completedAt: DateTime.now().toUtc(),
          remoteDevice: pull.remoteDevice,
        );
      }
      final push = await _pushEncryptedSnapshot(
        provider,
        pruneRemote: true,
        expectedRemoteManifest: pull.remoteManifest,
        verifiedRemoteRecords: pull.verifiedRemoteRecords,
        skipRemoteResetCheck: true,
      );
      return SyncRunResult(
        recordsUploaded: push.recordsUploaded,
        recordsDownloaded: pull.recordsDownloaded,
        recordsUnchanged: pull.recordsUnchanged,
        headerUploaded: push.headerUploaded,
        completedAt: push.completedAt,
        writerDevice: push.writerDevice,
        remoteDevice: pull.remoteDevice,
      );
    });
  }

  Future<SyncPullResult> pullEncryptedSnapshot(
    SyncProvider provider, {
    bool missingManifestOk = false,
    bool reportConflicts = false,
    RemoteManifest? prefetchedManifest,
    bool skipRemoteResetCheck = false,
  }) {
    return _runLoggedSyncOperation(
      'pull',
      provider,
      () => _pullEncryptedSnapshot(
        provider,
        missingManifestOk: missingManifestOk,
        conflictPolicy: reportConflicts
            ? _SyncConflictPolicy.report
            : _SyncConflictPolicy.useLatest,
        prefetchedManifest: prefetchedManifest,
        skipRemoteResetCheck: skipRemoteResetCheck,
      ),
      startDetails: {
        'missingManifestOk': missingManifestOk,
        'reportConflicts': reportConflicts,
      },
      resultDetails: _syncPullResultDetails,
    );
  }

  Future<SyncPullResult> _pullEncryptedSnapshot(
    SyncProvider provider, {
    bool missingManifestOk = false,
    _SyncConflictPolicy conflictPolicy = _SyncConflictPolicy.report,
    RemoteManifest? prefetchedManifest,
    bool skipRemoteResetCheck = false,
  }) {
    // A fresh remote-object cache for each pull, including retries. Never hide
    // corruption or missing objects behind data cached by an earlier sync or
    // another server.
    return _runWithRecordCryptoCache(
      () => runZoned(
        () => _pullEncryptedSnapshotOnce(
          provider,
          missingManifestOk: missingManifestOk,
          conflictPolicy: conflictPolicy,
          prefetchedManifest: prefetchedManifest,
          skipRemoteResetCheck: skipRemoteResetCheck,
        ),
        zoneValues: {
          _remoteEnvelopeCacheKey: <String, Future<VaultRecordEnvelope>>{},
        },
      ),
    );
  }

  Future<SyncPullResult> _pullEncryptedSnapshotOnce(
    SyncProvider provider, {
    required bool missingManifestOk,
    required _SyncConflictPolicy conflictPolicy,
    RemoteManifest? prefetchedManifest,
    bool skipRemoteResetCheck = false,
  }) async {
    _ensureUnlocked();
    if (!skipRemoteResetCheck && await isRemoteReset(provider)) {
      throw const SyncRunException(
        'sync.remote_vault_reset',
        'Remote vault was reset.',
      );
    }
    final manifest = prefetchedManifest ?? await provider.readManifest();
    if (manifest == null) {
      if (missingManifestOk) {
        return const SyncPullResult(
          recordsDownloaded: 0,
          recordsUnchanged: 0,
          conflicts: [],
        );
      }
      throw const SyncRunException(
        'sync.remote_manifest_missing',
        'Remote sync manifest is missing.',
      );
    }
    _validateRemoteManifestIdentity(manifest);
    await readRemoteVaultHeader(provider, manifest);

    final baselineContext = await _syncBaselineContext(provider);
    final (baselines, allLocalEnvelopes) = await (
      _baselines.readForVault(
        providerKind: baselineContext.providerKind,
        vaultId: baselineContext.vaultId,
      ),
      _records.list(),
    ).wait;
    final localEnvelopesById = <VaultRecordId, VaultRecordEnvelope>{
      for (final envelope in allLocalEnvelopes) envelope.id: envelope,
    };
    final manifestData = await _decryptManifest(manifest);
    final recordEntries = _manifestRecords(manifestData);
    final recordEntriesById = {
      for (final entry in recordEntries) entry.id: entry,
    };
    final remoteDevice = _manifestWriterDevice(manifestData);
    final localTombstones = await _localTombstonesFromEnvelopes(
      allLocalEnvelopes,
    );
    await _rejectIfRemoteRevokesLocalDevice(
      provider,
      recordEntries,
      localEnvelopesById: localEnvelopesById,
    );
    final syncableEntries = [
      for (final entry in recordEntries)
        if (!_isLocalOnlySnapshotRecord(id: entry.id, type: entry.type)) entry,
    ];
    final remoteEnvelopes = await _fetchAndVerifyRemoteEnvelopes(
      provider,
      syncableEntries,
    );
    final tombstonesToDelete = <VaultRecordId>{};
    final conflicts = <SyncRecordConflict>[];
    final remoteTombstones = <SyncDeleteTombstone>[];
    final remoteBaselineEnvelopes = <VaultRecordEnvelope>[];
    final pendingUpserts = <VaultRecordId, VaultRecordEnvelope>{};
    final pendingDeletes = <VaultRecordId>{};

    void stageUpsert(VaultRecordEnvelope envelope) {
      pendingDeletes.remove(envelope.id);
      pendingUpserts[envelope.id] = envelope;
      localEnvelopesById[envelope.id] = envelope;
    }

    void stageDelete(VaultRecordId id) {
      pendingUpserts.remove(id);
      pendingDeletes.add(id);
      localEnvelopesById.remove(id);
    }

    var downloaded = 0;
    var unchanged = 0;

    for (final entry in syncableEntries) {
      final remoteEnvelope = remoteEnvelopes[entry.ref.path]!;
      remoteBaselineEnvelopes.add(remoteEnvelope);

      if (remoteEnvelope.type ==
          EncryptedSyncDeleteTombstoneRepository.recordType) {
        final tombstone = await _decodeTombstone(
          remoteEnvelope,
          source: _RecordSource.remote,
        );
        if (isLocalOnlySyncRecord(
          id: tombstone.targetRecordId,
          type: tombstone.targetRecordType,
        )) {
          unchanged += 1;
          continue;
        }
        remoteTombstones.add(tombstone);
        final localEnvelope = localEnvelopesById[remoteEnvelope.id];
        if (localEnvelope == null ||
            localEnvelope.revision != remoteEnvelope.revision) {
          stageUpsert(remoteEnvelope);
          downloaded += 1;
        } else {
          unchanged += 1;
        }
        continue;
      }

      final localTombstone = localTombstones[remoteEnvelope.id];
      if (localTombstone != null) {
        if (_localTombstoneWinsWithoutTimestampComparison(
          tombstone: localTombstone,
          remoteEnvelope: remoteEnvelope,
        )) {
          unchanged += 1;
          continue;
        }
        final remoteModifiedAt = await _recordModifiedAt(
          remoteEnvelope,
          source: _RecordSource.remote,
          provider: provider,
          manifestEntriesById: recordEntriesById,
          localEnvelopesById: localEnvelopesById,
        );
        if (remoteModifiedAt != null &&
            remoteModifiedAt.isAfter(localTombstone.deletedAt)) {
          tombstonesToDelete.add(tombstoneRecordId(remoteEnvelope.id));
          stageUpsert(remoteEnvelope);
          downloaded += 1;
        } else {
          unchanged += 1;
        }
        continue;
      }

      final localEnvelope = localEnvelopesById[remoteEnvelope.id];
      if (localEnvelope == null) {
        stageUpsert(remoteEnvelope);
        downloaded += 1;
        continue;
      }
      if (localEnvelope.revision == remoteEnvelope.revision) {
        unchanged += 1;
        continue;
      }
      final changeComparison = await _compareRecordChanges(
        localEnvelope: localEnvelope,
        remoteEnvelope: remoteEnvelope,
        baseline: baselines[remoteEnvelope.id],
        provider: provider,
        manifestEntriesById: recordEntriesById,
        localEnvelopesById: localEnvelopesById,
      );
      if (_shouldAutoResolveMetadataConflict(remoteEnvelope.type)) {
        if (_remoteRecordWinsFromModifiedTimes(changeComparison)) {
          stageUpsert(remoteEnvelope);
          downloaded += 1;
        } else {
          unchanged += 1;
        }
        continue;
      }
      if (conflictPolicy == _SyncConflictPolicy.useRemote) {
        stageUpsert(remoteEnvelope);
        downloaded += 1;
        continue;
      }
      if (changeComparison.hasBaseline) {
        if (!changeComparison.localChanged) {
          stageUpsert(remoteEnvelope);
          downloaded += 1;
          continue;
        }
        if (!changeComparison.remoteChanged) {
          unchanged += 1;
          continue;
        }
      }
      if (conflictPolicy == _SyncConflictPolicy.useLatest) {
        if (_remoteRecordWinsFromModifiedTimes(changeComparison)) {
          stageUpsert(remoteEnvelope);
          downloaded += 1;
        } else {
          unchanged += 1;
        }
        continue;
      }
      if (!changeComparison.hasBaseline) {
        if (_remoteRecordWinsFromModifiedTimes(changeComparison)) {
          stageUpsert(remoteEnvelope);
          downloaded += 1;
        } else {
          unchanged += 1;
        }
        continue;
      }
      conflicts.add(
        await _buildRecordConflict(
          localEnvelope: localEnvelope,
          remoteEnvelope: remoteEnvelope,
        ),
      );
    }

    for (final tombstone in remoteTombstones) {
      final localEnvelope = localEnvelopesById[tombstone.targetRecordId];
      if (localEnvelope == null) {
        continue;
      }
      final localModifiedAt = await _recordModifiedAt(
        localEnvelope,
        source: _RecordSource.local,
        localEnvelopesById: localEnvelopesById,
      );
      if (localModifiedAt == null ||
          !localModifiedAt.isAfter(tombstone.deletedAt)) {
        stageDelete(tombstone.targetRecordId);
      } else {
        tombstonesToDelete.add(tombstoneRecordId(tombstone.targetRecordId));
      }
    }
    for (final tombstoneRecordId in tombstonesToDelete) {
      if (localEnvelopesById.containsKey(tombstoneRecordId) ||
          pendingUpserts.containsKey(tombstoneRecordId)) {
        stageDelete(tombstoneRecordId);
      }
    }

    if (pendingUpserts.isNotEmpty || pendingDeletes.isNotEmpty) {
      await _applyRemoteSyncedBatch(
        upserts: pendingUpserts.values,
        deletes: pendingDeletes,
      );
    }

    if (conflicts.isEmpty) {
      await _replaceBaselinesForRemoteSnapshot(
        provider,
        envelopes: remoteBaselineEnvelopes,
        manifestEntriesById: recordEntriesById,
      );
    }

    return SyncPullResult(
      recordsDownloaded: downloaded,
      recordsUnchanged: unchanged,
      conflicts: conflicts,
      remoteDevice: remoteDevice,
      remoteManifest: manifest,
      verifiedRemoteRecords: remoteEnvelopes,
    );
  }

  Future<SyncRunResult> resolveConflicts(
    SyncProvider provider,
    SyncConflictResolution resolution, {
    List<SyncRecordConflict> acceptedConflicts = const [],
  }) async {
    return _runLoggedSyncOperation(
      'conflicts.resolve',
      provider,
      () async {
        for (var attempt = 0; attempt < 2; attempt += 1) {
          try {
            return await switch (resolution) {
              SyncConflictResolution.keepLocal => _keepLocalThenPush(
                provider,
                acceptedConflicts: acceptedConflicts,
              ),
              SyncConflictResolution.useRemote => _useRemoteThenPush(provider),
            };
          } on SyncProviderException catch (error) {
            if (attempt == 0 && _isRemoteManifestWriteConflict(error)) {
              continue;
            }
            rethrow;
          }
        }
        throw const SyncRunException(
          'sync.provider.conflict',
          'Remote sync data changed while syncing.',
        );
      },
      startDetails: {
        'resolution': resolution.name,
        'acceptedConflicts': acceptedConflicts.length,
      },
      resultDetails: _syncRunResultDetails,
    );
  }

  Future<SyncRunResult> applyMergedConflicts(
    SyncProvider provider, {
    required List<SyncMergedConflict> merges,
  }) async {
    return _runLoggedSyncOperation(
      'conflicts.merge',
      provider,
      () async {
        if (merges.isEmpty) {
          throw const SyncRunException(
            'sync.conflict_merge_empty',
            'No sync conflicts were selected for merge.',
          );
        }
        for (var attempt = 0; attempt < 2; attempt += 1) {
          final originals = <VaultRecordId, VaultRecordEnvelope>{};
          try {
            final pull = await _pullEncryptedSnapshot(
              provider,
              conflictPolicy: _SyncConflictPolicy.report,
            );
            final unresolved = _unacceptedConflicts(pull.conflicts, [
              for (final merge in merges) merge.conflict,
            ]);
            if (unresolved.isNotEmpty) {
              throw SyncRunConflictException(unresolved);
            }
            for (final merge in merges) {
              final original = await _records.read(merge.conflict.id);
              if (original == null) {
                throw const SyncRunException(
                  'sync.conflict.record_missing',
                  'Conflicting record no longer exists locally.',
                );
              }
              originals.putIfAbsent(original.id, () => original);
              final updated = await _vault.encryptRecord(
                id: original.id,
                type: original.type,
                plaintext: utf8.encode(jsonEncode(merge.mergedJson)),
              );
              await _records.upsert(updated);
            }
            final push = await _pushEncryptedSnapshot(
              provider,
              pruneRemote: true,
              expectedRemoteManifest: pull.remoteManifest,
              verifiedRemoteRecords: pull.verifiedRemoteRecords,
            );
            return SyncRunResult(
              recordsUploaded: push.recordsUploaded,
              recordsDownloaded: pull.recordsDownloaded,
              recordsUnchanged: pull.recordsUnchanged,
              headerUploaded: push.headerUploaded,
              completedAt: push.completedAt,
              writerDevice: push.writerDevice,
              remoteDevice: pull.remoteDevice,
            );
          } on SyncProviderException catch (error) {
            await _restoreOriginalRecords(originals);
            if (attempt == 0 && _isRemoteManifestWriteConflict(error)) {
              continue;
            }
            rethrow;
          } on Object {
            await _restoreOriginalRecords(originals);
            rethrow;
          }
        }
        throw const SyncRunException(
          'sync.provider.conflict',
          'Remote sync data changed while syncing.',
        );
      },
      startDetails: {'mergeCount': merges.length},
      resultDetails: _syncRunResultDetails,
    );
  }

  Future<SyncRunResult> _useRemoteThenPush(SyncProvider provider) async {
    final pull = await _pullEncryptedSnapshot(
      provider,
      conflictPolicy: _SyncConflictPolicy.useRemote,
    );
    final push = await _pushEncryptedSnapshot(
      provider,
      pruneRemote: true,
      expectedRemoteManifest: pull.remoteManifest,
      verifiedRemoteRecords: pull.verifiedRemoteRecords,
    );
    return SyncRunResult(
      recordsUploaded: push.recordsUploaded,
      recordsDownloaded: pull.recordsDownloaded,
      recordsUnchanged: pull.recordsUnchanged,
      headerUploaded: push.headerUploaded,
      completedAt: push.completedAt,
      writerDevice: push.writerDevice,
      remoteDevice: pull.remoteDevice,
    );
  }

  Future<SyncRunResult> _keepLocalThenPush(
    SyncProvider provider, {
    required List<SyncRecordConflict> acceptedConflicts,
  }) async {
    final pull = await _pullEncryptedSnapshot(
      provider,
      conflictPolicy: _SyncConflictPolicy.report,
    );
    final unresolved = _unacceptedConflicts(pull.conflicts, acceptedConflicts);
    if (unresolved.isNotEmpty) {
      throw SyncRunConflictException(unresolved);
    }
    final push = await _pushEncryptedSnapshot(
      provider,
      pruneRemote: true,
      expectedRemoteManifest: pull.remoteManifest,
      verifiedRemoteRecords: pull.verifiedRemoteRecords,
    );
    return SyncRunResult(
      recordsUploaded: push.recordsUploaded,
      recordsDownloaded: pull.recordsDownloaded,
      recordsUnchanged: pull.recordsUnchanged,
      headerUploaded: push.headerUploaded,
      completedAt: push.completedAt,
      writerDevice: push.writerDevice,
      remoteDevice: pull.remoteDevice,
    );
  }

  Future<SyncRunResult> pushEncryptedSnapshot(SyncProvider provider) async {
    return _runLoggedSyncOperation('push', provider, () async {
      final manifest = await provider.readManifest();
      await _ensureExpectedRemoteCompatible(provider, manifest);
      return _pushEncryptedSnapshot(
        provider,
        pruneRemote: true,
        expectedRemoteManifest: manifest,
      );
    }, resultDetails: _syncRunResultDetails);
  }

  Future<SyncRunResult> publishInitialEncryptedSnapshot(
    SyncProvider provider,
  ) async {
    return _runLoggedSyncOperation(
      'push_initial',
      provider,
      () => _pushEncryptedSnapshot(
        provider,
        pruneRemote: true,
        expectedRemoteManifest: null,
        cleanupPartialRemoteObjectsOnFailure: true,
      ),
      resultDetails: _syncRunResultDetails,
    );
  }

  Future<SyncRunResult> _pushEncryptedSnapshot(
    SyncProvider provider, {
    required bool pruneRemote,
    RemoteManifest? expectedRemoteManifest,
    bool cleanupPartialRemoteObjectsOnFailure = false,
    Map<String, VaultRecordEnvelope> verifiedRemoteRecords = const {},
    _RemoteCompatibilityPolicy compatibilityPolicy =
        _RemoteCompatibilityPolicy.strict,
    bool skipRemoteResetCheck = false,
  }) {
    return _runWithRecordCryptoCache(() async {
      final header = _vault.header;
      if (header == null) {
        throw const SyncRunException(
          'sync.vault_header_missing',
          'Vault header is missing.',
        );
      }
      _ensureUnlocked();
      if (!skipRemoteResetCheck && await isRemoteReset(provider)) {
        throw const SyncRunException(
          'sync.remote_vault_reset',
          'Remote vault was reset.',
        );
      }
      switch (compatibilityPolicy) {
        case _RemoteCompatibilityPolicy.strict:
          await _ensureExpectedRemoteCompatible(
            provider,
            expectedRemoteManifest,
          );
        case _RemoteCompatibilityPolicy.repairHeader:
          await _ensureExpectedRemoteCompatibleForRepair(
            provider,
            expectedRemoteManifest,
          );
      }

      final writerDevice = await _devices?.touchLocalDevice();
      final envelopes = await _syncableLocalRecords();
      final manifestRecords = <Map<String, Object?>>[];
      final desiredRecordPaths = <String>{};
      final uploadedRefs = <RemoteObjectRef>[];
      final recordsToUpload = <(RemoteObjectRef, VaultRecordEnvelope)>[];
      final vaultId = syncVaultId(header);
      final headerRef = RemoteObjectRef(_headerObjectPath(vaultId));
      try {
        for (final envelope in envelopes) {
          final ref = RemoteObjectRef(
            _recordObjectPath(envelope.id.value, envelope.revision),
          );
          final verified = verifiedRemoteRecords[ref.path];
          if (verified == null ||
              !_sameEnvelopeContents(verified, envelope)) {
            recordsToUpload.add((ref, envelope));
          }
          desiredRecordPaths.add(ref.path);
          manifestRecords.add({
            'id': envelope.id.value,
            'type': envelope.type,
            'revision': envelope.revision,
            'path': ref.path,
          });
        }

        final headerBytes = utf8.encode(
          jsonEncode(_syncHeaderForRemote(header).toJson()),
        );
        if (provider is BatchSyncProvider) {
          final batchObjects = <RemoteObjectRef, List<int>>{
            for (final (ref, envelope) in recordsToUpload)
              ref: utf8.encode(jsonEncode(envelope.toJson())),
            headerRef: headerBytes,
          };
          if (cleanupPartialRemoteObjectsOnFailure) {
            uploadedRefs.addAll(batchObjects.keys);
          }
          await provider.writeObjects(batchObjects);
          if (!cleanupPartialRemoteObjectsOnFailure) {
            uploadedRefs.addAll(batchObjects.keys);
          }
        } else {
          await _forEachSyncObject(recordsToUpload, (record) async {
            final (ref, envelope) = record;
            await _writeUploadedObject(
              provider,
              ref,
              utf8.encode(jsonEncode(envelope.toJson())),
            );
            uploadedRefs.add(ref);
          });

          await _writeUploadedObject(provider, headerRef, headerBytes);
          uploadedRefs.add(headerRef);
        }

        final manifestPlaintext = utf8.encode(
          jsonEncode({
            'schemaVersion': 1,
            'createdAt': DateTime.now().toUtc().toIso8601String(),
            'headerPath': headerRef.path,
            if (writerDevice != null) 'writerDevice': writerDevice.toJson(),
            'records': manifestRecords,
          }),
        );
        final manifestEnvelope = await _vault.encryptRecord(
          id: _manifestRecordId,
          type: 'sync_manifest',
          plaintext: manifestPlaintext,
        );
        await provider.writeManifestIfUnchanged(
          RemoteManifest(
            vaultId: vaultId,
            protocolVersion: 1,
            headerPath: headerRef.path,
            encryptedPayload: utf8.encode(
              jsonEncode(manifestEnvelope.toJson()),
            ),
            snapshotObjectPaths: [
              headerRef.path,
              ...desiredRecordPaths.toList()..sort(),
            ],
          ),
          expectedRemoteManifest,
        );
      } catch (_) {
        if (cleanupPartialRemoteObjectsOnFailure) {
          await _cleanupUploadedRemoteObjectsBestEffort(provider, uploadedRefs);
        }
        rethrow;
      }

      if (pruneRemote) {
        await _prunePreviousRemoteRecords(
          provider,
          previousManifest: expectedRemoteManifest,
          desiredRecordPaths: desiredRecordPaths,
        );
      }

      await _replaceBaselinesForCurrentLocalSnapshot(
        provider,
        envelopes: envelopes,
      );

      return SyncRunResult(
        recordsUploaded: recordsToUpload.length,
        headerUploaded: true,
        completedAt: DateTime.now().toUtc(),
        writerDevice: writerDevice,
      );
    });
  }

  Future<void> _prunePreviousRemoteRecords(
    SyncProvider provider, {
    required RemoteManifest? previousManifest,
    required Set<String> desiredRecordPaths,
  }) async {
    if (previousManifest == null) {
      return;
    }
    final previousRecordPaths = await _manifestRecordPathsForPrune(
      previousManifest,
    );
    if (previousRecordPaths == null) {
      return;
    }
    final stalePaths = previousRecordPaths.difference(desiredRecordPaths);
    if (stalePaths.isEmpty) {
      return;
    }
    if (provider is BatchSyncProvider) {
      await provider.deleteObjects([
        for (final path in stalePaths) RemoteObjectRef(path),
      ]);
      return;
    }
    for (final path in stalePaths) {
      await _deleteRemoteObjectIfExists(provider, RemoteObjectRef(path));
    }
  }

  Future<Set<String>?> _manifestRecordPathsForPrune(
    RemoteManifest manifest,
  ) async {
    try {
      final manifestData = await _decryptManifest(manifest);
      return {
        for (final entry in _manifestRecords(manifestData))
          if (entry.ref.path.startsWith('records/')) entry.ref.path,
      };
    } on Object {
      return null;
    }
  }

  Future<void> _clearRemoteSnapshot(SyncProvider provider) async {
    final refsToDelete = <RemoteObjectRef>[];
    for (final prefix in const ['records/', 'vault/']) {
      final refs = await provider.listRecordObjects(prefix: prefix);
      for (final ref in refs) {
        if (ref.path == resetMarkerRef.path) {
          continue;
        }
        refsToDelete.add(ref);
      }
    }
    if (provider is BatchSyncProvider) {
      if (refsToDelete.isNotEmpty) {
        await provider.deleteObjects(refsToDelete);
      }
      await provider.deleteObjects(const [_manifestRef]);
      return;
    }
    for (final ref in refsToDelete) {
      await _deleteRemoteObjectIfExists(provider, ref);
    }
    await _deleteRemoteObjectIfExists(provider, _manifestRef);
  }

  Future<void> _deleteRemoteObjectIfExists(
    SyncProvider provider,
    RemoteObjectRef ref,
  ) async {
    try {
      await provider.deleteObject(ref);
    } on SyncProviderException catch (error) {
      if (error.code == 'sync.provider.not_found') {
        return;
      }
      rethrow;
    }
  }

  Future<void> _writeUploadedObject(
    SyncProvider provider,
    RemoteObjectRef ref,
    List<int> bytes,
  ) {
    return provider.writeObject(ref, bytes);
  }

  Future<void> _cleanupUploadedRemoteObjectsBestEffort(
    SyncProvider provider,
    List<RemoteObjectRef> refs,
  ) async {
    if (refs.isEmpty) {
      return;
    }
    if (provider is BatchSyncProvider) {
      try {
        await provider.deleteObjects(refs.reversed);
        return;
      } on Object {
        // Keep the original upload/manifest error visible to callers.
        return;
      }
    }
    for (final ref in refs.reversed) {
      try {
        await _deleteRemoteObjectIfExists(provider, ref);
      } on Object {
        // Keep the original upload/manifest error visible to callers.
      }
    }
  }

  Future<void> _applyRemoteSyncedBatch({
    Iterable<VaultRecordEnvelope> upserts = const [],
    Iterable<VaultRecordId> deletes = const [],
  }) {
    return runWithVaultRecordChangeOrigin(
      VaultRecordChangeOrigin.remoteSync,
      () => _records.applyBatch(upserts: upserts, deletes: deletes),
    );
  }

  Future<void> _restoreOriginalRecords(
    Map<VaultRecordId, VaultRecordEnvelope> originals,
  ) async {
    for (final original in originals.values) {
      await _records.upsert(original);
    }
  }

  Future<SyncRunResult> pushEncryptedSnapshotForRepair(
    SyncProvider provider,
  ) async {
    await _ensureLocalDataHealthyForRepair();
    return _retryOnRemoteManifestConflict(() async {
      final manifest = await provider.readManifest();
      return _pushEncryptedSnapshot(
        provider,
        pruneRemote: true,
        expectedRemoteManifest: manifest,
        compatibilityPolicy: _RemoteCompatibilityPolicy.repairHeader,
      );
    });
  }

  Future<SyncRunResult> restoreLocalFromRemoteForRepair(
    SyncProvider provider,
  ) async {
    return _retryOnRemoteManifestConflict(() async {
      final pull = await _pullEncryptedSnapshot(
        provider,
        conflictPolicy: _SyncConflictPolicy.useRemote,
      );
      final push = await _pushEncryptedSnapshot(
        provider,
        pruneRemote: true,
        expectedRemoteManifest: pull.remoteManifest,
        verifiedRemoteRecords: pull.verifiedRemoteRecords,
      );
      return SyncRunResult(
        recordsUploaded: push.recordsUploaded,
        recordsDownloaded: pull.recordsDownloaded,
        recordsUnchanged: pull.recordsUnchanged,
        headerUploaded: push.headerUploaded,
        completedAt: push.completedAt,
        writerDevice: push.writerDevice,
        remoteDevice: pull.remoteDevice,
      );
    });
  }

  Future<Map<String, Object?>> _decryptManifest(RemoteManifest manifest) async {
    try {
      final envelope = VaultRecordEnvelope.fromJson(
        jsonDecode(utf8.decode(manifest.encryptedPayload))
            as Map<String, Object?>,
      );
      final plaintext = await _decryptEnvelopeCached(envelope);
      return jsonDecode(utf8.decode(plaintext)) as Map<String, Object?>;
    } on SyncRunException {
      rethrow;
    } on Object {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync manifest is invalid or corrupted.',
      );
    }
  }

  Future<bool> _remoteSnapshotMatchesLocal(
    SyncProvider provider,
    RemoteManifest manifest,
  ) async {
    final header = _vault.header;
    if (header == null) {
      return false;
    }
    final remoteHeader = await _tryReadRemoteHeader(provider, manifest);
    if (remoteHeader == null) {
      return false;
    }
    if (!_sameHeader(_syncHeaderForRemote(header), remoteHeader)) {
      return false;
    }
    final manifestData = await _decryptManifest(manifest);
    final remoteRecords = [
      for (final entry in _manifestRecords(manifestData))
        if (!_isLocalOnlySnapshotRecord(id: entry.id, type: entry.type)) entry,
    ];
    final localRecords = await _syncableLocalRecords();
    if (remoteRecords.length != localRecords.length) {
      return false;
    }
    final remoteById = {for (final entry in remoteRecords) entry.id: entry};
    for (final local in localRecords) {
      final remote = remoteById[local.id];
      if (remote == null ||
          remote.type != local.type ||
          remote.revision != local.revision) {
        return false;
      }
    }
    return true;
  }

  Future<bool> _localSyncDeviceRegistered() async {
    final devices = _devices;
    if (devices == null) {
      return true;
    }
    return await devices.readLocalDevice() != null;
  }

  Future<VaultHeader?> _tryReadRemoteHeader(
    SyncProvider provider,
    RemoteManifest manifest,
  ) async {
    try {
      return await readRemoteVaultHeader(provider, manifest);
    } on SyncRunException catch (error) {
      if (error.code == 'sync.remote_vault_schema_unsupported') {
        rethrow;
      }
      return null;
    } on Object {
      return null;
    }
  }

  void _validateRemoteManifestIdentity(RemoteManifest manifest) {
    validateRemoteManifestProtocol(manifest);
    final header = _vault.header;
    if (header == null) {
      throw const SyncRunException(
        'sync.vault_header_missing',
        'Vault header is missing.',
      );
    }
    if (manifest.vaultId != syncVaultId(header)) {
      throw const SyncRunException(
        'sync.remote_manifest_wrong_vault',
        'Remote sync data belongs to another vault.',
      );
    }
  }

  Future<void> _ensureExpectedRemoteCompatible(
    SyncProvider provider,
    RemoteManifest? manifest,
  ) async {
    if (manifest == null) {
      return;
    }
    validateRemoteManifestProtocol(manifest);
    await readRemoteVaultHeader(provider, manifest);
  }

  Future<void> _ensureExpectedRemoteCompatibleForRepair(
    SyncProvider provider,
    RemoteManifest? manifest,
  ) async {
    if (manifest == null) {
      return;
    }
    validateRemoteManifestProtocol(manifest);
    try {
      await readRemoteVaultHeader(provider, manifest);
    } on SyncRunException catch (error) {
      if (error.code == 'sync.remote_header_missing' ||
          error.code == 'sync.remote_header_invalid') {
        return;
      }
      rethrow;
    }
  }

  List<_ManifestRecordEntry> _manifestRecords(Map<String, Object?> manifest) {
    final rawRecords = manifest['records'];
    if (rawRecords is! List<Object?>) {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync manifest is invalid.',
      );
    }
    try {
      return [
        for (final rawRecord in rawRecords)
          _ManifestRecordEntry.fromJson(
            Map<String, Object?>.from(rawRecord as Map<Object?, Object?>),
          ),
      ];
    } on Object {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync manifest is invalid.',
      );
    }
  }

  SyncDeviceMetadata? _manifestWriterDevice(Map<String, Object?> manifest) {
    final rawDevice = manifest['writerDevice'];
    if (rawDevice == null) {
      return null;
    }
    if (rawDevice is! Map<Object?, Object?>) {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync manifest is invalid.',
      );
    }
    try {
      return SyncDeviceMetadata.fromJson(Map<String, Object?>.from(rawDevice));
    } on Object {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync manifest is invalid.',
      );
    }
  }

  void _ensureUnlocked() {
    if (_vault.state != VaultState.unlocked) {
      throw const SyncRunException(
        'sync.vault_locked',
        'Unlock the vault before syncing.',
      );
    }
  }

  Future<void> _ensureLocalDataHealthyForRepair() async {
    final check = _localDataHealthy;
    if (check == null || await check()) {
      return;
    }
    throw const SyncRunException(
      'sync.local_unhealthy',
      'Local vault data needs recovery before rebuilding remote sync.',
    );
  }

  Future<Map<VaultRecordId, SyncDeleteTombstone>> _localTombstonesFromEnvelopes(
    List<VaultRecordEnvelope> envelopes,
  ) async {
    final tombstones = <VaultRecordId, SyncDeleteTombstone>{};
    for (final envelope in envelopes) {
      if (envelope.type != EncryptedSyncDeleteTombstoneRepository.recordType) {
        continue;
      }
      final tombstone = await _decodeTombstone(
        envelope,
        source: _RecordSource.local,
      );
      if (isLocalOnlySyncRecord(
        id: tombstone.targetRecordId,
        type: tombstone.targetRecordType,
      )) {
        continue;
      }
      tombstones[tombstone.targetRecordId] = tombstone;
    }
    return tombstones;
  }

  Future<List<VaultRecordEnvelope>> _syncableLocalRecords() async {
    return [
      for (final envelope in await _records.list())
        if (!_isLocalOnlySnapshotRecord(id: envelope.id, type: envelope.type))
          envelope,
    ];
  }

  Future<void> _rejectIfRemoteRevokesLocalDevice(
    SyncProvider provider,
    List<_ManifestRecordEntry> recordEntries, {
    required Map<VaultRecordId, VaultRecordEnvelope> localEnvelopesById,
  }) async {
    final devices = _devices;
    if (devices == null) {
      return;
    }
    final tombstoneEntries = [
      for (final entry in recordEntries)
        if (entry.type == EncryptedSyncDeleteTombstoneRepository.recordType)
          entry,
    ];
    if (tombstoneEntries.isEmpty) {
      return;
    }
    if (provider is BatchSyncProvider && tombstoneEntries.length > 1) {
      await _warmRemoteEnvelopeBatchCache(provider, tombstoneEntries);
    }
    for (final entry in tombstoneEntries) {
      final remoteEnvelope = await _readRemoteEnvelope(provider, entry.ref);
      _validateRemoteEnvelopeEntry(remoteEnvelope, entry);
      final tombstone = await _decodeTombstone(
        remoteEnvelope,
        source: _RecordSource.remote,
      );
      if (!await devices.isLocalDeviceTombstone(tombstone)) {
        continue;
      }
      final deletes = localEnvelopesById.containsKey(tombstone.targetRecordId)
          ? <VaultRecordId>[tombstone.targetRecordId]
          : const <VaultRecordId>[];
      await _applyRemoteSyncedBatch(
        upserts: [remoteEnvelope],
        deletes: deletes,
      );
      throw const SyncDeviceException(
        'sync.device.revoked',
        'This device has been removed from encrypted sync. Re-enable sync with a new device registration.',
      );
    }
  }

  Future<Map<String, VaultRecordEnvelope>> _fetchAndVerifyRemoteEnvelopes(
    SyncProvider provider,
    List<_ManifestRecordEntry> entries,
  ) async {
    if (entries.isEmpty) {
      return const {};
    }
    final remoteEnvelopes = <String, VaultRecordEnvelope>{};
    if (provider is BatchSyncProvider) {
      await _warmRemoteEnvelopeBatchCache(provider, entries);
      for (final entry in entries) {
        final envelope = await _readRemoteEnvelope(provider, entry.ref);
        _validateRemoteEnvelopeEntry(envelope, entry);
        await _authenticateRemoteEnvelope(envelope);
        remoteEnvelopes[entry.ref.path] = envelope;
      }
      return remoteEnvelopes;
    }
    await _forEachSyncObject(entries, (entry) async {
      final envelope = await _readRemoteEnvelope(provider, entry.ref);
      _validateRemoteEnvelopeEntry(envelope, entry);
      await _authenticateRemoteEnvelope(envelope);
      remoteEnvelopes[entry.ref.path] = envelope;
    });
    return remoteEnvelopes;
  }

  Future<void> _authenticateRemoteEnvelope(VaultRecordEnvelope envelope) async {
    try {
      await _decryptEnvelopeCached(envelope);
    } on VaultException {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync record is invalid or corrupted.',
      );
    }
  }

  Future<void> _warmRemoteEnvelopeBatchCache(
    BatchSyncProvider provider,
    List<_ManifestRecordEntry> entries,
  ) async {
    final cache =
        Zone.current[_remoteEnvelopeCacheKey]
            as Map<String, Future<VaultRecordEnvelope>>?;
    final refsToFetch = <RemoteObjectRef>[];
    final seenPaths = <String>{};
    for (final entry in entries) {
      final path = entry.ref.path;
      if ((cache != null && cache.containsKey(path)) || !seenPaths.add(path)) {
        continue;
      }
      refsToFetch.add(entry.ref);
    }
    if (refsToFetch.isEmpty) {
      return;
    }
    final fetched = await provider.readObjects(refsToFetch);
    if (cache == null) {
      return;
    }
    for (final ref in refsToFetch) {
      final bytes = fetched[ref.path];
      if (bytes == null) {
        cache[ref.path] = Future<VaultRecordEnvelope>.error(
          const SyncRunException(
            'sync.remote_manifest_invalid',
            'Remote sync record is invalid or corrupted.',
          ),
        )..ignore();
        continue;
      }
      try {
        final envelope = VaultRecordEnvelope.fromJson(
          jsonDecode(utf8.decode(bytes)) as Map<String, Object?>,
        );
        cache[ref.path] = Future<VaultRecordEnvelope>.value(envelope);
      } on Object {
        cache[ref.path] = Future<VaultRecordEnvelope>.error(
          const SyncRunException(
            'sync.remote_manifest_invalid',
            'Remote sync record is invalid or corrupted.',
          ),
        )..ignore();
      }
    }
  }

  Future<VaultRecordEnvelope> _readRemoteEnvelope(
    SyncProvider provider,
    RemoteObjectRef ref,
  ) {
    final cache =
        Zone.current[_remoteEnvelopeCacheKey]
            as Map<String, Future<VaultRecordEnvelope>>?;
    return cache?.putIfAbsent(
          ref.path,
          () => _readRemoteEnvelopeUncached(provider, ref),
        ) ??
        _readRemoteEnvelopeUncached(provider, ref);
  }

  Future<VaultRecordEnvelope> _readRemoteEnvelopeUncached(
    SyncProvider provider,
    RemoteObjectRef ref,
  ) async {
    try {
      return VaultRecordEnvelope.fromJson(
        jsonDecode(utf8.decode(await provider.readObject(ref)))
            as Map<String, Object?>,
      );
    } on SyncRunException {
      rethrow;
    } on Object {
      throw const SyncRunException(
        'sync.remote_manifest_invalid',
        'Remote sync record is invalid or corrupted.',
      );
    }
  }

  Future<List<int>> _decryptEnvelopeCached(VaultRecordEnvelope envelope) async {
    final cache =
        Zone.current[_decryptedPlaintextCacheKey]
            as Map<VaultRecordEnvelope, List<int>>?;
    if (cache != null) {
      final cached = cache[envelope];
      if (cached != null) {
        return cached;
      }
    }
    final plaintext = await _vault.decryptRecord(envelope);
    cache?[envelope] = plaintext;
    return plaintext;
  }

  Future<Object?> _decodeEnvelopeJsonCached(
    VaultRecordEnvelope envelope,
  ) async {
    final jsonCache =
        Zone.current[_decodedJsonCacheKey]
            as Map<VaultRecordEnvelope, Object?>?;
    if (jsonCache != null && jsonCache.containsKey(envelope)) {
      return jsonCache[envelope];
    }
    final plaintext = await _decryptEnvelopeCached(envelope);
    final decoded = jsonDecode(utf8.decode(plaintext));
    jsonCache?[envelope] = decoded;
    return decoded;
  }

  void _validateRemoteEnvelopeEntry(
    VaultRecordEnvelope envelope,
    _ManifestRecordEntry entry,
  ) {
    if (envelope.id != entry.id ||
        envelope.type != entry.type ||
        envelope.revision != entry.revision) {
      throw const SyncRunException(
        'sync.remote_manifest_mismatch',
        'Remote sync manifest does not match its record objects.',
      );
    }
  }

  Future<SyncDeleteTombstone> _decodeTombstone(
    VaultRecordEnvelope envelope, {
    required _RecordSource source,
  }) async {
    try {
      final decoded = await _decodeEnvelopeJsonCached(envelope);
      return SyncDeleteTombstone.fromJson(decoded as Map<String, Object?>);
    } on VaultException {
      throw SyncRunException(
        source == _RecordSource.remote
            ? 'sync.remote_manifest_invalid'
            : 'sync.local_unhealthy',
        source == _RecordSource.remote
            ? 'Remote sync tombstone is invalid or corrupted.'
            : 'Local vault data needs recovery before syncing.',
      );
    } on FormatException {
      throw SyncRunException(
        source == _RecordSource.remote
            ? 'sync.remote_manifest_invalid'
            : 'sync.local_unhealthy',
        source == _RecordSource.remote
            ? 'Remote sync tombstone is invalid.'
            : 'Local tombstone data needs recovery before syncing.',
      );
    } on TypeError {
      throw SyncRunException(
        source == _RecordSource.remote
            ? 'sync.remote_manifest_invalid'
            : 'sync.local_unhealthy',
        source == _RecordSource.remote
            ? 'Remote sync tombstone is invalid.'
            : 'Local tombstone data needs recovery before syncing.',
      );
    }
  }

  Future<_SyncBaselineContext> _syncBaselineContext(
    SyncProvider provider,
  ) async {
    final header = _vault.header;
    if (header == null) {
      throw const SyncRunException(
        'sync.vault_header_missing',
        'Vault header is missing.',
      );
    }
    final capabilities = await provider.capabilities();
    return _SyncBaselineContext(
      providerKind: capabilities.kind,
      vaultId: syncVaultId(header),
    );
  }

  Future<void> _replaceBaselinesForCurrentLocalSnapshot(
    SyncProvider provider, {
    List<VaultRecordEnvelope>? envelopes,
  }) async {
    final baselineContext = await _syncBaselineContext(provider);
    final snapshot = envelopes ?? await _syncableLocalRecords();
    final snapshotById = <VaultRecordId, VaultRecordEnvelope>{
      for (final envelope in snapshot) envelope.id: envelope,
    };
    await _baselines.replaceForVault(
      providerKind: baselineContext.providerKind,
      vaultId: baselineContext.vaultId,
      records: await _baselineEntriesForEnvelopes(
        snapshot,
        source: _RecordSource.local,
        localEnvelopesById: snapshotById,
      ),
    );
  }

  Future<void> _replaceBaselinesForRemoteSnapshot(
    SyncProvider provider, {
    required List<VaultRecordEnvelope> envelopes,
    required Map<VaultRecordId, _ManifestRecordEntry> manifestEntriesById,
  }) async {
    final baselineContext = await _syncBaselineContext(provider);
    await _baselines.replaceForVault(
      providerKind: baselineContext.providerKind,
      vaultId: baselineContext.vaultId,
      records: await _baselineEntriesForEnvelopes(
        envelopes,
        source: _RecordSource.remote,
        provider: provider,
        manifestEntriesById: manifestEntriesById,
      ),
    );
  }

  Future<List<SyncRecordBaselineEntry>> _baselineEntriesForEnvelopes(
    List<VaultRecordEnvelope> envelopes, {
    required _RecordSource source,
    SyncProvider? provider,
    Map<VaultRecordId, _ManifestRecordEntry>? manifestEntriesById,
    Map<VaultRecordId, VaultRecordEnvelope>? localEnvelopesById,
  }) async {
    final entries = <SyncRecordBaselineEntry>[];
    for (final envelope in envelopes) {
      entries.add(
        SyncRecordBaselineEntry(
          recordId: envelope.id,
          recordType: envelope.type,
          revision: envelope.revision,
          modifiedAt: await _recordModifiedAt(
            envelope,
            source: source,
            provider: provider,
            manifestEntriesById: manifestEntriesById,
            localEnvelopesById: localEnvelopesById,
          ),
        ),
      );
    }
    return entries;
  }

  Future<_RecordChangeComparison> _compareRecordChanges({
    required VaultRecordEnvelope localEnvelope,
    required VaultRecordEnvelope remoteEnvelope,
    required SyncRecordBaseline? baseline,
    required SyncProvider provider,
    required Map<VaultRecordId, _ManifestRecordEntry> manifestEntriesById,
    Map<VaultRecordId, VaultRecordEnvelope>? localEnvelopesById,
  }) async {
    final localModifiedAt = await _recordModifiedAt(
      localEnvelope,
      source: _RecordSource.local,
      localEnvelopesById: localEnvelopesById,
    );
    final remoteModifiedAt = await _recordModifiedAt(
      remoteEnvelope,
      source: _RecordSource.remote,
      provider: provider,
      manifestEntriesById: manifestEntriesById,
      localEnvelopesById: localEnvelopesById,
    );
    return _RecordChangeComparison(
      baseline: baseline,
      localModifiedAt: localModifiedAt,
      remoteModifiedAt: remoteModifiedAt,
      localChanged: _changedSinceBaseline(
        envelope: localEnvelope,
        modifiedAt: localModifiedAt,
        baseline: baseline,
      ),
      remoteChanged: _changedSinceBaseline(
        envelope: remoteEnvelope,
        modifiedAt: remoteModifiedAt,
        baseline: baseline,
      ),
    );
  }

  Future<DateTime?> _recordModifiedAt(
    VaultRecordEnvelope envelope, {
    required _RecordSource source,
    SyncProvider? provider,
    Map<VaultRecordId, _ManifestRecordEntry>? manifestEntriesById,
    Map<VaultRecordId, VaultRecordEnvelope>? localEnvelopesById,
  }) async {
    try {
      final decoded = await _decodeEnvelopeJsonCached(envelope);
      if (decoded is! Map<String, Object?>) {
        return await _relatedRecordModifiedAt(
          envelope,
          source: source,
          provider: provider,
          manifestEntriesById: manifestEntriesById,
          localEnvelopesById: localEnvelopesById,
        );
      }
      return _timestampFromRecordJson(envelope.type, decoded) ??
          await _relatedRecordModifiedAt(
            envelope,
            source: source,
            provider: provider,
            manifestEntriesById: manifestEntriesById,
            localEnvelopesById: localEnvelopesById,
          );
    } on VaultException {
      throw SyncRunException(
        source == _RecordSource.remote
            ? 'sync.remote_manifest_invalid'
            : 'sync.local_unhealthy',
        source == _RecordSource.remote
            ? 'Remote sync record is invalid or corrupted.'
            : 'Local vault data needs recovery before syncing.',
      );
    } on FormatException {
      return _relatedRecordModifiedAt(
        envelope,
        source: source,
        provider: provider,
        manifestEntriesById: manifestEntriesById,
        localEnvelopesById: localEnvelopesById,
      );
    } on TypeError {
      return _relatedRecordModifiedAt(
        envelope,
        source: source,
        provider: provider,
        manifestEntriesById: manifestEntriesById,
        localEnvelopesById: localEnvelopesById,
      );
    }
  }

  Future<DateTime?> _relatedRecordModifiedAt(
    VaultRecordEnvelope envelope, {
    required _RecordSource source,
    SyncProvider? provider,
    Map<VaultRecordId, _ManifestRecordEntry>? manifestEntriesById,
    Map<VaultRecordId, VaultRecordEnvelope>? localEnvelopesById,
  }) async {
    final relatedId = _relatedTimestampRecordId(envelope);
    if (relatedId == null) {
      return null;
    }

    final relatedEnvelope = switch (source) {
      _RecordSource.local =>
        localEnvelopesById != null
            ? localEnvelopesById[relatedId]
            : await _records.read(relatedId),
      _RecordSource.remote => await _readRemoteRelatedEnvelope(
        provider: provider,
        manifestEntriesById: manifestEntriesById,
        id: relatedId,
      ),
    };
    if (relatedEnvelope == null) {
      return null;
    }
    return _recordModifiedAt(
      relatedEnvelope,
      source: source,
      provider: provider,
      manifestEntriesById: manifestEntriesById,
      localEnvelopesById: localEnvelopesById,
    );
  }

  Future<VaultRecordEnvelope?> _readRemoteRelatedEnvelope({
    required SyncProvider? provider,
    required Map<VaultRecordId, _ManifestRecordEntry>? manifestEntriesById,
    required VaultRecordId id,
  }) async {
    if (provider == null || manifestEntriesById == null) {
      return null;
    }
    final entry = manifestEntriesById[id];
    if (entry == null) {
      return null;
    }
    final envelope = await _readRemoteEnvelope(provider, entry.ref);
    _validateRemoteEnvelopeEntry(envelope, entry);
    return envelope;
  }

  Future<SyncRecordConflict> _buildRecordConflict({
    required VaultRecordEnvelope localEnvelope,
    required VaultRecordEnvelope remoteEnvelope,
  }) async {
    SyncConflictFieldSet? fieldSet;
    String? title;
    try {
      final localJson =
          await _decodeEnvelopeJsonCached(localEnvelope)
              as Map<String, Object?>;
      final remoteJson =
          await _decodeEnvelopeJsonCached(remoteEnvelope)
              as Map<String, Object?>;
      fieldSet = _fieldMerge.inspect(
        recordType: remoteEnvelope.type,
        recordId: remoteEnvelope.id,
        localJson: localJson,
        remoteJson: remoteJson,
      );
      title = _conflictRecordTitle(
        recordType: remoteEnvelope.type,
        recordId: remoteEnvelope.id,
        localJson: localJson,
        remoteJson: remoteJson,
      );
    } on Object {
      title = null;
    }
    return SyncRecordConflict(
      id: remoteEnvelope.id,
      type: remoteEnvelope.type,
      localRevision: localEnvelope.revision,
      remoteRevision: remoteEnvelope.revision,
      title:
          title ?? _fallbackRecordTitle(remoteEnvelope.type, remoteEnvelope.id),
      subtitle: _conflictRecordSubtitle(remoteEnvelope.type, remoteEnvelope.id),
      fieldSet: fieldSet,
    );
  }
}

DateTime? _timestampFromRecordJson(
  String recordType,
  Map<String, Object?> json,
) {
  final keys = switch (recordType) {
    EncryptedSyncDeleteTombstoneRepository.recordType => const ['deletedAt'],
    EncryptedSyncDeviceRepository.recordType => const ['lastSeenAt'],
    _ => const ['updatedAt'],
  };
  for (final key in keys) {
    final value = json[key];
    if (value is! String) {
      continue;
    }
    final parsed = DateTime.tryParse(value);
    if (parsed != null) {
      return parsed.toUtc();
    }
  }
  return null;
}

bool _remoteRecordWinsFromModifiedTimes(_RecordChangeComparison comparison) {
  final localModifiedAt = comparison.localModifiedAt;
  final remoteModifiedAt = comparison.remoteModifiedAt;
  if (remoteModifiedAt != null && localModifiedAt != null) {
    return remoteModifiedAt.isAfter(localModifiedAt);
  }
  if (remoteModifiedAt != null) {
    return true;
  }
  if (localModifiedAt != null) {
    return false;
  }
  return true;
}

bool _localTombstoneWinsWithoutTimestampComparison({
  required SyncDeleteTombstone tombstone,
  required VaultRecordEnvelope remoteEnvelope,
}) {
  return tombstone.targetRecordType ==
          EncryptedSyncDeviceRepository.recordType &&
      remoteEnvelope.type == EncryptedSyncDeviceRepository.recordType;
}

bool _changedSinceBaseline({
  required VaultRecordEnvelope envelope,
  required DateTime? modifiedAt,
  required SyncRecordBaseline? baseline,
}) {
  if (baseline == null || envelope.revision == baseline.revision) {
    return false;
  }
  final baselineModifiedAt = baseline.modifiedAt;
  if (modifiedAt != null && baselineModifiedAt != null) {
    return modifiedAt.isAfter(baselineModifiedAt);
  }
  if (modifiedAt == null && baselineModifiedAt == null) {
    return true;
  }
  return true;
}

String _conflictRecordTitle({
  required String recordType,
  required VaultRecordId recordId,
  required Map<String, Object?> localJson,
  required Map<String, Object?> remoteJson,
}) {
  final localTitle = _recordTitleFromJson(recordType, recordId, localJson);
  final remoteTitle = _recordTitleFromJson(recordType, recordId, remoteJson);
  if (localTitle != null && remoteTitle != null && localTitle != remoteTitle) {
    return '$localTitle / $remoteTitle';
  }
  return localTitle ??
      remoteTitle ??
      _fallbackRecordTitle(recordType, recordId);
}

String? _recordTitleFromJson(
  String recordType,
  VaultRecordId recordId,
  Map<String, Object?> json,
) {
  return switch (recordType) {
    'host' =>
      _firstNonBlank(json, const ['displayName', 'hostname']) ??
          _compactRecordId(recordId),
    'snippet' =>
      _firstNonBlank(json, const ['name']) ?? _compactRecordId(recordId),
    'identity' =>
      _firstNonBlank(json, const ['displayName']) ?? _compactRecordId(recordId),
    'identity_secret' => 'Identity secret ${_compactRecordId(recordId)}',
    EncryptedSyncSettingsRepository.recordType => _syncSettingsTitle(
      recordId,
      json,
    ),
    EncryptedSyncDeviceRepository.recordType =>
      _firstNonBlank(json, const ['displayName']) ?? _compactRecordId(recordId),
    _ => _firstNonBlank(json, const ['displayName', 'name', 'hostname']),
  };
}

String _syncSettingsTitle(VaultRecordId recordId, Map<String, Object?> json) {
  if (recordId == cloudKitSyncSettingsRecordId) {
    return 'iCloud sync settings';
  }
  if (recordId == webDavSyncSettingsRecordId) {
    return 'WebDAV sync settings';
  }
  return _firstNonBlank(json, const ['endpoint', 'username']) ??
      _fallbackRecordTitle(
        EncryptedSyncSettingsRepository.recordType,
        recordId,
      );
}

String _fallbackRecordTitle(String recordType, VaultRecordId recordId) {
  return '${_recordKindLabel(recordType)} ${_compactRecordId(recordId)}';
}

String _conflictRecordSubtitle(String recordType, VaultRecordId recordId) {
  return '${_recordKindLabel(recordType)} - ${recordId.value}';
}

String _recordKindLabel(String recordType) {
  return switch (recordType) {
    'host' => 'Host',
    'snippet' => 'Snippet',
    'identity' => 'Identity',
    'identity_secret' => 'Identity secret',
    EncryptedSyncSettingsRepository.recordType => 'Sync settings',
    EncryptedSyncDeviceRepository.recordType => 'Device',
    EncryptedSyncDeleteTombstoneRepository.recordType => 'Deleted record',
    'terminal_settings' => 'Terminal settings',
    _ => 'Encrypted record',
  };
}

String _compactRecordId(VaultRecordId recordId) {
  final value = recordId.value;
  final separator = value.lastIndexOf(':');
  if (separator == -1 || separator == value.length - 1) {
    return value;
  }
  return value.substring(separator + 1);
}

String? _firstNonBlank(Map<String, Object?> json, List<String> keys) {
  for (final key in keys) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
  }
  return null;
}

VaultRecordId? _relatedTimestampRecordId(VaultRecordEnvelope envelope) {
  if (envelope.type != 'identity_secret') {
    return null;
  }
  const secretPrefix = 'secret:';
  if (!envelope.id.value.startsWith(secretPrefix)) {
    return null;
  }
  final identityId = envelope.id.value.substring(secretPrefix.length);
  if (identityId.isEmpty) {
    return null;
  }
  return VaultRecordId('identity:$identityId');
}

class SyncRunConflictException extends SyncRunException {
  SyncRunConflictException(this.conflicts)
    : super(
        'sync.conflict',
        '${conflicts.length} sync conflict${conflicts.length == 1 ? '' : 's'} need review.',
      );

  final List<SyncRecordConflict> conflicts;
}

class _SyncBaselineContext {
  const _SyncBaselineContext({
    required this.providerKind,
    required this.vaultId,
  });

  final SyncProviderKind providerKind;
  final String vaultId;
}

class _RecordChangeComparison {
  const _RecordChangeComparison({
    required this.baseline,
    required this.localModifiedAt,
    required this.remoteModifiedAt,
    required this.localChanged,
    required this.remoteChanged,
  });

  final SyncRecordBaseline? baseline;
  final DateTime? localModifiedAt;
  final DateTime? remoteModifiedAt;
  final bool localChanged;
  final bool remoteChanged;

  bool get hasBaseline => baseline != null;
}

class _ManifestRecordEntry {
  const _ManifestRecordEntry({
    required this.id,
    required this.type,
    required this.revision,
    required this.ref,
  });

  final VaultRecordId id;
  final String type;
  final String revision;
  final RemoteObjectRef ref;

  factory _ManifestRecordEntry.fromJson(Map<String, Object?> json) {
    return _ManifestRecordEntry(
      id: VaultRecordId(json['id'] as String),
      type: json['type'] as String,
      revision: json['revision'] as String,
      ref: RemoteObjectRef(json['path'] as String),
    );
  }
}

bool _isLocalOnlySnapshotRecord({
  required VaultRecordId id,
  required String type,
}) {
  return isLocalOnlySyncRecord(id: id, type: type) ||
      id == tombstoneRecordId(cloudKitSyncSettingsRecordId) ||
      id == tombstoneRecordId(webDavSyncSettingsRecordId);
}

bool _isRemoteManifestWriteConflict(SyncProviderException error) {
  return error.code == 'sync.provider.conflict' ||
      error.code == 'sync.cloudkit.conflict';
}

bool _shouldAutoResolveMetadataConflict(String type) {
  return type == EncryptedSyncDeviceRepository.recordType;
}

Future<T> _retryOnRemoteManifestConflict<T>(Future<T> Function() action) async {
  for (var attempt = 0; attempt < 2; attempt += 1) {
    try {
      return await action();
    } on SyncProviderException catch (error) {
      if (attempt == 0 && _isRemoteManifestWriteConflict(error)) {
        continue;
      }
      rethrow;
    }
  }
  throw const SyncRunException(
    'sync.provider.conflict',
    'Remote sync data changed while syncing.',
  );
}

VaultHeader _syncHeaderForRemote(VaultHeader header) {
  return header.copyWith(localUnlockProtectors: const []);
}

bool _sameHeader(VaultHeader a, VaultHeader b) {
  return jsonEncode(a.toJson()) == jsonEncode(b.toJson());
}

String _recordObjectPath(String recordId, String revision) {
  return 'records/${Uri.encodeComponent(recordId)}-${Uri.encodeComponent(revision)}.json';
}

String _headerObjectPath(String vaultId) {
  return 'vault/headers/${Uri.encodeComponent(vaultId)}.json';
}

String syncVaultId(VaultHeader header) {
  return base64Url.encode(header.passphraseSalt).replaceAll('=', '');
}

final _manifestRecordId = VaultRecordId('sync:manifest');
const _manifestRef = RemoteObjectRef('manifest.json');
const resetMarkerRef = RemoteObjectRef('vault/reset.json');

List<SyncRecordConflict> _unacceptedConflicts(
  List<SyncRecordConflict> conflicts,
  List<SyncRecordConflict> acceptedConflicts,
) {
  final acceptedRemoteRevisions = {
    for (final conflict in acceptedConflicts)
      '${conflict.id.value}\u0000${conflict.remoteRevision}',
  };
  return [
    for (final conflict in conflicts)
      if (!acceptedRemoteRevisions.contains(
        '${conflict.id.value}\u0000${conflict.remoteRevision}',
      ))
        conflict,
  ];
}

final _remoteEnvelopeCacheKey = Object();
final _decryptedPlaintextCacheKey = Object();
final _decodedJsonCacheKey = Object();

Future<T> _runWithRecordCryptoCache<T>(Future<T> Function() action) {
  if (Zone.current[_decryptedPlaintextCacheKey] != null) {
    return action();
  }
  return runZoned(
    action,
    zoneValues: {
      _decryptedPlaintextCacheKey: Map<VaultRecordEnvelope, List<int>>.identity(),
      _decodedJsonCacheKey: Map<VaultRecordEnvelope, Object?>.identity(),
    },
  );
}

bool _sameEnvelopeContents(VaultRecordEnvelope a, VaultRecordEnvelope b) {
  if (identical(a, b)) {
    return true;
  }
  return a.id == b.id &&
      a.type == b.type &&
      a.schemaVersion == b.schemaVersion &&
      a.revision == b.revision &&
      _sameByteList(a.nonce, b.nonce) &&
      _sameByteList(a.mac, b.mac) &&
      _sameByteList(a.associatedData, b.associatedData) &&
      _sameByteList(a.ciphertext, b.ciphertext);
}

bool _sameByteList(List<int> a, List<int> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i += 1) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

Future<void> _forEachSyncObject<T>(
  List<T> objects,
  Future<void> Function(T) action,
) async {
  const concurrency = 4;
  for (var offset = 0; offset < objects.length; offset += concurrency) {
    // Wait for every in-flight request before returning errors so failed
    // publication cleanup cannot race a late successful upload.
    await Future.wait(objects.skip(offset).take(concurrency).map(action));
  }
}
