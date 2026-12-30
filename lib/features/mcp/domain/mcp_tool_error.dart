import 'package:mcp_dart/mcp_dart.dart';

/// The caller and server share a limit across all approval stages. Neither
/// the desktop server nor the stdio relay ever replays a tools/call.
const maxApprovalRetries = 3;

/// Only fixed, public descriptions may cross either MCP transport. In
/// particular, workspace failures and exceptions can include server text,
/// paths, command source, credentials or private host metadata.
CallToolResult mcpToolError(
  String code, {
  String? reason,
  int? retriesRemaining,
}) {
  if (!_messages.containsKey(code)) code = 'internal_error';
  if (code == 'approval_timeout') {
    // Only an explicitly counted approval wait can permit a new attempt.
    if (retriesRemaining == null) {
      code = 'internal_error';
    } else if (retriesRemaining <= 0) {
      code = 'approval_retry_limit';
    }
  }
  final safeReason = switch (code) {
    'connect_failed' => mcpConnectionReason(reason),
    'connect_timeout' when reason == 'app_start_timeout' => reason,
    'approval_timeout' ||
    'approval_retry_limit' when _approvalMessages.containsKey(reason) => reason,
    'command_blocked' ||
    'command_denied' when _commandReasons.contains(reason) => reason,
    _ => null,
  };
  final description = safeReason == 'app_start_timeout'
      ? 'The helper timed out connecting to Serlink. Check that the app and agent server are running.'
      : _connectionMessages[safeReason] ??
            _approvalMessages[safeReason] ??
            _messages[code]!;
  final retryable = code == 'approval_timeout';
  final exhausted = code == 'approval_retry_limit';
  final remaining = retryable
      ? retriesRemaining!.clamp(0, maxApprovalRetries)
      : 0;
  final message = exhausted
      ? '$description Stop and notify the user. The approval retry limit was reached.'
      : description;
  final text = [code, ?safeReason, message].join(': ');
  return CallToolResult(
    isError: true,
    content: [
      TextContent(
        text: retryable
            ? '$text Retry only the identical call. Retries remaining: $remaining of $maxApprovalRetries.'
            : text,
      ),
    ],
    structuredContent: {
      'code': code,
      'reason': ?safeReason,
      'message': message,
      'retryable': retryable,
      'maxRetries': retryable || exhausted ? maxApprovalRetries : 0,
      'retriesRemaining': remaining,
    },
  );
}

String mcpConnectionReason(String? code) =>
    code != null && _connectionMessages.containsKey(code)
    ? code
    : 'connection.failed';

const _approvalMessages = {
  'operation_approval': 'Operation approval expired before execution.',
  'client_access':
      'Serlink client access approval expired before access was granted.',
  'command_approval': 'Command approval expired before the command was sent.',
  'upload_approval': 'Upload approval expired before the transfer was queued.',
  'ssh_agent.sign_timed_out': 'SSH agent signing ended without a signature. Check the approval request in the password manager or SSH agent.',
};

