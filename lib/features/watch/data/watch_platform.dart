import 'package:flutter/services.dart';

import '../domain/watch_protocol.dart';

class WatchPlatform implements WatchSigner {
  WatchPlatform({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('serlink/watch');

  final MethodChannel _channel;
  void listen(Future<void> Function(MethodCall call)? handler) =>
      _channel.setMethodCallHandler(handler);
  Future<bool> ready() async =>
      await _channel.invokeMethod<bool>('ready') ?? false;
  Future<String?> scan(String title) =>
      _channel.invokeMethod<String>('scan', {'title': title});
  Future<Uint8List> qr(String invitation) async =>
      await _channel.invokeMethod<Uint8List>('qr', invitation) ??
      (throw const WatchException('invitation'));
  Future<void> viewing(bool value) =>
      _channel.invokeMethod<void>('viewing', value);
  Future<void> active(bool value) =>
      _channel.invokeMethod<void>('active', value);
  Future<bool> openNotificationSettings() async =>
      await _channel.invokeMethod<bool>('openNotificationSettings') ?? false;
  Future<String> alertStatus(String room) async =>
      await _channel.invokeMethod<String>('alertStatus', {'room': room}) ??
      'off';
  Future<bool> alerts(
    String room, {
    required bool enabled,
    String? body,
  }) async =>
      await _channel.invokeMethod<bool>('alerts', {
        'room': room,
        'enabled': enabled,
        'body': body,
      }) ??
      false;

  @override
  Future<({Uint8List handle, Uint8List publicKey})> generate() async {
    final result = await _channel.invokeMapMethod<String, Uint8List>(
      'generate',
    );
    if (result?['public'] == null || result?['handle'] == null) {
      throw const WatchException('biometry');
    }
    return (handle: result!['handle']!, publicKey: result['public']!);
  }

  @override
  Future<Uint8List> sign(
    Uint8List handle,
    Uint8List message,
    String reason,
  ) async =>
      await _channel.invokeMethod<Uint8List>('sign', {
        'handle': handle,
        'message': message,
        'reason': reason,
      }) ??
      (throw const WatchException('biometry'));

  @override
  Future<bool> verify(
    Uint8List publicKey,
    Uint8List message,
    Uint8List signature,
  ) async =>
      await _channel.invokeMethod<bool>('verify', {
        'public': publicKey,
        'message': message,
        'signature': signature,
      }) ??
      false;
}
