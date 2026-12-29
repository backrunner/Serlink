import 'dart:async';

import '../data/watch_wire.dart';
import '../domain/watch_protocol.dart';

/// Ordered, short-lived, authenticated terminal traffic on one physical
/// WebSocket. Opening needs a separate signed action. Mailboxes never store
/// any of these frames. Loss closes the session instead of replaying keys.
class WatchTunnel {
  WatchTunnel(this.id, this._pair, this._wire, this._now)
    : _socket = _wire.connection ?? (throw const WatchException('offline')) {
    watchDecode(id, length: 18);
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!live) {
        close();
      } else if (_started) {
        _send({'op': 'pulse'});
      }
    });
  }

  final String id;
  final WatchPair _pair;
  final LiveWatchWire _wire;
  final DateTime Function() _now;
  final Object _socket;
  final _age = Stopwatch()..start();
  final _ageOfLast = Stopwatch()..start();
  final _closed = Completer<void>();
  final _confirmed = Completer<bool>();
  final _events = StreamController<WatchJson>();
  final _buffer = <int>[];
  late final Timer _timer;
  Timer? _flushTimer;
  int _outbound = 0;
  int _inbound = 0;
  int _reading = 0;
  int _writing = 0;
  String? _challenge;
  Future<void> _readTail = Future.value();
  Future<void> _writeTail = Future.value();
  bool _started = false;
  bool _ready = false;
  bool get ready => _ready && live;
  bool get live =>
      !_closed.isCompleted &&
      identical(_wire.connection, _socket) &&
      _age.elapsed < const Duration(minutes: 5) &&
      _ageOfLast.elapsed < Duration(seconds: _started ? 12 : 60);
  Stream<WatchJson> get messages => _events.stream;
  Future<void> get done => _closed.future;

  Future<bool> challenge() {
    _started = true;
    _challenge = watchId();
    _send({'op': 'challenge', 'nonce': _challenge});
    return _confirmed.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => false,
    );
  }

  void accept() {
    if (_pair.side != WatchSide.mac || !_confirmed.isCompleted || !live) return;
    _ready = true;
    _send({'op': 'ready'});
  }

  void resize(int columns, int rows) {
    if (!ready || _pair.side != WatchSide.phone) return;
    _send({
      'op': 'resize',
      'columns': columns.clamp(2, 400),
      'rows': rows.clamp(2, 300),
    });
  }

  void write(List<int> bytes) {
    if (!ready || bytes.isEmpty) return;
    if (_buffer.length + bytes.length >
        (_pair.side == WatchSide.phone ? 4096 : 65536)) {
      close();
      return;
    }
    _buffer.addAll(bytes);
    _flushTimer ??= Timer(const Duration(milliseconds: 32), _flush);
  }

  void _flush() {
    _flushTimer = null;
    if (!ready || _buffer.isEmpty) return;
    final block = _buffer.take(12288).toList();
    _buffer.removeRange(0, block.length);
    _send({'op': 'bytes', 'data': watchEncode(block)});
    if (_buffer.isNotEmpty) {
      _flushTimer = Timer(const Duration(milliseconds: 32), _flush);
    }
  }

  void _send(WatchJson data) {
    if (!live || _writing >= 8) {
      close();
      return;
    }
    final payload = {
      'type': 'live',
      'session': id,
      'seq': ++_outbound,
      'issued': _now().millisecondsSinceEpoch,
      ...data,
    };
    _writing++;
    _writeTail = _writeTail
        .then((_) async {
          if (!live) return;
          final bytes = await _pair.seal(payload);
          if (live) _wire.sendLive(_socket, [2, ...bytes]);
        })
        .catchError((Object _) {
          close();
        })
        .whenComplete(() => _writing--);
  }

  void receive(List<int> bytes) {
    if (!live || _reading >= 12 || bytes.length > 24000) {
      close();
      return;
    }
    _reading++;
    _readTail = _readTail
        .then((_) async {
          final data = await _pair.open(bytes);
          if (!live || data['type'] != 'live' || data['session'] != id) return;
          final seq = watchInt(data['seq']);
          if (seq <= _inbound) return;
          if (seq != _inbound + 1 ||
              !watchFresh(
                watchInt(data['issued']),
                _now(),
                const Duration(seconds: 8),
              )) {
            close();
            return;
          }
          _started = true;
          _inbound = seq;
          _ageOfLast.reset();
          switch (data['op']) {
            case 'end':
              close(send: false);
            case 'pulse':
              break;
            case 'challenge':
              if (_pair.side != WatchSide.phone || _ready) {
                throw const WatchException('stale');
              }
              _send({'op': 'echo', 'nonce': watchString(data['nonce'])});
            case 'echo':
              if (_pair.side != WatchSide.mac ||
                  _challenge == null ||
                  data['nonce'] != _challenge ||
                  _confirmed.isCompleted) {
                throw const WatchException('stale');
              }
              _confirmed.complete(true);
            case 'ready':
              if (_pair.side != WatchSide.phone || _ready) {
                throw const WatchException('stale');
              }
              _ready = true;
              _events.add(data);
            case 'bytes' || 'resize':
              if (!_ready) throw const WatchException('stale');
              _events.add(data);
            default:
              throw const WatchException('frame');
          }
        })
        .catchError((Object _) {
          close();
        })
        .whenComplete(() => _reading--);
  }

  void close({bool send = true}) {
    if (_closed.isCompleted) return;
    if (send && identical(_socket, _wire.connection)) {
      unawaited(
        _pair
            .seal({
              'type': 'live',
              'session': id,
              'seq': ++_outbound,
              'issued': _now().millisecondsSinceEpoch,
              'op': 'end',
            })
            .then((frame) {
              _wire.sendLive(_socket, [2, ...frame]);
            })
            .catchError((Object _) {}),
      );
    }
    _timer.cancel();
    _flushTimer?.cancel();
    _buffer.clear();
    _closed.complete();
    if (!_confirmed.isCompleted) _confirmed.complete(false);
    unawaited(_events.close());
  }
}
