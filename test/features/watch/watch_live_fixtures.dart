import 'dart:async';

import 'package:serlink/features/watch/data/watch_wire.dart';

class LiveFixtureWire implements LiveWatchWire {
  @override
  Object? connection = Object();
  final frames = <List<int>>[];
  void Function(List<int> bytes)? forward;
  @override
  void sendLive(Object socket, List<int> data) {
    if (socket != connection || data.first != 2) throw StateError('closed');
    frames.add(data.sublist(1));
    forward?.call(frames.last);
  }

  @override
  Stream<List<int>> get incoming => const Stream.empty();
  @override
  bool get realtime => true;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> send(List<int> bytes, {bool alert = false}) async {}
  @override
  Future<void> close({bool erase = false}) async {
    connection = null;
  }
}