const _connectionMessages = {
  'connection.failed':
      'Connection failed. Check the local Serlink diagnostics.',
  'workspace.tab_unavailable':
      'Serlink could not open the requested workspace tab.',
  'workspace.tab_closed': 'The workspace tab closed before attachment.',
  'workspace.pane_closed': 'The requested pane disappeared before attachment.',
  'session.disconnected': 'The connection closed before attachment.',
  'connection_profile.vault_locked': 'Unlock the vault in Serlink.',
  'connection_profile.not_found': 'The connection profile was not found.',
  'connection_profile.host_not_found':
      'A host in the connection profile was not found.',
  'connection_profile.identity_not_found':
      'The configured identity was not found.',
  'connection_profile.no_auth_methods':
      'No authentication method is configured.',
  'connection_profile.jump_chain_too_deep': 'The jump host chain is too long.',
  'connection_profile.jump_cycle': 'The jump host chain contains a cycle.',
  'connection_profile.ssh_agent_unsupported':
      'SSH agent authentication is unavailable on this device.',
  'connection_profile.hardware_key_unsupported':
      'Hardware key authentication is unavailable on this device.',
  'connection_profile.identity_secret_missing':
      'The configured identity is missing its credential.',
  'connection_profile.secret_not_found':
      'A configured credential is unavailable in Serlink.',
  'connection_profile.password_missing':
      'The configured password is missing in Serlink.',
  'connection_profile.private_key_missing':
      'The configured private key is missing in Serlink.',
  'connection_profile.certificate_missing':
      'The configured certificate is missing in Serlink.',
  'ssh_auth.agent_unavailable':
      'Serlink could not reach or query the SSH agent.',
  'ssh_auth.agent_empty': 'The SSH agent has no matching identity.',
  'ssh_auth.agent_ambiguous': 'Select an SSH agent or key in Serlink.',
  'ssh_auth.empty': 'No supported SSH authentication method is available.',
  'ssh_auth.certificate_invalid':
      'The SSH certificate is invalid or lacks a matching key.',
  'ssh_agent.sign_rejected':
      'The SSH agent rejected signing. Do not retry automatically.',
  'ssh_agent.sign_cancelled':
      'SSH signing was cancelled. Do not retry automatically.',
  'ssh.authentication_failed': 'The server rejected SSH authentication.',
  'ssh.authentication_aborted': 'SSH authentication ended before completion.',
  'ssh.host_key_rejected':
      'SSH host key verification failed. Review it in Serlink.',
  'ssh.key_decrypt_failed': 'Serlink could not unlock the configured SSH key.',
  'ssh.key_decode_failed': 'Serlink could not decode the configured SSH key.',
  'ssh.timeout': 'The SSH connection timed out.',
  'ssh.socket_failed': 'The SSH network connection failed.',
  'ssh.handshake_failed': 'The SSH handshake failed.',
  'ssh.peer_disconnected': 'The SSH server closed the connection.',
  'ssh.channel_open_failed': 'The SSH channel could not be opened.',
  'ssh.channel_request_failed': 'The server rejected an SSH channel request.',
};

