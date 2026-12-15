import 'dart:async';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';

import '../../../core/failure/app_failure.dart';
import '../application/connection_profile_resolver.dart';
import '../domain/connection_profile.dart';
import 'ssh_agent_client.dart';

/// Maps an SSH connection or authentication error (including nested causes
/// inside [SSHAuthAbortError], [SSHInternalError], and [SSHSocketError]) to an
/// actionable [AppFailure].
AppFailure sshFailureFromError(Object error) {
  Object? current = error;
  var fallback = 'connection.failed';
  for (var depth = 0; depth < 6 && current != null; depth += 1) {
    switch (current) {
      case ConnectionProfileResolutionException(:final code, :final message):
        return AppFailure(code: code, message: message);
      case UnsupportedSshAuthException(:final code, :final message):
        return AppFailure(code: code, message: message);
      case SshAgentException(:final code, :final message):
        return switch (code) {
          'ssh_agent.sign_rejected' => const AppFailure(
            code: 'ssh_agent.sign_rejected',
            message:
                'SSH agent rejected the signing request. Approve the request '
                'in your password manager or SSH agent and try again.',
          ),
          'ssh_agent.short_read' ||
          'ssh_agent.sign_timed_out' => const AppFailure(
            code: 'ssh_agent.sign_timed_out',
            message:
                'SSH agent closed the signing request before approving it. '
                'Unlock or approve the request in your password manager or '
                'SSH agent and try again.',
          ),
          'ssh_agent.sign_cancelled' => const AppFailure(
            code: 'ssh_agent.sign_cancelled',
            message: 'SSH agent signing was cancelled.',
          ),
          'ssh_agent.socket_missing' ||
          'ssh_agent.socket_error' => const AppFailure(
            code: 'ssh_auth.agent_unavailable',
            message: 'SSH agent is not available.',
          ),
          _ => AppFailure(code: 'ssh_auth.agent_unavailable', message: message),
        };
      case SSHAuthFailError():
        return const AppFailure(
          code: 'ssh.authentication_failed',
          message: 'SSH authentication failed.',
        );
      case SSHHostkeyError():
        return const AppFailure(
          code: 'ssh.host_key_rejected',
          message: 'SSH host key verification failed.',
        );
      case TimeoutException():
        return const AppFailure(
          code: 'ssh.timeout',
          message: 'Connection timed out.',
        );
      case SSHAuthAbortError(:final reason):
        fallback = 'ssh.authentication_aborted';
        current = reason;
      case SSHInternalError(:final error):
        current = error;
      case SSHSocketError(:final error):
        fallback = 'ssh.socket_failed';
        current = error;
      default:
        // Keep the transport category available after the workspace drops
        // the original exception. Never use peer-provided descriptions.
        fallback = switch (current) {
          SocketException() => 'ssh.socket_failed',
          SSHHandshakeError() => 'ssh.handshake_failed',
          SSHDisconnectError() => 'ssh.peer_disconnected',
          SSHChannelOpenError() => 'ssh.channel_open_failed',
          SSHChannelRequestError() => 'ssh.channel_request_failed',
          SSHKeyDecryptError() => 'ssh.key_decrypt_failed',
          SSHKeyDecodeError() => 'ssh.key_decode_failed',
          _ => fallback,
        };
        current = null;
    }
  }
  return AppFailure(
    code: fallback,
    message: 'Connection failed.',
    diagnostic: error.toString(),
  );
}

/// Structured causes only: arbitrary exception messages can contain credentials,
/// hostnames, paths, commands, or text supplied by a remote server.
Map<String, Object?> sshDiagnosticDetails(
  Object error, {
  StackTrace? stackTrace,
}) {
  return {
    'errorType': error.runtimeType.toString(),
    ...switch (error) {
      UnsupportedSshAuthException(:final code) => {'code': code},
      ConnectionProfileResolutionException(:final code) => {'code': code},
      SshAgentException(:final code) => {'code': code},
      SSHAuthFailError() => {'code': 'ssh.authentication_failed'},
      SSHAuthAbortError(:final reason) => {
        'code': 'ssh.authentication_aborted',
        if (reason != null) 'cause': sshDiagnosticDetails(reason),
      },
      SSHDisconnectError(:final reasonCode) => {
        'code': 'ssh.peer_disconnected',
        'reasonCode': reasonCode,
      },
      SSHChannelOpenError(:final code) => {
        'code': 'ssh.channel_open_failed',
        'reasonCode': code,
      },
      SSHChannelRequestError(:final message) => {
        'code': 'ssh.channel_request_failed',
        'request': switch (message) {
          'Failed to start pty' => 'pty',
          'Failed to start shell' => 'shell',
          _ => 'other',
        },
      },
      SSHHostkeyError() => {'code': 'ssh.host_key_rejected'},
      SSHHandshakeError() => {'code': 'ssh.handshake_failed'},
      SSHSocketError(:final error) => {'cause': sshDiagnosticDetails(error)},
      SSHInternalError(:final error) => {'cause': sshDiagnosticDetails(error)},
      SocketException(:final osError) => {
        'code': 'ssh.socket_failed',
        if (osError != null) 'osErrorCode': osError.errorCode,
      },
      TimeoutException() => {'code': 'ssh.timeout'},
      _ => <String, Object?>{},
    },
    // Package frames identify the failing code without local filesystem paths.
    if (stackTrace != null)
      'stack': stackTrace
          .toString()
          .split('\n')
          .where(
            (line) => line.contains('(package:') || line.contains('(dart:'),
          )
          .take(8)
          .join('\n'),
  };
}
