import 'dart:async';
import 'dart:convert';

import '../../../core/ids/entity_id.dart';
import '../../../platform/secret_store.dart';
import '../domain/watch_protocol.dart';

/// A denial can outlive a pairing or an app restart. This device-local
/// record contains only IDs. Host names come from the unlocked vault.
class WatchPauses {
  WatchPauses(this._secrets, String partition)
    : _ref = SecretRef('serlink.watch.pauses.1.${watchDigest(partition)}');

  final SecretStore _secrets;
  final SecretRef _ref;
  final _paused = <HostId>{};
  Future<void> _tail = Future.value();
  Future<void> get settled => _tail;

  Future<Set<HostId>> _read() async {
    final bytes = await _secrets.read(_ref);
    if (bytes == null) return {};
    final ids = jsonDecode(utf8.decode(bytes)) as List;
    return {for (final id in ids) HostId(watchString(id, limit: 512))};
  }

  Future<Set<HostId>> load() async {
    try {
      _paused.addAll(await _read());
      return Set.unmodifiable(_paused);
    } on Object {
      throw const WatchException('pauses');
    }
  }

  Future<void> clear() async {
    await _tail;
    await _secrets.delete(_ref);
    if (await _secrets.contains(_ref)) throw const WatchException('pauses');
    _paused.clear();
  }

  Future<void> change(HostId id, bool paused) {
    final operation = _tail.then((_) async {
      if (paused) _paused.add(id);
      final next = {..._paused};
      if (!paused) next.remove(id);
      try {
        if (next.isEmpty) {
          await _secrets.delete(_ref);
        } else {
          await _secrets.write(
            _ref,
            utf8.encode(jsonEncode([for (final host in next) host.value])),
          );
        }
        // A platform write or deletion may return without updating the
        // item actually read at launch. Never resume on an unverified save.
        final stored = await _read();
        if (next.length != stored.length || !stored.containsAll(next)) {
          throw const WatchException('pauses');
        }
        if (!paused) _paused.remove(id);
      } on Object {
        // Keep denials in memory on failure. A failed resume is never a grant.
        throw const WatchException('pauses');
      }
    });
    _tail = operation.catchError((Object _) {});
    return operation;
  }
}
