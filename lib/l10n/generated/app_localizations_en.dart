// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Serlink';

  @override
  String get navHosts => 'Hosts';

  @override
  String get navSessions => 'Sessions';

  @override
  String get navTransfers => 'Transfers';

  @override
  String get navSnippets => 'Snippets';

  @override
  String get navSettings => 'Settings';

  @override
  String get searchHostsPlaceholder => 'Search hosts, addresses, or tags';

  @override
  String get searchSnippetsPlaceholder => 'Search snippets and commands';

  @override
  String get searchSessionsPlaceholder => 'Search active sessions';

  @override
  String get searchTransfersPlaceholder => 'Search transfers';

  @override
  String get searchSettingsPlaceholder => 'Search settings';

  @override
  String get openLocalTerminalTooltip => 'Open local terminal tab';

  @override
  String get clearSearchTooltip => 'Clear search';

  @override
  String get vaultTitle => 'Vault';

  @override
  String get hostsTitle => 'Hosts';

  @override
  String get hostsLoading => 'Loading encrypted host records';

  @override
  String get hostsNoMatchesTitle => 'No Matches';

  @override
  String get hostsNoMatchesBody =>
      'No hosts match the current workspace search.';

  @override
  String get hostsDeleteTitle => 'Delete host?';

  @override
  String get hostsDeleteBody =>
      'This removes the host and any credentials that are not used by another host.';

  @override
  String get hostsDeleteAction => 'Delete';

  @override
  String get hostsDeletedSnack => 'Host deleted.';

  @override
  String get hostsDeleteFailedSnack => 'Host could not be deleted.';

  @override
  String get hostsAddTooltip => 'Add host';

  @override
  String get hostsSortTooltip => 'Sort hosts';

  @override
  String get hostsSortByName => 'Sort by name';

  @override
  String get hostsSortByLastConnected => 'Sort by last connection';

  @override
  String get hostsSortByAdded => 'Sort by date added';

  @override
  String get hostsEmptyTitle => 'No Hosts';

  @override
  String get hostsEmptyBody =>
      'Import SSH config or add hosts to start a session.';

  @override
  String get hostsAddAction => 'Add Host';

  @override
  String get sessionsEmptyTitle => 'No active tabs';

  @override
  String get sessionsEmptyBody =>
      'Open a host from Hosts to create a terminal or SFTP tab.';

  @override
  String get snippetsTitle => 'Snippets';

  @override
  String get snippetsLockedBody =>
      'Unlock the vault to manage command snippets.';

  @override
  String get snippetsLoading => 'Loading encrypted snippets.';

  @override
  String get snippetsNoMatchesBody =>
      'No snippets match the current workspace search.';

  @override
  String get snippetsAddTooltip => 'Add snippet';

  @override
  String get snippetsEmptyTitle => 'No Snippets';

  @override
  String get snippetsEmptyBody =>
      'Add command snippets to reuse frequent terminal commands.';

  @override
  String get snippetsAddAction => 'Add Snippet';

  @override
  String get transfersTitle => 'Transfers';

  @override
  String get transfersPreparing => 'Preparing transfer queue.';

  @override
  String get transfersEmptyTitle => 'No Transfers';

  @override
  String get transfersEmptyBody =>
      'SFTP uploads and downloads will appear here.';

  @override
  String get transfersNoMatchesBody =>
      'No transfer tasks match the current workspace search.';

  @override
  String transfersItemCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String transfersActiveCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count active',
      one: '1 active',
    );
    return '$_temp0';
  }

  @override
  String get transfersClearAction => 'Clear';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSubtitle =>
      'Security, sync, import/export, and runtime controls.';

  @override
  String get settingsGeneralSection => 'General';

  @override
  String get settingsTerminalPasteSection => 'Terminal paste';

  @override
  String get settingsTerminalRightClick => 'Right-click';

  @override
  String get settingsTerminalRightClickHelp =>
      'Right-click selected text to copy it. These settings apply to all terminals on this Mac.';

  @override
  String get settingsTerminalPasteDirect => 'Paste directly';

  @override
  String get settingsTerminalPasteMenu => 'Show menu';

  @override
  String get settingsTerminalPasteDisabled => 'Off';

  @override
  String get settingsTerminalPasteShortcut => 'Paste with ⌘V';

  @override
  String get settingsTerminalPasteSaveFailed =>
      'Could not save terminal paste preferences.';

  @override
  String get settingsLanguageTitle => 'Language';

  @override
  String get settingsLanguageSubtitle => 'Choose the app display language.';

  @override
  String get settingsLanguageSubtitleMobile => 'App language';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => 'Simplified Chinese';

  @override
  String get settingsLanguageJapanese => 'Japanese';

  @override
  String get settingsLanguageSaved => 'Language updated.';

  @override
  String get settingsLanguageSaveFailed => 'Language could not be updated.';

  @override
  String get settingsSecuritySection => 'Security';

  @override
  String get settingsVaultTitle => 'Vault';

  @override
  String get settingsVaultPreparing => 'Preparing encrypted storage';

  @override
  String get settingsVaultWaitingICloud =>
      'Waiting for iCloud sync. Please wait.';

  @override
  String get settingsVaultNotCreatedPill => 'Vault not created';

  @override
  String get settingsVaultLockedPill => 'Vault locked';

  @override
  String get settingsVaultUnlockedPill => 'Vault unlocked';

  @override
  String get settingsVaultLoadingPill => 'Vault loading';

  @override
  String get settingsVaultNotCreated => 'Not created.';

  @override
  String get settingsVaultLocked =>
      'Locked. Existing connections keep running.';

  @override
  String get settingsVaultLockedMobile => 'Locked';

  @override
  String get settingsVaultUnlocked =>
      'Unlocked for new connection profile resolution.';

  @override
  String get settingsVaultUnlockedMobile => 'Unlocked';

  @override
  String get settingsLockAction => 'Lock';

  @override
  String get settingsRecoverResetAction => 'Recover / Reset';

  @override
  String get settingsLocalUnlockTitle => 'Biometric unlock';

  @override
  String get settingsLocalUnlockSemantics => 'Enable biometric unlock';

  @override
  String get settingsLocalUnlockNeedsVault =>
      'Create the vault before enabling biometric unlock.';

  @override
  String get settingsLocalUnlockNeedsVaultMobile => 'Create vault first';

  @override
  String get settingsLocalUnlockEnabled =>
      'Enabled. Lock the vault to unlock with biometrics.';

  @override
  String get settingsLocalUnlockEnabledMobile => 'Biometrics ready';

  @override
  String get settingsLocalUnlockUnavailable =>
      'Biometric authentication is not available on this device.';

  @override
  String get settingsLocalUnlockUnavailableMobile => 'Not available';

  @override
  String get settingsLocalUnlockDisabled =>
      'Disabled. Passphrase or recovery key is required after lock.';

  @override
  String get settingsLocalUnlockDisabledMobile => 'Passphrase required';

  @override
  String get settingsUnlockWithDeviceAction => 'Use biometrics';

  @override
  String get settingsBackgroundPrivacyTitle => 'Background privacy';

  @override
  String get settingsBackgroundPrivacySemantics =>
      'Show privacy screen in the background';

  @override
  String get settingsBackgroundPrivacyEnabled =>
      'On. Show a lock screen when Serlink is backgrounded.';

  @override
  String get settingsBackgroundPrivacyDisabled =>
      'Off. Keep the current screen visible in the background.';

  @override
  String get settingsBackgroundPrivacySaved => 'Background privacy updated.';

  @override
  String get settingsBackgroundPrivacySaveFailed =>
      'Background privacy could not be updated.';

  @override
  String get settingsSshConfigAutoImportTitle => 'SSH config auto-import';

  @override
  String get settingsSshConfigAutoImportSemantics =>
      'Automatically import new SSH config hosts';

  @override
  String get settingsSshConfigAutoImportEnabled =>
      'On. New hosts from ~/.ssh/config are imported automatically.';

  @override
  String get settingsSshConfigAutoImportDisabled =>
      'Off. Serlink asks before importing new hosts.';

  @override
  String get settingsSshConfigAutoImportSaved =>
      'SSH config auto-import updated.';

  @override
  String get settingsSshConfigAutoImportSaveFailed =>
      'SSH config auto-import could not be updated.';

  @override
  String get sshConfigNewHostsTitle => 'New SSH config hosts';

  @override
  String sshConfigNewHostsBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new hosts were found in ~/.ssh/config.',
      one: '1 new host was found in ~/.ssh/config.',
    );
    return '$_temp0';
  }

  @override
  String get sshConfigAutoImportFutureTitle =>
      'Automatically import future additions';

  @override
  String get settingsCredentialsTitle => 'Credentials';

  @override
  String get settingsCredentialsLocked =>
      'Unlock the vault to review encrypted credentials.';

  @override
  String get settingsCredentialsLockedMobile => 'Unlock vault first';

  @override
  String get settingsKnownHostsTitle => 'Known hosts';

  @override
  String get settingsKnownHostsLocked =>
      'Unlock the vault to review trusted host fingerprints.';

  @override
  String get settingsKnownHostsLockedMobile => 'Unlock vault first';

  @override
  String get settingsManageAction => 'Manage';

  @override
  String get settingsMcpSection => 'MCP / Agent access';

  @override
  String get settingsMcpServerTitle => 'Agent server';

  @override
  String get settingsMcpStatusRunning => 'Running';

  @override
  String get settingsMcpStatusStopped => 'Stopped';

  @override
  String get settingsMcpStatusError => 'Error';

  @override
  String get settingsMcpServerSemantics => 'Enable the agent server';

  @override
  String settingsMcpServerRunning(String url) {
    return 'Running at $url';
  }

  @override
  String get settingsMcpServerStopped => 'Stopped.';

  @override
  String settingsMcpServerError(String error) {
    return 'Error: $error';
  }

  @override
  String get settingsMcpTokenTitle => 'Access token';

  @override
  String get settingsMcpConfigTitle => 'Client config';

  @override
  String get settingsMcpHttpConfigNeedsServer =>
      'Start the agent server to use the HTTP config.';

  @override
  String get settingsMcpInstallTitle => 'Install into agents';

  @override
  String get settingsMcpInstallAction => 'Install';

  @override
  String get settingsMcpUpdateAction => 'Update';

  @override
  String get settingsMcpInstalledLabel => 'Installed';

  @override
  String get settingsMcpInstallNoneDetected =>
      'No supported agents detected on this Mac.';

  @override
  String settingsMcpInstallSuccess(String agent) {
    return 'Serlink MCP config written to $agent.';
  }

  @override
  String settingsMcpInstallFailed(String error) {
    return 'Failed to write the config: $error';
  }

  @override
  String get settingsMcpTokenNotAvailable =>
      'Start the server to generate a token.';

  @override
  String get settingsMcpTokenRevealTooltip => 'Show token';

  @override
  String get settingsMcpTokenHideTooltip => 'Hide token';

  @override
  String get settingsMcpTokenCopyTooltip => 'Copy token';

  @override
  String get settingsMcpTokenCopied => 'Token copied to clipboard.';

  @override
  String get settingsMcpCopyHttpConfigAction => 'Copy HTTP MCP config (JSON)';

  @override
  String get settingsMcpCopyStdioConfigAction =>
      'Copy stdio helper config (JSON)';

  @override
  String get settingsMcpConfigCopied =>
      'MCP client config copied to clipboard.';

  @override
  String get settingsMcpStdioPathHint =>
      'Serlink opens on demand when a tool is called. Keep the app at this path.';

  @override
  String get settingsMcpStdioNotInstalled =>
      'The stdio helper ships with Serlink release builds and is not available in this installation.';

  @override
  String get settingsMcpGrantsTitle => 'Allowed agents';

  @override
  String get settingsMcpGrantsEmpty => 'No agents currently have access.';

  @override
  String get settingsMcpGrantExpiry => 'until app quits';

  @override
  String get settingsMcpRevokeAction => 'Revoke';

  @override
  String get settingsMcpSessionsTitle => 'Active agent sessions';

  @override
  String get settingsMcpSessionsEmpty => 'No active agent sessions.';

  @override
  String settingsMcpSessionOpenedAt(String time) {
    return 'opened $time';
  }

  @override
  String agentPaneBadgeTooltip(String client) {
    return 'Controlled by $client.';
  }

  @override
  String get agentPaneBadgeCloseTooltip => 'Close agent session';

  @override
  String get settingsDataSection => 'Data';

  @override
  String get settingsImportExportTitle => 'Import / Export';

  @override
  String get settingsImportExportSubtitle =>
      'Backups, OpenSSH files, certificates, known_hosts, and metadata.';

  @override
  String get settingsImportExportSubtitleMobile => 'Backups and SSH data';

  @override
  String get settingsOpenAction => 'Open';

  @override
  String get settingsRuntimeSection => 'Runtime';

  @override
  String get settingsDiagnosticBundleTitle => 'Diagnostic logs';

  @override
  String get settingsExportAction => 'Export';

  @override
  String get settingsAboutSection => 'About';

  @override
  String get settingsRepositoryOpenFailed =>
      'Repository link could not be opened.';

  @override
  String settingsAppVersionOnly(String version) {
    return 'Version $version';
  }

  @override
  String settingsAppVersionLabel(String version, String buildNumber) {
    return 'Version $version ($buildNumber)';
  }

  @override
  String get settingsAppVersionLoading => 'Loading version';

  @override
  String get settingsAppVersionUnavailable => 'Version unavailable';

  @override
  String get settingsEnableLocalUnlockTitle => 'Enable biometric unlock?';

  @override
  String get settingsDisableLocalUnlockTitle => 'Disable biometric unlock?';

  @override
  String get settingsEnableLocalUnlockBody =>
      'Serlink will store a random device key protected by biometrics. Your vault passphrase is not stored.';

  @override
  String get settingsDisableLocalUnlockBody =>
      'This removes this device key from biometrics protection. Existing connections keep running.';

  @override
  String get vaultEnableFaceIdUnlockTitle => 'Enable biometric unlock?';

  @override
  String get vaultEnableFaceIdUnlockBody =>
      'Use biometrics to unlock this vault on this device. Serlink stores a random device key protected by biometrics, not your vault passphrase.';

  @override
  String get settingsEnableAction => 'Enable';

  @override
  String get settingsDisableAction => 'Disable';

  @override
  String get settingsLocalUnlockEnabledSnack =>
      'Biometric unlock enabled. Lock the vault to use biometrics.';

  @override
  String get settingsLocalUnlockVerifyFailedSnack =>
      'Biometric unlock could not be verified.';

  @override
  String get settingsLocalUnlockDisabledSnack => 'Biometric unlock disabled.';

  @override
  String get settingsLocalUnlockStillAvailableSnack =>
      'Biometric unlock is still available on this device.';

  @override
  String get settingsLocalUnlockUpdateFailed =>
      'Biometric unlock could not be updated.';

  @override
  String get copyAction => 'Copy';

  @override
  String get syncSectionTitle => 'Sync';

  @override
  String get syncLoadingSettings => 'Loading sync settings.';

  @override
  String get syncLoadingEncryptedSettings => 'Loading encrypted sync settings.';

  @override
  String get syncConfigureAction => 'Configure';

  @override
  String get syncEditAction => 'Edit';

  @override
  String get syncWebDavLocked =>
      'Unlock the vault to configure encrypted sync.';

  @override
  String get syncICloudChecking => 'Checking iCloud availability.';

  @override
  String get syncICloudLocked => 'Unlock the vault to sync through iCloud.';

  @override
  String get syncDevicesTitle => 'Devices';

  @override
  String get syncDevicesLoading => 'Loading encrypted device records.';

  @override
  String get syncViewAction => 'View';

  @override
  String get syncResetAction => 'Reset';

  @override
  String get syncRepairTitle => 'Sync repair';

  @override
  String get syncRepairAction => 'Repair';

  @override
  String get syncResolveAction => 'Resolve';

  @override
  String get syncRepairClockTitle => 'Check local clock';

  @override
  String get syncRepairClockBody =>
      'The WebDAV certificate is not valid yet. Check this device clock and time zone, then let automatic sync retry.';

  @override
  String get syncRepairTrustCertificateTitle => 'Trust WebDAV certificate?';

  @override
  String get syncRepairTrustCertificateBody =>
      'The WebDAV server uses an untrusted certificate. Review the fingerprint before saving trust for this endpoint.';

  @override
  String get syncRepairRemoteRebuildTitle => 'Repair remote sync?';

  @override
  String get syncRepairRemoteRebuildBody =>
      'The remote manifest or record objects are incomplete or corrupted. Serlink can rebuild them from local encrypted records.';

  @override
  String get syncRepairInitializeRemoteTitle => 'Initialize remote sync?';

  @override
  String get syncRepairInitializeRemoteBody =>
      'The remote location has no Serlink manifest. Serlink can create one from this encrypted vault.';

  @override
  String get syncRepairReplaceRemoteTitle => 'Replace remote vault?';

  @override
  String get syncRepairReplaceRemoteBody =>
      'The remote location belongs to another vault. Replacing it will overwrite that remote Serlink sync set with this encrypted vault.';

  @override
  String get syncRepairRemoteVaultMismatchTitle =>
      'Remote belongs to another vault';

  @override
  String get syncRepairRemoteVaultMismatchBody =>
      'Remote sync data belongs to another vault. Choose whether to restore this device from the remote vault or replace the remote data with this device\'s vault.';

  @override
  String get syncICloudRemoteVaultMismatchBody =>
      'iCloud already contains sync data for a different Serlink vault. You can restore this device from the iCloud vault, or replace the iCloud data with this device\'s vault.';

  @override
  String get syncRemoteVaultMismatchLockedBody =>
      'Remote sync already contains another Serlink vault. Unlock this device\'s vault first if you want to replace the remote data, or restore this device from the remote vault now.';

  @override
  String get syncRepairRestoreLocalTitle => 'Restore local sync data?';

  @override
  String get syncRepairRestoreLocalBody =>
      'Local vault data needs recovery before remote sync can be rebuilt. Serlink can restore local encrypted records from the current remote sync set.';

  @override
  String get syncRemoteRepaired => 'Remote sync repaired.';

  @override
  String get syncWebDavCertificateTrustSaved =>
      'WebDAV certificate trust saved.';

  @override
  String get syncErrorVaultDataMissing =>
      'The vault data needed for sync is missing on this device.';

  @override
  String get syncErrorRemoteDataUnreadable =>
      'Remote sync data could not be read.';

  @override
  String get syncErrorRemoteDataMissing => 'Remote sync data is missing.';

  @override
  String get syncErrorRemoteWrongVault =>
      'Remote sync data belongs to another vault.';

  @override
  String get syncErrorRemoteDataInvalid =>
      'Remote sync data is invalid or corrupted.';

  @override
  String get syncErrorRemoteDataMismatch =>
      'Remote sync data does not match its contents.';

  @override
  String get syncErrorRemoteVersionUnsupported =>
      'Remote sync data was written by a newer Serlink version. Update Serlink before syncing, or turn sync off on this device.';

  @override
  String get syncErrorRemoteVaultDataMissing => 'Remote vault data is missing.';

  @override
  String get syncErrorRemoteVaultDataInvalid =>
      'Remote vault data is invalid or corrupted.';

  @override
  String get syncErrorRemoteResetMarkerInvalid =>
      'The remote vault reset marker is invalid.';

  @override
  String get syncErrorRemoteChanged =>
      'Remote sync data changed while syncing.';

  @override
  String get syncErrorRemoteVaultReset => 'The remote vault was reset.';

  @override
  String get syncErrorNoConflictsSelected =>
      'No sync conflicts were selected for merge.';

  @override
  String get syncErrorConflictRecordMissing =>
      'The conflicting record no longer exists on this device.';

  @override
  String get syncErrorVaultLocked => 'Unlock the vault before syncing.';

  @override
  String get syncErrorLocalUnhealthy =>
      'Local vault data needs recovery before it can sync.';

  @override
  String get syncErrorProviderMissing => 'No sync provider is enabled.';

  @override
  String get syncErrorStagedProviderInvalid =>
      'The staged sync provider is invalid.';

  @override
  String get syncICloudEnabledSnack => 'iCloud sync enabled.';

  @override
  String get syncICloudPausedSnack => 'iCloud sync paused.';

  @override
  String get syncICloudRemoteVaultAdoptedSnack =>
      'iCloud already has a Serlink vault. Use that vault passphrase to finish syncing.';

  @override
  String get syncICloudRemoteVaultAdoptedAfterInitializeSnack =>
      'Serlink switched to the existing iCloud vault, so the passphrase you just entered was not applied. Unlock with the iCloud vault passphrase.';

  @override
  String get syncWebDavRemoteVaultAdoptedSnack =>
      'Serlink switched to the remote vault. Unlock with the remote vault passphrase.';

  @override
  String get syncICloudUnavailableError => 'iCloud sync is not available.';

  @override
  String get syncICloudSetupFailedError => 'iCloud sync could not be set up.';

  @override
  String syncConflictsResolvedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Resolved sync conflicts. Synced $count encrypted records.',
      one: 'Resolved sync conflicts. Synced 1 encrypted record.',
    );
    return '$_temp0';
  }

  @override
  String get syncSettingsLoadFailed => 'Sync settings could not be loaded.';

  @override
  String syncLocalTimeLabel(String time) {
    return 'Local time: $time';
  }

  @override
  String syncEndpointLabel(String endpoint) {
    return 'Endpoint: $endpoint';
  }

  @override
  String syncValidFromLabel(String time) {
    return 'Valid from: $time';
  }

  @override
  String syncValidUntilLabel(String time) {
    return 'Valid until: $time';
  }

  @override
  String get doneAction => 'Done';

  @override
  String get syncConflictsTitle => 'Sync conflicts';

  @override
  String syncConflictsSubtitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count encrypted records need review.',
      one: '1 encrypted record needs review.',
    );
    return '$_temp0';
  }

  @override
  String get syncReviewAction => 'Review';

  @override
  String get syncUseRemoteAction => 'Use remote';

  @override
  String get syncKeepLocalAction => 'Keep local';

  @override
  String get syncUseRemoteTitle => 'Use remote records?';

  @override
  String get syncKeepLocalTitle => 'Keep local records?';

  @override
  String get syncUseRemoteBody =>
      'Remote encrypted records will replace conflicting local records before syncing.';

  @override
  String get syncKeepLocalBody =>
      'Local encrypted records will overwrite conflicting remote records.';

  @override
  String get syncPausedICloudSubtitle =>
      'Paused. Encrypted records sync through your private iCloud database.';

  @override
  String get syncEnabledStatus => 'Enabled';

  @override
  String get syncPausedStatus => 'Paused';

  @override
  String get syncWebDavNotConfiguredSubtitle =>
      'Not configured. Encrypted manifest and records only.';

  @override
  String get syncHttpAllowedStatus => 'HTTP allowed';

  @override
  String get syncHttpsStatus => 'HTTPS';

  @override
  String get syncAutoSyncWaiting => 'auto-sync waiting';

  @override
  String get syncAutoSyncNeedsVault => 'create a vault to start syncing';

  @override
  String get syncAutoSyncNeedsUnlock => 'unlock the vault to continue syncing';

  @override
  String get syncAutoSyncReady => 'auto-sync ready';

  @override
  String syncLastSynced(String time) {
    return 'last synced $time';
  }

  @override
  String syncLastFailed(String time) {
    return 'sync failed at $time';
  }

  @override
  String get syncAutoSyncQueued => 'auto-sync queued';

  @override
  String get syncSyncingAutomatically => 'syncing automatically';

  @override
  String syncConflictCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count conflicts',
      one: '1 conflict',
    );
    return '$_temp0';
  }

  @override
  String get syncAutoSyncFailed => 'auto-sync failed';

  @override
  String get saveAction => 'Save';

  @override
  String get savingAction => 'Saving';

  @override
  String get closeAction => 'Close';

  @override
  String get removeAction => 'Remove';

  @override
  String get importAction => 'Import';

  @override
  String get deleteAction => 'Delete';

  @override
  String get renameAction => 'Rename';

  @override
  String get skipAction => 'Skip';

  @override
  String get pasteAction => 'Paste';

  @override
  String get confirmAction => 'Confirm';

  @override
  String get denyAction => 'Deny';

  @override
  String get allowAction => 'Allow';

  @override
  String get applyAction => 'Apply';

  @override
  String get createAction => 'Create';

  @override
  String get runAction => 'Run';

  @override
  String get pauseAction => 'Pause';

  @override
  String get resumeAction => 'Resume';

  @override
  String get retryAction => 'Retry';

  @override
  String get connectAction => 'Connect';

  @override
  String get chooseFolderAction => 'Choose Folder';

  @override
  String get loadingSemantics => 'Loading';

  @override
  String get securityWebDavCertificateChangedTitle =>
      'WebDAV Certificate Changed';

  @override
  String get securityTrustWebDavCertificateTitle => 'Trust WebDAV Certificate?';

  @override
  String get securityHostKeyChangedTitle => 'Host Key Changed';

  @override
  String get securityConfirmFingerprintTitle => 'Confirm Fingerprint';

  @override
  String securityAlgorithmLabel(String value) {
    return 'Algorithm: $value';
  }

  @override
  String securityPreviousLabel(String value) {
    return 'Previous: $value';
  }

  @override
  String securitySubjectLabel(String value) {
    return 'Subject: $value';
  }

  @override
  String securityIssuerLabel(String value) {
    return 'Issuer: $value';
  }

  @override
  String securityValidRangeLabel(String from, String to) {
    return 'Valid: $from to $to';
  }

  @override
  String get securityCertificateClockWarning =>
      'This certificate is not valid yet. Check this device clock before trusting it.';

  @override
  String get securityTrustOnceAction => 'Trust Once';

  @override
  String get securityTrustAndSaveAction => 'Trust and Save';

  @override
  String get securityEncryptedExport => 'Encrypted export';

  @override
  String get securityUnencryptedExport => 'Unencrypted export';

  @override
  String securitySensitiveFields(String fields) {
    return 'Sensitive fields: $fields';
  }

  @override
  String get securityCannotBeUndone => 'This action cannot be undone.';

  @override
  String get securityPasteMultipleLinesTitle => 'Paste multiple lines?';

  @override
  String securityPasteMultipleLinesBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines will be sent to the active terminal.',
      one: '1 line will be sent to the active terminal.',
    );
    return '$_temp0';
  }

  @override
  String get securityAgentAccessTitle => 'Agent access request';

  @override
  String securityAgentAccessBody(String client, String host) {
    return '$client wants to open a session on $host.';
  }

  @override
  String securityAgentAccessHostIdLabel(String id) {
    return 'Host ID: $id';
  }

  @override
  String get securityAgentAccessWarning =>
      'Until Serlink quits or you revoke access, the agent can open new sessions on this host, run commands, read terminal output, list remote files and download files.';

  @override
  String get securityAgentCommandTitle => 'Agent command confirmation';

  @override
  String securityAgentCommandBody(String client, String host) {
    return '$client wants to run a command on $host.';
  }

  @override
  String securityAgentCommandRuleLabel(String rule) {
    return 'Flagged: $rule';
  }

  @override
  String get securityAgentAllowOnceAction => 'Allow Once';

  @override
  String get securityAgentAllowSessionAction => 'Allow for Session';

  @override
  String get hostEditTitle => 'Edit Host';

  @override
  String get hostAddTitle => 'Add Host';

  @override
  String get hostSectionConnection => 'Connection';

  @override
  String get hostSectionAuthentication => 'Authentication';

  @override
  String get hostSectionStartup => 'Startup';

  @override
  String get hostRemoteSessionTitle => 'Remote session';

  @override
  String get hostSectionRouting => 'Routing';

  @override
  String get hostSectionPortForwarding => 'Port forwarding';

  @override
  String get hostDisplayNameLabel => 'Display name';

  @override
  String get hostDisplayNameOptionalLabel => 'Display name (optional)';

  @override
  String get hostDisplayNameHostnameHint => 'Same as hostname';

  @override
  String get hostDisplayNameHostnameHelper =>
      'Leave blank to use the hostname.';

  @override
  String get hostHostnameLabel => 'Hostname';

  @override
  String get hostPortLabel => 'Port';

  @override
  String get hostUsernameLabel => 'Username';

  @override
  String get hostWriteBackToSshConfigTitle => 'Write to SSH config';

  @override
  String get hostWriteBackToSshConfigNoPermissionTooltip =>
      'Cannot write to ~/.ssh — check the folder permissions';

  @override
  String get hostStartupCommandsLabel => 'Startup commands';

  @override
  String get hostRemoteSessionEnableTitle => 'Attach to tmux/screen';

  @override
  String get hostRemoteSessionManagerAuto => 'Auto';

  @override
  String get hostRemoteSessionManagerTmux => 'tmux';

  @override
  String get hostRemoteSessionManagerScreen => 'screen';

  @override
  String get hostRemoteSessionNameLabel => 'Session name';

  @override
  String get hostRemoteSessionCreateIfMissing => 'Create when missing';

  @override
  String get hostRemoteSessionFallbackToShell => 'Fall back to shell';

  @override
  String get hostTagsLabel => 'Tags';

  @override
  String get hostGroupLabel => 'Group';

  @override
  String get hostGroupNone => 'No group';

  @override
  String get hostGroupNew => 'New group…';

  @override
  String get hostGroupAddToMenu => 'Add to group…';

  @override
  String get hostGroupNewHint => 'Group name';

  @override
  String get hostGroupCreateTitle => 'New Group';

  @override
  String get hostGroupNameRequired => 'Enter a valid group name.';

  @override
  String get hostGroupNameExists => 'A group with this name already exists.';

  @override
  String get hostGroupSaveFailed => 'Group could not be created.';

  @override
  String get hostGroupLoadFailed => 'Groups could not be loaded.';

  @override
  String get hostGroupMoveFailed => 'Host could not be moved to the group.';

  @override
  String get hostsUngroupedGroup => 'Ungrouped';

  @override
  String get hostStartFolderLabel => 'Start folder';

  @override
  String get hostPrivateKeyLabel => 'Private key';

  @override
  String get hostImportPrivateKeyTooltip => 'Import private key';

  @override
  String get credentialImportPrivateKeyAction => 'Import from file';

  @override
  String get credentialPrivateKeyFileHint =>
      'Choose a private key file to keep it out of the clipboard.';

  @override
  String get credentialPrivateKeyLoaded => 'Private key loaded';

  @override
  String get credentialPastePrivateKeyAction => 'Enter or paste manually';

  @override
  String get credentialHidePrivateKeyInputAction => 'Hide private key input';

  @override
  String get credentialPrivateKeyImportFailed =>
      'Could not read the private key file. Choose a non-empty UTF-8 text file.';

  @override
  String get hostKeyPassphraseLabel => 'Key passphrase';

  @override
  String get hostAdvancedConnectionTitle => 'Connection options';

  @override
  String get hostPortForwardingLocalHint =>
      'Start these local forwards with every SSH session.';

  @override
  String get hostPortForwardingRemoteHint =>
      'Start these remote forwards with every SSH session.';

  @override
  String get hostPortForwardingDynamicHint =>
      'Start these SOCKS proxies with every SSH session.';

  @override
  String get hostTimeoutLabel => 'Timeout (s)';

  @override
  String get hostKeepaliveLabel => 'Keepalive (s)';

  @override
  String get hostAutoReconnectLabel => 'Auto reconnect';

  @override
  String get hostBackoffLabel => 'Backoff (s)';

  @override
  String get hostAuthPasswordSegment => 'Password';

  @override
  String get hostAuthKeySegment => 'Key';

  @override
  String get hostAuthAgentSegment => 'Agent';

  @override
  String get hostAuthSavedSegment => 'Saved';

  @override
  String get hostPasswordLabel => 'Password';

  @override
  String get hostShowPasswordTooltip => 'Show password';

  @override
  String get hostHidePasswordTooltip => 'Hide password';

  @override
  String get hostSshAgentNote =>
      'Private keys stay in your SSH agent. Use the system agent or enter a compatible agent endpoint.';

  @override
  String get agentProviderOptionsTooltip => 'SSH agent options';

  @override
  String get agentProviderLabel => 'SSH Agent';

  @override
  String get agentChooseProviderHint =>
      'Find and choose an available local SSH agent';

  @override
  String get agentManualEndpointAction => 'Use a custom endpoint';

  @override
  String get agentHideEndpointAction => 'Hide custom endpoint';

  @override
  String get agentRefreshProvidersAction => 'Search again';

  @override
  String get agentFindEndpointAction => 'Find SSH agents';

  @override
  String get agentChooseEndpointTitle => 'Choose SSH agent';

  @override
  String get agentSystemTitle => 'System agent';

  @override
  String get agentLocalTitle => 'Local agent';

  @override
  String get agentDiscoveryEmptyMessage =>
      'No SSH agent was found. Start a compatible agent, or enter its endpoint manually.';

  @override
  String agentDiscoveredKeysCount(int count) {
    return '$count keys';
  }

  @override
  String get sshAuthAgentAmbiguousMessage =>
      'Multiple SSH agents are available. Choose a key or an agent endpoint in the credential settings.';

  @override
  String get agentAuthenticationKeyLabel => 'Authentication key';

  @override
  String get agentAllKeysTitle => 'All available keys';

  @override
  String get agentAllKeysDescription =>
      'The agent provides available keys when connecting.';

  @override
  String get agentSearchKeysHint => 'Search name or fingerprint';

  @override
  String get agentNoMatchingKeysMessage => 'No matching keys.';

  @override
  String get agentChooseKeyAction => 'Choose key';

  @override
  String get agentChangeKeyAction => 'Change key';

  @override
  String get agentKeyOptionsTooltip => 'More key options';

  @override
  String get agentEnterPublicKeyAction => 'Enter public key manually';

  @override
  String get agentHidePublicKeyInputAction => 'Hide public key input';

  @override
  String get agentSelectKeyAction => 'Select key from agent';

  @override
  String get agentPublicKeySelected => 'Public key selected';

  @override
  String get agentUseAllKeysAction => 'Use all agent keys';

  @override
  String get agentSocketLabel => 'Agent endpoint (optional)';

  @override
  String get agentSocketHint => 'Unix socket path or local OpenSSH named pipe';

  @override
  String get agentPublicKeyLabel => 'Public key (optional)';

  @override
  String get agentPublicKeyHint =>
      'Choose a public key to use only its matching key in the agent.';

  @override
  String get agentImportPublicKeyAction => 'Select public key file';

  @override
  String get agentPublicKeyImportFailed =>
      'Could not read a public key from this file.';

  @override
  String get agentHardwareKeyNote =>
      'First load your hardware key into a compatible SSH agent (OpenSSH FIDO2 or smart card / PKCS#11). The agent handles device access, touch and PIN prompts.';

  @override
  String get hostNoSavedCredentials =>
      'No saved credentials are available yet.';

  @override
  String get hostCredentialsHeading => 'Credentials';

  @override
  String get hostEditCredentialTooltip => 'Edit credential';

  @override
  String get hostOtherCredentialsTitle => 'Other credentials';

  @override
  String get hostCredentialSearchHint => 'Search name, username or type';

  @override
  String get hostCredentialMatchesSelected =>
      'All matching credentials are selected';

  @override
  String get hostCredentialOptionalNote =>
      'You can save the host without credentials and add one later.';

  @override
  String get hostJumpHostsHeading => 'Jump hosts';

  @override
  String get hostDirectConnection => 'Direct connection';

  @override
  String get hostAddJumpHost => 'Add jump host';

  @override
  String get hostMoveJumpUp => 'Move up';

  @override
  String get hostMoveJumpDown => 'Move down';

  @override
  String get hostPortNumberError => 'Port must be a number.';

  @override
  String get hostSaveFailed => 'Host could not be saved.';

  @override
  String get hostConfigurationLoadFailed =>
      'Host configuration could not be loaded.';

  @override
  String get hostConnectionSettingsWholeNumbers =>
      'Connection settings must be whole numbers.';

  @override
  String get identityKindPassword => 'Password';

  @override
  String get identityKindPrivateKey => 'Private Key';

  @override
  String get identityKindKeyboard => 'Keyboard';

  @override
  String get identityKindCertificate => 'Certificate';

  @override
  String get identityKindSshAgent => 'SSH Agent';

  @override
  String get identityKindHardwareKey => 'Hardware Key';

  @override
  String identityUserLabel(String username) {
    return 'user $username';
  }

  @override
  String identityPrincipalLabel(String principal) {
    return 'principal $principal';
  }

  @override
  String get snippetInsertTooltip => 'Insert into active terminal';

  @override
  String get snippetRunTooltip => 'Run in active terminal';

  @override
  String get snippetEditTooltip => 'Edit snippet';

  @override
  String get snippetDeleteTooltip => 'Delete snippet';

  @override
  String get snippetDialogEditTitle => 'Edit Snippet';

  @override
  String get snippetDialogAddTitle => 'Add Snippet';

  @override
  String get snippetNameLabel => 'Name';

  @override
  String get snippetNamePlaceholder => 'e.g. Restart nginx';

  @override
  String get snippetCommandLabel => 'Command';

  @override
  String get snippetCommandPlaceholder => 'e.g. sudo systemctl restart nginx';

  @override
  String get snippetTagsLabel => 'Tags';

  @override
  String get snippetConfirmBeforeRun => 'Confirm before run';

  @override
  String get snippetCollapseEditorTooltip => 'Show snippet details';

  @override
  String get snippetEditorKeysHint =>
      'Tab and Shift+Tab adjust indentation. Esc moves to the next field.';

  @override
  String snippetCursorPosition(int line, int column) {
    return 'Ln $line, Col $column';
  }

  @override
  String get snippetDiscardTitle => 'Discard changes?';

  @override
  String get snippetDiscardBody =>
      'Your changes to this snippet have not been saved.';

  @override
  String get snippetDiscardAction => 'Discard changes';

  @override
  String get snippetExpandEditorTooltip => 'Expand editor';

  @override
  String get snippetAddTagsHint => 'Add tags';

  @override
  String get snippetAddTagHint => 'Add tag';

  @override
  String get snippetRemoveTagTooltip => 'Remove tag';

  @override
  String get snippetRunTitle => 'Run snippet?';

  @override
  String get snippetDeleteTitle => 'Delete snippet?';

  @override
  String get snippetSaveFailed => 'Snippet could not be saved.';

  @override
  String get snippetErrorNameRequired => 'Enter a name for the snippet.';

  @override
  String get snippetErrorCommandRequired => 'Enter the command to save.';

  @override
  String get snippetErrorNotFound => 'This snippet no longer exists.';

  @override
  String get snippetSentSnack => 'Snippet sent to terminal.';

  @override
  String get snippetInsertedSnack => 'Snippet inserted into terminal.';

  @override
  String get snippetNoTerminalSnack => 'Open a connected terminal tab first.';

  @override
  String get snippetDeletedSnack => 'Snippet deleted.';

  @override
  String get snippetDeleteFailedSnack => 'Snippet could not be deleted.';

  @override
  String get syncDevicesDialogTitle => 'Sync Devices';

  @override
  String syncDeviceRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get syncDeviceRemoveBody =>
      'This removes the encrypted sync device record from this vault.';

  @override
  String get syncDeviceRemovedSnack => 'Sync device removed.';

  @override
  String get syncDeviceRemoveFailedSnack => 'Sync device could not be removed.';

  @override
  String get syncDeviceResetTitle => 'Reset sync device?';

  @override
  String get syncDeviceResetBody =>
      'This removes the current device registration from encrypted sync and creates a new local device identity. Other devices will see the old device as removed.';

  @override
  String get syncDeviceResetSnack =>
      'Sync device reset. A new registration will be created on the next sync.';

  @override
  String get syncDeviceResetFailedSnack => 'Sync device could not be reset.';

  @override
  String get syncDevicesEmptyTitle => 'No sync devices yet';

  @override
  String get syncDevicesEmptyBody =>
      'This device will be registered here after the first successful encrypted sync.';

  @override
  String get syncDeviceRemoveTooltip => 'Remove device';

  @override
  String get syncDevicesWillRegister =>
      'This device will be registered on first sync.';

  @override
  String syncDeviceSingleSubtitle(String name) {
    return '$name registered for encrypted sync.';
  }

  @override
  String syncDevicesRegisteredSubtitle(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices registered.',
      one: '1 device registered.',
    );
    return '$_temp0';
  }

  @override
  String syncDevicesMultipleSubtitle(num count, String name) {
    return '$count devices registered. Last writer: $name.';
  }

  @override
  String syncDeviceThisDevice(String name) {
    return '$name (this device)';
  }

  @override
  String syncDeviceSubtitle(String platform, String time) {
    return '$platform / last seen $time';
  }

  @override
  String get webDavSyncTitle => 'WebDAV Sync';

  @override
  String get webDavEndpointLabel => 'Endpoint';

  @override
  String get webDavEndpointHint => 'https://example.com/webdav';

  @override
  String get webDavUsernameLabel => 'Username';

  @override
  String get webDavPasswordLabel => 'Password';

  @override
  String get webDavPasswordKeepLabel => 'Password (leave blank to keep)';

  @override
  String get webDavBasePathLabel => 'Base path';

  @override
  String get webDavEnableTitle => 'Enable WebDAV sync';

  @override
  String get webDavAllowHttpTitle => 'Allow HTTP endpoint';

  @override
  String get webDavEnableMobileLabel => 'Enable sync';

  @override
  String get webDavAllowHttpMobileLabel => 'Allow HTTP';

  @override
  String get webDavUseHttpTitle => 'Use HTTP WebDAV?';

  @override
  String get webDavUseHttpBody =>
      'HTTP sync can expose metadata and credentials in transit. Use only for trusted local test servers.';

  @override
  String get webDavAllowHttpAction => 'Allow HTTP';

  @override
  String get webDavSavedSnack => 'WebDAV sync settings saved.';

  @override
  String get webDavRemoveTitle => 'Remove WebDAV sync?';

  @override
  String get webDavRemoveBody =>
      'This removes the local WebDAV configuration and stored password.';

  @override
  String get webDavRemovedSnack => 'WebDAV sync settings removed.';

  @override
  String get webDavRemoteVaultMismatchTitle =>
      'Remote already has another Serlink vault';

  @override
  String get webDavRemoteVaultMismatchBody =>
      'This WebDAV location already contains sync data for a different Serlink vault. You can replace the remote data with this device\'s vault, or restore this device from the remote vault.';

  @override
  String get webDavReplaceRemoteAction => 'Keep Local Data and Replace Remote';

  @override
  String get webDavRestoreFromRemoteAction => 'Restore This Device from Remote';

  @override
  String get webDavReplaceRemoteConfirmTitle => 'Replace the remote vault?';

  @override
  String get webDavReplaceRemoteConfirmBody =>
      'The remote Serlink sync data will be overwritten with this device\'s vault. This cannot be undone.';

  @override
  String get webDavRestoreFromRemoteConfirmTitle =>
      'Restore this device from the remote vault?';

  @override
  String get webDavRestoreFromRemoteConfirmBody =>
      'The current vault data on this device will be replaced by the remote vault, and this device will lock. Unlock with the remote vault passphrase. A local backup is created first.';

  @override
  String get credentialsDialogTitle => 'Credentials';

  @override
  String get credentialsEmptyTitle => 'No credentials stored';

  @override
  String get credentialsEmptyBody =>
      'Imported passwords, private keys, certificates, and identity metadata will appear here.';

  @override
  String get credentialsEditTooltip => 'Edit credential';

  @override
  String get credentialsDeleteTooltip => 'Delete credential';

  @override
  String get credentialUpdatedSnack => 'Credential updated.';

  @override
  String get credentialDeleteTitle => 'Delete credential?';

  @override
  String get credentialDeleteBody =>
      'This removes the credential and its encrypted secret material.';

  @override
  String credentialDeleteLinkedBody(String hosts) {
    return 'This credential is still linked to: $hosts. Delete it only after removing those host links.';
  }

  @override
  String get credentialDeletedSnack => 'Credential deleted.';

  @override
  String get credentialDeleteFailedSnack => 'Credential could not be deleted.';

  @override
  String get credentialAddedSnack => 'Credential added.';

  @override
  String get credentialGenerateKeyAction => 'Generate key pair';

  @override
  String get credentialGeneratedPublicKeyLabel => 'Public key';

  @override
  String get credentialGeneratedPublicKeyNote =>
      'Add this public key to the server\'s authorized_keys. The private key stays encrypted in the vault.';

  @override
  String get credentialCopyPublicKeyTooltip => 'Copy public key';

  @override
  String get credentialPublicKeyCopiedSnack => 'Public key copied.';

  @override
  String get credentialKeyGenerationFailed => 'Key generation failed.';

  @override
  String get knownHostsDialogTitle => 'Known Hosts';

  @override
  String get knownHostsEmptyTitle => 'No trusted fingerprints';

  @override
  String get knownHostsEmptyBody =>
      'Host fingerprints accepted during connection review will be listed here.';

  @override
  String get knownHostDeleteTooltip => 'Delete known host';

  @override
  String get knownHostDeleteTitle => 'Delete known host?';

  @override
  String knownHostDeleteBody(String host) {
    return 'This removes the stored fingerprint for $host. The next connection will require confirmation again.';
  }

  @override
  String get knownHostDeletedSnack => 'Known host deleted.';

  @override
  String get knownHostDeleteFailedSnack => 'Known host could not be deleted.';

  @override
  String get startAction => 'Start';

  @override
  String get stopAction => 'Stop';

  @override
  String get uploadAction => 'Upload';

  @override
  String get downloadAction => 'Download';

  @override
  String get moveAction => 'Move';

  @override
  String get replaceAction => 'Replace';

  @override
  String get mergeAction => 'Merge';

  @override
  String get copiedAction => 'Copied';

  @override
  String get clearAllAction => 'Clear all';

  @override
  String get selectAllAction => 'Select all';

  @override
  String get restartAction => 'Restart';

  @override
  String get reconnectAction => 'Reconnect';

  @override
  String get windowCloseActiveTerminalsTitle => 'Close active terminals?';

  @override
  String windowCloseActiveTerminalsBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count active terminal panes are still running. Closing this window will disconnect them.',
      one: '1 active terminal pane is still running. Closing this window will disconnect it.',
    );
    return '$_temp0';
  }

  @override
  String get windowCloseWindowAction => 'Close Window';

  @override
  String get windowCloseLabel => 'Close window';

  @override
  String get windowMinimizeLabel => 'Minimize window';

  @override
  String get windowZoomLabel => 'Zoom window';

  @override
  String get hostEditMenu => 'Edit host';

  @override
  String get hostDuplicateMenu => 'Duplicate session';

  @override
  String get hostDuplicateTitle => 'Duplicate session';

  @override
  String get hostDeleteMenu => 'Delete host';

  @override
  String get hostTerminalAction => 'Terminal';

  @override
  String get hostSftpAction => 'SFTP';

  @override
  String get hostTrustTrusted => 'trusted';

  @override
  String get hostTrustVerify => 'verify';

  @override
  String get hostTrustChanged => 'changed';

  @override
  String get tabsCloseTooltip => 'Close tab';

  @override
  String get tabsNewConnectionTooltip => 'New connection';

  @override
  String get terminalToolbarMoreActionsTooltip => 'More terminal actions';

  @override
  String get localShellInactive => 'Local shell is not running.';

  @override
  String get connectionInactive => 'Connection is not active.';

  @override
  String get sessionDisconnectedMessage =>
      'Connection interrupted. Reconnect starts a new session.';

  @override
  String get connectionFailedMessage => 'Connection failed.';

  @override
  String get connectionProfileVaultLockedMessage =>
      'Unlock the vault before starting a new connection.';

  @override
  String get connectionProfileNotFoundMessage =>
      'Connection profile could not be found.';

  @override
  String get connectionProfileHostNotFoundMessage => 'Host could not be found.';

  @override
  String get connectionProfileIdentityNotFoundMessage =>
      'Identity could not be found.';

  @override
  String get connectionProfileNoAuthMethodsMessage =>
      'This host has no identity configured.';

  @override
  String get connectionProfileJumpChainTooDeepMessage =>
      'Jump host chain has too many hops.';

  @override
  String get connectionProfileJumpCycleMessage =>
      'Jump host chain contains a cycle.';

  @override
  String get connectionProfileSshAgentUnsupportedMessage =>
      'SSH agent authentication is not available on this platform.';

  @override
  String get connectionProfileHardwareKeyUnsupportedMessage =>
      'Hardware key authentication is not available on this platform.';

  @override
  String get connectionProfileIdentitySecretMissingMessage =>
      'Identity does not reference a secret record.';

  @override
  String get connectionProfileSecretNotFoundMessage =>
      'Secret record could not be found.';

  @override
  String get connectionProfilePasswordMissingMessage =>
      'Identity does not contain a password.';

  @override
  String get connectionProfilePrivateKeyMissingMessage =>
      'Identity does not contain a private key.';

  @override
  String get connectionProfileCertificateMissingMessage =>
      'Identity does not contain an OpenSSH certificate.';

  @override
  String get sshAuthAgentUnavailableMessage => 'SSH agent is not available.';

  @override
  String get sshAuthHardwareKeyUnsupportedMessage =>
      'Hardware security key authentication requires platform support.';

  @override
  String get sshAuthAgentEmptyMessage => 'SSH agent has no loaded identities.';

  @override
  String get sshAuthEmptyMessage =>
      'Connection profile does not contain a supported authentication method.';

  @override
  String get sshAuthCertificateInvalidMessage =>
      'OpenSSH certificate material is invalid.';

  @override
  String get sshAgentSignRejectedMessage =>
      'SSH agent rejected the signing request. Approve the request in your password manager or SSH agent and try again.';

  @override
  String get sshAgentSignTimedOutMessage =>
      'SSH agent closed the signing request before approving it. Unlock or approve the request in your password manager or SSH agent and try again.';

  @override
  String get sshAgentSignCancelledMessage => 'SSH agent signing was cancelled.';

  @override
  String get sshAuthenticationFailedMessage => 'SSH authentication failed.';

  @override
  String get sshHostKeyRejectedMessage => 'SSH host key verification failed.';

  @override
  String get sshConnectionTimeoutMessage => 'Connection timed out.';

  @override
  String get sshAgentApprovalNoticeTitle => 'SSH key approval needed';

  @override
  String sshAgentApprovalNoticeBody(String host) {
    return 'Approve the SSH key request in your password manager or SSH agent to connect to $host.';
  }

  @override
  String get localTerminalExitedMessage =>
      'Local shell exited. Restart opens a new shell.';

  @override
  String get localTerminalFailedMessage => 'Local terminal failed.';

  @override
  String get localTerminalShellMissingMessage =>
      'No local shell executable was found.';

  @override
  String get localTerminalStartFailedMessage =>
      'Local terminal could not start.';

  @override
  String get localShellTitle => 'Local Shell';

  @override
  String get terminalSearchTooltip => 'Search terminal';

  @override
  String get terminalOpenSftpTooltip => 'Open SFTP tab';

  @override
  String get terminalSplitRightTooltip => 'Split right';

  @override
  String get terminalSplitDownTooltip => 'Split down';

  @override
  String get terminalClosePaneTooltip => 'Close pane';

  @override
  String terminalPaneSessionLabel(int index) {
    return 'Session $index';
  }

  @override
  String get terminalSettingsTitle => 'Terminal Settings';

  @override
  String get terminalForwardingUpdating => 'Updating port forwarding';

  @override
  String get terminalForwardingManage => 'Manage port forwarding';

  @override
  String terminalForwardingManageActive(num count) {
    return 'Manage port forwarding ($count active)';
  }

  @override
  String get terminalNoSearchResults => 'No results';

  @override
  String get terminalPreviousMatchTooltip => 'Previous match';

  @override
  String get terminalNextMatchTooltip => 'Next match';

  @override
  String get terminalCloseSearchTooltip => 'Close search';

  @override
  String get terminalAppearanceSection => 'Appearance';

  @override
  String get terminalDarkThemeLabel => 'Theme in dark mode';

  @override
  String get terminalLightThemeLabel => 'Theme in light mode';

  @override
  String get terminalLayoutSection => 'Layout';

  @override
  String get terminalFontSizeLabel => 'Font size';

  @override
  String get terminalLineHeightLabel => 'Line height';

  @override
  String get terminalScrollbackLabel => 'Scrollback';

  @override
  String get terminalSaveForHostAction => 'Save for host';

  @override
  String get terminalUseGlobalAction => 'Use global';

  @override
  String get terminalFontLabel => 'Font';

  @override
  String get terminalBundledFont => 'Built-in';

  @override
  String get terminalSearchFontsHint => 'Search fonts';

  @override
  String get terminalSelectFontHint => 'Select a font';

  @override
  String get terminalCustomFamilyLabel => 'Custom family';

  @override
  String get terminalCustomFamilyHelper =>
      'Type an installed font family, then apply. Nerd Font icons use the built-in font with ordinary fonts.';

  @override
  String get terminalCustomFamilyHint => 'e.g. JetBrains Mono';

  @override
  String get terminalApplyCustomFontTooltip => 'Apply custom font';

  @override
  String get terminalScanningFonts => 'Scanning fonts';

  @override
  String get terminalNerdFontReady => 'Nerd Font ready';

  @override
  String get terminalNoNerdFont => 'No Nerd Font';

  @override
  String get terminalLifecycleRunning => 'Running';

  @override
  String get terminalLifecycleStarting => 'Starting';

  @override
  String get terminalLifecycleExited => 'Exited';

  @override
  String get terminalCopyRequestTitle => 'Copy text from this terminal?';

  @override
  String get terminalCopyFailed => 'Could not copy terminal text.';

  @override
  String get terminalPasteFailed => 'Could not paste into the terminal.';

  @override
  String get terminalLifecycleFailed => 'Failed';

  @override
  String get terminalLifecycleStopping => 'Stopping';

  @override
  String get terminalLifecycleConnected => 'Connected';

  @override
  String get terminalLifecycleConnecting => 'Connecting';

  @override
  String get terminalLifecycleReconnecting => 'Reconnecting';

  @override
  String get terminalLifecycleDisconnected => 'Disconnected';

  @override
  String get terminalLifecyclePreparing => 'Preparing';

  @override
  String get terminalLifecycleVerifying => 'Verifying';

  @override
  String get terminalLifecycleAuthenticating => 'Authenticating';

  @override
  String get terminalLifecycleDisconnecting => 'Disconnecting';

  @override
  String get terminalLifecycleIdle => 'Idle';

  @override
  String get forwardingDialogTitle => 'Port Forwarding';

  @override
  String get forwardingLocalTitle => 'Local';

  @override
  String get forwardingLocalSubtitle =>
      'Expose a remote service on this device.';

  @override
  String get forwardingRemoteTitle => 'Remote';

  @override
  String get forwardingRemoteSubtitle =>
      'Expose a local service on the remote host.';

  @override
  String get forwardingSocksTitle => 'SOCKS Proxy';

  @override
  String get forwardingSocksSubtitle =>
      'Start a local dynamic proxy for this SSH session.';

  @override
  String get forwardingLocalPortLabel => 'Local port';

  @override
  String get forwardingRemoteHostLabel => 'Remote host';

  @override
  String get forwardingRemotePortLabel => 'Remote port';

  @override
  String get forwardingBindHostLabel => 'Bind host';

  @override
  String get forwardingBindPortLabel => 'Bind port';

  @override
  String get forwardingLocalHostLabel => 'Local host';

  @override
  String get forwardingLocalValidationError =>
      'Ports must be 1-65535 and remote host is required.';

  @override
  String get forwardingRemoteValidationError =>
      'Bind host, local host, and ports must be valid.';

  @override
  String get forwardingDynamicValidationError =>
      'Bind host and port must be valid.';

  @override
  String get forwardingLocalStartedSnack => 'Local port forward started.';

  @override
  String get forwardingLocalStartFailedSnack =>
      'Local port forward could not start.';

  @override
  String get forwardingLocalStoppedSnack => 'Local port forward stopped.';

  @override
  String get forwardingLocalStopFailedSnack =>
      'Local port forward could not stop.';

  @override
  String get forwardingRemoteStartedSnack => 'Remote port forward started.';

  @override
  String get forwardingRemoteStartFailedSnack =>
      'Remote port forward could not start.';

  @override
  String get forwardingRemoteStoppedSnack => 'Remote port forward stopped.';

  @override
  String get forwardingRemoteStopFailedSnack =>
      'Remote port forward could not stop.';

  @override
  String get forwardingSocksStartedSnack => 'SOCKS proxy started.';

  @override
  String get forwardingSocksStartFailedSnack => 'SOCKS proxy could not start.';

  @override
  String get forwardingSocksStoppedSnack => 'SOCKS proxy stopped.';

  @override
  String get forwardingSocksStopFailedSnack => 'SOCKS proxy could not stop.';

  @override
  String get vaultCreateTitle => 'Create Vault';

  @override
  String get vaultUnlockTitle => 'Unlock Vault';

  @override
  String get vaultCreateSubtitle =>
      'Use a strong passphrase for hosts and keys.';

  @override
  String get vaultUnlockSubtitle =>
      'Enter your passphrase to decrypt your workspace.';

  @override
  String get vaultNewPassphraseLabel => 'New passphrase';

  @override
  String get vaultPassphraseLabel => 'Passphrase';

  @override
  String get vaultCreateAction => 'Create Vault';

  @override
  String get vaultCreateICloudVaultExistsTitle =>
      'An iCloud vault already exists';

  @override
  String get vaultCreateICloudVaultExistsBody =>
      'You can restore the existing vault by unlocking it with its own passphrase, or create a brand-new vault. Creating a new vault replaces the sync data stored in iCloud.';

  @override
  String get vaultCreateRestoreICloudVaultAction => 'Restore iCloud Vault';

  @override
  String get vaultCreateNewAnywayAction => 'Create New Vault Anyway';

  @override
  String get vaultCreateReplaceICloudConfirmTitle =>
      'Replace iCloud sync data?';

  @override
  String get vaultCreateReplaceICloudConfirmBody =>
      'The new vault replaces the Serlink sync data already stored in iCloud. This cannot be undone.';

  @override
  String get vaultUnlockAction => 'Unlock';

  @override
  String get vaultUnlockWithDeviceAction => 'Use biometrics';

  @override
  String get vaultUseRecoveryCodeAction => 'Use recovery code';

  @override
  String get vaultPassphraseRequired => 'Enter a vault passphrase to continue.';

  @override
  String get vaultInvalidPassphraseError =>
      'Passphrase did not unlock the vault.';

  @override
  String get vaultBackupMissingVaultError =>
      'Create or unlock a vault before exporting a backup.';

  @override
  String vaultOperationFailedError(String detail) {
    return 'Vault operation failed: $detail';
  }

  @override
  String vaultRecoveryFailedError(String detail) {
    return 'Vault recovery failed: $detail';
  }

  @override
  String get vaultDatabaseUnreadableError =>
      'The local Serlink database could not be read or restored.';

  @override
  String get appProfileLockedError =>
      'This Serlink profile is already open in another window.';

  @override
  String get vaultInvalidRecoveryKeyError =>
      'Recovery key did not unlock the vault.';

  @override
  String get vaultInvalidRecoveryKeyFormatError =>
      'Recovery key format is not supported.';

  @override
  String get vaultLocalUnlockNotEnabledError =>
      'Biometric vault unlock is not enabled on this device.';

  @override
  String get vaultLocalUnlockFailedError =>
      'Biometric unlock failed. Use the vault passphrase.';

  @override
  String get vaultLocalUnlockUnavailableError =>
      'Biometric authentication is not available on this device.';

  @override
  String get vaultEmptyPassphraseError => 'Vault passphrase cannot be empty.';

  @override
  String get vaultRecoveryKeyTitle => 'Recovery Key';

  @override
  String get vaultRecoveryKeySaveInstruction =>
      'Save this key before continuing.';

  @override
  String get vaultRecoveryKeyWarningTitle => 'Save this key now';

  @override
  String get vaultRecoveryKeyWarningBody =>
      'This key is shown only once. If it is lost, Serlink cannot retrieve it for you.';

  @override
  String get vaultCopyRecoveryKeyAction => 'Copy Recovery Key';

  @override
  String get vaultRecoveryKeySavedAction => 'I have saved it';

  @override
  String get vaultRecoveryTitle => 'Vault recovery';

  @override
  String get vaultRecoveryBody => 'Vault recovery tools are available.';

  @override
  String get vaultRecoveryLocalDataTitle => 'Local vault data is damaged';

  @override
  String get vaultRecoveryLocalDataBody =>
      'Serlink cannot read the vault data stored on this device. You can usually recover it from the automatic backup or a backup file.';

  @override
  String get vaultRecoveryCloudSyncTitle => 'Cloud sync data needs repair';

  @override
  String get vaultRecoveryCloudSyncBody =>
      'The vault data on this device is not affected. Open Settings → Sync to repair the cloud sync data.';

  @override
  String get vaultRecoveryRecordsDamagedTitle =>
      'Some vault records are damaged';

  @override
  String vaultRecoveryRecordsDamagedBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# encrypted records could not be read. Quarantine them to keep using the rest of the vault.',
      one: '# encrypted record could not be read. Quarantine it to keep using the rest of the vault.',
    );
    return '$_temp0';
  }

  @override
  String get vaultRecoveryImportBackupAction => 'Import backup file';

  @override
  String get vaultRecoveryViewDetailsAction => 'View details';

  @override
  String get vaultRecoveryHideDetailsAction => 'Hide details';

  @override
  String get vaultRestoreLatestBackupAction => 'Restore from automatic backup';

  @override
  String get vaultQuarantineRecordsAction => 'Quarantine corrupt records';

  @override
  String get vaultCorruptRecordsQuarantinedSnack =>
      'Corrupt records quarantined.';

  @override
  String get vaultResetTitle => 'Reset Vault';

  @override
  String get vaultRecoveryCodeTitle => 'Recovery Code';

  @override
  String get vaultResetSubtitle =>
      'Reset only if you cannot unlock this vault with your passphrase or recovery code.';

  @override
  String get vaultRecoveryCodeSubtitle =>
      'Enter your recovery code to unlock this vault.';

  @override
  String get vaultRecoveryCodeLabel => 'Recovery code';

  @override
  String get vaultRecoveryCodeHelper => 'Paste the full recovery code.';

  @override
  String get vaultResetVaultAction => 'Reset vault';

  @override
  String get vaultResetPermanentlyAction => 'Reset Vault Permanently';

  @override
  String get vaultRecoveryCodeRequired => 'Enter a recovery code to continue.';

  @override
  String vaultResetTypePhraseError(String phrase) {
    return 'Type $phrase to confirm reset.';
  }

  @override
  String vaultResetTypePhraseLabel(String phrase) {
    return 'Type $phrase';
  }

  @override
  String get vaultResetPhraseHelper =>
      'The phrase is case-sensitive and required to reset.';

  @override
  String get vaultResetWarningTitle => 'This is permanent on this device';

  @override
  String get vaultResetWarningRecords =>
      'Encrypted hosts, identities, snippets, transfer history, sync settings, and recovery data will be deleted.';

  @override
  String get vaultResetWarningSyncedDevices =>
      'If this vault is synced, other devices using the same synced vault will also be reset and cleared.';

  @override
  String get vaultResetWarningSecrets =>
      'Reset does not recover your passphrase or reveal existing secrets.';

  @override
  String get vaultResetWarningBackup =>
      'You will need a backup or a new vault before continuing.';

  @override
  String get credentialEditTitle => 'Edit Credential';

  @override
  String get credentialAddTitle => 'Add Credential';

  @override
  String get hostAddCredentialAction => 'Add credential';

  @override
  String get credentialLoadingSecretSemantics => 'Loading credential secret';

  @override
  String get credentialNameLabel => 'Credential name';

  @override
  String get credentialUsernameHintLabel => 'Username';

  @override
  String get credentialPasswordLabel => 'Password';

  @override
  String get credentialKeyboardResponsesLabel => 'Keyboard responses';

  @override
  String get credentialKeyboardResponsesHelper => 'One response per line.';

  @override
  String get credentialNoSecretMaterial =>
      'This credential has no stored secret material.';

  @override
  String get credentialSecretLoadFailed =>
      'Credential secret could not be loaded.';

  @override
  String get credentialSaveFailed => 'Credential could not be saved.';

  @override
  String get credentialSshPrivateKeyTypeLabel => 'SSH Private Key';

  @override
  String get credentialOpenSshCertificateTypeLabel => 'OpenSSH Certificate';

  @override
  String get credentialCertificateLabel => 'Certificate';

  @override
  String get credentialImportCertificateTooltip => 'Import certificate';

  @override
  String get syncConflictReviewDialogTitle => 'Review sync conflicts';

  @override
  String get syncConflictApplying => 'Applying';

  @override
  String get syncConflictApplyMergeAction => 'Apply merge';

  @override
  String get syncConflictLocalLabel => 'Local';

  @override
  String get syncConflictRemoteLabel => 'Remote';

  @override
  String get syncConflictUnsupportedBody =>
      'This record type currently requires whole-record resolution. Use the existing local or remote action for this conflict.';

  @override
  String syncConflictFieldCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fields differ',
      one: '1 field differs',
    );
    return '$_temp0';
  }

  @override
  String get sftpParentFolderTooltip => 'Go to parent folder';

  @override
  String get sftpSearchPlaceholder => 'Search files';

  @override
  String get sftpHideHiddenFilesTooltip => 'Hide hidden files';

  @override
  String get sftpShowHiddenFilesTooltip => 'Show hidden files';

  @override
  String get sftpOpenTerminalTooltip => 'Open terminal tab';

  @override
  String get sftpUploadFileAction => 'Upload file';

  @override
  String get sftpUploadFolderAction => 'Upload folder';

  @override
  String get sftpNewFolderTooltip => 'New folder';

  @override
  String get sftpRefreshTooltip => 'Refresh';

  @override
  String get sftpWaitingTitle => 'SFTP';

  @override
  String get sftpWaitingBody => 'Waiting for the SFTP connection.';

  @override
  String get sftpStartFolderTitle => 'SFTP Start Folder';

  @override
  String sftpStartFolderBody(String path) {
    return 'Serlink could not list $path. Choose a folder this account can access.';
  }

  @override
  String get sftpErrorTitle => 'SFTP Error';

  @override
  String get sftpEmptyFolderTitle => 'Empty Folder';

  @override
  String get sftpNoEntriesFilter => 'No entries match the current filter.';

  @override
  String get sftpHiddenOnly =>
      'This remote directory only contains hidden entries.';

  @override
  String get sftpNoVisible => 'This remote directory has no visible entries.';

  @override
  String get sftpDirectoryLabel => 'Directory';

  @override
  String get sftpFileLabel => 'File';

  @override
  String get sftpSymlinkLabel => 'Symlink';

  @override
  String get sftpUnknownLabel => 'Unknown';

  @override
  String get sftpNewFolderTitle => 'New Folder';

  @override
  String get sftpFolderNameLabel => 'Folder name';

  @override
  String get sftpFolderCreatedSnack => 'Folder created.';

  @override
  String get sftpSelectedFileNoPathSnack => 'Selected file has no local path.';

  @override
  String get sftpUploadQueuedSnack => 'Upload queued.';

  @override
  String get sftpFolderUploadQueuedSnack => 'Folder upload queued.';

  @override
  String get sftpFolderDownloadQueuedSnack => 'Folder download queued.';

  @override
  String get openExternalAction => 'Open in…';

  @override
  String get sftpPreviewUnavailable => 'Preview unavailable';

  @override
  String get sftpExternalOpenBody =>
      'Download this file to open it with another app.';

  @override
  String get sftpDownloadAndOpenAction => 'Download and open';

  @override
  String get sftpDownloadFailedSnack => 'Download failed. Try again.';

  @override
  String get sftpDownloadQueuedSnack => 'Download queued.';

  @override
  String get sftpMergeRemoteFolderTitle => 'Merge remote folder?';

  @override
  String get sftpReplaceRemoteFileTitle => 'Replace remote file?';

  @override
  String sftpRemoteExistsOverwriteBody(String path) {
    return '$path already exists on the server. Matching files may be overwritten.';
  }

  @override
  String sftpRemoteExistsBody(String path) {
    return '$path already exists on the server.';
  }

  @override
  String get sftpMergeLocalFolderTitle => 'Merge local folder?';

  @override
  String get sftpReplaceLocalFileTitle => 'Replace local file?';

  @override
  String sftpLocalExistsOverwriteBody(String path) {
    return '$path already exists on this device. Matching files may be overwritten.';
  }

  @override
  String sftpLocalExistsBody(String path) {
    return '$path already exists on this device.';
  }

  @override
  String get sftpNewNameLabel => 'New name';

  @override
  String get sftpTargetPathLabel => 'Target path';

  @override
  String get sftpTargetExistsSnack => 'Target path already exists.';

  @override
  String get sftpEntryRenamedSnack => 'Entry renamed.';

  @override
  String get sftpEntryMovedSnack => 'Entry moved.';

  @override
  String get sftpChangePermissionsTitle => 'Change permissions';

  @override
  String get sftpOctalPermissionsLabel => 'Permissions (octal or symbolic)';

  @override
  String get sftpPermissionsOctalError =>
      'Permissions must be octal, like 0644, or symbolic, like rw-r--r--.';

  @override
  String get sftpPermissionsUpdatedSnack => 'Permissions updated.';

  @override
  String sftpDeleteEntryTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get sftpDeleteDirectoryBody =>
      'This deletes the remote directory and its contents.';

  @override
  String get sftpDeleteFileBody => 'This deletes the remote file.';

  @override
  String get sftpEntryDeletedSnack => 'Entry deleted.';

  @override
  String get sftpFileSavedSnack => 'File saved.';

  @override
  String get remoteFileDiscardTitle => 'Discard changes?';

  @override
  String get remoteFileDiscardBody =>
      'Your edits have not been saved. Discard them and download the remote file to open with another app?';

  @override
  String get remoteFileDiscardAndOpenAction => 'Discard and open';

  @override
  String remoteFilePreviewLimited(String bytes) {
    return 'Preview limited to $bytes.';
  }

  @override
  String get sftpDefaultDirectoryDialogTitle => 'Choose SFTP Start Folder';

  @override
  String sftpDefaultDirectoryFailedMessage(String path, String reason) {
    return '$path could not be listed. $reason';
  }

  @override
  String get sftpStartFolderLabel => 'Start folder';

  @override
  String get sftpStartFolderHint => '/home/user';

  @override
  String get sftpAbsolutePathError => 'Enter an absolute remote path.';

  @override
  String get transferDeleteMenu => 'Delete transfer';

  @override
  String transferEtaLeft(String time) {
    return '$time left';
  }

  @override
  String get transferClearTitle => 'Clear transfers?';

  @override
  String transferClearBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count transfer records from history.',
      one: 'Remove 1 transfer record from history.',
    );
    return '$_temp0';
  }

  @override
  String transferClearActiveBody(num count, num activeCount) {
    return 'Remove $count transfer records from history and cancel $activeCount active transfers.';
  }

  @override
  String get transferClearedSnack => 'Transfers cleared.';

  @override
  String get transferRemoveLocalFailedSnack =>
      'Transfer removed, but the local file could not be deleted.';

  @override
  String get transferAndLocalDeletedSnack => 'Transfer and local file deleted.';

  @override
  String get transferDeletedSnack => 'Transfer deleted.';

  @override
  String get transferCompletedMissingSnack =>
      'Completed item is no longer available locally.';

  @override
  String get transferOpenFailedSnack => 'Completed item could not be opened.';

  @override
  String get transferDeleteTitle => 'Delete transfer?';

  @override
  String transferDeleteLocalBody(String kind, String path) {
    return 'A local $kind still exists at $path. Remove the transfer only, or also delete the local $kind?';
  }

  @override
  String get transferRemoveOnlyAction => 'Remove transfer';

  @override
  String transferDeleteLocalTooAction(String kind) {
    return 'Delete $kind too';
  }

  @override
  String transferMachineFrom(String name) {
    return 'From $name';
  }

  @override
  String transferMachineTo(String name) {
    return 'To $name';
  }

  @override
  String get transferRemoteMachineFallback => 'Remote machine';

  @override
  String get transferFolderKind => 'folder';

  @override
  String get transferLinkKind => 'link';

  @override
  String get transferFileKind => 'file';

  @override
  String transferBytesTransferred(String bytes) {
    return '$bytes transferred';
  }

  @override
  String get transferStateQueued => 'queued';

  @override
  String get transferStateRunning => 'running';

  @override
  String get transferStatePaused => 'paused';

  @override
  String get transferStateCompleted => 'completed';

  @override
  String get transferStateFailed => 'failed';

  @override
  String get transferStateCanceled => 'canceled';

  @override
  String get dataExchangeLockedSubtitle =>
      'Unlock the vault to use this action.';

  @override
  String get dataExchangeTitle => 'Import / Export';

  @override
  String get dataExchangeSubtitle =>
      'Backups stay available anytime. Host, identity, and SSH data require an unlocked vault.';

  @override
  String get dataExchangeExportSection => 'Export';

  @override
  String get dataExchangeImportSection => 'Import';

  @override
  String get dataExchangeExportBackupTitle => 'Export encrypted backup';

  @override
  String get dataExchangeExportBackupSubtitle =>
      'Encrypted vault records and header.';

  @override
  String get dataExchangeExportDiagnosticBundleTitle =>
      'Export diagnostic logs';

  @override
  String get dataExchangeExportDiagnosticBundleSubtitle =>
      'Redacted runtime details and failure clues.';

  @override
  String get dataExchangeExportHostMetadataTitle => 'Export host metadata';

  @override
  String get dataExchangeExportHostMetadataSubtitle =>
      'Host names, addresses, tags, and options.';

  @override
  String get dataExchangeExportOpenSshConfigTitle => 'Export OpenSSH config';

  @override
  String get dataExchangeExportOpenSshConfigSubtitle =>
      'Selected hosts as an OpenSSH config.';

  @override
  String get dataExchangeExportIdentityMetadataTitle =>
      'Export identity metadata';

  @override
  String get dataExchangeExportIdentityMetadataSubtitle =>
      'Display names, hints, and public fingerprints.';

  @override
  String get dataExchangeImportBackupTitle => 'Import encrypted backup';

  @override
  String get dataExchangeImportBackupSubtitle =>
      'Merge records from a Serlink backup.';

  @override
  String get dataExchangeImportOpenSshConfigTitle => 'Import OpenSSH config';

  @override
  String get dataExchangeImportOpenSshConfigSubtitle =>
      'Create hosts from an ssh config file.';

  @override
  String get dataExchangeImportKnownHostsTitle => 'Import known_hosts';

  @override
  String get dataExchangeImportKnownHostsSubtitle =>
      'Add fingerprints for existing hosts.';

  @override
  String get dataExchangeImportOpenSshCertificateTitle =>
      'Import OpenSSH certificate';

  @override
  String get dataExchangeImportOpenSshCertificateSubtitle =>
      'Create an identity from key and certificate.';

  @override
  String get exportVaultBackupTitle => 'Export encrypted backup?';

  @override
  String get exportVaultBackupBody =>
      'The backup contains your encrypted vault data. Keep it private.';

  @override
  String get backupExportedSnack => 'Encrypted backup exported.';

  @override
  String get noHostsAvailableExportSnack => 'No hosts are available to export.';

  @override
  String get exportHostMetadataTitle => 'Export host metadata?';

  @override
  String get exportHostMetadataBody =>
      'Exports host names, addresses, usernames, tags, jump host links, and connection options. Credentials and private key material are excluded.';

  @override
  String get hostMetadataExportedSnack => 'Host metadata exported.';

  @override
  String get hostMetadataExportFailedSnack =>
      'Host metadata could not be exported.';

  @override
  String get exportOpenSshConfigTitle => 'Export OpenSSH config?';

  @override
  String get exportOpenSshConfigBody =>
      'Exports selected hosts and any required jump hosts as an OpenSSH config. Credentials and private key material are excluded.';

  @override
  String get openSshConfigExportedSnack => 'OpenSSH config exported.';

  @override
  String get exportIdentityMetadataTitle => 'Export identity metadata?';

  @override
  String get identityMetadataExportedSnack => 'Identity metadata exported.';

  @override
  String get exportDiagnosticBundleTitle => 'Export diagnostic logs?';

  @override
  String get exportDiagnosticBundleBody =>
      'Diagnostic logs are redacted and exclude terminal output, commands, hosts, usernames, paths, credentials, and private keys.';

  @override
  String get diagnosticBundleExportedSnack => 'Diagnostic logs exported.';

  @override
  String get backupOperationFailed => 'Backup operation failed.';

  @override
  String get diagnosticExportFailed => 'Diagnostic logs could not be exported.';

  @override
  String get openSshConfigExportFailed =>
      'OpenSSH config could not be exported.';

  @override
  String get identityMetadataExportFailed =>
      'Identity metadata could not be exported.';

  @override
  String get importFailed => 'Import failed.';

  @override
  String get importEncryptedBackupTitle => 'Import encrypted backup?';

  @override
  String get importEncryptedBackupBody =>
      'This replaces the vault data on this device and merges encrypted records from the selected backup.';

  @override
  String get backupImportedSnack => 'Encrypted backup imported.';

  @override
  String get noImportableOpenSshHostsSnack =>
      'No importable OpenSSH hosts found.';

  @override
  String openSshHostsImportedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count hosts.',
      one: 'Imported 1 host.',
    );
    return '$_temp0';
  }

  @override
  String openSshHostsImportedSkippedSnack(num count, num skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count hosts, skipped $skipped.',
      one: 'Imported 1 host, skipped $skipped.',
    );
    return '$_temp0';
  }

  @override
  String get importKnownHostsTitle => 'Import known_hosts?';

  @override
  String get importKnownHostsBody =>
      'Serlink will import fingerprints that match existing hosts by hostname and port. Hostnames and fingerprints are stored as encrypted vault records.';

  @override
  String knownHostsImportedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count fingerprints.',
      one: 'Imported 1 fingerprint.',
    );
    return '$_temp0';
  }

  @override
  String knownHostsImportedUnmatchedSnack(num count, num unmatched) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count fingerprints, $unmatched unmatched.',
      one: 'Imported 1 fingerprint, $unmatched unmatched.',
    );
    return '$_temp0';
  }

  @override
  String identityImportedSnack(String name) {
    return 'Imported $name.';
  }

  @override
  String get importOpenSshConfigTitle => 'Import OpenSSH config?';

  @override
  String openSshConfigHostsReady(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hosts ready to import.',
      one: '1 host ready to import.',
    );
    return '$_temp0';
  }

  @override
  String openSshConfigHostsReadySkipped(num count, num skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hosts ready to import, $skipped skipped.',
      one: '1 host ready to import, $skipped skipped.',
    );
    return '$_temp0';
  }

  @override
  String get importWarningsTitle => 'Import warnings';

  @override
  String moreWarnings(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more warnings.',
      one: '1 more warning.',
    );
    return '$_temp0';
  }

  @override
  String certificateDefaultName(String comment) {
    return 'Certificate $comment';
  }

  @override
  String get importOpenSshCertificateTitle => 'Import OpenSSH certificate?';

  @override
  String get importAlgorithmLabel => 'Algorithm';

  @override
  String get importCommentLabel => 'Comment';

  @override
  String get passphraseWhitespaceError =>
      'Passphrase cannot have leading or trailing spaces.';

  @override
  String get exportFieldHostnames => 'hostnames';

  @override
  String get exportFieldUsernames => 'usernames';

  @override
  String get exportFieldPorts => 'ports';

  @override
  String get exportFieldJumpHostAliases => 'jump host aliases';

  @override
  String get exportFieldConnectionSettings => 'connection settings';

  @override
  String get exportFieldDisplayNames => 'display names';

  @override
  String get exportFieldUsernameHints => 'username hints';

  @override
  String get exportFieldPublicKeyFingerprints => 'public key fingerprints';

  @override
  String get exportFieldCertificatePrincipals => 'certificate principals';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get selectAction => 'Select';

  @override
  String get searchAction => 'Search';

  @override
  String get settingsMcpGuardTitle => 'Command protection';

  @override
  String get settingsMcpGuardLocal => 'Local rules';

  @override
  String settingsMcpGuardEnabled(String model) {
    return 'Local rules + $model';
  }

  @override
  String get settingsMcpGuardLoading => 'Loading protection settings…';

  @override
  String get settingsMcpGuardUnavailable => 'Protection settings unavailable';

  @override
  String get settingsMcpGuardConfigure => 'Configure';

  @override
  String get settingsMcpGuardDialogTitle => 'Model command protection';

  @override
  String get settingsMcpGuardDescription =>
      'Complete commands are sent to the selected provider and may contain secrets or personal data. Data retention follows its terms. Host records, stored SSH credentials and terminal output are not attached. API keys stay in device secure storage, are sent only for authentication, and are excluded from vault sync and backups.';

  @override
  String get settingsMcpGuardInputHint =>
      'Agents must submit complete commands. Partial input, history controls and bare Enter are blocked; Ctrl-C remains available.';

  @override
  String get settingsMcpGuardEnable => 'Review terminal commands';

  @override
  String get settingsMcpGuardModel => 'Model';

  @override
  String get settingsMcpGuardApiKey => 'API key / token';

  @override
  String get settingsMcpGuardKeySaved => 'Key saved; leave blank to keep it';

  @override
  String get settingsMcpGuardKeyHint => 'Enter a key for this provider';

  @override
  String get settingsMcpGuardRemoveKey =>
      'Remove key and disable model protection';

  @override
  String get settingsMcpGuardInvalid =>
      'Check the model, connection settings and required API key.';

  @override
  String get settingsMcpGuardSaveFailed =>
      'Could not save protection settings. Please retry.';

  @override
  String get settingsMcpStrictPrivacy => 'Strict host privacy';

  @override
  String get settingsMcpStrictPrivacyDescription =>
      'Off by default: after discovery consent, agents can read host addresses and other connection settings. When enabled, discovery returns only display names and IDs. Startup commands and stored credentials are excluded. Authorized terminal output and files may contain sensitive data.';

  @override
  String get settingsMcpPrivacyUnavailable =>
      'Host privacy settings are unavailable. Host metadata access is blocked.';

  @override
  String get demoBanner => 'Demo mode: simulated terminal and remote files';

  @override
  String get demoGuideTitle => 'Demo help';

  @override
  String get demoGuide =>
      'Open Review Sandbox from Hosts, then explore Terminal and SFTP. Try help, ls, cat README.txt, mkdir and echo. SFTP edits share the simulated filesystem with the terminal. Native file pickers allow actual upload/download of disposable local files. Hosts, Snippets, Transfers and Credentials contain example data.\n\nReset restores the examples. Exit discards this demo workspace and returns to your own vault.\n\nFor real SSH/SFTP and port forwarding, exit this demo, create or unlock a local vault, add a password credential and host using the private connection details in App Review Information, verify the supplied SSH host-key fingerprint, then connect. Cloud sync and MCP use normal mode; the offline demo does not contact those services.';

  @override
  String get demoReset => 'Reset demo';

  @override
  String get demoExit => 'Exit demo';

  @override
  String get demoLoadFailed =>
      'Could not prepare the demo. Reset to try again.';

  @override
  String get mcpApprovalReviewDetails =>
      'Open Serlink to review the complete command.';

  @override
  String get mcpApprovalDetailsAction => 'View details';

  @override
  String get mcpApprovalNotificationsTitle => 'Approval notifications';

  @override
  String get mcpApprovalNotificationsEnabled =>
      'You can approve from system notifications.';

  @override
  String get mcpApprovalNotificationsNotAsked =>
      'Allow notifications to approve requests without switching apps';

  @override
  String get mcpApprovalNotificationsDenied =>
      'Notifications are off. Approve in Serlink.';

  @override
  String get mcpApprovalNotificationsUnavailable => 'Approve inside Serlink';

  @override
  String get mcpApprovalEnableAction => 'Enable';

  @override
  String get mcpApprovalSystemSettingsAction => 'System settings';

  @override
  String get mcpApprovalWaitHint =>
      'Long commands open in Serlink for review. Configure the command approval timeout below.';

  @override
  String get securityAgentDiscoveryTitle => 'Share connection information';

  @override
  String securityAgentDiscoveryBody(String client) {
    return '$client wants to discover your saved hosts and active remote connections.';
  }

  @override
  String get securityAgentDiscoveryStrict =>
      'Share display names, IDs and connection states only. Addresses, usernames and startup commands are excluded. This does not grant terminal or file access.';

  @override
  String get securityAgentDiscoveryFull =>
      'Share host addresses, usernames, tags, remote paths, routing and connection settings, plus active connection names, IDs and states. Startup commands and stored credentials are excluded. This does not grant terminal or file access.';

  @override
  String get securityAgentSharingWarning =>
      'The agent may send shared data to its AI provider under its own settings and policies. Terminal output and files may contain secrets or personal data. Allow only an agent you trust. You can revoke this permission in Settings > Agent access; it expires when Serlink quits.';

  @override
  String securityAgentAttachBody(String client, String host) {
    return '$client wants to read and control an existing connection to $host.';
  }

  @override
  String get securityAgentAttachWarning =>
      'This allows reading the existing terminal buffer and future output, running commands, listing remote files and downloading files on this connection. Closing agent access leaves your connection open.';

  @override
  String securityAgentSessionIdLabel(String id) {
    return 'Connection ID: $id';
  }

  @override
  String get settingsMcpDiscoveryGrant => 'Host and connection discovery';

  @override
  String get settingsMcpExistingConnectionGrant => 'Existing connection';

  @override
  String get settingsMcpGuardSharingConsent =>
      'Allow sharing full commands for risk checks';

  @override
  String get settingsMcpGuardConsentRequired =>
      'Agree to command sharing before enabling model protection.';

  @override
  String get settingsMcpGuardPrivacyPolicy => 'Data & privacy';

  @override
  String get settingsMcpSftpTitle => 'SFTP approval';

  @override
  String get settingsMcpSftpStandard => 'Standard';

  @override
  String get settingsMcpSftpStandardHint =>
      'Ask before uploads, text previews and file changes. Listing, downloads and checksums need no prompt.';

  @override
  String get settingsMcpSftpBypass => 'Bypass';

  @override
  String get settingsMcpSftpBypassHint =>
      'Authorized agents can upload local files and read, overwrite, delete or change permissions on remote files without a prompt or model review. Host restrictions and system credential read blocks still apply.';

  @override
  String get settingsMcpSftpModel => 'Automatic model review';

  @override
  String get settingsMcpSftpModelHint =>
      'The model checks each SFTP operation, including listings, downloads and checksums. Only a safe decision allows it to proceed.';

  @override
  String get settingsMcpSftpSharing =>
      'Allow Serlink to send operation details, local and remote paths, directory entry names, sizes and permissions to this model. Paths can contain private information. File contents, text to write and host records are excluded.';

  @override
  String get settingsMcpSftpConfigure =>
      'SFTP uses the model configured here. You can leave command protection off.';

  @override
  String get settingsMcpSftpRenew =>
      'SFTP operations are blocked. Check the model settings and confirm sharing again.';

  @override
  String get settingsMcpSftpUnavailable =>
      'Could not load or save SFTP approval settings.';

  @override
  String get settingsMcpBypassTitle => 'Bypass command approval';

  @override
  String get settingsMcpBypassDescription =>
      'Run commands and scripts automatically. Serlink blocks detected system credential reads and asks before actions that could damage the system or cut off access.';

  @override
  String get settingsMcpBypassUnavailable =>
      'Command approval settings could not be loaded or saved';

  @override
  String get settingsMcpGuardSummary =>
      'Checks complete agent commands in addition to local rules.';

  @override
  String get settingsMcpGuardProvider => 'Provider';

  @override
  String get settingsMcpGuardLocalProvider => 'Local / self-hosted';

  @override
  String get settingsMcpGuardAccountId => 'Cloudflare account ID';

  @override
  String get settingsMcpGuardEndpoint => 'Inference URL';

  @override
  String get settingsMcpGuardOptionalKey => 'API key (optional)';

  @override
  String get settingsMcpGuardLocalHint =>
      'System One endpoint. HTTP is unencrypted.';

  @override
  String get settingsMcpGuardLocalDescription =>
      'Complete commands are sent to the configured address. Use a service you trust; its operator controls data retention. Host records, stored SSH credentials and terminal output are not attached. Settings and keys stay on this device and are excluded from vault sync and backups.';

  @override
  String get settingsMcpGuardProviderTerms => 'View provider terms';

  @override
  String get securityAgentSessionScope =>
      'Allow ordinary commands and scripts on this connection until it is released. Detected deletion and destructive operations still require confirmation.';

  @override
  String get securityAgentAllowTaskAction => 'Allow Project Task';

  @override
  String securityAgentTaskScope(String directory) {
    return 'For this connection and session, allow recognized queries and file creation or replacement in $directory. Deletion, hidden paths and arbitrary scripts still require review. Use only with trusted projects: remote symbolic links may point outside this directory.';
  }

  @override
  String securityAgentCommandJobContext(String directory) {
    return 'Runs in a separate sh process in $directory';
  }

  @override
  String get agentContinueUpload =>
      'Check existing remote bytes against this file and append only the missing bytes. The transfer stops if the prefix differs.';

  @override
  String get agentActivityTitle => 'Agent activity';

  @override
  String get agentActivityNotice =>
      'This device encrypts tool status and job results. Activity excludes command text, output and paths.';

  @override
  String get agentActivityCommand => 'Command';

  @override
  String get agentActivityBatch => 'Batch';

  @override
  String get agentActivityReturned => 'Response returned';

  @override
  String get agentActivityPartial => 'Partially queued';

  @override
  String get agentActivityDispatched => 'Dispatch ended';

  @override
  String get agentActivityEmpty => 'No activity yet';

  @override
  String get agentActivityOlder => 'Older entries';

  @override
  String get agentActivityNewer => 'Newer entries';

  @override
  String get agentActivityClear => 'Clear activity history';

  @override
  String get agentActivityConfirm =>
      'Remove local activity and saved job results? Active work and transfer history are kept.';

  @override
  String get agentActivityUnknown => 'Status unknown';

  @override
  String get agentActivityExit => 'Exit code';

  @override
  String get agentActivityIncomplete => 'Some activity may be missing.';

  @override
  String get agentOpSnippetList => 'Share snippet names and tags';

  @override
  String get agentOpSnippetRead => 'Share the full snippet with the agent';

  @override
  String get agentOpSnippetCreate => 'Save a new snippet';

  @override
  String get agentOpSnippetUpdate => 'Replace a snippet';

  @override
  String get agentOpSnippetDelete => 'Delete a snippet';

  @override
  String get agentOpFileRead => 'Share remote text with the agent';

  @override
  String get agentOpFileWrite => 'Write text and replace any existing file';

  @override
  String get agentOpFileMkdir => 'Create a remote directory';

  @override
  String get agentOpFileRename => 'Rename or replace a remote file';

  @override
  String get agentOpFileChmod => 'Change remote permissions';

  @override
  String get agentOpFileDelete => 'Delete a remote file';

  @override
  String get agentOpFileRmdir => 'Remove an empty remote directory';

  @override
  String get agentOpForward => 'Forward a local loopback port to this server';

  @override
  String get agentOpReconnect => 'Reconnect this session';

  @override
  String get agentScopeTitle => 'Host access';

  @override
  String get agentScopeAll => 'All current and future hosts';

  @override
  String get agentScopeLimited => 'Selected hosts only';

  @override
  String get agentScopeNotice =>
      'Saving ends this agent’s control of current sessions and cancels its active work. Connections stay open.';

  @override
  String get agentOpBatch => 'Review the command and target servers';

  @override
  String get agentOpTree =>
      'Upload this directory and all listed contents, including hidden files. Matching remote files will be replaced.';

  @override
  String get agentOpReview => 'Review this one-time request in Serlink.';

  @override
  String get securityAgentUploadTitle => 'Agent upload request';

  @override
  String securityAgentUploadBody(String clientName, String hostName) {
    return '$clientName wants to upload local content to $hostName.';
  }

  @override
  String get securityAgentUploadSource => 'Local source';

  @override
  String get securityAgentUploadDestination => 'Remote destination';

  @override
  String securityAgentUploadSize(int bytes) {
    return 'Size: $bytes bytes';
  }

  @override
  String get securityAgentUploadWarning =>
      'This sends the file to the remote host and replaces any existing file at the destination. Approve only files you intend to share.';

  @override
  String get settingsMcpAgentsScanning => 'Scanning installed agents…';

  @override
  String get settingsMcpGlobalSkillTitle => 'Global skill';

  @override
  String get settingsMcpGlobalSkillsHint =>
      'Serlink installs and updates its skill globally when MCP starts. Customized copies are kept; replacing one saves a backup. Restart the agent if the skill does not appear.';

  @override
  String get settingsMcpSkillNotInstalled => 'Not installed';

  @override
  String get settingsMcpSkillOutdated => 'Update available';

  @override
  String get settingsMcpSkillConflict => 'Customized skill kept';

  @override
  String get settingsMcpSkillUnavailable => 'Cannot access skill';

  @override
  String get settingsMcpSkillReplace => 'Replace skill';

  @override
  String settingsMcpSkillInstalled(String agent) {
    return 'Global skill installed for $agent';
  }

  @override
  String get securityAgentClientAccessTitle => 'Remember agent access';

  @override
  String securityAgentClientAccessBody(String client) {
    return 'Allow $client to use Serlink on this device?';
  }

  @override
  String get securityAgentClientAccessScope =>
      'This grants access to discover hosts under the current privacy setting, open terminal and SFTP sessions, and control existing connections, including their terminal history, on all hosts. Command and SFTP operations follow your approval settings.';

  @override
  String get securityAgentClientAccessRemember =>
      'Access is remembered across app restarts for clients using this name on this device. Revoke it anytime in Settings → Agent access.';

  @override
  String get securityAgentRememberAction => 'Allow and remember';

  @override
  String get settingsMcpRememberedClient =>
      'Access to all hosts and connections is saved on this device.';

  @override
  String get settingsMcpAuthorizationUnavailable =>
      'Could not save agent access. Please try again.';

  @override
  String get agentSftpReleaseTooltip =>
      'Release agent control and keep this SFTP connection open';

  @override
  String get settingsMcpApprovalTimeoutTitle => 'Command approval timeout';

  @override
  String get settingsMcpApprovalTimeoutDescription =>
      'Time to review each command, including time queued behind other approvals. Applies to new requests on this device. Access and upload approvals wait up to 1 minute.';

  @override
  String settingsMcpApprovalTimeoutSeconds(int seconds) {
    return '$seconds seconds';
  }

  @override
  String settingsMcpApprovalTimeoutMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get securityAgentCommandDisconnectWarningTitle =>
      'Connection may be lost';

  @override
  String get securityAgentCommandDisconnectWarningBody =>
      'Confirming this command may disconnect the current SSH session or lock out remote access to this host.';

  @override
  String get watchTitle => 'AI Watch';

  @override
  String get watchMacHint =>
      'Pair your iPhone to review commands and start a time-limited watch.';

  @override
  String get watchInbox => 'Watch approvals';

  @override
  String get watchOverview => 'Overview';

  @override
  String get watchInboxTab => 'Approvals';

  @override
  String get watchInboxLocked =>
      'Authenticate to check pending requests and recent decisions on your Mac. Your iPhone vault can stay locked.';

  @override
  String get watchInboxWaiting =>
      'Waiting for a reply from your Mac. Pending requests can’t be confirmed yet.';

  @override
  String get watchInboxEmpty => 'No pending approvals on your Mac.';

  @override
  String get watchReviewHistory => 'Recent decisions';

  @override
  String get watchNoReviews => 'No recent decisions on this pairing.';

  @override
  String get watchHistoryHint =>
      'Up to 8 recent results. Commands are omitted. Approval alone doesn’t confirm execution.';

  @override
  String get watchReviewExpired =>
      'This request expired and can no longer be approved.';

  @override
  String get watchReviewDenied => 'Declined';

  @override
  String get watchReviewClosed => 'Withdrawn';

  @override
  String get watchTestAlert => 'Send test notification';

  @override
  String get watchTestSending => 'Sending…';

  @override
  String get watchTestHint =>
      'Enable notifications on the paired iPhone, lock its screen and send a test. You can test once a minute.';

  @override
  String get watchTestSubmitted =>
      'Test submitted to iCloud. Check your iPhone for delivery. You can retry after one minute.';

  @override
  String get watchCheckAlerts => 'Check notification settings';

  @override
  String get watchPhoneHint =>
      'Check approvals, send tasks and take control of your Mac’s watch.';

  @override
  String get watchPairPhone => 'Pair an iPhone';

  @override
  String get watchPairMac => 'Connect to your Mac';

  @override
  String get watchPairSteps =>
      'On your Mac, open Settings, choose AI Watch, and show the pairing code. Scan only a code from your own Mac.';

  @override
  String get watchPairExplain =>
      'Your Mac runs the work. Your iPhone signs each request. SSH credentials stay on the Mac.';

  @override
  String get watchMacLocked =>
      'Unlock the vault on this Mac to pair a device or change permissions.';

  @override
  String get watchPhoneLocked =>
      'Use biometrics to view private activity. Your local vault can stay locked.';

  @override
  String get watchView => 'View watch';

  @override
  String get watchLock => 'Lock watch';

  @override
  String get watchTransport => 'Connection method';

  @override
  String get watchChangeTransport => 'Change';

  @override
  String get watchRelayAlertsOff =>
      'Open Approvals on iPhone to check for requests. Lock screen alerts require the same iCloud account on both devices.';

  @override
  String get watchOfficial => 'Serlink relay';

  @override
  String get watchOfficialHint =>
      'Connect to a live terminal without a relay key. Messages are end-to-end encrypted. The relay can see IP addresses and connection times.';

  @override
  String get watchOfficialError =>
      'Could not connect to the Serlink relay. Check the network and device clock, then try again.';

  @override
  String get watchOfficialBusy =>
      'The Serlink relay is busy. Wait a minute before requesting another QR code.';

  @override
  String get watchOfficialOnly =>
      'Choose Serlink relay to use this address. No relay key is needed.';

  @override
  String get watchCloud => 'Private iCloud';

  @override
  String get watchCloudHint =>
      'Use the same iCloud account on both devices. Delivery may take a few seconds. Watch messages are encrypted separately from vault sync.';

  @override
  String get watchRelay => 'Other WSS relay (v1)';

  @override
  String get watchRelayHint =>
      'Use an existing Serlink v1 relay for a live terminal. Both devices share one pairing ticket.';

  @override
  String get watchWorker => 'Self-hosted Cloudflare Worker';

  @override
  String get watchWorkerHint =>
      'Deploy a relay in your Cloudflare account for a live terminal. Each device gets its own connection ticket.';

  @override
  String get watchWorkerGuide => 'Deployment guide';

  @override
  String get watchRelayTrust =>
      'Check this address against the one on your Mac. Connect only to a relay you trust.';

  @override
  String get watchRelayKeyHint =>
      'Enter the 43-character base64url key on this Mac only. Serlink uses it to issue tickets and does not save it.';

  @override
  String get watchRelayAlerts => 'Send approval alerts via iCloud';

  @override
  String get watchRelayAlertHint =>
      'Both devices need the same iCloud account. The Mac sends only a random signal to iCloud when a review is needed. Enable notifications on iPhone after pairing.';

  @override
  String get watchRelayForeground =>
      'Updates appear only while AI Watch is open. To get approval alerts, pair again with iCloud alerts enabled on the Mac.';

  @override
  String get watchRelayCheck => 'Verify and show QR code';

  @override
  String get watchRelayConnectError =>
      'Could not connect to the relay. Check the address, protocol version, key and device clock.';

  @override
  String get watchReviewAlertBody => 'Open Serlink to check watch approvals.';

  @override
  String get watchRelayPhoneAlerts =>
      'Use the same iCloud account as the Mac to receive approval alerts.';

  @override
  String get watchRelayAlertDelayed =>
      'The Mac could not send the last alert to iCloud on time. Check its iCloud connection and keep AI Watch open for updates.';

  @override
  String get watchRelayAddress => 'Relay address';

  @override
  String get watchRelayKey => 'Relay key';

  @override
  String get watchShowCode => 'Show pairing code';

  @override
  String get watchScan => 'Scan Mac code';

  @override
  String get watchScanSteps =>
      'In Serlink on iPhone, open AI Watch from Settings and scan this code. Keep it private.';

  @override
  String get watchCompare => 'Compare both screens';

  @override
  String get watchCompareMac =>
      'Confirm only if all eight digits match the iPhone in your hand.';

  @override
  String get watchComparePhone =>
      'Check all eight digits, then confirm on your Mac. Cancel if they differ.';

  @override
  String get watchMatch => 'Match and pair';

  @override
  String get watchConnect => 'Connect';

  @override
  String watchExpires(String time) {
    return 'Expires in $time';
  }

  @override
  String get watchDevice => 'Paired device';

  @override
  String get watchOnline => 'Connected';

  @override
  String get watchOffline => 'Waiting for Mac';

  @override
  String get watchPhoneAway => 'iPhone not viewing';

  @override
  String watchLastSeen(String time) {
    return 'Last reply at $time';
  }

  @override
  String get watchRefresh => 'Refresh';

  @override
  String get watchRevoke => 'Remove pairing';

  @override
  String get watchRevokeHint =>
      'This ends the watch, closes its SSH connection and removes phone access. Work already sent may still run.';

  @override
  String get watchForget => 'Forget this Mac';

  @override
  String get watchForgetHint =>
      'This removes the pairing from this iPhone only. Stop any active work first. Remove the pairing on your Mac to revoke access there.';

  @override
  String get watchAlerts => 'Enable notifications';

  @override
  String get watchAlertsOn =>
      'Notification permission and iCloud subscription are active.';

  @override
  String get watchAlertBody =>
      'Open Serlink to check watch approvals or updates.';

  @override
  String get watchAlertHint =>
      'Notifications hide hosts and commands. If an alert is missed, open the bell on Hosts to check your Mac. Expired requests can’t be approved.';

  @override
  String get watchReady => 'Ready to set up';

  @override
  String get watchIdle => 'No active watch';

  @override
  String get watchIdleHint =>
      'Start a watch on the Mac to grant this iPhone access to one host.';

  @override
  String get watchSetup => 'Set up watch';

  @override
  String get watchChoose => 'Choose a trusted host';

  @override
  String get watchNoHosts =>
      'Connect to a host on the Mac and verify its fingerprint first.';

  @override
  String get watchMode => 'Watch mode';

  @override
  String get watchApprovals => 'Approvals only';

  @override
  String get watchApprovalsHint =>
      'Review one command at a time for an authorized MCP session on this host. Locking the vault ends this watch.';

  @override
  String get watchOnDemand => 'On demand';

  @override
  String get watchOnDemandHint =>
      'Prepare a connection now. Activate it from iPhone for 15 or 30 minutes within the time limit.';

  @override
  String get watchContinuous => 'Scheduled checks';

  @override
  String get watchContinuousHint =>
      'Run the selected check immediately and repeat while the Mac is awake.';

  @override
  String get watchDuration => 'Time limit';

  @override
  String get watchInterval => 'Check interval';

  @override
  String watchHours(int count) {
    return '$count h';
  }

  @override
  String get watchNext => 'Continue';

  @override
  String get watchBack => 'Back';

  @override
  String get watchReviewSetup => 'Review permissions';

  @override
  String get watchStart => 'Start watch';

  @override
  String get watchSettings => 'Access and tasks';

  @override
  String get watchKeep => 'Keep this session';

  @override
  String get watchKeepHint =>
      'Authenticate once using this host’s account. The watch keeps the connection after vault lock. If it drops, set up again on the Mac.';

  @override
  String get watchDedicated => 'Use a separate SSH key';

  @override
  String get watchDedicatedHint =>
      'Use a different, restricted account on the server. Its private key stays in Mac memory until the watch ends so it can reconnect. Direct connections only.';

  @override
  String get watchKey => 'Private key';

  @override
  String get watchAccount => 'SSH account';

  @override
  String get watchCheck => 'Health check';

  @override
  String get watchDefaultCheck => 'Uptime and disk space';

  @override
  String get watchCheckHint =>
      'Choose a reviewed script with no side effects or secrets. Exit code 0 means healthy. Exit code 1 signals a fault.';

  @override
  String get watchRepair => 'Recovery script';

  @override
  String get watchRepairHint =>
      'After two checks return 1 in a row, request approval and check again. Run this script at most once, then verify recovery.';

  @override
  String get watchAutoRepair => 'Allow one automatic repair';

  @override
  String get watchAutoRisk =>
      'This exact script can run without asking again. A script can still change server data. Only enable this for a tested, limited operation.';

  @override
  String get watchMirror => 'Forward MCP command requests';

  @override
  String get watchMirrorHint =>
      'Only for existing permissions on this host while the vault is unlocked. File operations, client access and host trust stay on the Mac.';

  @override
  String get watchConsent => 'Continue while locked';

  @override
  String get watchConsentHint =>
      'Keep Serlink open and the Mac powered. Only the selected SSH connection stays available. The phone cannot unlock the vault or extend the watch. Closing the lid may interrupt work.';

  @override
  String get watchPlanner => 'Accept tasks with Codex';

  @override
  String get watchPlannerHint =>
      'Uses the signed-in Codex CLI on this Mac. Tasks, exit codes and check counts are sent to the model. Review every proposed command. Usage may incur charges.';

  @override
  String get watchPlannerPath => 'Trusted Codex executable';

  @override
  String get watchTriage => 'Diagnose repeated failures once';

  @override
  String get watchShare => 'Include an output excerpt';

  @override
  String get watchShareRisk =>
      'Up to 1,800 characters of previous output go to Codex. Filters can miss secrets. Leave off for sensitive hosts.';

  @override
  String get watchManualPermission => 'Allow manual commands after takeover';

  @override
  String get watchManualHint =>
      'The phone can run a command as the selected SSH account after biometric confirmation. Each command starts in a new shell.';

  @override
  String get watchPty => 'Interactive terminal';

  @override
  String get watchPtyHint =>
      'A separate biometric check opens a full shell for up to five minutes. Keystrokes go directly to the server without individual review. Unavailable with command model checks.';

  @override
  String get watchNone => 'Off';

  @override
  String get watchStarting => 'Verifying connection';

  @override
  String get watchStandby => 'Ready to activate';

  @override
  String get watchActive => 'Watching';

  @override
  String get watchManual => 'You have control';

  @override
  String get watchHalted => 'Paused for review';

  @override
  String watchEnds(String time) {
    return 'Ends at $time';
  }

  @override
  String watchUntil(String time) {
    return 'Active until $time';
  }

  @override
  String watchUpcoming(String time) {
    return 'Next check at $time';
  }

  @override
  String watchCounts(int passed, int total) {
    return '$passed of $total checks passed';
  }

  @override
  String get watchStop => 'End watch';

  @override
  String get watchStopHint =>
      'End this watch and close its connection. Commands already sent may still be running. Only the Mac can start a new watch.';

  @override
  String get watchTakeover => 'Take control';

  @override
  String get watchTakeoverHint =>
      'Stop automation, cancel pending approvals and pause MCP sessions on this host. Work already sent may continue. Resume MCP separately on the Mac.';

  @override
  String get watchPauseHint =>
      'MCP access is paused for this host. End the watch before resuming.';

  @override
  String get watchResume => 'Resume MCP';

  @override
  String watchActivate(String time) {
    return 'Activate for $time';
  }

  @override
  String get watchInspect => 'Check now';

  @override
  String get watchThinking => 'Waiting for a Codex proposal';

  @override
  String get watchAssign => 'Send task';

  @override
  String get watchObjective => 'What should Codex investigate?';

  @override
  String get watchTaskHint =>
      'Your task goes to Codex on the Mac. Omit credentials and secrets.';

  @override
  String get watchCommand => 'Command';

  @override
  String get watchRun => 'Review and run';

  @override
  String get watchApprove => 'Allow once';

  @override
  String get watchReview => 'Approval needed';

  @override
  String get watchReviewHint =>
      'Read the entire command and verify the target. Model suggestions and server output can be misleading.';

  @override
  String get watchIsolated => 'New shell';

  @override
  String get watchExisting => 'Existing MCP terminal';

  @override
  String get watchRule => 'Policy check';

  @override
  String get watchProposal => 'Codex proposal';

  @override
  String get watchResult => 'Last output';

  @override
  String watchExitCode(int code) {
    return 'Exit code $code';
  }

  @override
  String get watchTruncated => 'Only the first 4 KiB are shown.';

  @override
  String get watchLog => 'Recent activity';

  @override
  String get watchDetails => 'Permissions';

  @override
  String get watchSent => 'Waiting for the Mac to confirm receipt';

  @override
  String watchAuthenticate(String action, String host) {
    return 'Confirm “$action” for $host';
  }

  @override
  String get watchTerminalClosed =>
      'Terminal closed. Remote work may still be running.';

  @override
  String get watchStarted => 'Started';

  @override
  String get watchSucceeded => 'Succeeded';

  @override
  String get watchFailed => 'Failed';

  @override
  String get watchExpired => 'Expired';

  @override
  String get watchApproved => 'Approved';

  @override
  String get watchDeclined => 'Declined or expired';

  @override
  String get watchStopped => 'Ended';

  @override
  String get watchRecovered => 'Recovered';

  @override
  String get watchVerify => 'Recheck';

  @override
  String get watchUnhealthy =>
      'The check failed. Review the output and exit code.';

  @override
  String get watchChanged =>
      'The host, key or script changed. Review it on the Mac before starting again.';

  @override
  String get watchUnknown =>
      'Result unknown. Check the server before retrying.';

  @override
  String get watchBlocked => 'Blocked by the command policy or model check.';

  @override
  String get watchBusy => 'Another operation is in progress.';

  @override
  String get watchUnavailable =>
      'Could not complete this action. Refresh the watch status.';

  @override
  String get watchStale =>
      'This request has expired or changed. Check the latest status.';

  @override
  String get watchTrustError =>
      'Verify the host address and fingerprint on your Mac first.';

  @override
  String get watchPairError =>
      'Pairing unavailable. Check the saved pairing or generate a new code.';

  @override
  String get watchIdentityError =>
      'Use a separate private key and a different non-root account.';

  @override
  String get watchScriptError =>
      'This script cannot run automatically. Check its risk level and confirmation setting.';

  @override
  String get watchRepairError =>
      'Choose a different recovery script and review its confirmation setting.';

  @override
  String get watchConnectionError =>
      'SSH unavailable. Check the fingerprint, credentials and network on the Mac.';

  @override
  String get watchCloudError =>
      'Check iCloud sign-in and CloudKit access. Pairing requires the same iCloud account.';

  @override
  String get watchRelayError =>
      'Enter a WSS or HTTPS origin and a 43-character base64url relay key.';

  @override
  String get watchBiometryError =>
      'Biometric confirmation did not finish. Use a device with biometrics set up and try again.';

  @override
  String get watchCameraError =>
      'Allow camera access in Settings to scan the pairing code.';

  @override
  String get watchScopeError =>
      'This action is outside the current permissions. Review the watch on the Mac.';

  @override
  String get watchPlannerError =>
      'No usable proposal. Check the Codex CLI path, version and sign-in on your Mac.';

  @override
  String get watchLedgerError =>
      'The local activity log is unavailable. Check Keychain access on the Mac.';

  @override
  String get watchNotificationError =>
      'Notifications unavailable. Check system settings and iCloud access.';

  @override
  String get watchDisconnect => 'Unpair both devices';

  @override
  String get watchDisconnectHint =>
      'The Mac will stop this watch and revoke access. Wait for its confirmation before leaving. Commands already sent may continue.';

  @override
  String get watchAlertsOff => 'Turn off notifications';

  @override
  String get watchAlertsMuted => 'Notifications are muted in iPhone settings.';

  @override
  String get watchShortControl =>
      'Manual access will last up to 15 minutes and end with this watch.';

  @override
  String get watchTakeoverLimit =>
      'Taking control ends automatic work. Manual access stops when the activation expires. From standby, you get up to 15 minutes.';

  @override
  String get watchTask => 'Your task';

  @override
  String get watchAdvice => 'Codex suggestion';

  @override
  String get watchPending => 'Waiting for result';

  @override
  String get watchShowOutput => 'Show full excerpt';

  @override
  String get watchLessOutput => 'Collapse output';

  @override
  String get watchNoCommand =>
      'This watch only allows pausing automation. Manual commands are off.';

  @override
  String get watchUnconfirmed =>
      'No confirmation from the Mac. Check the latest status before retrying.';

  @override
  String get watchQuit => 'End AI Watch and close Serlink?';

  @override
  String get watchQuitHint =>
      'The iPhone will lose access and automatic checks will stop. Commands already sent may continue. Minimize Serlink to keep watching.';

  @override
  String get watchPaused => 'MCP paused';

  @override
  String get watchClientShell =>
      'This uses the existing terminal. Its account and working directory may have changed.';

  @override
  String get watchPausesError =>
      'Unable to load paused hosts. New MCP connections and watches are blocked until the Keychain is available.';

  @override
  String get watchPauseSaveError =>
      'The host is paused for now, but the change could not be saved. Check Keychain access on the Mac before restarting.';

  @override
  String get watchLastKnown =>
      'Connection lost. The status below is from the last reply. Confirm the current state on your Mac before retrying.';

  @override
  String get watchSigning => 'Confirm the action with biometrics';

  @override
  String watchActivateUntil(String time) {
    return 'Activate until $time';
  }

  @override
  String get watchNeedIdentity =>
      'To reconnect automatically, first add a separate private key in Credentials. Use a restricted SSH account.';

  @override
  String get watchRootAccess =>
      'This SSH login is root. Commands can change the entire system. Prefer a restricted account for unattended work.';

  @override
  String get watchResumeHint =>
      'Previously authorized clients can connect to this host again. Review their access in MCP settings.';

  @override
  String get watchSetupHint =>
      'To send tasks from iPhone, choose On demand or Scheduled checks and turn on Codex in the next step.';

  @override
  String get watchTasksOff =>
      'Tasks are off for this watch. To accept tasks, enable Codex when setting up the next watch on the Mac.';

  @override
  String get watchTransportError =>
      'The watch link is unavailable. Check the network on both devices.';

  @override
  String get watchMacIdleHint =>
      'Choose a host and set the actions and time limit for this iPhone.';
}
