import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../core/failure/app_failure.dart';
import '../features/settings/application/app_language_settings.dart';
import '../features/snippets/application/snippet_write_service.dart';
import '../features/sync/application/sync_exceptions.dart';
import '../features/vault/application/vault_service.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

extension SerlinkLocalizations on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

extension MetadataLabels on AppLocalizations {
  String joinMetadata(Iterable<String> fields) {
    return fields.join(switch (localeName) {
      'zh' || 'ja' => '、',
      _ => ', ',
    });
  }
}

AppLocalizations lookupSerlinkLocalizations(AppLanguage language) {
  final locale = switch (language) {
    AppLanguage.english => const Locale('en'),
    AppLanguage.japanese => const Locale('ja'),
    AppLanguage.simplifiedChinese => const Locale('zh'),
    // PlatformDispatcher.instance works without an initialized
    // WidgetsBinding, so non-widget tests can localize failure messages.
    AppLanguage.system => _supportedLocaleFor(
      ui.PlatformDispatcher.instance.locale,
    ),
  };
  return lookupAppLocalizations(locale);
}

Locale _supportedLocaleFor(Locale locale) {
  return switch (locale.languageCode) {
    'en' => const Locale('en'),
    'ja' => const Locale('ja'),
    'zh' => const Locale('zh'),
    _ => const Locale('en'),
  };
}

String localizedVaultExceptionMessage(AppLocalizations l10n, Object error) {
  if (error is! VaultException) {
    return error.toString();
  }
  return switch (error.code) {
    'vault.invalid_passphrase' => l10n.vaultInvalidPassphraseError,
    'vault.invalid_recovery_key' => l10n.vaultInvalidRecoveryKeyError,
    'vault.invalid_recovery_key_format' =>
      l10n.vaultInvalidRecoveryKeyFormatError,
    'vault.local_unlock_not_enabled' => l10n.vaultLocalUnlockNotEnabledError,
    'vault.local_unlock_failed' => l10n.vaultLocalUnlockFailedError,
    'vault.local_unlock_unavailable' => l10n.vaultLocalUnlockUnavailableError,
    'vault.empty_passphrase' => l10n.vaultEmptyPassphraseError,
    'vault_backup.missing_header' => l10n.vaultBackupMissingVaultError,
    _ => error.message,
  };
}

String localizedSnippetWriteExceptionMessage(
  AppLocalizations l10n,
  Object error,
) {
  if (error is! SnippetWriteException) {
    return error.toString();
  }
  return switch (error.code) {
    'snippet.name_required' => l10n.snippetErrorNameRequired,
    'snippet.command_required' => l10n.snippetErrorCommandRequired,
    'snippet.not_found' => l10n.snippetErrorNotFound,
    _ => error.message,
  };
}

String localizedSyncRunExceptionMessage(AppLocalizations l10n, Object error) {
  if (error is! SyncRunException) {
    return error.toString();
  }
  return switch (error.code) {
    'sync.vault_header_missing' => l10n.syncErrorVaultDataMissing,
    'sync.remote_manifest_unavailable' => l10n.syncErrorRemoteDataUnreadable,
    'sync.remote_manifest_missing' => l10n.syncErrorRemoteDataMissing,
    'sync.remote_manifest_wrong_vault' => l10n.syncErrorRemoteWrongVault,
    'sync.remote_manifest_invalid' => l10n.syncErrorRemoteDataInvalid,
    'sync.remote_manifest_mismatch' => l10n.syncErrorRemoteDataMismatch,
    'sync.remote_protocol_unsupported' ||
    'sync.remote_vault_schema_unsupported' =>
      l10n.syncErrorRemoteVersionUnsupported,
    'sync.remote_header_missing' => l10n.syncErrorRemoteVaultDataMissing,
    'sync.remote_header_invalid' => l10n.syncErrorRemoteVaultDataInvalid,
    'sync.remote_reset_marker_invalid' =>
      l10n.syncErrorRemoteResetMarkerInvalid,
    'sync.provider.conflict' => l10n.syncErrorRemoteChanged,
    'sync.remote_vault_reset' => l10n.syncErrorRemoteVaultReset,
    'sync.conflict_merge_empty' => l10n.syncErrorNoConflictsSelected,
    'sync.conflict.record_missing' => l10n.syncErrorConflictRecordMissing,
    'sync.vault_locked' => l10n.syncErrorVaultLocked,
    'sync.local_unhealthy' => l10n.syncErrorLocalUnhealthy,
    'sync.provider_missing' => l10n.syncErrorProviderMissing,
    'sync.staged_snapshot_provider_invalid' =>
      l10n.syncErrorStagedProviderInvalid,
    _ => error.message,
  };
}

