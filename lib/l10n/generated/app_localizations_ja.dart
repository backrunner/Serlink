// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appTitle => 'Serlink';

  @override
  String get navHosts => 'ホスト';

  @override
  String get navSessions => 'セッション';

  @override
  String get navTransfers => '転送';

  @override
  String get navSnippets => 'スニペット';

  @override
  String get navSettings => '設定';

  @override
  String get searchHostsPlaceholder => 'ホスト、アドレス、タグを検索';

  @override
  String get searchSnippetsPlaceholder => 'スニペットとコマンドを検索';

  @override
  String get searchSessionsPlaceholder => 'アクティブなセッションを検索';

  @override
  String get searchTransfersPlaceholder => '転送を検索';

  @override
  String get searchSettingsPlaceholder => '設定を検索';

  @override
  String get openLocalTerminalTooltip => 'ローカル端末タブを開く';

  @override
  String get clearSearchTooltip => '検索をクリア';

  @override
  String get vaultTitle => 'ボールト';

  @override
  String get hostsTitle => 'ホスト';

  @override
  String get hostsLoading => '暗号化されたホスト記録を読み込んでいます';

  @override
  String get hostsNoMatchesTitle => '一致なし';

  @override
  String get hostsNoMatchesBody => '現在のワークスペース検索に一致するホストはありません。';

  @override
  String get hostsDeleteTitle => 'ホストを削除しますか？';

  @override
  String get hostsDeleteBody => 'このホストと、他のホストで使われていない認証情報を削除します。';

  @override
  String get hostsDeleteAction => '削除';

  @override
  String get hostsDeletedSnack => 'ホストを削除しました。';

  @override
  String get hostsDeleteFailedSnack => 'ホストを削除できませんでした。';

  @override
  String get hostsAddTooltip => 'ホストを追加';

  @override
  String get hostsSortTooltip => 'ホストを並べ替え';

  @override
  String get hostsSortByName => '名前順';

  @override
  String get hostsSortByLastConnected => '最終接続順';

  @override
  String get hostsSortByAdded => '追加日時順';

  @override
  String get hostsEmptyTitle => 'ホストがありません';

  @override
  String get hostsEmptyBody => 'SSH 設定をインポートするか、ホストを追加してセッションを開始します。';

  @override
  String get hostsAddAction => 'ホストを追加';

  @override
  String get sessionsEmptyTitle => 'アクティブなタブはありません';

  @override
  String get sessionsEmptyBody => 'ホストから開くと、端末または SFTP タブを作成できます。';

  @override
  String get snippetsTitle => 'スニペット';

  @override
  String get snippetsLockedBody => 'コマンドスニペットを管理するにはボールトを解除してください。';

  @override
  String get snippetsLoading => '暗号化されたスニペットを読み込んでいます。';

  @override
  String get snippetsNoMatchesBody => '現在のワークスペース検索に一致するスニペットはありません。';

  @override
  String get snippetsAddTooltip => 'スニペットを追加';

  @override
  String get snippetsEmptyTitle => 'スニペットがありません';

  @override
  String get snippetsEmptyBody => 'よく使う端末コマンドを再利用できるように、コマンドスニペットを追加します。';

  @override
  String get snippetsAddAction => 'スニペットを追加';

  @override
  String get transfersTitle => '転送';

  @override
  String get transfersPreparing => '転送キューを準備しています。';

  @override
  String get transfersEmptyTitle => '転送はありません';

  @override
  String get transfersEmptyBody => 'SFTP のアップロードとダウンロードはここに表示されます。';

  @override
  String get transfersNoMatchesBody => '現在のワークスペース検索に一致する転送タスクはありません。';

  @override
  String transfersItemCount(num count) {
    return '$count 件';
  }

  @override
  String transfersActiveCount(num count) {
    return '$count 件が実行中';
  }

  @override
  String get transfersClearAction => 'クリア';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsSubtitle => 'セキュリティ、同期、インポート/エクスポート、実行時の制御。';

  @override
  String get settingsGeneralSection => '一般';

  @override
  String get settingsTerminalPasteSection => 'ターミナルのペースト';

  @override
  String get settingsTerminalRightClick => '右クリック';

  @override
  String get settingsTerminalRightClickHelp =>
      '選択したテキストは右クリックでコピーできます。この設定はこの Mac のすべてのターミナルに適用されます。';

  @override
  String get settingsTerminalPasteDirect => '直接ペースト';

  @override
  String get settingsTerminalPasteMenu => 'メニューを表示';

  @override
  String get settingsTerminalPasteDisabled => 'オフ';

  @override
  String get settingsTerminalPasteShortcut => '⌘V でペースト';

  @override
  String get settingsTerminalPasteSaveFailed => 'ターミナルのペースト設定を保存できませんでした。';

  @override
  String get settingsLanguageTitle => '言語';

  @override
  String get settingsLanguageSubtitle => 'アプリの表示言語を選択します。';

  @override
  String get settingsLanguageSubtitleMobile => '表示言語';

  @override
  String get settingsLanguageSystem => 'システムに合わせる';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageSaved => '言語を更新しました。';

  @override
  String get settingsLanguageSaveFailed => '言語を更新できませんでした。';

  @override
  String get settingsSecuritySection => 'セキュリティ';

  @override
  String get settingsVaultTitle => 'ボールト';

  @override
  String get settingsVaultPreparing => '暗号化ストレージを準備しています';

  @override
  String get settingsVaultWaitingICloud => 'iCloud 同期を待っています。しばらくお待ちください。';

  @override
  String get settingsVaultNotCreatedPill => 'ボールト未作成';

  @override
  String get settingsVaultLockedPill => 'ボールトはロック中';

  @override
  String get settingsVaultUnlockedPill => 'ボールトはロック解除済み';

  @override
  String get settingsVaultLoadingPill => 'ボールトを読み込み中';

  @override
  String get settingsVaultNotCreated => '未作成です。';

  @override
  String get settingsVaultLocked => 'ロック中です。既存の接続は動作を続けます。';

  @override
  String get settingsVaultLockedMobile => 'ロック中';

  @override
  String get settingsVaultUnlocked => '新しい接続プロファイルを解決できます。';

  @override
  String get settingsVaultUnlockedMobile => '解除済み';

  @override
  String get settingsLockAction => 'ロック';

  @override
  String get settingsRecoverResetAction => '復旧 / リセット';

  @override
  String get settingsLocalUnlockTitle => '生体認証解除';

  @override
  String get settingsLocalUnlockSemantics => '生体認証解除を有効にする';

  @override
  String get settingsLocalUnlockNeedsVault => '生体認証解除を有効にする前にボールトを作成してください。';

  @override
  String get settingsLocalUnlockNeedsVaultMobile => '先に作成';

  @override
  String get settingsLocalUnlockEnabled => '有効です。ボールトをロックすると生体認証で解除できます。';

  @override
  String get settingsLocalUnlockEnabledMobile => '生体認証可';

  @override
  String get settingsLocalUnlockUnavailable => 'このデバイスでは生体認証を利用できません。';

  @override
  String get settingsLocalUnlockUnavailableMobile => '利用不可';

  @override
  String get settingsLocalUnlockDisabled => '無効です。ロック後はパスフレーズまたは復旧キーが必要です。';

  @override
  String get settingsLocalUnlockDisabledMobile => 'パスフレーズ必須';

  @override
  String get settingsUnlockWithDeviceAction => '生体認証を使用';

  @override
  String get settingsBackgroundPrivacyTitle => 'バックグラウンドのプライバシー';

  @override
  String get settingsBackgroundPrivacySemantics => 'バックグラウンドでプライバシー画面を表示';

  @override
  String get settingsBackgroundPrivacyEnabled =>
      'オン。Serlink がバックグラウンドに入るとロック画面を表示します。';

  @override
  String get settingsBackgroundPrivacyDisabled =>
      'オフ。バックグラウンドでも現在の画面を表示したままにします。';

  @override
  String get settingsBackgroundPrivacySaved => 'バックグラウンドのプライバシー設定を更新しました。';

  @override
  String get settingsBackgroundPrivacySaveFailed =>
      'バックグラウンドのプライバシー設定を更新できませんでした。';

  @override
  String get settingsSshConfigAutoImportTitle => 'SSH 設定の自動インポート';

  @override
  String get settingsSshConfigAutoImportSemantics => 'SSH 設定の新しいホストを自動的にインポート';

  @override
  String get settingsSshConfigAutoImportEnabled =>
      'オン。~/.ssh/config の新しいホストを自動的にインポートします。';

  @override
  String get settingsSshConfigAutoImportDisabled => 'オフ。新しいホストをインポートする前に確認します。';

  @override
  String get settingsSshConfigAutoImportSaved => 'SSH 設定の自動インポートを更新しました。';

  @override
  String get settingsSshConfigAutoImportSaveFailed =>
      'SSH 設定の自動インポートを更新できませんでした。';

  @override
  String get sshConfigNewHostsTitle => '新しい SSH 設定ホスト';

  @override
  String sshConfigNewHostsBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台の新しいホスト',
      one: '1 台の新しいホスト',
    );
    return '~/.ssh/config に $_temp0 が見つかりました。';
  }

  @override
  String get sshConfigAutoImportFutureTitle => '今後の追加を自動インポート';

  @override
  String get settingsCredentialsTitle => '認証情報';

  @override
  String get settingsCredentialsLocked => '暗号化された認証情報を確認するにはボールトを解除してください。';

  @override
  String get settingsCredentialsLockedMobile => '解除が必要';

  @override
  String get settingsKnownHostsTitle => '既知のホスト';

  @override
  String get settingsKnownHostsLocked => '信頼済みホスト指紋を確認するにはボールトを解除してください。';

  @override
  String get settingsKnownHostsLockedMobile => '解除が必要';

  @override
  String get settingsManageAction => '管理';

  @override
  String get settingsMcpSection => 'MCP / エージェントアクセス';

  @override
  String get settingsMcpServerTitle => 'エージェントサーバー';

  @override
  String get settingsMcpStatusRunning => '実行中';

  @override
  String get settingsMcpStatusStopped => '停止中';

  @override
  String get settingsMcpStatusError => 'エラー';

  @override
  String get settingsMcpServerSemantics => 'エージェントサーバーを有効にする';

  @override
  String settingsMcpServerRunning(String url) {
    return '$url で実行中';
  }

  @override
  String get settingsMcpServerStopped => '停止しています。';

  @override
  String settingsMcpServerError(String error) {
    return 'エラー: $error';
  }

  @override
  String get settingsMcpTokenTitle => 'アクセストークン';

  @override
  String get settingsMcpConfigTitle => 'クライアント設定';

  @override
  String get settingsMcpHttpConfigNeedsServer =>
      'エージェントサーバーを起動すると HTTP 設定を利用できます。';

  @override
  String get settingsMcpInstallTitle => 'エージェントへインストール';

  @override
  String get settingsMcpInstallAction => 'インストール';

  @override
  String get settingsMcpUpdateAction => '更新';

  @override
  String get settingsMcpInstalledLabel => 'インストール済み';

  @override
  String get settingsMcpInstallNoneDetected => '対応するエージェントがこの Mac で見つかりません。';

  @override
  String settingsMcpInstallSuccess(String agent) {
    return '$agent に Serlink MCP 設定を書き込みました。';
  }

  @override
  String settingsMcpInstallFailed(String error) {
    return '設定の書き込みに失敗しました: $error';
  }

  @override
  String get settingsMcpTokenNotAvailable => 'サーバーを起動するとトークンが生成されます。';

  @override
  String get settingsMcpTokenRevealTooltip => 'トークンを表示';

  @override
  String get settingsMcpTokenHideTooltip => 'トークンを隠す';

  @override
  String get settingsMcpTokenCopyTooltip => 'トークンをコピー';

  @override
  String get settingsMcpTokenCopied => 'トークンをクリップボードにコピーしました。';

  @override
  String get settingsMcpCopyHttpConfigAction => 'HTTP MCP 設定をコピー (JSON)';

  @override
  String get settingsMcpCopyStdioConfigAction => 'stdio ヘルパー設定をコピー (JSON)';

  @override
  String get settingsMcpConfigCopied => 'MCP クライアント設定をクリップボードにコピーしました。';

  @override
  String get settingsMcpStdioPathHint => 'このパスはアプリが同じ場所にある間有効です。';

  @override
  String get settingsMcpStdioNotInstalled =>
      'stdio ヘルパーは Serlink のリリースビルドに同梱されており、このインストールでは利用できません。';

  @override
  String get settingsMcpGrantsTitle => '許可済みエージェント';

  @override
  String get settingsMcpGrantsEmpty => '現在アクセス権を持つエージェントはありません。';

  @override
  String get settingsMcpGrantExpiry => 'アプリ終了まで';

  @override
  String get settingsMcpRevokeAction => '取り消す';

  @override
  String get settingsMcpSessionsTitle => 'アクティブなエージェントセッション';

  @override
  String get settingsMcpSessionsEmpty => 'アクティブなエージェントセッションはありません。';

  @override
  String settingsMcpSessionOpenedAt(String time) {
    return '$time に開始';
  }

  @override
  String agentPaneBadgeTooltip(String client) {
    return '$client が操作しています。';
  }

  @override
  String get agentPaneBadgeCloseTooltip => 'エージェントセッションを閉じる';

  @override
  String get settingsDataSection => 'データ';

  @override
  String get settingsImportExportTitle => 'インポート / エクスポート';

  @override
  String get settingsImportExportSubtitle =>
      'バックアップ、OpenSSH ファイル、証明書、known_hosts、メタデータ。';

  @override
  String get settingsImportExportSubtitleMobile => 'バックアップと SSH';

  @override
  String get settingsOpenAction => '開く';

  @override
  String get settingsRuntimeSection => '実行時';

  @override
  String get settingsDiagnosticBundleTitle => '診断ログ';

  @override
  String get settingsExportAction => 'エクスポート';

  @override
  String get settingsAboutSection => '情報';

  @override
  String get settingsRepositoryOpenFailed => 'リポジトリのリンクを開けませんでした。';

  @override
  String settingsAppVersionOnly(String version) {
    return 'バージョン $version';
  }

  @override
  String settingsAppVersionLabel(String version, String buildNumber) {
    return 'バージョン $version（$buildNumber）';
  }

  @override
  String get settingsAppVersionLoading => 'バージョンを読み込み中';

  @override
  String get settingsAppVersionUnavailable => 'バージョン情報を取得できません';

  @override
  String get settingsEnableLocalUnlockTitle => '生体認証解除を有効にしますか？';

  @override
  String get settingsDisableLocalUnlockTitle => '生体認証解除を無効にしますか？';

  @override
  String get settingsEnableLocalUnlockBody =>
      'Serlink は生体認証で保護されたランダムなデバイスキーを保存します。ボールトのパスフレーズは保存されません。';

  @override
  String get settingsDisableLocalUnlockBody =>
      '生体認証で保護されたデバイスキーを削除します。既存の接続は動作を続けます。';

  @override
  String get vaultEnableFaceIdUnlockTitle => '生体認証での解除を有効にしますか？';

  @override
  String get vaultEnableFaceIdUnlockBody =>
      'このデバイスで生体認証を使ってボールトを解除できます。Serlink は生体認証で保護されたランダムなデバイスキーのみを保存し、ボールトのパスフレーズは保存しません。';

  @override
  String get settingsEnableAction => '有効にする';

  @override
  String get settingsDisableAction => '無効にする';

  @override
  String get settingsLocalUnlockEnabledSnack =>
      '生体認証解除を有効にしました。ボールトをロックすると生体認証を使用できます。';

  @override
  String get settingsLocalUnlockVerifyFailedSnack => '生体認証解除を確認できませんでした。';

  @override
  String get settingsLocalUnlockDisabledSnack => '生体認証解除を無効にしました。';

  @override
  String get settingsLocalUnlockStillAvailableSnack =>
      'このデバイスでは生体認証解除がまだ利用できます。';

  @override
  String get settingsLocalUnlockUpdateFailed => '生体認証解除を更新できませんでした。';

  @override
  String get copyAction => 'コピー';

  @override
  String get syncSectionTitle => '同期';

  @override
  String get syncLoadingSettings => '同期設定を読み込んでいます。';

  @override
  String get syncLoadingEncryptedSettings => '暗号化された同期設定を読み込んでいます。';

  @override
  String get syncConfigureAction => '構成';

  @override
  String get syncEditAction => '編集';

  @override
  String get syncWebDavLocked => '暗号化同期を構成するにはボールトを解除してください。';

  @override
  String get syncICloudChecking => 'iCloud の利用可否を確認しています。';

  @override
  String get syncICloudLocked => 'iCloud で同期するにはボールトを解除してください。';

  @override
  String get syncDevicesTitle => 'デバイス';

  @override
  String get syncDevicesLoading => '暗号化されたデバイス記録を読み込んでいます。';

  @override
  String get syncViewAction => '表示';

  @override
  String get syncResetAction => 'リセット';

  @override
  String get syncRepairTitle => '同期の修復';

  @override
  String get syncRepairAction => '修復';

  @override
  String get syncResolveAction => '解決';

  @override
  String get syncRepairClockTitle => 'ローカル時刻を確認';

  @override
  String get syncRepairClockBody =>
      'WebDAV 証明書はまだ有効ではありません。このデバイスの時刻とタイムゾーンを確認し、自動同期の再試行を待ってください。';

  @override
  String get syncRepairTrustCertificateTitle => 'WebDAV 証明書を信頼しますか?';

  @override
  String get syncRepairTrustCertificateBody =>
      'WebDAV サーバーは信頼されていない証明書を使用しています。このエンドポイントの信頼を保存する前にフィンガープリントを確認してください。';

  @override
  String get syncRepairRemoteRebuildTitle => 'リモート同期を修復しますか?';

  @override
  String get syncRepairRemoteRebuildBody =>
      'リモートのマニフェストまたはレコードオブジェクトが不完全か破損しています。Serlink はローカルの暗号化レコードから再構築できます。';

  @override
  String get syncRepairInitializeRemoteTitle => 'リモート同期を初期化しますか?';

  @override
  String get syncRepairInitializeRemoteBody =>
      'リモートの場所に Serlink マニフェストがありません。Serlink はこの暗号化ボールトから作成できます。';

  @override
  String get syncRepairReplaceRemoteTitle => 'リモートボールトを置き換えますか?';

  @override
  String get syncRepairReplaceRemoteBody =>
      'リモートの場所は別のボールトに属しています。置き換えると、そのリモート Serlink 同期データがこの暗号化ボールトで上書きされます。';

  @override
  String get syncRepairRemoteVaultMismatchTitle => 'リモートは別のボールトです';

  @override
  String get syncRepairRemoteVaultMismatchBody =>
      'リモート同期データは別のボールトに属しています。リモートのボールトでこのデバイスを復元するか、このデバイスのボールトでリモートデータを置き換えるかを選択してください。';

  @override
  String get syncICloudRemoteVaultMismatchBody =>
      'iCloud には別の Serlink ボールトの同期データが保存されています。iCloud のボールトでこのデバイスを復元するか、このデバイスのボールトで iCloud データを置き換えるかを選択できます。';

  @override
  String get syncRemoteVaultMismatchLockedBody =>
      'リモート同期先には別の Serlink ボールトが保存されています。リモートデータを置き換えるには先にこのデバイスのボールトを解除するか、今すぐリモートのボールトでこのデバイスを復元してください。';

  @override
  String get syncRepairRestoreLocalTitle => 'ローカル同期データを復元しますか?';

  @override
  String get syncRepairRestoreLocalBody =>
      'リモート同期を再構築する前にローカルボールトデータの復旧が必要です。Serlink は現在のリモート同期データからローカルの暗号化レコードを復元できます。';

  @override
  String get syncRemoteRepaired => 'リモート同期を修復しました。';

  @override
  String get syncWebDavCertificateTrustSaved => 'WebDAV 証明書の信頼を保存しました。';

  @override
  String get syncErrorVaultDataMissing => '同期に必要なボールトデータがこのデバイスにありません。';

  @override
  String get syncErrorRemoteDataUnreadable => 'リモート同期データを読み取れませんでした。';

  @override
  String get syncErrorRemoteDataMissing => 'リモート同期データが見つかりません。';

  @override
  String get syncErrorRemoteWrongVault => 'リモート同期データは別のボールトに属しています。';

  @override
  String get syncErrorRemoteDataInvalid => 'リモート同期データが無効または破損しています。';

  @override
  String get syncErrorRemoteDataMismatch => 'リモート同期データがその内容と一致しません。';

  @override
  String get syncErrorRemoteVersionUnsupported =>
      'リモート同期データは新しいバージョンの Serlink で書き込まれました。同期する前に Serlink を更新するか、このデバイスで同期をオフにしてください。';

  @override
  String get syncErrorRemoteVaultDataMissing => 'リモートのボールトデータが見つかりません。';

  @override
  String get syncErrorRemoteVaultDataInvalid => 'リモートのボールトデータが無効または破損しています。';

  @override
  String get syncErrorRemoteResetMarkerInvalid => 'リモートのボールトリセットマーカーが無効です。';

  @override
  String get syncErrorRemoteChanged => '同期中にリモートデータが変更されました。';

  @override
  String get syncErrorRemoteVaultReset => 'リモートのボールトがリセットされました。';

  @override
  String get syncErrorNoConflictsSelected => 'マージする同期競合が選択されていません。';

  @override
  String get syncErrorConflictRecordMissing => '競合するレコードはこのデバイスにもう存在しません。';

  @override
  String get syncErrorVaultLocked => '同期する前にボールトを解除してください。';

  @override
  String get syncErrorLocalUnhealthy => '同期する前にローカルのボールトデータの復旧が必要です。';

  @override
  String get syncErrorProviderMissing => '有効な同期プロバイダーがありません。';

  @override
  String get syncErrorStagedProviderInvalid => 'ステージされた同期プロバイダーが無効です。';

  @override
  String get syncICloudEnabledSnack => 'iCloud 同期を有効にしました。';

  @override
  String get syncICloudPausedSnack => 'iCloud 同期を一時停止しました。';

  @override
  String get syncICloudRemoteVaultAdoptedSnack =>
      'iCloud に既存の Serlink ボールトがあります。そのボールトのパスフレーズで同期を続行してください。';

  @override
  String get syncICloudRemoteVaultAdoptedAfterInitializeSnack =>
      'iCloud の既存ボールトに切り替えたため、入力したパスフレーズは適用されませんでした。iCloud ボールトのパスフレーズで解除してください。';

  @override
  String get syncWebDavRemoteVaultAdoptedSnack =>
      'リモートのボールトに切り替えました。リモートボールトのパスフレーズで解除してください。';

  @override
  String get syncICloudUnavailableError => 'iCloud 同期は利用できません。';

  @override
  String get syncICloudSetupFailedError => 'iCloud 同期を設定できませんでした。';

  @override
  String syncConflictsResolvedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '同期競合を解決しました。$count 件の暗号化記録を同期しました。',
      one: '同期競合を解決しました。1 件の暗号化記録を同期しました。',
    );
    return '$_temp0';
  }

  @override
  String get syncSettingsLoadFailed => '同期設定を読み込めませんでした。';

  @override
  String syncLocalTimeLabel(String time) {
    return 'ローカル時刻: $time';
  }

  @override
  String syncEndpointLabel(String endpoint) {
    return 'エンドポイント: $endpoint';
  }

  @override
  String syncValidFromLabel(String time) {
    return '有効開始: $time';
  }

  @override
  String syncValidUntilLabel(String time) {
    return '有効期限: $time';
  }

  @override
  String get doneAction => '完了';

  @override
  String get syncConflictsTitle => '同期の競合';

  @override
  String syncConflictsSubtitle(num count) {
    return '$count 件の暗号化レコードの確認が必要です。';
  }

  @override
  String get syncReviewAction => '確認';

  @override
  String get syncUseRemoteAction => 'リモートを使用';

  @override
  String get syncKeepLocalAction => 'ローカルを保持';

  @override
  String get syncUseRemoteTitle => 'リモートの記録を使用しますか？';

  @override
  String get syncKeepLocalTitle => 'ローカルの記録を保持しますか？';

  @override
  String get syncUseRemoteBody => '同期前に、リモートの暗号化レコードが競合しているローカルレコードを置き換えます。';

  @override
  String get syncKeepLocalBody => 'ローカルの暗号化レコードが競合しているリモートレコードを上書きします。';

  @override
  String get syncPausedICloudSubtitle =>
      '一時停止中です。暗号化レコードはプライベート iCloud データベースで同期されます。';

  @override
  String get syncEnabledStatus => '有効';

  @override
  String get syncPausedStatus => '一時停止中';

  @override
  String get syncWebDavNotConfiguredSubtitle =>
      '未構成です。暗号化されたマニフェストとレコードのみを扱います。';

  @override
  String get syncHttpAllowedStatus => 'HTTP 許可';

  @override
  String get syncHttpsStatus => 'HTTPS';

  @override
  String get syncAutoSyncWaiting => '自動同期待機中';

  @override
  String get syncAutoSyncNeedsVault => '同期を開始するにはボールトを作成してください';

  @override
  String get syncAutoSyncNeedsUnlock => '同期を続けるにはボールトを解除してください';

  @override
  String get syncAutoSyncReady => '自動同期準備完了';

  @override
  String syncLastSynced(String time) {
    return '前回の同期 $time';
  }

  @override
  String syncLastFailed(String time) {
    return '$time に同期失敗';
  }

  @override
  String get syncAutoSyncQueued => '自動同期はキューにあります';

  @override
  String get syncSyncingAutomatically => '自動同期中';

  @override
  String syncConflictCount(num count) {
    return '$count 件の競合';
  }

  @override
  String get syncAutoSyncFailed => '自動同期に失敗しました';

  @override
  String get saveAction => '保存';

  @override
  String get savingAction => '保存中';

  @override
  String get closeAction => '閉じる';

  @override
  String get removeAction => '削除';

  @override
  String get importAction => 'インポート';

  @override
  String get deleteAction => '削除';

  @override
  String get renameAction => '名前を変更';

  @override
  String get skipAction => 'スキップ';

  @override
  String get pasteAction => 'ペースト';

  @override
  String get confirmAction => '確認';

  @override
  String get denyAction => '拒否';

  @override
  String get allowAction => '許可';

  @override
  String get applyAction => '適用';

  @override
  String get createAction => '作成';

  @override
  String get runAction => '実行';

  @override
  String get pauseAction => '一時停止';

  @override
  String get resumeAction => '再開';

  @override
  String get retryAction => '再試行';

  @override
  String get connectAction => '接続';

  @override
  String get chooseFolderAction => 'フォルダを選択';

  @override
  String get loadingSemantics => '読み込み中';

  @override
  String get securityWebDavCertificateChangedTitle => 'WebDAV 証明書が変更されました';

  @override
  String get securityTrustWebDavCertificateTitle => 'WebDAV 証明書を信頼しますか？';

  @override
  String get securityHostKeyChangedTitle => 'ホストキーが変更されました';

  @override
  String get securityConfirmFingerprintTitle => '指紋を確認';

  @override
  String securityAlgorithmLabel(String value) {
    return 'アルゴリズム: $value';
  }

  @override
  String securityPreviousLabel(String value) {
    return '以前: $value';
  }

  @override
  String securitySubjectLabel(String value) {
    return 'サブジェクト: $value';
  }

  @override
  String securityIssuerLabel(String value) {
    return '発行者: $value';
  }

  @override
  String securityValidRangeLabel(String from, String to) {
    return '有効期間: $from から $to';
  }

  @override
  String get securityCertificateClockWarning =>
      'この証明書はまだ有効ではありません。信頼する前にこのデバイスの時刻を確認してください。';

  @override
  String get securityTrustOnceAction => '今回のみ信頼';

  @override
  String get securityTrustAndSaveAction => '信頼して保存';

  @override
  String get securityEncryptedExport => '暗号化エクスポート';

  @override
  String get securityUnencryptedExport => '未暗号化エクスポート';

  @override
  String securitySensitiveFields(String fields) {
    return '機密フィールド: $fields';
  }

  @override
  String get securityCannotBeUndone => 'この操作は元に戻せません。';

  @override
  String get securityPasteMultipleLinesTitle => '複数行をペーストしますか？';

  @override
  String securityPasteMultipleLinesBody(num count) {
    return '$count 行がアクティブな端末に送信されます。';
  }

  @override
  String get securityAgentAccessTitle => 'エージェントのアクセス要求';

  @override
  String securityAgentAccessBody(String client, String host) {
    return '$client が $host でセッションを開こうとしています。';
  }

  @override
  String securityAgentAccessHostIdLabel(String id) {
    return 'ホスト ID: $id';
  }

  @override
  String get securityAgentAccessWarning =>
      'Serlink を終了するか許可を取り消すまで、エージェントはこのホストで新しいセッションを開き、コマンドの実行、端末出力の読み取り、リモートファイルの一覧表示とダウンロードができます。';

  @override
  String get securityAgentCommandTitle => 'エージェントのコマンド確認';

  @override
  String securityAgentCommandBody(String client, String host) {
    return '$client が $host でコマンドを実行しようとしています。';
  }

  @override
  String securityAgentCommandRuleLabel(String rule) {
    return 'フラグ: $rule';
  }

  @override
  String get securityAgentAllowOnceAction => '今回のみ許可';

  @override
  String get securityAgentAllowSessionAction => 'セッション中許可';

  @override
  String get hostEditTitle => 'ホストを編集';

  @override
  String get hostAddTitle => 'ホストを追加';

  @override
  String get hostSectionConnection => '接続';

  @override
  String get hostSectionAuthentication => '認証';

  @override
  String get hostSectionStartup => '起動';

  @override
  String get hostRemoteSessionTitle => 'リモートセッション';

  @override
  String get hostSectionRouting => 'ルーティング';

  @override
  String get hostSectionPortForwarding => 'ポート転送';

  @override
  String get hostDisplayNameLabel => '表示名';

  @override
  String get hostDisplayNameOptionalLabel => '表示名（任意）';

  @override
  String get hostDisplayNameHostnameHint => 'ホスト名と同じ';

  @override
  String get hostDisplayNameHostnameHelper => '空のままにするとホスト名が使われます。';

  @override
  String get hostHostnameLabel => 'ホスト名';

  @override
  String get hostPortLabel => 'ポート';

  @override
  String get hostUsernameLabel => 'ユーザー名';

  @override
  String get hostWriteBackToSshConfigTitle => 'SSH config に書き込む';

  @override
  String get hostWriteBackToSshConfigNoPermissionTooltip =>
      '~/.ssh に書き込めません。フォルダーの権限を確認してください';

  @override
  String get hostStartupCommandsLabel => '起動コマンド';

  @override
  String get hostRemoteSessionEnableTitle => 'tmux/screen に接続';

  @override
  String get hostRemoteSessionManagerAuto => '自動';

  @override
  String get hostRemoteSessionManagerTmux => 'tmux';

  @override
  String get hostRemoteSessionManagerScreen => 'screen';

  @override
  String get hostRemoteSessionNameLabel => 'セッション名';

  @override
  String get hostRemoteSessionCreateIfMissing => '未作成なら作成';

  @override
  String get hostRemoteSessionFallbackToShell => '利用不可なら shell';

  @override
  String get hostTagsLabel => 'タグ';

  @override
  String get hostGroupLabel => 'グループ';

  @override
  String get hostGroupNone => 'グループなし';

  @override
  String get hostGroupNew => '新しいグループ…';

  @override
  String get hostGroupAddToMenu => 'グループに追加…';

  @override
  String get hostGroupNewHint => 'グループ名';

  @override
  String get hostGroupCreateTitle => '新しいグループ';

  @override
  String get hostGroupNameRequired => '有効なグループ名を入力してください。';

  @override
  String get hostGroupNameExists => '同じ名前のグループが既に存在します。';

  @override
  String get hostGroupSaveFailed => 'グループを作成できませんでした。';

  @override
  String get hostGroupLoadFailed => 'グループを読み込めませんでした。';

  @override
  String get hostGroupMoveFailed => 'ホストをグループに移動できませんでした。';

  @override
  String get hostsUngroupedGroup => '未分類';

  @override
  String get hostStartFolderLabel => '開始フォルダ';

  @override
  String get hostPrivateKeyLabel => '秘密鍵';

  @override
  String get hostImportPrivateKeyTooltip => '秘密鍵をインポート';

  @override
  String get credentialImportPrivateKeyAction => 'ファイルからインポート';

  @override
  String get credentialPrivateKeyFileHint =>
      '秘密鍵をクリップボードに残さないよう、ファイルを選択してください。';

  @override
  String get credentialPrivateKeyLoaded => '秘密鍵を読み込みました';

  @override
  String get credentialPastePrivateKeyAction => '手入力または貼り付け';

  @override
  String get credentialHidePrivateKeyInputAction => '秘密鍵の入力欄を閉じる';

  @override
  String get credentialPrivateKeyImportFailed =>
      '秘密鍵ファイルを読み込めませんでした。空でない UTF-8 テキストファイルを選択してください。';

  @override
  String get hostKeyPassphraseLabel => '鍵のパスフレーズ';

  @override
  String get hostAdvancedConnectionTitle => '接続オプション';

  @override
  String get hostPortForwardingLocalHint => 'SSH セッションの開始時にこれらのローカル転送を開始します。';

  @override
  String get hostPortForwardingRemoteHint => 'SSH セッションの開始時にこれらのリモート転送を開始します。';

  @override
  String get hostPortForwardingDynamicHint =>
      'SSH セッションの開始時にこれらの SOCKS プロキシを開始します。';

  @override
  String get hostTimeoutLabel => 'タイムアウト（秒）';

  @override
  String get hostKeepaliveLabel => 'キープアライブ（秒）';

  @override
  String get hostAutoReconnectLabel => '自動再接続';

  @override
  String get hostBackoffLabel => 'バックオフ（秒）';

  @override
  String get hostAuthPasswordSegment => 'パスワード';

  @override
  String get hostAuthKeySegment => '鍵';

  @override
  String get hostAuthAgentSegment => 'エージェント';

  @override
  String get hostAuthSavedSegment => '保存済み';

  @override
  String get hostPasswordLabel => 'パスワード';

  @override
  String get hostShowPasswordTooltip => 'パスワードを表示';

  @override
  String get hostHidePasswordTooltip => 'パスワードを非表示';

  @override
  String get hostSshAgentNote =>
      '秘密鍵は SSH Agent に保持されます。システムの Agent、または互換 Agent の接続先を指定できます。';

  @override
  String get agentProviderOptionsTooltip => 'SSH Agent の設定';

  @override
  String get agentProviderLabel => 'SSH Agent';

  @override
  String get agentChooseProviderHint => '利用可能なローカル SSH Agent を検索して選択';

  @override
  String get agentManualEndpointAction => 'カスタム接続先を使用';

  @override
  String get agentHideEndpointAction => 'カスタム接続先を閉じる';

  @override
  String get agentRefreshProvidersAction => '再検索';

  @override
  String get agentFindEndpointAction => 'SSH Agent を自動検索';

  @override
  String get agentChooseEndpointTitle => 'SSH Agent を選択';

  @override
  String get agentSystemTitle => 'システム Agent';

  @override
  String get agentLocalTitle => 'ローカル Agent';

  @override
  String get agentDiscoveryEmptyMessage =>
      'SSH Agent が見つかりません。互換 Agent を起動するか、接続先を手入力してください。';

  @override
  String agentDiscoveredKeysCount(int count) {
    return '鍵 $count 個';
  }

  @override
  String get sshAuthAgentAmbiguousMessage =>
      '複数の SSH Agent が利用可能です。資格情報の設定で鍵または Agent 接続先を選択してください。';

  @override
  String get agentAuthenticationKeyLabel => '認証に使う鍵';

  @override
  String get agentAllKeysTitle => '利用可能なすべての鍵';

  @override
  String get agentAllKeysDescription => '接続時に Agent が提供する鍵を使用します。';

  @override
  String get agentSearchKeysHint => '名前またはフィンガープリントを検索';

  @override
  String get agentNoMatchingKeysMessage => '一致する鍵がありません。';

  @override
  String get agentChooseKeyAction => '鍵を選択';

  @override
  String get agentChangeKeyAction => '鍵を変更';

  @override
  String get agentKeyOptionsTooltip => 'その他の鍵の操作';

  @override
  String get agentEnterPublicKeyAction => '公開鍵を手入力';

  @override
  String get agentHidePublicKeyInputAction => '公開鍵の入力欄を閉じる';

  @override
  String get agentSelectKeyAction => 'Agent から鍵を選択';

  @override
  String get agentPublicKeySelected => '公開鍵を選択済み';

  @override
  String get agentUseAllKeysAction => 'Agent のすべての鍵を使用';

  @override
  String get agentSocketLabel => 'Agent 接続先（任意）';

  @override
  String get agentSocketHint => 'Unix ソケットパスまたはローカル OpenSSH 名前付きパイプ';

  @override
  String get agentPublicKeyLabel => '公開鍵（任意）';

  @override
  String get agentPublicKeyHint => '公開鍵を選択すると、Agent 内の一致する鍵のみを使用します。';

  @override
  String get agentImportPublicKeyAction => '公開鍵ファイルを選択';

  @override
  String get agentPublicKeyImportFailed => 'このファイルから公開鍵を読み込めませんでした。';

  @override
  String get agentHardwareKeyNote =>
      'ハードウェア鍵を互換 SSH Agent に読み込んでください（OpenSSH FIDO2 またはスマートカード / PKCS#11）。デバイスへのアクセス、タッチ、PIN 認証は Agent が処理します。';

  @override
  String get hostNoSavedCredentials => '保存済みの認証情報はまだありません。';

  @override
  String get hostCredentialsHeading => '認証情報';

  @override
  String get hostEditCredentialTooltip => '認証情報を編集';

  @override
  String get hostOtherCredentialsTitle => '他の認証情報';

  @override
  String get hostCredentialSearchHint => '名前、ユーザー名、種類で検索';

  @override
  String get hostCredentialMatchesSelected => '一致する認証情報はすべて選択済みです';

  @override
  String get hostCredentialOptionalNote => '認証情報なしでホストを保存し、後で追加できます。';

  @override
  String get hostJumpHostsHeading => '踏み台ホスト';

  @override
  String get hostDirectConnection => '直接接続';

  @override
  String get hostAddJumpHost => '踏み台ホストを追加';

  @override
  String get hostMoveJumpUp => '上へ移動';

  @override
  String get hostMoveJumpDown => '下へ移動';

  @override
  String get hostPortNumberError => 'ポートは数字で入力してください。';

  @override
  String get hostSaveFailed => 'ホストを保存できませんでした。';

  @override
  String get hostConfigurationLoadFailed => 'ホスト設定を読み込めませんでした。';

  @override
  String get hostConnectionSettingsWholeNumbers => '接続設定は整数で入力してください。';

  @override
  String get identityKindPassword => 'パスワード';

  @override
  String get identityKindPrivateKey => '秘密鍵';

  @override
  String get identityKindKeyboard => 'キーボード';

  @override
  String get identityKindCertificate => '証明書';

  @override
  String get identityKindSshAgent => 'SSH Agent';

  @override
  String get identityKindHardwareKey => 'ハードウェアキー';

  @override
  String identityUserLabel(String username) {
    return 'ユーザー $username';
  }

  @override
  String identityPrincipalLabel(String principal) {
    return 'プリンシパル $principal';
  }

  @override
  String get snippetInsertTooltip => 'アクティブな端末に挿入';

  @override
  String get snippetRunTooltip => 'アクティブな端末で実行';

  @override
  String get snippetEditTooltip => 'スニペットを編集';

  @override
  String get snippetDeleteTooltip => 'スニペットを削除';

  @override
  String get snippetDialogEditTitle => 'スニペットを編集';

  @override
  String get snippetDialogAddTitle => 'スニペットを追加';

  @override
  String get snippetNameLabel => '名前';

  @override
  String get snippetNamePlaceholder => '例：nginx の再起動';

  @override
  String get snippetCommandLabel => 'コマンド';

  @override
  String get snippetCommandPlaceholder => '例：sudo systemctl restart nginx';

  @override
  String get snippetTagsLabel => 'タグ';

  @override
  String get snippetConfirmBeforeRun => '実行前に確認';

  @override
  String get snippetCollapseEditorTooltip => 'スニペット情報を表示';

  @override
  String get snippetEditorKeysHint =>
      'Tab と Shift+Tab でインデントを調整し、Esc で次の項目に移動します';

  @override
  String snippetCursorPosition(int line, int column) {
    return '$line 行、$column 列';
  }

  @override
  String get snippetDiscardTitle => '変更を破棄しますか？';

  @override
  String get snippetDiscardBody => 'このスニペットの変更は保存されていません。';

  @override
  String get snippetDiscardAction => '変更を破棄';

  @override
  String get snippetExpandEditorTooltip => 'エディターを拡大';

  @override
  String get snippetAddTagsHint => 'タグを追加';

  @override
  String get snippetAddTagHint => 'タグを追加';

  @override
  String get snippetRemoveTagTooltip => 'タグを削除';

  @override
  String get snippetRunTitle => 'スニペットを実行しますか？';

  @override
  String get snippetDeleteTitle => 'スニペットを削除しますか？';

  @override
  String get snippetSaveFailed => 'スニペットを保存できませんでした。';

  @override
  String get snippetErrorNameRequired => 'スニペット名を入力してください。';

  @override
  String get snippetErrorCommandRequired => '保存するコマンドを入力してください。';

  @override
  String get snippetErrorNotFound => 'このスニペットはもう存在しません。';

  @override
  String get snippetSentSnack => 'スニペットを端末に送信しました。';

  @override
  String get snippetInsertedSnack => 'スニペットを端末に挿入しました。';

  @override
  String get snippetNoTerminalSnack => '接続済みの端末タブを先に開いてください。';

  @override
  String get snippetDeletedSnack => 'スニペットを削除しました。';

  @override
  String get snippetDeleteFailedSnack => 'スニペットを削除できませんでした。';

  @override
  String get syncDevicesDialogTitle => '同期デバイス';

  @override
  String syncDeviceRemoveTitle(String name) {
    return '$name を削除しますか？';
  }

  @override
  String get syncDeviceRemoveBody => 'このボールトから暗号化同期デバイス記録を削除します。';

  @override
  String get syncDeviceRemovedSnack => '同期デバイスを削除しました。';

  @override
  String get syncDeviceRemoveFailedSnack => '同期デバイスを削除できませんでした。';

  @override
  String get syncDeviceResetTitle => '同期デバイスをリセットしますか？';

  @override
  String get syncDeviceResetBody =>
      '現在のデバイス登録を暗号化同期から削除し、新しいローカルデバイス ID を作成します。他のデバイスには古いデバイスが削除済みとして表示されます。';

  @override
  String get syncDeviceResetSnack => '同期デバイスをリセットしました。次回の同期で新しい登録が作成されます。';

  @override
  String get syncDeviceResetFailedSnack => '同期デバイスをリセットできませんでした。';

  @override
  String get syncDevicesEmptyTitle => '同期デバイスはまだありません';

  @override
  String get syncDevicesEmptyBody => '最初の暗号化同期が成功すると、このデバイスがここに登録されます。';

  @override
  String get syncDeviceRemoveTooltip => 'デバイスを削除';

  @override
  String get syncDevicesWillRegister => 'このデバイスは最初の同期時に登録されます。';

  @override
  String syncDeviceSingleSubtitle(String name) {
    return '$name は暗号化同期用に登録されています。';
  }

  @override
  String syncDevicesRegisteredSubtitle(num count) {
    return '$count 台のデバイスが登録済みです。';
  }

  @override
  String syncDevicesMultipleSubtitle(num count, String name) {
    return '$count 台のデバイスが登録済みです。最後の書き込み: $name。';
  }

  @override
  String syncDeviceThisDevice(String name) {
    return '$name（このデバイス）';
  }

  @override
  String syncDeviceSubtitle(String platform, String time) {
    return '$platform / 最終確認 $time';
  }

  @override
  String get webDavSyncTitle => 'WebDAV 同期';

  @override
  String get webDavEndpointLabel => 'エンドポイント';

  @override
  String get webDavEndpointHint => 'https://example.com/webdav';

  @override
  String get webDavUsernameLabel => 'ユーザー名';

  @override
  String get webDavPasswordLabel => 'パスワード';

  @override
  String get webDavPasswordKeepLabel => 'パスワード（空欄なら保持）';

  @override
  String get webDavBasePathLabel => 'ベースパス';

  @override
  String get webDavEnableTitle => 'WebDAV 同期を有効にする';

  @override
  String get webDavAllowHttpTitle => 'HTTP エンドポイントを許可';

  @override
  String get webDavEnableMobileLabel => '同期を有効化';

  @override
  String get webDavAllowHttpMobileLabel => 'HTTP を許可';

  @override
  String get webDavUseHttpTitle => 'HTTP WebDAV を使用しますか？';

  @override
  String get webDavUseHttpBody =>
      'HTTP 同期では転送中にメタデータと認証情報が露出する可能性があります。信頼できるローカルテストサーバーでのみ使用してください。';

  @override
  String get webDavAllowHttpAction => 'HTTP を許可';

  @override
  String get webDavSavedSnack => 'WebDAV 同期設定を保存しました。';

  @override
  String get webDavRemoveTitle => 'WebDAV 同期を削除しますか？';

  @override
  String get webDavRemoveBody => 'ローカルの WebDAV 設定と保存済みパスワードを削除します。';

  @override
  String get webDavRemovedSnack => 'WebDAV 同期設定を削除しました。';

  @override
  String get webDavRemoteVaultMismatchTitle => 'リモートに別の Serlink ボールトがあります';

  @override
  String get webDavRemoteVaultMismatchBody =>
      'この WebDAV には別の Serlink ボールトの同期データが保存されています。このデバイスのボールトでリモートデータを置き換えるか、リモートのボールトでこのデバイスを復元できます。';

  @override
  String get webDavReplaceRemoteAction => 'ローカルを保持してリモートを置換';

  @override
  String get webDavRestoreFromRemoteAction => 'リモートのボールトでこのデバイスを復元';

  @override
  String get webDavReplaceRemoteConfirmTitle => 'リモートのボールトを置き換えますか？';

  @override
  String get webDavReplaceRemoteConfirmBody =>
      'リモートの Serlink 同期データがこのデバイスのボールトで上書きされます。この操作は取り消せません。';

  @override
  String get webDavRestoreFromRemoteConfirmTitle => 'リモートのボールトでこのデバイスを復元しますか？';

  @override
  String get webDavRestoreFromRemoteConfirmBody =>
      'このデバイスの現在のボールトデータはリモートのボールトに置き換えられ、デバイスはロックされます。リモートボールトのパスフレーズで解除してください。先にローカルバックアップを作成します。';

  @override
  String get credentialsDialogTitle => '認証情報';

  @override
  String get credentialsEmptyTitle => '保存済み認証情報はありません';

  @override
  String get credentialsEmptyBody => 'インポートしたパスワード、秘密鍵、証明書、ID メタデータがここに表示されます。';

  @override
  String get credentialsEditTooltip => '認証情報を編集';

  @override
  String get credentialsDeleteTooltip => '認証情報を削除';

  @override
  String get credentialUpdatedSnack => '認証情報を更新しました。';

  @override
  String get credentialDeleteTitle => '認証情報を削除しますか？';

  @override
  String get credentialDeleteBody => '認証情報と暗号化された秘密データを削除します。';

  @override
  String credentialDeleteLinkedBody(String hosts) {
    return 'この認証情報はまだ $hosts に関連付けられています。これらのホストの関連付けを削除してから削除してください。';
  }

  @override
  String get credentialDeletedSnack => '認証情報を削除しました。';

  @override
  String get credentialDeleteFailedSnack => '認証情報を削除できませんでした。';

  @override
  String get credentialAddedSnack => '認証情報を追加しました。';

  @override
  String get credentialGenerateKeyAction => '鍵ペアを生成';

  @override
  String get credentialGeneratedPublicKeyLabel => '公開鍵';

  @override
  String get credentialGeneratedPublicKeyNote =>
      'この公開鍵をサーバーの authorized_keys に追加してください。秘密鍵はボールトに暗号化して保存されます。';

  @override
  String get credentialCopyPublicKeyTooltip => '公開鍵をコピー';

  @override
  String get credentialPublicKeyCopiedSnack => '公開鍵をコピーしました。';

  @override
  String get credentialKeyGenerationFailed => '鍵の生成に失敗しました。';

  @override
  String get knownHostsDialogTitle => '既知のホスト';

  @override
  String get knownHostsEmptyTitle => '信頼済み指紋はありません';

  @override
  String get knownHostsEmptyBody => '接続確認で承認したホスト指紋がここに表示されます。';

  @override
  String get knownHostDeleteTooltip => '既知のホストを削除';

  @override
  String get knownHostDeleteTitle => '既知のホストを削除しますか？';

  @override
  String knownHostDeleteBody(String host) {
    return '$host に保存された指紋を削除します。次回接続時に再度確認が必要になります。';
  }

  @override
  String get knownHostDeletedSnack => '既知のホストを削除しました。';

  @override
  String get knownHostDeleteFailedSnack => '既知のホストを削除できませんでした。';

  @override
  String get startAction => '開始';

  @override
  String get stopAction => '停止';

  @override
  String get uploadAction => 'アップロード';

  @override
  String get downloadAction => 'ダウンロード';

  @override
  String get moveAction => '移動';

  @override
  String get replaceAction => '置換';

  @override
  String get mergeAction => 'マージ';

  @override
  String get copiedAction => 'コピー済み';

  @override
  String get clearAllAction => 'すべて解除';

  @override
  String get selectAllAction => 'すべて選択';

  @override
  String get restartAction => '再起動';

  @override
  String get reconnectAction => '再接続';

  @override
  String get windowCloseActiveTerminalsTitle => 'アクティブな端末を閉じますか？';

  @override
  String windowCloseActiveTerminalsBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 個の端末ペインがまだ実行中です。このウィンドウを閉じると切断されます。',
      one: '1 つの端末ペインがまだ実行中です。このウィンドウを閉じると切断されます。',
    );
    return '$_temp0';
  }

  @override
  String get windowCloseWindowAction => 'ウィンドウを閉じる';

  @override
  String get windowCloseLabel => 'ウィンドウを閉じる';

  @override
  String get windowMinimizeLabel => 'ウィンドウを最小化';

  @override
  String get windowZoomLabel => 'ウィンドウを拡大縮小';

  @override
  String get hostEditMenu => 'ホストを編集';

  @override
  String get hostDuplicateMenu => 'セッションを複製';

  @override
  String get hostDuplicateTitle => 'セッションを複製';

  @override
  String get hostDeleteMenu => 'ホストを削除';

  @override
  String get hostTerminalAction => '端末';

  @override
  String get hostSftpAction => 'SFTP';

  @override
  String get hostTrustTrusted => '信頼済み';

  @override
  String get hostTrustVerify => '確認';

  @override
  String get hostTrustChanged => '変更あり';

  @override
  String get tabsCloseTooltip => 'タブを閉じる';

  @override
  String get tabsNewConnectionTooltip => '新しい接続';

  @override
  String get terminalToolbarMoreActionsTooltip => 'その他の端末操作';

  @override
  String get localShellInactive => 'ローカルシェルは実行されていません。';

  @override
  String get connectionInactive => '接続はアクティブではありません。';

  @override
  String get sessionDisconnectedMessage => '接続が中断されました。再接続すると新しいセッションが開始されます。';

  @override
  String get connectionFailedMessage => '接続に失敗しました。';

  @override
  String get connectionProfileVaultLockedMessage =>
      '新しい接続を開始する前にボールトを解除してください。';

  @override
  String get connectionProfileNotFoundMessage => '接続プロファイルが見つかりません。';

  @override
  String get connectionProfileHostNotFoundMessage => 'ホストが見つかりません。';

  @override
  String get connectionProfileIdentityNotFoundMessage => '認証情報が見つかりません。';

  @override
  String get connectionProfileNoAuthMethodsMessage => 'このホストには認証情報が設定されていません。';

  @override
  String get connectionProfileJumpChainTooDeepMessage => '踏み台ホストのチェーンが長すぎます。';

  @override
  String get connectionProfileJumpCycleMessage => '踏み台ホストのチェーンに循環があります。';

  @override
  String get connectionProfileSshAgentUnsupportedMessage =>
      'このプラットフォームでは SSH agent 認証を利用できません。';

  @override
  String get connectionProfileHardwareKeyUnsupportedMessage =>
      'このプラットフォームではハードウェアキー認証を利用できません。';

  @override
  String get connectionProfileIdentitySecretMissingMessage =>
      '認証情報がシークレット記録を参照していません。';

  @override
  String get connectionProfileSecretNotFoundMessage => 'シークレット記録が見つかりません。';

  @override
  String get connectionProfilePasswordMissingMessage => '認証情報にパスワードが含まれていません。';

  @override
  String get connectionProfilePrivateKeyMissingMessage => '認証情報に秘密鍵が含まれていません。';

  @override
  String get connectionProfileCertificateMissingMessage =>
      '認証情報に OpenSSH 証明書が含まれていません。';

  @override
  String get sshAuthAgentUnavailableMessage => 'SSH agent を利用できません。';

  @override
  String get sshAuthHardwareKeyUnsupportedMessage =>
      'ハードウェアセキュリティキー認証にはプラットフォームの対応が必要です。';

  @override
  String get sshAuthAgentEmptyMessage => 'SSH agent に読み込まれた認証情報がありません。';

  @override
  String get sshAuthEmptyMessage => '接続プロファイルに対応している認証方式がありません。';

  @override
  String get sshAuthCertificateInvalidMessage => 'OpenSSH 証明書の内容が無効です。';

  @override
  String get sshAgentSignRejectedMessage =>
      'SSH Agent が署名リクエストを拒否しました。パスワードマネージャーまたは SSH Agent で承認してから再試行してください。';

  @override
  String get sshAgentSignTimedOutMessage =>
      '承認前に SSH Agent が署名リクエストを閉じました。パスワードマネージャーまたは SSH Agent のロックを解除し、承認してからに再試行してください。';

  @override
  String get sshAgentSignCancelledMessage => 'SSH Agent の署名がキャンセルされました。';

  @override
  String get sshAuthenticationFailedMessage => 'SSH 認証に失敗しました。';

  @override
  String get sshHostKeyRejectedMessage => 'SSH ホスト鍵の検証に失敗しました。';

  @override
  String get sshConnectionTimeoutMessage => '接続がタイムアウトしました。';

  @override
  String get sshAgentApprovalNoticeTitle => 'SSH 鍵の承認が必要です';

  @override
  String sshAgentApprovalNoticeBody(String host) {
    return '$host に接続するため、パスワードマネージャーまたは SSH Agent で署名リクエストを承認してください。';
  }

  @override
  String get localTerminalExitedMessage => 'ローカルシェルが終了しました。再起動すると新しいシェルを開きます。';

  @override
  String get localTerminalFailedMessage => 'ローカル端末に失敗しました。';

  @override
  String get localTerminalShellMissingMessage => 'ローカルシェル実行ファイルが見つかりません。';

  @override
  String get localTerminalStartFailedMessage => 'ローカル端末を開始できませんでした。';

  @override
  String get localShellTitle => 'ローカルシェル';

  @override
  String get terminalSearchTooltip => '端末を検索';

  @override
  String get terminalOpenSftpTooltip => 'SFTP タブを開く';

  @override
  String get terminalSplitRightTooltip => '右に分割';

  @override
  String get terminalSplitDownTooltip => '下に分割';

  @override
  String get terminalClosePaneTooltip => 'ペインを閉じる';

  @override
  String terminalPaneSessionLabel(int index) {
    return 'セッション $index';
  }

  @override
  String get terminalSettingsTitle => '端末設定';

  @override
  String get terminalForwardingUpdating => 'ポート転送を更新中';

  @override
  String get terminalForwardingManage => 'ポート転送を管理';

  @override
  String terminalForwardingManageActive(num count) {
    return 'ポート転送を管理（$count 件アクティブ）';
  }

  @override
  String get terminalNoSearchResults => '結果なし';

  @override
  String get terminalPreviousMatchTooltip => '前の一致';

  @override
  String get terminalNextMatchTooltip => '次の一致';

  @override
  String get terminalCloseSearchTooltip => '検索を閉じる';

  @override
  String get terminalAppearanceSection => '外観';

  @override
  String get terminalDarkThemeLabel => 'ダークモードのテーマ';

  @override
  String get terminalLightThemeLabel => 'ライトモードのテーマ';

  @override
  String get terminalLayoutSection => 'レイアウト';

  @override
  String get terminalFontSizeLabel => 'フォントサイズ';

  @override
  String get terminalLineHeightLabel => '行の高さ';

  @override
  String get terminalScrollbackLabel => 'スクロールバック';

  @override
  String get terminalSaveForHostAction => 'ホスト用に保存';

  @override
  String get terminalUseGlobalAction => 'グローバルを使用';

  @override
  String get terminalFontLabel => 'フォント';

  @override
  String get terminalBundledFont => '内蔵';

  @override
  String get terminalSearchFontsHint => 'フォントを検索';

  @override
  String get terminalSelectFontHint => 'フォントを選択';

  @override
  String get terminalCustomFamilyLabel => 'カスタムファミリー';

  @override
  String get terminalCustomFamilyHelper =>
      'インストール済みフォントファミリーを入力して適用します。通常フォントの Nerd Font アイコンは内蔵フォントで表示します。';

  @override
  String get terminalCustomFamilyHint => '例: JetBrains Mono';

  @override
  String get terminalApplyCustomFontTooltip => 'カスタムフォントを適用';

  @override
  String get terminalScanningFonts => 'フォントをスキャン中';

  @override
  String get terminalNerdFontReady => 'Nerd Font 利用可';

  @override
  String get terminalNoNerdFont => 'Nerd Font なし';

  @override
  String get terminalLifecycleRunning => '実行中';

  @override
  String get terminalLifecycleStarting => '起動中';

  @override
  String get terminalLifecycleExited => '終了';

  @override
  String get terminalCopyRequestTitle => 'このターミナルから送られたテキストをコピーしますか？';

  @override
  String get terminalCopyFailed => 'ターミナルのテキストをコピーできませんでした。';

  @override
  String get terminalPasteFailed => 'ターミナルにペーストできませんでした。';

  @override
  String get terminalLifecycleFailed => '失敗';

  @override
  String get terminalLifecycleStopping => '停止中';

  @override
  String get terminalLifecycleConnected => '接続済み';

  @override
  String get terminalLifecycleConnecting => '接続中';

  @override
  String get terminalLifecycleReconnecting => '再接続中';

  @override
  String get terminalLifecycleDisconnected => '切断済み';

  @override
  String get terminalLifecyclePreparing => '準備中';

  @override
  String get terminalLifecycleVerifying => '確認中';

  @override
  String get terminalLifecycleAuthenticating => '認証中';

  @override
  String get terminalLifecycleDisconnecting => '切断中';

  @override
  String get terminalLifecycleIdle => '待機中';

  @override
  String get forwardingDialogTitle => 'ポート転送';

  @override
  String get forwardingLocalTitle => 'ローカル';

  @override
  String get forwardingLocalSubtitle => 'リモートサービスをこのデバイスに公開します。';

  @override
  String get forwardingRemoteTitle => 'リモート';

  @override
  String get forwardingRemoteSubtitle => 'ローカルサービスをリモートホストに公開します。';

  @override
  String get forwardingSocksTitle => 'SOCKS プロキシ';

  @override
  String get forwardingSocksSubtitle => 'この SSH セッション用のローカル動的プロキシを開始します。';

  @override
  String get forwardingLocalPortLabel => 'ローカルポート';

  @override
  String get forwardingRemoteHostLabel => 'リモートホスト';

  @override
  String get forwardingRemotePortLabel => 'リモートポート';

  @override
  String get forwardingBindHostLabel => 'バインドホスト';

  @override
  String get forwardingBindPortLabel => 'バインドポート';

  @override
  String get forwardingLocalHostLabel => 'ローカルホスト';

  @override
  String get forwardingLocalValidationError =>
      'ポートは 1-65535 の範囲で、リモートホストが必要です。';

  @override
  String get forwardingRemoteValidationError =>
      'バインドホスト、ローカルホスト、ポートを正しく入力してください。';

  @override
  String get forwardingDynamicValidationError => 'バインドホストとポートを正しく入力してください。';

  @override
  String get forwardingLocalStartedSnack => 'ローカルポート転送を開始しました。';

  @override
  String get forwardingLocalStartFailedSnack => 'ローカルポート転送を開始できませんでした。';

  @override
  String get forwardingLocalStoppedSnack => 'ローカルポート転送を停止しました。';

  @override
  String get forwardingLocalStopFailedSnack => 'ローカルポート転送を停止できませんでした。';

  @override
  String get forwardingRemoteStartedSnack => 'リモートポート転送を開始しました。';

  @override
  String get forwardingRemoteStartFailedSnack => 'リモートポート転送を開始できませんでした。';

  @override
  String get forwardingRemoteStoppedSnack => 'リモートポート転送を停止しました。';

  @override
  String get forwardingRemoteStopFailedSnack => 'リモートポート転送を停止できませんでした。';

  @override
  String get forwardingSocksStartedSnack => 'SOCKS プロキシを開始しました。';

  @override
  String get forwardingSocksStartFailedSnack => 'SOCKS プロキシを開始できませんでした。';

  @override
  String get forwardingSocksStoppedSnack => 'SOCKS プロキシを停止しました。';

  @override
  String get forwardingSocksStopFailedSnack => 'SOCKS プロキシを停止できませんでした。';

  @override
  String get vaultCreateTitle => 'ボールトを作成';

  @override
  String get vaultUnlockTitle => 'ボールトを解除';

  @override
  String get vaultCreateSubtitle => '強力なパスフレーズでホストと鍵を保護します。';

  @override
  String get vaultUnlockSubtitle => 'ワークスペースを復号するにはパスフレーズを入力してください。';

  @override
  String get vaultNewPassphraseLabel => '新しいパスフレーズ';

  @override
  String get vaultPassphraseLabel => 'パスフレーズ';

  @override
  String get vaultCreateAction => 'ボールトを作成';

  @override
  String get vaultCreateICloudVaultExistsTitle => 'iCloud に既存のボールトがあります';

  @override
  String get vaultCreateICloudVaultExistsBody =>
      '既存のボールトをそのパスフレーズで解除して復元するか、新しいボールトを作成できます。新しく作成すると iCloud に保存されている同期データが置き換えられます。';

  @override
  String get vaultCreateRestoreICloudVaultAction => 'iCloud ボールトを復元';

  @override
  String get vaultCreateNewAnywayAction => 'それでも新しいボールトを作成';

  @override
  String get vaultCreateReplaceICloudConfirmTitle => 'iCloud の同期データを置き換えますか？';

  @override
  String get vaultCreateReplaceICloudConfirmBody =>
      '新しいボールトは iCloud に保存されている既存の Serlink 同期データを置き換えます。この操作は取り消せません。';

  @override
  String get vaultUnlockAction => '解除';

  @override
  String get vaultUnlockWithDeviceAction => '生体認証を使用';

  @override
  String get vaultUseRecoveryCodeAction => '復旧コードを使用';

  @override
  String get vaultPassphraseRequired => '続行するにはボールトのパスフレーズを入力してください。';

  @override
  String get vaultInvalidPassphraseError => 'パスフレーズではボールトを解除できませんでした。';

  @override
  String get vaultBackupMissingVaultError =>
      'バックアップをエクスポートする前にボールトを作成または解除してください。';

  @override
  String vaultOperationFailedError(String detail) {
    return 'ボールト操作に失敗しました: $detail';
  }

  @override
  String vaultRecoveryFailedError(String detail) {
    return 'ボールトの復旧に失敗しました: $detail';
  }

  @override
  String get vaultDatabaseUnreadableError =>
      'ローカルの Serlink データベースを読み取れないか、復元できません。';

  @override
  String get appProfileLockedError => 'この Serlink プロファイルは別のウィンドウで開かれています。';

  @override
  String get vaultInvalidRecoveryKeyError => '復旧キーではボールトを解除できませんでした。';

  @override
  String get vaultInvalidRecoveryKeyFormatError => 'この復旧キー形式はサポートされていません。';

  @override
  String get vaultLocalUnlockNotEnabledError => 'このデバイスでは生体認証解除が有効ではありません。';

  @override
  String get vaultLocalUnlockFailedError =>
      '生体認証解除に失敗しました。ボールトのパスフレーズを使用してください。';

  @override
  String get vaultLocalUnlockUnavailableError => 'このデバイスでは生体認証を利用できません。';

  @override
  String get vaultEmptyPassphraseError => 'ボールトのパスフレーズは空にできません。';

  @override
  String get vaultRecoveryKeyTitle => '復旧キー';

  @override
  String get vaultRecoveryKeySaveInstruction => '続行する前にこのキーを保存してください。';

  @override
  String get vaultRecoveryKeyWarningTitle => '今すぐこのキーを保存してください';

  @override
  String get vaultRecoveryKeyWarningBody =>
      'このキーは一度だけ表示されます。失うと Serlink では復元できません。';

  @override
  String get vaultCopyRecoveryKeyAction => '復旧キーをコピー';

  @override
  String get vaultRecoveryKeySavedAction => '保存しました';

  @override
  String get vaultRecoveryTitle => 'ボールト復旧';

  @override
  String get vaultRecoveryBody => 'ボールト復旧ツールを使用できます。';

  @override
  String get vaultRecoveryLocalDataTitle => 'ローカルのボールトデータが破損しています';

  @override
  String get vaultRecoveryLocalDataBody =>
      'このデバイスに保存されたボールトデータを読み取れません。通常は自動バックアップまたはバックアップファイルから復旧できます。';

  @override
  String get vaultRecoveryCloudSyncTitle => 'クラウド同期データの修復が必要です';

  @override
  String get vaultRecoveryCloudSyncBody =>
      'このデバイスのボールトデータに影響はありません。「設定 → 同期」でクラウド同期データを修復してください。';

  @override
  String get vaultRecoveryRecordsDamagedTitle => '一部のボールトレコードが破損しています';

  @override
  String vaultRecoveryRecordsDamagedBody(num count) {
    return '$count 件の暗号化レコードを読み取れませんでした。隔離すると、ボールトの残りのデータを引き続き使用できます。';
  }

  @override
  String get vaultRecoveryImportBackupAction => 'バックアップファイルをインポート';

  @override
  String get vaultRecoveryViewDetailsAction => '詳細を表示';

  @override
  String get vaultRecoveryHideDetailsAction => '詳細を隠す';

  @override
  String get vaultRestoreLatestBackupAction => '自動バックアップから復元';

  @override
  String get vaultQuarantineRecordsAction => '破損レコードを隔離';

  @override
  String get vaultCorruptRecordsQuarantinedSnack => '破損レコードを隔離しました。';

  @override
  String get vaultResetTitle => 'ボールトをリセット';

  @override
  String get vaultRecoveryCodeTitle => '復旧コード';

  @override
  String get vaultResetSubtitle =>
      'パスフレーズまたは復旧コードでこのボールトを解除できない場合のみリセットしてください。';

  @override
  String get vaultRecoveryCodeSubtitle => 'このボールトを解除するには復旧コードを入力してください。';

  @override
  String get vaultRecoveryCodeLabel => '復旧コード';

  @override
  String get vaultRecoveryCodeHelper => '完全な復旧コードを貼り付けてください。';

  @override
  String get vaultResetVaultAction => 'ボールトをリセット';

  @override
  String get vaultResetPermanentlyAction => 'ボールトを完全にリセット';

  @override
  String get vaultRecoveryCodeRequired => '続行するには復旧コードを入力してください。';

  @override
  String vaultResetTypePhraseError(String phrase) {
    return 'リセットを確認するには $phrase と入力してください。';
  }

  @override
  String vaultResetTypePhraseLabel(String phrase) {
    return '$phrase と入力';
  }

  @override
  String get vaultResetPhraseHelper => 'このフレーズは大文字小文字を区別し、リセットに必要です。';

  @override
  String get vaultResetWarningTitle => 'このデバイスでは元に戻せません';

  @override
  String get vaultResetWarningRecords =>
      '暗号化されたホスト、ID、スニペット、転送履歴、同期設定、復旧データが削除されます。';

  @override
  String get vaultResetWarningSyncedDevices =>
      'このボールトが同期されている場合、同じ同期ボールトを使う他のデバイスもリセットされ、消去されます。';

  @override
  String get vaultResetWarningSecrets =>
      'リセットしてもパスフレーズは復元されず、既存のシークレットも表示されません。';

  @override
  String get vaultResetWarningBackup => '続行する前にバックアップまたは新しいボールトが必要です。';

  @override
  String get credentialEditTitle => '認証情報を編集';

  @override
  String get credentialAddTitle => '認証情報を追加';

  @override
  String get hostAddCredentialAction => '認証情報を追加';

  @override
  String get credentialLoadingSecretSemantics => '認証情報のシークレットを読み込み中';

  @override
  String get credentialNameLabel => '認証情報名';

  @override
  String get credentialUsernameHintLabel => 'ユーザー名';

  @override
  String get credentialPasswordLabel => 'パスワード';

  @override
  String get credentialKeyboardResponsesLabel => 'キーボード応答';

  @override
  String get credentialKeyboardResponsesHelper => '1 行に 1 つの応答を入力します。';

  @override
  String get credentialNoSecretMaterial => 'この認証情報には保存済みのシークレットデータがありません。';

  @override
  String get credentialSecretLoadFailed => '認証情報のシークレットを読み込めませんでした。';

  @override
  String get credentialSaveFailed => '認証情報を保存できませんでした。';

  @override
  String get credentialSshPrivateKeyTypeLabel => 'SSH 秘密鍵';

  @override
  String get credentialOpenSshCertificateTypeLabel => 'OpenSSH 証明書';

  @override
  String get credentialCertificateLabel => '証明書';

  @override
  String get credentialImportCertificateTooltip => '証明書をインポート';

  @override
  String get syncConflictReviewDialogTitle => '同期競合を確認';

  @override
  String get syncConflictApplying => '適用中';

  @override
  String get syncConflictApplyMergeAction => 'マージを適用';

  @override
  String get syncConflictLocalLabel => 'ローカル';

  @override
  String get syncConflictRemoteLabel => 'リモート';

  @override
  String get syncConflictUnsupportedBody =>
      'このレコードタイプは現在、レコード全体での解決が必要です。この競合には既存のローカルまたはリモート操作を使用してください。';

  @override
  String syncConflictFieldCount(num count) {
    return '$count 件のフィールドに差異があります';
  }

  @override
  String get sftpParentFolderTooltip => '親フォルダへ移動';

  @override
  String get sftpSearchPlaceholder => 'ファイルを検索';

  @override
  String get sftpHideHiddenFilesTooltip => '隠しファイルを非表示';

  @override
  String get sftpShowHiddenFilesTooltip => '隠しファイルを表示';

  @override
  String get sftpOpenTerminalTooltip => '端末タブを開く';

  @override
  String get sftpUploadFileAction => 'ファイルをアップロード';

  @override
  String get sftpUploadFolderAction => 'フォルダをアップロード';

  @override
  String get sftpNewFolderTooltip => '新しいフォルダ';

  @override
  String get sftpRefreshTooltip => '更新';

  @override
  String get sftpWaitingTitle => 'SFTP';

  @override
  String get sftpWaitingBody => 'SFTP 接続を待機しています。';

  @override
  String get sftpStartFolderTitle => 'SFTP 開始フォルダ';

  @override
  String sftpStartFolderBody(String path) {
    return 'Serlink は $path を一覧表示できませんでした。このアカウントでアクセスできるフォルダを選択してください。';
  }

  @override
  String get sftpErrorTitle => 'SFTP エラー';

  @override
  String get sftpEmptyFolderTitle => '空のフォルダ';

  @override
  String get sftpNoEntriesFilter => '現在のフィルタに一致する項目はありません。';

  @override
  String get sftpHiddenOnly => 'このリモートディレクトリには隠し項目のみがあります。';

  @override
  String get sftpNoVisible => 'このリモートディレクトリには表示可能な項目がありません。';

  @override
  String get sftpDirectoryLabel => 'フォルダ';

  @override
  String get sftpFileLabel => 'ファイル';

  @override
  String get sftpSymlinkLabel => 'シンボリックリンク';

  @override
  String get sftpUnknownLabel => '不明';

  @override
  String get sftpNewFolderTitle => '新しいフォルダ';

  @override
  String get sftpFolderNameLabel => 'フォルダ名';

  @override
  String get sftpFolderCreatedSnack => 'フォルダを作成しました。';

  @override
  String get sftpSelectedFileNoPathSnack => '選択したファイルにローカルパスがありません。';

  @override
  String get sftpUploadQueuedSnack => 'アップロードをキューに追加しました。';

  @override
  String get sftpFolderUploadQueuedSnack => 'フォルダアップロードをキューに追加しました。';

  @override
  String get sftpFolderDownloadQueuedSnack => 'フォルダのダウンロード待ち';

  @override
  String get openExternalAction => 'ほかのアプリで開く';

  @override
  String get sftpPreviewUnavailable => 'プレビューできません';

  @override
  String get sftpExternalOpenBody => 'ファイルをダウンロードして、ほかのアプリで開けます。';

  @override
  String get sftpDownloadAndOpenAction => 'ダウンロードして開く';

  @override
  String get sftpDownloadFailedSnack => 'ダウンロード失敗。再試行してください。';

  @override
  String get sftpDownloadQueuedSnack => 'ダウンロード待ち';

  @override
  String get sftpMergeRemoteFolderTitle => 'リモートフォルダをマージしますか？';

  @override
  String get sftpReplaceRemoteFileTitle => 'リモートファイルを置換しますか？';

  @override
  String sftpRemoteExistsOverwriteBody(String path) {
    return '$path はサーバー上にすでに存在します。一致するファイルは上書きされる可能性があります。';
  }

  @override
  String sftpRemoteExistsBody(String path) {
    return '$path はサーバー上にすでに存在します。';
  }

  @override
  String get sftpMergeLocalFolderTitle => 'ローカルフォルダをマージしますか？';

  @override
  String get sftpReplaceLocalFileTitle => 'ローカルファイルを置換しますか？';

  @override
  String sftpLocalExistsOverwriteBody(String path) {
    return '$path はこのデバイス上にすでに存在します。一致するファイルは上書きされる可能性があります。';
  }

  @override
  String sftpLocalExistsBody(String path) {
    return '$path はこのデバイス上にすでに存在します。';
  }

  @override
  String get sftpNewNameLabel => '新しい名前';

  @override
  String get sftpTargetPathLabel => '移動先パス';

  @override
  String get sftpTargetExistsSnack => '移動先パスはすでに存在します。';

  @override
  String get sftpEntryRenamedSnack => '項目名を変更しました。';

  @override
  String get sftpEntryMovedSnack => '項目を移動しました。';

  @override
  String get sftpChangePermissionsTitle => '権限を変更';

  @override
  String get sftpOctalPermissionsLabel => '権限（8 進数または記号）';

  @override
  String get sftpPermissionsOctalError =>
      '権限は 0644 のような 8 進数、または rw-r--r-- のような記号形式で入力してください。';

  @override
  String get sftpPermissionsUpdatedSnack => '権限を更新しました。';

  @override
  String sftpDeleteEntryTitle(String name) {
    return '$name を削除しますか？';
  }

  @override
  String get sftpDeleteDirectoryBody => 'リモートディレクトリとその内容を削除します。';

  @override
  String get sftpDeleteFileBody => 'リモートファイルを削除します。';

  @override
  String get sftpEntryDeletedSnack => '項目を削除しました。';

  @override
  String get sftpFileSavedSnack => 'ファイルを保存しました。';

  @override
  String get remoteFileDiscardTitle => '変更を破棄しますか？';

  @override
  String get remoteFileDiscardBody =>
      '変更は保存されていません。変更を破棄し、リモートファイルをダウンロードしてほかのアプリで開きますか？';

  @override
  String get remoteFileDiscardAndOpenAction => '破棄して開く';

  @override
  String remoteFilePreviewLimited(String bytes) {
    return 'プレビューは $bytes までです。';
  }

  @override
  String get sftpDefaultDirectoryDialogTitle => 'SFTP 開始フォルダを選択';

  @override
  String sftpDefaultDirectoryFailedMessage(String path, String reason) {
    return '$path を一覧表示できませんでした。$reason';
  }

  @override
  String get sftpStartFolderLabel => '開始フォルダ';

  @override
  String get sftpStartFolderHint => '/home/user';

  @override
  String get sftpAbsolutePathError => '絶対リモートパスを入力してください。';

  @override
  String get transferDeleteMenu => '転送を削除';

  @override
  String transferEtaLeft(String time) {
    return '残り $time';
  }

  @override
  String get transferClearTitle => '転送を消去しますか？';

  @override
  String transferClearBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '履歴から $count 件の転送記録を削除します。',
      one: '履歴から 1 件の転送記録を削除します。',
    );
    return '$_temp0';
  }

  @override
  String transferClearActiveBody(num count, num activeCount) {
    return '履歴から $count 件の転送記録を削除し、$activeCount 件のアクティブな転送をキャンセルします。';
  }

  @override
  String get transferClearedSnack => '転送を消去しました。';

  @override
  String get transferRemoveLocalFailedSnack =>
      '転送は削除しましたが、ローカルファイルは削除できませんでした。';

  @override
  String get transferAndLocalDeletedSnack => '転送とローカルファイルを削除しました。';

  @override
  String get transferDeletedSnack => '転送を削除しました。';

  @override
  String get transferCompletedMissingSnack => '完了した項目はローカルで利用できなくなっています。';

  @override
  String get transferOpenFailedSnack => '完了した項目を開けませんでした。';

  @override
  String get transferDeleteTitle => '転送を削除しますか？';

  @override
  String transferDeleteLocalBody(String kind, String path) {
    return 'ローカルの $kind が $path にまだ存在します。転送のみを削除しますか、それともローカルの $kind も削除しますか？';
  }

  @override
  String get transferRemoveOnlyAction => '転送のみ削除';

  @override
  String transferDeleteLocalTooAction(String kind) {
    return '$kind も削除';
  }

  @override
  String transferMachineFrom(String name) {
    return '$name から';
  }

  @override
  String transferMachineTo(String name) {
    return '$name へ';
  }

  @override
  String get transferRemoteMachineFallback => 'リモートマシン';

  @override
  String get transferFolderKind => 'フォルダ';

  @override
  String get transferLinkKind => 'リンク';

  @override
  String get transferFileKind => 'ファイル';

  @override
  String transferBytesTransferred(String bytes) {
    return '$bytes 転送済み';
  }

  @override
  String get transferStateQueued => '待機中';

  @override
  String get transferStateRunning => '実行中';

  @override
  String get transferStatePaused => '一時停止';

  @override
  String get transferStateCompleted => '完了';

  @override
  String get transferStateFailed => '失敗';

  @override
  String get transferStateCanceled => 'キャンセル済み';

  @override
  String get dataExchangeLockedSubtitle => 'この操作を使うにはボールトを解除してください。';

  @override
  String get dataExchangeTitle => 'インポート / エクスポート';

  @override
  String get dataExchangeSubtitle =>
      'バックアップはいつでも利用できます。ホスト、ID、SSH データにはボールトの解除が必要です。';

  @override
  String get dataExchangeExportSection => 'エクスポート';

  @override
  String get dataExchangeImportSection => 'インポート';

  @override
  String get dataExchangeExportBackupTitle => '暗号化バックアップをエクスポート';

  @override
  String get dataExchangeExportBackupSubtitle => '暗号化されたボールト記録とヘッダー。';

  @override
  String get dataExchangeExportDiagnosticBundleTitle => '診断ログをエクスポート';

  @override
  String get dataExchangeExportDiagnosticBundleSubtitle => '編集済みの実行情報と障害の手掛かり。';

  @override
  String get dataExchangeExportHostMetadataTitle => 'ホストメタデータをエクスポート';

  @override
  String get dataExchangeExportHostMetadataSubtitle => 'ホスト名、アドレス、タグ、オプション。';

  @override
  String get dataExchangeExportOpenSshConfigTitle => 'OpenSSH 設定をエクスポート';

  @override
  String get dataExchangeExportOpenSshConfigSubtitle =>
      '選択したホストを OpenSSH 設定として出力します。';

  @override
  String get dataExchangeExportIdentityMetadataTitle => 'ID メタデータをエクスポート';

  @override
  String get dataExchangeExportIdentityMetadataSubtitle => '表示名、ヒント、公開鍵指紋。';

  @override
  String get dataExchangeImportBackupTitle => '暗号化バックアップをインポート';

  @override
  String get dataExchangeImportBackupSubtitle => 'Serlink バックアップから記録をマージします。';

  @override
  String get dataExchangeImportOpenSshConfigTitle => 'OpenSSH 設定をインポート';

  @override
  String get dataExchangeImportOpenSshConfigSubtitle =>
      'ssh 設定ファイルからホストを作成します。';

  @override
  String get dataExchangeImportKnownHostsTitle => 'known_hosts をインポート';

  @override
  String get dataExchangeImportKnownHostsSubtitle => '既存ホストに指紋を追加します。';

  @override
  String get dataExchangeImportOpenSshCertificateTitle => 'OpenSSH 証明書をインポート';

  @override
  String get dataExchangeImportOpenSshCertificateSubtitle =>
      '鍵と証明書から ID を作成します。';

  @override
  String get exportVaultBackupTitle => '暗号化バックアップをエクスポートしますか？';

  @override
  String get exportVaultBackupBody =>
      'バックアップには暗号化されたボールトデータが含まれます。安全に保管してください。';

  @override
  String get backupExportedSnack => '暗号化バックアップをエクスポートしました。';

  @override
  String get noHostsAvailableExportSnack => 'エクスポートできるホストはありません。';

  @override
  String get exportHostMetadataTitle => 'ホストメタデータをエクスポートしますか？';

  @override
  String get exportHostMetadataBody =>
      'ホスト名、アドレス、ユーザー名、タグ、踏み台ホストリンク、接続オプションをエクスポートします。認証情報と秘密鍵データは含まれません。';

  @override
  String get hostMetadataExportedSnack => 'ホストメタデータをエクスポートしました。';

  @override
  String get hostMetadataExportFailedSnack => 'ホストメタデータをエクスポートできませんでした。';

  @override
  String get exportOpenSshConfigTitle => 'OpenSSH 設定をエクスポートしますか？';

  @override
  String get exportOpenSshConfigBody =>
      '選択したホストと必要な踏み台ホストを OpenSSH 設定としてエクスポートします。認証情報と秘密鍵データは含まれません。';

  @override
  String get openSshConfigExportedSnack => 'OpenSSH 設定をエクスポートしました。';

  @override
  String get exportIdentityMetadataTitle => 'ID メタデータをエクスポートしますか？';

  @override
  String get identityMetadataExportedSnack => 'ID メタデータをエクスポートしました。';

  @override
  String get exportDiagnosticBundleTitle => '診断ログをエクスポートしますか？';

  @override
  String get exportDiagnosticBundleBody =>
      '診断ログは編集済みで、端末出力、コマンド、ホスト、ユーザー名、パス、認証情報、秘密鍵は含まれません。';

  @override
  String get diagnosticBundleExportedSnack => '診断ログをエクスポートしました。';

  @override
  String get backupOperationFailed => 'バックアップ操作に失敗しました。';

  @override
  String get diagnosticExportFailed => '診断ログをエクスポートできませんでした。';

  @override
  String get openSshConfigExportFailed => 'OpenSSH 設定をエクスポートできませんでした。';

  @override
  String get identityMetadataExportFailed => 'ID メタデータをエクスポートできませんでした。';

  @override
  String get importFailed => 'インポートに失敗しました。';

  @override
  String get importEncryptedBackupTitle => '暗号化バックアップをインポートしますか？';

  @override
  String get importEncryptedBackupBody =>
      'このデバイスのボールトデータを置き換え、選択したバックアップの暗号化レコードをマージします。';

  @override
  String get backupImportedSnack => '暗号化バックアップをインポートしました。';

  @override
  String get noImportableOpenSshHostsSnack =>
      'インポート可能な OpenSSH ホストは見つかりませんでした。';

  @override
  String openSshHostsImportedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のホストをインポートしました。',
      one: '1 台のホストをインポートしました。',
    );
    return '$_temp0';
  }

  @override
  String openSshHostsImportedSkippedSnack(num count, num skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のホストをインポートし、$skipped 台をスキップしました。',
      one: '1 台のホストをインポートし、$skipped 台をスキップしました。',
    );
    return '$_temp0';
  }

  @override
  String get importKnownHostsTitle => 'known_hosts をインポートしますか？';

  @override
  String get importKnownHostsBody =>
      'Serlink は既存ホストのホスト名とポートに一致する指紋をインポートします。ホスト名と指紋は暗号化されたボールト記録として保存されます。';

  @override
  String knownHostsImportedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の指紋をインポートしました。',
      one: '1 件の指紋をインポートしました。',
    );
    return '$_temp0';
  }

  @override
  String knownHostsImportedUnmatchedSnack(num count, num unmatched) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 件の指紋をインポートし、$unmatched 件は未一致でした。',
      one: '1 件の指紋をインポートし、$unmatched 件は未一致でした。',
    );
    return '$_temp0';
  }

  @override
  String identityImportedSnack(String name) {
    return '$name をインポートしました。';
  }

  @override
  String get importOpenSshConfigTitle => 'OpenSSH 設定をインポートしますか？';

  @override
  String openSshConfigHostsReady(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のホストをインポートできます。',
      one: '1 台のホストをインポートできます。',
    );
    return '$_temp0';
  }

  @override
  String openSshConfigHostsReadySkipped(num count, num skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台のホストをインポートできます。$skipped 台はスキップされました。',
      one: '1 台のホストをインポートできます。$skipped 台はスキップされました。',
    );
    return '$_temp0';
  }

  @override
  String get importWarningsTitle => 'インポート警告';

  @override
  String moreWarnings(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'さらに $count 件の警告があります。',
      one: 'さらに 1 件の警告があります。',
    );
    return '$_temp0';
  }

  @override
  String certificateDefaultName(String comment) {
    return '証明書 $comment';
  }

  @override
  String get importOpenSshCertificateTitle => 'OpenSSH 証明書をインポートしますか？';

  @override
  String get importAlgorithmLabel => 'アルゴリズム';

  @override
  String get importCommentLabel => 'コメント';

  @override
  String get passphraseWhitespaceError => 'パスフレーズの先頭または末尾に空白は使えません。';

  @override
  String get exportFieldHostnames => 'ホスト名';

  @override
  String get exportFieldUsernames => 'ユーザー名';

  @override
  String get exportFieldPorts => 'ポート';

  @override
  String get exportFieldJumpHostAliases => '踏み台ホスト別名';

  @override
  String get exportFieldConnectionSettings => '接続設定';

  @override
  String get exportFieldDisplayNames => '表示名';

  @override
  String get exportFieldUsernameHints => 'ユーザー名ヒント';

  @override
  String get exportFieldPublicKeyFingerprints => '公開鍵指紋';

  @override
  String get exportFieldCertificatePrincipals => '証明書プリンシパル';

  @override
  String get cancelAction => 'キャンセル';

  @override
  String get selectAction => '選択';

  @override
  String get searchAction => '検索';

  @override
  String get settingsMcpGuardTitle => 'コマンド保護';

  @override
  String get settingsMcpGuardLocal => 'ローカルルール';

  @override
  String settingsMcpGuardEnabled(String model) {
    return 'ローカルルール + $model';
  }

  @override
  String get settingsMcpGuardLoading => '保護設定を読み込み中…';

  @override
  String get settingsMcpGuardUnavailable => '保護設定を読み込めません';

  @override
  String get settingsMcpGuardConfigure => '設定';

  @override
  String get settingsMcpGuardDialogTitle => 'モデルによるコマンド保護';

  @override
  String get settingsMcpGuardDescription =>
      '完全なコマンドを選択したプロバイダーに送信します。秘密情報や個人情報を含む場合があり、保存はその利用規約に従います。ホスト記録、保存済み SSH 認証情報、端末出力は添付しません。API キーはデバイスの安全なストレージに保存して認証のみに使用し、保管庫の同期やバックアップには含めません。';

  @override
  String get settingsMcpGuardInputHint =>
      'エージェントは完全なコマンドを送信する必要があります。分割入力、履歴操作、Enter のみの入力はブロックされます。Ctrl-C での中断は引き続き利用できます。';

  @override
  String get settingsMcpGuardEnable => '端末のコマンドを審査';

  @override
  String get settingsMcpGuardModel => 'モデル';

  @override
  String get settingsMcpGuardApiKey => 'API キー / トークン';

  @override
  String get settingsMcpGuardKeySaved => '保存済み。空欄で現在のキーを保持';

  @override
  String get settingsMcpGuardKeyHint => 'このプロバイダーのキーを入力';

  @override
  String get settingsMcpGuardRemoveKey => 'キーを削除してモデル保護を無効にする';

  @override
  String get settingsMcpGuardInvalid => 'モデル、接続設定、必須の API キーを確認してください。';

  @override
  String get settingsMcpGuardSaveFailed => '保護設定を保存できませんでした。再試行してください。';

  @override
  String get settingsMcpStrictPrivacy => '厳格なホストプライバシー';

  @override
  String get settingsMcpStrictPrivacyDescription =>
      '初期状態では無効です。検出の許可後、エージェントはホストのアドレスや接続設定を読み取れます。有効にすると表示名と ID のみを返します。起動コマンドと保存済み認証情報は除外されます。許可された端末出力やファイルには機密情報が含まれる場合があります。';

  @override
  String get settingsMcpPrivacyUnavailable =>
      'プライバシー設定を取得できないため、ホスト情報へのアクセスを停止しました。';

  @override
  String get demoBanner => 'デモモード（ターミナルとリモートファイルは仮想です）';

  @override
  String get demoGuideTitle => 'デモの使い方';

  @override
  String get demoGuide =>
      'ホスト画面で Review Sandbox を開き、端末と SFTP をお試しください。help、ls、cat README.txt、mkdir、echo などを実行できます。端末と SFTP は同じ仮想ファイルを使用します。システムのファイル選択画面で使い捨てのローカルファイルを実際に転送できます。ホスト、スニペット、転送、認証情報にはサンプルがあります。\n\nリセットでサンプルを復元し、終了するとデモの変更を破棄して元の保管庫に戻ります。\n\n実際の SSH、SFTP、ポート転送はデモを終了し、ローカル保管庫を作成または解除して、App Review Information に非公開で提供した情報でパスワード認証情報とホストを追加してください。SSH ホスト鍵の指紋を照合して接続してください。クラウド同期と MCP は通常モードで使用します。オフラインデモはこれらのサービスに接続しません。';

  @override
  String get demoReset => 'デモをリセット';

  @override
  String get demoExit => 'デモを終了';

  @override
  String get demoLoadFailed => 'デモを準備できませんでした。リセットしてお試しください。';

  @override
  String get mcpApprovalReviewDetails => 'Serlink でコマンド全体を確認してください。';

  @override
  String get mcpApprovalDetailsAction => '詳細を確認';

  @override
  String get mcpApprovalNotificationsTitle => '承認通知';

  @override
  String get mcpApprovalNotificationsEnabled => 'システム通知から承認できます';

  @override
  String get mcpApprovalNotificationsNotAsked => '通知を許可するとアプリを切り替えずに承認できます';

  @override
  String get mcpApprovalNotificationsDenied => '通知がオフのため、Serlink 内で承認してください';

  @override
  String get mcpApprovalNotificationsUnavailable => 'Serlink 内で承認してください';

  @override
  String get mcpApprovalEnableAction => '有効にする';

  @override
  String get mcpApprovalSystemSettingsAction => 'システム設定';

  @override
  String get mcpApprovalWaitHint =>
      '長いコマンドは Serlink で確認します。コマンド承認のタイムアウトは以下で設定できます。';

  @override
  String get securityAgentDiscoveryTitle => '接続情報の共有';

  @override
  String securityAgentDiscoveryBody(String client) {
    return '$client が保存済みホストと現在のリモート接続を検出しようとしています。';
  }

  @override
  String get securityAgentDiscoveryStrict =>
      '表示名、ID、接続状態のみを共有します。アドレス、ユーザー名、起動コマンドは含みません。端末内容やファイルへのアクセスは許可されません。';

  @override
  String get securityAgentDiscoveryFull =>
      'ホストのアドレス、ユーザー名、タグ、リモートパス、経路と接続設定、および現在の接続の名前、ID、状態を共有します。起動コマンドと保存済み認証情報は含みません。端末内容やファイルへのアクセスは許可されません。';

  @override
  String get securityAgentSharingWarning =>
      'エージェントは自身の設定とポリシーに従い、共有データを AI 提供者に送信する場合があります。端末出力やファイルには秘密情報や個人情報が含まれる場合があります。信頼できるエージェントのみ許可してください。設定 > エージェントアクセスで取り消せます。Serlink を終了すると許可は失効します。';

  @override
  String securityAgentAttachBody(String client, String host) {
    return '$client が $host への既存の接続を読み取り、操作しようとしています。';
  }

  @override
  String get securityAgentAttachWarning =>
      'この接続の既存の端末バッファと今後の出力の読み取り、コマンド実行、リモートファイルの一覧表示とダウンロードを許可します。エージェントアクセスを終了しても接続は維持されます。';

  @override
  String securityAgentSessionIdLabel(String id) {
    return '接続 ID: $id';
  }

  @override
  String get settingsMcpDiscoveryGrant => 'ホストと接続の検出';

  @override
  String get settingsMcpExistingConnectionGrant => '既存の接続';

  @override
  String get settingsMcpGuardSharingConsent => 'リスク判定のため完全なコマンドの送信を許可';

  @override
  String get settingsMcpGuardConsentRequired => 'モデル保護を有効にする前にコマンド共有に同意してください。';

  @override
  String get settingsMcpGuardPrivacyPolicy => 'データとプライバシー';

  @override
  String get settingsMcpSftpTitle => 'SFTP 承認';

  @override
  String get settingsMcpSftpStandard => '標準';

  @override
  String get settingsMcpSftpStandardHint =>
      'アップロード、テキストのプレビュー、ファイル変更の前に毎回確認します。一覧表示、ダウンロード、ハッシュの計算では確認しません。';

  @override
  String get settingsMcpSftpBypass => 'バイパス';

  @override
  String get settingsMcpSftpBypassHint =>
      '許可済みのエージェントは、確認やモデル審査なしでローカルファイルをアップロードし、リモートファイルの読み取り、上書き、削除、権限変更ができます。ホストの制限とシステム認証情報の読み取りブロックは維持されます。';

  @override
  String get settingsMcpSftpModel => 'モデルによる自動審査';

  @override
  String get settingsMcpSftpModelHint =>
      '一覧表示、ダウンロード、ハッシュの計算を含む各 SFTP 操作をモデルが審査します。安全と判定した場合にのみ実行します。';

  @override
  String get settingsMcpSftpSharing =>
      '操作の種類、ローカルとリモートのパス、ディレクトリ内の名前、サイズ、権限をこのモデルに送信することを許可します。パスには個人情報が含まれる場合があります。ファイルの内容、書き込むテキスト、ホストの記録は送信しません。';

  @override
  String get settingsMcpSftpConfigure =>
      'SFTP はここで設定したモデルを使います。コマンド保護はオフのままでも利用できます。';

  @override
  String get settingsMcpSftpRenew =>
      'SFTP 操作はブロックされています。モデル設定を確認し、情報の共有を再度許可してください。';

  @override
  String get settingsMcpSftpUnavailable => 'SFTP 承認設定を読み込みまたは保存できません。';

  @override
  String get settingsMcpBypassTitle => 'コマンド承認をバイパス';

  @override
  String get settingsMcpBypassDescription =>
      'コマンドとスクリプトを自動実行します。システム認証情報の読み取りを検出するとブロックし、システムの破損や接続喪失の恐れがある場合は確認を求めます。';

  @override
  String get settingsMcpBypassUnavailable => 'コマンド承認設定を読み込みまたは保存できません';

  @override
  String get settingsMcpGuardSummary => 'ローカルルールに加え、エージェントの完全なコマンドを判定します。';

  @override
  String get settingsMcpGuardProvider => 'プロバイダー';

  @override
  String get settingsMcpGuardLocalProvider => 'ローカル / セルフホスト';

  @override
  String get settingsMcpGuardAccountId => 'Cloudflare アカウント ID';

  @override
  String get settingsMcpGuardEndpoint => '推論 API の URL';

  @override
  String get settingsMcpGuardOptionalKey => 'API キー（任意）';

  @override
  String get settingsMcpGuardLocalHint => 'System One API。HTTP は暗号化されません。';

  @override
  String get settingsMcpGuardLocalDescription =>
      '完全なコマンドを指定した URL に送信します。信頼できるサービスを使用してください。データの保存はその運営者が管理します。ホスト記録、保存済み SSH 認証情報、端末出力は添付しません。設定とキーはこのデバイスにのみ保存し、保管庫の同期やバックアップには含めません。';

  @override
  String get settingsMcpGuardProviderTerms => 'プロバイダーの規約を見る';

  @override
  String get securityAgentSessionScope =>
      '接続を解放するまで、この接続の通常のコマンドとスクリプトを許可します。削除や破壊的な操作を検出した場合は引き続き確認します。';

  @override
  String get securityAgentAllowTaskAction => 'プロジェクトの作業を許可';

  @override
  String securityAgentTaskScope(String directory) {
    return 'この接続とセッションで、$directory 内の認識可能な照会、ファイルの作成と上書きを許可します。削除、隠しパス、任意のスクリプトは引き続き確認が必要です。信頼できるプロジェクトでのみ使用してください。リモートのシンボリックリンクはこのディレクトリの外を指す場合があります。';
  }

  @override
  String securityAgentCommandJobContext(String directory) {
    return '$directory を作業ディレクトリとして独立した sh プロセスで実行します';
  }

  @override
  String get agentContinueUpload =>
      'リモートの既存データをファイルと照合し、不足分だけを追記します。内容が一致しない場合は中止します。';

  @override
  String get agentActivityTitle => 'エージェントの履歴';

  @override
  String get agentActivityNotice =>
      'ツールの呼び出し状況とジョブの結果をこの端末で暗号化して保存します。コマンド本文、出力、パスは記録しません。';

  @override
  String get agentActivityCommand => 'コマンド';

  @override
  String get agentActivityBatch => '一括ジョブ';

  @override
  String get agentActivityReturned => '応答済み';

  @override
  String get agentActivityPartial => '一部を追加済み';

  @override
  String get agentActivityDispatched => '振り分け終了';

  @override
  String get agentActivityEmpty => '履歴はありません';

  @override
  String get agentActivityOlder => '以前の履歴';

  @override
  String get agentActivityNewer => '新しい履歴';

  @override
  String get agentActivityClear => '履歴を消去';

  @override
  String get agentActivityConfirm =>
      'この端末の履歴と保存済みのジョブ結果を削除しますか？実行中のジョブと転送履歴は保持されます。';

  @override
  String get agentActivityUnknown => '結果は不明です';

  @override
  String get agentActivityExit => '終了コード';

  @override
  String get agentActivityIncomplete => '一部の履歴が表示されない可能性があります。';

  @override
  String get agentOpSnippetList => 'スニペット名とタグを共有';

  @override
  String get agentOpSnippetRead => 'エージェントとスニペット全文を共有';

  @override
  String get agentOpSnippetCreate => 'スニペットを追加';

  @override
  String get agentOpSnippetUpdate => 'スニペットを置換';

  @override
  String get agentOpSnippetDelete => 'スニペットを削除';

  @override
  String get agentOpFileRead => 'リモートのテキストをエージェントと共有';

  @override
  String get agentOpFileWrite => 'テキストを書き込み既存ファイルを置換';

  @override
  String get agentOpFileMkdir => 'リモートディレクトリを作成';

  @override
  String get agentOpFileRename => 'リモートファイルの名前変更または置換';

  @override
  String get agentOpFileChmod => 'リモートの権限を変更';

  @override
  String get agentOpFileDelete => 'リモートファイルを削除';

  @override
  String get agentOpFileRmdir => 'リモートの空ディレクトリを削除';

  @override
  String get agentOpForward => 'ローカルのループバックポートをこのサーバーに転送';

  @override
  String get agentOpReconnect => 'このセッションを再接続';

  @override
  String get agentScopeTitle => '接続先の範囲';

  @override
  String get agentScopeAll => '現在と今後のすべてのホスト';

  @override
  String get agentScopeLimited => '選択したホストのみ';

  @override
  String get agentScopeNotice =>
      '保存すると、このエージェントの操作権限が解除され、実行中のタスクがキャンセルされます。接続は維持されます。';

  @override
  String get agentOpBatch => 'コマンドと対象サーバーを確認';

  @override
  String get agentOpTree => '隠しファイルを含む一覧の全項目をアップロードします。同名のリモートファイルは置き換えられます。';

  @override
  String get agentOpReview => 'Serlink で今回のリクエストを確認してください。';

  @override
  String get securityAgentUploadTitle => 'エージェントのアップロード要求';

  @override
  String securityAgentUploadBody(String clientName, String hostName) {
    return '$clientName がローカルのデータを $hostName にアップロードしようとしています。';
  }

  @override
  String get securityAgentUploadSource => 'ローカルの送信元';

  @override
  String get securityAgentUploadDestination => 'リモートの送信先';

  @override
  String securityAgentUploadSize(int bytes) {
    return 'サイズ：$bytes バイト';
  }

  @override
  String get securityAgentUploadWarning =>
      'ファイルをリモートホストに送信し、送信先に既存のファイルがある場合は上書きします。共有する意図のあるファイルのみ許可してください。';

  @override
  String get settingsMcpAgentsScanning => 'インストール済みエージェントを確認中…';

  @override
  String get settingsMcpGlobalSkillTitle => 'グローバルスキル';

  @override
  String get settingsMcpGlobalSkillsHint =>
      'MCP 起動時に Serlink スキルをグローバルにインストールまたは更新します。カスタマイズ済みの内容は保持し、手動で置き換える前にバックアップします。表示されない場合はエージェントを再起動してください。';

  @override
  String get settingsMcpSkillNotInstalled => '未インストール';

  @override
  String get settingsMcpSkillOutdated => '更新あり';

  @override
  String get settingsMcpSkillConflict => 'カスタマイズ済みスキルを保持';

  @override
  String get settingsMcpSkillUnavailable => 'スキルにアクセスできません';

  @override
  String get settingsMcpSkillReplace => 'スキルを置換';

  @override
  String settingsMcpSkillInstalled(String agent) {
    return '$agent にグローバルスキルをインストールしました';
  }

  @override
  String get securityAgentClientAccessTitle => 'エージェントのアクセスを記憶';

  @override
  String securityAgentClientAccessBody(String client) {
    return 'このデバイスで $client に Serlink の使用を許可しますか？';
  }

  @override
  String get securityAgentClientAccessScope =>
      '現在のプライバシー設定でのホスト検出、端末と SFTP セッションの開始、すべてのホストの既存接続の操作と端末履歴の読み取りを許可します。コマンドと SFTP 操作にはそれぞれの承認設定が適用されます。';

  @override
  String get securityAgentClientAccessRemember =>
      '同じクライアント名のアクセスをこのデバイスに記憶し、アプリ再起動後も維持します。「設定 → エージェントアクセス」でいつでも取り消せます。';

  @override
  String get securityAgentRememberAction => '許可して記憶';

  @override
  String get settingsMcpRememberedClient => 'すべてのホストと接続へのアクセス許可をこのデバイスに保存しました';

  @override
  String get settingsMcpAuthorizationUnavailable =>
      'エージェントのアクセスを保存できませんでした。再試行してください。';

  @override
  String get agentSftpReleaseTooltip => 'エージェントの制御を解除し、SFTP 接続を維持';

  @override
  String get settingsMcpApprovalTimeoutTitle => 'コマンド承認のタイムアウト';

  @override
  String get settingsMcpApprovalTimeoutDescription =>
      '他の承認を待つ時間を含む、各コマンドの確認時間。このデバイスの新しいリクエストに適用されます。アクセスとアップロードの承認は最大1分待機します。';

  @override
  String settingsMcpApprovalTimeoutSeconds(int seconds) {
    return '$seconds秒';
  }

  @override
  String settingsMcpApprovalTimeoutMinutes(int minutes) {
    return '$minutes分';
  }

  @override
  String get securityAgentCommandDisconnectWarningTitle => '接続が切断されるおそれがあります';

  @override
  String get securityAgentCommandDisconnectWarningBody =>
      'このコマンドを実行すると、現在の SSH セッションが切断されたり、ホストへ再接続できなくなる可能性があります。';

  @override
  String get watchTitle => 'AI 見守り';

  @override
  String get watchMacHint => 'iPhone をペアリングして、コマンドの承認や時間を限った見守りを設定します。';

  @override
  String get watchInbox => '見守りの承認';

  @override
  String get watchOverview => '概要';

  @override
  String get watchInboxTab => '承認';

  @override
  String get watchInboxLocked =>
      '本人確認後に Mac から承認待ちの依頼と最近の結果を取得します。iPhone のボールトはロックしたままで構いません。';

  @override
  String get watchInboxWaiting => 'Mac の応答を待っています。承認待ちの依頼があるかどうかはまだ確認できません。';

  @override
  String get watchInboxEmpty => 'Mac に承認待ちの依頼はありません。';

  @override
  String get watchReviewHistory => '最近の承認履歴';

  @override
  String get watchNoReviews => 'このペアリングの承認履歴はまだありません。';

  @override
  String get watchHistoryHint =>
      '直近の結果を最大8件表示します。コマンド本文は保存しません。承認済みでも実行されたとは限りません。';

  @override
  String get watchReviewExpired => 'この依頼は期限切れのため承認できません。';

  @override
  String get watchReviewDenied => '拒否済み';

  @override
  String get watchReviewClosed => '取り下げ済み';

  @override
  String get watchTestAlert => 'テスト通知を送信';

  @override
  String get watchTestSending => '送信中…';

  @override
  String get watchTestHint =>
      'ペアリング済みの iPhone で通知を有効にし、画面をロックしてからテストします。1分に1回送信できます。';

  @override
  String get watchTestSubmitted =>
      'iCloud にテストを送信しました。iPhone に届いたか確認してください。1分後に再試行できます。';

  @override
  String get watchCheckAlerts => '通知設定を確認';

  @override
  String get watchPhoneHint => '承認待ちの依頼や履歴を確認し、Mac にタスクを依頼したり操作を引き継いだりできます。';

  @override
  String get watchPairPhone => 'iPhone をペアリング';

  @override
  String get watchPairMac => 'Mac に接続';

  @override
  String get watchPairSteps =>
      'Mac の設定で「AI 見守り」を開き、ペアリングコードを表示します。自分の Mac のコードだけを読み取ってください。';

  @override
  String get watchPairExplain =>
      'Mac が作業を実行し、iPhone が操作ごとに署名します。見守り用の SSH 認証情報は Mac に保管されます。';

  @override
  String get watchMacLocked => 'この Mac でボールトのロックを解除してから、ペアリングや権限の変更を行ってください。';

  @override
  String get watchPhoneLocked => '生体認証で見守りの詳細を表示します。iPhone のボールトはロックしたまま使えます。';

  @override
  String get watchView => '見守りを表示';

  @override
  String get watchLock => '表示をロック';

  @override
  String get watchTransport => '接続方法を選択';

  @override
  String get watchChangeTransport => '変更';

  @override
  String get watchRelayAlertsOff =>
      'オフの場合も iPhone の「承認」で依頼を確認できます。ロック画面の通知には両方で同じ iCloud アカウントが必要です。';

  @override
  String get watchOfficial => 'Serlink 公式中継';

  @override
  String get watchOfficialHint =>
      '中継キーの設定なしで対話型端末を使えます。メッセージはエンドツーエンドで暗号化されます。中継側では IP アドレスと接続時刻が分かります。';

  @override
  String get watchOfficialError =>
      'Serlink 公式中継に接続できません。ネットワークと端末の時刻を確認してから再試行してください。';

  @override
  String get watchOfficialBusy => '公式中継が混み合っています。1 分待ってから QR コードを再発行してください。';

  @override
  String get watchOfficialOnly =>
      'このアドレスを使うには「Serlink 公式中継」を選んでください。中継キーは不要です。';

  @override
  String get watchCloud => 'プライベート iCloud';

  @override
  String get watchCloudHint =>
      '両方のデバイスで同じ iCloud アカウントを使います。配信に数秒かかる場合があります。ボールト同期とは別に暗号化します。';

  @override
  String get watchRelay => 'ほかの WSS 中継（v1）';

  @override
  String get watchRelayHint =>
      '既存の Serlink v1 中継で対話型端末を使います。両方の端末で同じ接続チケットを使います。';

  @override
  String get watchWorker => '自分でホストする Cloudflare Worker';

  @override
  String get watchWorkerHint =>
      '自分の Cloudflare アカウントに中継をデプロイし、対話型端末を使えます。端末ごとに別の接続チケットを発行します。';

  @override
  String get watchWorkerGuide => 'デプロイ手順';

  @override
  String get watchRelayTrust => 'Mac に表示されているアドレスと照合し、信頼できる中継にのみ接続してください。';

  @override
  String get watchRelayKeyHint =>
      '43 文字の base64url キーはこの Mac にだけ入力してください。接続チケットの発行に使い、保存しません。';

  @override
  String get watchRelayAlerts => 'iCloud 経由で承認を通知';

  @override
  String get watchRelayAlertHint =>
      '同じ iCloud アカウントが必要です。承認待ちになると Mac はランダムな値だけを iCloud に送ります。ペアリング後に iPhone で通知を有効にしてください。';

  @override
  String get watchRelayForeground =>
      '更新を受け取れるのは AI 見守りを開いている間だけです。承認通知を受け取るには、Mac で iCloud 通知を有効にして再度ペアリングしてください。';

  @override
  String get watchRelayCheck => '確認して QR コードを表示';

  @override
  String get watchRelayConnectError =>
      '中継に接続できません。アドレス、プロトコルのバージョン、キー、端末の時刻を確認してください。';

  @override
  String get watchReviewAlertBody => 'Serlink を開いて見守りの承認状況を確認してください。';

  @override
  String get watchRelayPhoneAlerts => '承認通知を受け取るには Mac と同じ iCloud アカウントを使います。';

  @override
  String get watchRelayAlertDelayed =>
      'Mac から iCloud への前回の通知が遅れています。Mac の iCloud 接続を確認し、AI 見守りを開いたままにしてください。';

  @override
  String get watchRelayAddress => '中継先';

  @override
  String get watchRelayKey => '中継キー';

  @override
  String get watchShowCode => 'コードを表示';

  @override
  String get watchScan => 'Mac のコードをスキャン';

  @override
  String get watchScanSteps =>
      'iPhone の Serlink の設定から「AI 見守り」を開き、このコードを読み取ります。コードは共有しないでください。';

  @override
  String get watchCompare => '両画面の番号を確認';

  @override
  String get watchCompareMac => '手元の iPhone と 8 桁すべてが一致した場合にのみ承認します。';

  @override
  String get watchComparePhone => '8 桁すべてを確認して Mac で承認します。一致しなければキャンセルしてください。';

  @override
  String get watchMatch => '一致を確認してペアリング';

  @override
  String get watchConnect => '接続';

  @override
  String watchExpires(String time) {
    return '残り $time';
  }

  @override
  String get watchDevice => 'ペアリング済みのデバイス';

  @override
  String get watchOnline => '接続中';

  @override
  String get watchOffline => 'Mac の応答待ち';

  @override
  String get watchPhoneAway => 'iPhone は待機中';

  @override
  String watchLastSeen(String time) {
    return '最終応答 $time';
  }

  @override
  String get watchRefresh => '更新';

  @override
  String get watchRevoke => 'ペアリングを解除';

  @override
  String get watchRevokeHint =>
      '見守りを終了し、専用 SSH 接続と iPhone の権限を解除します。送信済みの作業は続く場合があります。';

  @override
  String get watchForget => 'この Mac を削除';

  @override
  String get watchForgetHint =>
      'この iPhone のペアリング情報だけを削除します。先に作業を停止し、Mac 側でもペアリングを解除してください。';

  @override
  String get watchAlerts => '通知を有効にする';

  @override
  String get watchAlertsOn => 'システム通知の許可と iCloud のサブスクリプションは有効です。';

  @override
  String get watchAlertBody => '承認依頼や見守りの更新を Serlink で確認してください。';

  @override
  String get watchAlertHint =>
      '通知にホストやコマンドは表示されません。通知が届かない場合はホスト画面のベルから Mac に問い合わせてください。期限切れの依頼は承認できません。';

  @override
  String get watchReady => '設定できます';

  @override
  String get watchIdle => '見守り停止中';

  @override
  String get watchIdleHint => 'Mac でホストを 1 台選んで見守りを開始してください。';

  @override
  String get watchSetup => '見守りを設定';

  @override
  String get watchChoose => '信頼済みホストを選択';

  @override
  String get watchNoHosts => '先に Mac でホストに接続し、フィンガープリントを確認してください。';

  @override
  String get watchMode => '見守りモード';

  @override
  String get watchApprovals => '承認のみ';

  @override
  String get watchApprovalsHint =>
      'このホストの許可済み MCP セッションでコマンドを 1 件ずつ承認します。ボールトをロックすると終了します。';

  @override
  String get watchOnDemand => 'オンデマンド';

  @override
  String get watchOnDemandHint => '接続を準備し、期限内に iPhone から 15 分または 30 分間有効にできます。';

  @override
  String get watchContinuous => '定期チェック';

  @override
  String get watchContinuousHint => '選んだチェックをすぐ実行し、Mac が起動中は定期的に繰り返します。';

  @override
  String get watchDuration => '有効期間';

  @override
  String get watchInterval => 'チェック間隔';

  @override
  String watchHours(int count) {
    return '$count 時間';
  }

  @override
  String get watchNext => '続ける';

  @override
  String get watchBack => '戻る';

  @override
  String get watchReviewSetup => '権限を確認';

  @override
  String get watchStart => '見守り開始';

  @override
  String get watchSettings => '権限と作業';

  @override
  String get watchKeep => '今回の接続を維持';

  @override
  String get watchKeepHint => 'ホストのアカウントで一度認証し、ロック後も接続を維持します。切断後は Mac で再設定します。';

  @override
  String get watchDedicated => '専用 SSH 鍵を使う';

  @override
  String get watchDedicatedHint =>
      'サーバー上の別の制限付きアカウントを使用してください。再接続用の秘密鍵を終了まで Mac のメモリに保持します。直接接続のみです。';

  @override
  String get watchKey => '秘密鍵';

  @override
  String get watchAccount => 'SSH アカウント';

  @override
  String get watchCheck => 'ヘルスチェック';

  @override
  String get watchDefaultCheck => '稼働時間とディスク空き容量';

  @override
  String get watchCheckHint =>
      '副作用や機密情報のない確認済みスクリプトを選びます。終了コード 0 は正常、1 は異常を示します。';

  @override
  String get watchRepair => '復旧スクリプト';

  @override
  String get watchRepairHint =>
      '2 回連続で 1 が返ると承認を求め、実行前に再確認します。復旧は 1 回までで、実行後に再確認します。';

  @override
  String get watchAutoRepair => '自動復旧を 1 回許可';

  @override
  String get watchAutoRisk =>
      'このスクリプトは再承認なしで実行され、データを変更する場合があります。検証済みの限定的な操作だけに使用してください。';

  @override
  String get watchMirror => 'MCP コマンドの承認を転送';

  @override
  String get watchMirrorHint =>
      'ボールトのロック解除中、このホストの許可済み操作に限ります。ファイル操作やクライアントとホストの信頼設定は Mac で承認します。';

  @override
  String get watchConsent => 'ロック後も継続';

  @override
  String get watchConsentHint =>
      'Mac を電源に接続し、Serlink を起動したままにします。ロック後も選択した接続だけを維持します。iPhone からのボールト解除や延長はできません。蓋を閉じると中断する場合があります。';

  @override
  String get watchPlanner => 'Codex で依頼を受ける';

  @override
  String get watchPlannerHint =>
      'この Mac でログイン済みの Codex CLI を使います。依頼、終了コード、チェック回数がモデルに送られます。提案は毎回承認が必要です。料金が発生する場合があります。';

  @override
  String get watchPlannerPath => '信頼できる Codex のパス';

  @override
  String get watchTriage => '異常が続いたとき 1 回だけ自動分析';

  @override
  String get watchShare => '出力の一部も送信';

  @override
  String get watchShareRisk =>
      '直前の出力を最大 1,800 文字まで Codex に送ります。機密情報が残る場合があるため、機密性の高いホストでは無効にしてください。';

  @override
  String get watchManualPermission => '引き継ぎ後に手動コマンドを許可';

  @override
  String get watchManualHint =>
      '引き継ぎ後、生体認証ごとに選んだ SSH アカウントでコマンドを実行できます。毎回新しいシェルを使います。';

  @override
  String get watchPty => '対話型端末';

  @override
  String get watchPtyHint =>
      '別途生体認証して最大 5 分間、通常のシェルを使えます。キー入力は個別の確認なしで直接送られます。コマンドのモデル判定が有効な場合は使用できません。';

  @override
  String get watchNone => 'オフ';

  @override
  String get watchStarting => '接続を確認中';

  @override
  String get watchStandby => '有効化待ち';

  @override
  String get watchActive => '見守り中';

  @override
  String get watchManual => '手動操作中';

  @override
  String get watchHalted => '確認のため一時停止';

  @override
  String watchEnds(String time) {
    return '終了 $time';
  }

  @override
  String watchUntil(String time) {
    return '有効期限 $time';
  }

  @override
  String watchUpcoming(String time) {
    return '次回のチェック $time';
  }

  @override
  String watchCounts(int passed, int total) {
    return '$total 回中 $passed 回正常';
  }

  @override
  String get watchStop => '見守りを終了';

  @override
  String get watchStopHint =>
      '見守りを終了して接続を閉じます。送信済みのコマンドは実行中の可能性があります。再開には Mac が必要です。';

  @override
  String get watchTakeover => '操作を引き継ぐ';

  @override
  String get watchTakeoverHint =>
      '自動処理を停止し、承認待ちの申請を取り消してこのホストの MCP を一時停止します。送信済みの作業は続く場合があります。MCP の再開は Mac で行ってください。';

  @override
  String get watchPauseHint => 'このホストの MCP は一時停止中です。見守りを終了してから再開してください。';

  @override
  String get watchResume => 'MCP を再開';

  @override
  String watchActivate(String time) {
    return '$time 有効にする';
  }

  @override
  String get watchInspect => '今すぐチェック';

  @override
  String get watchThinking => 'Codex の提案待ち';

  @override
  String get watchAssign => '依頼を送る';

  @override
  String get watchObjective => 'Codex に調べてほしいことは何ですか？';

  @override
  String get watchTaskHint => '依頼は Mac 上の Codex に送られます。パスワードや機密情報は入力しないでください。';

  @override
  String get watchCommand => 'コマンド';

  @override
  String get watchRun => '確認して実行';

  @override
  String get watchApprove => '今回のみ許可';

  @override
  String get watchReview => '承認待ち';

  @override
  String get watchReviewHint => '対象とコマンド全体を確認してください。モデルの提案や出力が誤解を招く場合があります。';

  @override
  String get watchIsolated => '新しいシェル';

  @override
  String get watchExisting => '既存の MCP 端末';

  @override
  String get watchRule => '適用ルール';

  @override
  String get watchProposal => 'Codex の提案';

  @override
  String get watchResult => '直近の出力';

  @override
  String watchExitCode(int code) {
    return '終了コード $code';
  }

  @override
  String get watchTruncated => '先頭の 4 KiB のみ表示します。';

  @override
  String get watchLog => '最近の履歴';

  @override
  String get watchDetails => '権限の範囲';

  @override
  String get watchSent => 'Mac の受信確認待ち';

  @override
  String watchAuthenticate(String action, String host) {
    return '$host で「$action」を承認';
  }

  @override
  String get watchTerminalClosed => '端末を閉じました。リモート作業は継続中の可能性があります。';

  @override
  String get watchStarted => '開始';

  @override
  String get watchSucceeded => '成功';

  @override
  String get watchFailed => '失敗';

  @override
  String get watchExpired => '期限切れ';

  @override
  String get watchApproved => '承認済み';

  @override
  String get watchDeclined => '拒否または期限切れ';

  @override
  String get watchStopped => '終了';

  @override
  String get watchRecovered => '復旧';

  @override
  String get watchVerify => '再確認';

  @override
  String get watchUnhealthy => 'チェックに失敗しました。出力と終了コードを確認してください。';

  @override
  String get watchChanged => 'ホスト、鍵またはスクリプトが変更されました。Mac で確認してから再開してください。';

  @override
  String get watchUnknown => '結果を確認できません。再試行の前にサーバーの状態を確認してください。';

  @override
  String get watchBlocked => 'コマンドポリシーまたはモデル判定でブロックされました。';

  @override
  String get watchBusy => '別の操作を実行中です。';

  @override
  String get watchUnavailable => '操作を完了できませんでした。状態を更新してください。';

  @override
  String get watchStale => '申請の期限が切れたか内容が変わりました。最新の状態を確認してください。';

  @override
  String get watchTrustError => 'Mac でホストのアドレスとフィンガープリントを確認してください。';

  @override
  String get watchPairError => 'ペアリングできません。登録済みの情報を確認するかコードを再発行してください。';

  @override
  String get watchIdentityError => '別の秘密鍵と root 以外の専用アカウントを選択してください。';

  @override
  String get watchScriptError => 'このスクリプトは自動実行できません。リスクと実行前確認の設定を確認してください。';

  @override
  String get watchRepairError => '別の復旧スクリプトを選び、実行前の確認設定を確認してください。';

  @override
  String get watchConnectionError =>
      'SSH が利用できません。Mac で鍵の指紋、認証情報、ネットワークを確認してください。';

  @override
  String get watchCloudError =>
      'iCloud のサインインと CloudKit の権限を確認してください。両方で同じ iCloud アカウントが必要です。';

  @override
  String get watchRelayError =>
      'WSS または HTTPS のオリジンと 43 文字の base64url 中継キーを入力してください。';

  @override
  String get watchBiometryError => '生体認証が完了しませんでした。生体認証を登録したデバイスでもう一度お試しください。';

  @override
  String get watchCameraError => '設定でカメラへのアクセスを許可してください。';

  @override
  String get watchScopeError => '現在の権限では操作できません。Mac で設定を確認してください。';

  @override
  String get watchPlannerError =>
      '提案を取得できません。Mac で Codex CLI のパス、バージョン、ログインを確認してください。';

  @override
  String get watchLedgerError => '履歴を保存できません。Mac のキーチェーン権限を確認してください。';

  @override
  String get watchNotificationError => '通知が利用できません。通知設定と iCloud の権限を確認してください。';

  @override
  String get watchDisconnect => '両方のデバイスで解除';

  @override
  String get watchDisconnectHint =>
      'Mac の見守りを終了し、iPhone の権限を取り消します。確認が届くまで画面を閉じないでください。送信済みの処理は続く場合があります。';

  @override
  String get watchAlertsOff => '通知をオフにする';

  @override
  String get watchAlertsMuted => 'iPhone の設定で通知がオフになっています。';

  @override
  String get watchShortControl => '手動操作は見守りの期限内で最大 15 分間です。';

  @override
  String get watchTakeoverLimit =>
      '引き継ぐと自動処理を停止し、有効時間が切れると手動操作も終了します。待機中からは最大 15 分間です。';

  @override
  String get watchTask => '依頼内容';

  @override
  String get watchAdvice => 'Codex の提案';

  @override
  String get watchPending => '結果を待っています';

  @override
  String get watchShowOutput => '抜粋をすべて表示';

  @override
  String get watchLessOutput => '出力を折りたたむ';

  @override
  String get watchNoCommand => 'この見守りでは自動処理の停止のみ許可されています。手動コマンドは無効です。';

  @override
  String get watchUnconfirmed => 'Mac から確認が届いていません。再試行の前に最新の状況を確認してください。';

  @override
  String get watchQuit => 'AI 見守りを終了して Serlink を閉じますか？';

  @override
  String get watchQuitHint =>
      'iPhone の接続が切れ、自動チェックが停止します。送信済みの処理は続く場合があります。見守りを続けるにはウィンドウを最小化してください。';

  @override
  String get watchPaused => 'MCP は一時停止中';

  @override
  String get watchClientShell => '既存の端末で実行します。現在のアカウントと作業ディレクトリが変わっている場合があります。';

  @override
  String get watchPausesError =>
      '一時停止中のホストを読み込めません。キーチェーンが利用可能になるまで、新しい MCP 接続と見守りを停止します。';

  @override
  String get watchPauseSaveError =>
      '現在このホストは一時停止中ですが、設定を保存できませんでした。再起動前に Mac のキーチェーンへのアクセスを確認してください。';

  @override
  String get watchLastKnown =>
      '接続が切れました。以下は最後に受信した状態です。再試行する前に Mac で現在の状態を確認してください。';

  @override
  String get watchSigning => '生体認証で操作を確認してください';

  @override
  String watchActivateUntil(String time) {
    return '$time まで有効にする';
  }

  @override
  String get watchNeedIdentity =>
      '自動再接続には、別の秘密鍵を「認証情報」に追加し、権限を制限した SSH アカウントを用意してください。';

  @override
  String get watchRootAccess =>
      'SSH のログイン先は root です。コマンドはシステム全体を変更できます。見守りには権限を制限したアカウントを推奨します。';

  @override
  String get watchResumeHint =>
      '以前に許可したクライアントがこのホストに再接続できるようになります。MCP 設定で権限を確認できます。';

  @override
  String get watchSetupHint =>
      'iPhone から依頼するには、オンデマンドまたは定期チェックを選び、次の画面で Codex を有効にします。';

  @override
  String get watchTasksOff =>
      'この見守りでは依頼を受け付けていません。次回 Mac で設定するときに Codex を有効にしてください。';

  @override
  String get watchTransportError => '見守りに接続できません。両方のデバイスでネットワークを確認してください。';

  @override
  String get watchMacIdleHint => 'ホストを 1 台選び、ペアリングした iPhone に許可する操作と期限を設定します。';
}
