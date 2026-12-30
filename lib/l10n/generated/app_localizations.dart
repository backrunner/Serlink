import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('zh'),
  ];

  /// Application title.
  ///
  /// In en, this message translates to:
  /// **'Serlink'**
  String get appTitle;

  /// No description provided for @navHosts.
  ///
  /// In en, this message translates to:
  /// **'Hosts'**
  String get navHosts;

  /// No description provided for @navSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get navSessions;

  /// No description provided for @navTransfers.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get navTransfers;

  /// No description provided for @navSnippets.
  ///
  /// In en, this message translates to:
  /// **'Snippets'**
  String get navSnippets;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @searchHostsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search hosts, addresses, or tags'**
  String get searchHostsPlaceholder;

  /// No description provided for @searchSnippetsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search snippets and commands'**
  String get searchSnippetsPlaceholder;

  /// No description provided for @searchSessionsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search active sessions'**
  String get searchSessionsPlaceholder;

  /// No description provided for @searchTransfersPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search transfers'**
  String get searchTransfersPlaceholder;

  /// No description provided for @searchSettingsPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get searchSettingsPlaceholder;

  /// No description provided for @openLocalTerminalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open local terminal tab'**
  String get openLocalTerminalTooltip;

  /// No description provided for @clearSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearchTooltip;

  /// No description provided for @vaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Vault'**
  String get vaultTitle;

  /// No description provided for @hostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Hosts'**
  String get hostsTitle;

  /// No description provided for @hostsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading encrypted host records'**
  String get hostsLoading;

  /// No description provided for @hostsNoMatchesTitle.
  ///
  /// In en, this message translates to:
  /// **'No Matches'**
  String get hostsNoMatchesTitle;

  /// No description provided for @hostsNoMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'No hosts match the current workspace search.'**
  String get hostsNoMatchesBody;

  /// No description provided for @hostsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete host?'**
  String get hostsDeleteTitle;

  /// No description provided for @hostsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the host and any credentials that are not used by another host.'**
  String get hostsDeleteBody;

  /// No description provided for @hostsDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get hostsDeleteAction;

  /// No description provided for @hostsDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Host deleted.'**
  String get hostsDeletedSnack;

  /// No description provided for @hostsDeleteFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Host could not be deleted.'**
  String get hostsDeleteFailedSnack;

  /// No description provided for @hostsAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add host'**
  String get hostsAddTooltip;

  /// No description provided for @hostsSortTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort hosts'**
  String get hostsSortTooltip;

  /// No description provided for @hostsSortByName.
  ///
  /// In en, this message translates to:
  /// **'Sort by name'**
  String get hostsSortByName;

  /// No description provided for @hostsSortByLastConnected.
  ///
  /// In en, this message translates to:
  /// **'Sort by last connection'**
  String get hostsSortByLastConnected;

  /// No description provided for @hostsSortByAdded.
  ///
  /// In en, this message translates to:
  /// **'Sort by date added'**
  String get hostsSortByAdded;

  /// No description provided for @hostsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Hosts'**
  String get hostsEmptyTitle;

  /// No description provided for @hostsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Import SSH config or add hosts to start a session.'**
  String get hostsEmptyBody;

  /// No description provided for @hostsAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add Host'**
  String get hostsAddAction;

  /// No description provided for @sessionsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No active tabs'**
  String get sessionsEmptyTitle;

  /// No description provided for @sessionsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Open a host from Hosts to create a terminal or SFTP tab.'**
  String get sessionsEmptyBody;

  /// No description provided for @snippetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Snippets'**
  String get snippetsTitle;

  /// No description provided for @snippetsLockedBody.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault to manage command snippets.'**
  String get snippetsLockedBody;

  /// No description provided for @snippetsLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading encrypted snippets.'**
  String get snippetsLoading;

  /// No description provided for @snippetsNoMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'No snippets match the current workspace search.'**
  String get snippetsNoMatchesBody;

  /// No description provided for @snippetsAddTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add snippet'**
  String get snippetsAddTooltip;

  /// No description provided for @snippetsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Snippets'**
  String get snippetsEmptyTitle;

  /// No description provided for @snippetsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Add command snippets to reuse frequent terminal commands.'**
  String get snippetsEmptyBody;

  /// No description provided for @snippetsAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add Snippet'**
  String get snippetsAddAction;

  /// No description provided for @transfersTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transfersTitle;

  /// No description provided for @transfersPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing transfer queue.'**
  String get transfersPreparing;

  /// No description provided for @transfersEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Transfers'**
  String get transfersEmptyTitle;

  /// No description provided for @transfersEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'SFTP uploads and downloads will appear here.'**
  String get transfersEmptyBody;

  /// No description provided for @transfersNoMatchesBody.
  ///
  /// In en, this message translates to:
  /// **'No transfer tasks match the current workspace search.'**
  String get transfersNoMatchesBody;

  /// No description provided for @transfersItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String transfersItemCount(num count);

  /// No description provided for @transfersActiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active} other{{count} active}}'**
  String transfersActiveCount(num count);

  /// No description provided for @transfersClearAction.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get transfersClearAction;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Security, sync, import/export, and runtime controls.'**
  String get settingsSubtitle;

  /// No description provided for @settingsGeneralSection.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneralSection;

  /// No description provided for @settingsTerminalPasteSection.
  ///
  /// In en, this message translates to:
  /// **'Terminal paste'**
  String get settingsTerminalPasteSection;

  /// No description provided for @settingsTerminalRightClick.
  ///
  /// In en, this message translates to:
  /// **'Right-click'**
  String get settingsTerminalRightClick;

  /// No description provided for @settingsTerminalRightClickHelp.
  ///
  /// In en, this message translates to:
  /// **'Right-click selected text to copy it. These settings apply to all terminals on this Mac.'**
  String get settingsTerminalRightClickHelp;

  /// No description provided for @settingsTerminalPasteDirect.
  ///
  /// In en, this message translates to:
  /// **'Paste directly'**
  String get settingsTerminalPasteDirect;

  /// No description provided for @settingsTerminalPasteMenu.
  ///
  /// In en, this message translates to:
  /// **'Show menu'**
  String get settingsTerminalPasteMenu;

  /// No description provided for @settingsTerminalPasteDisabled.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsTerminalPasteDisabled;

  /// No description provided for @settingsTerminalPasteShortcut.
  ///
  /// In en, this message translates to:
  /// **'Paste with ⌘V'**
  String get settingsTerminalPasteShortcut;

  /// No description provided for @settingsTerminalPasteSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save terminal paste preferences.'**
  String get settingsTerminalPasteSaveFailed;

  /// No description provided for @settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageTitle;

  /// No description provided for @settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the app display language.'**
  String get settingsLanguageSubtitle;

  /// No description provided for @settingsLanguageSubtitleMobile.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguageSubtitleMobile;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageChinese.
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get settingsLanguageChinese;

  /// No description provided for @settingsLanguageJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get settingsLanguageJapanese;

  /// No description provided for @settingsLanguageSaved.
  ///
  /// In en, this message translates to:
  /// **'Language updated.'**
  String get settingsLanguageSaved;

  /// No description provided for @settingsLanguageSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Language could not be updated.'**
  String get settingsLanguageSaveFailed;

  /// No description provided for @settingsSecuritySection.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSecuritySection;

  /// No description provided for @settingsVaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Vault'**
  String get settingsVaultTitle;

  /// No description provided for @settingsVaultPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing encrypted storage'**
  String get settingsVaultPreparing;

  /// No description provided for @settingsVaultWaitingICloud.
  ///
  /// In en, this message translates to:
  /// **'Waiting for iCloud sync. Please wait.'**
  String get settingsVaultWaitingICloud;

  /// No description provided for @settingsVaultNotCreatedPill.
  ///
  /// In en, this message translates to:
  /// **'Vault not created'**
  String get settingsVaultNotCreatedPill;

  /// No description provided for @settingsVaultLockedPill.
  ///
  /// In en, this message translates to:
  /// **'Vault locked'**
  String get settingsVaultLockedPill;

  /// No description provided for @settingsVaultUnlockedPill.
  ///
  /// In en, this message translates to:
  /// **'Vault unlocked'**
  String get settingsVaultUnlockedPill;

  /// No description provided for @settingsVaultLoadingPill.
  ///
  /// In en, this message translates to:
  /// **'Vault loading'**
  String get settingsVaultLoadingPill;

  /// No description provided for @settingsVaultNotCreated.
  ///
  /// In en, this message translates to:
  /// **'Not created.'**
  String get settingsVaultNotCreated;

  /// No description provided for @settingsVaultLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked. Existing connections keep running.'**
  String get settingsVaultLocked;

  /// No description provided for @settingsVaultLockedMobile.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get settingsVaultLockedMobile;

  /// No description provided for @settingsVaultUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Unlocked for new connection profile resolution.'**
  String get settingsVaultUnlocked;

  /// No description provided for @settingsVaultUnlockedMobile.
  ///
  /// In en, this message translates to:
  /// **'Unlocked'**
  String get settingsVaultUnlockedMobile;

  /// No description provided for @settingsLockAction.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get settingsLockAction;

  /// No description provided for @settingsRecoverResetAction.
  ///
  /// In en, this message translates to:
  /// **'Recover / Reset'**
  String get settingsRecoverResetAction;

  /// No description provided for @settingsLocalUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock'**
  String get settingsLocalUnlockTitle;

  /// No description provided for @settingsLocalUnlockSemantics.
  ///
  /// In en, this message translates to:
  /// **'Enable biometric unlock'**
  String get settingsLocalUnlockSemantics;

  /// No description provided for @settingsLocalUnlockNeedsVault.
  ///
  /// In en, this message translates to:
  /// **'Create the vault before enabling biometric unlock.'**
  String get settingsLocalUnlockNeedsVault;

  /// No description provided for @settingsLocalUnlockNeedsVaultMobile.
  ///
  /// In en, this message translates to:
  /// **'Create vault first'**
  String get settingsLocalUnlockNeedsVaultMobile;

  /// No description provided for @settingsLocalUnlockEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled. Lock the vault to unlock with biometrics.'**
  String get settingsLocalUnlockEnabled;

  /// No description provided for @settingsLocalUnlockEnabledMobile.
  ///
  /// In en, this message translates to:
  /// **'Biometrics ready'**
  String get settingsLocalUnlockEnabledMobile;

  /// No description provided for @settingsLocalUnlockUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication is not available on this device.'**
  String get settingsLocalUnlockUnavailable;

  /// No description provided for @settingsLocalUnlockUnavailableMobile.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get settingsLocalUnlockUnavailableMobile;

  /// No description provided for @settingsLocalUnlockDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled. Passphrase or recovery key is required after lock.'**
  String get settingsLocalUnlockDisabled;

  /// No description provided for @settingsLocalUnlockDisabledMobile.
  ///
  /// In en, this message translates to:
  /// **'Passphrase required'**
  String get settingsLocalUnlockDisabledMobile;

  /// No description provided for @settingsUnlockWithDeviceAction.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get settingsUnlockWithDeviceAction;

  /// No description provided for @settingsBackgroundPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Background privacy'**
  String get settingsBackgroundPrivacyTitle;

  /// No description provided for @settingsBackgroundPrivacySemantics.
  ///
  /// In en, this message translates to:
  /// **'Show privacy screen in the background'**
  String get settingsBackgroundPrivacySemantics;

  /// No description provided for @settingsBackgroundPrivacyEnabled.
  ///
  /// In en, this message translates to:
  /// **'On. Show a lock screen when Serlink is backgrounded.'**
  String get settingsBackgroundPrivacyEnabled;

  /// No description provided for @settingsBackgroundPrivacyDisabled.
  ///
  /// In en, this message translates to:
  /// **'Off. Keep the current screen visible in the background.'**
  String get settingsBackgroundPrivacyDisabled;

  /// No description provided for @settingsBackgroundPrivacySaved.
  ///
  /// In en, this message translates to:
  /// **'Background privacy updated.'**
  String get settingsBackgroundPrivacySaved;

  /// No description provided for @settingsBackgroundPrivacySaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Background privacy could not be updated.'**
  String get settingsBackgroundPrivacySaveFailed;

  /// No description provided for @settingsSshConfigAutoImportTitle.
  ///
  /// In en, this message translates to:
  /// **'SSH config auto-import'**
  String get settingsSshConfigAutoImportTitle;

  /// No description provided for @settingsSshConfigAutoImportSemantics.
  ///
  /// In en, this message translates to:
  /// **'Automatically import new SSH config hosts'**
  String get settingsSshConfigAutoImportSemantics;

  /// No description provided for @settingsSshConfigAutoImportEnabled.
  ///
  /// In en, this message translates to:
  /// **'On. New hosts from ~/.ssh/config are imported automatically.'**
  String get settingsSshConfigAutoImportEnabled;

  /// No description provided for @settingsSshConfigAutoImportDisabled.
  ///
  /// In en, this message translates to:
  /// **'Off. Serlink asks before importing new hosts.'**
  String get settingsSshConfigAutoImportDisabled;

  /// No description provided for @settingsSshConfigAutoImportSaved.
  ///
  /// In en, this message translates to:
  /// **'SSH config auto-import updated.'**
  String get settingsSshConfigAutoImportSaved;

  /// No description provided for @settingsSshConfigAutoImportSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'SSH config auto-import could not be updated.'**
  String get settingsSshConfigAutoImportSaveFailed;

  /// No description provided for @sshConfigNewHostsTitle.
  ///
  /// In en, this message translates to:
  /// **'New SSH config hosts'**
  String get sshConfigNewHostsTitle;

  /// No description provided for @sshConfigNewHostsBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new host was found in ~/.ssh/config.} other{{count} new hosts were found in ~/.ssh/config.}}'**
  String sshConfigNewHostsBody(num count);

  /// No description provided for @sshConfigAutoImportFutureTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically import future additions'**
  String get sshConfigAutoImportFutureTitle;

  /// No description provided for @settingsCredentialsTitle.
  ///
  /// In en, this message translates to:
  /// **'Credentials'**
  String get settingsCredentialsTitle;

  /// No description provided for @settingsCredentialsLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault to review encrypted credentials.'**
  String get settingsCredentialsLocked;

  /// No description provided for @settingsCredentialsLockedMobile.
  ///
  /// In en, this message translates to:
  /// **'Unlock vault first'**
  String get settingsCredentialsLockedMobile;

  /// No description provided for @settingsKnownHostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Known hosts'**
  String get settingsKnownHostsTitle;

  /// No description provided for @settingsKnownHostsLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault to review trusted host fingerprints.'**
  String get settingsKnownHostsLocked;

  /// No description provided for @settingsKnownHostsLockedMobile.
  ///
  /// In en, this message translates to:
  /// **'Unlock vault first'**
  String get settingsKnownHostsLockedMobile;

  /// No description provided for @settingsManageAction.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get settingsManageAction;

  /// No description provided for @settingsMcpSection.
  ///
  /// In en, this message translates to:
  /// **'MCP / Agent access'**
  String get settingsMcpSection;

  /// No description provided for @settingsMcpServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent server'**
  String get settingsMcpServerTitle;

  /// No description provided for @settingsMcpStatusRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get settingsMcpStatusRunning;

  /// No description provided for @settingsMcpStatusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get settingsMcpStatusStopped;

  /// No description provided for @settingsMcpStatusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get settingsMcpStatusError;

  /// No description provided for @settingsMcpServerSemantics.
  ///
  /// In en, this message translates to:
  /// **'Enable the agent server'**
  String get settingsMcpServerSemantics;

  /// No description provided for @settingsMcpServerRunning.
  ///
  /// In en, this message translates to:
  /// **'Running at {url}'**
  String settingsMcpServerRunning(String url);

  /// No description provided for @settingsMcpServerStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped.'**
  String get settingsMcpServerStopped;

  /// No description provided for @settingsMcpServerError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String settingsMcpServerError(String error);

  /// No description provided for @settingsMcpTokenTitle.
  ///
  /// In en, this message translates to:
  /// **'Access token'**
  String get settingsMcpTokenTitle;

  /// No description provided for @settingsMcpConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Client config'**
  String get settingsMcpConfigTitle;

  /// No description provided for @settingsMcpHttpConfigNeedsServer.
  ///
  /// In en, this message translates to:
  /// **'Start the agent server to use the HTTP config.'**
  String get settingsMcpHttpConfigNeedsServer;

  /// No description provided for @settingsMcpInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'Install into agents'**
  String get settingsMcpInstallTitle;

  /// No description provided for @settingsMcpInstallAction.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get settingsMcpInstallAction;

  /// No description provided for @settingsMcpUpdateAction.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get settingsMcpUpdateAction;

  /// No description provided for @settingsMcpInstalledLabel.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get settingsMcpInstalledLabel;

  /// No description provided for @settingsMcpInstallNoneDetected.
  ///
  /// In en, this message translates to:
  /// **'No supported agents detected on this Mac.'**
  String get settingsMcpInstallNoneDetected;

  /// No description provided for @settingsMcpInstallSuccess.
  ///
  /// In en, this message translates to:
  /// **'Serlink MCP config written to {agent}.'**
  String settingsMcpInstallSuccess(String agent);

  /// No description provided for @settingsMcpInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to write the config: {error}'**
  String settingsMcpInstallFailed(String error);

  /// No description provided for @settingsMcpTokenNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Start the server to generate a token.'**
  String get settingsMcpTokenNotAvailable;

  /// No description provided for @settingsMcpTokenRevealTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show token'**
  String get settingsMcpTokenRevealTooltip;

  /// No description provided for @settingsMcpTokenHideTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide token'**
  String get settingsMcpTokenHideTooltip;

  /// No description provided for @settingsMcpTokenCopyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy token'**
  String get settingsMcpTokenCopyTooltip;

  /// No description provided for @settingsMcpTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Token copied to clipboard.'**
  String get settingsMcpTokenCopied;

  /// No description provided for @settingsMcpCopyHttpConfigAction.
  ///
  /// In en, this message translates to:
  /// **'Copy HTTP MCP config (JSON)'**
  String get settingsMcpCopyHttpConfigAction;

  /// No description provided for @settingsMcpCopyStdioConfigAction.
  ///
  /// In en, this message translates to:
  /// **'Copy stdio helper config (JSON)'**
  String get settingsMcpCopyStdioConfigAction;

  /// No description provided for @settingsMcpConfigCopied.
  ///
  /// In en, this message translates to:
  /// **'MCP client config copied to clipboard.'**
  String get settingsMcpConfigCopied;

  /// No description provided for @settingsMcpStdioPathHint.
  ///
  /// In en, this message translates to:
  /// **'Serlink opens on demand when a tool is called. Keep the app at this path.'**
  String get settingsMcpStdioPathHint;

  /// Hint on the stdio config row when the serlink-mcp helper binary is missing (e.g. debug runs).
  ///
  /// In en, this message translates to:
  /// **'The stdio helper ships with Serlink release builds and is not available in this installation.'**
  String get settingsMcpStdioNotInstalled;

  /// No description provided for @settingsMcpGrantsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allowed agents'**
  String get settingsMcpGrantsTitle;

  /// No description provided for @settingsMcpGrantsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No agents currently have access.'**
  String get settingsMcpGrantsEmpty;

  /// No description provided for @settingsMcpGrantExpiry.
  ///
  /// In en, this message translates to:
  /// **'until app quits'**
  String get settingsMcpGrantExpiry;

  /// No description provided for @settingsMcpRevokeAction.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get settingsMcpRevokeAction;

  /// No description provided for @settingsMcpSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Active agent sessions'**
  String get settingsMcpSessionsTitle;

  /// No description provided for @settingsMcpSessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active agent sessions.'**
  String get settingsMcpSessionsEmpty;

  /// No description provided for @settingsMcpSessionOpenedAt.
  ///
  /// In en, this message translates to:
  /// **'opened {time}'**
  String settingsMcpSessionOpenedAt(String time);

  /// No description provided for @agentPaneBadgeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Controlled by {client}.'**
  String agentPaneBadgeTooltip(String client);

  /// No description provided for @agentPaneBadgeCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close agent session'**
  String get agentPaneBadgeCloseTooltip;

  /// No description provided for @settingsDataSection.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsDataSection;

  /// No description provided for @settingsImportExportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import / Export'**
  String get settingsImportExportTitle;

  /// No description provided for @settingsImportExportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Backups, OpenSSH files, certificates, known_hosts, and metadata.'**
  String get settingsImportExportSubtitle;

  /// No description provided for @settingsImportExportSubtitleMobile.
  ///
  /// In en, this message translates to:
  /// **'Backups and SSH data'**
  String get settingsImportExportSubtitleMobile;

  /// No description provided for @settingsOpenAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get settingsOpenAction;

  /// No description provided for @settingsRuntimeSection.
  ///
  /// In en, this message translates to:
  /// **'Runtime'**
  String get settingsRuntimeSection;

  /// No description provided for @settingsDiagnosticBundleTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logs'**
  String get settingsDiagnosticBundleTitle;

  /// No description provided for @settingsExportAction.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get settingsExportAction;

  /// No description provided for @settingsAboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAboutSection;

  /// No description provided for @settingsRepositoryOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Repository link could not be opened.'**
  String get settingsRepositoryOpenFailed;

  /// No description provided for @settingsAppVersionOnly.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsAppVersionOnly(String version);

  /// No description provided for @settingsAppVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version {version} ({buildNumber})'**
  String settingsAppVersionLabel(String version, String buildNumber);

  /// No description provided for @settingsAppVersionLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading version'**
  String get settingsAppVersionLoading;

  /// No description provided for @settingsAppVersionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Version unavailable'**
  String get settingsAppVersionUnavailable;

  /// No description provided for @settingsEnableLocalUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable biometric unlock?'**
  String get settingsEnableLocalUnlockTitle;

  /// No description provided for @settingsDisableLocalUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Disable biometric unlock?'**
  String get settingsDisableLocalUnlockTitle;

  /// No description provided for @settingsEnableLocalUnlockBody.
  ///
  /// In en, this message translates to:
  /// **'Serlink will store a random device key protected by biometrics. Your vault passphrase is not stored.'**
  String get settingsEnableLocalUnlockBody;

  /// No description provided for @settingsDisableLocalUnlockBody.
  ///
  /// In en, this message translates to:
  /// **'This removes this device key from biometrics protection. Existing connections keep running.'**
  String get settingsDisableLocalUnlockBody;

  /// No description provided for @vaultEnableFaceIdUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable biometric unlock?'**
  String get vaultEnableFaceIdUnlockTitle;

  /// No description provided for @vaultEnableFaceIdUnlockBody.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics to unlock this vault on this device. Serlink stores a random device key protected by biometrics, not your vault passphrase.'**
  String get vaultEnableFaceIdUnlockBody;

  /// No description provided for @settingsEnableAction.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get settingsEnableAction;

  /// No description provided for @settingsDisableAction.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get settingsDisableAction;

  /// No description provided for @settingsLocalUnlockEnabledSnack.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock enabled. Lock the vault to use biometrics.'**
  String get settingsLocalUnlockEnabledSnack;

  /// No description provided for @settingsLocalUnlockVerifyFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock could not be verified.'**
  String get settingsLocalUnlockVerifyFailedSnack;

  /// No description provided for @settingsLocalUnlockDisabledSnack.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock disabled.'**
  String get settingsLocalUnlockDisabledSnack;

  /// No description provided for @settingsLocalUnlockStillAvailableSnack.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock is still available on this device.'**
  String get settingsLocalUnlockStillAvailableSnack;

  /// No description provided for @settingsLocalUnlockUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock could not be updated.'**
  String get settingsLocalUnlockUpdateFailed;

  /// No description provided for @copyAction.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyAction;

  /// No description provided for @syncSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get syncSectionTitle;

  /// No description provided for @syncLoadingSettings.
  ///
  /// In en, this message translates to:
  /// **'Loading sync settings.'**
  String get syncLoadingSettings;

  /// No description provided for @syncLoadingEncryptedSettings.
  ///
  /// In en, this message translates to:
  /// **'Loading encrypted sync settings.'**
  String get syncLoadingEncryptedSettings;

  /// No description provided for @syncConfigureAction.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get syncConfigureAction;

  /// No description provided for @syncEditAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get syncEditAction;

  /// No description provided for @syncWebDavLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault to configure encrypted sync.'**
  String get syncWebDavLocked;

  /// No description provided for @syncICloudChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking iCloud availability.'**
  String get syncICloudChecking;

  /// No description provided for @syncICloudLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault to sync through iCloud.'**
  String get syncICloudLocked;

  /// No description provided for @syncDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get syncDevicesTitle;

  /// No description provided for @syncDevicesLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading encrypted device records.'**
  String get syncDevicesLoading;

  /// No description provided for @syncViewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get syncViewAction;

  /// No description provided for @syncResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get syncResetAction;

  /// No description provided for @syncRepairTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync repair'**
  String get syncRepairTitle;

  /// No description provided for @syncRepairAction.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get syncRepairAction;

  /// No description provided for @syncResolveAction.
  ///
  /// In en, this message translates to:
  /// **'Resolve'**
  String get syncResolveAction;

  /// No description provided for @syncRepairClockTitle.
  ///
  /// In en, this message translates to:
  /// **'Check local clock'**
  String get syncRepairClockTitle;

  /// No description provided for @syncRepairClockBody.
  ///
  /// In en, this message translates to:
  /// **'The WebDAV certificate is not valid yet. Check this device clock and time zone, then let automatic sync retry.'**
  String get syncRepairClockBody;

  /// No description provided for @syncRepairTrustCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Trust WebDAV certificate?'**
  String get syncRepairTrustCertificateTitle;

  /// No description provided for @syncRepairTrustCertificateBody.
  ///
  /// In en, this message translates to:
  /// **'The WebDAV server uses an untrusted certificate. Review the fingerprint before saving trust for this endpoint.'**
  String get syncRepairTrustCertificateBody;

  /// No description provided for @syncRepairRemoteRebuildTitle.
  ///
  /// In en, this message translates to:
  /// **'Repair remote sync?'**
  String get syncRepairRemoteRebuildTitle;

  /// No description provided for @syncRepairRemoteRebuildBody.
  ///
  /// In en, this message translates to:
  /// **'The remote manifest or record objects are incomplete or corrupted. Serlink can rebuild them from local encrypted records.'**
  String get syncRepairRemoteRebuildBody;

  /// No description provided for @syncRepairInitializeRemoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Initialize remote sync?'**
  String get syncRepairInitializeRemoteTitle;

  /// No description provided for @syncRepairInitializeRemoteBody.
  ///
  /// In en, this message translates to:
  /// **'The remote location has no Serlink manifest. Serlink can create one from this encrypted vault.'**
  String get syncRepairInitializeRemoteBody;

  /// No description provided for @syncRepairReplaceRemoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace remote vault?'**
  String get syncRepairReplaceRemoteTitle;

  /// No description provided for @syncRepairReplaceRemoteBody.
  ///
  /// In en, this message translates to:
  /// **'The remote location belongs to another vault. Replacing it will overwrite that remote Serlink sync set with this encrypted vault.'**
  String get syncRepairReplaceRemoteBody;

  /// Title for resolving a remote sync vault mismatch.
  ///
  /// In en, this message translates to:
  /// **'Remote belongs to another vault'**
  String get syncRepairRemoteVaultMismatchTitle;

  /// Subtitle shown in Settings when remote sync data belongs to a different vault.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data belongs to another vault. Choose whether to restore this device from the remote vault or replace the remote data with this device\'\'s vault.'**
  String get syncRepairRemoteVaultMismatchBody;

  /// Body of the dialog shown when iCloud already holds a different Serlink vault.
  ///
  /// In en, this message translates to:
  /// **'iCloud already contains sync data for a different Serlink vault. You can restore this device from the iCloud vault, or replace the iCloud data with this device\'\'s vault.'**
  String get syncICloudRemoteVaultMismatchBody;

  /// Body of the dialog shown when remote sync holds a different Serlink vault while the local vault is locked.
  ///
  /// In en, this message translates to:
  /// **'Remote sync already contains another Serlink vault. Unlock this device\'\'s vault first if you want to replace the remote data, or restore this device from the remote vault now.'**
  String get syncRemoteVaultMismatchLockedBody;

  /// No description provided for @syncRepairRestoreLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore local sync data?'**
  String get syncRepairRestoreLocalTitle;

  /// No description provided for @syncRepairRestoreLocalBody.
  ///
  /// In en, this message translates to:
  /// **'Local vault data needs recovery before remote sync can be rebuilt. Serlink can restore local encrypted records from the current remote sync set.'**
  String get syncRepairRestoreLocalBody;

  /// No description provided for @syncRemoteRepaired.
  ///
  /// In en, this message translates to:
  /// **'Remote sync repaired.'**
  String get syncRemoteRepaired;

  /// No description provided for @syncWebDavCertificateTrustSaved.
  ///
  /// In en, this message translates to:
  /// **'WebDAV certificate trust saved.'**
  String get syncWebDavCertificateTrustSaved;

  /// Shown when a sync operation cannot find the local vault data.
  ///
  /// In en, this message translates to:
  /// **'The vault data needed for sync is missing on this device.'**
  String get syncErrorVaultDataMissing;

  /// Shown when the remote sync manifest cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data could not be read.'**
  String get syncErrorRemoteDataUnreadable;

  /// Shown when the remote sync manifest is missing.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data is missing.'**
  String get syncErrorRemoteDataMissing;

  /// Shown when the remote sync data belongs to a different vault.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data belongs to another vault.'**
  String get syncErrorRemoteWrongVault;

  /// Shown when remote sync data fails validation.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data is invalid or corrupted.'**
  String get syncErrorRemoteDataInvalid;

  /// Shown when the remote sync manifest does not match its record objects.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data does not match its contents.'**
  String get syncErrorRemoteDataMismatch;

  /// Shown when remote sync data requires a newer app version.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data was written by a newer Serlink version. Update Serlink before syncing, or turn sync off on this device.'**
  String get syncErrorRemoteVersionUnsupported;

  /// Shown when the remote vault metadata is missing.
  ///
  /// In en, this message translates to:
  /// **'Remote vault data is missing.'**
  String get syncErrorRemoteVaultDataMissing;

  /// Shown when the remote vault metadata fails validation.
  ///
  /// In en, this message translates to:
  /// **'Remote vault data is invalid or corrupted.'**
  String get syncErrorRemoteVaultDataInvalid;

  /// Shown when the remote vault reset marker cannot be parsed.
  ///
  /// In en, this message translates to:
  /// **'The remote vault reset marker is invalid.'**
  String get syncErrorRemoteResetMarkerInvalid;

  /// Shown when a sync run loses a compare-and-swap race.
  ///
  /// In en, this message translates to:
  /// **'Remote sync data changed while syncing.'**
  String get syncErrorRemoteChanged;

  /// Shown when the remote vault was reset on another device.
  ///
  /// In en, this message translates to:
  /// **'The remote vault was reset.'**
  String get syncErrorRemoteVaultReset;

  /// Shown when a conflict merge is submitted without a selection.
  ///
  /// In en, this message translates to:
  /// **'No sync conflicts were selected for merge.'**
  String get syncErrorNoConflictsSelected;

  /// Shown when a conflicting record was removed before merging.
  ///
  /// In en, this message translates to:
  /// **'The conflicting record no longer exists on this device.'**
  String get syncErrorConflictRecordMissing;

  /// Shown when a sync operation requires an unlocked vault.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault before syncing.'**
  String get syncErrorVaultLocked;

  /// Shown when damaged local vault data blocks a sync operation.
  ///
  /// In en, this message translates to:
  /// **'Local vault data needs recovery before it can sync.'**
  String get syncErrorLocalUnhealthy;

  /// Shown when a sync operation runs without an enabled provider.
  ///
  /// In en, this message translates to:
  /// **'No sync provider is enabled.'**
  String get syncErrorProviderMissing;

  /// Shown when a staged sync snapshot references an invalid provider.
  ///
  /// In en, this message translates to:
  /// **'The staged sync provider is invalid.'**
  String get syncErrorStagedProviderInvalid;

  /// No description provided for @syncICloudEnabledSnack.
  ///
  /// In en, this message translates to:
  /// **'iCloud sync enabled.'**
  String get syncICloudEnabledSnack;

  /// No description provided for @syncICloudPausedSnack.
  ///
  /// In en, this message translates to:
  /// **'iCloud sync paused.'**
  String get syncICloudPausedSnack;

  /// No description provided for @syncICloudRemoteVaultAdoptedSnack.
  ///
  /// In en, this message translates to:
  /// **'iCloud already has a Serlink vault. Use that vault passphrase to finish syncing.'**
  String get syncICloudRemoteVaultAdoptedSnack;

  /// Snack shown after creating a local vault when setup adopted the existing iCloud vault instead.
  ///
  /// In en, this message translates to:
  /// **'Serlink switched to the existing iCloud vault, so the passphrase you just entered was not applied. Unlock with the iCloud vault passphrase.'**
  String get syncICloudRemoteVaultAdoptedAfterInitializeSnack;

  /// Snack shown after WebDAV setup adopted the existing remote vault and locked this device into it.
  ///
  /// In en, this message translates to:
  /// **'Serlink switched to the remote vault. Unlock with the remote vault passphrase.'**
  String get syncWebDavRemoteVaultAdoptedSnack;

  /// Shown when iCloud is unavailable while setting up sync.
  ///
  /// In en, this message translates to:
  /// **'iCloud sync is not available.'**
  String get syncICloudUnavailableError;

  /// Shown when the initial iCloud sync setup fails for an unknown reason.
  ///
  /// In en, this message translates to:
  /// **'iCloud sync could not be set up.'**
  String get syncICloudSetupFailedError;

  /// No description provided for @syncConflictsResolvedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Resolved sync conflicts. Synced 1 encrypted record.} other{Resolved sync conflicts. Synced {count} encrypted records.}}'**
  String syncConflictsResolvedSnack(num count);

  /// No description provided for @syncSettingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync settings could not be loaded.'**
  String get syncSettingsLoadFailed;

  /// No description provided for @syncLocalTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Local time: {time}'**
  String syncLocalTimeLabel(String time);

  /// No description provided for @syncEndpointLabel.
  ///
  /// In en, this message translates to:
  /// **'Endpoint: {endpoint}'**
  String syncEndpointLabel(String endpoint);

  /// No description provided for @syncValidFromLabel.
  ///
  /// In en, this message translates to:
  /// **'Valid from: {time}'**
  String syncValidFromLabel(String time);

  /// No description provided for @syncValidUntilLabel.
  ///
  /// In en, this message translates to:
  /// **'Valid until: {time}'**
  String syncValidUntilLabel(String time);

  /// No description provided for @doneAction.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get doneAction;

  /// No description provided for @syncConflictsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync conflicts'**
  String get syncConflictsTitle;

  /// No description provided for @syncConflictsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 encrypted record needs review.} other{{count} encrypted records need review.}}'**
  String syncConflictsSubtitle(num count);

  /// No description provided for @syncReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get syncReviewAction;

  /// No description provided for @syncUseRemoteAction.
  ///
  /// In en, this message translates to:
  /// **'Use remote'**
  String get syncUseRemoteAction;

  /// No description provided for @syncKeepLocalAction.
  ///
  /// In en, this message translates to:
  /// **'Keep local'**
  String get syncKeepLocalAction;

  /// No description provided for @syncUseRemoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Use remote records?'**
  String get syncUseRemoteTitle;

  /// No description provided for @syncKeepLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep local records?'**
  String get syncKeepLocalTitle;

  /// No description provided for @syncUseRemoteBody.
  ///
  /// In en, this message translates to:
  /// **'Remote encrypted records will replace conflicting local records before syncing.'**
  String get syncUseRemoteBody;

  /// No description provided for @syncKeepLocalBody.
  ///
  /// In en, this message translates to:
  /// **'Local encrypted records will overwrite conflicting remote records.'**
  String get syncKeepLocalBody;

  /// No description provided for @syncPausedICloudSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Paused. Encrypted records sync through your private iCloud database.'**
  String get syncPausedICloudSubtitle;

  /// No description provided for @syncEnabledStatus.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get syncEnabledStatus;

  /// No description provided for @syncPausedStatus.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get syncPausedStatus;

  /// No description provided for @syncWebDavNotConfiguredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Not configured. Encrypted manifest and records only.'**
  String get syncWebDavNotConfiguredSubtitle;

  /// No description provided for @syncHttpAllowedStatus.
  ///
  /// In en, this message translates to:
  /// **'HTTP allowed'**
  String get syncHttpAllowedStatus;

  /// No description provided for @syncHttpsStatus.
  ///
  /// In en, this message translates to:
  /// **'HTTPS'**
  String get syncHttpsStatus;

  /// No description provided for @syncAutoSyncWaiting.
  ///
  /// In en, this message translates to:
  /// **'auto-sync waiting'**
  String get syncAutoSyncWaiting;

  /// No description provided for @syncAutoSyncNeedsVault.
  ///
  /// In en, this message translates to:
  /// **'create a vault to start syncing'**
  String get syncAutoSyncNeedsVault;

  /// No description provided for @syncAutoSyncNeedsUnlock.
  ///
  /// In en, this message translates to:
  /// **'unlock the vault to continue syncing'**
  String get syncAutoSyncNeedsUnlock;

  /// No description provided for @syncAutoSyncReady.
  ///
  /// In en, this message translates to:
  /// **'auto-sync ready'**
  String get syncAutoSyncReady;

  /// No description provided for @syncLastSynced.
  ///
  /// In en, this message translates to:
  /// **'last synced {time}'**
  String syncLastSynced(String time);

  /// No description provided for @syncLastFailed.
  ///
  /// In en, this message translates to:
  /// **'sync failed at {time}'**
  String syncLastFailed(String time);

  /// No description provided for @syncAutoSyncQueued.
  ///
  /// In en, this message translates to:
  /// **'auto-sync queued'**
  String get syncAutoSyncQueued;

  /// No description provided for @syncSyncingAutomatically.
  ///
  /// In en, this message translates to:
  /// **'syncing automatically'**
  String get syncSyncingAutomatically;

  /// No description provided for @syncConflictCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 conflict} other{{count} conflicts}}'**
  String syncConflictCount(num count);

  /// No description provided for @syncAutoSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'auto-sync failed'**
  String get syncAutoSyncFailed;

  /// No description provided for @saveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// No description provided for @savingAction.
  ///
  /// In en, this message translates to:
  /// **'Saving'**
  String get savingAction;

  /// No description provided for @closeAction.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeAction;

  /// No description provided for @removeAction.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get removeAction;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @deleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// No description provided for @renameAction.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameAction;

  /// No description provided for @skipAction.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipAction;

  /// No description provided for @pasteAction.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get pasteAction;

  /// No description provided for @confirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirmAction;

  /// No description provided for @denyAction.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get denyAction;

  /// No description provided for @allowAction.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allowAction;

  /// No description provided for @applyAction.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyAction;

  /// No description provided for @createAction.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createAction;

  /// No description provided for @runAction.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get runAction;

  /// No description provided for @pauseAction.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseAction;

  /// No description provided for @resumeAction.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeAction;

  /// No description provided for @retryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryAction;

  /// No description provided for @connectAction.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectAction;

  /// No description provided for @chooseFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Choose Folder'**
  String get chooseFolderAction;

  /// No description provided for @loadingSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingSemantics;

  /// No description provided for @securityWebDavCertificateChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'WebDAV Certificate Changed'**
  String get securityWebDavCertificateChangedTitle;

  /// No description provided for @securityTrustWebDavCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Trust WebDAV Certificate?'**
  String get securityTrustWebDavCertificateTitle;

  /// No description provided for @securityHostKeyChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'Host Key Changed'**
  String get securityHostKeyChangedTitle;

  /// No description provided for @securityConfirmFingerprintTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Fingerprint'**
  String get securityConfirmFingerprintTitle;

  /// No description provided for @securityAlgorithmLabel.
  ///
  /// In en, this message translates to:
  /// **'Algorithm: {value}'**
  String securityAlgorithmLabel(String value);

  /// No description provided for @securityPreviousLabel.
  ///
  /// In en, this message translates to:
  /// **'Previous: {value}'**
  String securityPreviousLabel(String value);

  /// No description provided for @securitySubjectLabel.
  ///
  /// In en, this message translates to:
  /// **'Subject: {value}'**
  String securitySubjectLabel(String value);

  /// No description provided for @securityIssuerLabel.
  ///
  /// In en, this message translates to:
  /// **'Issuer: {value}'**
  String securityIssuerLabel(String value);

  /// No description provided for @securityValidRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Valid: {from} to {to}'**
  String securityValidRangeLabel(String from, String to);

  /// No description provided for @securityCertificateClockWarning.
  ///
  /// In en, this message translates to:
  /// **'This certificate is not valid yet. Check this device clock before trusting it.'**
  String get securityCertificateClockWarning;

  /// No description provided for @securityTrustOnceAction.
  ///
  /// In en, this message translates to:
  /// **'Trust Once'**
  String get securityTrustOnceAction;

  /// No description provided for @securityTrustAndSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Trust and Save'**
  String get securityTrustAndSaveAction;

  /// No description provided for @securityEncryptedExport.
  ///
  /// In en, this message translates to:
  /// **'Encrypted export'**
  String get securityEncryptedExport;

  /// No description provided for @securityUnencryptedExport.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted export'**
  String get securityUnencryptedExport;

  /// No description provided for @securitySensitiveFields.
  ///
  /// In en, this message translates to:
  /// **'Sensitive fields: {fields}'**
  String securitySensitiveFields(String fields);

  /// No description provided for @securityCannotBeUndone.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get securityCannotBeUndone;

  /// No description provided for @securityPasteMultipleLinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste multiple lines?'**
  String get securityPasteMultipleLinesTitle;

  /// No description provided for @securityPasteMultipleLinesBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line will be sent to the active terminal.} other{{count} lines will be sent to the active terminal.}}'**
  String securityPasteMultipleLinesBody(num count);

  /// No description provided for @securityAgentAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent access request'**
  String get securityAgentAccessTitle;

  /// No description provided for @securityAgentAccessBody.
  ///
  /// In en, this message translates to:
  /// **'{client} wants to open a session on {host}.'**
  String securityAgentAccessBody(String client, String host);

  /// No description provided for @securityAgentAccessHostIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Host ID: {id}'**
  String securityAgentAccessHostIdLabel(String id);

  /// No description provided for @securityAgentAccessWarning.
  ///
  /// In en, this message translates to:
  /// **'Until Serlink quits or you revoke access, the agent can open new sessions on this host, run commands, read terminal output, list remote files and download files.'**
  String get securityAgentAccessWarning;

  /// No description provided for @securityAgentCommandTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent command confirmation'**
  String get securityAgentCommandTitle;

  /// No description provided for @securityAgentCommandBody.
  ///
  /// In en, this message translates to:
  /// **'{client} wants to run a command on {host}.'**
  String securityAgentCommandBody(String client, String host);

  /// No description provided for @securityAgentCommandRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Flagged: {rule}'**
  String securityAgentCommandRuleLabel(String rule);

  /// No description provided for @securityAgentAllowOnceAction.
  ///
  /// In en, this message translates to:
  /// **'Allow Once'**
  String get securityAgentAllowOnceAction;

  /// No description provided for @securityAgentAllowSessionAction.
  ///
  /// In en, this message translates to:
  /// **'Allow for Session'**
  String get securityAgentAllowSessionAction;

  /// No description provided for @hostEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Host'**
  String get hostEditTitle;

  /// No description provided for @hostAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Host'**
  String get hostAddTitle;

  /// No description provided for @hostSectionConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get hostSectionConnection;

  /// No description provided for @hostSectionAuthentication.
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get hostSectionAuthentication;

  /// No description provided for @hostSectionStartup.
  ///
  /// In en, this message translates to:
  /// **'Startup'**
  String get hostSectionStartup;

  /// No description provided for @hostRemoteSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote session'**
  String get hostRemoteSessionTitle;

  /// No description provided for @hostSectionRouting.
  ///
  /// In en, this message translates to:
  /// **'Routing'**
  String get hostSectionRouting;

  /// No description provided for @hostSectionPortForwarding.
  ///
  /// In en, this message translates to:
  /// **'Port forwarding'**
  String get hostSectionPortForwarding;

  /// No description provided for @hostDisplayNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get hostDisplayNameLabel;

  /// No description provided for @hostDisplayNameOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name (optional)'**
  String get hostDisplayNameOptionalLabel;

  /// No description provided for @hostDisplayNameHostnameHint.
  ///
  /// In en, this message translates to:
  /// **'Same as hostname'**
  String get hostDisplayNameHostnameHint;

  /// No description provided for @hostDisplayNameHostnameHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to use the hostname.'**
  String get hostDisplayNameHostnameHelper;

  /// No description provided for @hostHostnameLabel.
  ///
  /// In en, this message translates to:
  /// **'Hostname'**
  String get hostHostnameLabel;

  /// No description provided for @hostPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get hostPortLabel;

  /// No description provided for @hostUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get hostUsernameLabel;

  /// No description provided for @hostWriteBackToSshConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Write to SSH config'**
  String get hostWriteBackToSshConfigTitle;

  /// No description provided for @hostWriteBackToSshConfigNoPermissionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cannot write to ~/.ssh — check the folder permissions'**
  String get hostWriteBackToSshConfigNoPermissionTooltip;

  /// No description provided for @hostStartupCommandsLabel.
  ///
  /// In en, this message translates to:
  /// **'Startup commands'**
  String get hostStartupCommandsLabel;

  /// No description provided for @hostRemoteSessionEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Attach to tmux/screen'**
  String get hostRemoteSessionEnableTitle;

  /// No description provided for @hostRemoteSessionManagerAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get hostRemoteSessionManagerAuto;

  /// No description provided for @hostRemoteSessionManagerTmux.
  ///
  /// In en, this message translates to:
  /// **'tmux'**
  String get hostRemoteSessionManagerTmux;

  /// No description provided for @hostRemoteSessionManagerScreen.
  ///
  /// In en, this message translates to:
  /// **'screen'**
  String get hostRemoteSessionManagerScreen;

  /// No description provided for @hostRemoteSessionNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Session name'**
  String get hostRemoteSessionNameLabel;

  /// No description provided for @hostRemoteSessionCreateIfMissing.
  ///
  /// In en, this message translates to:
  /// **'Create when missing'**
  String get hostRemoteSessionCreateIfMissing;

  /// No description provided for @hostRemoteSessionFallbackToShell.
  ///
  /// In en, this message translates to:
  /// **'Fall back to shell'**
  String get hostRemoteSessionFallbackToShell;

  /// No description provided for @hostTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get hostTagsLabel;

  /// No description provided for @hostGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get hostGroupLabel;

  /// No description provided for @hostGroupNone.
  ///
  /// In en, this message translates to:
  /// **'No group'**
  String get hostGroupNone;

  /// No description provided for @hostGroupNew.
  ///
  /// In en, this message translates to:
  /// **'New group…'**
  String get hostGroupNew;

  /// No description provided for @hostGroupAddToMenu.
  ///
  /// In en, this message translates to:
  /// **'Add to group…'**
  String get hostGroupAddToMenu;

  /// No description provided for @hostGroupNewHint.
  ///
  /// In en, this message translates to:
  /// **'Group name'**
  String get hostGroupNewHint;

  /// No description provided for @hostGroupCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'New Group'**
  String get hostGroupCreateTitle;

  /// No description provided for @hostGroupNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid group name.'**
  String get hostGroupNameRequired;

  /// No description provided for @hostGroupNameExists.
  ///
  /// In en, this message translates to:
  /// **'A group with this name already exists.'**
  String get hostGroupNameExists;

  /// No description provided for @hostGroupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Group could not be created.'**
  String get hostGroupSaveFailed;

  /// No description provided for @hostGroupLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Groups could not be loaded.'**
  String get hostGroupLoadFailed;

  /// No description provided for @hostGroupMoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Host could not be moved to the group.'**
  String get hostGroupMoveFailed;

  /// No description provided for @hostsUngroupedGroup.
  ///
  /// In en, this message translates to:
  /// **'Ungrouped'**
  String get hostsUngroupedGroup;

  /// No description provided for @hostStartFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Start folder'**
  String get hostStartFolderLabel;

  /// No description provided for @hostPrivateKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get hostPrivateKeyLabel;

  /// No description provided for @hostImportPrivateKeyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import private key'**
  String get hostImportPrivateKeyTooltip;

  /// No description provided for @credentialImportPrivateKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Import from file'**
  String get credentialImportPrivateKeyAction;

  /// No description provided for @credentialPrivateKeyFileHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a private key file to keep it out of the clipboard.'**
  String get credentialPrivateKeyFileHint;

  /// No description provided for @credentialPrivateKeyLoaded.
  ///
  /// In en, this message translates to:
  /// **'Private key loaded'**
  String get credentialPrivateKeyLoaded;

  /// No description provided for @credentialPastePrivateKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Enter or paste manually'**
  String get credentialPastePrivateKeyAction;

  /// No description provided for @credentialHidePrivateKeyInputAction.
  ///
  /// In en, this message translates to:
  /// **'Hide private key input'**
  String get credentialHidePrivateKeyInputAction;

  /// No description provided for @credentialPrivateKeyImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the private key file. Choose a non-empty UTF-8 text file.'**
  String get credentialPrivateKeyImportFailed;

  /// No description provided for @hostKeyPassphraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Key passphrase'**
  String get hostKeyPassphraseLabel;

  /// No description provided for @hostAdvancedConnectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection options'**
  String get hostAdvancedConnectionTitle;

  /// No description provided for @hostPortForwardingLocalHint.
  ///
  /// In en, this message translates to:
  /// **'Start these local forwards with every SSH session.'**
  String get hostPortForwardingLocalHint;

  /// No description provided for @hostPortForwardingRemoteHint.
  ///
  /// In en, this message translates to:
  /// **'Start these remote forwards with every SSH session.'**
  String get hostPortForwardingRemoteHint;

  /// No description provided for @hostPortForwardingDynamicHint.
  ///
  /// In en, this message translates to:
  /// **'Start these SOCKS proxies with every SSH session.'**
  String get hostPortForwardingDynamicHint;

  /// No description provided for @hostTimeoutLabel.
  ///
  /// In en, this message translates to:
  /// **'Timeout (s)'**
  String get hostTimeoutLabel;

  /// No description provided for @hostKeepaliveLabel.
  ///
  /// In en, this message translates to:
  /// **'Keepalive (s)'**
  String get hostKeepaliveLabel;

  /// No description provided for @hostAutoReconnectLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto reconnect'**
  String get hostAutoReconnectLabel;

  /// No description provided for @hostBackoffLabel.
  ///
  /// In en, this message translates to:
  /// **'Backoff (s)'**
  String get hostBackoffLabel;

  /// No description provided for @hostAuthPasswordSegment.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get hostAuthPasswordSegment;

  /// No description provided for @hostAuthKeySegment.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get hostAuthKeySegment;

  /// No description provided for @hostAuthAgentSegment.
  ///
  /// In en, this message translates to:
  /// **'Agent'**
  String get hostAuthAgentSegment;

  /// No description provided for @hostAuthSavedSegment.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get hostAuthSavedSegment;

  /// No description provided for @hostPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get hostPasswordLabel;

  /// No description provided for @hostShowPasswordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get hostShowPasswordTooltip;

  /// No description provided for @hostHidePasswordTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hostHidePasswordTooltip;

  /// No description provided for @hostSshAgentNote.
  ///
  /// In en, this message translates to:
  /// **'Private keys stay in your SSH agent. Use the system agent or enter a compatible agent endpoint.'**
  String get hostSshAgentNote;

  /// No description provided for @agentProviderOptionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'SSH agent options'**
  String get agentProviderOptionsTooltip;

  /// No description provided for @agentProviderLabel.
  ///
  /// In en, this message translates to:
  /// **'SSH Agent'**
  String get agentProviderLabel;

  /// No description provided for @agentChooseProviderHint.
  ///
  /// In en, this message translates to:
  /// **'Find and choose an available local SSH agent'**
  String get agentChooseProviderHint;

  /// No description provided for @agentManualEndpointAction.
  ///
  /// In en, this message translates to:
  /// **'Use a custom endpoint'**
  String get agentManualEndpointAction;

  /// No description provided for @agentHideEndpointAction.
  ///
  /// In en, this message translates to:
  /// **'Hide custom endpoint'**
  String get agentHideEndpointAction;

  /// No description provided for @agentRefreshProvidersAction.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get agentRefreshProvidersAction;

  /// No description provided for @agentFindEndpointAction.
  ///
  /// In en, this message translates to:
  /// **'Find SSH agents'**
  String get agentFindEndpointAction;

  /// No description provided for @agentChooseEndpointTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose SSH agent'**
  String get agentChooseEndpointTitle;

  /// No description provided for @agentSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'System agent'**
  String get agentSystemTitle;

  /// No description provided for @agentLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Local agent'**
  String get agentLocalTitle;

  /// No description provided for @agentDiscoveryEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No SSH agent was found. Start a compatible agent, or enter its endpoint manually.'**
  String get agentDiscoveryEmptyMessage;

  /// No description provided for @agentDiscoveredKeysCount.
  ///
  /// In en, this message translates to:
  /// **'{count} keys'**
  String agentDiscoveredKeysCount(int count);

  /// No description provided for @sshAuthAgentAmbiguousMessage.
  ///
  /// In en, this message translates to:
  /// **'Multiple SSH agents are available. Choose a key or an agent endpoint in the credential settings.'**
  String get sshAuthAgentAmbiguousMessage;

  /// No description provided for @agentAuthenticationKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Authentication key'**
  String get agentAuthenticationKeyLabel;

  /// No description provided for @agentAllKeysTitle.
  ///
  /// In en, this message translates to:
  /// **'All available keys'**
  String get agentAllKeysTitle;

  /// No description provided for @agentAllKeysDescription.
  ///
  /// In en, this message translates to:
  /// **'The agent provides available keys when connecting.'**
  String get agentAllKeysDescription;

  /// No description provided for @agentSearchKeysHint.
  ///
  /// In en, this message translates to:
  /// **'Search name or fingerprint'**
  String get agentSearchKeysHint;

  /// No description provided for @agentNoMatchingKeysMessage.
  ///
  /// In en, this message translates to:
  /// **'No matching keys.'**
  String get agentNoMatchingKeysMessage;

  /// No description provided for @agentChooseKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Choose key'**
  String get agentChooseKeyAction;

  /// No description provided for @agentChangeKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Change key'**
  String get agentChangeKeyAction;

  /// No description provided for @agentKeyOptionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'More key options'**
  String get agentKeyOptionsTooltip;

  /// No description provided for @agentEnterPublicKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Enter public key manually'**
  String get agentEnterPublicKeyAction;

  /// No description provided for @agentHidePublicKeyInputAction.
  ///
  /// In en, this message translates to:
  /// **'Hide public key input'**
  String get agentHidePublicKeyInputAction;

  /// No description provided for @agentSelectKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Select key from agent'**
  String get agentSelectKeyAction;

  /// No description provided for @agentPublicKeySelected.
  ///
  /// In en, this message translates to:
  /// **'Public key selected'**
  String get agentPublicKeySelected;

  /// No description provided for @agentUseAllKeysAction.
  ///
  /// In en, this message translates to:
  /// **'Use all agent keys'**
  String get agentUseAllKeysAction;

  /// No description provided for @agentSocketLabel.
  ///
  /// In en, this message translates to:
  /// **'Agent endpoint (optional)'**
  String get agentSocketLabel;

  /// No description provided for @agentSocketHint.
  ///
  /// In en, this message translates to:
  /// **'Unix socket path or local OpenSSH named pipe'**
  String get agentSocketHint;

  /// No description provided for @agentPublicKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Public key (optional)'**
  String get agentPublicKeyLabel;

  /// No description provided for @agentPublicKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a public key to use only its matching key in the agent.'**
  String get agentPublicKeyHint;

  /// No description provided for @agentImportPublicKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Select public key file'**
  String get agentImportPublicKeyAction;

  /// No description provided for @agentPublicKeyImportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read a public key from this file.'**
  String get agentPublicKeyImportFailed;

  /// No description provided for @agentHardwareKeyNote.
  ///
  /// In en, this message translates to:
  /// **'First load your hardware key into a compatible SSH agent (OpenSSH FIDO2 or smart card / PKCS#11). The agent handles device access, touch and PIN prompts.'**
  String get agentHardwareKeyNote;

  /// No description provided for @hostNoSavedCredentials.
  ///
  /// In en, this message translates to:
  /// **'No saved credentials are available yet.'**
  String get hostNoSavedCredentials;

  /// No description provided for @hostCredentialsHeading.
  ///
  /// In en, this message translates to:
  /// **'Credentials'**
  String get hostCredentialsHeading;

  /// No description provided for @hostEditCredentialTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit credential'**
  String get hostEditCredentialTooltip;

  /// No description provided for @hostOtherCredentialsTitle.
  ///
  /// In en, this message translates to:
  /// **'Other credentials'**
  String get hostOtherCredentialsTitle;

  /// No description provided for @hostCredentialSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search name, username or type'**
  String get hostCredentialSearchHint;

  /// No description provided for @hostCredentialMatchesSelected.
  ///
  /// In en, this message translates to:
  /// **'All matching credentials are selected'**
  String get hostCredentialMatchesSelected;

  /// No description provided for @hostCredentialOptionalNote.
  ///
  /// In en, this message translates to:
  /// **'You can save the host without credentials and add one later.'**
  String get hostCredentialOptionalNote;

  /// No description provided for @hostJumpHostsHeading.
  ///
  /// In en, this message translates to:
  /// **'Jump hosts'**
  String get hostJumpHostsHeading;

  /// No description provided for @hostDirectConnection.
  ///
  /// In en, this message translates to:
  /// **'Direct connection'**
  String get hostDirectConnection;

  /// No description provided for @hostAddJumpHost.
  ///
  /// In en, this message translates to:
  /// **'Add jump host'**
  String get hostAddJumpHost;

  /// No description provided for @hostMoveJumpUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get hostMoveJumpUp;

  /// No description provided for @hostMoveJumpDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get hostMoveJumpDown;

  /// No description provided for @hostPortNumberError.
  ///
  /// In en, this message translates to:
  /// **'Port must be a number.'**
  String get hostPortNumberError;

  /// No description provided for @hostSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Host could not be saved.'**
  String get hostSaveFailed;

  /// No description provided for @hostConfigurationLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Host configuration could not be loaded.'**
  String get hostConfigurationLoadFailed;

  /// No description provided for @hostConnectionSettingsWholeNumbers.
  ///
  /// In en, this message translates to:
  /// **'Connection settings must be whole numbers.'**
  String get hostConnectionSettingsWholeNumbers;

  /// No description provided for @identityKindPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get identityKindPassword;

  /// No description provided for @identityKindPrivateKey.
  ///
  /// In en, this message translates to:
  /// **'Private Key'**
  String get identityKindPrivateKey;

  /// No description provided for @identityKindKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get identityKindKeyboard;

  /// No description provided for @identityKindCertificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate'**
  String get identityKindCertificate;

  /// No description provided for @identityKindSshAgent.
  ///
  /// In en, this message translates to:
  /// **'SSH Agent'**
  String get identityKindSshAgent;

  /// No description provided for @identityKindHardwareKey.
  ///
  /// In en, this message translates to:
  /// **'Hardware Key'**
  String get identityKindHardwareKey;

  /// No description provided for @identityUserLabel.
  ///
  /// In en, this message translates to:
  /// **'user {username}'**
  String identityUserLabel(String username);

  /// No description provided for @identityPrincipalLabel.
  ///
  /// In en, this message translates to:
  /// **'principal {principal}'**
  String identityPrincipalLabel(String principal);

  /// No description provided for @snippetInsertTooltip.
  ///
  /// In en, this message translates to:
  /// **'Insert into active terminal'**
  String get snippetInsertTooltip;

  /// No description provided for @snippetRunTooltip.
  ///
  /// In en, this message translates to:
  /// **'Run in active terminal'**
  String get snippetRunTooltip;

  /// No description provided for @snippetEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit snippet'**
  String get snippetEditTooltip;

  /// No description provided for @snippetDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete snippet'**
  String get snippetDeleteTooltip;

  /// No description provided for @snippetDialogEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Snippet'**
  String get snippetDialogEditTitle;

  /// No description provided for @snippetDialogAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Snippet'**
  String get snippetDialogAddTitle;

  /// No description provided for @snippetNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get snippetNameLabel;

  /// No description provided for @snippetNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. Restart nginx'**
  String get snippetNamePlaceholder;

  /// No description provided for @snippetCommandLabel.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get snippetCommandLabel;

  /// No description provided for @snippetCommandPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'e.g. sudo systemctl restart nginx'**
  String get snippetCommandPlaceholder;

  /// No description provided for @snippetTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get snippetTagsLabel;

  /// No description provided for @snippetConfirmBeforeRun.
  ///
  /// In en, this message translates to:
  /// **'Confirm before run'**
  String get snippetConfirmBeforeRun;

  /// No description provided for @snippetCollapseEditorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show snippet details'**
  String get snippetCollapseEditorTooltip;

  /// No description provided for @snippetEditorKeysHint.
  ///
  /// In en, this message translates to:
  /// **'Tab and Shift+Tab adjust indentation. Esc moves to the next field.'**
  String get snippetEditorKeysHint;

  /// No description provided for @snippetCursorPosition.
  ///
  /// In en, this message translates to:
  /// **'Ln {line}, Col {column}'**
  String snippetCursorPosition(int line, int column);

  /// No description provided for @snippetDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get snippetDiscardTitle;

  /// No description provided for @snippetDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your changes to this snippet have not been saved.'**
  String get snippetDiscardBody;

  /// No description provided for @snippetDiscardAction.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get snippetDiscardAction;

  /// No description provided for @snippetExpandEditorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Expand editor'**
  String get snippetExpandEditorTooltip;

  /// No description provided for @snippetAddTagsHint.
  ///
  /// In en, this message translates to:
  /// **'Add tags'**
  String get snippetAddTagsHint;

  /// No description provided for @snippetAddTagHint.
  ///
  /// In en, this message translates to:
  /// **'Add tag'**
  String get snippetAddTagHint;

  /// No description provided for @snippetRemoveTagTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove tag'**
  String get snippetRemoveTagTooltip;

  /// No description provided for @snippetRunTitle.
  ///
  /// In en, this message translates to:
  /// **'Run snippet?'**
  String get snippetRunTitle;

  /// No description provided for @snippetDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete snippet?'**
  String get snippetDeleteTitle;

  /// No description provided for @snippetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Snippet could not be saved.'**
  String get snippetSaveFailed;

  /// No description provided for @snippetErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the snippet.'**
  String get snippetErrorNameRequired;

  /// No description provided for @snippetErrorCommandRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the command to save.'**
  String get snippetErrorCommandRequired;

  /// No description provided for @snippetErrorNotFound.
  ///
  /// In en, this message translates to:
  /// **'This snippet no longer exists.'**
  String get snippetErrorNotFound;

  /// No description provided for @snippetSentSnack.
  ///
  /// In en, this message translates to:
  /// **'Snippet sent to terminal.'**
  String get snippetSentSnack;

  /// No description provided for @snippetInsertedSnack.
  ///
  /// In en, this message translates to:
  /// **'Snippet inserted into terminal.'**
  String get snippetInsertedSnack;

  /// No description provided for @snippetNoTerminalSnack.
  ///
  /// In en, this message translates to:
  /// **'Open a connected terminal tab first.'**
  String get snippetNoTerminalSnack;

  /// No description provided for @snippetDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Snippet deleted.'**
  String get snippetDeletedSnack;

  /// No description provided for @snippetDeleteFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Snippet could not be deleted.'**
  String get snippetDeleteFailedSnack;

  /// No description provided for @syncDevicesDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync Devices'**
  String get syncDevicesDialogTitle;

  /// No description provided for @syncDeviceRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String syncDeviceRemoveTitle(String name);

  /// No description provided for @syncDeviceRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the encrypted sync device record from this vault.'**
  String get syncDeviceRemoveBody;

  /// No description provided for @syncDeviceRemovedSnack.
  ///
  /// In en, this message translates to:
  /// **'Sync device removed.'**
  String get syncDeviceRemovedSnack;

  /// No description provided for @syncDeviceRemoveFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Sync device could not be removed.'**
  String get syncDeviceRemoveFailedSnack;

  /// No description provided for @syncDeviceResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset sync device?'**
  String get syncDeviceResetTitle;

  /// No description provided for @syncDeviceResetBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the current device registration from encrypted sync and creates a new local device identity. Other devices will see the old device as removed.'**
  String get syncDeviceResetBody;

  /// No description provided for @syncDeviceResetSnack.
  ///
  /// In en, this message translates to:
  /// **'Sync device reset. A new registration will be created on the next sync.'**
  String get syncDeviceResetSnack;

  /// No description provided for @syncDeviceResetFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Sync device could not be reset.'**
  String get syncDeviceResetFailedSnack;

  /// No description provided for @syncDevicesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No sync devices yet'**
  String get syncDevicesEmptyTitle;

  /// No description provided for @syncDevicesEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'This device will be registered here after the first successful encrypted sync.'**
  String get syncDevicesEmptyBody;

  /// No description provided for @syncDeviceRemoveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove device'**
  String get syncDeviceRemoveTooltip;

  /// No description provided for @syncDevicesWillRegister.
  ///
  /// In en, this message translates to:
  /// **'This device will be registered on first sync.'**
  String get syncDevicesWillRegister;

  /// No description provided for @syncDeviceSingleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{name} registered for encrypted sync.'**
  String syncDeviceSingleSubtitle(String name);

  /// No description provided for @syncDevicesRegisteredSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 device registered.} other{{count} devices registered.}}'**
  String syncDevicesRegisteredSubtitle(num count);

  /// No description provided for @syncDevicesMultipleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} devices registered. Last writer: {name}.'**
  String syncDevicesMultipleSubtitle(num count, String name);

  /// No description provided for @syncDeviceThisDevice.
  ///
  /// In en, this message translates to:
  /// **'{name} (this device)'**
  String syncDeviceThisDevice(String name);

  /// No description provided for @syncDeviceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{platform} / last seen {time}'**
  String syncDeviceSubtitle(String platform, String time);

  /// No description provided for @webDavSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'WebDAV Sync'**
  String get webDavSyncTitle;

  /// No description provided for @webDavEndpointLabel.
  ///
  /// In en, this message translates to:
  /// **'Endpoint'**
  String get webDavEndpointLabel;

  /// No description provided for @webDavEndpointHint.
  ///
  /// In en, this message translates to:
  /// **'https://example.com/webdav'**
  String get webDavEndpointHint;

  /// No description provided for @webDavUsernameLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get webDavUsernameLabel;

  /// No description provided for @webDavPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get webDavPasswordLabel;

  /// No description provided for @webDavPasswordKeepLabel.
  ///
  /// In en, this message translates to:
  /// **'Password (leave blank to keep)'**
  String get webDavPasswordKeepLabel;

  /// No description provided for @webDavBasePathLabel.
  ///
  /// In en, this message translates to:
  /// **'Base path'**
  String get webDavBasePathLabel;

  /// No description provided for @webDavEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable WebDAV sync'**
  String get webDavEnableTitle;

  /// No description provided for @webDavAllowHttpTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow HTTP endpoint'**
  String get webDavAllowHttpTitle;

  /// No description provided for @webDavEnableMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Enable sync'**
  String get webDavEnableMobileLabel;

  /// No description provided for @webDavAllowHttpMobileLabel.
  ///
  /// In en, this message translates to:
  /// **'Allow HTTP'**
  String get webDavAllowHttpMobileLabel;

  /// No description provided for @webDavUseHttpTitle.
  ///
  /// In en, this message translates to:
  /// **'Use HTTP WebDAV?'**
  String get webDavUseHttpTitle;

  /// No description provided for @webDavUseHttpBody.
  ///
  /// In en, this message translates to:
  /// **'HTTP sync can expose metadata and credentials in transit. Use only for trusted local test servers.'**
  String get webDavUseHttpBody;

  /// No description provided for @webDavAllowHttpAction.
  ///
  /// In en, this message translates to:
  /// **'Allow HTTP'**
  String get webDavAllowHttpAction;

  /// No description provided for @webDavSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'WebDAV sync settings saved.'**
  String get webDavSavedSnack;

  /// No description provided for @webDavRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove WebDAV sync?'**
  String get webDavRemoveTitle;

  /// No description provided for @webDavRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the local WebDAV configuration and stored password.'**
  String get webDavRemoveBody;

  /// No description provided for @webDavRemovedSnack.
  ///
  /// In en, this message translates to:
  /// **'WebDAV sync settings removed.'**
  String get webDavRemovedSnack;

  /// Title of the dialog shown when enabling WebDAV sync against a location that already holds a different Serlink vault.
  ///
  /// In en, this message translates to:
  /// **'Remote already has another Serlink vault'**
  String get webDavRemoteVaultMismatchTitle;

  /// Body of the dialog shown when enabling WebDAV sync against a location that already holds a different Serlink vault.
  ///
  /// In en, this message translates to:
  /// **'This WebDAV location already contains sync data for a different Serlink vault. You can replace the remote data with this device\'\'s vault, or restore this device from the remote vault.'**
  String get webDavRemoteVaultMismatchBody;

  /// Button that keeps this device's vault and overwrites the remote WebDAV sync data.
  ///
  /// In en, this message translates to:
  /// **'Keep Local Data and Replace Remote'**
  String get webDavReplaceRemoteAction;

  /// Button that adopts the remote WebDAV vault and replaces this device's local vault data.
  ///
  /// In en, this message translates to:
  /// **'Restore This Device from Remote'**
  String get webDavRestoreFromRemoteAction;

  /// Title of the confirmation shown before overwriting remote WebDAV sync data with the local vault.
  ///
  /// In en, this message translates to:
  /// **'Replace the remote vault?'**
  String get webDavReplaceRemoteConfirmTitle;

  /// Body of the confirmation shown before overwriting remote WebDAV sync data with the local vault.
  ///
  /// In en, this message translates to:
  /// **'The remote Serlink sync data will be overwritten with this device\'\'s vault. This cannot be undone.'**
  String get webDavReplaceRemoteConfirmBody;

  /// Title of the confirmation shown before replacing local vault data with the remote WebDAV vault.
  ///
  /// In en, this message translates to:
  /// **'Restore this device from the remote vault?'**
  String get webDavRestoreFromRemoteConfirmTitle;

  /// Body of the confirmation shown before replacing local vault data with the remote WebDAV vault.
  ///
  /// In en, this message translates to:
  /// **'The current vault data on this device will be replaced by the remote vault, and this device will lock. Unlock with the remote vault passphrase. A local backup is created first.'**
  String get webDavRestoreFromRemoteConfirmBody;

  /// No description provided for @credentialsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Credentials'**
  String get credentialsDialogTitle;

  /// No description provided for @credentialsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No credentials stored'**
  String get credentialsEmptyTitle;

  /// No description provided for @credentialsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Imported passwords, private keys, certificates, and identity metadata will appear here.'**
  String get credentialsEmptyBody;

  /// No description provided for @credentialsEditTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit credential'**
  String get credentialsEditTooltip;

  /// No description provided for @credentialsDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete credential'**
  String get credentialsDeleteTooltip;

  /// No description provided for @credentialUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Credential updated.'**
  String get credentialUpdatedSnack;

  /// No description provided for @credentialDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete credential?'**
  String get credentialDeleteTitle;

  /// No description provided for @credentialDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the credential and its encrypted secret material.'**
  String get credentialDeleteBody;

  /// No description provided for @credentialDeleteLinkedBody.
  ///
  /// In en, this message translates to:
  /// **'This credential is still linked to: {hosts}. Delete it only after removing those host links.'**
  String credentialDeleteLinkedBody(String hosts);

  /// No description provided for @credentialDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Credential deleted.'**
  String get credentialDeletedSnack;

  /// No description provided for @credentialDeleteFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Credential could not be deleted.'**
  String get credentialDeleteFailedSnack;

  /// No description provided for @credentialAddedSnack.
  ///
  /// In en, this message translates to:
  /// **'Credential added.'**
  String get credentialAddedSnack;

  /// No description provided for @credentialGenerateKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Generate key pair'**
  String get credentialGenerateKeyAction;

  /// No description provided for @credentialGeneratedPublicKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Public key'**
  String get credentialGeneratedPublicKeyLabel;

  /// No description provided for @credentialGeneratedPublicKeyNote.
  ///
  /// In en, this message translates to:
  /// **'Add this public key to the server\'\'s authorized_keys. The private key stays encrypted in the vault.'**
  String get credentialGeneratedPublicKeyNote;

  /// No description provided for @credentialCopyPublicKeyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy public key'**
  String get credentialCopyPublicKeyTooltip;

  /// No description provided for @credentialPublicKeyCopiedSnack.
  ///
  /// In en, this message translates to:
  /// **'Public key copied.'**
  String get credentialPublicKeyCopiedSnack;

  /// No description provided for @credentialKeyGenerationFailed.
  ///
  /// In en, this message translates to:
  /// **'Key generation failed.'**
  String get credentialKeyGenerationFailed;

  /// No description provided for @knownHostsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Known Hosts'**
  String get knownHostsDialogTitle;

  /// No description provided for @knownHostsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No trusted fingerprints'**
  String get knownHostsEmptyTitle;

  /// No description provided for @knownHostsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Host fingerprints accepted during connection review will be listed here.'**
  String get knownHostsEmptyBody;

  /// No description provided for @knownHostDeleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete known host'**
  String get knownHostDeleteTooltip;

  /// No description provided for @knownHostDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete known host?'**
  String get knownHostDeleteTitle;

  /// No description provided for @knownHostDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the stored fingerprint for {host}. The next connection will require confirmation again.'**
  String knownHostDeleteBody(String host);

  /// No description provided for @knownHostDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Known host deleted.'**
  String get knownHostDeletedSnack;

  /// No description provided for @knownHostDeleteFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Known host could not be deleted.'**
  String get knownHostDeleteFailedSnack;

  /// No description provided for @startAction.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startAction;

  /// No description provided for @stopAction.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopAction;

  /// No description provided for @uploadAction.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get uploadAction;

  /// No description provided for @downloadAction.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadAction;

  /// No description provided for @moveAction.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get moveAction;

  /// No description provided for @replaceAction.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replaceAction;

  /// No description provided for @mergeAction.
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get mergeAction;

  /// No description provided for @copiedAction.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedAction;

  /// No description provided for @clearAllAction.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAllAction;

  /// No description provided for @selectAllAction.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAllAction;

  /// No description provided for @restartAction.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restartAction;

  /// No description provided for @reconnectAction.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnectAction;

  /// No description provided for @windowCloseActiveTerminalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Close active terminals?'**
  String get windowCloseActiveTerminalsTitle;

  /// No description provided for @windowCloseActiveTerminalsBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 active terminal pane is still running. Closing this window will disconnect it.} other{{count} active terminal panes are still running. Closing this window will disconnect them.}}'**
  String windowCloseActiveTerminalsBody(num count);

  /// No description provided for @windowCloseWindowAction.
  ///
  /// In en, this message translates to:
  /// **'Close Window'**
  String get windowCloseWindowAction;

  /// No description provided for @windowCloseLabel.
  ///
  /// In en, this message translates to:
  /// **'Close window'**
  String get windowCloseLabel;

  /// No description provided for @windowMinimizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimize window'**
  String get windowMinimizeLabel;

  /// No description provided for @windowZoomLabel.
  ///
  /// In en, this message translates to:
  /// **'Zoom window'**
  String get windowZoomLabel;

  /// No description provided for @hostEditMenu.
  ///
  /// In en, this message translates to:
  /// **'Edit host'**
  String get hostEditMenu;

  /// No description provided for @hostDuplicateMenu.
  ///
  /// In en, this message translates to:
  /// **'Duplicate session'**
  String get hostDuplicateMenu;

  /// No description provided for @hostDuplicateTitle.
  ///
  /// In en, this message translates to:
  /// **'Duplicate session'**
  String get hostDuplicateTitle;

  /// No description provided for @hostDeleteMenu.
  ///
  /// In en, this message translates to:
  /// **'Delete host'**
  String get hostDeleteMenu;

  /// No description provided for @hostTerminalAction.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get hostTerminalAction;

  /// No description provided for @hostSftpAction.
  ///
  /// In en, this message translates to:
  /// **'SFTP'**
  String get hostSftpAction;

  /// No description provided for @hostTrustTrusted.
  ///
  /// In en, this message translates to:
  /// **'trusted'**
  String get hostTrustTrusted;

  /// No description provided for @hostTrustVerify.
  ///
  /// In en, this message translates to:
  /// **'verify'**
  String get hostTrustVerify;

  /// No description provided for @hostTrustChanged.
  ///
  /// In en, this message translates to:
  /// **'changed'**
  String get hostTrustChanged;

  /// No description provided for @tabsCloseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close tab'**
  String get tabsCloseTooltip;

  /// No description provided for @tabsNewConnectionTooltip.
  ///
  /// In en, this message translates to:
  /// **'New connection'**
  String get tabsNewConnectionTooltip;

  /// No description provided for @terminalToolbarMoreActionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'More terminal actions'**
  String get terminalToolbarMoreActionsTooltip;

  /// No description provided for @localShellInactive.
  ///
  /// In en, this message translates to:
  /// **'Local shell is not running.'**
  String get localShellInactive;

  /// No description provided for @connectionInactive.
  ///
  /// In en, this message translates to:
  /// **'Connection is not active.'**
  String get connectionInactive;

  /// No description provided for @sessionDisconnectedMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted. Reconnect starts a new session.'**
  String get sessionDisconnectedMessage;

  /// No description provided for @connectionFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection failed.'**
  String get connectionFailedMessage;

  /// No description provided for @connectionProfileVaultLockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault before starting a new connection.'**
  String get connectionProfileVaultLockedMessage;

  /// No description provided for @connectionProfileNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection profile could not be found.'**
  String get connectionProfileNotFoundMessage;

  /// No description provided for @connectionProfileHostNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Host could not be found.'**
  String get connectionProfileHostNotFoundMessage;

  /// No description provided for @connectionProfileIdentityNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Identity could not be found.'**
  String get connectionProfileIdentityNotFoundMessage;

  /// No description provided for @connectionProfileNoAuthMethodsMessage.
  ///
  /// In en, this message translates to:
  /// **'This host has no identity configured.'**
  String get connectionProfileNoAuthMethodsMessage;

  /// No description provided for @connectionProfileJumpChainTooDeepMessage.
  ///
  /// In en, this message translates to:
  /// **'Jump host chain has too many hops.'**
  String get connectionProfileJumpChainTooDeepMessage;

  /// No description provided for @connectionProfileJumpCycleMessage.
  ///
  /// In en, this message translates to:
  /// **'Jump host chain contains a cycle.'**
  String get connectionProfileJumpCycleMessage;

  /// No description provided for @connectionProfileSshAgentUnsupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH agent authentication is not available on this platform.'**
  String get connectionProfileSshAgentUnsupportedMessage;

  /// No description provided for @connectionProfileHardwareKeyUnsupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Hardware key authentication is not available on this platform.'**
  String get connectionProfileHardwareKeyUnsupportedMessage;

  /// No description provided for @connectionProfileIdentitySecretMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'Identity does not reference a secret record.'**
  String get connectionProfileIdentitySecretMissingMessage;

  /// No description provided for @connectionProfileSecretNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'Secret record could not be found.'**
  String get connectionProfileSecretNotFoundMessage;

  /// No description provided for @connectionProfilePasswordMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'Identity does not contain a password.'**
  String get connectionProfilePasswordMissingMessage;

  /// No description provided for @connectionProfilePrivateKeyMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'Identity does not contain a private key.'**
  String get connectionProfilePrivateKeyMissingMessage;

  /// No description provided for @connectionProfileCertificateMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'Identity does not contain an OpenSSH certificate.'**
  String get connectionProfileCertificateMissingMessage;

  /// No description provided for @sshAuthAgentUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH agent is not available.'**
  String get sshAuthAgentUnavailableMessage;

  /// No description provided for @sshAuthHardwareKeyUnsupportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Hardware security key authentication requires platform support.'**
  String get sshAuthHardwareKeyUnsupportedMessage;

  /// No description provided for @sshAuthAgentEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH agent has no loaded identities.'**
  String get sshAuthAgentEmptyMessage;

  /// No description provided for @sshAuthEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection profile does not contain a supported authentication method.'**
  String get sshAuthEmptyMessage;

  /// No description provided for @sshAuthCertificateInvalidMessage.
  ///
  /// In en, this message translates to:
  /// **'OpenSSH certificate material is invalid.'**
  String get sshAuthCertificateInvalidMessage;

  /// No description provided for @sshAgentSignRejectedMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH agent rejected the signing request. Approve the request in your password manager or SSH agent and try again.'**
  String get sshAgentSignRejectedMessage;

  /// No description provided for @sshAgentSignTimedOutMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH agent closed the signing request before approving it. Unlock or approve the request in your password manager or SSH agent and try again.'**
  String get sshAgentSignTimedOutMessage;

  /// No description provided for @sshAgentSignCancelledMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH agent signing was cancelled.'**
  String get sshAgentSignCancelledMessage;

  /// No description provided for @sshAuthenticationFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH authentication failed.'**
  String get sshAuthenticationFailedMessage;

  /// No description provided for @sshHostKeyRejectedMessage.
  ///
  /// In en, this message translates to:
  /// **'SSH host key verification failed.'**
  String get sshHostKeyRejectedMessage;

  /// No description provided for @sshConnectionTimeoutMessage.
  ///
  /// In en, this message translates to:
  /// **'Connection timed out.'**
  String get sshConnectionTimeoutMessage;

  /// No description provided for @sshAgentApprovalNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'SSH key approval needed'**
  String get sshAgentApprovalNoticeTitle;

  /// No description provided for @sshAgentApprovalNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'Approve the SSH key request in your password manager or SSH agent to connect to {host}.'**
  String sshAgentApprovalNoticeBody(String host);

  /// No description provided for @localTerminalExitedMessage.
  ///
  /// In en, this message translates to:
  /// **'Local shell exited. Restart opens a new shell.'**
  String get localTerminalExitedMessage;

  /// No description provided for @localTerminalFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Local terminal failed.'**
  String get localTerminalFailedMessage;

  /// No description provided for @localTerminalShellMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'No local shell executable was found.'**
  String get localTerminalShellMissingMessage;

  /// No description provided for @localTerminalStartFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Local terminal could not start.'**
  String get localTerminalStartFailedMessage;

  /// No description provided for @localShellTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Shell'**
  String get localShellTitle;

  /// No description provided for @terminalSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search terminal'**
  String get terminalSearchTooltip;

  /// No description provided for @terminalOpenSftpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open SFTP tab'**
  String get terminalOpenSftpTooltip;

  /// No description provided for @terminalSplitRightTooltip.
  ///
  /// In en, this message translates to:
  /// **'Split right'**
  String get terminalSplitRightTooltip;

  /// No description provided for @terminalSplitDownTooltip.
  ///
  /// In en, this message translates to:
  /// **'Split down'**
  String get terminalSplitDownTooltip;

  /// No description provided for @terminalClosePaneTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close pane'**
  String get terminalClosePaneTooltip;

  /// No description provided for @terminalPaneSessionLabel.
  ///
  /// In en, this message translates to:
  /// **'Session {index}'**
  String terminalPaneSessionLabel(int index);

  /// No description provided for @terminalSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminal Settings'**
  String get terminalSettingsTitle;

  /// No description provided for @terminalForwardingUpdating.
  ///
  /// In en, this message translates to:
  /// **'Updating port forwarding'**
  String get terminalForwardingUpdating;

  /// No description provided for @terminalForwardingManage.
  ///
  /// In en, this message translates to:
  /// **'Manage port forwarding'**
  String get terminalForwardingManage;

  /// No description provided for @terminalForwardingManageActive.
  ///
  /// In en, this message translates to:
  /// **'Manage port forwarding ({count} active)'**
  String terminalForwardingManageActive(num count);

  /// No description provided for @terminalNoSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get terminalNoSearchResults;

  /// No description provided for @terminalPreviousMatchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get terminalPreviousMatchTooltip;

  /// No description provided for @terminalNextMatchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get terminalNextMatchTooltip;

  /// No description provided for @terminalCloseSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Close search'**
  String get terminalCloseSearchTooltip;

  /// No description provided for @terminalAppearanceSection.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get terminalAppearanceSection;

  /// No description provided for @terminalDarkThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme in dark mode'**
  String get terminalDarkThemeLabel;

  /// No description provided for @terminalLightThemeLabel.
  ///
  /// In en, this message translates to:
  /// **'Theme in light mode'**
  String get terminalLightThemeLabel;

  /// No description provided for @terminalLayoutSection.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get terminalLayoutSection;

  /// No description provided for @terminalFontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Font size'**
  String get terminalFontSizeLabel;

  /// No description provided for @terminalLineHeightLabel.
  ///
  /// In en, this message translates to:
  /// **'Line height'**
  String get terminalLineHeightLabel;

  /// No description provided for @terminalScrollbackLabel.
  ///
  /// In en, this message translates to:
  /// **'Scrollback'**
  String get terminalScrollbackLabel;

  /// No description provided for @terminalSaveForHostAction.
  ///
  /// In en, this message translates to:
  /// **'Save for host'**
  String get terminalSaveForHostAction;

  /// No description provided for @terminalUseGlobalAction.
  ///
  /// In en, this message translates to:
  /// **'Use global'**
  String get terminalUseGlobalAction;

  /// No description provided for @terminalFontLabel.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get terminalFontLabel;

  /// No description provided for @terminalBundledFont.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get terminalBundledFont;

  /// No description provided for @terminalSearchFontsHint.
  ///
  /// In en, this message translates to:
  /// **'Search fonts'**
  String get terminalSearchFontsHint;

  /// No description provided for @terminalSelectFontHint.
  ///
  /// In en, this message translates to:
  /// **'Select a font'**
  String get terminalSelectFontHint;

  /// No description provided for @terminalCustomFamilyLabel.
  ///
  /// In en, this message translates to:
  /// **'Custom family'**
  String get terminalCustomFamilyLabel;

  /// No description provided for @terminalCustomFamilyHelper.
  ///
  /// In en, this message translates to:
  /// **'Type an installed font family, then apply. Nerd Font icons use the built-in font with ordinary fonts.'**
  String get terminalCustomFamilyHelper;

  /// No description provided for @terminalCustomFamilyHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. JetBrains Mono'**
  String get terminalCustomFamilyHint;

  /// No description provided for @terminalApplyCustomFontTooltip.
  ///
  /// In en, this message translates to:
  /// **'Apply custom font'**
  String get terminalApplyCustomFontTooltip;

  /// No description provided for @terminalScanningFonts.
  ///
  /// In en, this message translates to:
  /// **'Scanning fonts'**
  String get terminalScanningFonts;

  /// No description provided for @terminalNerdFontReady.
  ///
  /// In en, this message translates to:
  /// **'Nerd Font ready'**
  String get terminalNerdFontReady;

  /// No description provided for @terminalNoNerdFont.
  ///
  /// In en, this message translates to:
  /// **'No Nerd Font'**
  String get terminalNoNerdFont;

  /// No description provided for @terminalLifecycleRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get terminalLifecycleRunning;

  /// No description provided for @terminalLifecycleStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get terminalLifecycleStarting;

  /// No description provided for @terminalLifecycleExited.
  ///
  /// In en, this message translates to:
  /// **'Exited'**
  String get terminalLifecycleExited;

  /// No description provided for @terminalCopyRequestTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy text from this terminal?'**
  String get terminalCopyRequestTitle;

  /// No description provided for @terminalCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy terminal text.'**
  String get terminalCopyFailed;

  /// No description provided for @terminalPasteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not paste into the terminal.'**
  String get terminalPasteFailed;

  /// No description provided for @terminalLifecycleFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get terminalLifecycleFailed;

  /// No description provided for @terminalLifecycleStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping'**
  String get terminalLifecycleStopping;

  /// No description provided for @terminalLifecycleConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get terminalLifecycleConnected;

  /// No description provided for @terminalLifecycleConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get terminalLifecycleConnecting;

  /// No description provided for @terminalLifecycleReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get terminalLifecycleReconnecting;

  /// No description provided for @terminalLifecycleDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get terminalLifecycleDisconnected;

  /// No description provided for @terminalLifecyclePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get terminalLifecyclePreparing;

  /// No description provided for @terminalLifecycleVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying'**
  String get terminalLifecycleVerifying;

  /// No description provided for @terminalLifecycleAuthenticating.
  ///
  /// In en, this message translates to:
  /// **'Authenticating'**
  String get terminalLifecycleAuthenticating;

  /// No description provided for @terminalLifecycleDisconnecting.
  ///
  /// In en, this message translates to:
  /// **'Disconnecting'**
  String get terminalLifecycleDisconnecting;

  /// No description provided for @terminalLifecycleIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get terminalLifecycleIdle;

  /// No description provided for @forwardingDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Port Forwarding'**
  String get forwardingDialogTitle;

  /// No description provided for @forwardingLocalTitle.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get forwardingLocalTitle;

  /// No description provided for @forwardingLocalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Expose a remote service on this device.'**
  String get forwardingLocalSubtitle;

  /// No description provided for @forwardingRemoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get forwardingRemoteTitle;

  /// No description provided for @forwardingRemoteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Expose a local service on the remote host.'**
  String get forwardingRemoteSubtitle;

  /// No description provided for @forwardingSocksTitle.
  ///
  /// In en, this message translates to:
  /// **'SOCKS Proxy'**
  String get forwardingSocksTitle;

  /// No description provided for @forwardingSocksSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start a local dynamic proxy for this SSH session.'**
  String get forwardingSocksSubtitle;

  /// No description provided for @forwardingLocalPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Local port'**
  String get forwardingLocalPortLabel;

  /// No description provided for @forwardingRemoteHostLabel.
  ///
  /// In en, this message translates to:
  /// **'Remote host'**
  String get forwardingRemoteHostLabel;

  /// No description provided for @forwardingRemotePortLabel.
  ///
  /// In en, this message translates to:
  /// **'Remote port'**
  String get forwardingRemotePortLabel;

  /// No description provided for @forwardingBindHostLabel.
  ///
  /// In en, this message translates to:
  /// **'Bind host'**
  String get forwardingBindHostLabel;

  /// No description provided for @forwardingBindPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Bind port'**
  String get forwardingBindPortLabel;

  /// No description provided for @forwardingLocalHostLabel.
  ///
  /// In en, this message translates to:
  /// **'Local host'**
  String get forwardingLocalHostLabel;

  /// No description provided for @forwardingLocalValidationError.
  ///
  /// In en, this message translates to:
  /// **'Ports must be 1-65535 and remote host is required.'**
  String get forwardingLocalValidationError;

  /// No description provided for @forwardingRemoteValidationError.
  ///
  /// In en, this message translates to:
  /// **'Bind host, local host, and ports must be valid.'**
  String get forwardingRemoteValidationError;

  /// No description provided for @forwardingDynamicValidationError.
  ///
  /// In en, this message translates to:
  /// **'Bind host and port must be valid.'**
  String get forwardingDynamicValidationError;

  /// No description provided for @forwardingLocalStartedSnack.
  ///
  /// In en, this message translates to:
  /// **'Local port forward started.'**
  String get forwardingLocalStartedSnack;

  /// No description provided for @forwardingLocalStartFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Local port forward could not start.'**
  String get forwardingLocalStartFailedSnack;

  /// No description provided for @forwardingLocalStoppedSnack.
  ///
  /// In en, this message translates to:
  /// **'Local port forward stopped.'**
  String get forwardingLocalStoppedSnack;

  /// No description provided for @forwardingLocalStopFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Local port forward could not stop.'**
  String get forwardingLocalStopFailedSnack;

  /// No description provided for @forwardingRemoteStartedSnack.
  ///
  /// In en, this message translates to:
  /// **'Remote port forward started.'**
  String get forwardingRemoteStartedSnack;

  /// No description provided for @forwardingRemoteStartFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Remote port forward could not start.'**
  String get forwardingRemoteStartFailedSnack;

  /// No description provided for @forwardingRemoteStoppedSnack.
  ///
  /// In en, this message translates to:
  /// **'Remote port forward stopped.'**
  String get forwardingRemoteStoppedSnack;

  /// No description provided for @forwardingRemoteStopFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Remote port forward could not stop.'**
  String get forwardingRemoteStopFailedSnack;

  /// No description provided for @forwardingSocksStartedSnack.
  ///
  /// In en, this message translates to:
  /// **'SOCKS proxy started.'**
  String get forwardingSocksStartedSnack;

  /// No description provided for @forwardingSocksStartFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'SOCKS proxy could not start.'**
  String get forwardingSocksStartFailedSnack;

  /// No description provided for @forwardingSocksStoppedSnack.
  ///
  /// In en, this message translates to:
  /// **'SOCKS proxy stopped.'**
  String get forwardingSocksStoppedSnack;

  /// No description provided for @forwardingSocksStopFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'SOCKS proxy could not stop.'**
  String get forwardingSocksStopFailedSnack;

  /// No description provided for @vaultCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create Vault'**
  String get vaultCreateTitle;

  /// No description provided for @vaultUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock Vault'**
  String get vaultUnlockTitle;

  /// No description provided for @vaultCreateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use a strong passphrase for hosts and keys.'**
  String get vaultCreateSubtitle;

  /// No description provided for @vaultUnlockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your passphrase to decrypt your workspace.'**
  String get vaultUnlockSubtitle;

  /// No description provided for @vaultNewPassphraseLabel.
  ///
  /// In en, this message translates to:
  /// **'New passphrase'**
  String get vaultNewPassphraseLabel;

  /// No description provided for @vaultPassphraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get vaultPassphraseLabel;

  /// No description provided for @vaultCreateAction.
  ///
  /// In en, this message translates to:
  /// **'Create Vault'**
  String get vaultCreateAction;

  /// Title of the dialog shown when iCloud already contains a Serlink vault while creating a new local vault.
  ///
  /// In en, this message translates to:
  /// **'An iCloud vault already exists'**
  String get vaultCreateICloudVaultExistsTitle;

  /// Body of the dialog shown when iCloud already contains a Serlink vault while creating a new local vault.
  ///
  /// In en, this message translates to:
  /// **'You can restore the existing vault by unlocking it with its own passphrase, or create a brand-new vault. Creating a new vault replaces the sync data stored in iCloud.'**
  String get vaultCreateICloudVaultExistsBody;

  /// Button that adopts the existing iCloud vault instead of creating a new local vault.
  ///
  /// In en, this message translates to:
  /// **'Restore iCloud Vault'**
  String get vaultCreateRestoreICloudVaultAction;

  /// Button that continues creating a new local vault even though iCloud already contains one.
  ///
  /// In en, this message translates to:
  /// **'Create New Vault Anyway'**
  String get vaultCreateNewAnywayAction;

  /// Title of the confirmation shown before creating a new vault that replaces existing iCloud sync data.
  ///
  /// In en, this message translates to:
  /// **'Replace iCloud sync data?'**
  String get vaultCreateReplaceICloudConfirmTitle;

  /// Body of the confirmation shown before creating a new vault that replaces existing iCloud sync data.
  ///
  /// In en, this message translates to:
  /// **'The new vault replaces the Serlink sync data already stored in iCloud. This cannot be undone.'**
  String get vaultCreateReplaceICloudConfirmBody;

  /// No description provided for @vaultUnlockAction.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get vaultUnlockAction;

  /// No description provided for @vaultUnlockWithDeviceAction.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics'**
  String get vaultUnlockWithDeviceAction;

  /// No description provided for @vaultUseRecoveryCodeAction.
  ///
  /// In en, this message translates to:
  /// **'Use recovery code'**
  String get vaultUseRecoveryCodeAction;

  /// No description provided for @vaultPassphraseRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a vault passphrase to continue.'**
  String get vaultPassphraseRequired;

  /// No description provided for @vaultInvalidPassphraseError.
  ///
  /// In en, this message translates to:
  /// **'Passphrase did not unlock the vault.'**
  String get vaultInvalidPassphraseError;

  /// Shown when a vault backup export is attempted without a vault.
  ///
  /// In en, this message translates to:
  /// **'Create or unlock a vault before exporting a backup.'**
  String get vaultBackupMissingVaultError;

  /// Fallback for a failed vault operation with redacted technical detail.
  ///
  /// In en, this message translates to:
  /// **'Vault operation failed: {detail}'**
  String vaultOperationFailedError(String detail);

  /// Fallback for a failed vault recovery action with redacted technical detail.
  ///
  /// In en, this message translates to:
  /// **'Vault recovery failed: {detail}'**
  String vaultRecoveryFailedError(String detail);

  /// Shown when a vault recovery action fails on a damaged local database.
  ///
  /// In en, this message translates to:
  /// **'The local Serlink database could not be read or restored.'**
  String get vaultDatabaseUnreadableError;

  /// Shown when the active Serlink profile is locked by another window.
  ///
  /// In en, this message translates to:
  /// **'This Serlink profile is already open in another window.'**
  String get appProfileLockedError;

  /// No description provided for @vaultInvalidRecoveryKeyError.
  ///
  /// In en, this message translates to:
  /// **'Recovery key did not unlock the vault.'**
  String get vaultInvalidRecoveryKeyError;

  /// No description provided for @vaultInvalidRecoveryKeyFormatError.
  ///
  /// In en, this message translates to:
  /// **'Recovery key format is not supported.'**
  String get vaultInvalidRecoveryKeyFormatError;

  /// No description provided for @vaultLocalUnlockNotEnabledError.
  ///
  /// In en, this message translates to:
  /// **'Biometric vault unlock is not enabled on this device.'**
  String get vaultLocalUnlockNotEnabledError;

  /// No description provided for @vaultLocalUnlockFailedError.
  ///
  /// In en, this message translates to:
  /// **'Biometric unlock failed. Use the vault passphrase.'**
  String get vaultLocalUnlockFailedError;

  /// No description provided for @vaultLocalUnlockUnavailableError.
  ///
  /// In en, this message translates to:
  /// **'Biometric authentication is not available on this device.'**
  String get vaultLocalUnlockUnavailableError;

  /// No description provided for @vaultEmptyPassphraseError.
  ///
  /// In en, this message translates to:
  /// **'Vault passphrase cannot be empty.'**
  String get vaultEmptyPassphraseError;

  /// No description provided for @vaultRecoveryKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery Key'**
  String get vaultRecoveryKeyTitle;

  /// No description provided for @vaultRecoveryKeySaveInstruction.
  ///
  /// In en, this message translates to:
  /// **'Save this key before continuing.'**
  String get vaultRecoveryKeySaveInstruction;

  /// No description provided for @vaultRecoveryKeyWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Save this key now'**
  String get vaultRecoveryKeyWarningTitle;

  /// No description provided for @vaultRecoveryKeyWarningBody.
  ///
  /// In en, this message translates to:
  /// **'This key is shown only once. If it is lost, Serlink cannot retrieve it for you.'**
  String get vaultRecoveryKeyWarningBody;

  /// No description provided for @vaultCopyRecoveryKeyAction.
  ///
  /// In en, this message translates to:
  /// **'Copy Recovery Key'**
  String get vaultCopyRecoveryKeyAction;

  /// No description provided for @vaultRecoveryKeySavedAction.
  ///
  /// In en, this message translates to:
  /// **'I have saved it'**
  String get vaultRecoveryKeySavedAction;

  /// No description provided for @vaultRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Vault recovery'**
  String get vaultRecoveryTitle;

  /// No description provided for @vaultRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Vault recovery tools are available.'**
  String get vaultRecoveryBody;

  /// Recovery surface title when local vault data cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Local vault data is damaged'**
  String get vaultRecoveryLocalDataTitle;

  /// Recovery surface body when local vault data cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Serlink cannot read the vault data stored on this device. You can usually recover it from the automatic backup or a backup file.'**
  String get vaultRecoveryLocalDataBody;

  /// Recovery surface title when only the cloud sync data is damaged.
  ///
  /// In en, this message translates to:
  /// **'Cloud sync data needs repair'**
  String get vaultRecoveryCloudSyncTitle;

  /// Recovery surface body when only the cloud sync data is damaged.
  ///
  /// In en, this message translates to:
  /// **'The vault data on this device is not affected. Open Settings → Sync to repair the cloud sync data.'**
  String get vaultRecoveryCloudSyncBody;

  /// Recovery surface title when some vault records fail authentication.
  ///
  /// In en, this message translates to:
  /// **'Some vault records are damaged'**
  String get vaultRecoveryRecordsDamagedTitle;

  /// Recovery surface body with the number of damaged vault records.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {# encrypted record could not be read. Quarantine it to keep using the rest of the vault.} other {# encrypted records could not be read. Quarantine them to keep using the rest of the vault.}}'**
  String vaultRecoveryRecordsDamagedBody(num count);

  /// Recovery surface action that restores from a backup file.
  ///
  /// In en, this message translates to:
  /// **'Import backup file'**
  String get vaultRecoveryImportBackupAction;

  /// Expands the technical failure detail on the recovery surface.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get vaultRecoveryViewDetailsAction;

  /// Collapses the technical failure detail on the recovery surface.
  ///
  /// In en, this message translates to:
  /// **'Hide details'**
  String get vaultRecoveryHideDetailsAction;

  /// No description provided for @vaultRestoreLatestBackupAction.
  ///
  /// In en, this message translates to:
  /// **'Restore from automatic backup'**
  String get vaultRestoreLatestBackupAction;

  /// No description provided for @vaultQuarantineRecordsAction.
  ///
  /// In en, this message translates to:
  /// **'Quarantine corrupt records'**
  String get vaultQuarantineRecordsAction;

  /// No description provided for @vaultCorruptRecordsQuarantinedSnack.
  ///
  /// In en, this message translates to:
  /// **'Corrupt records quarantined.'**
  String get vaultCorruptRecordsQuarantinedSnack;

  /// No description provided for @vaultResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Vault'**
  String get vaultResetTitle;

  /// No description provided for @vaultRecoveryCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Recovery Code'**
  String get vaultRecoveryCodeTitle;

  /// No description provided for @vaultResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reset only if you cannot unlock this vault with your passphrase or recovery code.'**
  String get vaultResetSubtitle;

  /// No description provided for @vaultRecoveryCodeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your recovery code to unlock this vault.'**
  String get vaultRecoveryCodeSubtitle;

  /// No description provided for @vaultRecoveryCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Recovery code'**
  String get vaultRecoveryCodeLabel;

  /// No description provided for @vaultRecoveryCodeHelper.
  ///
  /// In en, this message translates to:
  /// **'Paste the full recovery code.'**
  String get vaultRecoveryCodeHelper;

  /// No description provided for @vaultResetVaultAction.
  ///
  /// In en, this message translates to:
  /// **'Reset vault'**
  String get vaultResetVaultAction;

  /// No description provided for @vaultResetPermanentlyAction.
  ///
  /// In en, this message translates to:
  /// **'Reset Vault Permanently'**
  String get vaultResetPermanentlyAction;

  /// No description provided for @vaultRecoveryCodeRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a recovery code to continue.'**
  String get vaultRecoveryCodeRequired;

  /// No description provided for @vaultResetTypePhraseError.
  ///
  /// In en, this message translates to:
  /// **'Type {phrase} to confirm reset.'**
  String vaultResetTypePhraseError(String phrase);

  /// No description provided for @vaultResetTypePhraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Type {phrase}'**
  String vaultResetTypePhraseLabel(String phrase);

  /// No description provided for @vaultResetPhraseHelper.
  ///
  /// In en, this message translates to:
  /// **'The phrase is case-sensitive and required to reset.'**
  String get vaultResetPhraseHelper;

  /// No description provided for @vaultResetWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'This is permanent on this device'**
  String get vaultResetWarningTitle;

  /// No description provided for @vaultResetWarningRecords.
  ///
  /// In en, this message translates to:
  /// **'Encrypted hosts, identities, snippets, transfer history, sync settings, and recovery data will be deleted.'**
  String get vaultResetWarningRecords;

  /// No description provided for @vaultResetWarningSyncedDevices.
  ///
  /// In en, this message translates to:
  /// **'If this vault is synced, other devices using the same synced vault will also be reset and cleared.'**
  String get vaultResetWarningSyncedDevices;

  /// No description provided for @vaultResetWarningSecrets.
  ///
  /// In en, this message translates to:
  /// **'Reset does not recover your passphrase or reveal existing secrets.'**
  String get vaultResetWarningSecrets;

  /// No description provided for @vaultResetWarningBackup.
  ///
  /// In en, this message translates to:
  /// **'You will need a backup or a new vault before continuing.'**
  String get vaultResetWarningBackup;

  /// No description provided for @credentialEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Credential'**
  String get credentialEditTitle;

  /// No description provided for @credentialAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Credential'**
  String get credentialAddTitle;

  /// No description provided for @hostAddCredentialAction.
  ///
  /// In en, this message translates to:
  /// **'Add credential'**
  String get hostAddCredentialAction;

  /// No description provided for @credentialLoadingSecretSemantics.
  ///
  /// In en, this message translates to:
  /// **'Loading credential secret'**
  String get credentialLoadingSecretSemantics;

  /// No description provided for @credentialNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Credential name'**
  String get credentialNameLabel;

  /// No description provided for @credentialUsernameHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get credentialUsernameHintLabel;

  /// No description provided for @credentialPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get credentialPasswordLabel;

  /// No description provided for @credentialKeyboardResponsesLabel.
  ///
  /// In en, this message translates to:
  /// **'Keyboard responses'**
  String get credentialKeyboardResponsesLabel;

  /// No description provided for @credentialKeyboardResponsesHelper.
  ///
  /// In en, this message translates to:
  /// **'One response per line.'**
  String get credentialKeyboardResponsesHelper;

  /// No description provided for @credentialNoSecretMaterial.
  ///
  /// In en, this message translates to:
  /// **'This credential has no stored secret material.'**
  String get credentialNoSecretMaterial;

  /// No description provided for @credentialSecretLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Credential secret could not be loaded.'**
  String get credentialSecretLoadFailed;

  /// No description provided for @credentialSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Credential could not be saved.'**
  String get credentialSaveFailed;

  /// No description provided for @credentialSshPrivateKeyTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'SSH Private Key'**
  String get credentialSshPrivateKeyTypeLabel;

  /// No description provided for @credentialOpenSshCertificateTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'OpenSSH Certificate'**
  String get credentialOpenSshCertificateTypeLabel;

  /// No description provided for @credentialCertificateLabel.
  ///
  /// In en, this message translates to:
  /// **'Certificate'**
  String get credentialCertificateLabel;

  /// No description provided for @credentialImportCertificateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import certificate'**
  String get credentialImportCertificateTooltip;

  /// No description provided for @syncConflictReviewDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Review sync conflicts'**
  String get syncConflictReviewDialogTitle;

  /// No description provided for @syncConflictApplying.
  ///
  /// In en, this message translates to:
  /// **'Applying'**
  String get syncConflictApplying;

  /// No description provided for @syncConflictApplyMergeAction.
  ///
  /// In en, this message translates to:
  /// **'Apply merge'**
  String get syncConflictApplyMergeAction;

  /// No description provided for @syncConflictLocalLabel.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get syncConflictLocalLabel;

  /// No description provided for @syncConflictRemoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Remote'**
  String get syncConflictRemoteLabel;

  /// No description provided for @syncConflictUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'This record type currently requires whole-record resolution. Use the existing local or remote action for this conflict.'**
  String get syncConflictUnsupportedBody;

  /// No description provided for @syncConflictFieldCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 field differs} other{{count} fields differ}}'**
  String syncConflictFieldCount(num count);

  /// No description provided for @sftpParentFolderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Go to parent folder'**
  String get sftpParentFolderTooltip;

  /// No description provided for @sftpSearchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search files'**
  String get sftpSearchPlaceholder;

  /// No description provided for @sftpHideHiddenFilesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide hidden files'**
  String get sftpHideHiddenFilesTooltip;

  /// No description provided for @sftpShowHiddenFilesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Show hidden files'**
  String get sftpShowHiddenFilesTooltip;

  /// No description provided for @sftpOpenTerminalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open terminal tab'**
  String get sftpOpenTerminalTooltip;

  /// No description provided for @sftpUploadFileAction.
  ///
  /// In en, this message translates to:
  /// **'Upload file'**
  String get sftpUploadFileAction;

  /// No description provided for @sftpUploadFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Upload folder'**
  String get sftpUploadFolderAction;

  /// No description provided for @sftpNewFolderTooltip.
  ///
  /// In en, this message translates to:
  /// **'New folder'**
  String get sftpNewFolderTooltip;

  /// No description provided for @sftpRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get sftpRefreshTooltip;

  /// No description provided for @sftpWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'SFTP'**
  String get sftpWaitingTitle;

  /// No description provided for @sftpWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the SFTP connection.'**
  String get sftpWaitingBody;

  /// No description provided for @sftpStartFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'SFTP Start Folder'**
  String get sftpStartFolderTitle;

  /// No description provided for @sftpStartFolderBody.
  ///
  /// In en, this message translates to:
  /// **'Serlink could not list {path}. Choose a folder this account can access.'**
  String sftpStartFolderBody(String path);

  /// No description provided for @sftpErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'SFTP Error'**
  String get sftpErrorTitle;

  /// No description provided for @sftpEmptyFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Empty Folder'**
  String get sftpEmptyFolderTitle;

  /// No description provided for @sftpNoEntriesFilter.
  ///
  /// In en, this message translates to:
  /// **'No entries match the current filter.'**
  String get sftpNoEntriesFilter;

  /// No description provided for @sftpHiddenOnly.
  ///
  /// In en, this message translates to:
  /// **'This remote directory only contains hidden entries.'**
  String get sftpHiddenOnly;

  /// No description provided for @sftpNoVisible.
  ///
  /// In en, this message translates to:
  /// **'This remote directory has no visible entries.'**
  String get sftpNoVisible;

  /// No description provided for @sftpDirectoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Directory'**
  String get sftpDirectoryLabel;

  /// No description provided for @sftpFileLabel.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get sftpFileLabel;

  /// No description provided for @sftpSymlinkLabel.
  ///
  /// In en, this message translates to:
  /// **'Symlink'**
  String get sftpSymlinkLabel;

  /// No description provided for @sftpUnknownLabel.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get sftpUnknownLabel;

  /// No description provided for @sftpNewFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'New Folder'**
  String get sftpNewFolderTitle;

  /// No description provided for @sftpFolderNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder name'**
  String get sftpFolderNameLabel;

  /// No description provided for @sftpFolderCreatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Folder created.'**
  String get sftpFolderCreatedSnack;

  /// No description provided for @sftpSelectedFileNoPathSnack.
  ///
  /// In en, this message translates to:
  /// **'Selected file has no local path.'**
  String get sftpSelectedFileNoPathSnack;

  /// No description provided for @sftpUploadQueuedSnack.
  ///
  /// In en, this message translates to:
  /// **'Upload queued.'**
  String get sftpUploadQueuedSnack;

  /// No description provided for @sftpFolderUploadQueuedSnack.
  ///
  /// In en, this message translates to:
  /// **'Folder upload queued.'**
  String get sftpFolderUploadQueuedSnack;

  /// No description provided for @sftpFolderDownloadQueuedSnack.
  ///
  /// In en, this message translates to:
  /// **'Folder download queued.'**
  String get sftpFolderDownloadQueuedSnack;

  /// No description provided for @openExternalAction.
  ///
  /// In en, this message translates to:
  /// **'Open in…'**
  String get openExternalAction;

  /// No description provided for @sftpPreviewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview unavailable'**
  String get sftpPreviewUnavailable;

  /// No description provided for @sftpExternalOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Download this file to open it with another app.'**
  String get sftpExternalOpenBody;

  /// No description provided for @sftpDownloadAndOpenAction.
  ///
  /// In en, this message translates to:
  /// **'Download and open'**
  String get sftpDownloadAndOpenAction;

  /// No description provided for @sftpDownloadFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Download failed. Try again.'**
  String get sftpDownloadFailedSnack;

  /// No description provided for @sftpDownloadQueuedSnack.
  ///
  /// In en, this message translates to:
  /// **'Download queued.'**
  String get sftpDownloadQueuedSnack;

  /// No description provided for @sftpMergeRemoteFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge remote folder?'**
  String get sftpMergeRemoteFolderTitle;

  /// No description provided for @sftpReplaceRemoteFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace remote file?'**
  String get sftpReplaceRemoteFileTitle;

  /// No description provided for @sftpRemoteExistsOverwriteBody.
  ///
  /// In en, this message translates to:
  /// **'{path} already exists on the server. Matching files may be overwritten.'**
  String sftpRemoteExistsOverwriteBody(String path);

  /// No description provided for @sftpRemoteExistsBody.
  ///
  /// In en, this message translates to:
  /// **'{path} already exists on the server.'**
  String sftpRemoteExistsBody(String path);

  /// No description provided for @sftpMergeLocalFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Merge local folder?'**
  String get sftpMergeLocalFolderTitle;

  /// No description provided for @sftpReplaceLocalFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace local file?'**
  String get sftpReplaceLocalFileTitle;

  /// No description provided for @sftpLocalExistsOverwriteBody.
  ///
  /// In en, this message translates to:
  /// **'{path} already exists on this device. Matching files may be overwritten.'**
  String sftpLocalExistsOverwriteBody(String path);

  /// No description provided for @sftpLocalExistsBody.
  ///
  /// In en, this message translates to:
  /// **'{path} already exists on this device.'**
  String sftpLocalExistsBody(String path);

  /// No description provided for @sftpNewNameLabel.
  ///
  /// In en, this message translates to:
  /// **'New name'**
  String get sftpNewNameLabel;

  /// No description provided for @sftpTargetPathLabel.
  ///
  /// In en, this message translates to:
  /// **'Target path'**
  String get sftpTargetPathLabel;

  /// No description provided for @sftpTargetExistsSnack.
  ///
  /// In en, this message translates to:
  /// **'Target path already exists.'**
  String get sftpTargetExistsSnack;

  /// No description provided for @sftpEntryRenamedSnack.
  ///
  /// In en, this message translates to:
  /// **'Entry renamed.'**
  String get sftpEntryRenamedSnack;

  /// No description provided for @sftpEntryMovedSnack.
  ///
  /// In en, this message translates to:
  /// **'Entry moved.'**
  String get sftpEntryMovedSnack;

  /// No description provided for @sftpChangePermissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Change permissions'**
  String get sftpChangePermissionsTitle;

  /// No description provided for @sftpOctalPermissionsLabel.
  ///
  /// In en, this message translates to:
  /// **'Permissions (octal or symbolic)'**
  String get sftpOctalPermissionsLabel;

  /// No description provided for @sftpPermissionsOctalError.
  ///
  /// In en, this message translates to:
  /// **'Permissions must be octal, like 0644, or symbolic, like rw-r--r--.'**
  String get sftpPermissionsOctalError;

  /// No description provided for @sftpPermissionsUpdatedSnack.
  ///
  /// In en, this message translates to:
  /// **'Permissions updated.'**
  String get sftpPermissionsUpdatedSnack;

  /// No description provided for @sftpDeleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String sftpDeleteEntryTitle(String name);

  /// No description provided for @sftpDeleteDirectoryBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the remote directory and its contents.'**
  String get sftpDeleteDirectoryBody;

  /// No description provided for @sftpDeleteFileBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the remote file.'**
  String get sftpDeleteFileBody;

  /// No description provided for @sftpEntryDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted.'**
  String get sftpEntryDeletedSnack;

  /// No description provided for @sftpFileSavedSnack.
  ///
  /// In en, this message translates to:
  /// **'File saved.'**
  String get sftpFileSavedSnack;

  /// No description provided for @remoteFileDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get remoteFileDiscardTitle;

  /// No description provided for @remoteFileDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'Your edits have not been saved. Discard them and download the remote file to open with another app?'**
  String get remoteFileDiscardBody;

  /// No description provided for @remoteFileDiscardAndOpenAction.
  ///
  /// In en, this message translates to:
  /// **'Discard and open'**
  String get remoteFileDiscardAndOpenAction;

  /// No description provided for @remoteFilePreviewLimited.
  ///
  /// In en, this message translates to:
  /// **'Preview limited to {bytes}.'**
  String remoteFilePreviewLimited(String bytes);

  /// No description provided for @sftpDefaultDirectoryDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose SFTP Start Folder'**
  String get sftpDefaultDirectoryDialogTitle;

  /// No description provided for @sftpDefaultDirectoryFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'{path} could not be listed. {reason}'**
  String sftpDefaultDirectoryFailedMessage(String path, String reason);

  /// No description provided for @sftpStartFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Start folder'**
  String get sftpStartFolderLabel;

  /// No description provided for @sftpStartFolderHint.
  ///
  /// In en, this message translates to:
  /// **'/home/user'**
  String get sftpStartFolderHint;

  /// No description provided for @sftpAbsolutePathError.
  ///
  /// In en, this message translates to:
  /// **'Enter an absolute remote path.'**
  String get sftpAbsolutePathError;

  /// No description provided for @transferDeleteMenu.
  ///
  /// In en, this message translates to:
  /// **'Delete transfer'**
  String get transferDeleteMenu;

  /// No description provided for @transferEtaLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String transferEtaLeft(String time);

  /// No description provided for @transferClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear transfers?'**
  String get transferClearTitle;

  /// No description provided for @transferClearBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 transfer record from history.} other{Remove {count} transfer records from history.}}'**
  String transferClearBody(num count);

  /// No description provided for @transferClearActiveBody.
  ///
  /// In en, this message translates to:
  /// **'Remove {count} transfer records from history and cancel {activeCount} active transfers.'**
  String transferClearActiveBody(num count, num activeCount);

  /// No description provided for @transferClearedSnack.
  ///
  /// In en, this message translates to:
  /// **'Transfers cleared.'**
  String get transferClearedSnack;

  /// No description provided for @transferRemoveLocalFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Transfer removed, but the local file could not be deleted.'**
  String get transferRemoveLocalFailedSnack;

  /// No description provided for @transferAndLocalDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Transfer and local file deleted.'**
  String get transferAndLocalDeletedSnack;

  /// No description provided for @transferDeletedSnack.
  ///
  /// In en, this message translates to:
  /// **'Transfer deleted.'**
  String get transferDeletedSnack;

  /// No description provided for @transferCompletedMissingSnack.
  ///
  /// In en, this message translates to:
  /// **'Completed item is no longer available locally.'**
  String get transferCompletedMissingSnack;

  /// No description provided for @transferOpenFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Completed item could not be opened.'**
  String get transferOpenFailedSnack;

  /// No description provided for @transferDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete transfer?'**
  String get transferDeleteTitle;

  /// No description provided for @transferDeleteLocalBody.
  ///
  /// In en, this message translates to:
  /// **'A local {kind} still exists at {path}. Remove the transfer only, or also delete the local {kind}?'**
  String transferDeleteLocalBody(String kind, String path);

  /// No description provided for @transferRemoveOnlyAction.
  ///
  /// In en, this message translates to:
  /// **'Remove transfer'**
  String get transferRemoveOnlyAction;

  /// No description provided for @transferDeleteLocalTooAction.
  ///
  /// In en, this message translates to:
  /// **'Delete {kind} too'**
  String transferDeleteLocalTooAction(String kind);

  /// No description provided for @transferMachineFrom.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String transferMachineFrom(String name);

  /// No description provided for @transferMachineTo.
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String transferMachineTo(String name);

  /// No description provided for @transferRemoteMachineFallback.
  ///
  /// In en, this message translates to:
  /// **'Remote machine'**
  String get transferRemoteMachineFallback;

  /// No description provided for @transferFolderKind.
  ///
  /// In en, this message translates to:
  /// **'folder'**
  String get transferFolderKind;

  /// No description provided for @transferLinkKind.
  ///
  /// In en, this message translates to:
  /// **'link'**
  String get transferLinkKind;

  /// No description provided for @transferFileKind.
  ///
  /// In en, this message translates to:
  /// **'file'**
  String get transferFileKind;

  /// No description provided for @transferBytesTransferred.
  ///
  /// In en, this message translates to:
  /// **'{bytes} transferred'**
  String transferBytesTransferred(String bytes);

  /// No description provided for @transferStateQueued.
  ///
  /// In en, this message translates to:
  /// **'queued'**
  String get transferStateQueued;

  /// No description provided for @transferStateRunning.
  ///
  /// In en, this message translates to:
  /// **'running'**
  String get transferStateRunning;

  /// No description provided for @transferStatePaused.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get transferStatePaused;

  /// No description provided for @transferStateCompleted.
  ///
  /// In en, this message translates to:
  /// **'completed'**
  String get transferStateCompleted;

  /// No description provided for @transferStateFailed.
  ///
  /// In en, this message translates to:
  /// **'failed'**
  String get transferStateFailed;

  /// No description provided for @transferStateCanceled.
  ///
  /// In en, this message translates to:
  /// **'canceled'**
  String get transferStateCanceled;

  /// No description provided for @dataExchangeLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault to use this action.'**
  String get dataExchangeLockedSubtitle;

  /// No description provided for @dataExchangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Import / Export'**
  String get dataExchangeTitle;

  /// No description provided for @dataExchangeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Backups stay available anytime. Host, identity, and SSH data require an unlocked vault.'**
  String get dataExchangeSubtitle;

  /// No description provided for @dataExchangeExportSection.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get dataExchangeExportSection;

  /// No description provided for @dataExchangeImportSection.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get dataExchangeImportSection;

  /// No description provided for @dataExchangeExportBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Export encrypted backup'**
  String get dataExchangeExportBackupTitle;

  /// No description provided for @dataExchangeExportBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypted vault records and header.'**
  String get dataExchangeExportBackupSubtitle;

  /// No description provided for @dataExchangeExportDiagnosticBundleTitle.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostic logs'**
  String get dataExchangeExportDiagnosticBundleTitle;

  /// No description provided for @dataExchangeExportDiagnosticBundleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Redacted runtime details and failure clues.'**
  String get dataExchangeExportDiagnosticBundleSubtitle;

  /// No description provided for @dataExchangeExportHostMetadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Export host metadata'**
  String get dataExchangeExportHostMetadataTitle;

  /// No description provided for @dataExchangeExportHostMetadataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Host names, addresses, tags, and options.'**
  String get dataExchangeExportHostMetadataSubtitle;

  /// No description provided for @dataExchangeExportOpenSshConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Export OpenSSH config'**
  String get dataExchangeExportOpenSshConfigTitle;

  /// No description provided for @dataExchangeExportOpenSshConfigSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Selected hosts as an OpenSSH config.'**
  String get dataExchangeExportOpenSshConfigSubtitle;

  /// No description provided for @dataExchangeExportIdentityMetadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Export identity metadata'**
  String get dataExchangeExportIdentityMetadataTitle;

  /// No description provided for @dataExchangeExportIdentityMetadataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display names, hints, and public fingerprints.'**
  String get dataExchangeExportIdentityMetadataSubtitle;

  /// No description provided for @dataExchangeImportBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Import encrypted backup'**
  String get dataExchangeImportBackupTitle;

  /// No description provided for @dataExchangeImportBackupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Merge records from a Serlink backup.'**
  String get dataExchangeImportBackupSubtitle;

  /// No description provided for @dataExchangeImportOpenSshConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Import OpenSSH config'**
  String get dataExchangeImportOpenSshConfigTitle;

  /// No description provided for @dataExchangeImportOpenSshConfigSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create hosts from an ssh config file.'**
  String get dataExchangeImportOpenSshConfigSubtitle;

  /// No description provided for @dataExchangeImportKnownHostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Import known_hosts'**
  String get dataExchangeImportKnownHostsTitle;

  /// No description provided for @dataExchangeImportKnownHostsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add fingerprints for existing hosts.'**
  String get dataExchangeImportKnownHostsSubtitle;

  /// No description provided for @dataExchangeImportOpenSshCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Import OpenSSH certificate'**
  String get dataExchangeImportOpenSshCertificateTitle;

  /// No description provided for @dataExchangeImportOpenSshCertificateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create an identity from key and certificate.'**
  String get dataExchangeImportOpenSshCertificateSubtitle;

  /// No description provided for @exportVaultBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Export encrypted backup?'**
  String get exportVaultBackupTitle;

  /// No description provided for @exportVaultBackupBody.
  ///
  /// In en, this message translates to:
  /// **'The backup contains your encrypted vault data. Keep it private.'**
  String get exportVaultBackupBody;

  /// No description provided for @backupExportedSnack.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup exported.'**
  String get backupExportedSnack;

  /// No description provided for @noHostsAvailableExportSnack.
  ///
  /// In en, this message translates to:
  /// **'No hosts are available to export.'**
  String get noHostsAvailableExportSnack;

  /// No description provided for @exportHostMetadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Export host metadata?'**
  String get exportHostMetadataTitle;

  /// No description provided for @exportHostMetadataBody.
  ///
  /// In en, this message translates to:
  /// **'Exports host names, addresses, usernames, tags, jump host links, and connection options. Credentials and private key material are excluded.'**
  String get exportHostMetadataBody;

  /// No description provided for @hostMetadataExportedSnack.
  ///
  /// In en, this message translates to:
  /// **'Host metadata exported.'**
  String get hostMetadataExportedSnack;

  /// No description provided for @hostMetadataExportFailedSnack.
  ///
  /// In en, this message translates to:
  /// **'Host metadata could not be exported.'**
  String get hostMetadataExportFailedSnack;

  /// No description provided for @exportOpenSshConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Export OpenSSH config?'**
  String get exportOpenSshConfigTitle;

  /// No description provided for @exportOpenSshConfigBody.
  ///
  /// In en, this message translates to:
  /// **'Exports selected hosts and any required jump hosts as an OpenSSH config. Credentials and private key material are excluded.'**
  String get exportOpenSshConfigBody;

  /// No description provided for @openSshConfigExportedSnack.
  ///
  /// In en, this message translates to:
  /// **'OpenSSH config exported.'**
  String get openSshConfigExportedSnack;

  /// No description provided for @exportIdentityMetadataTitle.
  ///
  /// In en, this message translates to:
  /// **'Export identity metadata?'**
  String get exportIdentityMetadataTitle;

  /// No description provided for @identityMetadataExportedSnack.
  ///
  /// In en, this message translates to:
  /// **'Identity metadata exported.'**
  String get identityMetadataExportedSnack;

  /// No description provided for @exportDiagnosticBundleTitle.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostic logs?'**
  String get exportDiagnosticBundleTitle;

  /// No description provided for @exportDiagnosticBundleBody.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logs are redacted and exclude terminal output, commands, hosts, usernames, paths, credentials, and private keys.'**
  String get exportDiagnosticBundleBody;

  /// No description provided for @diagnosticBundleExportedSnack.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logs exported.'**
  String get diagnosticBundleExportedSnack;

  /// No description provided for @backupOperationFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup operation failed.'**
  String get backupOperationFailed;

  /// No description provided for @diagnosticExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logs could not be exported.'**
  String get diagnosticExportFailed;

  /// No description provided for @openSshConfigExportFailed.
  ///
  /// In en, this message translates to:
  /// **'OpenSSH config could not be exported.'**
  String get openSshConfigExportFailed;

  /// No description provided for @identityMetadataExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Identity metadata could not be exported.'**
  String get identityMetadataExportFailed;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed.'**
  String get importFailed;

  /// No description provided for @importEncryptedBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Import encrypted backup?'**
  String get importEncryptedBackupTitle;

  /// No description provided for @importEncryptedBackupBody.
  ///
  /// In en, this message translates to:
  /// **'This replaces the vault data on this device and merges encrypted records from the selected backup.'**
  String get importEncryptedBackupBody;

  /// No description provided for @backupImportedSnack.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup imported.'**
  String get backupImportedSnack;

  /// No description provided for @noImportableOpenSshHostsSnack.
  ///
  /// In en, this message translates to:
  /// **'No importable OpenSSH hosts found.'**
  String get noImportableOpenSshHostsSnack;

  /// No description provided for @openSshHostsImportedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 host.} other{Imported {count} hosts.}}'**
  String openSshHostsImportedSnack(num count);

  /// No description provided for @openSshHostsImportedSkippedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 host, skipped {skipped}.} other{Imported {count} hosts, skipped {skipped}.}}'**
  String openSshHostsImportedSkippedSnack(num count, num skipped);

  /// No description provided for @importKnownHostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Import known_hosts?'**
  String get importKnownHostsTitle;

  /// No description provided for @importKnownHostsBody.
  ///
  /// In en, this message translates to:
  /// **'Serlink will import fingerprints that match existing hosts by hostname and port. Hostnames and fingerprints are stored as encrypted vault records.'**
  String get importKnownHostsBody;

  /// No description provided for @knownHostsImportedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 fingerprint.} other{Imported {count} fingerprints.}}'**
  String knownHostsImportedSnack(num count);

  /// No description provided for @knownHostsImportedUnmatchedSnack.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 fingerprint, {unmatched} unmatched.} other{Imported {count} fingerprints, {unmatched} unmatched.}}'**
  String knownHostsImportedUnmatchedSnack(num count, num unmatched);

  /// No description provided for @identityImportedSnack.
  ///
  /// In en, this message translates to:
  /// **'Imported {name}.'**
  String identityImportedSnack(String name);

  /// No description provided for @importOpenSshConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Import OpenSSH config?'**
  String get importOpenSshConfigTitle;

  /// No description provided for @openSshConfigHostsReady.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 host ready to import.} other{{count} hosts ready to import.}}'**
  String openSshConfigHostsReady(num count);

  /// No description provided for @openSshConfigHostsReadySkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 host ready to import, {skipped} skipped.} other{{count} hosts ready to import, {skipped} skipped.}}'**
  String openSshConfigHostsReadySkipped(num count, num skipped);

  /// No description provided for @importWarningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Import warnings'**
  String get importWarningsTitle;

  /// No description provided for @moreWarnings.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more warning.} other{{count} more warnings.}}'**
  String moreWarnings(num count);

  /// No description provided for @certificateDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Certificate {comment}'**
  String certificateDefaultName(String comment);

  /// No description provided for @importOpenSshCertificateTitle.
  ///
  /// In en, this message translates to:
  /// **'Import OpenSSH certificate?'**
  String get importOpenSshCertificateTitle;

  /// No description provided for @importAlgorithmLabel.
  ///
  /// In en, this message translates to:
  /// **'Algorithm'**
  String get importAlgorithmLabel;

  /// No description provided for @importCommentLabel.
  ///
  /// In en, this message translates to:
  /// **'Comment'**
  String get importCommentLabel;

  /// No description provided for @passphraseWhitespaceError.
  ///
  /// In en, this message translates to:
  /// **'Passphrase cannot have leading or trailing spaces.'**
  String get passphraseWhitespaceError;

  /// No description provided for @exportFieldHostnames.
  ///
  /// In en, this message translates to:
  /// **'hostnames'**
  String get exportFieldHostnames;

  /// No description provided for @exportFieldUsernames.
  ///
  /// In en, this message translates to:
  /// **'usernames'**
  String get exportFieldUsernames;

  /// No description provided for @exportFieldPorts.
  ///
  /// In en, this message translates to:
  /// **'ports'**
  String get exportFieldPorts;

  /// No description provided for @exportFieldJumpHostAliases.
  ///
  /// In en, this message translates to:
  /// **'jump host aliases'**
  String get exportFieldJumpHostAliases;

  /// No description provided for @exportFieldConnectionSettings.
  ///
  /// In en, this message translates to:
  /// **'connection settings'**
  String get exportFieldConnectionSettings;

  /// No description provided for @exportFieldDisplayNames.
  ///
  /// In en, this message translates to:
  /// **'display names'**
  String get exportFieldDisplayNames;

  /// No description provided for @exportFieldUsernameHints.
  ///
  /// In en, this message translates to:
  /// **'username hints'**
  String get exportFieldUsernameHints;

  /// No description provided for @exportFieldPublicKeyFingerprints.
  ///
  /// In en, this message translates to:
  /// **'public key fingerprints'**
  String get exportFieldPublicKeyFingerprints;

  /// No description provided for @exportFieldCertificatePrincipals.
  ///
  /// In en, this message translates to:
  /// **'certificate principals'**
  String get exportFieldCertificatePrincipals;

  /// No description provided for @cancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelAction;

  /// No description provided for @selectAction.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get selectAction;

  /// No description provided for @searchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchAction;

  /// No description provided for @settingsMcpGuardTitle.
  ///
  /// In en, this message translates to:
  /// **'Command protection'**
  String get settingsMcpGuardTitle;

  /// No description provided for @settingsMcpGuardLocal.
  ///
  /// In en, this message translates to:
  /// **'Local rules'**
  String get settingsMcpGuardLocal;

  /// No description provided for @settingsMcpGuardEnabled.
  ///
  /// In en, this message translates to:
  /// **'Local rules + {model}'**
  String settingsMcpGuardEnabled(String model);

  /// No description provided for @settingsMcpGuardLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading protection settings…'**
  String get settingsMcpGuardLoading;

  /// No description provided for @settingsMcpGuardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Protection settings unavailable'**
  String get settingsMcpGuardUnavailable;

  /// No description provided for @settingsMcpGuardConfigure.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get settingsMcpGuardConfigure;

  /// No description provided for @settingsMcpGuardDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Model command protection'**
  String get settingsMcpGuardDialogTitle;

  /// No description provided for @settingsMcpGuardDescription.
  ///
  /// In en, this message translates to:
  /// **'Complete commands are sent to the selected provider and may contain secrets or personal data. Data retention follows its terms. Host records, stored SSH credentials and terminal output are not attached. API keys stay in device secure storage, are sent only for authentication, and are excluded from vault sync and backups.'**
  String get settingsMcpGuardDescription;

  /// No description provided for @settingsMcpGuardInputHint.
  ///
  /// In en, this message translates to:
  /// **'Agents must submit complete commands. Partial input, history controls and bare Enter are blocked; Ctrl-C remains available.'**
  String get settingsMcpGuardInputHint;

  /// No description provided for @settingsMcpGuardEnable.
  ///
  /// In en, this message translates to:
  /// **'Review terminal commands'**
  String get settingsMcpGuardEnable;

  /// No description provided for @settingsMcpGuardModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get settingsMcpGuardModel;

  /// No description provided for @settingsMcpGuardApiKey.
  ///
  /// In en, this message translates to:
  /// **'API key / token'**
  String get settingsMcpGuardApiKey;

  /// No description provided for @settingsMcpGuardKeySaved.
  ///
  /// In en, this message translates to:
  /// **'Key saved; leave blank to keep it'**
  String get settingsMcpGuardKeySaved;

  /// No description provided for @settingsMcpGuardKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a key for this provider'**
  String get settingsMcpGuardKeyHint;

  /// No description provided for @settingsMcpGuardRemoveKey.
  ///
  /// In en, this message translates to:
  /// **'Remove key and disable model protection'**
  String get settingsMcpGuardRemoveKey;

  /// No description provided for @settingsMcpGuardInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the model, connection settings and required API key.'**
  String get settingsMcpGuardInvalid;

  /// No description provided for @settingsMcpGuardSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save protection settings. Please retry.'**
  String get settingsMcpGuardSaveFailed;

  /// No description provided for @settingsMcpStrictPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Strict host privacy'**
  String get settingsMcpStrictPrivacy;

  /// No description provided for @settingsMcpStrictPrivacyDescription.
  ///
  /// In en, this message translates to:
  /// **'Off by default: after discovery consent, agents can read host addresses and other connection settings. When enabled, discovery returns only display names and IDs. Startup commands and stored credentials are excluded. Authorized terminal output and files may contain sensitive data.'**
  String get settingsMcpStrictPrivacyDescription;

  /// No description provided for @settingsMcpPrivacyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Host privacy settings are unavailable. Host metadata access is blocked.'**
  String get settingsMcpPrivacyUnavailable;

  /// No description provided for @demoBanner.
  ///
  /// In en, this message translates to:
  /// **'Demo mode: simulated terminal and remote files'**
  String get demoBanner;

  /// No description provided for @demoGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo help'**
  String get demoGuideTitle;

  /// No description provided for @demoGuide.
  ///
  /// In en, this message translates to:
  /// **'Open Review Sandbox from Hosts, then explore Terminal and SFTP. Try help, ls, cat README.txt, mkdir and echo. SFTP edits share the simulated filesystem with the terminal. Native file pickers allow actual upload/download of disposable local files. Hosts, Snippets, Transfers and Credentials contain example data.\n\nReset restores the examples. Exit discards this demo workspace and returns to your own vault.\n\nFor real SSH/SFTP and port forwarding, exit this demo, create or unlock a local vault, add a password credential and host using the private connection details in App Review Information, verify the supplied SSH host-key fingerprint, then connect. Cloud sync and MCP use normal mode; the offline demo does not contact those services.'**
  String get demoGuide;

  /// No description provided for @demoReset.
  ///
  /// In en, this message translates to:
  /// **'Reset demo'**
  String get demoReset;

  /// No description provided for @demoExit.
  ///
  /// In en, this message translates to:
  /// **'Exit demo'**
  String get demoExit;

  /// No description provided for @demoLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare the demo. Reset to try again.'**
  String get demoLoadFailed;

  /// No description provided for @mcpApprovalReviewDetails.
  ///
  /// In en, this message translates to:
  /// **'Open Serlink to review the complete command.'**
  String get mcpApprovalReviewDetails;

  /// No description provided for @mcpApprovalDetailsAction.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get mcpApprovalDetailsAction;

  /// No description provided for @mcpApprovalNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Approval notifications'**
  String get mcpApprovalNotificationsTitle;

  /// No description provided for @mcpApprovalNotificationsEnabled.
  ///
  /// In en, this message translates to:
  /// **'You can approve from system notifications.'**
  String get mcpApprovalNotificationsEnabled;

  /// No description provided for @mcpApprovalNotificationsNotAsked.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications to approve requests without switching apps'**
  String get mcpApprovalNotificationsNotAsked;

  /// No description provided for @mcpApprovalNotificationsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off. Approve in Serlink.'**
  String get mcpApprovalNotificationsDenied;

  /// No description provided for @mcpApprovalNotificationsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Approve inside Serlink'**
  String get mcpApprovalNotificationsUnavailable;

  /// No description provided for @mcpApprovalEnableAction.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get mcpApprovalEnableAction;

  /// No description provided for @mcpApprovalSystemSettingsAction.
  ///
  /// In en, this message translates to:
  /// **'System settings'**
  String get mcpApprovalSystemSettingsAction;

  /// No description provided for @mcpApprovalWaitHint.
  ///
  /// In en, this message translates to:
  /// **'Long commands open in Serlink for review. Configure the command approval timeout below.'**
  String get mcpApprovalWaitHint;

  /// No description provided for @securityAgentDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Share connection information'**
  String get securityAgentDiscoveryTitle;

  /// No description provided for @securityAgentDiscoveryBody.
  ///
  /// In en, this message translates to:
  /// **'{client} wants to discover your saved hosts and active remote connections.'**
  String securityAgentDiscoveryBody(String client);

  /// No description provided for @securityAgentDiscoveryStrict.
  ///
  /// In en, this message translates to:
  /// **'Share display names, IDs and connection states only. Addresses, usernames and startup commands are excluded. This does not grant terminal or file access.'**
  String get securityAgentDiscoveryStrict;

  /// No description provided for @securityAgentDiscoveryFull.
  ///
  /// In en, this message translates to:
  /// **'Share host addresses, usernames, tags, remote paths, routing and connection settings, plus active connection names, IDs and states. Startup commands and stored credentials are excluded. This does not grant terminal or file access.'**
  String get securityAgentDiscoveryFull;

  /// No description provided for @securityAgentSharingWarning.
  ///
  /// In en, this message translates to:
  /// **'The agent may send shared data to its AI provider under its own settings and policies. Terminal output and files may contain secrets or personal data. Allow only an agent you trust. You can revoke this permission in Settings > Agent access; it expires when Serlink quits.'**
  String get securityAgentSharingWarning;

  /// No description provided for @securityAgentAttachBody.
  ///
  /// In en, this message translates to:
  /// **'{client} wants to read and control an existing connection to {host}.'**
  String securityAgentAttachBody(String client, String host);

  /// No description provided for @securityAgentAttachWarning.
  ///
  /// In en, this message translates to:
  /// **'This allows reading the existing terminal buffer and future output, running commands, listing remote files and downloading files on this connection. Closing agent access leaves your connection open.'**
  String get securityAgentAttachWarning;

  /// No description provided for @securityAgentSessionIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Connection ID: {id}'**
  String securityAgentSessionIdLabel(String id);

  /// No description provided for @settingsMcpDiscoveryGrant.
  ///
  /// In en, this message translates to:
  /// **'Host and connection discovery'**
  String get settingsMcpDiscoveryGrant;

  /// No description provided for @settingsMcpExistingConnectionGrant.
  ///
  /// In en, this message translates to:
  /// **'Existing connection'**
  String get settingsMcpExistingConnectionGrant;

  /// No description provided for @settingsMcpGuardSharingConsent.
  ///
  /// In en, this message translates to:
  /// **'Allow sharing full commands for risk checks'**
  String get settingsMcpGuardSharingConsent;

  /// No description provided for @settingsMcpGuardConsentRequired.
  ///
  /// In en, this message translates to:
  /// **'Agree to command sharing before enabling model protection.'**
  String get settingsMcpGuardConsentRequired;

  /// No description provided for @settingsMcpGuardPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Data & privacy'**
  String get settingsMcpGuardPrivacyPolicy;

  /// No description provided for @settingsMcpSftpTitle.
  ///
  /// In en, this message translates to:
  /// **'SFTP approval'**
  String get settingsMcpSftpTitle;

  /// No description provided for @settingsMcpSftpStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get settingsMcpSftpStandard;

  /// No description provided for @settingsMcpSftpStandardHint.
  ///
  /// In en, this message translates to:
  /// **'Ask before uploads, text previews and file changes. Listing, downloads and checksums need no prompt.'**
  String get settingsMcpSftpStandardHint;

  /// No description provided for @settingsMcpSftpBypass.
  ///
  /// In en, this message translates to:
  /// **'Bypass'**
  String get settingsMcpSftpBypass;

  /// No description provided for @settingsMcpSftpBypassHint.
  ///
  /// In en, this message translates to:
  /// **'Authorized agents can upload local files and read, overwrite, delete or change permissions on remote files without a prompt or model review. Host restrictions and system credential read blocks still apply.'**
  String get settingsMcpSftpBypassHint;

  /// No description provided for @settingsMcpSftpModel.
  ///
  /// In en, this message translates to:
  /// **'Automatic model review'**
  String get settingsMcpSftpModel;

  /// No description provided for @settingsMcpSftpModelHint.
  ///
  /// In en, this message translates to:
  /// **'The model checks each SFTP operation, including listings, downloads and checksums. Only a safe decision allows it to proceed.'**
  String get settingsMcpSftpModelHint;

  /// No description provided for @settingsMcpSftpSharing.
  ///
  /// In en, this message translates to:
  /// **'Allow Serlink to send operation details, local and remote paths, directory entry names, sizes and permissions to this model. Paths can contain private information. File contents, text to write and host records are excluded.'**
  String get settingsMcpSftpSharing;

  /// No description provided for @settingsMcpSftpConfigure.
  ///
  /// In en, this message translates to:
  /// **'SFTP uses the model configured here. You can leave command protection off.'**
  String get settingsMcpSftpConfigure;

  /// No description provided for @settingsMcpSftpRenew.
  ///
  /// In en, this message translates to:
  /// **'SFTP operations are blocked. Check the model settings and confirm sharing again.'**
  String get settingsMcpSftpRenew;

  /// No description provided for @settingsMcpSftpUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not load or save SFTP approval settings.'**
  String get settingsMcpSftpUnavailable;

  /// No description provided for @settingsMcpBypassTitle.
  ///
  /// In en, this message translates to:
  /// **'Bypass command approval'**
  String get settingsMcpBypassTitle;

  /// No description provided for @settingsMcpBypassDescription.
  ///
  /// In en, this message translates to:
  /// **'Run commands and scripts automatically. Serlink blocks detected system credential reads and asks before actions that could damage the system or cut off access.'**
  String get settingsMcpBypassDescription;

  /// No description provided for @settingsMcpBypassUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Command approval settings could not be loaded or saved'**
  String get settingsMcpBypassUnavailable;

  /// No description provided for @settingsMcpGuardSummary.
  ///
  /// In en, this message translates to:
  /// **'Checks complete agent commands in addition to local rules.'**
  String get settingsMcpGuardSummary;

  /// No description provided for @settingsMcpGuardProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get settingsMcpGuardProvider;

  /// No description provided for @settingsMcpGuardLocalProvider.
  ///
  /// In en, this message translates to:
  /// **'Local / self-hosted'**
  String get settingsMcpGuardLocalProvider;

  /// No description provided for @settingsMcpGuardAccountId.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare account ID'**
  String get settingsMcpGuardAccountId;

  /// No description provided for @settingsMcpGuardEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Inference URL'**
  String get settingsMcpGuardEndpoint;

  /// No description provided for @settingsMcpGuardOptionalKey.
  ///
  /// In en, this message translates to:
  /// **'API key (optional)'**
  String get settingsMcpGuardOptionalKey;

  /// No description provided for @settingsMcpGuardLocalHint.
  ///
  /// In en, this message translates to:
  /// **'System One endpoint. HTTP is unencrypted.'**
  String get settingsMcpGuardLocalHint;

  /// No description provided for @settingsMcpGuardLocalDescription.
  ///
  /// In en, this message translates to:
  /// **'Complete commands are sent to the configured address. Use a service you trust; its operator controls data retention. Host records, stored SSH credentials and terminal output are not attached. Settings and keys stay on this device and are excluded from vault sync and backups.'**
  String get settingsMcpGuardLocalDescription;

  /// No description provided for @settingsMcpGuardProviderTerms.
  ///
  /// In en, this message translates to:
  /// **'View provider terms'**
  String get settingsMcpGuardProviderTerms;

  /// No description provided for @securityAgentSessionScope.
  ///
  /// In en, this message translates to:
  /// **'Allow ordinary commands and scripts on this connection until it is released. Detected deletion and destructive operations still require confirmation.'**
  String get securityAgentSessionScope;

  /// No description provided for @securityAgentAllowTaskAction.
  ///
  /// In en, this message translates to:
  /// **'Allow Project Task'**
  String get securityAgentAllowTaskAction;

  /// No description provided for @securityAgentTaskScope.
  ///
  /// In en, this message translates to:
  /// **'For this connection and session, allow recognized queries and file creation or replacement in {directory}. Deletion, hidden paths and arbitrary scripts still require review. Use only with trusted projects: remote symbolic links may point outside this directory.'**
  String securityAgentTaskScope(String directory);

  /// No description provided for @securityAgentCommandJobContext.
  ///
  /// In en, this message translates to:
  /// **'Runs in a separate sh process in {directory}'**
  String securityAgentCommandJobContext(String directory);

  /// No description provided for @agentContinueUpload.
  ///
  /// In en, this message translates to:
  /// **'Check existing remote bytes against this file and append only the missing bytes. The transfer stops if the prefix differs.'**
  String get agentContinueUpload;

  /// No description provided for @agentActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent activity'**
  String get agentActivityTitle;

  /// No description provided for @agentActivityNotice.
  ///
  /// In en, this message translates to:
  /// **'This device encrypts tool status and job results. Activity excludes command text, output and paths.'**
  String get agentActivityNotice;

  /// No description provided for @agentActivityCommand.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get agentActivityCommand;

  /// No description provided for @agentActivityBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch'**
  String get agentActivityBatch;

  /// No description provided for @agentActivityReturned.
  ///
  /// In en, this message translates to:
  /// **'Response returned'**
  String get agentActivityReturned;

  /// No description provided for @agentActivityPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially queued'**
  String get agentActivityPartial;

  /// No description provided for @agentActivityDispatched.
  ///
  /// In en, this message translates to:
  /// **'Dispatch ended'**
  String get agentActivityDispatched;

  /// No description provided for @agentActivityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No activity yet'**
  String get agentActivityEmpty;

  /// No description provided for @agentActivityOlder.
  ///
  /// In en, this message translates to:
  /// **'Older entries'**
  String get agentActivityOlder;

  /// No description provided for @agentActivityNewer.
  ///
  /// In en, this message translates to:
  /// **'Newer entries'**
  String get agentActivityNewer;

  /// No description provided for @agentActivityClear.
  ///
  /// In en, this message translates to:
  /// **'Clear activity history'**
  String get agentActivityClear;

  /// No description provided for @agentActivityConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove local activity and saved job results? Active work and transfer history are kept.'**
  String get agentActivityConfirm;

  /// No description provided for @agentActivityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get agentActivityUnknown;

  /// No description provided for @agentActivityExit.
  ///
  /// In en, this message translates to:
  /// **'Exit code'**
  String get agentActivityExit;

  /// No description provided for @agentActivityIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Some activity may be missing.'**
  String get agentActivityIncomplete;

  /// No description provided for @agentOpSnippetList.
  ///
  /// In en, this message translates to:
  /// **'Share snippet names and tags'**
  String get agentOpSnippetList;

  /// No description provided for @agentOpSnippetRead.
  ///
  /// In en, this message translates to:
  /// **'Share the full snippet with the agent'**
  String get agentOpSnippetRead;

  /// No description provided for @agentOpSnippetCreate.
  ///
  /// In en, this message translates to:
  /// **'Save a new snippet'**
  String get agentOpSnippetCreate;

  /// No description provided for @agentOpSnippetUpdate.
  ///
  /// In en, this message translates to:
  /// **'Replace a snippet'**
  String get agentOpSnippetUpdate;

  /// No description provided for @agentOpSnippetDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete a snippet'**
  String get agentOpSnippetDelete;

  /// No description provided for @agentOpFileRead.
  ///
  /// In en, this message translates to:
  /// **'Share remote text with the agent'**
  String get agentOpFileRead;

  /// No description provided for @agentOpFileWrite.
  ///
  /// In en, this message translates to:
  /// **'Write text and replace any existing file'**
  String get agentOpFileWrite;

  /// No description provided for @agentOpFileMkdir.
  ///
  /// In en, this message translates to:
  /// **'Create a remote directory'**
  String get agentOpFileMkdir;

  /// No description provided for @agentOpFileRename.
  ///
  /// In en, this message translates to:
  /// **'Rename or replace a remote file'**
  String get agentOpFileRename;

  /// No description provided for @agentOpFileChmod.
  ///
  /// In en, this message translates to:
  /// **'Change remote permissions'**
  String get agentOpFileChmod;

  /// No description provided for @agentOpFileDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete a remote file'**
  String get agentOpFileDelete;

  /// No description provided for @agentOpFileRmdir.
  ///
  /// In en, this message translates to:
  /// **'Remove an empty remote directory'**
  String get agentOpFileRmdir;

  /// No description provided for @agentOpForward.
  ///
  /// In en, this message translates to:
  /// **'Forward a local loopback port to this server'**
  String get agentOpForward;

  /// No description provided for @agentOpReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect this session'**
  String get agentOpReconnect;

  /// No description provided for @agentScopeTitle.
  ///
  /// In en, this message translates to:
  /// **'Host access'**
  String get agentScopeTitle;

  /// No description provided for @agentScopeAll.
  ///
  /// In en, this message translates to:
  /// **'All current and future hosts'**
  String get agentScopeAll;

  /// No description provided for @agentScopeLimited.
  ///
  /// In en, this message translates to:
  /// **'Selected hosts only'**
  String get agentScopeLimited;

  /// No description provided for @agentScopeNotice.
  ///
  /// In en, this message translates to:
  /// **'Saving ends this agent’s control of current sessions and cancels its active work. Connections stay open.'**
  String get agentScopeNotice;

  /// No description provided for @agentOpBatch.
  ///
  /// In en, this message translates to:
  /// **'Review the command and target servers'**
  String get agentOpBatch;

  /// No description provided for @agentOpTree.
  ///
  /// In en, this message translates to:
  /// **'Upload this directory and all listed contents, including hidden files. Matching remote files will be replaced.'**
  String get agentOpTree;

  /// No description provided for @agentOpReview.
  ///
  /// In en, this message translates to:
  /// **'Review this one-time request in Serlink.'**
  String get agentOpReview;

  /// No description provided for @securityAgentUploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Agent upload request'**
  String get securityAgentUploadTitle;

  /// No description provided for @securityAgentUploadBody.
  ///
  /// In en, this message translates to:
  /// **'{clientName} wants to upload local content to {hostName}.'**
  String securityAgentUploadBody(String clientName, String hostName);

  /// No description provided for @securityAgentUploadSource.
  ///
  /// In en, this message translates to:
  /// **'Local source'**
  String get securityAgentUploadSource;

  /// No description provided for @securityAgentUploadDestination.
  ///
  /// In en, this message translates to:
  /// **'Remote destination'**
  String get securityAgentUploadDestination;

  /// No description provided for @securityAgentUploadSize.
  ///
  /// In en, this message translates to:
  /// **'Size: {bytes} bytes'**
  String securityAgentUploadSize(int bytes);

  /// No description provided for @securityAgentUploadWarning.
  ///
  /// In en, this message translates to:
  /// **'This sends the file to the remote host and replaces any existing file at the destination. Approve only files you intend to share.'**
  String get securityAgentUploadWarning;

  /// No description provided for @settingsMcpAgentsScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning installed agents…'**
  String get settingsMcpAgentsScanning;

  /// No description provided for @settingsMcpGlobalSkillTitle.
  ///
  /// In en, this message translates to:
  /// **'Global skill'**
  String get settingsMcpGlobalSkillTitle;

  /// No description provided for @settingsMcpGlobalSkillsHint.
  ///
  /// In en, this message translates to:
  /// **'Serlink installs and updates its skill globally when MCP starts. Customized copies are kept; replacing one saves a backup. Restart the agent if the skill does not appear.'**
  String get settingsMcpGlobalSkillsHint;

  /// No description provided for @settingsMcpSkillNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get settingsMcpSkillNotInstalled;

  /// No description provided for @settingsMcpSkillOutdated.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get settingsMcpSkillOutdated;

  /// No description provided for @settingsMcpSkillConflict.
  ///
  /// In en, this message translates to:
  /// **'Customized skill kept'**
  String get settingsMcpSkillConflict;

  /// No description provided for @settingsMcpSkillUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Cannot access skill'**
  String get settingsMcpSkillUnavailable;

  /// No description provided for @settingsMcpSkillReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace skill'**
  String get settingsMcpSkillReplace;

  /// No description provided for @settingsMcpSkillInstalled.
  ///
  /// In en, this message translates to:
  /// **'Global skill installed for {agent}'**
  String settingsMcpSkillInstalled(String agent);

  /// No description provided for @securityAgentClientAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Remember agent access'**
  String get securityAgentClientAccessTitle;

  /// No description provided for @securityAgentClientAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Allow {client} to use Serlink on this device?'**
  String securityAgentClientAccessBody(String client);

  /// No description provided for @securityAgentClientAccessScope.
  ///
  /// In en, this message translates to:
  /// **'This grants access to discover hosts under the current privacy setting, open terminal and SFTP sessions, and control existing connections, including their terminal history, on all hosts. Command and SFTP operations follow your approval settings.'**
  String get securityAgentClientAccessScope;

  /// No description provided for @securityAgentClientAccessRemember.
  ///
  /// In en, this message translates to:
  /// **'Access is remembered across app restarts for clients using this name on this device. Revoke it anytime in Settings → Agent access.'**
  String get securityAgentClientAccessRemember;

  /// No description provided for @securityAgentRememberAction.
  ///
  /// In en, this message translates to:
  /// **'Allow and remember'**
  String get securityAgentRememberAction;

  /// No description provided for @settingsMcpRememberedClient.
  ///
  /// In en, this message translates to:
  /// **'Access to all hosts and connections is saved on this device.'**
  String get settingsMcpRememberedClient;

  /// No description provided for @settingsMcpAuthorizationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not save agent access. Please try again.'**
  String get settingsMcpAuthorizationUnavailable;

  /// No description provided for @agentSftpReleaseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Release agent control and keep this SFTP connection open'**
  String get agentSftpReleaseTooltip;

  /// No description provided for @settingsMcpApprovalTimeoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Command approval timeout'**
  String get settingsMcpApprovalTimeoutTitle;

  /// No description provided for @settingsMcpApprovalTimeoutDescription.
  ///
  /// In en, this message translates to:
  /// **'Time to review each command, including time queued behind other approvals. Applies to new requests on this device. Access and upload approvals wait up to 1 minute.'**
  String get settingsMcpApprovalTimeoutDescription;

  /// No description provided for @settingsMcpApprovalTimeoutSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} seconds'**
  String settingsMcpApprovalTimeoutSeconds(int seconds);

  /// No description provided for @settingsMcpApprovalTimeoutMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{1 minute} other{{minutes} minutes}}'**
  String settingsMcpApprovalTimeoutMinutes(int minutes);

  /// No description provided for @securityAgentCommandDisconnectWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection may be lost'**
  String get securityAgentCommandDisconnectWarningTitle;

  /// No description provided for @securityAgentCommandDisconnectWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Confirming this command may disconnect the current SSH session or lock out remote access to this host.'**
  String get securityAgentCommandDisconnectWarningBody;

  /// No description provided for @watchTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Watch'**
  String get watchTitle;

  /// No description provided for @watchMacHint.
  ///
  /// In en, this message translates to:
  /// **'Pair your iPhone to review commands and start a time-limited watch.'**
  String get watchMacHint;

  /// No description provided for @watchInbox.
  ///
  /// In en, this message translates to:
  /// **'Watch approvals'**
  String get watchInbox;

  /// No description provided for @watchOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get watchOverview;

  /// No description provided for @watchInboxTab.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get watchInboxTab;

  /// No description provided for @watchInboxLocked.
  ///
  /// In en, this message translates to:
  /// **'Authenticate to check pending requests and recent decisions on your Mac. Your iPhone vault can stay locked.'**
  String get watchInboxLocked;

  /// No description provided for @watchInboxWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a reply from your Mac. Pending requests can’t be confirmed yet.'**
  String get watchInboxWaiting;

  /// No description provided for @watchInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No pending approvals on your Mac.'**
  String get watchInboxEmpty;

  /// No description provided for @watchReviewHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent decisions'**
  String get watchReviewHistory;

  /// No description provided for @watchNoReviews.
  ///
  /// In en, this message translates to:
  /// **'No recent decisions on this pairing.'**
  String get watchNoReviews;

  /// No description provided for @watchHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 8 recent results. Commands are omitted. Approval alone doesn’t confirm execution.'**
  String get watchHistoryHint;

  /// No description provided for @watchReviewExpired.
  ///
  /// In en, this message translates to:
  /// **'This request expired and can no longer be approved.'**
  String get watchReviewExpired;

  /// No description provided for @watchReviewDenied.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get watchReviewDenied;

  /// No description provided for @watchReviewClosed.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get watchReviewClosed;

  /// No description provided for @watchTestAlert.
  ///
  /// In en, this message translates to:
  /// **'Send test notification'**
  String get watchTestAlert;

  /// No description provided for @watchTestSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get watchTestSending;

  /// No description provided for @watchTestHint.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications on the paired iPhone, lock its screen and send a test. You can test once a minute.'**
  String get watchTestHint;

  /// No description provided for @watchTestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Test submitted to iCloud. Check your iPhone for delivery. You can retry after one minute.'**
  String get watchTestSubmitted;

  /// No description provided for @watchCheckAlerts.
  ///
  /// In en, this message translates to:
  /// **'Check notification settings'**
  String get watchCheckAlerts;

  /// No description provided for @watchPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Check approvals, send tasks and take control of your Mac’s watch.'**
  String get watchPhoneHint;

  /// No description provided for @watchPairPhone.
  ///
  /// In en, this message translates to:
  /// **'Pair an iPhone'**
  String get watchPairPhone;

  /// No description provided for @watchPairMac.
  ///
  /// In en, this message translates to:
  /// **'Connect to your Mac'**
  String get watchPairMac;

  /// No description provided for @watchPairSteps.
  ///
  /// In en, this message translates to:
  /// **'On your Mac, open Settings, choose AI Watch, and show the pairing code. Scan only a code from your own Mac.'**
  String get watchPairSteps;

  /// No description provided for @watchPairExplain.
  ///
  /// In en, this message translates to:
  /// **'Your Mac runs the work. Your iPhone signs each request. SSH credentials stay on the Mac.'**
  String get watchPairExplain;

  /// No description provided for @watchMacLocked.
  ///
  /// In en, this message translates to:
  /// **'Unlock the vault on this Mac to pair a device or change permissions.'**
  String get watchMacLocked;

  /// No description provided for @watchPhoneLocked.
  ///
  /// In en, this message translates to:
  /// **'Use biometrics to view private activity. Your local vault can stay locked.'**
  String get watchPhoneLocked;

  /// No description provided for @watchView.
  ///
  /// In en, this message translates to:
  /// **'View watch'**
  String get watchView;

  /// No description provided for @watchLock.
  ///
  /// In en, this message translates to:
  /// **'Lock watch'**
  String get watchLock;

  /// No description provided for @watchTransport.
  ///
  /// In en, this message translates to:
  /// **'Connection method'**
  String get watchTransport;

  /// No description provided for @watchChangeTransport.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get watchChangeTransport;

  /// No description provided for @watchRelayAlertsOff.
  ///
  /// In en, this message translates to:
  /// **'Open Approvals on iPhone to check for requests. Lock screen alerts require the same iCloud account on both devices.'**
  String get watchRelayAlertsOff;

  /// No description provided for @watchOfficial.
  ///
  /// In en, this message translates to:
  /// **'Serlink relay'**
  String get watchOfficial;

  /// No description provided for @watchOfficialHint.
  ///
  /// In en, this message translates to:
  /// **'Connect to a live terminal without a relay key. Messages are end-to-end encrypted. The relay can see IP addresses and connection times.'**
  String get watchOfficialHint;

  /// No description provided for @watchOfficialError.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the Serlink relay. Check the network and device clock, then try again.'**
  String get watchOfficialError;

  /// No description provided for @watchOfficialBusy.
  ///
  /// In en, this message translates to:
  /// **'The Serlink relay is busy. Wait a minute before requesting another QR code.'**
  String get watchOfficialBusy;

  /// No description provided for @watchOfficialOnly.
  ///
  /// In en, this message translates to:
  /// **'Choose Serlink relay to use this address. No relay key is needed.'**
  String get watchOfficialOnly;

  /// No description provided for @watchCloud.
  ///
  /// In en, this message translates to:
  /// **'Private iCloud'**
  String get watchCloud;

  /// No description provided for @watchCloudHint.
  ///
  /// In en, this message translates to:
  /// **'Use the same iCloud account on both devices. Delivery may take a few seconds. Watch messages are encrypted separately from vault sync.'**
  String get watchCloudHint;

  /// No description provided for @watchRelay.
  ///
  /// In en, this message translates to:
  /// **'Other WSS relay (v1)'**
  String get watchRelay;

  /// No description provided for @watchRelayHint.
  ///
  /// In en, this message translates to:
  /// **'Use an existing Serlink v1 relay for a live terminal. Both devices share one pairing ticket.'**
  String get watchRelayHint;

  /// No description provided for @watchWorker.
  ///
  /// In en, this message translates to:
  /// **'Self-hosted Cloudflare Worker'**
  String get watchWorker;

  /// No description provided for @watchWorkerHint.
  ///
  /// In en, this message translates to:
  /// **'Deploy a relay in your Cloudflare account for a live terminal. Each device gets its own connection ticket.'**
  String get watchWorkerHint;

  /// No description provided for @watchWorkerGuide.
  ///
  /// In en, this message translates to:
  /// **'Deployment guide'**
  String get watchWorkerGuide;

  /// No description provided for @watchRelayTrust.
  ///
  /// In en, this message translates to:
  /// **'Check this address against the one on your Mac. Connect only to a relay you trust.'**
  String get watchRelayTrust;

  /// No description provided for @watchRelayKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the 43-character base64url key on this Mac only. Serlink uses it to issue tickets and does not save it.'**
  String get watchRelayKeyHint;

  /// No description provided for @watchRelayAlerts.
  ///
  /// In en, this message translates to:
  /// **'Send approval alerts via iCloud'**
  String get watchRelayAlerts;

  /// No description provided for @watchRelayAlertHint.
  ///
  /// In en, this message translates to:
  /// **'Both devices need the same iCloud account. The Mac sends only a random signal to iCloud when a review is needed. Enable notifications on iPhone after pairing.'**
  String get watchRelayAlertHint;

  /// No description provided for @watchRelayForeground.
  ///
  /// In en, this message translates to:
  /// **'Updates appear only while AI Watch is open. To get approval alerts, pair again with iCloud alerts enabled on the Mac.'**
  String get watchRelayForeground;

  /// No description provided for @watchRelayCheck.
  ///
  /// In en, this message translates to:
  /// **'Verify and show QR code'**
  String get watchRelayCheck;

  /// No description provided for @watchRelayConnectError.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to the relay. Check the address, protocol version, key and device clock.'**
  String get watchRelayConnectError;

  /// No description provided for @watchReviewAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Open Serlink to check watch approvals.'**
  String get watchReviewAlertBody;

  /// No description provided for @watchRelayPhoneAlerts.
  ///
  /// In en, this message translates to:
  /// **'Use the same iCloud account as the Mac to receive approval alerts.'**
  String get watchRelayPhoneAlerts;

  /// No description provided for @watchRelayAlertDelayed.
  ///
  /// In en, this message translates to:
  /// **'The Mac could not send the last alert to iCloud on time. Check its iCloud connection and keep AI Watch open for updates.'**
  String get watchRelayAlertDelayed;

  /// No description provided for @watchRelayAddress.
  ///
  /// In en, this message translates to:
  /// **'Relay address'**
  String get watchRelayAddress;

  /// No description provided for @watchRelayKey.
  ///
  /// In en, this message translates to:
  /// **'Relay key'**
  String get watchRelayKey;

  /// No description provided for @watchShowCode.
  ///
  /// In en, this message translates to:
  /// **'Show pairing code'**
  String get watchShowCode;

  /// No description provided for @watchScan.
  ///
  /// In en, this message translates to:
  /// **'Scan Mac code'**
  String get watchScan;

  /// No description provided for @watchScanSteps.
  ///
  /// In en, this message translates to:
  /// **'In Serlink on iPhone, open AI Watch from Settings and scan this code. Keep it private.'**
  String get watchScanSteps;

  /// No description provided for @watchCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare both screens'**
  String get watchCompare;

  /// No description provided for @watchCompareMac.
  ///
  /// In en, this message translates to:
  /// **'Confirm only if all eight digits match the iPhone in your hand.'**
  String get watchCompareMac;

  /// No description provided for @watchComparePhone.
  ///
  /// In en, this message translates to:
  /// **'Check all eight digits, then confirm on your Mac. Cancel if they differ.'**
  String get watchComparePhone;

  /// No description provided for @watchMatch.
  ///
  /// In en, this message translates to:
  /// **'Match and pair'**
  String get watchMatch;

  /// No description provided for @watchConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get watchConnect;

  /// No description provided for @watchExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires in {time}'**
  String watchExpires(String time);

  /// No description provided for @watchDevice.
  ///
  /// In en, this message translates to:
  /// **'Paired device'**
  String get watchDevice;

  /// No description provided for @watchOnline.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get watchOnline;

  /// No description provided for @watchOffline.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Mac'**
  String get watchOffline;

  /// No description provided for @watchPhoneAway.
  ///
  /// In en, this message translates to:
  /// **'iPhone not viewing'**
  String get watchPhoneAway;

  /// No description provided for @watchLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last reply at {time}'**
  String watchLastSeen(String time);

  /// No description provided for @watchRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get watchRefresh;

  /// No description provided for @watchRevoke.
  ///
  /// In en, this message translates to:
  /// **'Remove pairing'**
  String get watchRevoke;

  /// No description provided for @watchRevokeHint.
  ///
  /// In en, this message translates to:
  /// **'This ends the watch, closes its SSH connection and removes phone access. Work already sent may still run.'**
  String get watchRevokeHint;

  /// No description provided for @watchForget.
  ///
  /// In en, this message translates to:
  /// **'Forget this Mac'**
  String get watchForget;

  /// No description provided for @watchForgetHint.
  ///
  /// In en, this message translates to:
  /// **'This removes the pairing from this iPhone only. Stop any active work first. Remove the pairing on your Mac to revoke access there.'**
  String get watchForgetHint;

  /// No description provided for @watchAlerts.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get watchAlerts;

  /// No description provided for @watchAlertsOn.
  ///
  /// In en, this message translates to:
  /// **'Notification permission and iCloud subscription are active.'**
  String get watchAlertsOn;

  /// No description provided for @watchAlertBody.
  ///
  /// In en, this message translates to:
  /// **'Open Serlink to check watch approvals or updates.'**
  String get watchAlertBody;

  /// No description provided for @watchAlertHint.
  ///
  /// In en, this message translates to:
  /// **'Notifications hide hosts and commands. If an alert is missed, open the bell on Hosts to check your Mac. Expired requests can’t be approved.'**
  String get watchAlertHint;

  /// No description provided for @watchReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to set up'**
  String get watchReady;

  /// No description provided for @watchIdle.
  ///
  /// In en, this message translates to:
  /// **'No active watch'**
  String get watchIdle;

  /// No description provided for @watchIdleHint.
  ///
  /// In en, this message translates to:
  /// **'Start a watch on the Mac to grant this iPhone access to one host.'**
  String get watchIdleHint;

  /// No description provided for @watchSetup.
  ///
  /// In en, this message translates to:
  /// **'Set up watch'**
  String get watchSetup;

  /// No description provided for @watchChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a trusted host'**
  String get watchChoose;

  /// No description provided for @watchNoHosts.
  ///
  /// In en, this message translates to:
  /// **'Connect to a host on the Mac and verify its fingerprint first.'**
  String get watchNoHosts;

  /// No description provided for @watchMode.
  ///
  /// In en, this message translates to:
  /// **'Watch mode'**
  String get watchMode;

  /// No description provided for @watchApprovals.
  ///
  /// In en, this message translates to:
  /// **'Approvals only'**
  String get watchApprovals;

  /// No description provided for @watchApprovalsHint.
  ///
  /// In en, this message translates to:
  /// **'Review one command at a time for an authorized MCP session on this host. Locking the vault ends this watch.'**
  String get watchApprovalsHint;

  /// No description provided for @watchOnDemand.
  ///
  /// In en, this message translates to:
  /// **'On demand'**
  String get watchOnDemand;

  /// No description provided for @watchOnDemandHint.
  ///
  /// In en, this message translates to:
  /// **'Prepare a connection now. Activate it from iPhone for 15 or 30 minutes within the time limit.'**
  String get watchOnDemandHint;

  /// No description provided for @watchContinuous.
  ///
  /// In en, this message translates to:
  /// **'Scheduled checks'**
  String get watchContinuous;

  /// No description provided for @watchContinuousHint.
  ///
  /// In en, this message translates to:
  /// **'Run the selected check immediately and repeat while the Mac is awake.'**
  String get watchContinuousHint;

  /// No description provided for @watchDuration.
  ///
  /// In en, this message translates to:
  /// **'Time limit'**
  String get watchDuration;

  /// No description provided for @watchInterval.
  ///
  /// In en, this message translates to:
  /// **'Check interval'**
  String get watchInterval;

  /// No description provided for @watchHours.
  ///
  /// In en, this message translates to:
  /// **'{count} h'**
  String watchHours(int count);

  /// No description provided for @watchNext.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get watchNext;

  /// No description provided for @watchBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get watchBack;

  /// No description provided for @watchReviewSetup.
  ///
  /// In en, this message translates to:
  /// **'Review permissions'**
  String get watchReviewSetup;

  /// No description provided for @watchStart.
  ///
  /// In en, this message translates to:
  /// **'Start watch'**
  String get watchStart;

  /// No description provided for @watchSettings.
  ///
  /// In en, this message translates to:
  /// **'Access and tasks'**
  String get watchSettings;

  /// No description provided for @watchKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep this session'**
  String get watchKeep;

  /// No description provided for @watchKeepHint.
  ///
  /// In en, this message translates to:
  /// **'Authenticate once using this host’s account. The watch keeps the connection after vault lock. If it drops, set up again on the Mac.'**
  String get watchKeepHint;

  /// No description provided for @watchDedicated.
  ///
  /// In en, this message translates to:
  /// **'Use a separate SSH key'**
  String get watchDedicated;

  /// No description provided for @watchDedicatedHint.
  ///
  /// In en, this message translates to:
  /// **'Use a different, restricted account on the server. Its private key stays in Mac memory until the watch ends so it can reconnect. Direct connections only.'**
  String get watchDedicatedHint;

  /// No description provided for @watchKey.
  ///
  /// In en, this message translates to:
  /// **'Private key'**
  String get watchKey;

  /// No description provided for @watchAccount.
  ///
  /// In en, this message translates to:
  /// **'SSH account'**
  String get watchAccount;

  /// No description provided for @watchCheck.
  ///
  /// In en, this message translates to:
  /// **'Health check'**
  String get watchCheck;

  /// No description provided for @watchDefaultCheck.
  ///
  /// In en, this message translates to:
  /// **'Uptime and disk space'**
  String get watchDefaultCheck;

  /// No description provided for @watchCheckHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a reviewed script with no side effects or secrets. Exit code 0 means healthy. Exit code 1 signals a fault.'**
  String get watchCheckHint;

  /// No description provided for @watchRepair.
  ///
  /// In en, this message translates to:
  /// **'Recovery script'**
  String get watchRepair;

  /// No description provided for @watchRepairHint.
  ///
  /// In en, this message translates to:
  /// **'After two checks return 1 in a row, request approval and check again. Run this script at most once, then verify recovery.'**
  String get watchRepairHint;

  /// No description provided for @watchAutoRepair.
  ///
  /// In en, this message translates to:
  /// **'Allow one automatic repair'**
  String get watchAutoRepair;

  /// No description provided for @watchAutoRisk.
  ///
  /// In en, this message translates to:
  /// **'This exact script can run without asking again. A script can still change server data. Only enable this for a tested, limited operation.'**
  String get watchAutoRisk;

  /// No description provided for @watchMirror.
  ///
  /// In en, this message translates to:
  /// **'Forward MCP command requests'**
  String get watchMirror;

  /// No description provided for @watchMirrorHint.
  ///
  /// In en, this message translates to:
  /// **'Only for existing permissions on this host while the vault is unlocked. File operations, client access and host trust stay on the Mac.'**
  String get watchMirrorHint;

  /// No description provided for @watchConsent.
  ///
  /// In en, this message translates to:
  /// **'Continue while locked'**
  String get watchConsent;

  /// No description provided for @watchConsentHint.
  ///
  /// In en, this message translates to:
  /// **'Keep Serlink open and the Mac powered. Only the selected SSH connection stays available. The phone cannot unlock the vault or extend the watch. Closing the lid may interrupt work.'**
  String get watchConsentHint;

  /// No description provided for @watchPlanner.
  ///
  /// In en, this message translates to:
  /// **'Accept tasks with Codex'**
  String get watchPlanner;

  /// No description provided for @watchPlannerHint.
  ///
  /// In en, this message translates to:
  /// **'Uses the signed-in Codex CLI on this Mac. Tasks, exit codes and check counts are sent to the model. Review every proposed command. Usage may incur charges.'**
  String get watchPlannerHint;

  /// No description provided for @watchPlannerPath.
  ///
  /// In en, this message translates to:
  /// **'Trusted Codex executable'**
  String get watchPlannerPath;

  /// No description provided for @watchTriage.
  ///
  /// In en, this message translates to:
  /// **'Diagnose repeated failures once'**
  String get watchTriage;

  /// No description provided for @watchShare.
  ///
  /// In en, this message translates to:
  /// **'Include an output excerpt'**
  String get watchShare;

  /// No description provided for @watchShareRisk.
  ///
  /// In en, this message translates to:
  /// **'Up to 1,800 characters of previous output go to Codex. Filters can miss secrets. Leave off for sensitive hosts.'**
  String get watchShareRisk;

  /// No description provided for @watchManualPermission.
  ///
  /// In en, this message translates to:
  /// **'Allow manual commands after takeover'**
  String get watchManualPermission;

  /// No description provided for @watchManualHint.
  ///
  /// In en, this message translates to:
  /// **'The phone can run a command as the selected SSH account after biometric confirmation. Each command starts in a new shell.'**
  String get watchManualHint;

  /// No description provided for @watchPty.
  ///
  /// In en, this message translates to:
  /// **'Interactive terminal'**
  String get watchPty;

  /// No description provided for @watchPtyHint.
  ///
  /// In en, this message translates to:
  /// **'A separate biometric check opens a full shell for up to five minutes. Keystrokes go directly to the server without individual review. Unavailable with command model checks.'**
  String get watchPtyHint;

  /// No description provided for @watchNone.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get watchNone;

  /// No description provided for @watchStarting.
  ///
  /// In en, this message translates to:
  /// **'Verifying connection'**
  String get watchStarting;

  /// No description provided for @watchStandby.
  ///
  /// In en, this message translates to:
  /// **'Ready to activate'**
  String get watchStandby;

  /// No description provided for @watchActive.
  ///
  /// In en, this message translates to:
  /// **'Watching'**
  String get watchActive;

  /// No description provided for @watchManual.
  ///
  /// In en, this message translates to:
  /// **'You have control'**
  String get watchManual;

  /// No description provided for @watchHalted.
  ///
  /// In en, this message translates to:
  /// **'Paused for review'**
  String get watchHalted;

  /// No description provided for @watchEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends at {time}'**
  String watchEnds(String time);

  /// No description provided for @watchUntil.
  ///
  /// In en, this message translates to:
  /// **'Active until {time}'**
  String watchUntil(String time);

  /// No description provided for @watchUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Next check at {time}'**
  String watchUpcoming(String time);

  /// No description provided for @watchCounts.
  ///
  /// In en, this message translates to:
  /// **'{passed} of {total} checks passed'**
  String watchCounts(int passed, int total);

  /// No description provided for @watchStop.
  ///
  /// In en, this message translates to:
  /// **'End watch'**
  String get watchStop;

  /// No description provided for @watchStopHint.
  ///
  /// In en, this message translates to:
  /// **'End this watch and close its connection. Commands already sent may still be running. Only the Mac can start a new watch.'**
  String get watchStopHint;

  /// No description provided for @watchTakeover.
  ///
  /// In en, this message translates to:
  /// **'Take control'**
  String get watchTakeover;

  /// No description provided for @watchTakeoverHint.
  ///
  /// In en, this message translates to:
  /// **'Stop automation, cancel pending approvals and pause MCP sessions on this host. Work already sent may continue. Resume MCP separately on the Mac.'**
  String get watchTakeoverHint;

  /// No description provided for @watchPauseHint.
  ///
  /// In en, this message translates to:
  /// **'MCP access is paused for this host. End the watch before resuming.'**
  String get watchPauseHint;

  /// No description provided for @watchResume.
  ///
  /// In en, this message translates to:
  /// **'Resume MCP'**
  String get watchResume;

  /// No description provided for @watchActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate for {time}'**
  String watchActivate(String time);

  /// No description provided for @watchInspect.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get watchInspect;

  /// No description provided for @watchThinking.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a Codex proposal'**
  String get watchThinking;

  /// No description provided for @watchAssign.
  ///
  /// In en, this message translates to:
  /// **'Send task'**
  String get watchAssign;

  /// No description provided for @watchObjective.
  ///
  /// In en, this message translates to:
  /// **'What should Codex investigate?'**
  String get watchObjective;

  /// No description provided for @watchTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Your task goes to Codex on the Mac. Omit credentials and secrets.'**
  String get watchTaskHint;

  /// No description provided for @watchCommand.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get watchCommand;

  /// No description provided for @watchRun.
  ///
  /// In en, this message translates to:
  /// **'Review and run'**
  String get watchRun;

  /// No description provided for @watchApprove.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get watchApprove;

  /// No description provided for @watchReview.
  ///
  /// In en, this message translates to:
  /// **'Approval needed'**
  String get watchReview;

  /// No description provided for @watchReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Read the entire command and verify the target. Model suggestions and server output can be misleading.'**
  String get watchReviewHint;

  /// No description provided for @watchIsolated.
  ///
  /// In en, this message translates to:
  /// **'New shell'**
  String get watchIsolated;

  /// No description provided for @watchExisting.
  ///
  /// In en, this message translates to:
  /// **'Existing MCP terminal'**
  String get watchExisting;

  /// No description provided for @watchRule.
  ///
  /// In en, this message translates to:
  /// **'Policy check'**
  String get watchRule;

  /// No description provided for @watchProposal.
  ///
  /// In en, this message translates to:
  /// **'Codex proposal'**
  String get watchProposal;

  /// No description provided for @watchResult.
  ///
  /// In en, this message translates to:
  /// **'Last output'**
  String get watchResult;

  /// No description provided for @watchExitCode.
  ///
  /// In en, this message translates to:
  /// **'Exit code {code}'**
  String watchExitCode(int code);

  /// No description provided for @watchTruncated.
  ///
  /// In en, this message translates to:
  /// **'Only the first 4 KiB are shown.'**
  String get watchTruncated;

  /// No description provided for @watchLog.
  ///
  /// In en, this message translates to:
  /// **'Recent activity'**
  String get watchLog;

  /// No description provided for @watchDetails.
  ///
  /// In en, this message translates to:
  /// **'Permissions'**
  String get watchDetails;

  /// No description provided for @watchSent.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the Mac to confirm receipt'**
  String get watchSent;

  /// No description provided for @watchAuthenticate.
  ///
  /// In en, this message translates to:
  /// **'Confirm “{action}” for {host}'**
  String watchAuthenticate(String action, String host);

  /// No description provided for @watchTerminalClosed.
  ///
  /// In en, this message translates to:
  /// **'Terminal closed. Remote work may still be running.'**
  String get watchTerminalClosed;

  /// No description provided for @watchStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get watchStarted;

  /// No description provided for @watchSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Succeeded'**
  String get watchSucceeded;

  /// No description provided for @watchFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get watchFailed;

  /// No description provided for @watchExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get watchExpired;

  /// No description provided for @watchApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get watchApproved;

  /// No description provided for @watchDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined or expired'**
  String get watchDeclined;

  /// No description provided for @watchStopped.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get watchStopped;

  /// No description provided for @watchRecovered.
  ///
  /// In en, this message translates to:
  /// **'Recovered'**
  String get watchRecovered;

  /// No description provided for @watchVerify.
  ///
  /// In en, this message translates to:
  /// **'Recheck'**
  String get watchVerify;

  /// No description provided for @watchUnhealthy.
  ///
  /// In en, this message translates to:
  /// **'The check failed. Review the output and exit code.'**
  String get watchUnhealthy;

  /// No description provided for @watchChanged.
  ///
  /// In en, this message translates to:
  /// **'The host, key or script changed. Review it on the Mac before starting again.'**
  String get watchChanged;

  /// No description provided for @watchUnknown.
  ///
  /// In en, this message translates to:
  /// **'Result unknown. Check the server before retrying.'**
  String get watchUnknown;

  /// No description provided for @watchBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked by the command policy or model check.'**
  String get watchBlocked;

  /// No description provided for @watchBusy.
  ///
  /// In en, this message translates to:
  /// **'Another operation is in progress.'**
  String get watchBusy;

  /// No description provided for @watchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not complete this action. Refresh the watch status.'**
  String get watchUnavailable;

  /// No description provided for @watchStale.
  ///
  /// In en, this message translates to:
  /// **'This request has expired or changed. Check the latest status.'**
  String get watchStale;

  /// No description provided for @watchTrustError.
  ///
  /// In en, this message translates to:
  /// **'Verify the host address and fingerprint on your Mac first.'**
  String get watchTrustError;

  /// No description provided for @watchPairError.
  ///
  /// In en, this message translates to:
  /// **'Pairing unavailable. Check the saved pairing or generate a new code.'**
  String get watchPairError;

  /// No description provided for @watchIdentityError.
  ///
  /// In en, this message translates to:
  /// **'Use a separate private key and a different non-root account.'**
  String get watchIdentityError;

  /// No description provided for @watchScriptError.
  ///
  /// In en, this message translates to:
  /// **'This script cannot run automatically. Check its risk level and confirmation setting.'**
  String get watchScriptError;

  /// No description provided for @watchRepairError.
  ///
  /// In en, this message translates to:
  /// **'Choose a different recovery script and review its confirmation setting.'**
  String get watchRepairError;

  /// No description provided for @watchConnectionError.
  ///
  /// In en, this message translates to:
  /// **'SSH unavailable. Check the fingerprint, credentials and network on the Mac.'**
  String get watchConnectionError;

  /// No description provided for @watchCloudError.
  ///
  /// In en, this message translates to:
  /// **'Check iCloud sign-in and CloudKit access. Pairing requires the same iCloud account.'**
  String get watchCloudError;

  /// No description provided for @watchRelayError.
  ///
  /// In en, this message translates to:
  /// **'Enter a WSS or HTTPS origin and a 43-character base64url relay key.'**
  String get watchRelayError;

  /// No description provided for @watchBiometryError.
  ///
  /// In en, this message translates to:
  /// **'Biometric confirmation did not finish. Use a device with biometrics set up and try again.'**
  String get watchBiometryError;

  /// No description provided for @watchCameraError.
  ///
  /// In en, this message translates to:
  /// **'Allow camera access in Settings to scan the pairing code.'**
  String get watchCameraError;

  /// No description provided for @watchScopeError.
  ///
  /// In en, this message translates to:
  /// **'This action is outside the current permissions. Review the watch on the Mac.'**
  String get watchScopeError;

  /// No description provided for @watchPlannerError.
  ///
  /// In en, this message translates to:
  /// **'No usable proposal. Check the Codex CLI path, version and sign-in on your Mac.'**
  String get watchPlannerError;

  /// No description provided for @watchLedgerError.
  ///
  /// In en, this message translates to:
  /// **'The local activity log is unavailable. Check Keychain access on the Mac.'**
  String get watchLedgerError;

  /// No description provided for @watchNotificationError.
  ///
  /// In en, this message translates to:
  /// **'Notifications unavailable. Check system settings and iCloud access.'**
  String get watchNotificationError;

  /// No description provided for @watchDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Unpair both devices'**
  String get watchDisconnect;

  /// No description provided for @watchDisconnectHint.
  ///
  /// In en, this message translates to:
  /// **'The Mac will stop this watch and revoke access. Wait for its confirmation before leaving. Commands already sent may continue.'**
  String get watchDisconnectHint;

  /// No description provided for @watchAlertsOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off notifications'**
  String get watchAlertsOff;

  /// No description provided for @watchAlertsMuted.
  ///
  /// In en, this message translates to:
  /// **'Notifications are muted in iPhone settings.'**
  String get watchAlertsMuted;

  /// No description provided for @watchShortControl.
  ///
  /// In en, this message translates to:
  /// **'Manual access will last up to 15 minutes and end with this watch.'**
  String get watchShortControl;

  /// No description provided for @watchTakeoverLimit.
  ///
  /// In en, this message translates to:
  /// **'Taking control ends automatic work. Manual access stops when the activation expires. From standby, you get up to 15 minutes.'**
  String get watchTakeoverLimit;

  /// No description provided for @watchTask.
  ///
  /// In en, this message translates to:
  /// **'Your task'**
  String get watchTask;

  /// No description provided for @watchAdvice.
  ///
  /// In en, this message translates to:
  /// **'Codex suggestion'**
  String get watchAdvice;

  /// No description provided for @watchPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for result'**
  String get watchPending;

  /// No description provided for @watchShowOutput.
  ///
  /// In en, this message translates to:
  /// **'Show full excerpt'**
  String get watchShowOutput;

  /// No description provided for @watchLessOutput.
  ///
  /// In en, this message translates to:
  /// **'Collapse output'**
  String get watchLessOutput;

  /// No description provided for @watchNoCommand.
  ///
  /// In en, this message translates to:
  /// **'This watch only allows pausing automation. Manual commands are off.'**
  String get watchNoCommand;

  /// No description provided for @watchUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'No confirmation from the Mac. Check the latest status before retrying.'**
  String get watchUnconfirmed;

  /// No description provided for @watchQuit.
  ///
  /// In en, this message translates to:
  /// **'End AI Watch and close Serlink?'**
  String get watchQuit;

  /// No description provided for @watchQuitHint.
  ///
  /// In en, this message translates to:
  /// **'The iPhone will lose access and automatic checks will stop. Commands already sent may continue. Minimize Serlink to keep watching.'**
  String get watchQuitHint;

  /// No description provided for @watchPaused.
  ///
  /// In en, this message translates to:
  /// **'MCP paused'**
  String get watchPaused;

  /// No description provided for @watchClientShell.
  ///
  /// In en, this message translates to:
  /// **'This uses the existing terminal. Its account and working directory may have changed.'**
  String get watchClientShell;

  /// No description provided for @watchPausesError.
  ///
  /// In en, this message translates to:
  /// **'Unable to load paused hosts. New MCP connections and watches are blocked until the Keychain is available.'**
  String get watchPausesError;

  /// No description provided for @watchPauseSaveError.
  ///
  /// In en, this message translates to:
  /// **'The host is paused for now, but the change could not be saved. Check Keychain access on the Mac before restarting.'**
  String get watchPauseSaveError;

  /// No description provided for @watchLastKnown.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. The status below is from the last reply. Confirm the current state on your Mac before retrying.'**
  String get watchLastKnown;

  /// No description provided for @watchSigning.
  ///
  /// In en, this message translates to:
  /// **'Confirm the action with biometrics'**
  String get watchSigning;

  /// No description provided for @watchActivateUntil.
  ///
  /// In en, this message translates to:
  /// **'Activate until {time}'**
  String watchActivateUntil(String time);

  /// No description provided for @watchNeedIdentity.
  ///
  /// In en, this message translates to:
  /// **'To reconnect automatically, first add a separate private key in Credentials. Use a restricted SSH account.'**
  String get watchNeedIdentity;

  /// No description provided for @watchRootAccess.
  ///
  /// In en, this message translates to:
  /// **'This SSH login is root. Commands can change the entire system. Prefer a restricted account for unattended work.'**
  String get watchRootAccess;

  /// No description provided for @watchResumeHint.
  ///
  /// In en, this message translates to:
  /// **'Previously authorized clients can connect to this host again. Review their access in MCP settings.'**
  String get watchResumeHint;

  /// No description provided for @watchSetupHint.
  ///
  /// In en, this message translates to:
  /// **'To send tasks from iPhone, choose On demand or Scheduled checks and turn on Codex in the next step.'**
  String get watchSetupHint;

  /// No description provided for @watchTasksOff.
  ///
  /// In en, this message translates to:
  /// **'Tasks are off for this watch. To accept tasks, enable Codex when setting up the next watch on the Mac.'**
  String get watchTasksOff;

  /// No description provided for @watchTransportError.
  ///
  /// In en, this message translates to:
  /// **'The watch link is unavailable. Check the network on both devices.'**
  String get watchTransportError;

  /// No description provided for @watchMacIdleHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a host and set the actions and time limit for this iPhone.'**
  String get watchMacIdleHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
