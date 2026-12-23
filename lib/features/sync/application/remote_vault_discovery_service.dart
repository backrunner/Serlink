import '../../vault/application/vault_service.dart';
import '../domain/sync_provider.dart';
import 'sync_compatibility.dart';
import 'sync_run_service.dart';

class RemoteVaultDiscovery {
  const RemoteVaultDiscovery({required this.header, required this.manifest});

  final VaultHeader header;
  final RemoteManifest manifest;
}

class RemoteVaultDiscoveryService {
  const RemoteVaultDiscoveryService(this._provider);

  static const legacyHeaderRef = legacyRemoteVaultHeaderRef;
  static const _manifestRef = RemoteObjectRef('manifest.json');

  final SyncProvider _provider;

  Future<RemoteVaultDiscovery?> discover() async {
    final RemoteManifest? manifest;
    final RemoteResetMarker? resetMarker;
    final provider = _provider;
    if (provider is BatchSyncProvider) {
      final fetched = await provider.readObjects(const [
        _manifestRef,
        resetMarkerRef,
      ]);
      final manifestBytes = fetched[_manifestRef.path];
      if (manifestBytes == null) {
        return null;
      }
      manifest = RemoteManifest.fromBytes(manifestBytes);
      final resetBytes = fetched[resetMarkerRef.path];
      resetMarker = resetBytes == null
          ? null
          : RemoteResetMarker.fromBytes(resetBytes);
    } else {
      manifest = await provider.readManifest();
      if (manifest == null) {
        return null;
      }
      resetMarker = await _readResetMarker();
    }
    if (resetMarker?.vaultId == manifest.vaultId) {
      return null;
    }
    validateRemoteManifestProtocol(manifest);

    final header = await readRemoteVaultHeader(provider, manifest);
    if (manifest.vaultId != syncVaultId(header)) {
      throw const SyncRunException(
        'sync.remote_manifest_wrong_vault',
        'Remote sync data belongs to another vault.',
      );
    }
    return RemoteVaultDiscovery(header: header, manifest: manifest);
  }

  Future<RemoteResetMarker?> _readResetMarker() async {
    try {
      return RemoteResetMarker.fromBytes(
        await _provider.readObject(resetMarkerRef),
      );
    } on SyncProviderException catch (error) {
      if (error.code == 'sync.provider.not_found') {
        return null;
      }
      rethrow;
    }
  }
}
