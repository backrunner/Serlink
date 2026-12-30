// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Serlink';

  @override
  String get navHosts => '主机';

  @override
  String get navSessions => '会话';

  @override
  String get navTransfers => '传输';

  @override
  String get navSnippets => '片段';

  @override
  String get navSettings => '设置';

  @override
  String get searchHostsPlaceholder => '搜索主机、地址或标签';

  @override
  String get searchSnippetsPlaceholder => '搜索片段和命令';

  @override
  String get searchSessionsPlaceholder => '搜索活动会话';

  @override
  String get searchTransfersPlaceholder => '搜索传输';

  @override
  String get searchSettingsPlaceholder => '搜索设置';

  @override
  String get openLocalTerminalTooltip => '打开本地终端标签';

  @override
  String get clearSearchTooltip => '清除搜索';

  @override
  String get vaultTitle => '保险库';

  @override
  String get hostsTitle => '主机';

  @override
  String get hostsLoading => '正在加载加密主机记录';

  @override
  String get hostsNoMatchesTitle => '没有匹配项';

  @override
  String get hostsNoMatchesBody => '没有主机匹配当前工作区搜索。';

  @override
  String get hostsDeleteTitle => '删除主机？';

  @override
  String get hostsDeleteBody => '这会移除该主机，以及未被其他主机使用的所有凭据。';

  @override
  String get hostsDeleteAction => '删除';

  @override
  String get hostsDeletedSnack => '主机已删除';

  @override
  String get hostsDeleteFailedSnack => '无法删除主机';

  @override
  String get hostsAddTooltip => '添加主机';

  @override
  String get hostsSortTooltip => '排序主机';

  @override
  String get hostsSortByName => '按名称排序';

  @override
  String get hostsSortByLastConnected => '按最后连接时间排序';

  @override
  String get hostsSortByAdded => '按添加时间排序';

  @override
  String get hostsEmptyTitle => '没有主机';

  @override
  String get hostsEmptyBody => '导入 SSH 配置或添加主机以开始会话。';

  @override
  String get hostsAddAction => '添加主机';

  @override
  String get sessionsEmptyTitle => '没有活动标签';

  @override
  String get sessionsEmptyBody => '从“主机”打开一个主机以创建终端或 SFTP 标签。';

  @override
  String get snippetsTitle => '片段';

  @override
  String get snippetsLockedBody => '解锁保险库以管理命令片段。';

  @override
  String get snippetsLoading => '正在加载加密片段。';

  @override
  String get snippetsNoMatchesBody => '没有片段匹配当前工作区搜索。';

  @override
  String get snippetsAddTooltip => '添加片段';

  @override
  String get snippetsEmptyTitle => '没有片段';

  @override
  String get snippetsEmptyBody => '添加命令片段以复用常用终端命令。';

  @override
  String get snippetsAddAction => '添加片段';

  @override
  String get transfersTitle => '传输';

  @override
  String get transfersPreparing => '正在准备传输队列。';

  @override
  String get transfersEmptyTitle => '没有传输';

  @override
  String get transfersEmptyBody => 'SFTP 上传和下载会显示在这里。';

  @override
  String get transfersNoMatchesBody => '没有传输任务匹配当前工作区搜索。';

  @override
  String transfersItemCount(num count) {
    return '$count 项';
  }

  @override
  String transfersActiveCount(num count) {
    return '$count 个活动';
  }

  @override
  String get transfersClearAction => '清除';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsSubtitle => '安全、同步、导入/导出与运行时控制。';

  @override
  String get settingsGeneralSection => '通用';

  @override
  String get settingsTerminalPasteSection => '终端粘贴';

  @override
  String get settingsTerminalRightClick => '右键操作';

  @override
  String get settingsTerminalRightClickHelp =>
      '右键点击选中的文本可以复制。此处的设置适用于这台 Mac 上的所有终端。';

  @override
  String get settingsTerminalPasteDirect => '直接粘贴';

  @override
  String get settingsTerminalPasteMenu => '显示菜单';

  @override
  String get settingsTerminalPasteDisabled => '关闭粘贴';

  @override
  String get settingsTerminalPasteShortcut => '使用 ⌘V 粘贴';

  @override
  String get settingsTerminalPasteSaveFailed => '无法保存终端粘贴偏好。';

  @override
  String get settingsLanguageTitle => '语言';

  @override
  String get settingsLanguageSubtitle => '选择应用显示语言。';

  @override
  String get settingsLanguageSubtitleMobile => '应用语言';

  @override
  String get settingsLanguageSystem => '跟随系统';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageSaved => '语言已更新';

  @override
  String get settingsLanguageSaveFailed => '语言无法更新';

  @override
  String get settingsSecuritySection => '安全';

  @override
  String get settingsVaultTitle => '保险库';

  @override
  String get settingsVaultPreparing => '正在准备加密存储';

  @override
  String get settingsVaultWaitingICloud => '正在等待 iCloud 同步，请稍候';

  @override
  String get settingsVaultNotCreatedPill => '保险库未创建';

  @override
  String get settingsVaultLockedPill => '保险库已锁定';

  @override
  String get settingsVaultUnlockedPill => '保险库已解锁';

  @override
  String get settingsVaultLoadingPill => '保险库加载中';

  @override
  String get settingsVaultNotCreated => '尚未创建。';

  @override
  String get settingsVaultLocked => '已锁定。现有连接会继续运行。';

  @override
  String get settingsVaultLockedMobile => '已锁定';

  @override
  String get settingsVaultUnlocked => '已解锁，可解析新的连接配置。';

  @override
  String get settingsVaultUnlockedMobile => '已解锁';

  @override
  String get settingsLockAction => '锁定';

  @override
  String get settingsRecoverResetAction => '恢复 / 重置';

  @override
  String get settingsLocalUnlockTitle => '生物识别解锁';

  @override
  String get settingsLocalUnlockSemantics => '启用生物识别解锁';

  @override
  String get settingsLocalUnlockNeedsVault => '请先创建保险库，再启用生物识别解锁。';

  @override
  String get settingsLocalUnlockNeedsVaultMobile => '需先创建保险库';

  @override
  String get settingsLocalUnlockEnabled => '已启用。锁定保险库后可使用生物识别解锁。';

  @override
  String get settingsLocalUnlockEnabledMobile => '生物识别可用';

  @override
  String get settingsLocalUnlockUnavailable => '此设备不可用生物识别。';

  @override
  String get settingsLocalUnlockUnavailableMobile => '此设备不可用';

  @override
  String get settingsLocalUnlockDisabled => '已停用。锁定后需要密码短语或恢复密钥。';

  @override
  String get settingsLocalUnlockDisabledMobile => '需密码或恢复密钥';

  @override
  String get settingsUnlockWithDeviceAction => '使用生物识别';

  @override
  String get settingsBackgroundPrivacyTitle => '后台隐私保护';

  @override
  String get settingsBackgroundPrivacySemantics => '切后台时显示隐私保护界面';

  @override
  String get settingsBackgroundPrivacyEnabled => '已开启。切到后台时显示锁定界面。';

  @override
  String get settingsBackgroundPrivacyDisabled => '已关闭。切到后台时保留当前界面。';

  @override
  String get settingsBackgroundPrivacySaved => '后台隐私保护已更新';

  @override
  String get settingsBackgroundPrivacySaveFailed => '无法更新后台隐私保护';

  @override
  String get settingsSshConfigAutoImportTitle => '自动导入 SSH 配置';

  @override
  String get settingsSshConfigAutoImportSemantics => '自动导入 SSH 配置中的新主机';

  @override
  String get settingsSshConfigAutoImportEnabled =>
      '已开启。会自动导入 ~/.ssh/config 中的新主机。';

  @override
  String get settingsSshConfigAutoImportDisabled => '已关闭。导入新主机前会先询问。';

  @override
  String get settingsSshConfigAutoImportSaved => 'SSH 配置自动导入设置已更新';

  @override
  String get settingsSshConfigAutoImportSaveFailed => '无法更新 SSH 配置自动导入设置';

  @override
  String get sshConfigNewHostsTitle => '发现新的 SSH 配置主机';

  @override
  String sshConfigNewHostsBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台新主机。',
      one: '1 台新主机。',
    );
    return '在 ~/.ssh/config 中发现 $_temp0';
  }

  @override
  String get sshConfigAutoImportFutureTitle => '自动导入后续新增主机';

  @override
  String get settingsCredentialsTitle => '凭据';

  @override
  String get settingsCredentialsLocked => '解锁保险库以查看加密凭据。';

  @override
  String get settingsCredentialsLockedMobile => '需解锁保险库';

  @override
  String get settingsKnownHostsTitle => '已知主机';

  @override
  String get settingsKnownHostsLocked => '解锁保险库以查看受信任的主机指纹。';

  @override
  String get settingsKnownHostsLockedMobile => '需解锁保险库';

  @override
  String get settingsManageAction => '管理';

  @override
  String get settingsMcpSection => 'MCP / 代理访问';

  @override
  String get settingsMcpServerTitle => '代理服务器';

  @override
  String get settingsMcpStatusRunning => '运行中';

  @override
  String get settingsMcpStatusStopped => '已停止';

  @override
  String get settingsMcpStatusError => '错误';

  @override
  String get settingsMcpServerSemantics => '启用代理服务器';

  @override
  String settingsMcpServerRunning(String url) {
    return '正在 $url 运行';
  }

  @override
  String get settingsMcpServerStopped => '已停止。';

  @override
  String settingsMcpServerError(String error) {
    return '错误：$error';
  }

  @override
  String get settingsMcpTokenTitle => '访问令牌';

  @override
  String get settingsMcpConfigTitle => '客户端配置';

  @override
  String get settingsMcpHttpConfigNeedsServer => '启动代理服务器后可使用 HTTP 配置。';

  @override
  String get settingsMcpInstallTitle => '安装到 Agent';

  @override
  String get settingsMcpInstallAction => '安装';

  @override
  String get settingsMcpUpdateAction => '更新';

  @override
  String get settingsMcpInstalledLabel => '已安装';

  @override
  String get settingsMcpInstallNoneDetected => '未在这台 Mac 上检测到支持的 Agent。';

  @override
  String settingsMcpInstallSuccess(String agent) {
    return '已将 Serlink MCP 配置写入 $agent';
  }

  @override
  String settingsMcpInstallFailed(String error) {
    return '写入配置失败：$error';
  }

  @override
  String get settingsMcpTokenNotAvailable => '启动服务器以生成令牌。';

  @override
  String get settingsMcpTokenRevealTooltip => '显示令牌';

  @override
  String get settingsMcpTokenHideTooltip => '隐藏令牌';

  @override
  String get settingsMcpTokenCopyTooltip => '复制令牌';

  @override
  String get settingsMcpTokenCopied => '令牌已复制到剪贴板';

  @override
  String get settingsMcpCopyHttpConfigAction => '复制 HTTP MCP 配置 (JSON)';

  @override
  String get settingsMcpCopyStdioConfigAction => '复制 stdio 助手配置 (JSON)';

  @override
  String get settingsMcpConfigCopied => 'MCP 客户端配置已复制到剪贴板';

  @override
  String get settingsMcpStdioPathHint => '仅在调用工具时按需启动 Serlink。请保持应用路径不变。';

  @override
  String get settingsMcpStdioNotInstalled =>
      'stdio 助手仅随 Serlink 发布版本提供，当前安装中不可用。';

  @override
  String get settingsMcpGrantsTitle => '已允许的代理';

  @override
  String get settingsMcpGrantsEmpty => '当前没有代理拥有访问权限。';

  @override
  String get settingsMcpGrantExpiry => '直到应用退出';

  @override
  String get settingsMcpRevokeAction => '撤销';

  @override
  String get settingsMcpSessionsTitle => '活动代理会话';

  @override
  String get settingsMcpSessionsEmpty => '没有活动的代理会话。';

  @override
  String settingsMcpSessionOpenedAt(String time) {
    return '于 $time 打开';
  }

  @override
  String agentPaneBadgeTooltip(String client) {
    return '正由 $client 控制。';
  }

  @override
  String get agentPaneBadgeCloseTooltip => '关闭代理会话';

  @override
  String get settingsDataSection => '数据';

  @override
  String get settingsImportExportTitle => '导入 / 导出';

  @override
  String get settingsImportExportSubtitle =>
      '备份、OpenSSH 文件、证书、known_hosts 与元数据。';

  @override
  String get settingsImportExportSubtitleMobile => '备份与 SSH 数据';

  @override
  String get settingsOpenAction => '打开';

  @override
  String get settingsRuntimeSection => '运行时';

  @override
  String get settingsDiagnosticBundleTitle => '诊断日志';

  @override
  String get settingsExportAction => '导出';

  @override
  String get settingsAboutSection => '关于';

  @override
  String get settingsRepositoryOpenFailed => '无法打开仓库链接';

  @override
  String settingsAppVersionOnly(String version) {
    return '版本 $version';
  }

  @override
  String settingsAppVersionLabel(String version, String buildNumber) {
    return '版本 $version（$buildNumber）';
  }

  @override
  String get settingsAppVersionLoading => '正在加载版本信息';

  @override
  String get settingsAppVersionUnavailable => '版本信息不可用';

  @override
  String get settingsEnableLocalUnlockTitle => '启用生物识别解锁？';

  @override
  String get settingsDisableLocalUnlockTitle => '停用生物识别解锁？';

  @override
  String get settingsEnableLocalUnlockBody =>
      'Serlink 会保存一个由生物识别保护的随机设备密钥。不会保存你的保险库密码短语。';

  @override
  String get settingsDisableLocalUnlockBody => '这会移除受生物识别保护的设备密钥。现有连接会继续运行。';

  @override
  String get vaultEnableFaceIdUnlockTitle => '启用生物识别解锁？';

  @override
  String get vaultEnableFaceIdUnlockBody =>
      '之后可在这台设备上用生物识别解锁此保险库。Serlink 只会保存一个受生物识别保护的随机设备密钥，不会保存你的保险库密码短语。';

  @override
  String get settingsEnableAction => '启用';

  @override
  String get settingsDisableAction => '停用';

  @override
  String get settingsLocalUnlockEnabledSnack => '生物识别解锁已启用。锁定保险库后即可使用生物识别';

  @override
  String get settingsLocalUnlockVerifyFailedSnack => '无法验证生物识别解锁';

  @override
  String get settingsLocalUnlockDisabledSnack => '生物识别解锁已停用';

  @override
  String get settingsLocalUnlockStillAvailableSnack => '此设备上仍可使用生物识别解锁';

  @override
  String get settingsLocalUnlockUpdateFailed => '无法更新生物识别解锁。';

  @override
  String get copyAction => '复制';

  @override
  String get syncSectionTitle => '同步';

  @override
  String get syncLoadingSettings => '正在加载同步设置。';

  @override
  String get syncLoadingEncryptedSettings => '正在加载加密同步设置。';

  @override
  String get syncConfigureAction => '配置';

  @override
  String get syncEditAction => '编辑';

  @override
  String get syncWebDavLocked => '解锁保险库以配置加密同步。';

  @override
  String get syncICloudChecking => '正在检查 iCloud 可用性。';

  @override
  String get syncICloudLocked => '解锁保险库以通过 iCloud 同步。';

  @override
  String get syncDevicesTitle => '设备';

  @override
  String get syncDevicesLoading => '正在加载加密设备记录。';

  @override
  String get syncViewAction => '查看';

  @override
  String get syncResetAction => '重置';

  @override
  String get syncRepairTitle => '同步修复';

  @override
  String get syncRepairAction => '修复';

  @override
  String get syncResolveAction => '处理';

  @override
  String get syncRepairClockTitle => '检查本地时间';

  @override
  String get syncRepairClockBody => 'WebDAV 证书尚未生效。请检查此设备的时间和时区，然后等待自动同步重试。';

  @override
  String get syncRepairTrustCertificateTitle => '信任 WebDAV 证书？';

  @override
  String get syncRepairTrustCertificateBody =>
      'WebDAV 服务器使用不受信任的证书。保存对此端点的信任前，请核对指纹。';

  @override
  String get syncRepairRemoteRebuildTitle => '修复远程同步？';

  @override
  String get syncRepairRemoteRebuildBody =>
      '远程清单或记录对象不完整或已损坏。Serlink 可以用本地加密记录重建它们。';

  @override
  String get syncRepairInitializeRemoteTitle => '初始化远程同步？';

  @override
  String get syncRepairInitializeRemoteBody =>
      '远程位置没有 Serlink 清单。Serlink 可以用此加密保险库创建一个。';

  @override
  String get syncRepairReplaceRemoteTitle => '替换远程保险库？';

  @override
  String get syncRepairReplaceRemoteBody =>
      '远程位置属于另一个保险库。替换会用此加密保险库覆盖那个远程 Serlink 同步集。';

  @override
  String get syncRepairRemoteVaultMismatchTitle => '远程数据属于另一个保险库';

  @override
  String get syncRepairRemoteVaultMismatchBody =>
      '远程同步数据属于另一个保险库。你可以选择用远程保险库恢复本机，或用本机保险库替换远程数据。';

  @override
  String get syncICloudRemoteVaultMismatchBody =>
      'iCloud 中已包含另一个 Serlink 保险库的同步数据。你可以用 iCloud 保险库恢复本机，或用本机保险库替换 iCloud 数据。';

  @override
  String get syncRemoteVaultMismatchLockedBody =>
      '远程同步位置已包含另一个 Serlink 保险库。如果要用本机替换远程数据，请先解锁本机保险库，或现在直接用远程保险库恢复本机。';

  @override
  String get syncRepairRestoreLocalTitle => '恢复本地同步数据？';

  @override
  String get syncRepairRestoreLocalBody =>
      '本地保险库数据需要先恢复，才能重建远程同步。Serlink 可以从当前远程同步集恢复本地加密记录。';

  @override
  String get syncRemoteRepaired => '远程同步已修复';

  @override
  String get syncWebDavCertificateTrustSaved => 'WebDAV 证书信任已保存';

  @override
  String get syncErrorVaultDataMissing => '同步所需的保险库数据在本机缺失。';

  @override
  String get syncErrorRemoteDataUnreadable => '无法读取云端同步数据。';

  @override
  String get syncErrorRemoteDataMissing => '云端同步数据缺失。';

  @override
  String get syncErrorRemoteWrongVault => '云端同步数据属于另一个保险库。';

  @override
  String get syncErrorRemoteDataInvalid => '云端同步数据无效或已损坏。';

  @override
  String get syncErrorRemoteDataMismatch => '云端同步数据与其内容不一致。';

  @override
  String get syncErrorRemoteVersionUnsupported =>
      '云端同步数据由更新版本的 Serlink 写入。请更新 Serlink 后再同步，或在此设备上关闭同步。';

  @override
  String get syncErrorRemoteVaultDataMissing => '云端保险库数据缺失。';

  @override
  String get syncErrorRemoteVaultDataInvalid => '云端保险库数据无效或已损坏。';

  @override
  String get syncErrorRemoteResetMarkerInvalid => '云端保险库的重置标记无效。';

  @override
  String get syncErrorRemoteChanged => '同步过程中云端数据发生了变化。';

  @override
  String get syncErrorRemoteVaultReset => '云端保险库已被重置。';

  @override
  String get syncErrorNoConflictsSelected => '未选择要合并的同步冲突。';

  @override
  String get syncErrorConflictRecordMissing => '冲突记录在本机上已不存在。';

  @override
  String get syncErrorVaultLocked => '请先解锁保险库再同步。';

  @override
  String get syncErrorLocalUnhealthy => '本机保险库数据需要先恢复，然后才能同步。';

  @override
  String get syncErrorProviderMissing => '未启用任何同步方式。';

  @override
  String get syncErrorStagedProviderInvalid => '暂存的同步提供方无效。';

  @override
  String get syncICloudEnabledSnack => 'iCloud 同步已启用';

  @override
  String get syncICloudPausedSnack => 'iCloud 同步已暂停';

  @override
  String get syncICloudRemoteVaultAdoptedSnack =>
      'iCloud 中已有 Serlink 保险库。请使用那个保险库的密码短语继续同步';

  @override
  String get syncICloudRemoteVaultAdoptedAfterInitializeSnack =>
      '已改用 iCloud 中已有的保险库，本次设置的密码未生效。请使用 iCloud 保险库的密码解锁';

  @override
  String get syncWebDavRemoteVaultAdoptedSnack => '已切换为远程保险库。请使用远程保险库的密码解锁';

  @override
  String get syncICloudUnavailableError => 'iCloud 同步不可用。';

  @override
  String get syncICloudSetupFailedError => 'iCloud 同步设置失败。';

  @override
  String syncConflictsResolvedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '同步冲突已解决。已同步 $count 条加密记录',
      one: '同步冲突已解决。已同步 1 条加密记录',
    );
    return '$_temp0';
  }

  @override
  String get syncSettingsLoadFailed => '无法加载同步设置。';

  @override
  String syncLocalTimeLabel(String time) {
    return '本地时间：$time';
  }

  @override
  String syncEndpointLabel(String endpoint) {
    return '端点：$endpoint';
  }

  @override
  String syncValidFromLabel(String time) {
    return '生效时间：$time';
  }

  @override
  String syncValidUntilLabel(String time) {
    return '有效期至：$time';
  }

  @override
  String get doneAction => '完成';

  @override
  String get syncConflictsTitle => '同步冲突';

  @override
  String syncConflictsSubtitle(num count) {
    return '有 $count 条加密记录需要检查。';
  }

  @override
  String get syncReviewAction => '检查';

  @override
  String get syncUseRemoteAction => '使用远端';

  @override
  String get syncKeepLocalAction => '保留本地';

  @override
  String get syncUseRemoteTitle => '使用远端记录？';

  @override
  String get syncKeepLocalTitle => '保留本地记录？';

  @override
  String get syncUseRemoteBody => '同步前，远端加密记录会替换冲突的本地记录。';

  @override
  String get syncKeepLocalBody => '本地加密记录会覆盖冲突的远端记录。';

  @override
  String get syncPausedICloudSubtitle => '已暂停。加密记录会通过你的私有 iCloud 数据库同步。';

  @override
  String get syncEnabledStatus => '已启用';

  @override
  String get syncPausedStatus => '已暂停';

  @override
  String get syncWebDavNotConfiguredSubtitle => '未配置。仅同步加密清单和记录。';

  @override
  String get syncHttpAllowedStatus => '允许 HTTP';

  @override
  String get syncHttpsStatus => 'HTTPS';

  @override
  String get syncAutoSyncWaiting => '自动同步等待中';

  @override
  String get syncAutoSyncNeedsVault => '创建保险库后开始同步';

  @override
  String get syncAutoSyncNeedsUnlock => '解锁保险库以继续同步';

  @override
  String get syncAutoSyncReady => '自动同步就绪';

  @override
  String syncLastSynced(String time) {
    return '上次同步 $time';
  }

  @override
  String syncLastFailed(String time) {
    return '同步失败于 $time';
  }

  @override
  String get syncAutoSyncQueued => '自动同步已排队';

  @override
  String get syncSyncingAutomatically => '正在自动同步';

  @override
  String syncConflictCount(num count) {
    return '$count 个冲突';
  }

  @override
  String get syncAutoSyncFailed => '自动同步失败';

  @override
  String get saveAction => '保存';

  @override
  String get savingAction => '保存中';

  @override
  String get closeAction => '关闭';

  @override
  String get removeAction => '移除';

  @override
  String get importAction => '导入';

  @override
  String get deleteAction => '删除';

  @override
  String get renameAction => '重命名';

  @override
  String get skipAction => '跳过';

  @override
  String get pasteAction => '粘贴';

  @override
  String get confirmAction => '确认';

  @override
  String get denyAction => '拒绝';

  @override
  String get allowAction => '允许';

  @override
  String get applyAction => '应用';

  @override
  String get createAction => '创建';

  @override
  String get runAction => '运行';

  @override
  String get pauseAction => '暂停';

  @override
  String get resumeAction => '继续';

  @override
  String get retryAction => '重试';

  @override
  String get connectAction => '连接';

  @override
  String get chooseFolderAction => '选择文件夹';

  @override
  String get loadingSemantics => '正在加载';

  @override
  String get securityWebDavCertificateChangedTitle => 'WebDAV 证书已变更';

  @override
  String get securityTrustWebDavCertificateTitle => '信任 WebDAV 证书？';

  @override
  String get securityHostKeyChangedTitle => '主机密钥已变更';

  @override
  String get securityConfirmFingerprintTitle => '确认指纹';

  @override
  String securityAlgorithmLabel(String value) {
    return '算法：$value';
  }

  @override
  String securityPreviousLabel(String value) {
    return '之前：$value';
  }

  @override
  String securitySubjectLabel(String value) {
    return '主题：$value';
  }

  @override
  String securityIssuerLabel(String value) {
    return '签发者：$value';
  }

  @override
  String securityValidRangeLabel(String from, String to) {
    return '有效期：$from 至 $to';
  }

  @override
  String get securityCertificateClockWarning => '此证书尚未生效。信任前请检查此设备的时钟。';

  @override
  String get securityTrustOnceAction => '仅本次信任';

  @override
  String get securityTrustAndSaveAction => '信任并保存';

  @override
  String get securityEncryptedExport => '加密导出';

  @override
  String get securityUnencryptedExport => '未加密导出';

  @override
  String securitySensitiveFields(String fields) {
    return '敏感字段：$fields';
  }

  @override
  String get securityCannotBeUndone => '此操作无法撤销。';

  @override
  String get securityPasteMultipleLinesTitle => '粘贴多行？';

  @override
  String securityPasteMultipleLinesBody(num count) {
    return '$count 行将发送到当前终端。';
  }

  @override
  String get securityAgentAccessTitle => '代理访问请求';

  @override
  String securityAgentAccessBody(String client, String host) {
    return '$client 请求在 $host 上打开会话。';
  }

  @override
  String securityAgentAccessHostIdLabel(String id) {
    return '主机 ID：$id';
  }

  @override
  String get securityAgentAccessWarning =>
      '在退出 Serlink 或撤销授权前，代理可在此主机上新建会话、运行命令、读取终端输出、列出远程文件并下载文件。';

  @override
  String get securityAgentCommandTitle => '代理命令确认';

  @override
  String securityAgentCommandBody(String client, String host) {
    return '$client 请求在 $host 上运行命令。';
  }

  @override
  String securityAgentCommandRuleLabel(String rule) {
    return '标记原因：$rule';
  }

  @override
  String get securityAgentAllowOnceAction => '仅允许一次';

  @override
  String get securityAgentAllowSessionAction => '本次会话允许';

  @override
  String get hostEditTitle => '编辑主机';

  @override
  String get hostAddTitle => '添加主机';

  @override
  String get hostSectionConnection => '连接';

  @override
  String get hostSectionAuthentication => '认证';

  @override
  String get hostSectionStartup => '启动';

  @override
  String get hostRemoteSessionTitle => '远端会话';

  @override
  String get hostSectionRouting => '路由';

  @override
  String get hostSectionPortForwarding => '端口转发';

  @override
  String get hostDisplayNameLabel => '显示名称';

  @override
  String get hostDisplayNameOptionalLabel => '显示名称（可选）';

  @override
  String get hostDisplayNameHostnameHint => '与主机名一致';

  @override
  String get hostDisplayNameHostnameHelper => '留空则使用主机名。';

  @override
  String get hostHostnameLabel => '主机域名/IP';

  @override
  String get hostPortLabel => '端口';

  @override
  String get hostUsernameLabel => '用户名';

  @override
  String get hostWriteBackToSshConfigTitle => '写入 SSH config';

  @override
  String get hostWriteBackToSshConfigNoPermissionTooltip =>
      '无法写入 ~/.ssh，请检查文件夹权限';

  @override
  String get hostStartupCommandsLabel => '启动命令';

  @override
  String get hostRemoteSessionEnableTitle => '关联到 tmux/screen';

  @override
  String get hostRemoteSessionManagerAuto => '自动';

  @override
  String get hostRemoteSessionManagerTmux => 'tmux';

  @override
  String get hostRemoteSessionManagerScreen => 'screen';

  @override
  String get hostRemoteSessionNameLabel => '会话名称';

  @override
  String get hostRemoteSessionCreateIfMissing => '不存在时创建';

  @override
  String get hostRemoteSessionFallbackToShell => '不可用时进入 shell';

  @override
  String get hostTagsLabel => '标签';

  @override
  String get hostGroupLabel => '分组';

  @override
  String get hostGroupNone => '不分组';

  @override
  String get hostGroupNew => '新建分组…';

  @override
  String get hostGroupAddToMenu => '添加到分组…';

  @override
  String get hostGroupNewHint => '分组名称';

  @override
  String get hostGroupCreateTitle => '新建分组';

  @override
  String get hostGroupNameRequired => '请输入有效的分组名称。';

  @override
  String get hostGroupNameExists => '该分组名称已存在。';

  @override
  String get hostGroupSaveFailed => '无法创建分组。';

  @override
  String get hostGroupLoadFailed => '无法加载分组。';

  @override
  String get hostGroupMoveFailed => '无法将主机移入分组';

  @override
  String get hostsUngroupedGroup => '未分组';

  @override
  String get hostStartFolderLabel => '起始文件夹';

  @override
  String get hostPrivateKeyLabel => '私钥';

  @override
  String get hostImportPrivateKeyTooltip => '导入私钥';

  @override
  String get credentialImportPrivateKeyAction => '从文件导入';

  @override
  String get credentialPrivateKeyFileHint => '选择私钥文件，避免私钥经过剪贴板。';

  @override
  String get credentialPrivateKeyLoaded => '私钥已载入';

  @override
  String get credentialPastePrivateKeyAction => '手动输入或粘贴';

  @override
  String get credentialHidePrivateKeyInputAction => '收起私钥输入';

  @override
  String get credentialPrivateKeyImportFailed => '无法读取私钥文件，请选择非空的 UTF-8 文本文件。';

  @override
  String get hostKeyPassphraseLabel => '密钥密码短语';

  @override
  String get hostAdvancedConnectionTitle => '连接选项';

  @override
  String get hostPortForwardingLocalHint => '每次启动 SSH 会话时启动这些本地转发。';

  @override
  String get hostPortForwardingRemoteHint => '每次启动 SSH 会话时启动这些远程转发。';

  @override
  String get hostPortForwardingDynamicHint => '每次启动 SSH 会话时启动这些 SOCKS 代理。';

  @override
  String get hostTimeoutLabel => '超时（秒）';

  @override
  String get hostKeepaliveLabel => '保活（秒）';

  @override
  String get hostAutoReconnectLabel => '自动重连';

  @override
  String get hostBackoffLabel => '退避（秒）';

  @override
  String get hostAuthPasswordSegment => '密码';

  @override
  String get hostAuthKeySegment => '密钥';

  @override
  String get hostAuthAgentSegment => '代理';

  @override
  String get hostAuthSavedSegment => '已保存';

  @override
  String get hostPasswordLabel => '密码';

  @override
  String get hostShowPasswordTooltip => '显示密码';

  @override
  String get hostHidePasswordTooltip => '隐藏密码';

  @override
  String get hostSshAgentNote =>
      '私钥保留在 SSH Agent 中。可使用系统 Agent，或填写兼容 Agent 的连接端点。';

  @override
  String get agentProviderOptionsTooltip => 'SSH Agent 选项';

  @override
  String get agentProviderLabel => 'SSH Agent';

  @override
  String get agentChooseProviderHint => '查找并选择本机可用的 SSH Agent';

  @override
  String get agentManualEndpointAction => '自定义端点';

  @override
  String get agentHideEndpointAction => '收起自定义端点';

  @override
  String get agentRefreshProvidersAction => '重新查找';

  @override
  String get agentFindEndpointAction => '自动查找 SSH Agent';

  @override
  String get agentChooseEndpointTitle => '选择 SSH Agent';

  @override
  String get agentSystemTitle => '系统 Agent';

  @override
  String get agentLocalTitle => '本地 Agent';

  @override
  String get agentDiscoveryEmptyMessage =>
      '未找到可用的 SSH Agent。请启动兼容的 Agent，或手动填写端点。';

  @override
  String agentDiscoveredKeysCount(int count) {
    return '$count 把密钥';
  }

  @override
  String get sshAuthAgentAmbiguousMessage =>
      '发现多个 SSH Agent，请在凭据中选择密钥或指定 Agent 端点。';

  @override
  String get agentAuthenticationKeyLabel => '认证密钥';

  @override
  String get agentAllKeysTitle => '全部可用密钥';

  @override
  String get agentAllKeysDescription => '连接时使用 Agent 提供的可用密钥。';

  @override
  String get agentSearchKeysHint => '搜索名称或指纹';

  @override
  String get agentNoMatchingKeysMessage => '没有匹配的密钥。';

  @override
  String get agentChooseKeyAction => '选择密钥';

  @override
  String get agentChangeKeyAction => '更换密钥';

  @override
  String get agentKeyOptionsTooltip => '更多密钥选项';

  @override
  String get agentEnterPublicKeyAction => '手动输入公钥';

  @override
  String get agentHidePublicKeyInputAction => '收起公钥输入';

  @override
  String get agentSelectKeyAction => '从 Agent 选择密钥';

  @override
  String get agentPublicKeySelected => '已选择公钥';

  @override
  String get agentUseAllKeysAction => '使用 Agent 中的全部密钥';

  @override
  String get agentSocketLabel => 'Agent 端点（可选）';

  @override
  String get agentSocketHint => 'Unix socket 路径或本地 OpenSSH 命名管道';

  @override
  String get agentPublicKeyLabel => '公钥（可选）';

  @override
  String get agentPublicKeyHint => '选择公钥后，仅使用 Agent 中与之匹配的密钥。';

  @override
  String get agentImportPublicKeyAction => '选择公钥文件';

  @override
  String get agentPublicKeyImportFailed => '无法从此文件读取公钥。';

  @override
  String get agentHardwareKeyNote =>
      '请先将硬件密钥加载到兼容 SSH Agent 中（OpenSSH FIDO2 或智能卡 / PKCS#11）。设备访问、触摸和 PIN 验证由 Agent 处理。';

  @override
  String get hostNoSavedCredentials => '还没有可用的已保存凭据。';

  @override
  String get hostCredentialsHeading => '凭据';

  @override
  String get hostEditCredentialTooltip => '编辑凭据';

  @override
  String get hostOtherCredentialsTitle => '其他凭据';

  @override
  String get hostCredentialSearchHint => '搜索名称、用户名或类型';

  @override
  String get hostCredentialMatchesSelected => '匹配的凭据均已选中';

  @override
  String get hostCredentialOptionalNote => '你可以先保存不带凭据的主机，稍后再添加。';

  @override
  String get hostJumpHostsHeading => '跳板主机';

  @override
  String get hostDirectConnection => '直接连接';

  @override
  String get hostAddJumpHost => '添加跳板主机';

  @override
  String get hostMoveJumpUp => '上移';

  @override
  String get hostMoveJumpDown => '下移';

  @override
  String get hostPortNumberError => '端口必须是数字。';

  @override
  String get hostSaveFailed => '无法保存主机。';

  @override
  String get hostConfigurationLoadFailed => '无法加载主机配置。';

  @override
  String get hostConnectionSettingsWholeNumbers => '连接设置必须是整数。';

  @override
  String get identityKindPassword => '密码';

  @override
  String get identityKindPrivateKey => '私钥';

  @override
  String get identityKindKeyboard => '键盘交互';

  @override
  String get identityKindCertificate => '证书';

  @override
  String get identityKindSshAgent => 'SSH Agent';

  @override
  String get identityKindHardwareKey => '硬件密钥';

  @override
  String identityUserLabel(String username) {
    return '用户 $username';
  }

  @override
  String identityPrincipalLabel(String principal) {
    return '主体 $principal';
  }

  @override
  String get snippetInsertTooltip => '插入到当前终端';

  @override
  String get snippetRunTooltip => '在当前终端运行';

  @override
  String get snippetEditTooltip => '编辑片段';

  @override
  String get snippetDeleteTooltip => '删除片段';

  @override
  String get snippetDialogEditTitle => '编辑片段';

  @override
  String get snippetDialogAddTitle => '添加片段';

  @override
  String get snippetNameLabel => '名称';

  @override
  String get snippetNamePlaceholder => '例如：重启 nginx';

  @override
  String get snippetCommandLabel => '命令';

  @override
  String get snippetCommandPlaceholder => '例如：sudo systemctl restart nginx';

  @override
  String get snippetTagsLabel => '标签';

  @override
  String get snippetConfirmBeforeRun => '运行前确认';

  @override
  String get snippetCollapseEditorTooltip => '显示片段信息';

  @override
  String get snippetEditorKeysHint => '用 Tab 和 Shift+Tab 调整缩进，按 Esc 跳到下一项';

  @override
  String snippetCursorPosition(int line, int column) {
    return '第 $line 行，第 $column 列';
  }

  @override
  String get snippetDiscardTitle => '放弃更改？';

  @override
  String get snippetDiscardBody => '此片段的更改尚未保存。';

  @override
  String get snippetDiscardAction => '放弃更改';

  @override
  String get snippetExpandEditorTooltip => '放大编辑器';

  @override
  String get snippetAddTagsHint => '添加标签';

  @override
  String get snippetAddTagHint => '添加标签';

  @override
  String get snippetRemoveTagTooltip => '移除标签';

  @override
  String get snippetRunTitle => '运行片段？';

  @override
  String get snippetDeleteTitle => '删除片段？';

  @override
  String get snippetSaveFailed => '无法保存片段。';

  @override
  String get snippetErrorNameRequired => '请输入片段名称。';

  @override
  String get snippetErrorCommandRequired => '请输入要保存的命令。';

  @override
  String get snippetErrorNotFound => '该片段已不存在。';

  @override
  String get snippetSentSnack => '片段已发送到终端';

  @override
  String get snippetInsertedSnack => '片段已插入终端';

  @override
  String get snippetNoTerminalSnack => '请先打开已连接的终端标签';

  @override
  String get snippetDeletedSnack => '片段已删除';

  @override
  String get snippetDeleteFailedSnack => '无法删除片段';

  @override
  String get syncDevicesDialogTitle => '同步设备';

  @override
  String syncDeviceRemoveTitle(String name) {
    return '移除 $name？';
  }

  @override
  String get syncDeviceRemoveBody => '这会从此保险库中移除加密同步设备记录。';

  @override
  String get syncDeviceRemovedSnack => '同步设备已移除';

  @override
  String get syncDeviceRemoveFailedSnack => '无法移除同步设备';

  @override
  String get syncDeviceResetTitle => '重置同步设备？';

  @override
  String get syncDeviceResetBody =>
      '这会从加密同步中移除当前设备注册，并创建新的本地设备身份。其他设备会看到旧设备已被移除。';

  @override
  String get syncDeviceResetSnack => '同步设备已重置。下次同步时会创建新的注册';

  @override
  String get syncDeviceResetFailedSnack => '无法重置同步设备';

  @override
  String get syncDevicesEmptyTitle => '还没有同步设备';

  @override
  String get syncDevicesEmptyBody => '首次加密同步成功后，此设备会显示在这里。';

  @override
  String get syncDeviceRemoveTooltip => '移除设备';

  @override
  String get syncDevicesWillRegister => '此设备将在首次同步时注册。';

  @override
  String syncDeviceSingleSubtitle(String name) {
    return '$name 已注册用于加密同步。';
  }

  @override
  String syncDevicesRegisteredSubtitle(num count) {
    return '$count 台设备已注册。';
  }

  @override
  String syncDevicesMultipleSubtitle(num count, String name) {
    return '$count 台设备已注册。最后写入者：$name。';
  }

  @override
  String syncDeviceThisDevice(String name) {
    return '$name（此设备）';
  }

  @override
  String syncDeviceSubtitle(String platform, String time) {
    return '$platform / 上次出现 $time';
  }

  @override
  String get webDavSyncTitle => 'WebDAV 同步';

  @override
  String get webDavEndpointLabel => '端点';

  @override
  String get webDavEndpointHint => 'https://example.com/webdav';

  @override
  String get webDavUsernameLabel => '用户名';

  @override
  String get webDavPasswordLabel => '密码';

  @override
  String get webDavPasswordKeepLabel => '密码（留空则保留）';

  @override
  String get webDavBasePathLabel => '基础路径';

  @override
  String get webDavEnableTitle => '启用 WebDAV 同步';

  @override
  String get webDavAllowHttpTitle => '允许 HTTP 端点';

  @override
  String get webDavEnableMobileLabel => '启用同步';

  @override
  String get webDavAllowHttpMobileLabel => '允许 HTTP';

  @override
  String get webDavUseHttpTitle => '使用 HTTP WebDAV？';

  @override
  String get webDavUseHttpBody => 'HTTP 同步可能在传输中暴露元数据和凭据。仅应在可信的本地测试服务器上使用。';

  @override
  String get webDavAllowHttpAction => '允许 HTTP';

  @override
  String get webDavSavedSnack => 'WebDAV 同步设置已保存';

  @override
  String get webDavRemoveTitle => '移除 WebDAV 同步？';

  @override
  String get webDavRemoveBody => '这会移除本地 WebDAV 配置和保存的密码。';

  @override
  String get webDavRemovedSnack => 'WebDAV 同步设置已移除';

  @override
  String get webDavRemoteVaultMismatchTitle => '远程已有另一个 Serlink 保险库';

  @override
  String get webDavRemoteVaultMismatchBody =>
      '该 WebDAV 位置已包含另一个 Serlink 保险库的同步数据。你可以用本机保险库替换远程数据，或用远程保险库恢复本机。';

  @override
  String get webDavReplaceRemoteAction => '保留本机数据并替换远程';

  @override
  String get webDavRestoreFromRemoteAction => '用远程保险库恢复本机';

  @override
  String get webDavReplaceRemoteConfirmTitle => '替换远程保险库？';

  @override
  String get webDavReplaceRemoteConfirmBody =>
      '远程的 Serlink 同步数据将被本机保险库覆盖，此操作无法撤销。';

  @override
  String get webDavRestoreFromRemoteConfirmTitle => '用远程保险库恢复本机？';

  @override
  String get webDavRestoreFromRemoteConfirmBody =>
      '本机当前的保险库数据将被远程保险库替换，本机会随即锁定。请使用远程保险库的密码解锁。操作前会先创建本地备份。';

  @override
  String get credentialsDialogTitle => '凭据';

  @override
  String get credentialsEmptyTitle => '没有保存的凭据';

  @override
  String get credentialsEmptyBody => '导入的密码、私钥、证书和身份元数据会显示在这里。';

  @override
  String get credentialsEditTooltip => '编辑凭据';

  @override
  String get credentialsDeleteTooltip => '删除凭据';

  @override
  String get credentialUpdatedSnack => '凭据已更新';

  @override
  String get credentialDeleteTitle => '删除凭据？';

  @override
  String get credentialDeleteBody => '这会移除凭据及其加密密钥材料。';

  @override
  String credentialDeleteLinkedBody(String hosts) {
    return '此凭据仍关联到：$hosts。请先移除这些主机关联后再删除。';
  }

  @override
  String get credentialDeletedSnack => '凭据已删除';

  @override
  String get credentialDeleteFailedSnack => '无法删除凭据';

  @override
  String get credentialAddedSnack => '凭据已添加';

  @override
  String get credentialGenerateKeyAction => '生成密钥对';

  @override
  String get credentialGeneratedPublicKeyLabel => '公钥';

  @override
  String get credentialGeneratedPublicKeyNote =>
      '将此公钥添加到服务器的 authorized_keys。私钥已加密保存在保险库中。';

  @override
  String get credentialCopyPublicKeyTooltip => '复制公钥';

  @override
  String get credentialPublicKeyCopiedSnack => '已复制公钥';

  @override
  String get credentialKeyGenerationFailed => '密钥生成失败。';

  @override
  String get knownHostsDialogTitle => '已知主机';

  @override
  String get knownHostsEmptyTitle => '没有受信任的指纹';

  @override
  String get knownHostsEmptyBody => '连接确认时接受的主机指纹会显示在这里。';

  @override
  String get knownHostDeleteTooltip => '删除已知主机';

  @override
  String get knownHostDeleteTitle => '删除已知主机？';

  @override
  String knownHostDeleteBody(String host) {
    return '这会移除 $host 保存的指纹。下次连接时需要再次确认。';
  }

  @override
  String get knownHostDeletedSnack => '已知主机已删除';

  @override
  String get knownHostDeleteFailedSnack => '无法删除已知主机';

  @override
  String get startAction => '开始';

  @override
  String get stopAction => '停止';

  @override
  String get uploadAction => '上传';

  @override
  String get downloadAction => '下载';

  @override
  String get moveAction => '移动';

  @override
  String get replaceAction => '替换';

  @override
  String get mergeAction => '合并';

  @override
  String get copiedAction => '已复制';

  @override
  String get clearAllAction => '全部清除';

  @override
  String get selectAllAction => '全选';

  @override
  String get restartAction => '重新启动';

  @override
  String get reconnectAction => '重新连接';

  @override
  String get windowCloseActiveTerminalsTitle => '关闭活动终端？';

  @override
  String windowCloseActiveTerminalsBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '仍有 $count 个终端窗格在运行。关闭此窗口会断开它们。',
      one: '仍有 1 个终端窗格在运行。关闭此窗口会断开它。',
    );
    return '$_temp0';
  }

  @override
  String get windowCloseWindowAction => '关闭窗口';

  @override
  String get windowCloseLabel => '关闭窗口';

  @override
  String get windowMinimizeLabel => '最小化窗口';

  @override
  String get windowZoomLabel => '缩放窗口';

  @override
  String get hostEditMenu => '编辑主机';

  @override
  String get hostDuplicateMenu => '复制会话';

  @override
  String get hostDuplicateTitle => '复制会话';

  @override
  String get hostDeleteMenu => '删除主机';

  @override
  String get hostTerminalAction => '终端';

  @override
  String get hostSftpAction => 'SFTP';

  @override
  String get hostTrustTrusted => '已信任';

  @override
  String get hostTrustVerify => '待验证';

  @override
  String get hostTrustChanged => '已变更';

  @override
  String get tabsCloseTooltip => '关闭标签页';

  @override
  String get tabsNewConnectionTooltip => '新建连接';

  @override
  String get terminalToolbarMoreActionsTooltip => '更多终端操作';

  @override
  String get localShellInactive => '本地 shell 未运行';

  @override
  String get connectionInactive => '连接未激活';

  @override
  String get sessionDisconnectedMessage => '连接已中断，重新连接会启动新的会话';

  @override
  String get connectionFailedMessage => '连接失败';

  @override
  String get connectionProfileVaultLockedMessage => '请先解锁保险库，再启动新的连接';

  @override
  String get connectionProfileNotFoundMessage => '找不到连接配置';

  @override
  String get connectionProfileHostNotFoundMessage => '找不到主机';

  @override
  String get connectionProfileIdentityNotFoundMessage => '找不到身份';

  @override
  String get connectionProfileNoAuthMethodsMessage => '此主机尚未配置身份';

  @override
  String get connectionProfileJumpChainTooDeepMessage => '跳板主机链路跳数过多';

  @override
  String get connectionProfileJumpCycleMessage => '跳板主机链路存在循环';

  @override
  String get connectionProfileSshAgentUnsupportedMessage =>
      '此平台不可用 SSH agent 认证';

  @override
  String get connectionProfileHardwareKeyUnsupportedMessage => '此平台不可用硬件密钥认证';

  @override
  String get connectionProfileIdentitySecretMissingMessage => '身份未关联密钥记录';

  @override
  String get connectionProfileSecretNotFoundMessage => '找不到密钥记录';

  @override
  String get connectionProfilePasswordMissingMessage => '身份不包含密码';

  @override
  String get connectionProfilePrivateKeyMissingMessage => '身份不包含私钥';

  @override
  String get connectionProfileCertificateMissingMessage => '身份不包含 OpenSSH 证书';

  @override
  String get sshAuthAgentUnavailableMessage => 'SSH agent 不可用';

  @override
  String get sshAuthHardwareKeyUnsupportedMessage => '硬件安全密钥认证需要平台支持';

  @override
  String get sshAuthAgentEmptyMessage => 'SSH agent 中没有已加载的身份';

  @override
  String get sshAuthEmptyMessage => '连接配置不包含受支持的认证方式';

  @override
  String get sshAuthCertificateInvalidMessage => 'OpenSSH 证书内容无效';

  @override
  String get sshAgentSignRejectedMessage =>
      'SSH Agent 拒绝了签名请求，请在密码管理器或 SSH Agent 中批准该请求后重试';

  @override
  String get sshAgentSignTimedOutMessage =>
      'SSH Agent 在批准前关闭了签名请求（可能是密码管理器未解锁或授权超时），请在密码管理器或 SSH Agent 中解锁或批准后重试';

  @override
  String get sshAgentSignCancelledMessage => '已取消 SSH Agent 签名请求';

  @override
  String get sshAuthenticationFailedMessage => 'SSH 认证失败';

  @override
  String get sshHostKeyRejectedMessage => 'SSH 主机密钥验证失败';

  @override
  String get sshConnectionTimeoutMessage => '连接超时';

  @override
  String get sshAgentApprovalNoticeTitle => '需要批准 SSH 密钥签名';

  @override
  String sshAgentApprovalNoticeBody(String host) {
    return '请在密码管理器或 SSH Agent 中批准签名请求以连接 $host';
  }

  @override
  String get localTerminalExitedMessage => '本地 shell 已退出，重新启动会打开新的 shell';

  @override
  String get localTerminalFailedMessage => '本地终端失败';

  @override
  String get localTerminalShellMissingMessage => '找不到本地 shell 可执行文件';

  @override
  String get localTerminalStartFailedMessage => '无法启动本地终端';

  @override
  String get localShellTitle => '本地 Shell';

  @override
  String get terminalSearchTooltip => '搜索终端';

  @override
  String get terminalOpenSftpTooltip => '打开 SFTP 标签页';

  @override
  String get terminalSplitRightTooltip => '向右拆分';

  @override
  String get terminalSplitDownTooltip => '向下拆分';

  @override
  String get terminalClosePaneTooltip => '关闭窗格';

  @override
  String terminalPaneSessionLabel(int index) {
    return '会话 $index';
  }

  @override
  String get terminalSettingsTitle => '终端设置';

  @override
  String get terminalForwardingUpdating => '正在更新端口转发';

  @override
  String get terminalForwardingManage => '管理端口转发';

  @override
  String terminalForwardingManageActive(num count) {
    return '管理端口转发（$count 个活动）';
  }

  @override
  String get terminalNoSearchResults => '无结果';

  @override
  String get terminalPreviousMatchTooltip => '上一个匹配';

  @override
  String get terminalNextMatchTooltip => '下一个匹配';

  @override
  String get terminalCloseSearchTooltip => '关闭搜索';

  @override
  String get terminalAppearanceSection => '外观';

  @override
  String get terminalDarkThemeLabel => '深色模式主题';

  @override
  String get terminalLightThemeLabel => '浅色模式主题';

  @override
  String get terminalLayoutSection => '布局';

  @override
  String get terminalFontSizeLabel => '字号';

  @override
  String get terminalLineHeightLabel => '行高';

  @override
  String get terminalScrollbackLabel => '回滚行数';

  @override
  String get terminalSaveForHostAction => '为主机保存';

  @override
  String get terminalUseGlobalAction => '使用全局';

  @override
  String get terminalFontLabel => '字体';

  @override
  String get terminalBundledFont => '内置';

  @override
  String get terminalSearchFontsHint => '搜索字体';

  @override
  String get terminalSelectFontHint => '选择字体';

  @override
  String get terminalCustomFamilyLabel => '自定义字体族';

  @override
  String get terminalCustomFamilyHelper =>
      '输入已安装的字体族，然后应用。普通字体的 Nerd Font 图标自动使用内置字体。';

  @override
  String get terminalCustomFamilyHint => '例如 JetBrains Mono';

  @override
  String get terminalApplyCustomFontTooltip => '应用自定义字体';

  @override
  String get terminalScanningFonts => '正在扫描字体';

  @override
  String get terminalNerdFontReady => 'Nerd Font 已就绪';

  @override
  String get terminalNoNerdFont => '没有 Nerd Font';

  @override
  String get terminalLifecycleRunning => '运行中';

  @override
  String get terminalLifecycleStarting => '正在启动';

  @override
  String get terminalLifecycleExited => '已退出';

  @override
  String get terminalCopyRequestTitle => '要复制此终端发来的文本吗？';

  @override
  String get terminalCopyFailed => '无法复制终端文本。';

  @override
  String get terminalPasteFailed => '无法粘贴到终端。';

  @override
  String get terminalLifecycleFailed => '失败';

  @override
  String get terminalLifecycleStopping => '正在停止';

  @override
  String get terminalLifecycleConnected => '已连接';

  @override
  String get terminalLifecycleConnecting => '正在连接';

  @override
  String get terminalLifecycleReconnecting => '正在重连';

  @override
  String get terminalLifecycleDisconnected => '已断开';

  @override
  String get terminalLifecyclePreparing => '准备中';

  @override
  String get terminalLifecycleVerifying => '验证中';

  @override
  String get terminalLifecycleAuthenticating => '认证中';

  @override
  String get terminalLifecycleDisconnecting => '正在断开';

  @override
  String get terminalLifecycleIdle => '空闲';

  @override
  String get forwardingDialogTitle => '端口转发';

  @override
  String get forwardingLocalTitle => '本地';

  @override
  String get forwardingLocalSubtitle => '在此设备上暴露远程服务。';

  @override
  String get forwardingRemoteTitle => '远程';

  @override
  String get forwardingRemoteSubtitle => '在远程主机上暴露本地服务。';

  @override
  String get forwardingSocksTitle => 'SOCKS 代理';

  @override
  String get forwardingSocksSubtitle => '为此 SSH 会话启动本地动态代理。';

  @override
  String get forwardingLocalPortLabel => '本地端口';

  @override
  String get forwardingRemoteHostLabel => '远程主机';

  @override
  String get forwardingRemotePortLabel => '远程端口';

  @override
  String get forwardingBindHostLabel => '绑定主机';

  @override
  String get forwardingBindPortLabel => '绑定端口';

  @override
  String get forwardingLocalHostLabel => '本地主机';

  @override
  String get forwardingLocalValidationError => '端口必须为 1-65535，且远程主机必填。';

  @override
  String get forwardingRemoteValidationError => '绑定主机、本地主机和端口必须有效。';

  @override
  String get forwardingDynamicValidationError => '绑定主机和端口必须有效。';

  @override
  String get forwardingLocalStartedSnack => '本地端口转发已启动';

  @override
  String get forwardingLocalStartFailedSnack => '无法启动本地端口转发';

  @override
  String get forwardingLocalStoppedSnack => '本地端口转发已停止';

  @override
  String get forwardingLocalStopFailedSnack => '无法停止本地端口转发';

  @override
  String get forwardingRemoteStartedSnack => '远程端口转发已启动';

  @override
  String get forwardingRemoteStartFailedSnack => '无法启动远程端口转发';

  @override
  String get forwardingRemoteStoppedSnack => '远程端口转发已停止';

  @override
  String get forwardingRemoteStopFailedSnack => '无法停止远程端口转发';

  @override
  String get forwardingSocksStartedSnack => 'SOCKS 代理已启动';

  @override
  String get forwardingSocksStartFailedSnack => '无法启动 SOCKS 代理';

  @override
  String get forwardingSocksStoppedSnack => 'SOCKS 代理已停止';

  @override
  String get forwardingSocksStopFailedSnack => '无法停止 SOCKS 代理';

  @override
  String get vaultCreateTitle => '创建保险库';

  @override
  String get vaultUnlockTitle => '解锁保险库';

  @override
  String get vaultCreateSubtitle => '用强密码短语加密主机和密钥。';

  @override
  String get vaultUnlockSubtitle => '输入密码以解密工作区。';

  @override
  String get vaultNewPassphraseLabel => '新密码短语';

  @override
  String get vaultPassphraseLabel => '密码';

  @override
  String get vaultCreateAction => '创建保险库';

  @override
  String get vaultCreateICloudVaultExistsTitle => '检测到 iCloud 中已有保险库';

  @override
  String get vaultCreateICloudVaultExistsBody =>
      '你可以恢复已有的保险库（用它的密码解锁），或创建全新保险库。创建新保险库将替换 iCloud 中保存的同步数据。';

  @override
  String get vaultCreateRestoreICloudVaultAction => '恢复 iCloud 保险库';

  @override
  String get vaultCreateNewAnywayAction => '仍要创建新保险库';

  @override
  String get vaultCreateReplaceICloudConfirmTitle => '替换 iCloud 同步数据？';

  @override
  String get vaultCreateReplaceICloudConfirmBody =>
      '新保险库将替换 iCloud 中已有的 Serlink 同步数据，此操作无法撤销。';

  @override
  String get vaultUnlockAction => '解锁';

  @override
  String get vaultUnlockWithDeviceAction => '使用生物识别';

  @override
  String get vaultUseRecoveryCodeAction => '使用恢复码';

  @override
  String get vaultPassphraseRequired => '请输入保险库密码以继续。';

  @override
  String get vaultInvalidPassphraseError => '密码无法解锁保险库。';

  @override
  String get vaultBackupMissingVaultError => '请先创建或解锁保险库，再导出备份。';

  @override
  String vaultOperationFailedError(String detail) {
    return '保险库操作失败：$detail';
  }

  @override
  String vaultRecoveryFailedError(String detail) {
    return '保险库恢复失败：$detail';
  }

  @override
  String get vaultDatabaseUnreadableError => '无法读取或恢复本机 Serlink 数据库。';

  @override
  String get appProfileLockedError => '此 Serlink 配置文件已在另一个窗口中打开。';

  @override
  String get vaultInvalidRecoveryKeyError => '恢复密钥无法解锁保险库。';

  @override
  String get vaultInvalidRecoveryKeyFormatError => '不支持该恢复密钥格式。';

  @override
  String get vaultLocalUnlockNotEnabledError => '此设备尚未启用生物识别解锁。';

  @override
  String get vaultLocalUnlockFailedError => '生物识别解锁失败，请使用保险库密码。';

  @override
  String get vaultLocalUnlockUnavailableError => '此设备不可用生物识别。';

  @override
  String get vaultEmptyPassphraseError => '保险库密码短语不能为空。';

  @override
  String get vaultRecoveryKeyTitle => '恢复密钥';

  @override
  String get vaultRecoveryKeySaveInstruction => '继续前请保存此密钥。';

  @override
  String get vaultRecoveryKeyWarningTitle => '立即保存此密钥';

  @override
  String get vaultRecoveryKeyWarningBody => '此密钥只会显示一次。若丢失，Serlink 无法为你找回。';

  @override
  String get vaultCopyRecoveryKeyAction => '复制恢复密钥';

  @override
  String get vaultRecoveryKeySavedAction => '我已保存';

  @override
  String get vaultRecoveryTitle => '保险库恢复';

  @override
  String get vaultRecoveryBody => '可使用保险库恢复工具。';

  @override
  String get vaultRecoveryLocalDataTitle => '本地保险库数据损坏';

  @override
  String get vaultRecoveryLocalDataBody => '本机保存的保险库数据无法读取，但通常可以从自动备份或备份文件恢复。';

  @override
  String get vaultRecoveryCloudSyncTitle => '云端同步数据需要修复';

  @override
  String get vaultRecoveryCloudSyncBody => '本机数据未受影响。请前往「设置 → 同步」修复云端同步数据。';

  @override
  String get vaultRecoveryRecordsDamagedTitle => '部分保险库记录损坏';

  @override
  String vaultRecoveryRecordsDamagedBody(num count) {
    return '$count 条加密记录无法读取。隔离这些记录后，可继续使用保险库中的其他数据。';
  }

  @override
  String get vaultRecoveryImportBackupAction => '导入备份文件';

  @override
  String get vaultRecoveryViewDetailsAction => '查看详情';

  @override
  String get vaultRecoveryHideDetailsAction => '收起详情';

  @override
  String get vaultRestoreLatestBackupAction => '从自动备份恢复';

  @override
  String get vaultQuarantineRecordsAction => '隔离损坏记录';

  @override
  String get vaultCorruptRecordsQuarantinedSnack => '损坏记录已隔离';

  @override
  String get vaultResetTitle => '重置保险库';

  @override
  String get vaultRecoveryCodeTitle => '恢复码';

  @override
  String get vaultResetSubtitle => '仅在无法用密码短语或恢复码解锁此保险库时重置。';

  @override
  String get vaultRecoveryCodeSubtitle => '输入恢复码以解锁此保险库。';

  @override
  String get vaultRecoveryCodeLabel => '恢复码';

  @override
  String get vaultRecoveryCodeHelper => '粘贴完整恢复码。';

  @override
  String get vaultResetVaultAction => '重置保险库';

  @override
  String get vaultResetPermanentlyAction => '永久重置保险库';

  @override
  String get vaultRecoveryCodeRequired => '请输入恢复码以继续。';

  @override
  String vaultResetTypePhraseError(String phrase) {
    return '输入 $phrase 以确认重置。';
  }

  @override
  String vaultResetTypePhraseLabel(String phrase) {
    return '输入 $phrase';
  }

  @override
  String get vaultResetPhraseHelper => '该短语区分大小写，重置时必填。';

  @override
  String get vaultResetWarningTitle => '此操作会永久影响此设备';

  @override
  String get vaultResetWarningRecords => '加密主机、身份、片段、传输历史、同步设置和恢复数据将被删除。';

  @override
  String get vaultResetWarningSyncedDevices =>
      '如果此保险库已同步，使用同一同步保险库的其他设备也会被重置并清空。';

  @override
  String get vaultResetWarningSecrets => '重置不会找回密码短语，也不会显示现有机密。';

  @override
  String get vaultResetWarningBackup => '继续前你需要备份或新的保险库。';

  @override
  String get credentialEditTitle => '编辑凭据';

  @override
  String get credentialAddTitle => '添加凭据';

  @override
  String get hostAddCredentialAction => '添加凭据';

  @override
  String get credentialLoadingSecretSemantics => '正在加载凭据机密';

  @override
  String get credentialNameLabel => '凭据名称';

  @override
  String get credentialUsernameHintLabel => '用户名';

  @override
  String get credentialPasswordLabel => '密码';

  @override
  String get credentialKeyboardResponsesLabel => '键盘交互响应';

  @override
  String get credentialKeyboardResponsesHelper => '每行一个响应。';

  @override
  String get credentialNoSecretMaterial => '此凭据没有保存的机密材料。';

  @override
  String get credentialSecretLoadFailed => '无法加载凭据机密。';

  @override
  String get credentialSaveFailed => '无法保存凭据。';

  @override
  String get credentialSshPrivateKeyTypeLabel => 'SSH 私钥';

  @override
  String get credentialOpenSshCertificateTypeLabel => 'OpenSSH 证书';

  @override
  String get credentialCertificateLabel => '证书';

  @override
  String get credentialImportCertificateTooltip => '导入证书';

  @override
  String get syncConflictReviewDialogTitle => '查看同步冲突';

  @override
  String get syncConflictApplying => '正在应用';

  @override
  String get syncConflictApplyMergeAction => '应用合并';

  @override
  String get syncConflictLocalLabel => '本地';

  @override
  String get syncConflictRemoteLabel => '远程';

  @override
  String get syncConflictUnsupportedBody => '此记录类型当前需要整条记录解决。请对该冲突使用已有的本地或远程操作';

  @override
  String syncConflictFieldCount(num count) {
    return '$count 个字段存在差异';
  }

  @override
  String get sftpParentFolderTooltip => '前往上级文件夹';

  @override
  String get sftpSearchPlaceholder => '搜索文件';

  @override
  String get sftpHideHiddenFilesTooltip => '隐藏隐藏文件';

  @override
  String get sftpShowHiddenFilesTooltip => '显示隐藏文件';

  @override
  String get sftpOpenTerminalTooltip => '打开终端标签页';

  @override
  String get sftpUploadFileAction => '上传文件';

  @override
  String get sftpUploadFolderAction => '上传文件夹';

  @override
  String get sftpNewFolderTooltip => '新建文件夹';

  @override
  String get sftpRefreshTooltip => '刷新';

  @override
  String get sftpWaitingTitle => 'SFTP';

  @override
  String get sftpWaitingBody => '正在等待 SFTP 连接。';

  @override
  String get sftpStartFolderTitle => 'SFTP 起始文件夹';

  @override
  String sftpStartFolderBody(String path) {
    return 'Serlink 无法列出 $path。请选择此账户可访问的文件夹。';
  }

  @override
  String get sftpErrorTitle => 'SFTP 错误';

  @override
  String get sftpEmptyFolderTitle => '空文件夹';

  @override
  String get sftpNoEntriesFilter => '没有条目匹配当前筛选。';

  @override
  String get sftpHiddenOnly => '此远程目录只包含隐藏条目。';

  @override
  String get sftpNoVisible => '此远程目录没有可见条目。';

  @override
  String get sftpDirectoryLabel => '文件夹';

  @override
  String get sftpFileLabel => '文件';

  @override
  String get sftpSymlinkLabel => '符号链接';

  @override
  String get sftpUnknownLabel => '未知';

  @override
  String get sftpNewFolderTitle => '新建文件夹';

  @override
  String get sftpFolderNameLabel => '文件夹名称';

  @override
  String get sftpFolderCreatedSnack => '文件夹已创建';

  @override
  String get sftpSelectedFileNoPathSnack => '所选文件没有本地路径';

  @override
  String get sftpUploadQueuedSnack => '上传已加入队列';

  @override
  String get sftpFolderUploadQueuedSnack => '文件夹上传已加入队列';

  @override
  String get sftpFolderDownloadQueuedSnack => '文件夹已加入下载';

  @override
  String get openExternalAction => '外部打开';

  @override
  String get sftpPreviewUnavailable => '无法内置预览';

  @override
  String get sftpExternalOpenBody => '下载此文件后，可使用其他应用打开。';

  @override
  String get sftpDownloadAndOpenAction => '下载并打开';

  @override
  String get sftpDownloadFailedSnack => '下载失败，请重试';

  @override
  String get sftpDownloadQueuedSnack => '已加入下载';

  @override
  String get sftpMergeRemoteFolderTitle => '合并远程文件夹？';

  @override
  String get sftpReplaceRemoteFileTitle => '替换远程文件？';

  @override
  String sftpRemoteExistsOverwriteBody(String path) {
    return '$path 已存在于服务器上。匹配的文件可能会被覆盖。';
  }

  @override
  String sftpRemoteExistsBody(String path) {
    return '$path 已存在于服务器上。';
  }

  @override
  String get sftpMergeLocalFolderTitle => '合并本地文件夹？';

  @override
  String get sftpReplaceLocalFileTitle => '替换本地文件？';

  @override
  String sftpLocalExistsOverwriteBody(String path) {
    return '$path 已存在于此设备上。匹配的文件可能会被覆盖。';
  }

  @override
  String sftpLocalExistsBody(String path) {
    return '$path 已存在于此设备上。';
  }

  @override
  String get sftpNewNameLabel => '新名称';

  @override
  String get sftpTargetPathLabel => '目标路径';

  @override
  String get sftpTargetExistsSnack => '目标路径已存在';

  @override
  String get sftpEntryRenamedSnack => '条目已重命名';

  @override
  String get sftpEntryMovedSnack => '条目已移动';

  @override
  String get sftpChangePermissionsTitle => '更改权限';

  @override
  String get sftpOctalPermissionsLabel => '权限（八进制或符号）';

  @override
  String get sftpPermissionsOctalError => '权限必须是八进制（如 0644）或符号格式（如 rw-r--r--）';

  @override
  String get sftpPermissionsUpdatedSnack => '权限已更新';

  @override
  String sftpDeleteEntryTitle(String name) {
    return '删除 $name？';
  }

  @override
  String get sftpDeleteDirectoryBody => '这会删除远程目录及其内容。';

  @override
  String get sftpDeleteFileBody => '这会删除远程文件。';

  @override
  String get sftpEntryDeletedSnack => '条目已删除';

  @override
  String get sftpFileSavedSnack => '文件已保存';

  @override
  String get remoteFileDiscardTitle => '放弃修改？';

  @override
  String get remoteFileDiscardBody => '当前修改尚未保存。要放弃修改，下载远程文件并使用其他应用打开吗？';

  @override
  String get remoteFileDiscardAndOpenAction => '放弃并打开';

  @override
  String remoteFilePreviewLimited(String bytes) {
    return '预览限制为 $bytes。';
  }

  @override
  String get sftpDefaultDirectoryDialogTitle => '选择 SFTP 起始文件夹';

  @override
  String sftpDefaultDirectoryFailedMessage(String path, String reason) {
    return '无法列出 $path。$reason';
  }

  @override
  String get sftpStartFolderLabel => '起始文件夹';

  @override
  String get sftpStartFolderHint => '/home/user';

  @override
  String get sftpAbsolutePathError => '请输入绝对远程路径。';

  @override
  String get transferDeleteMenu => '删除传输';

  @override
  String transferEtaLeft(String time) {
    return '剩余 $time';
  }

  @override
  String get transferClearTitle => '清除传输？';

  @override
  String transferClearBody(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '从历史中清除 $count 条传输记录。',
      one: '从历史中清除 1 条传输记录。',
    );
    return '$_temp0';
  }

  @override
  String transferClearActiveBody(num count, num activeCount) {
    return '从历史中清除 $count 条传输记录，并取消 $activeCount 个活动传输。';
  }

  @override
  String get transferClearedSnack => '传输已清除';

  @override
  String get transferRemoveLocalFailedSnack => '传输已移除，但无法删除本地文件';

  @override
  String get transferAndLocalDeletedSnack => '传输和本地文件已删除';

  @override
  String get transferDeletedSnack => '传输已删除';

  @override
  String get transferCompletedMissingSnack => '已完成项目在本地不再可用';

  @override
  String get transferOpenFailedSnack => '无法打开已完成项目';

  @override
  String get transferDeleteTitle => '删除传输？';

  @override
  String transferDeleteLocalBody(String kind, String path) {
    return '本地 $kind 仍位于 $path。仅移除传输，还是同时删除本地 $kind？';
  }

  @override
  String get transferRemoveOnlyAction => '仅移除传输';

  @override
  String transferDeleteLocalTooAction(String kind) {
    return '同时删除 $kind';
  }

  @override
  String transferMachineFrom(String name) {
    return '来自 $name';
  }

  @override
  String transferMachineTo(String name) {
    return '到 $name';
  }

  @override
  String get transferRemoteMachineFallback => '远程机器';

  @override
  String get transferFolderKind => '文件夹';

  @override
  String get transferLinkKind => '链接';

  @override
  String get transferFileKind => '文件';

  @override
  String transferBytesTransferred(String bytes) {
    return '已传输 $bytes';
  }

  @override
  String get transferStateQueued => '排队中';

  @override
  String get transferStateRunning => '运行中';

  @override
  String get transferStatePaused => '已暂停';

  @override
  String get transferStateCompleted => '已完成';

  @override
  String get transferStateFailed => '失败';

  @override
  String get transferStateCanceled => '已取消';

  @override
  String get dataExchangeLockedSubtitle => '解锁保险库以使用此操作。';

  @override
  String get dataExchangeTitle => '导入 / 导出';

  @override
  String get dataExchangeSubtitle => '备份随时可用。主机、身份和 SSH 数据需要解锁保险库。';

  @override
  String get dataExchangeExportSection => '导出';

  @override
  String get dataExchangeImportSection => '导入';

  @override
  String get dataExchangeExportBackupTitle => '导出加密备份';

  @override
  String get dataExchangeExportBackupSubtitle => '加密保险库记录和头部。';

  @override
  String get dataExchangeExportDiagnosticBundleTitle => '导出诊断日志';

  @override
  String get dataExchangeExportDiagnosticBundleSubtitle => '脱敏运行信息和故障线索。';

  @override
  String get dataExchangeExportHostMetadataTitle => '导出主机元数据';

  @override
  String get dataExchangeExportHostMetadataSubtitle => '主机名、地址、标签和选项。';

  @override
  String get dataExchangeExportOpenSshConfigTitle => '导出 OpenSSH 配置';

  @override
  String get dataExchangeExportOpenSshConfigSubtitle => '将所选主机导出为 OpenSSH 配置。';

  @override
  String get dataExchangeExportIdentityMetadataTitle => '导出身份元数据';

  @override
  String get dataExchangeExportIdentityMetadataSubtitle => '显示名称、提示和公钥指纹。';

  @override
  String get dataExchangeImportBackupTitle => '导入加密备份';

  @override
  String get dataExchangeImportBackupSubtitle => '从 Serlink 备份合并记录。';

  @override
  String get dataExchangeImportOpenSshConfigTitle => '导入 OpenSSH 配置';

  @override
  String get dataExchangeImportOpenSshConfigSubtitle => '从 ssh 配置文件创建主机。';

  @override
  String get dataExchangeImportKnownHostsTitle => '导入 known_hosts';

  @override
  String get dataExchangeImportKnownHostsSubtitle => '为现有主机添加指纹。';

  @override
  String get dataExchangeImportOpenSshCertificateTitle => '导入 OpenSSH 证书';

  @override
  String get dataExchangeImportOpenSshCertificateSubtitle => '从密钥和证书创建身份。';

  @override
  String get exportVaultBackupTitle => '导出加密备份？';

  @override
  String get exportVaultBackupBody => '备份包含加密的保险库数据。请妥善保管。';

  @override
  String get backupExportedSnack => '加密备份已导出';

  @override
  String get noHostsAvailableExportSnack => '没有可导出的主机';

  @override
  String get exportHostMetadataTitle => '导出主机元数据？';

  @override
  String get exportHostMetadataBody =>
      '导出主机名称、地址、用户名、标签、跳板主机关联和连接选项。不包含凭据和私钥材料。';

  @override
  String get hostMetadataExportedSnack => '主机元数据已导出';

  @override
  String get hostMetadataExportFailedSnack => '无法导出主机元数据';

  @override
  String get exportOpenSshConfigTitle => '导出 OpenSSH 配置？';

  @override
  String get exportOpenSshConfigBody =>
      '将所选主机和所需跳板主机导出为 OpenSSH 配置。不包含凭据和私钥材料。';

  @override
  String get openSshConfigExportedSnack => 'OpenSSH 配置已导出';

  @override
  String get exportIdentityMetadataTitle => '导出身份元数据？';

  @override
  String get identityMetadataExportedSnack => '身份元数据已导出';

  @override
  String get exportDiagnosticBundleTitle => '导出诊断日志？';

  @override
  String get exportDiagnosticBundleBody =>
      '诊断日志会被脱敏，并排除终端输出、命令、主机、用户名、路径、凭据和私钥。';

  @override
  String get diagnosticBundleExportedSnack => '诊断日志已导出';

  @override
  String get backupOperationFailed => '备份操作失败。';

  @override
  String get diagnosticExportFailed => '无法导出诊断日志。';

  @override
  String get openSshConfigExportFailed => '无法导出 OpenSSH 配置。';

  @override
  String get identityMetadataExportFailed => '无法导出身份元数据。';

  @override
  String get importFailed => '导入失败。';

  @override
  String get importEncryptedBackupTitle => '导入加密备份？';

  @override
  String get importEncryptedBackupBody => '这会替换本机的保险库数据，并合并所选备份中的加密记录。';

  @override
  String get backupImportedSnack => '加密备份已导入';

  @override
  String get noImportableOpenSshHostsSnack => '没有找到可导入的 OpenSSH 主机';

  @override
  String openSshHostsImportedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 台主机',
      one: '已导入 1 台主机',
    );
    return '$_temp0';
  }

  @override
  String openSshHostsImportedSkippedSnack(num count, num skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 台主机，跳过 $skipped 台',
      one: '已导入 1 台主机，跳过 $skipped 台',
    );
    return '$_temp0';
  }

  @override
  String get importKnownHostsTitle => '导入 known_hosts？';

  @override
  String get importKnownHostsBody =>
      'Serlink 会导入与现有主机的主机名和端口匹配的指纹。主机名和指纹会保存为加密保险库记录。';

  @override
  String knownHostsImportedSnack(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个指纹',
      one: '已导入 1 个指纹',
    );
    return '$_temp0';
  }

  @override
  String knownHostsImportedUnmatchedSnack(num count, num unmatched) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已导入 $count 个指纹，$unmatched 个未匹配',
      one: '已导入 1 个指纹，$unmatched 个未匹配',
    );
    return '$_temp0';
  }

  @override
  String identityImportedSnack(String name) {
    return '已导入 $name';
  }

  @override
  String get importOpenSshConfigTitle => '导入 OpenSSH 配置？';

  @override
  String openSshConfigHostsReady(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台主机可导入。',
      one: '1 台主机可导入。',
    );
    return '$_temp0';
  }

  @override
  String openSshConfigHostsReadySkipped(num count, num skipped) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 台主机可导入，$skipped 台已跳过。',
      one: '1 台主机可导入，$skipped 台已跳过。',
    );
    return '$_temp0';
  }

  @override
  String get importWarningsTitle => '导入警告';

  @override
  String moreWarnings(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还有 $count 条警告。',
      one: '还有 1 条警告。',
    );
    return '$_temp0';
  }

  @override
  String certificateDefaultName(String comment) {
    return '证书 $comment';
  }

  @override
  String get importOpenSshCertificateTitle => '导入 OpenSSH 证书？';

  @override
  String get importAlgorithmLabel => '算法';

  @override
  String get importCommentLabel => '备注';

  @override
  String get passphraseWhitespaceError => '密码短语不能有首尾空格。';

  @override
  String get exportFieldHostnames => '主机名';

  @override
  String get exportFieldUsernames => '用户名';

  @override
  String get exportFieldPorts => '端口';

  @override
  String get exportFieldJumpHostAliases => '跳板主机别名';

  @override
  String get exportFieldConnectionSettings => '连接设置';

  @override
  String get exportFieldDisplayNames => '显示名称';

  @override
  String get exportFieldUsernameHints => '用户名提示';

  @override
  String get exportFieldPublicKeyFingerprints => '公钥指纹';

  @override
  String get exportFieldCertificatePrincipals => '证书主体';

  @override
  String get cancelAction => '取消';

  @override
  String get selectAction => '选择';

  @override
  String get searchAction => '搜索';

  @override
  String get settingsMcpGuardTitle => '命令防护';

  @override
  String get settingsMcpGuardLocal => '本机规则';

  @override
  String settingsMcpGuardEnabled(String model) {
    return '本机规则 + $model';
  }

  @override
  String get settingsMcpGuardLoading => '正在读取防护设置…';

  @override
  String get settingsMcpGuardUnavailable => '无法读取防护设置';

  @override
  String get settingsMcpGuardConfigure => '配置';

  @override
  String get settingsMcpGuardDialogTitle => '模型命令防护';

  @override
  String get settingsMcpGuardDescription =>
      '完整命令会发送给所选供应商，可能包含密钥或个人信息；数据留存遵循其服务条款。请求不另附主机记录、已存储的 SSH 凭据或终端输出。API key 仅保存在本机安全存储中，用于请求认证，不参与保险库同步或备份。';

  @override
  String get settingsMcpGuardInputHint =>
      '代理须提交完整命令。分段输入、历史控制和单独回车将被拦截，仍可使用 Ctrl-C 中断。';

  @override
  String get settingsMcpGuardEnable => '审核终端命令';

  @override
  String get settingsMcpGuardModel => '模型';

  @override
  String get settingsMcpGuardApiKey => 'API key / 令牌';

  @override
  String get settingsMcpGuardKeySaved => '已保存密钥，留空则保留';

  @override
  String get settingsMcpGuardKeyHint => '输入此供应商的密钥';

  @override
  String get settingsMcpGuardRemoveKey => '移除密钥并关闭模型防护';

  @override
  String get settingsMcpGuardInvalid => '请检查模型、连接配置及必填的 API key。';

  @override
  String get settingsMcpGuardSaveFailed => '无法保存防护设置，请重试。';

  @override
  String get settingsMcpStrictPrivacy => '严格主机隐私';

  @override
  String get settingsMcpStrictPrivacyDescription =>
      '默认关闭：同意发现授权后，代理可读取主机地址及其他连接设置。开启后，主机发现仅返回显示名称和 ID。启动命令和已存储的凭据均不共享；获授权访问的终端输出和文件仍可能包含敏感信息。';

  @override
  String get settingsMcpPrivacyUnavailable => '无法读取主机隐私设置，已阻止访问主机信息';

  @override
  String get demoBanner => '演示模式，终端和远程文件均为模拟';

  @override
  String get demoGuideTitle => '演示说明';

  @override
  String get demoGuide =>
      '在主机页面打开 Review Sandbox，体验终端和 SFTP。可以尝试 help、ls、cat README.txt、mkdir 和 echo。终端与 SFTP 共用模拟文件系统，修改会相互可见。系统文件选择器支持实际上传或下载一次性本地文件。主机、片段、传输和凭据页面均有示例内容\n\n重置可恢复示例，退出会丢弃演示数据并返回自己的资料库\n\n如需测试真实 SSH、SFTP 和端口转发，请退出演示，创建或解锁本地资料库，按 App Review Information 中私下提供的连接信息添加密码凭据与主机，核对其中的 SSH 主机密钥指纹后连接。云同步和 MCP 在正常模式下使用，离线演示不会连接这些服务';

  @override
  String get demoReset => '重置演示';

  @override
  String get demoExit => '退出演示';

  @override
  String get demoLoadFailed => '无法准备演示环境，请重置后重试';

  @override
  String get mcpApprovalReviewDetails => '打开 Serlink 查看完整命令并审批。';

  @override
  String get mcpApprovalDetailsAction => '查看详情';

  @override
  String get mcpApprovalNotificationsTitle => '审批通知';

  @override
  String get mcpApprovalNotificationsEnabled => '可直接在系统通知中审批';

  @override
  String get mcpApprovalNotificationsNotAsked => '允许通知后，无需切换应用即可审批请求';

  @override
  String get mcpApprovalNotificationsDenied => '通知已关闭，请在 Serlink 内审批';

  @override
  String get mcpApprovalNotificationsUnavailable => '请在 Serlink 内审批';

  @override
  String get mcpApprovalEnableAction => '启用';

  @override
  String get mcpApprovalSystemSettingsAction => '系统设置';

  @override
  String get mcpApprovalWaitHint => '长命令需在 Serlink 中查看并确认。可在下方设置命令审批超时时间。';

  @override
  String get securityAgentDiscoveryTitle => '共享连接信息';

  @override
  String securityAgentDiscoveryBody(String client) {
    return '$client 请求发现你保存的主机和当前远程连接。';
  }

  @override
  String get securityAgentDiscoveryStrict =>
      '仅共享显示名称、ID 和连接状态，不包含地址、用户名或启动命令。此授权不允许访问终端内容或文件。';

  @override
  String get securityAgentDiscoveryFull =>
      '共享主机地址、用户名、标签、远程路径、路由及连接设置，以及当前连接的名称、ID 和状态。不包含启动命令或已存储的凭据。此授权不允许访问终端内容或文件。';

  @override
  String get securityAgentSharingWarning =>
      '代理可能按其设置和政策将共享数据发送给 AI 服务商。终端输出和文件可能含有密钥、密码或个人信息，请仅授权你信任的代理。你可以在“设置 > 代理访问”中撤销权限；退出 Serlink 后权限失效。';

  @override
  String securityAgentAttachBody(String client, String host) {
    return '$client 请求读取并控制与 $host 的已有连接。';
  }

  @override
  String get securityAgentAttachWarning =>
      '允许后，代理可读取此连接已有的终端缓冲区及后续输出、运行命令、列出远程文件并下载文件。结束代理访问会保留你的连接。';

  @override
  String securityAgentSessionIdLabel(String id) {
    return '连接 ID：$id';
  }

  @override
  String get settingsMcpDiscoveryGrant => '主机与连接发现';

  @override
  String get settingsMcpExistingConnectionGrant => '已有连接';

  @override
  String get settingsMcpGuardSharingConsent => '允许发送完整命令进行风险评估';

  @override
  String get settingsMcpGuardConsentRequired => '启用模型保护前，请先同意共享命令。';

  @override
  String get settingsMcpGuardPrivacyPolicy => '数据与隐私';

  @override
  String get settingsMcpSftpTitle => 'SFTP 审批';

  @override
  String get settingsMcpSftpStandard => '按需确认';

  @override
  String get settingsMcpSftpStandardHint => '上传、预览文本和修改文件前逐次确认。列目录、下载和校验无需确认。';

  @override
  String get settingsMcpSftpBypass => 'Bypass';

  @override
  String get settingsMcpSftpBypassHint =>
      '已授权的代理可直接上传本机文件，读取、覆盖、删除远程文件或修改权限，无需人工或模型审核。主机范围限制和系统凭据读取拦截仍然生效。';

  @override
  String get settingsMcpSftpModel => '模型自动审核';

  @override
  String get settingsMcpSftpModelHint =>
      '模型逐次审核 SFTP 操作，包括列目录、下载和校验。只有明确判定安全才会执行。';

  @override
  String get settingsMcpSftpSharing =>
      '允许 Serlink 将操作类型、本机和远程路径、目录清单、大小和权限发送给此模型。路径可能含隐私信息。不会发送文件内容、待写入的正文或主机记录。';

  @override
  String get settingsMcpSftpConfigure => 'SFTP 使用这里配置的模型。可以保持命令防护关闭。';

  @override
  String get settingsMcpSftpRenew => 'SFTP 操作已暂停。请检查模型设置并重新确认信息共享。';

  @override
  String get settingsMcpSftpUnavailable => '无法读取或保存 SFTP 审批设置。';

  @override
  String get settingsMcpBypassTitle => 'Bypass 命令审批';

  @override
  String get settingsMcpBypassDescription =>
      '自动执行命令和脚本。检测到读取系统凭据时拦截，有系统损坏或远程失联风险时请求确认。';

  @override
  String get settingsMcpBypassUnavailable => '无法读取或保存命令审批设置';

  @override
  String get settingsMcpGuardSummary => '在本地规则之外，额外检查代理提交的完整命令。';

  @override
  String get settingsMcpGuardProvider => '供应商';

  @override
  String get settingsMcpGuardLocalProvider => '本地 / 自托管';

  @override
  String get settingsMcpGuardAccountId => 'Cloudflare 账户 ID';

  @override
  String get settingsMcpGuardEndpoint => '推理接口地址';

  @override
  String get settingsMcpGuardOptionalKey => 'API key（可选）';

  @override
  String get settingsMcpGuardLocalHint => 'System One 接口。HTTP 未加密。';

  @override
  String get settingsMcpGuardLocalDescription =>
      '完整命令会发送至所填地址，请使用可信服务；数据留存由该服务管理。不另附主机记录、已存储的 SSH 凭据或终端输出。配置与密钥仅保存在本机，不参与保险库同步或备份。';

  @override
  String get settingsMcpGuardProviderTerms => '查看供应商条款';

  @override
  String get securityAgentSessionScope =>
      '允许当前连接的普通命令和脚本，直到释放连接。检测到删除及破坏性操作时仍需确认。';

  @override
  String get securityAgentAllowTaskAction => '允许项目任务';

  @override
  String securityAgentTaskScope(String directory) {
    return '允许当前连接和会话在 $directory 内执行可识别的查询、新建或覆盖文件。删除、隐藏路径和任意脚本仍需审核。仅用于可信项目：远端符号链接可能指向目录外。';
  }

  @override
  String securityAgentCommandJobContext(String directory) {
    return '在 $directory 下使用独立的 sh 进程运行';
  }

  @override
  String get agentContinueUpload => '将比对远端已有内容与本地文件，只追加缺失的部分。内容不一致时停止续传。';

  @override
  String get agentActivityTitle => '代理活动';

  @override
  String get agentActivityNotice => '本机加密保存工具调用状态和任务结果，不记录命令正文、输出或路径。';

  @override
  String get agentActivityCommand => '命令';

  @override
  String get agentActivityBatch => '批量任务';

  @override
  String get agentActivityReturned => '已返回响应';

  @override
  String get agentActivityPartial => '部分已入队';

  @override
  String get agentActivityDispatched => '分发结束';

  @override
  String get agentActivityEmpty => '暂无活动';

  @override
  String get agentActivityOlder => '更早的记录';

  @override
  String get agentActivityNewer => '更新的记录';

  @override
  String get agentActivityClear => '清除活动记录';

  @override
  String get agentActivityConfirm => '要删除本机的活动记录和已保存的任务结果吗？运行中的任务和传输历史会保留。';

  @override
  String get agentActivityUnknown => '结果未知';

  @override
  String get agentActivityExit => '退出码';

  @override
  String get agentActivityIncomplete => '部分活动记录可能缺失。';

  @override
  String get agentOpSnippetList => '共享片段名称与标签';

  @override
  String get agentOpSnippetRead => '向代理共享片段全文';

  @override
  String get agentOpSnippetCreate => '新增片段';

  @override
  String get agentOpSnippetUpdate => '替换片段';

  @override
  String get agentOpSnippetDelete => '删除片段';

  @override
  String get agentOpFileRead => '向代理共享远程文件内容';

  @override
  String get agentOpFileWrite => '写入文本并覆盖已有文件';

  @override
  String get agentOpFileMkdir => '创建远程目录';

  @override
  String get agentOpFileRename => '重命名或替换远程文件';

  @override
  String get agentOpFileChmod => '修改远程权限';

  @override
  String get agentOpFileDelete => '删除远程文件';

  @override
  String get agentOpFileRmdir => '删除远程空目录';

  @override
  String get agentOpForward => '将本机回环端口转发到此服务器';

  @override
  String get agentOpReconnect => '重新连接此会话';

  @override
  String get agentScopeTitle => '主机范围';

  @override
  String get agentScopeAll => '所有现有和新增的主机';

  @override
  String get agentScopeLimited => '仅限选定主机';

  @override
  String get agentScopeNotice => '保存后将收回该代理对现有会话的控制权，并取消进行中的任务。连接将保持打开。';

  @override
  String get agentOpBatch => '检查批量命令与目标服务器';

  @override
  String get agentOpTree => '将上传此目录及列出的全部内容，包含隐藏文件。同名远程文件将被覆盖。';

  @override
  String get agentOpReview => '请在 Serlink 中检查此单次请求。';

  @override
  String get securityAgentUploadTitle => '代理上传请求';

  @override
  String securityAgentUploadBody(String clientName, String hostName) {
    return '$clientName 希望将本地内容上传到 $hostName。';
  }

  @override
  String get securityAgentUploadSource => '本地来源';

  @override
  String get securityAgentUploadDestination => '远端目标';

  @override
  String securityAgentUploadSize(int bytes) {
    return '大小：$bytes 字节';
  }

  @override
  String get securityAgentUploadWarning =>
      '此操作会将文件发送到远端主机，并覆盖目标路径中已有的文件。请仅批准您打算共享的文件。';

  @override
  String get settingsMcpAgentsScanning => '正在检测已安装的 agent…';

  @override
  String get settingsMcpGlobalSkillTitle => '全局技能';

  @override
  String get settingsMcpGlobalSkillsHint =>
      'MCP 启动时会在全局安装并更新 Serlink 技能。自定义内容会保留，手动替换前会备份。若技能未出现，请重启 agent。';

  @override
  String get settingsMcpSkillNotInstalled => '未安装';

  @override
  String get settingsMcpSkillOutdated => '可更新';

  @override
  String get settingsMcpSkillConflict => '已保留自定义技能';

  @override
  String get settingsMcpSkillUnavailable => '无法访问技能';

  @override
  String get settingsMcpSkillReplace => '替换技能';

  @override
  String settingsMcpSkillInstalled(String agent) {
    return '已为 $agent 安装全局技能';
  }

  @override
  String get securityAgentClientAccessTitle => '记住代理访问权限';

  @override
  String securityAgentClientAccessBody(String client) {
    return '允许 $client 在本机使用 Serlink？';
  }

  @override
  String get securityAgentClientAccessScope =>
      '允许按当前隐私设置发现主机、打开终端和 SFTP 会话，以及控制所有主机的已有连接并读取其终端历史。命令和 SFTP 操作按各自的审批设置执行。';

  @override
  String get securityAgentClientAccessRemember =>
      '此权限按客户端名称在本机记住，重启应用后仍有效。可随时在“设置 → 代理访问”中撤销。';

  @override
  String get securityAgentRememberAction => '允许并记住';

  @override
  String get settingsMcpRememberedClient => '已在本机记住对所有主机和连接的授权';

  @override
  String get settingsMcpAuthorizationUnavailable => '无法保存代理访问权限，请重试。';

  @override
  String get agentSftpReleaseTooltip => '释放代理控制并保持此 SFTP 连接';

  @override
  String get settingsMcpApprovalTimeoutTitle => '命令审批超时';

  @override
  String get settingsMcpApprovalTimeoutDescription =>
      '每条命令的审批等待时间，包含排队时间。仅对本机的新请求生效。访问和上传审批最多等待 1 分钟。';

  @override
  String settingsMcpApprovalTimeoutSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String settingsMcpApprovalTimeoutMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String get securityAgentCommandDisconnectWarningTitle => '可能会导致连接断开';

  @override
  String get securityAgentCommandDisconnectWarningBody =>
      '确认执行后，当前 SSH 会话可能会立即断开，甚至导致无法重新连接该主机。';

  @override
  String get watchTitle => 'AI 值守';

  @override
  String get watchMacHint => '配对 iPhone，远程审批命令或安排一段时间的值守。';

  @override
  String get watchInbox => '值守审批';

  @override
  String get watchOverview => '概览';

  @override
  String get watchInboxTab => '审批';

  @override
  String get watchInboxLocked => '验证身份后向 Mac 查询待审批请求和最近结果，无需解锁手机上的保险库。';

  @override
  String get watchInboxWaiting => '正在等待 Mac 响应，暂时无法确认是否有待审批请求。';

  @override
  String get watchInboxEmpty => 'Mac 上暂无待审批请求。';

  @override
  String get watchReviewHistory => '最近审批记录';

  @override
  String get watchNoReviews => '本次配对还没有审批记录。';

  @override
  String get watchHistoryHint => '最多显示最近 8 条结果，不含命令正文。已批准不代表已执行。';

  @override
  String get watchReviewExpired => '请求已过期，无法再审批。';

  @override
  String get watchReviewDenied => '已拒绝';

  @override
  String get watchReviewClosed => '已撤回';

  @override
  String get watchTestAlert => '发送测试通知';

  @override
  String get watchTestSending => '发送中…';

  @override
  String get watchTestHint => '先在已配对的 iPhone 上开启通知，再锁屏测试。每分钟可测试一次。';

  @override
  String get watchTestSubmitted => '测试已提交到 iCloud，请在 iPhone 上确认是否收到。可在一分钟后重试。';

  @override
  String get watchCheckAlerts => '检查通知设置';

  @override
  String get watchPhoneHint => '查看待审批和最近结果，给 Mac 派活或接管值守。';

  @override
  String get watchPairPhone => '配对 iPhone';

  @override
  String get watchPairMac => '连接你的 Mac';

  @override
  String get watchPairSteps => '在 Mac 的设置中打开「AI 值守」，显示配对码。请只扫描自己 Mac 上的二维码。';

  @override
  String get watchPairExplain => 'Mac 负责执行，iPhone 逐次签名确认。值守使用的 SSH 凭据留在 Mac 上。';

  @override
  String get watchMacLocked => '请在这台 Mac 上解锁保险库，再配对设备或调整权限。';

  @override
  String get watchPhoneLocked => '验证身份后查看值守详情。手机上的保险库可以保持锁定。';

  @override
  String get watchView => '查看值守';

  @override
  String get watchLock => '锁定值守页面';

  @override
  String get watchTransport => '选择连接方式';

  @override
  String get watchChangeTransport => '更改';

  @override
  String get watchRelayAlertsOff =>
      '关闭时可在 iPhone 上打开“审批”查看请求。锁屏提醒需要两端登录同一 iCloud 账号。';

  @override
  String get watchOfficial => 'Serlink 官方中继';

  @override
  String get watchOfficialHint => '无需配置密钥，支持实时终端。消息端到端加密，中继可见 IP 地址和连接时间。';

  @override
  String get watchOfficialError => '无法连接 Serlink 官方中继。请检查网络和设备时间后重试。';

  @override
  String get watchOfficialBusy => '官方中继请求较多，请稍等一分钟再生成配对码。';

  @override
  String get watchOfficialOnly => '请直接选择“Serlink 官方中继”，无需填写中继密钥。';

  @override
  String get watchCloud => 'iCloud 私有空间';

  @override
  String get watchCloudHint =>
      '两台设备使用同一 iCloud 账号，消息可能延迟几秒。值守消息独立加密，无需开启保险库同步。';

  @override
  String get watchRelay => '其他 WSS 中继（v1）';

  @override
  String get watchRelayHint => '使用已有的 Serlink v1 中继连接实时终端。两台设备共用一份配对凭证。';

  @override
  String get watchWorker => '自建 Cloudflare Worker';

  @override
  String get watchWorkerHint =>
      '用自己的 Cloudflare 账号部署中继，支持实时终端。两台设备分别使用独立的连接凭证。';

  @override
  String get watchWorkerGuide => '查看部署指南';

  @override
  String get watchRelayTrust => '请与 Mac 上的地址核对，只连接你信任的中继。';

  @override
  String get watchRelayKeyHint =>
      '只在这台 Mac 输入 43 个字符的 base64url 密钥。Serlink 用它签发连接凭证，用完不保存。';

  @override
  String get watchRelayAlerts => '通过 iCloud 发送审批提醒';

  @override
  String get watchRelayAlertHint =>
      '两台设备需使用同一 iCloud 账号。待审批时 Mac 只向 iCloud 写入随机信号。配对后请在 iPhone 上开启通知。';

  @override
  String get watchRelayForeground =>
      '仅在打开值守页面时接收更新。要接收审批提醒，请在 Mac 上开启 iCloud 提醒并重新配对。';

  @override
  String get watchRelayCheck => '验证并显示二维码';

  @override
  String get watchRelayConnectError => '无法连接中继，请检查地址、协议版本、密钥和设备时间。';

  @override
  String get watchReviewAlertBody => '请打开 Serlink 查看值守审批。';

  @override
  String get watchRelayPhoneAlerts => '接收审批提醒需要与 Mac 使用同一 iCloud 账号。';

  @override
  String get watchRelayAlertDelayed =>
      'Mac 未能及时将上一次提醒写入 iCloud。请检查 Mac 的 iCloud 连接，并打开值守页面接收更新。';

  @override
  String get watchRelayAddress => '中继地址';

  @override
  String get watchRelayKey => '中继密钥';

  @override
  String get watchShowCode => '显示配对码';

  @override
  String get watchScan => '扫描 Mac 配对码';

  @override
  String get watchScanSteps => '在 iPhone 的 Serlink 设置中打开「AI 值守」，扫描此码。请勿分享二维码。';

  @override
  String get watchCompare => '核对两端数字';

  @override
  String get watchCompareMac => '确认手中 iPhone 上的 8 位数字完全一致后，再完成配对。';

  @override
  String get watchComparePhone => '核对全部 8 位数字，然后在 Mac 上确认。数字不一致请取消。';

  @override
  String get watchMatch => '数字一致，完成配对';

  @override
  String get watchConnect => '连接';

  @override
  String watchExpires(String time) {
    return '$time 后失效';
  }

  @override
  String get watchDevice => '已配对设备';

  @override
  String get watchOnline => '已连接';

  @override
  String get watchOffline => '等待 Mac 响应';

  @override
  String get watchPhoneAway => 'iPhone 暂未查看';

  @override
  String watchLastSeen(String time) {
    return '上次响应于 $time';
  }

  @override
  String get watchRefresh => '刷新';

  @override
  String get watchRevoke => '解除配对';

  @override
  String get watchRevokeHint => '值守将结束，专用 SSH 连接将关闭，手机权限将撤销。已发送的命令仍可能继续运行。';

  @override
  String get watchForget => '在本机移除 Mac';

  @override
  String get watchForgetHint =>
      '只移除此 iPhone 上的配对。请先停止正在执行的任务，并在 Mac 上解除配对以撤销权限。';

  @override
  String get watchAlerts => '开启值守通知';

  @override
  String get watchAlertsOn => '系统通知权限和 iCloud 订阅均已开启。';

  @override
  String get watchAlertBody => '请打开 Serlink 查看审批或值守更新。';

  @override
  String get watchAlertHint => '通知不显示主机和命令。漏收提醒时，点主机页的铃铛即可向 Mac 查询。过期请求无法审批。';

  @override
  String get watchReady => '可以安排值守';

  @override
  String get watchIdle => '当前未值守';

  @override
  String get watchIdleHint => '请在 Mac 上选择一台主机并开启值守。';

  @override
  String get watchSetup => '安排值守';

  @override
  String get watchChoose => '选择已信任的主机';

  @override
  String get watchNoHosts => '请先在 Mac 上连接主机并核对主机指纹。';

  @override
  String get watchMode => '值守方式';

  @override
  String get watchApprovals => '仅审批';

  @override
  String get watchApprovalsHint => '审批这台主机上已授权 MCP 会话的单条命令。保险库锁定后值守结束。';

  @override
  String get watchOnDemand => '按需启用';

  @override
  String get watchOnDemandHint => '先准备连接。值守期内可用 iPhone 激活 15 或 30 分钟。';

  @override
  String get watchContinuous => '定时巡检';

  @override
  String get watchContinuousHint => '开启后立即执行所选检查，Mac 唤醒期间按间隔重复。';

  @override
  String get watchDuration => '授权期限';

  @override
  String get watchInterval => '巡检间隔';

  @override
  String watchHours(int count) {
    return '$count 小时';
  }

  @override
  String get watchNext => '继续';

  @override
  String get watchBack => '上一步';

  @override
  String get watchReviewSetup => '核对权限';

  @override
  String get watchStart => '开启值守';

  @override
  String get watchSettings => '权限与任务';

  @override
  String get watchKeep => '保留本次连接';

  @override
  String get watchKeepHint => '使用此主机的账号认证一次。锁库后保留连接，断线后需在 Mac 上重新安排。';

  @override
  String get watchDedicated => '使用独立 SSH 密钥';

  @override
  String get watchDedicatedHint =>
      '请使用服务器上的独立低权限账号。为支持断线重连，私钥会在 Mac 内存中保留到值守结束。仅限直连主机。';

  @override
  String get watchKey => '私钥';

  @override
  String get watchAccount => 'SSH 账号';

  @override
  String get watchCheck => '健康检查';

  @override
  String get watchDefaultCheck => '运行时间和磁盘空间';

  @override
  String get watchCheckHint => '请选择已核对、无副作用且不含机密的脚本。退出码 0 表示健康，1 表示异常。';

  @override
  String get watchRepair => '修复脚本';

  @override
  String get watchRepairHint => '连续两次检查返回 1 后请求审批，执行前再次检查。每次值守最多修复一次，随后复查。';

  @override
  String get watchAutoRepair => '允许自动修复一次';

  @override
  String get watchAutoRisk => '将直接执行这段脚本，无需再次审批。脚本可能修改服务器数据，请只用于验证过的有限操作。';

  @override
  String get watchMirror => '转发 MCP 命令审批';

  @override
  String get watchMirrorHint => '仅限保险库已解锁时此主机的既有授权。文件操作、客户端授权和主机信任仍需在 Mac 上确认。';

  @override
  String get watchConsent => '锁库后继续值守';

  @override
  String get watchConsentHint =>
      '请保持 Serlink 运行并为 Mac 供电。锁库后仅保留选定的值守连接，手机不能解锁保险库或延长授权。合盖可能中断任务。';

  @override
  String get watchPlanner => '通过 Codex 接收任务';

  @override
  String get watchPlannerHint =>
      '使用此 Mac 上已登录的 Codex CLI。任务描述、退出码与检查次数会发送给模型，每条建议命令都要审批。调用可能产生费用。';

  @override
  String get watchPlannerPath => '受信任的 Codex 程序路径';

  @override
  String get watchTriage => '连续异常后自动分析一次';

  @override
  String get watchShare => '附带部分命令输出';

  @override
  String get watchShareRisk => '最多发送上次输出的 1800 个字符给 Codex。过滤可能遗漏机密，敏感主机请保持关闭。';

  @override
  String get watchManualPermission => '接管后允许手动执行命令';

  @override
  String get watchManualHint =>
      '接管后，手机可用所选 SSH 账号执行命令，每次都要生物识别确认。每条命令在新 Shell 内执行。';

  @override
  String get watchPty => '交互终端';

  @override
  String get watchPtyHint =>
      '单独验证身份后可开启最长 5 分钟的完整 Shell。按键直接发送到服务器，不逐条审批。启用命令模型检查时不可用。';

  @override
  String get watchNone => '未开启';

  @override
  String get watchStarting => '正在验证连接';

  @override
  String get watchStandby => '等待激活';

  @override
  String get watchActive => '值守中';

  @override
  String get watchManual => '已由你接管';

  @override
  String get watchHalted => '已暂停，等待检查';

  @override
  String watchEnds(String time) {
    return '$time 截止';
  }

  @override
  String watchUntil(String time) {
    return '本次激活至 $time';
  }

  @override
  String watchUpcoming(String time) {
    return '下次检查 $time';
  }

  @override
  String watchCounts(int passed, int total) {
    return '$total 次检查中 $passed 次通过';
  }

  @override
  String get watchStop => '结束值守';

  @override
  String get watchStopHint => '结束本次值守并关闭连接。已发送的命令可能仍在运行。再次开启需在 Mac 上操作。';

  @override
  String get watchTakeover => '立即接管';

  @override
  String get watchTakeoverHint =>
      '停止自动操作、撤销待审批请求，并暂停这台主机的 MCP 会话。已发出的命令可能仍在运行。需在 Mac 上单独恢复 MCP。';

  @override
  String get watchPauseHint => '此主机的 MCP 已暂停。请先结束值守，再恢复 MCP。';

  @override
  String get watchResume => '恢复 MCP';

  @override
  String watchActivate(String time) {
    return '激活 $time';
  }

  @override
  String get watchInspect => '立即巡检';

  @override
  String get watchThinking => '等待 Codex 给出建议';

  @override
  String get watchAssign => '派发任务';

  @override
  String get watchObjective => '希望 Codex 排查什么问题？';

  @override
  String get watchTaskHint => '任务将交给 Mac 上的 Codex。请勿填写密码、密钥等敏感信息。';

  @override
  String get watchCommand => '命令';

  @override
  String get watchRun => '核对并执行';

  @override
  String get watchApprove => '仅允许一次';

  @override
  String get watchReview => '待你审批';

  @override
  String get watchReviewHint => '请核对目标和完整命令。模型建议和服务器输出可能包含误导信息。';

  @override
  String get watchIsolated => '独立 Shell';

  @override
  String get watchExisting => '现有 MCP 终端';

  @override
  String get watchRule => '命中规则';

  @override
  String get watchProposal => 'Codex 建议';

  @override
  String get watchResult => '最近输出';

  @override
  String watchExitCode(int code) {
    return '退出码 $code';
  }

  @override
  String get watchTruncated => '仅显示前 4 KiB。';

  @override
  String get watchLog => '最近动态';

  @override
  String get watchDetails => '授权范围';

  @override
  String get watchSent => '等待 Mac 确认收到';

  @override
  String watchAuthenticate(String action, String host) {
    return '确认在 $host 上执行「$action」';
  }

  @override
  String get watchTerminalClosed => '终端已关闭，远程任务可能仍在运行。';

  @override
  String get watchStarted => '已开启';

  @override
  String get watchSucceeded => '成功';

  @override
  String get watchFailed => '失败';

  @override
  String get watchExpired => '已过期';

  @override
  String get watchApproved => '已批准';

  @override
  String get watchDeclined => '已拒绝或超时';

  @override
  String get watchStopped => '已结束';

  @override
  String get watchRecovered => '已恢复';

  @override
  String get watchVerify => '复查';

  @override
  String get watchUnhealthy => '检查未通过，请查看输出和退出码。';

  @override
  String get watchChanged => '主机、密钥或脚本已变更，请在 Mac 上核对后重新开启。';

  @override
  String get watchUnknown => '执行结果未知，请先检查服务器再决定是否重试。';

  @override
  String get watchBlocked => '命令策略或模型检查阻止了这次操作。';

  @override
  String get watchBusy => '另一项操作正在进行中。';

  @override
  String get watchUnavailable => '操作未完成，请刷新值守状态。';

  @override
  String get watchStale => '请求已过期或发生变化，请查看最新状态。';

  @override
  String get watchTrustError => '请先在 Mac 上核对主机地址和指纹。';

  @override
  String get watchPairError => '配对不可用，请检查已有配对或生成新配对码。';

  @override
  String get watchIdentityError => '请选择独立私钥和不同的非 root 账号。';

  @override
  String get watchScriptError => '此脚本无法自动执行，请检查风险等级和执行前确认设置。';

  @override
  String get watchRepairError => '请选择不同的修复脚本，并检查执行前确认设置。';

  @override
  String get watchConnectionError => 'SSH 不可用，请在 Mac 上检查指纹、凭据和网络。';

  @override
  String get watchCloudError =>
      '请检查 iCloud 登录状态和 CloudKit 权限。两台设备需使用同一 iCloud 账号。';

  @override
  String get watchRelayError => '请输入 WSS 或 HTTPS 域名地址和 43 个字符的 base64url 中继密钥。';

  @override
  String get watchBiometryError => '身份验证未完成。请在已设置生物识别的设备上重试。';

  @override
  String get watchCameraError => '请在系统设置中允许相机权限以扫描配对码。';

  @override
  String get watchScopeError => '当前授权不包含此操作，请在 Mac 上检查值守设置。';

  @override
  String get watchPlannerError => '未获得可用建议，请在 Mac 上检查 Codex CLI 路径、版本和登录状态。';

  @override
  String get watchLedgerError => '本机值守记录不可用，请检查 Mac 钥匙串权限。';

  @override
  String get watchNotificationError => '通知不可用，请检查系统通知设置和 iCloud 权限。';

  @override
  String get watchDisconnect => '解除两端配对';

  @override
  String get watchDisconnectHint =>
      'Mac 会停止本次值守并撤销手机权限。请等收到确认后再离开。已发出的命令可能仍在运行。';

  @override
  String get watchAlertsOff => '关闭值守通知';

  @override
  String get watchAlertsMuted => 'iPhone 设置中已关闭通知。';

  @override
  String get watchShortControl => '手动操作最多开放 15 分钟，不超过本次值守期限。';

  @override
  String get watchTakeoverLimit => '接管后自动操作会停止。手动操作在激活期满时结束，待激活时接管最多可用 15 分钟。';

  @override
  String get watchTask => '你的任务';

  @override
  String get watchAdvice => 'Codex 建议';

  @override
  String get watchPending => '等待执行结果';

  @override
  String get watchShowOutput => '展开输出';

  @override
  String get watchLessOutput => '收起输出';

  @override
  String get watchNoCommand => '本次值守只允许暂停自动操作，未开放手动命令。';

  @override
  String get watchUnconfirmed => '尚未收到 Mac 确认，请先查看最新状态再决定是否重试。';

  @override
  String get watchQuit => '结束 AI 值守并关闭 Serlink？';

  @override
  String get watchQuitHint =>
      'iPhone 将失去连接，自动巡检会停止。已发出的命令可能仍在运行。如需继续值守，请最小化窗口。';

  @override
  String get watchPaused => 'MCP 已暂停';

  @override
  String get watchClientShell => '命令将在既有终端执行，当前账号和工作目录可能已经改变。';

  @override
  String get watchPausesError => '无法读取已暂停的主机。钥匙串恢复前，暂停新的 MCP 连接和值守。';

  @override
  String get watchPauseSaveError => '此主机当前仍已暂停，但状态无法保存。请在重启前检查 Mac 钥匙串权限。';

  @override
  String get watchLastKnown => '连接已中断。下方保留的是上次收到的状态，重试前请先确认 Mac 上的实际情况。';

  @override
  String get watchSigning => '请通过生物识别确认操作';

  @override
  String watchActivateUntil(String time) {
    return '激活至 $time';
  }

  @override
  String get watchNeedIdentity => '如需断线重连，请先在「凭据」中添加独立私钥，并准备低权限 SSH 账号。';

  @override
  String get watchRootAccess => '当前 SSH 账号是 root，命令可更改整个系统。建议使用低权限账号值守。';

  @override
  String get watchResumeHint => '之前获准的客户端将能重新连接这台主机。可在 MCP 设置中检查客户端权限。';

  @override
  String get watchSetupHint =>
      '想从 iPhone 派发任务，请选择按需启用或定时巡检，并在下一步开启「通过 Codex 接收任务」。';

  @override
  String get watchTasksOff => '本次值守未开启派活。下次在 Mac 上设置值守时可开启「通过 Codex 接收任务」。';

  @override
  String get watchTransportError => '值守连接暂时不可用，请检查两台设备的网络。';

  @override
  String get watchMacIdleHint => '选择一台主机，为已配对的 iPhone 设置权限和有效期。';
}
