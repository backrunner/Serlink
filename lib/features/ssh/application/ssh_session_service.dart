import '../../../core/ids/entity_id.dart';
import '../../sftp/application/sftp_connection.dart';
import '../domain/connection_profile.dart';

enum HostKeyDecision { cancel, trustOnce, trustAndSave }

class HostKeyPrompt {
  const HostKeyPrompt({
    required this.hostId,
    required this.hostname,
    required this.port,
    required this.algorithm,
    required this.fingerprint,
    this.previousFingerprint,
  });

  final HostId hostId;
  final String hostname;
  final int port;
  final String algorithm;
  final String fingerprint;
  final String? previousFingerprint;

  HostKeyPrompt copyWith({String? previousFingerprint}) {
    return HostKeyPrompt(
      hostId: hostId,
      hostname: hostname,
      port: port,
      algorithm: algorithm,
      fingerprint: fingerprint,
      previousFingerprint: previousFingerprint ?? this.previousFingerprint,
    );
  }
}

/// Server and login observed on this exact SSH transport. A replacement
/// connection always has a distinct object, even with the same session ID.
class SshSessionPeer {
  SshSessionPeer(this.hostKey, this.username);

  final HostKeyPrompt hostKey;
  final String username;
}

abstract interface class SshSessionPeerService {
  SshSessionPeer? peerFor(SessionId sessionId);
}

class RemoteForwardBinding {
  const RemoteForwardBinding({
    required this.bindHost,
    required this.bindPort,
    required this.localHost,
    required this.localPort,
  });

  final String bindHost;
  final int bindPort;
  final String localHost;
  final int localPort;
}

class DynamicForwardBinding {
  const DynamicForwardBinding({required this.bindHost, required this.bindPort});

  final String bindHost;
  final int bindPort;
}

abstract interface class SshShellSession {
  Stream<List<int>> get stdout;
  Stream<List<int>> get stderr;
  Future<void> get done;
  Future<void> write(List<int> bytes);
  Future<void> resize({
    required int columns,
    required int rows,
    int? pixelWidth,
    int? pixelHeight,
  });
  Future<void> close();
}

typedef SshAgentSigningObserver =
    void Function({
      required SessionId sessionId,
      required HostId hostId,
      required bool active,
    });

/// Optional capability for session services that can cancel an in-flight
/// connection (including any pending SSH agent signing request).
abstract interface class SshCancellableSessionService {
  void cancelConnect(SessionId sessionId);
}

abstract interface class SshSessionService {
  Future<SshShellSession> openShell(ConnectionProfileSnapshot profile);
  Future<SftpConnection> openSftp(ConnectionProfileSnapshot profile);
  Future<void> testConnection(ConnectionProfileSnapshot profile);

  /// Probes whether the connection backing [sessionId] still answers.
  /// Returns `false` when the session is unknown, already closed, or does
  /// not respond within a bounded timeout (e.g. after the OS suspended the
  /// app and the socket silently died).
  Future<bool> probeShell({required SessionId sessionId});
  Future<void> startLocalForward({
    required SessionId sessionId,
    required int localPort,
    required String remoteHost,
    required int remotePort,
  });
  Future<void> stopLocalForward({required SessionId sessionId});
  Future<RemoteForwardBinding> startRemoteForward({
    required SessionId sessionId,
    required String bindHost,
    required int bindPort,
    required String localHost,
    required int localPort,
  });
  Future<void> stopRemoteForward({required SessionId sessionId});
  Future<DynamicForwardBinding> startDynamicForward({
    required SessionId sessionId,
    required String bindHost,
    required int bindPort,
  });
  Future<void> stopDynamicForward({required SessionId sessionId});
}

/// A separate non-PTY process on an already authenticated terminal connection.
/// The script is streamed to stdin, avoiding terminal line and exec argv limits.
abstract interface class SshCommandService {
  Future<SshCommandProcess> openCommand({
    required SessionId sessionId,
    String? cwd,
  });
}

/// A dedicated authenticated transport without a workspace tab, startup
/// script or forwarding. Closing it releases all of its channels.
abstract interface class SshManagedConnection {
  Future<bool> probe();
  Future<SshCommandProcess> openCommand();
  Future<SshShellSession> openTerminal();
  Future<void> close();
}

abstract interface class SshCommandProcess {
  Stream<List<int>> get stdout;
  Stream<List<int>> get stderr;
  Future<void> get done;
  int? get exitCode;
  String? get exitSignal;
  Future<void> write(List<int> bytes);
  Future<void> closeInput();
  Future<void> interrupt();
  Future<void> close();
}
