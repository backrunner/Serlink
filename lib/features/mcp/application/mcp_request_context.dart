import 'dart:async';

import '../../ssh/application/ssh_session_service.dart';

/// Request lifetime shared by the transport, approval UI and execution path.
/// Zone-local storage keeps concurrent MCP calls isolated without adding
/// transport parameters to every security dialog implementation.
class McpRequestContext {
  McpRequestContext({
    this.onWaiting,
    this.onApprovalFinished,
    this.onConnecting,
  });

  static final _zoneKey = Object();
  static McpRequestContext? get current =>
      Zone.current[_zoneKey] as McpRequestContext?;

  final void Function()? onWaiting;
  final void Function()? onApprovalFinished;
  final void Function()? onConnecting;
  final Completer<void> _cancelled = Completer<void>();
  String? _reason;

  // Only fill these from a validated grant or a resolved Serlink session.
  // Tool input can contain sensitive or forged identifiers.
  String? authorizedGrantId;
  String? authorizedHostId;
  String? authorizedSessionId;
  SshSessionPeer? Function()? activePeer;
  void Function()? validate;

  /// A remote one-shot answer can be withdrawn before the actual SSH write.
  void Function()? validateRemoteApproval;
  bool get isCancelled => _reason != null;
  Future<void> get cancelled => _cancelled.future;

  void cancel([String reason = 'request_cancelled']) {
    if (_reason != null) return;
    _reason = reason;
    _cancelled.complete();
  }

  void checkActive() {
    if (_reason case final reason?) throw McpApprovalException(reason);
    validate?.call();
  }

  Future<T> run<T>(Future<T> Function() operation) =>
      runZoned(operation, zoneValues: {_zoneKey: this});
}

class McpApprovalException implements Exception {
  const McpApprovalException(this.code, {this.reason});
  final String code;
  final String? reason;
  @override
  String toString() => code;
}
