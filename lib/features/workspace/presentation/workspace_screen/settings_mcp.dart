part of '../workspace_screen.dart';

/// Settings entry for the embedded MCP server: a single status row that
/// opens the agent-access manager dialog (server, token, client config,
/// grants, and sessions).
class _McpSettingsSection extends ConsumerWidget {
  const _McpSettingsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final serverState = ref.watch(mcpServerControllerProvider);
    return _SettingsSection(
      key: const ValueKey('settings-mcp-section'),
      title: l10n.settingsMcpSection,
      icon: Icons.hub_outlined,
      children: [
        _SettingsActionRow(
          icon: Icons.hub_outlined,
          title: l10n.settingsMcpServerTitle,
          subtitle: _mcpServerSubtitle(
            l10n,
            serverState,
            _mcpServerUrl(serverState),
          ),
          action: _SettingsTextButton(
            key: const ValueKey('settings-mcp-manage-button'),
            onPressed: () => _showMcpManagerDialog(context),
            child: Text(l10n.settingsManageAction),
          ),
        ),
      ],
    );
  }
}

String? _mcpServerUrl(McpServerState state) {
  return state.running && state.port != null
      ? 'http://127.0.0.1:${state.port}/mcp'
      : null;
}

String _mcpServerSubtitle(
  AppLocalizations l10n,
  McpServerState state,
  String? url,
) {
  final error = state.lastError;
  if (error != null) {
    return l10n.settingsMcpServerError(error);
  }
  if (url != null) {
    return l10n.settingsMcpServerRunning(url);
  }
  return l10n.settingsMcpServerStopped;
}

Future<void> _showMcpManagerDialog(BuildContext context) {
  return showSerlinkDialog<void>(
    context: context,
    builder: (dialogContext) => const _McpManagerDialog(),
  );
}

enum _McpConfigTab { http, stdio }

class _McpManagerDialog extends ConsumerStatefulWidget {
  const _McpManagerDialog();

  @override
  ConsumerState<_McpManagerDialog> createState() => _McpManagerDialogState();
}