String localizedSessionFailureMessage(
  AppLocalizations l10n,
  AppFailure failure,
) {
  return switch (failure.code) {
    'session.disconnected' => l10n.sessionDisconnectedMessage,
    'connection.failed' ||
    'ssh.authentication_aborted' ||
    'ssh.socket_failed' ||
    'ssh.handshake_failed' ||
    'ssh.peer_disconnected' ||
    'ssh.channel_open_failed' ||
    'ssh.channel_request_failed' ||
    'ssh.key_decrypt_failed' ||
    'ssh.key_decode_failed' => l10n.connectionFailedMessage,
    'connection_profile.vault_locked' =>
      l10n.connectionProfileVaultLockedMessage,
    'connection_profile.not_found' => l10n.connectionProfileNotFoundMessage,
    'connection_profile.host_not_found' =>
      l10n.connectionProfileHostNotFoundMessage,
    'connection_profile.identity_not_found' =>
      l10n.connectionProfileIdentityNotFoundMessage,
    'connection_profile.no_auth_methods' =>
      l10n.connectionProfileNoAuthMethodsMessage,
    'connection_profile.jump_chain_too_deep' =>
      l10n.connectionProfileJumpChainTooDeepMessage,
    'connection_profile.jump_cycle' => l10n.connectionProfileJumpCycleMessage,
    'connection_profile.ssh_agent_unsupported' =>
      l10n.connectionProfileSshAgentUnsupportedMessage,
    'connection_profile.hardware_key_unsupported' =>
      l10n.connectionProfileHardwareKeyUnsupportedMessage,
    'connection_profile.identity_secret_missing' =>
      l10n.connectionProfileIdentitySecretMissingMessage,
    'connection_profile.secret_not_found' =>
      l10n.connectionProfileSecretNotFoundMessage,
    'connection_profile.password_missing' =>
      l10n.connectionProfilePasswordMissingMessage,
    'connection_profile.private_key_missing' =>
      l10n.connectionProfilePrivateKeyMissingMessage,
    'connection_profile.certificate_missing' =>
      l10n.connectionProfileCertificateMissingMessage,
    'ssh_auth.agent_unavailable' => l10n.sshAuthAgentUnavailableMessage,
    'ssh_auth.hardware_key_unsupported' =>
      l10n.sshAuthHardwareKeyUnsupportedMessage,
    'ssh_auth.agent_empty' => l10n.sshAuthAgentEmptyMessage,
    'ssh_auth.agent_ambiguous' => l10n.sshAuthAgentAmbiguousMessage,
    'ssh_auth.empty' => l10n.sshAuthEmptyMessage,
    'ssh_auth.certificate_invalid' => l10n.sshAuthCertificateInvalidMessage,
    'ssh_agent.sign_rejected' => l10n.sshAgentSignRejectedMessage,
    'ssh_agent.sign_timed_out' => l10n.sshAgentSignTimedOutMessage,
    'ssh_agent.sign_cancelled' => l10n.sshAgentSignCancelledMessage,
    'ssh.authentication_failed' => l10n.sshAuthenticationFailedMessage,
    'ssh.host_key_rejected' => l10n.sshHostKeyRejectedMessage,
    'ssh.timeout' => l10n.sshConnectionTimeoutMessage,
    'local_terminal.exited' => l10n.localTerminalExitedMessage,
    'local_terminal.failed' => l10n.localTerminalFailedMessage,
    'local_terminal.shell_missing' => l10n.localTerminalShellMissingMessage,
    'local_terminal.start_failed' => l10n.localTerminalStartFailedMessage,
    _ => failure.message,
  };
}
