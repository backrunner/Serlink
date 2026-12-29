import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../sync/data/cloudkit_sync_provider.dart';
import '../../sync/domain/sync_provider.dart';
import '../domain/watch_protocol.dart';

/// Both transports are untrusted. The link above this layer authenticates
/// frames, rejects expired messages and correlates acknowledgements.
abstract interface class WatchWire {
  Stream<List<int>> get incoming;
  bool get realtime;
  Future<void> refresh();
  Future<void> send(List<int> bytes, {bool alert = false});
  Future<void> close({bool erase = false});
}

typedef WatchWireFactory = WatchWire Function(WatchRoute route, WatchSide side);

WatchWire openWatchWire(WatchRoute route, WatchSide side) => route.cloud
    ? CloudWatchWire(route, side, CloudKitSyncProvider())
    : RelayWatchWire(route, side);

String watchPath(WatchRoute route, int slot) => 'watch/${route.room}/$slot';

/// Two replaceable outboxes plus a generic wake-up record. The phone waits
/// for an authenticated receipt before writing another action. Re-reading a
/// slot after a reconnect never authorizes a second execution. These objects
/// share only the deployed record type, never the manifest, vault, or keys.
class CloudWatchWire implements WatchWire {
  CloudWatchWire(this._route, this._side, this._cloud);

  final WatchRoute _route;
  final WatchSide _side;
  final BatchSyncProvider _cloud;
  final _events = StreamController<List<int>>.broadcast();
  String? _seen;
  Future<void> _writing = Future.value();
  int _pendingWrites = 0;
  bool _polling = false;
  bool _closed = false;
  RemoteObjectRef _ref(int slot) => RemoteObjectRef(watchPath(_route, slot));

  @override
  Stream<List<int>> get incoming => _events.stream;
  @override
  bool get realtime => false;

  @override
  Future<void> refresh() async {
    if (_closed || _polling) return;
    _polling = true;
    try {
      final ref = _ref(1 - _side.index);
      // Time out inside the guard so a stuck platform request cannot
      // permanently block polling or deliver stale data after recovery.
      final data = (await _cloud
          .readObjects([ref])
          .timeout(const Duration(seconds: 12)))[ref.path];
      if (_closed ||
          data == null ||
          data.isEmpty ||
          data.length > watchMaxFrame) {
        return;
      }
      final digest = watchDigest(watchEncode(data));
      if (digest == _seen) return;
      _seen = digest;
      _events.add(data);
    } finally {
      _polling = false;
    }
  }

  @override
  Future<void> send(List<int> bytes, {bool alert = false}) {
    // A slow heartbeat must never overwrite a subsequent signed action.
    // No automatic retry, including after an ambiguous write timeout.
    // Keep at most one successor behind an outstanding platform write.
    // Its outcome can be uncertain even after the sender times out.
    if (_closed || bytes.length > watchMaxFrame || _pendingWrites >= 2) {
      return Future.error(const WatchException('offline'));
    }
    _pendingWrites++;
    final queued = Stopwatch()..start();
    final send = _writing
        .then((_) async {
          if (_closed ||
              bytes.length > watchMaxFrame ||
              queued.elapsed >= const Duration(seconds: 12)) {
            throw const WatchException('offline');
          }
          await _cloud.writeObject(_ref(_side.index), bytes);
          if (alert && !_closed && _side == WatchSide.mac) {
            // Notifications carry no snapshot, even encrypted. A random change
            // signal is sufficient to trigger the generic subscription.
            await _cloud
                .writeObject(_ref(2), watchId().codeUnits)
                .timeout(const Duration(seconds: 12))
                .catchError((Object _) {});
          }
        })
        .whenComplete(() {
          _pendingWrites--;
        });
    _writing = send.catchError((Object _) {});
    return send;
  }

  @override
  Future<void> close({bool erase = false}) async {
    _closed = true;
    await _events.close();
    if (erase) {
      await _writing;
      await _cloud.deleteObjects([_ref(0), _ref(1), _ref(2)]);
    }
  }
}

/// WebSocket.connect only needs openUrl. Disable redirects before adding
/// the room credential; no proxy can redirect it to a different origin.
class _RelayHttpClient implements HttpClient {
  final _inner = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    if (url.scheme != 'https') throw const WatchException('relay');
    return (await _inner.openUrl(method, url))..followRedirects = false;
  }

  @override
  void close({bool force = false}) => _inner.close(force: force);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Realtime data cannot be buffered or re-sent after a socket replacement.
abstract interface class LiveWatchWire implements WatchWire {
  Object? get connection;
  void sendLive(Object socket, List<int> data);
}

class RelayWatchWire implements LiveWatchWire {
  RelayWatchWire(this._route, this._side);

  final WatchRoute _route;
  final WatchSide _side;
  final _events = StreamController<List<int>>.broadcast();
  WebSocket? _socket;
  Future<void>? _connecting;
  bool _closed = false;
  DateTime? _retry;

  @override
  Stream<List<int>> get incoming => _events.stream;
  @override
  bool get realtime => true;

  @override
  Object? get connection =>
      !_closed && _socket?.readyState == WebSocket.open ? _socket : null;

  @override
  void sendLive(Object socket, List<int> data) {
    if (!identical(socket, connection) || data.length > watchMaxFrame) {
      throw const WatchException('offline');
    }
    _socket!.add(Uint8List.fromList(data));
  }

  @override
  Future<void> refresh() async {
    if (_closed || _socket != null) return;
    if (_retry?.isAfter(DateTime.now()) ?? false) return;
    await (_connecting ??= _connect().whenComplete(() => _connecting = null));
  }

  Future<void> _connect() async {
    final client = _RelayHttpClient();
    try {
      final url = Uri.parse(_route.relay!)
          .replace(path: '/watch/v1/${_route.room}/${_side.name}');
      final socket = await WebSocket.connect(
        url.toString(),
        customClient: client,
        compression: CompressionOptions.compressionOff,
        maxPayloadLength: watchMaxFrame,
        headers: {HttpHeaders.authorizationHeader: 'Bearer ${_route.ticket}'},
      ).timeout(const Duration(seconds: 10));
      if (_closed) {
        await socket.close();
        return;
      }
      _socket = socket..pingInterval = const Duration(seconds: 15);
      void drop() {
        if (identical(_socket, socket)) _socket = null;
      }

      socket.listen(
        (Object? data) {
          if (!_closed && data is List<int> && data.length <= watchMaxFrame) {
            _events.add(data);
          }
        },
        onError: (Object _) => drop(),
        onDone: drop,
        cancelOnError: true,
      );
    } on Object {
      _retry = DateTime.now().add(const Duration(seconds: 5));
      throw const WatchException('relay');
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<void> send(List<int> bytes, {bool alert = false}) async {
    await refresh();
    if (_closed ||
        _socket?.readyState != WebSocket.open ||
        bytes.length > watchMaxFrame) {
      throw const WatchException('offline');
    }
    _socket!.add(Uint8List.fromList(bytes));
  }

  @override
  Future<void> close({bool erase = false}) async {
    _closed = true;
    final socket = _socket;
    _socket = null;
    await _events.close();
    await socket?.close();
  }
}