class _McpManagerDialogState extends ConsumerState<_McpManagerDialog>
    with WidgetsBindingObserver {
  var _tab = _McpConfigTab.http;
  var _installExpanded = false;
  var _showDetails = false;
  var _notificationStatus = 'unavailable';
  var _requestingNotifications = false;
  final _installingSkills = <String>{};
  static const _notifications = McpApprovalNotifications();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshNotifications());
    unawaited(
      ref.read(mcpServerControllerProvider.notifier).refreshAgentSkills(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshNotifications());
      unawaited(
        ref.read(mcpServerControllerProvider.notifier).refreshAgentSkills(),
      );
    }
  }

  Future<void> _refreshNotifications() async {
    final status = await _notifications.status();
    if (mounted) setState(() => _notificationStatus = status);
  }

  Future<void> _configureNotifications() async {
    setState(() => _requestingNotifications = true);
    if (_notificationStatus == 'notDetermined') {
      await _notifications.requestPermission();
    } else {
      await _notifications.openSettings();
    }
    await _refreshNotifications();
    if (mounted) setState(() => _requestingNotifications = false);
  }

  Widget _buildNotificationCard(AppLocalizations l10n) {
    return _McpCard(
      children: [
        _McpListItem(
          icon: Icons.notifications_outlined,
          title: l10n.mcpApprovalNotificationsTitle,
          subtitle: switch (_notificationStatus) {
            'authorized' => l10n.mcpApprovalNotificationsEnabled,
            'notDetermined' => l10n.mcpApprovalNotificationsNotAsked,
            'denied' => l10n.mcpApprovalNotificationsDenied,
            _ => l10n.mcpApprovalNotificationsUnavailable,
          },
          action: _notificationStatus == 'unavailable'
              ? null
              : _SettingsTextButton(
                  key: const ValueKey('mcp-approval-notification-settings'),
                  onPressed: _requestingNotifications
                      ? null
                      : () => unawaited(_configureNotifications()),
                  child: Text(
                    _notificationStatus == 'notDetermined'
                        ? l10n.mcpApprovalEnableAction
                        : l10n.mcpApprovalSystemSettingsAction,
                  ),
                ),
        ),
        if (_showDetails) ...[
          const SizedBox(height: 8),
          Text(
            l10n.mcpApprovalWaitHint,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final serverState = ref.watch(mcpServerControllerProvider);
    final grants = ref.watch(mcpGrantsProvider).value ?? const <AgentGrant>[];
    final sessions =
        ref.watch(agentSessionsProvider).value ?? const <AgentSessionHandle>[];
    final hostNames = _mcpHostDisplayNames(ref);
    final url = _mcpServerUrl(serverState);
    final showStdioTab = capabilities.mcpStdioHelper;

    return SerlinkDialog(
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthManagement),
      title: Row(
        children: [
          Expanded(child: Text(l10n.settingsMcpSection)),
          _SettingsDetailsButton(
            key: const ValueKey('settings-mcp-details'),
            expanded: _showDetails,
            onPressed: () => setState(() => _showDetails = !_showDetails),
          ),
        ],
      ),
      content: SerlinkScrollView(
        key: const ValueKey('settings-mcp-scroll'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildServerCard(l10n, serverState, url),
            const SizedBox(height: 12),
            _buildNotificationCard(l10n),
            const SizedBox(height: 12),
            _McpHostPrivacySection(showDetails: _showDetails),
            const SizedBox(height: 12),
            const _McpCommandGuardSection(),
            const SizedBox(height: 12),
            _McpCommandApprovalSection(showDetails: _showDetails),
            const SizedBox(height: 12),
            const _McpSftpApprovalSection(),
            const SizedBox(height: 18),
            _buildConfigGroup(l10n, serverState, url, showStdioTab),
            if (showStdioTab) ...[
              const SizedBox(height: 18),
              _buildInstallGroup(l10n),
            ],
            const SizedBox(height: 18),
            _buildGrantsGroup(l10n, grants, hostNames),
            if (ref.watch(mcpActivityStoreProvider) case final store?) ...[
              const SizedBox(height: 18),
              _McpCard(
                children: [
                  _McpListItem(
                    icon: Icons.history,
                    title: l10n.agentActivityTitle,
                    subtitle: l10n.agentActivityNotice,
                    action: _SettingsTextButton(
                      key: const ValueKey('settings-mcp-activity'),
                      onPressed: () => _showMcpActivity(context, ref, store),
                      child: Text(l10n.settingsManageAction),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            _buildSessionsGroup(l10n, sessions, hostNames),
            const SizedBox(height: 4),
          ],
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.closeAction),
        ),
      ],
    );
  }

  Widget _buildServerCard(
    AppLocalizations l10n,
    McpServerState serverState,
    String? url,
  ) {
    final t = context.tokens;
    final running = serverState.running;
    final token = serverState.token;
    return _McpCard(
      children: [
        Row(
          children: [
            SizedBox.square(
              dimension: 18,
              child: Icon(Icons.dns_outlined, size: 16, color: t.textSecondary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        l10n.settingsMcpServerTitle,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: t.textPrimary,
                        ),
                      ),
                      StatusPill(
                        label: serverState.lastError != null
                            ? l10n.settingsMcpStatusError
                            : running
                            ? l10n.settingsMcpStatusRunning
                            : l10n.settingsMcpStatusStopped,
                        color: serverState.lastError != null
                            ? Theme.of(context).colorScheme.error
                            : running
                            ? t.accentPrimary
                            : t.textMuted,
                      ),
                    ],
                  ),
                  if (serverState.lastError != null || url != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      serverState.lastError ?? url!,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: t.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            _SettingsSwitch(
              key: const ValueKey('settings-mcp-server-switch'),
              semanticsLabel: l10n.settingsMcpServerSemantics,
              value: running,
              onChanged: (value) => unawaited(
                _setMcpServerEnabled(
                  ref,
                  value,
                ).then((_) => _refreshNotifications()),
              ),
            ),
          ],
        ),
        if (token != null || _showDetails) ...[
          const _McpCardGap(),
          Row(
            children: [
              SizedBox.square(
                dimension: 18,
                child: Icon(
                  Icons.key_outlined,
                  size: 16,
                  color: t.textSecondary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsMcpTokenTitle,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.textMuted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (token == null)
                      Text(
                        l10n.settingsMcpTokenNotAvailable,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: t.textMuted),
                      )
                    else
                      SerlinkScrollView(
                        key: const ValueKey('settings-mcp-token-scroll'),
                        scrollDirection: Axis.horizontal,
                        child: SelectableText(
                          token,
                          style: TextStyle(
                            color: t.textSecondary,
                            fontFamily: _mcpMonoFontFamily,
                            fontFamilyFallback: _mcpMonoFontFallback,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (token != null) ...[
                const SizedBox(width: 8),
                SerlinkIconButton(
                  key: const ValueKey('settings-mcp-token-copy-button'),
                  tooltip: l10n.settingsMcpTokenCopyTooltip,
                  constraints: const BoxConstraints.tightFor(
                    width: 30,
                    height: 30,
                  ),
                  iconSize: 15,
                  onPressed: () => unawaited(_copyMcpToken(context, token)),
                  icon: const Icon(Icons.copy_outlined),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildConfigGroup(
    AppLocalizations l10n,
    McpServerState serverState,
    String? url,
    bool showStdioTab,
  ) {
    final t = context.tokens;
    final effectiveTab = showStdioTab ? _tab : _McpConfigTab.http;
    final helperPath = _mcpStdioHelperPath();
    final helperInstalled = mcpStdioHelperFileExists(helperPath);
    final config = switch (effectiveTab) {
      _McpConfigTab.http =>
        url == null ? null : _mcpHttpClientConfig(url, serverState.token),
      _McpConfigTab.stdio =>
        helperInstalled ? _mcpStdioClientConfig(helperPath) : null,
    };
    final unavailableHint = switch (effectiveTab) {
      _McpConfigTab.http => l10n.settingsMcpHttpConfigNeedsServer,
      _McpConfigTab.stdio => l10n.settingsMcpStdioNotInstalled,
    };

    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showStdioTab)
          SerlinkSegmentedControl<_McpConfigTab>(
            compact: true,
            value: effectiveTab,
            segments: const [
              SerlinkSegment(
                value: _McpConfigTab.http,
                label: 'HTTP',
                icon: Icons.cloud_outlined,
              ),
              SerlinkSegment(
                value: _McpConfigTab.stdio,
                label: 'stdio',
                icon: Icons.terminal_outlined,
              ),
            ],
            onChanged: (tab) => setState(() => _tab = tab),
          ),
        if (config != null) ...[
          if (showStdioTab) const SizedBox(width: 8),
          SerlinkIconButton(
            key: ValueKey(
              effectiveTab == _McpConfigTab.http
                  ? 'settings-mcp-copy-http-config-button'
                  : 'settings-mcp-copy-stdio-config-button',
            ),
            tooltip: l10n.copyAction,
            constraints: const BoxConstraints.tightFor(width: 30, height: 30),
            iconSize: 15,
            onPressed: () => _copyMcpClientConfig(context, config),
            icon: const Icon(Icons.copy_outlined),
          ),
        ],
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final label = _McpGroupLabel(title: l10n.settingsMcpConfigTitle);
            if (showStdioTab &&
                (constraints.maxWidth < 420 ||
                    MediaQuery.textScalerOf(context).scale(14) > 18)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label,
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: controls,
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: label),
                const SizedBox(width: 12),
                controls,
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Container(
          key: const ValueKey('settings-mcp-config-preview'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: t.surfaceSunken,
            borderRadius: SerlinkRadii.control,
            border: Border.all(color: t.borderSubtle),
          ),
          child: config == null
              ? Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    unavailableHint,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: t.textMuted),
                  ),
                )
              : SerlinkScrollView(
                  key: const ValueKey('settings-mcp-config-scroll'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.all(14),
                  child: SelectableText.rich(
                    TextSpan(
                      style: const TextStyle(
                        fontFamily: _mcpMonoFontFamily,
                        fontFamilyFallback: _mcpMonoFontFallback,
                        fontSize: 12,
                        height: 1.5,
                      ).copyWith(color: t.textMuted),
                      children: _jsonHighlightSpans(config, t),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildInstallGroup(AppLocalizations l10n) {
    final t = context.tokens;
    final helperPath = _mcpStdioHelperPath();
    final helperInstalled = mcpStdioHelperFileExists(helperPath);
    final installer = ref.watch(agentConfigInstallerProvider);
    final skillState = ref.watch(mcpServerControllerProvider);
    final installations = skillState.agentSkills;
    final targets = installations.map((skill) => skill.target).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SerlinkPressable(
          key: const ValueKey('settings-mcp-install-toggle'),
          onTap: () {
            setState(() => _installExpanded = !_installExpanded);
            if (_installExpanded) {
              unawaited(
                ref
                    .read(mcpServerControllerProvider.notifier)
                    .refreshAgentSkills(),
              );
            }
          },
          borderRadius: SerlinkRadii.control,
          hoverColor: t.surfaceOverlay,
          pressedColor: t.textPrimary.withValues(alpha: 0.08),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Row(
              children: [
                Flexible(
                  child: _McpGroupLabel(title: l10n.settingsMcpInstallTitle),
                ),
                if (targets.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: t.surfaceSunken,
                      borderRadius: SerlinkRadii.pill,
                      border: Border.all(color: t.borderSubtle),
                    ),
                    child: Text(
                      '${targets.length}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: t.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                AnimatedRotation(
                  turns: _installExpanded ? 0.5 : 0,
                  duration: SerlinkDisclosureBody.durationOf(context),
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: t.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        SerlinkDisclosureBody(
          expanded: _installExpanded,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: targets.isEmpty
                ? _McpEmptyCard(
                    label: skillState.agentSkillsLoading
                        ? l10n.settingsMcpAgentsScanning
                        : l10n.settingsMcpInstallNoneDetected,
                  )
                : _McpCard(
                    children: [
                      Text(
                        l10n.settingsMcpGlobalSkillsHint,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: t.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      for (
                        var index = 0;
                        index < targets.length;
                        index += 1
                      ) ...[
                        if (index > 0) const _McpCardGap(),
                        if (helperInstalled)
                          _McpListItem.branded(
                            iconAsset: _mcpAgentIconAsset(targets[index].id),
                            title: targets[index].displayName,
                            subtitle: _mcpShortPath(targets[index].configPath),
                            action: _mcpInstallAction(
                              l10n,
                              installer,
                              targets[index],
                              helperPath,
                            ),
                          ),
                        if (helperInstalled) const SizedBox(height: 10),
                        _McpListItem(
                          icon: Icons.menu_book_outlined,
                          title:
                              '${targets[index].displayName} (${l10n.settingsMcpGlobalSkillTitle})',
                          subtitle:
                              '${_skillStatusLabel(l10n, installations[index].status)}\n${_mcpShortPath(installations[index].path)}',
                          action: _skillInstallAction(
                            l10n,
                            installations[index],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _mcpInstallAction(
    AppLocalizations l10n,
    AgentConfigInstaller installer,
    AgentConfigTarget target,
    String helperPath,
  ) {
    final status = installer.statusFor(target, helperPath: helperPath);
    if (status == AgentConfigStatus.installed) {
      final t = context.tokens;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 15, color: t.accentPrimary),
          const SizedBox(width: 5),
          Text(
            l10n.settingsMcpInstalledLabel,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: t.accentPrimary, fontWeight: FontWeight.w600),
          ),
        ],
      );
    }
    return _SettingsTextButton(
      key: ValueKey('settings-mcp-install-${target.id}'),
      onPressed: () =>
          unawaited(_installAgentConfig(installer, target, helperPath)),
      child: Text(
        status == AgentConfigStatus.outdated
            ? l10n.settingsMcpUpdateAction
            : l10n.settingsMcpInstallAction,
      ),
    );
  }

  Future<void> _installAgentConfig(
    AgentConfigInstaller installer,
    AgentConfigTarget target,
    String helperPath,
  ) async {
    final l10n = context.l10n;
    final skills = ref.read(agentSkillInstallerProvider);
    final server = ref.read(mcpServerControllerProvider.notifier);
    try {
      await installer.install(target, helperPath: helperPath);
      await skills.install(target);
      await server.refreshAgentSkills();
      if (!mounted) {
        return;
      }
      setState(() {});
      _showSnackBar(
        context,
        l10n.settingsMcpInstallSuccess(target.displayName),
      );
    } on Object catch (error) {
      if (mounted) {
        _showSnackBar(context, l10n.settingsMcpInstallFailed('$error'));
      }
    }
  }

  String _skillStatusLabel(AppLocalizations l10n, AgentSkillStatus status) =>
      switch (status) {
        AgentSkillStatus.notInstalled => l10n.settingsMcpSkillNotInstalled,
        AgentSkillStatus.installed => l10n.settingsMcpInstalledLabel,
        AgentSkillStatus.outdated => l10n.settingsMcpSkillOutdated,
        AgentSkillStatus.conflict => l10n.settingsMcpSkillConflict,
        AgentSkillStatus.unavailable => l10n.settingsMcpSkillUnavailable,
      };

  Widget _skillInstallAction(
    AppLocalizations l10n,
    AgentSkillInstallation skill,
  ) {
    final installed = skill.status == AgentSkillStatus.installed;
    return _SettingsTextButton(
      key: ValueKey('settings-mcp-skill-${skill.target.id}'),
      onPressed: installed || _installingSkills.contains(skill.target.id)
          ? null
          : () => unawaited(_installAgentSkill(skill)),
      child: Text(
        installed
            ? l10n.settingsMcpInstalledLabel
            : skill.status == AgentSkillStatus.conflict
            ? l10n.settingsMcpSkillReplace
            : skill.status == AgentSkillStatus.outdated
            ? l10n.settingsMcpUpdateAction
            : l10n.settingsMcpInstallAction,
      ),
    );
  }

  Future<void> _installAgentSkill(AgentSkillInstallation skill) async {
    final l10n = context.l10n;
    final installer = ref.read(agentSkillInstallerProvider);
    final server = ref.read(mcpServerControllerProvider.notifier);
    setState(() => _installingSkills.add(skill.target.id));
    try {
      final result = await installer.install(
        skill.target,
        replaceExisting: skill.status == AgentSkillStatus.conflict,
      );
      await server.refreshAgentSkills();
      if (mounted) {
        _showSnackBar(
          context,
          result.status == AgentSkillStatus.installed
              ? l10n.settingsMcpSkillInstalled(skill.target.displayName)
              : _skillStatusLabel(l10n, result.status),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        _showSnackBar(context, l10n.settingsMcpInstallFailed('$error'));
      }
    } finally {
      if (mounted) setState(() => _installingSkills.remove(skill.target.id));
    }
  }

  Widget _buildGrantsGroup(
    AppLocalizations l10n,
    List<AgentGrant> grants,
    Map<HostId, String> hostNames,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _McpGroupLabel(title: l10n.settingsMcpGrantsTitle),
        const SizedBox(height: 10),
        if (grants.isEmpty)
          _McpEmptyCard(
            label: ref.watch(mcpGrantsProvider).hasError
                ? l10n.settingsMcpAuthorizationUnavailable
                : l10n.settingsMcpGrantsEmpty,
          )
        else
          _McpCard(
            children: [
              for (var index = 0; index < grants.length; index += 1) ...[
                if (index > 0) const _McpCardGap(),
                _McpListItem(
                  icon: Icons.verified_user_outlined,
                  title: grants[index].clientName,
                  subtitle: grants[index].clientWide
                      ? grants[index].allowedHosts == null
                            ? l10n.settingsMcpRememberedClient
                            : '${l10n.agentScopeLimited} (${grants[index].allowedHosts!.length})'
                      : l10n.joinMetadata([
                          grants[index].isDiscovery
                              ? l10n.settingsMcpDiscoveryGrant
                              : _mcpHostLabel(hostNames, grants[index].hostId!),
                          if (grants[index].sessionId != null)
                            l10n.settingsMcpExistingConnectionGrant,
                          l10n.settingsMcpGrantExpiry,
                        ]),
                  action: Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      if (grants[index].clientWide)
                        _SettingsTextButton(
                          key: ValueKey(
                            'settings-mcp-host-scope-${grants[index].grantId}',
                          ),
                          onPressed: () =>
                              unawaited(_editAgentHosts(ref, grants[index])),
                          child: Text(l10n.agentScopeTitle),
                        ),
                      _SettingsTextButton(
                        key: ValueKey(
                          'settings-mcp-grant-revoke-${grants[index].grantId}',
                        ),
                        onPressed: () => unawaited(
                          _revokeAgentGrant(ref, grants[index].grantId),
                        ),
                        child: Text(l10n.settingsMcpRevokeAction),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildSessionsGroup(
    AppLocalizations l10n,
    List<AgentSessionHandle> sessions,
    Map<HostId, String> hostNames,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _McpGroupLabel(title: l10n.settingsMcpSessionsTitle),
        const SizedBox(height: 10),
        if (sessions.isEmpty)
          _McpEmptyCard(label: l10n.settingsMcpSessionsEmpty)
        else
          _McpCard(
            children: [
              for (var index = 0; index < sessions.length; index += 1) ...[
                if (index > 0) const _McpCardGap(),
                _McpListItem(
                  icon: Icons.smart_toy_outlined,
                  title: sessions[index].clientName,
                  subtitle: l10n.joinMetadata([
                    _mcpHostLabel(hostNames, sessions[index].hostId),
                    sessions[index].state.name,
                    l10n.settingsMcpSessionOpenedAt(
                      _mcpTimeLabel(sessions[index].openedAt),
                    ),
                  ]),
                  action: _SettingsTextButton(
                    key: ValueKey(
                      'settings-mcp-session-close-${sessions[index].sessionId.value}',
                    ),
                    onPressed: () => unawaited(
                      _closeAgentSession(ref, sessions[index].sessionId),
                    ),
                    child: Text(l10n.closeAction),
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _McpHostPrivacySection extends ConsumerStatefulWidget {
  const _McpHostPrivacySection({required this.showDetails});

  final bool showDetails;
  @override
  ConsumerState<_McpHostPrivacySection> createState() =>
      _McpHostPrivacySectionState();
}

class _McpHostPrivacySectionState
    extends ConsumerState<_McpHostPrivacySection> {
  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final setting = ref.watch(mcpStrictHostPrivacyProvider);
    return _McpCard(
      children: [
        _McpListItem(
          icon: Icons.visibility_off_outlined,
          title: l10n.settingsMcpStrictPrivacy,
          subtitle: setting.hasError
              ? l10n.settingsMcpPrivacyUnavailable
              : widget.showDetails
              ? l10n.settingsMcpStrictPrivacyDescription
              : setting.value == null
              ? null
              : setting.value!
              ? l10n.settingsMcpPrivacyStrictSummary
              : l10n.settingsMcpPrivacyFullSummary,
          action: _SettingsSwitch(
            key: const ValueKey('settings-mcp-strict-privacy'),
            semanticsLabel: l10n.settingsMcpStrictPrivacy,
            value: setting.value ?? true,
            onChanged: _saving || !setting.hasValue
                ? null
                : (value) async {
                    setState(() => _saving = true);
                    try {
                      await ref
                          .read(mcpHostVisibilityProvider)
                          .saveStrict(value);
                      ref.invalidate(mcpStrictHostPrivacyProvider);
                    } on Object {
                      if (context.mounted) {
                        _showSnackBar(
                          context,
                          l10n.settingsMcpPrivacyUnavailable,
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _saving = false);
                    }
                  },
          ),
        ),
      ],
    );
  }
}

/// Sunken rounded card grouping rows inside the MCP manager dialog.
class _McpCard extends StatelessWidget {
  const _McpCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.surfaceSunken,
        borderRadius: SerlinkRadii.control,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _McpCardGap extends StatelessWidget {
  const _McpCardGap();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 1, indent: 28, color: context.tokens.borderSubtle),
    );
  }
}

class _McpGroupLabel extends StatelessWidget {
  const _McpGroupLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Text(
      title,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: t.textMuted,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
      ),
    );
  }
}

class _McpEmptyCard extends StatelessWidget {
  const _McpEmptyCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return _McpCard(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: t.textSecondary),
        ),
      ],
    );
  }
}

class _McpListItem extends StatelessWidget {
  const _McpListItem({
    required IconData this.icon,
    required this.title,
    required this.subtitle,
    required this.action,
  }) : iconAsset = null;

  const _McpListItem.branded({
    required this.iconAsset,
    required this.title,
    required this.subtitle,
    required this.action,
  }) : icon = null;

  final IconData? icon;
  final String? iconAsset;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final asset = iconAsset;
    final labels = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w600, color: t.textPrimary),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: t.textSecondary),
          ),
        ],
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            action != null &&
            action is! _SettingsSwitch &&
            (constraints.maxWidth < 460 ||
                MediaQuery.textScalerOf(context).scale(14) > 18);
        return Row(
          crossAxisAlignment: stacked
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 18,
              child: asset != null
                  ? Image.asset(
                      asset,
                      width: 18,
                      height: 18,
                      color: t.textPrimary,
                      colorBlendMode: BlendMode.modulate,
                    )
                  : Icon(icon, size: 16, color: t.textSecondary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        labels,
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: action,
                        ),
                      ],
                    )
                  : labels,
            ),
            if (!stacked && action != null) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * .48,
                ),
                child: action!,
              ),
            ],
          ],
        );
      },
    );
  }
}

String _mcpAgentIconAsset(String agentId) {
  final name = switch (agentId) {
    'claude-code' => 'claude',
    'cursor' => 'cursor',
    'windsurf' => 'windsurf',
    'kimi-code' => 'kimi',
    'opencode' => 'opencode',
    'codex' => 'openai',
    'antigravity' => 'antigravity',
    _ => 'opencode',
  };
  return 'assets/brands/$name.png';
}

String _mcpShortPath(String path) {
  final home = Platform.environment['HOME'] ?? '';
  if (home.isNotEmpty && path.startsWith(home)) {
    return '~${path.substring(home.length)}';
  }
  return path;
}

/// Lightweight JSON syntax highlighting for the client-config preview. A
/// single regex pass: strings are consumed whole (so `:` inside a string is
/// never mistaken for a key separator), and a string becomes a key only when
/// followed by `:`.
final RegExp _jsonTokenPattern = RegExp(
  r'(?<str>"(?:\\.|[^"\\])*")'
  r'|(?<num>-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)'
  r'|(?<lit>\b(?:true|false|null)\b)',
);

List<TextSpan> _jsonHighlightSpans(String text, SerlinkTokens t) {
  final spans = <TextSpan>[];
  var index = 0;
  for (final match in _jsonTokenPattern.allMatches(text)) {
    if (match.start > index) {
      spans.add(TextSpan(text: text.substring(index, match.start)));
    }
    final token = match.group(0)!;
    final Color color;
    if (match.namedGroup('str') != null) {
      final isKey = text.substring(match.end).trimLeft().startsWith(':');
      color = isKey ? t.accentPrimary : t.statusSuccess;
    } else if (match.namedGroup('num') != null) {
      color = t.statusWarning;
    } else {
      color = t.accentSecondary;
    }
    spans.add(
      TextSpan(
        text: token,
        style: TextStyle(color: color),
      ),
    );
    index = match.end;
  }
  if (index < text.length) {
    spans.add(TextSpan(text: text.substring(index)));
  }
  return spans;
}

/// Explicit monospace stack for code/JSON rendering — the generic 'monospace'
/// alias does not resolve to a real mono face on every platform.
const String _mcpMonoFontFamily = 'Menlo';
const List<String> _mcpMonoFontFallback = [
  'SF Mono',
  'Consolas',
  'Cascadia Mono',
  'DejaVu Sans Mono',
  'Courier New',
];

/// Best-effort host display-name lookup; empty while the vault is locked.
Map<HostId, String> _mcpHostDisplayNames(WidgetRef ref) {
  final vault = ref.watch(vaultSessionControllerProvider).value;
  if (vault == null || vault.vaultState != VaultState.unlocked) {
    return const {};
  }
  final hosts = ref.watch(hostSummariesProvider(vault.unlockGeneration)).value;
  return {
    for (final host in hosts ?? const <HostSummary>[])
      host.id: host.displayName,
  };
}

String _mcpHostLabel(Map<HostId, String> hostNames, HostId hostId) {
  return hostNames[hostId] ?? hostId.value;
}

String _mcpTimeLabel(DateTime openedAt) {
  final local = openedAt.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

Future<void> _setMcpServerEnabled(WidgetRef ref, bool enabled) async {
  final notifier = ref.read(mcpServerControllerProvider.notifier);
  if (enabled) {
    await notifier.start();
    await const McpApprovalNotifications().requestPermission();
  } else {
    await notifier.stop();
  }
}

Future<void> _closeAgentSession(WidgetRef ref, SessionId sessionId) async {
  try {
    await ref.read(agentSessionBridgeProvider).closeSession(sessionId);
  } on Object {
    // The session may already be gone; the list refresh reflects that.
  }
}

Future<void> _editAgentHosts(WidgetRef ref, AgentGrant grant) async {
  final context = ref.context;
  final l10n = context.l10n;
  var all = grant.allowedHosts == null;
  var query = '';
  final selected = <HostId>{...?grant.allowedHosts};
  final snapshot = ref.read(vaultSessionControllerProvider).value;
  if (snapshot == null || snapshot.vaultState != VaultState.unlocked) {
    _showSnackBar(context, l10n.settingsMcpAuthorizationUnavailable);
    return;
  }
  final saved = await showSerlinkDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) => Consumer(
        builder: (context, dialogRef, _) {
          final current = dialogRef.watch(vaultSessionControllerProvider).value;
          final unlocked =
              current?.vaultState == VaultState.unlocked &&
              current?.unlockGeneration == snapshot.unlockGeneration;
          final hosts = unlocked
              ? dialogRef
                    .watch(hostSummariesProvider(snapshot.unlockGeneration))
                    .value
              : null;
          final matches = filterHostSummaries(hosts ?? const [], query);
          return SerlinkDialog(
            maxWidth: _adaptiveDialogWidth(context, 480),
            title: Text('${l10n.agentScopeTitle} (${grant.clientName})'),
            content: hosts == null
                ? Text(l10n.settingsMcpAuthorizationUnavailable)
                : SerlinkScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SerlinkCheckboxListTile(
                          value: all,
                          onChanged: (value) => update(() {
                            all = value ?? false;
                            query = '';
                          }),
                          title: Text(l10n.agentScopeAll),
                        ),
                        if (!all) ...[
                          const SizedBox(height: 10),
                          Text(
                            '${l10n.agentScopeLimited} (${selected.length})',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (hosts.length > 4) ...[
                            const SizedBox(height: 8),
                            SerlinkTextField(
                              key: const ValueKey('mcp-scope-filter'),
                              autocorrect: false,
                              enableSuggestions: false,
                              textInputAction: TextInputAction.search,
                              onChanged: (text) => update(() => query = text),
                              decoration: InputDecoration(
                                hintText: l10n.searchHostsPlaceholder,
                                prefixIcon: const Icon(Icons.search, size: 18),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          if (matches.isEmpty)
                            Text(
                              hosts.isEmpty
                                  ? l10n.hostsEmptyTitle
                                  : l10n.hostsNoMatchesTitle,
                            )
                          else
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: math.min(
                                  300.0,
                                  MediaQuery.sizeOf(context).height * .36,
                                ),
                              ),
                              child: SerlinkScrollFade(
                                child: ListView.builder(
                                  key: ValueKey('mcp-scope-list-$query'),
                                  primary: false,
                                  shrinkWrap: true,
                                  padding: EdgeInsets.zero,
                                  itemCount: matches.length,
                                  itemBuilder: (context, index) {
                                    final host = matches[index];
                                    final address = host.username.isEmpty
                                        ? '${host.hostname}:${host.port}'
                                        : '${host.username}@${host.hostname}:${host.port}';
                                    return SerlinkCheckboxListTile(
                                      key: ValueKey(
                                        'mcp-scope-host-${host.id.value}',
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                      value: selected.contains(host.id),
                                      onChanged: (value) => update(() {
                                        if (value == true) {
                                          selected.add(host.id);
                                        } else {
                                          selected.remove(host.id);
                                        }
                                      }),
                                      title: Text(
                                        host.displayName,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        address,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                        ],
                        const SizedBox(height: 14),
                        Text(
                          l10n.agentScopeNotice,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
            actions: [
              SerlinkTextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancelAction),
              ),
              SerlinkFilledButton(
                onPressed: hosts == null
                    ? null
                    : () => Navigator.pop(context, true),
                child: Text(l10n.saveAction),
              ),
            ],
          );
        },
      ),
    ),
  );
  if (saved != true || !context.mounted) return;
  final vault = ref.read(vaultSessionControllerProvider).value;
  if (vault?.vaultState != VaultState.unlocked ||
      vault?.unlockGeneration != snapshot.unlockGeneration) {
    return;
  }
  final service = ref.read(mcpAuthorizationServiceProvider);
  final bridge = ref.read(agentSessionBridgeProvider);
  try {
    await service.setHostAccess(grant.grantId, all ? null : selected);
    for (final entry in bridge.sessions.where(
      (s) => s.grantId == grant.grantId,
    )) {
      await bridge.closeSession(entry.sessionId, keepConnection: true);
    }
  } on Object {
    if (context.mounted) {
      _showSnackBar(context, l10n.settingsMcpAuthorizationUnavailable);
    }
  }
}

Future<void> _revokeAgentGrant(WidgetRef ref, String grantId) async {
  final context = ref.context;
  final service = ref.read(mcpAuthorizationServiceProvider);
  final bridge = ref.read(agentSessionBridgeProvider);
  final sessions = bridge.sessions
      .where((session) => session.grantId == grantId)
      .toList();
  try {
    try {
      await service.revokeGrant(grantId);
    } finally {
      for (final session in sessions) {
        await bridge.closeSession(session.sessionId, keepConnection: true);
      }
    }
  } on Object {
    if (context.mounted) {
      _showSnackBar(context, context.l10n.settingsMcpAuthorizationUnavailable);
    }
  }
}

String _mcpHttpClientConfig(String url, String? token) {
  return const JsonEncoder.withIndent('  ').convert({
    'mcpServers': {
      'serlink': {
        'type': 'http',
        'url': url,
        'headers': {'Authorization': 'Bearer ${token ?? ''}'},
      },
    },
  });
}

String _mcpStdioClientConfig(String helperPath) {
  return const JsonEncoder.withIndent('  ').convert({
    'mcpServers': {
      'serlink': {'type': 'stdio', 'command': helperPath},
    },
  });
}

/// The stdio helper ships next to the app executable inside the bundle at
/// `Contents/MacOS/serlink-mcp`.
String _mcpStdioHelperPath() {
  return p.join(File(Platform.resolvedExecutable).parent.path, 'serlink-mcp');
}

/// Existence check for the stdio helper binary. A static seam so widget
/// tests can simulate both the installed and the missing state.
bool Function(String path) mcpStdioHelperFileExists = _fileExistsSync;

bool _fileExistsSync(String path) => File(path).existsSync();

Future<void> _copyMcpClientConfig(BuildContext context, String config) async {
  await Clipboard.setData(ClipboardData(text: config));
  if (context.mounted) {
    _showSnackBar(context, context.l10n.settingsMcpConfigCopied);
  }
}

Future<void> _copyMcpToken(BuildContext context, String token) async {
  await Clipboard.setData(ClipboardData(text: token));
  if (context.mounted) {
    _showSnackBar(context, context.l10n.settingsMcpTokenCopied);
  }
}