const _messages = {
  'history_unavailable': 'Local activity history is unavailable. Check the vault and storage before proceeding.',
  'resume_unavailable': 'A partial regular file on the same host and an unchanged grant are required. No automatic restart.',
  'operation_denied': 'The user declined this operation. Do not retry.',
  'invalid_arguments': 'Check the arguments for the requested action.',
  'invalid_upload_tree': 'Choose a directory with at most 4096 entries and no links or special files.',
  'snippet_changed': 'The snippet changed. Review its current revision.',
  'snippet_not_found': 'The requested snippet is unavailable.',
  'snippet_source_private':
      'Use the separately authorized snippet reader for source.',
  'invalid_transfer_state':
      'The transfer cannot perform that action in its current state.',
  'batch_limit': 'Release finished batches before starting more.',
  'batch_not_found': 'The requested batch is unavailable.',
  'sftp_unsupported': 'The requested SFTP operation is unsupported. The target was not replaced.',
  'checksum_mismatch':
      'The SHA-256 digest did not match. The target was not replaced.',
  'approval_timeout': 'Approval expired before execution.',
  'approval_retry_limit': 'Approval expired before execution.',
  'approval_unavailable': 'Serlink could not present an approval dialog.',
  'request_cancelled': 'The request was cancelled. Do not replay it.',
  'vault_locked': 'Ask the user to unlock the vault in Serlink and wait.',
  'authorization_denied': 'Client access was denied.',
  'authorization_required': 'Client access is missing or no longer valid.',
  'authorization_unavailable': 'Serlink could not load or save client consent.',
  'host_metadata_unavailable':
      'Serlink could not read host metadata or its privacy settings.',
  'host_not_found': 'The requested host was not found.',
  'connect_failed': 'Connection failed.',
  'connect_timeout': 'Serlink timed out waiting for the SSH session to attach.',
  'session_in_use': 'An MCP client already controls this connection.',
  'session_not_found': 'The requested session was not found.',
  'session_not_attached': 'The requested session is no longer connected.',
  'terminal_not_found': 'The terminal buffer is unavailable.',
  'not_sftp_session': 'This operation requires an SFTP session.',
  'invalid_local_path': 'Provide an absolute local file path.',
  'invalid_remote_path': 'Provide a valid absolute remote path.',
  'local_file_changed': 'The local file changed during approval.',
  'local_file_required': 'The upload source must be a regular file.',
  'local_file_unavailable': 'Serlink could not access the local file.',
  'upload_denied': 'The user declined the upload.',
  'sftp_approval_unavailable': 'Serlink could not load the SFTP approval policy.',
  'sftp_approval_changed': 'SFTP approval settings changed. The pending operation was stopped.',
  'sftp_model_required': 'Configure a model and approve SFTP metadata sharing in Serlink.',
  'sftp_model_input_too_large': 'SFTP metadata exceeds the review limit.',
  'sftp_model_unavailable': 'Serlink could not obtain an SFTP model decision.',
  'sftp_model_blocked': 'The model blocked the SFTP operation. Do not bypass the policy.',
  'sftp_model_uncertain': 'The model could not verify the safety of the SFTP operation.',
  'transfer_not_found': 'No matching transfer was found in this session.',
  'sftp.not_found': 'The remote file or directory was not found.',
  'sftp.permission_denied': 'The remote server denied file access.',
  'sftp.connection_closed': 'The SFTP connection closed.',
  'sftp.conflict': 'A file or directory already exists at the destination.',
  'sftp.operation_failed': 'The SFTP operation failed.',
  'command_blocked': 'Serlink blocked the command. Do not bypass the policy.',
  'command_denied': 'The user declined the command.',
  'command_job_limit': 'Release completed jobs before starting more.',
  'command_jobs_unavailable': 'This session does not support managed jobs.',
  'command_not_found': 'The requested command was not found.',
  'command_requires_job_mode':
      'Resubmit the identical command with mode=job and an explicit cwd.',
  'command_start_cancelled': 'The command start was cancelled.',
  'command_start_failed': 'Serlink could not start the command. Check the session before proceeding.',
  'command_still_running':
      'Wait for the command to finish before releasing it.',
  'cwd_requires_job_mode': 'An explicit cwd requires mode=job.',
  'invalid_execution_mode': 'Select terminal or job mode.',
  'invalid_output_cursor': 'The requested output cursor is invalid.',
  'invalid_working_directory': 'The working directory is invalid.',
  'app_unavailable': 'The helper could not locate or start Serlink.',
  'app_connection_lost': 'The helper lost contact with Serlink. The outcome is unknown. Do not replay the call.',
  'internal_error':
      'Serlink could not complete the request. Check the local diagnostics.',
};

// Preserve actionable policy codes without echoing arbitrary exception details.
const _commandReasons = {
  'command_input_interrupted',
  'command_input_reset_required',
  'command_input_requires_exec',
  'command_approval_changed',
  'command_approval_unavailable',
  'command_guard_changed',
  'command_guard_input_too_large',
  'command_guard_consent_required',
  'command_guard_unavailable',
  'command_model_blocked',
  'command_model_uncertain',
  'standard_approval',
  'system_credential_read',
  'fork_bomb',
  'redirect_to_disk_device',
  'dd_to_disk_device',
  'mkfs',
  'destructive_file_operation',
  'destructive_cleanup',
  'remote_access_lockout',
  'system_power',
  'systemctl_destructive',
  'overwrite_shell_config',
  'system_root_delete',
  'file_delete',
  'recursive_perm_change_on_system_dir',
  'iptables_flush',
  'kill_all',
  'user_account_change',
  'crontab_remove',
  'rm_recursive_force',
  'recursive_script_delete',
  'bulk_script_delete',
  'git_push_force',
};
