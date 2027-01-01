part of '../workspace_screen.dart';

enum _HostAuthInputMode { password, privateKey, sshAgent, savedOrNone }

enum _HostFormMode { add, edit, duplicate }

class _HostFormDialog extends ConsumerStatefulWidget {
  const _HostFormDialog({
    this.host,
    this.mode = _HostFormMode.add,
    this.initialGroupId,
  }) : assert(
         mode == _HostFormMode.add || host != null,
         'Editing or duplicating a host requires a source host.',
       );

  final HostSummary? host;
  final _HostFormMode mode;
  final String? initialGroupId;

  @override
  ConsumerState<_HostFormDialog> createState() => _HostFormDialogState();
}

class _HostFormDialogState extends ConsumerState<_HostFormDialog> {
  final TextEditingController _displayNameController = TextEditingController();
  final TextEditingController _hostnameController = TextEditingController();
  final TextEditingController _portController = TextEditingController(
    text: '22',
  );
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _privateKeyController = TextEditingController();
  final TextEditingController _agentSocketController = TextEditingController();
  final TextEditingController _agentPublicKeyController =
      TextEditingController();
  final TextEditingController _keyPassphraseController =
      TextEditingController();
  final TextEditingController _startupCommandsController =
      TextEditingController();
  final TextEditingController _remoteSessionNameController =
      TextEditingController(text: 'serlink');
  final TextEditingController _tagsController = TextEditingController();
  final TextEditingController _newGroupController = TextEditingController();
  final TextEditingController _sftpDefaultDirectoryController =
      TextEditingController(text: '/');
  final TextEditingController _connectTimeoutController = TextEditingController(
    text: '20',
  );
  final TextEditingController _keepAliveIntervalController =
      TextEditingController(text: '10');
  final TextEditingController _reconnectAttemptsController =
      TextEditingController(text: '0');
  final TextEditingController _reconnectBackoffController =
      TextEditingController(text: '5');
  final TextEditingController _localForwardLocalPortController =
      TextEditingController();
  final TextEditingController _localForwardRemoteHostController =
      TextEditingController(text: '127.0.0.1');
  final TextEditingController _localForwardRemotePortController =
      TextEditingController();
  final TextEditingController _remoteForwardBindHostController =
      TextEditingController(text: '127.0.0.1');
  final TextEditingController _remoteForwardBindPortController =
      TextEditingController();
  final TextEditingController _remoteForwardLocalHostController =
      TextEditingController(text: '127.0.0.1');
  final TextEditingController _remoteForwardLocalPortController =
      TextEditingController();
  final TextEditingController _dynamicForwardBindHostController =
      TextEditingController(text: '127.0.0.1');
  final TextEditingController _dynamicForwardBindPortController =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();

  _HostAuthInputMode _authMode = _HostAuthInputMode.password;
  List<IdentityConfig> _identityOptions = const [];
  Map<HostId, HostSummary> _jumpHostOptions = const {};
  List<String> _groupOptions = const [];
  String? _selectedGroup;
  bool _creatingNewGroup = false;
  Set<IdentityId> _selectedIdentityIds = const {};
  List<HostId> _selectedJumpHostIds = const [];
  List<HostLocalPortForward> _localForwards = const [];
  List<HostRemotePortForward> _remoteForwards = const [];
  List<HostDynamicPortForward> _dynamicForwards = const [];
  HostRemoteSessionManager _remoteSessionManager =
      HostRemoteSessionManager.auto;
  bool _showAuthentication = true;
  bool _showRouting = true;
  bool _showStartup = false;
  bool _showRemoteSession = false;
  bool _showPortForwarding = false;
  bool _showSftp = false;
  bool _showAdvancedConnection = false;
  bool _remoteSessionEnabled = false;
  bool _remoteSessionCreateIfMissing = true;
  bool _remoteSessionFallbackToShell = true;
  bool _writeBackToSshConfig = false;
  bool _passwordVisible = false;
  bool _loadingOptions = true;
  bool _saving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final host = widget.host;
    if (host == null) {
      _selectedGroup = widget.initialGroupId;
      return;
    }
    _authMode = _HostAuthInputMode.savedOrNone;
    _displayNameController.text = host.displayName;
    _hostnameController.text = host.hostname;
    _portController.text = host.port.toString();
    _usernameController.text = host.username;
    _tagsController.text = host.tags.join(', ');
    unawaited(_loadOptions());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.mode == _HostFormMode.add && _loadingOptions) {
      unawaited(_loadOptions());
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _hostnameController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _privateKeyController.dispose();
    _agentSocketController.dispose();
    _agentPublicKeyController.dispose();
    _keyPassphraseController.dispose();
    _startupCommandsController.dispose();
    _remoteSessionNameController.dispose();
    _tagsController.dispose();
    _newGroupController.dispose();
    _sftpDefaultDirectoryController.dispose();
    _connectTimeoutController.dispose();
    _keepAliveIntervalController.dispose();
    _reconnectAttemptsController.dispose();
    _reconnectBackoffController.dispose();
    _localForwardLocalPortController.dispose();
    _localForwardRemoteHostController.dispose();
    _localForwardRemotePortController.dispose();
    _remoteForwardBindHostController.dispose();
    _remoteForwardBindPortController.dispose();
    _remoteForwardLocalHostController.dispose();
    _remoteForwardLocalPortController.dispose();
    _dynamicForwardBindHostController.dispose();
    _dynamicForwardBindPortController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildWriteBackSwitch(AppLocalizations l10n, {required bool blocked}) {
    final tile = SerlinkSwitchListTile(
      key: const ValueKey('host-ssh-config-writeback-switch'),
      value: _writeBackToSshConfig,
      onChanged: blocked
          ? null
          : (value) {
              setState(() {
                _writeBackToSshConfig = value;
              });
            },
      title: Text(l10n.hostWriteBackToSshConfigTitle),
      contentPadding: EdgeInsets.zero,
    );
    if (!blocked) {
      return tile;
    }
    return SerlinkTooltip(
      message: l10n.hostWriteBackToSshConfigNoPermissionTooltip,
      child: tile,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<MacOsSshConfigStartupState>(macOsSshConfigStartupProvider, (
      previous,
      next,
    ) {
      if (previous?.phase == MacOsSshConfigStartupPhase.importing &&
          next.phase == MacOsSshConfigStartupPhase.idle) {
        unawaited(_loadOptions());
      }
    });
    final l10n = context.l10n;
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final layout = _HostFormDialogLayout.resolve(context, capabilities);
    final writebackBlocked =
        capabilities.sshConfigImport &&
        ref.watch(macOsSshConfigWritebackProvider).phase ==
            MacOsSshConfigWritebackPhase.blocked;

    return SerlinkDialog(
      maxWidth: layout.dialogWidth,
      style: layout.dialogStyle,
      title: Text(_title(l10n)),
      titlePadding: layout.titlePadding,
      contentPadding: layout.contentPadding,
      actionsPadding: layout.actionsPadding,
      content: _EditorContent(
        error: _errorMessage,
        child: _DialogScrollFrame(
          key: const ValueKey('host-form-scroll-frame'),
          width: layout.contentWidth,
          height: capabilities.isIOS ? double.infinity : layout.contentHeight,
          controller: _scrollController,
          fillHeight: true,
          padding: layout.scrollPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HostFormSection(
                title: l10n.hostSectionConnection,
                icon: Icons.dns_outlined,
                padding: layout.sectionPadding,
                child: Column(
                  children: [
                    SerlinkTextField(
                      key: const ValueKey('host-display-name-field'),
                      controller: _displayNameController,
                      decoration: InputDecoration(
                        labelText: l10n.hostDisplayNameOptionalLabel,
                        hintText: l10n.hostDisplayNameHostnameHint,
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: layout.fieldGap),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: SerlinkTextField(
                            key: const ValueKey('host-hostname-field'),
                            controller: _hostnameController,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              labelText: l10n.hostHostnameLabel,
                            ),
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                        SizedBox(width: layout.inlineGap),
                        Expanded(
                          child: SerlinkTextField(
                            key: const ValueKey('host-port-field'),
                            controller: _portController,
                            decoration: InputDecoration(
                              labelText: l10n.hostPortLabel,
                            ),
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: layout.fieldGap),
                    _HostGroupField(
                      groupOptions: _groupOptions,
                      selectedGroup: _selectedGroup,
                      creatingNewGroup: _creatingNewGroup,
                      newGroupController: _newGroupController,
                      fieldGap: layout.fieldGap,
                      onChanged: (value) {
                        setState(() {
                          if (value.isEmpty) {
                            _selectedGroup = null;
                            _creatingNewGroup = false;
                          } else if (value == _kNewGroupSentinel) {
                            _creatingNewGroup = true;
                          } else {
                            _selectedGroup = value;
                            _creatingNewGroup = false;
                          }
                        });
                      },
                    ),
                    if (capabilities.sshConfigImport) ...[
                      SizedBox(height: layout.fieldGap),
                      _buildWriteBackSwitch(l10n, blocked: writebackBlocked),
                    ],
                  ],
                ),
              ),
              SizedBox(height: layout.sectionGap),
              _HostCollapsibleSection(
                title: l10n.hostSectionAuthentication,
                icon: Icons.lock_outline_rounded,
                expanded: _showAuthentication,
                compact: layout.compact,
                onToggle: () {
                  setState(() {
                    _showAuthentication = !_showAuthentication;
                  });
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SerlinkTextField(
                      key: const ValueKey('host-username-field'),
                      controller: _usernameController,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.hostUsernameLabel,
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    SizedBox(height: layout.fieldGap),
                    _HostAuthenticationFields(
                      authMode: _authMode,
                      loadingOptions: _loadingOptions,
                      passwordController: _passwordController,
                      passwordVisible: _passwordVisible,
                      privateKeyController: _privateKeyController,
                      keyPassphraseController: _keyPassphraseController,
                      agentSocketController: _agentSocketController,
                      agentPublicKeyController: _agentPublicKeyController,
                      showSshAgent: capabilities.sshAgentAuth,
                      identityOptions: _identityOptions,
                      selectedIdentityIds: _selectedIdentityIds,
                      onAuthModeChanged: (authMode) {
                        setState(() {
                          _authMode = authMode;
                        });
                      },
                      onTogglePasswordVisible: () {
                        setState(() {
                          _passwordVisible = !_passwordVisible;
                        });
                      },
                      onToggleIdentity: _toggleIdentity,
                      onSwapIdentities: _swapIdentities,
                      onEditIdentity: _editIdentity,
                      onDeleteIdentity: _deleteIdentity,
                      onSubmit: _save,
                      compact: layout.compact,
                    ),
                  ],
                ),
              ),
              SizedBox(height: layout.sectionGap),
              _HostCollapsibleSection(
                title: l10n.hostSectionStartup,
                icon: Icons.rocket_launch_outlined,
                expanded: _showStartup,
                compact: layout.compact,
                onToggle: () {
                  setState(() {
                    _showStartup = !_showStartup;
                  });
                },
                child: Column(
                  children: [
                    SerlinkTextField(
                      key: const ValueKey('host-startup-commands-field'),
                      controller: _startupCommandsController,
                      autocorrect: false,
                      enableSuggestions: false,
                      minLines: 2,
                      maxLines: 5,
                      decoration: InputDecoration(
                        labelText: l10n.hostStartupCommandsLabel,
                      ),
                    ),
                    SizedBox(height: layout.fieldGap),
                    SerlinkTextField(
                      controller: _tagsController,
                      decoration: InputDecoration(
                        labelText: l10n.hostTagsLabel,
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _save(),
                    ),
                  ],
                ),
              ),
              SizedBox(height: layout.sectionGap),
              _HostCollapsibleSection(
                title: l10n.hostRemoteSessionTitle,
                icon: Icons.terminal_outlined,
                expanded: _showRemoteSession,
                compact: layout.compact,
                onToggle: () {
                  setState(() {
                    _showRemoteSession = !_showRemoteSession;
                  });
                },
                child: _RemoteSessionSection(
                  enabled: _remoteSessionEnabled,
                  manager: _remoteSessionManager,
                  sessionNameController: _remoteSessionNameController,
                  createIfMissing: _remoteSessionCreateIfMissing,
                  fallbackToShell: _remoteSessionFallbackToShell,
                  compact: layout.compact,
                  onEnabledChanged: (value) {
                    setState(() {
                      _remoteSessionEnabled = value;
                    });
                  },
                  onManagerChanged: (value) {
                    setState(() {
                      _remoteSessionManager = value;
                    });
                  },
                  onCreateIfMissingChanged: (value) {
                    setState(() {
                      _remoteSessionCreateIfMissing = value;
                    });
                  },
                  onFallbackToShellChanged: (value) {
                    setState(() {
                      _remoteSessionFallbackToShell = value;
                    });
                  },
                ),
              ),
              if (_jumpHostOptions.isNotEmpty ||
                  _selectedJumpHostIds.isNotEmpty) ...[
                SizedBox(height: layout.sectionGap),
                _HostCollapsibleSection(
                  title: l10n.hostSectionRouting,
                  icon: Icons.alt_route_rounded,
                  expanded: _showRouting,
                  compact: layout.compact,
                  onToggle: () {
                    setState(() {
                      _showRouting = !_showRouting;
                    });
                  },
                  child: _JumpHostSelectionSection(
                    hosts: _jumpHostOptions,
                    selectedHostIds: _selectedJumpHostIds,
                    enabled: !_loadingOptions && !_saving,
                    onChanged: (ids) =>
                        setState(() => _selectedJumpHostIds = ids),
                  ),
                ),
              ],
              SizedBox(height: layout.sectionGap),
              _HostCollapsibleSection(
                title: l10n.hostSectionPortForwarding,
                icon: Icons.settings_ethernet,
                expanded: _showPortForwarding,
                compact: layout.compact,
                onToggle: () {
                  setState(() {
                    _showPortForwarding = !_showPortForwarding;
                  });
                },
                child: _HostPortForwardingSection(
                  localForwards: _localForwards,
                  remoteForwards: _remoteForwards,
                  dynamicForwards: _dynamicForwards,
                  localPortController: _localForwardLocalPortController,
                  localRemoteHostController: _localForwardRemoteHostController,
                  localRemotePortController: _localForwardRemotePortController,
                  remoteBindHostController: _remoteForwardBindHostController,
                  remoteBindPortController: _remoteForwardBindPortController,
                  remoteLocalHostController: _remoteForwardLocalHostController,
                  remoteLocalPortController: _remoteForwardLocalPortController,
                  dynamicBindHostController: _dynamicForwardBindHostController,
                  dynamicBindPortController: _dynamicForwardBindPortController,
                  onAddLocal: _addLocalForward,
                  onRemoveLocal: _removeLocalForward,
                  onAddRemote: _addRemoteForward,
                  onRemoveRemote: _removeRemoteForward,
                  onAddDynamic: _addDynamicForward,
                  onRemoveDynamic: _removeDynamicForward,
                ),
              ),
              SizedBox(height: layout.sectionGap),
              _HostCollapsibleSection(
                title: l10n.hostSftpAction,
                icon: Icons.folder_open_outlined,
                expanded: _showSftp,
                compact: layout.compact,
                onToggle: () {
                  setState(() {
                    _showSftp = !_showSftp;
                  });
                },
                child: SerlinkTextField(
                  key: const ValueKey('host-sftp-default-directory-field'),
                  controller: _sftpDefaultDirectoryController,
                  decoration: InputDecoration(
                    labelText: l10n.hostStartFolderLabel,
                  ),
                  textInputAction: TextInputAction.next,
                ),
              ),
              SizedBox(height: layout.sectionGap),
              _AdvancedConnectionSettingsSection(
                expanded: _showAdvancedConnection,
                connectTimeoutController: _connectTimeoutController,
                keepAliveIntervalController: _keepAliveIntervalController,
                reconnectAttemptsController: _reconnectAttemptsController,
                reconnectBackoffController: _reconnectBackoffController,
                compact: layout.compact,
                onToggle: () {
                  setState(() {
                    _showAdvancedConnection = !_showAdvancedConnection;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          size: layout.buttonSize,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancelAction),
        ),
        SerlinkFilledButton(
          key: const ValueKey('host-save-button'),
          size: layout.buttonSize,
          onPressed: _saving || _loadingOptions ? null : _save,
          child: Text(_saving ? l10n.savingAction : l10n.saveAction),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_saving || _loadingOptions) return;
    final port = _parsePort(_portController.text);
    if (port == null) {
      setState(() {
        _errorMessage = context.l10n.hostPortNumberError;
      });
      return;
    }
    final groupId = _creatingNewGroup
        ? _newGroupController.text.trim()
        : _selectedGroup;
    if (_creatingNewGroup && groupId != null) {
      if (groupId.isEmpty || groupId == _kNewGroupSentinel) {
        setState(() => _errorMessage = context.l10n.hostGroupNameRequired);
        return;
      }
      if (_groupOptions.any(
        (group) => group.toLowerCase() == groupId.toLowerCase(),
      )) {
        setState(() => _errorMessage = context.l10n.hostGroupNameExists);
        return;
      }
    }
    final connectionSettings = _parseConnectionSettings();
    if (connectionSettings == null) {
      return;
    }
    final portForwarding = HostPortForwardingSettings(
      localForwards: _localForwards,
      remoteForwards: _remoteForwards,
      dynamicForwards: _dynamicForwards,
    );

    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      final service = ref.read(hostWriteServiceProvider);
      final host = widget.host;
      final startupCommands = _parseStartupCommands(
        _startupCommandsController.text,
      );
      final remoteSessionSettings = HostRemoteSessionSettings(
        enabled: _remoteSessionEnabled,
        manager: _remoteSessionManager,
        sessionName: _remoteSessionNameController.text,
        createIfMissing: _remoteSessionCreateIfMissing,
        fallbackToShell: _remoteSessionFallbackToShell,
      );
      final jumpHostIds = _selectedJumpHostIds.toList(growable: false);
      if (widget.mode == _HostFormMode.edit && host != null) {
        await service.updateHostMetadata(
          HostMetadataDraft(
            id: host.id,
            newCredential: _newCredentialDraft(),
            displayName: _displayNameController.text,
            hostname: _hostnameController.text,
            port: port,
            username: _usernameController.text,
            tags: _parseTags(_tagsController.text),
            identityIds: _selectedIdentityIds.toList(growable: false),
            startupCommands: startupCommands,
            jumpHostIds: jumpHostIds,
            sftpDefaultDirectory: _sftpDefaultDirectoryController.text,
            portForwarding: portForwarding,
            connectionSettings: connectionSettings,
            remoteSessionSettings: remoteSessionSettings,
            groupId: groupId,
            writeBackToSshConfig: _writeBackToSshConfig,
          ),
        );
      } else if (widget.mode == _HostFormMode.duplicate && host != null) {
        await service.duplicateHost(
          DuplicateHostDraft(
            sourceHostId: host.id,
            newCredential: _newCredentialDraft(),
            displayName: _displayNameController.text,
            hostname: _hostnameController.text,
            port: port,
            username: _usernameController.text,
            tags: _parseTags(_tagsController.text),
            identityIds: _selectedIdentityIds.toList(growable: false),
            startupCommands: startupCommands,
            jumpHostIds: jumpHostIds,
            sftpDefaultDirectory: _sftpDefaultDirectoryController.text,
            portForwarding: portForwarding,
            connectionSettings: connectionSettings,
            remoteSessionSettings: remoteSessionSettings,
            groupId: groupId,
            writeBackToSshConfig: _writeBackToSshConfig,
          ),
        );
      } else if (_authMode == _HostAuthInputMode.password) {
        await service.createPasswordHost(
          PasswordHostDraft(
            displayName: _displayNameController.text,
            hostname: _hostnameController.text,
            port: port,
            username: _usernameController.text,
            password: _passwordController.text,
            tags: _parseTags(_tagsController.text),
            startupCommands: startupCommands,
            jumpHostIds: jumpHostIds,
            sftpDefaultDirectory: _sftpDefaultDirectoryController.text,
            portForwarding: portForwarding,
            connectionSettings: connectionSettings,
            remoteSessionSettings: remoteSessionSettings,
            groupId: groupId,
            writeBackToSshConfig: _writeBackToSshConfig,
          ),
        );
      } else if (_authMode == _HostAuthInputMode.privateKey) {
        await service.createPrivateKeyHost(
          PrivateKeyHostDraft(
            displayName: _displayNameController.text,
            hostname: _hostnameController.text,
            port: port,
            username: _usernameController.text,
            privateKeyPem: _privateKeyController.text,
            privateKeyPassphrase: _keyPassphraseController.text,
            tags: _parseTags(_tagsController.text),
            startupCommands: startupCommands,
            jumpHostIds: jumpHostIds,
            sftpDefaultDirectory: _sftpDefaultDirectoryController.text,
            portForwarding: portForwarding,
            connectionSettings: connectionSettings,
            remoteSessionSettings: remoteSessionSettings,
            groupId: groupId,
            writeBackToSshConfig: _writeBackToSshConfig,
          ),
        );
      } else if (_authMode == _HostAuthInputMode.sshAgent &&
          ref.read(platformCapabilitiesProvider).sshAgentAuth) {
        await service.createSshAgentHost(
          SshAgentHostDraft(
            agent: _agentConfig(
              _agentSocketController,
              _agentPublicKeyController,
            ),
            displayName: _displayNameController.text,
            hostname: _hostnameController.text,
            port: port,
            username: _usernameController.text,
            tags: _parseTags(_tagsController.text),
            startupCommands: startupCommands,
            jumpHostIds: jumpHostIds,
            sftpDefaultDirectory: _sftpDefaultDirectoryController.text,
            portForwarding: portForwarding,
            connectionSettings: connectionSettings,
            remoteSessionSettings: remoteSessionSettings,
            groupId: groupId,
            writeBackToSshConfig: _writeBackToSshConfig,
          ),
        );
      } else {
        await service.createHostWithExistingIdentities(
          ExistingIdentitiesHostDraft(
            displayName: _displayNameController.text,
            hostname: _hostnameController.text,
            port: port,
            username: _usernameController.text,
            identityIds: _selectedIdentityIds.toList(growable: false),
            tags: _parseTags(_tagsController.text),
            startupCommands: startupCommands,
            jumpHostIds: jumpHostIds,
            sftpDefaultDirectory: _sftpDefaultDirectoryController.text,
            portForwarding: portForwarding,
            connectionSettings: connectionSettings,
            remoteSessionSettings: remoteSessionSettings,
            groupId: groupId,
            writeBackToSshConfig: _writeBackToSshConfig,
          ),
        );
      }
      if (!mounted) return;
      ref.invalidate(hostSummariesProvider);
      if (widget.mode == _HostFormMode.add) {
        ref.read(_collapsedHostGroupsProvider.notifier).expand(groupId ?? '');
      }
      Navigator.of(context).pop();
    } on IdentityWriteException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = error.code == 'identity.password_required'
              ? context.l10n.hostPasswordRequired
              : error.message;
        });
      }
    } on HostWriteException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = switch (error.code) {
            'host.hostname_required' => context.l10n.hostHostnameRequired,
            'host.username_required' => context.l10n.hostUsernameRequired,
            'host.password_required' => context.l10n.hostPasswordRequired,
            _ => error.message,
          };
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = context.l10n.hostSaveFailed;
        });
      }
    }
  }

  IdentityCreateDraft? _newCredentialDraft() {
    if (_authMode == _HostAuthInputMode.savedOrNone) return null;
    final name = _displayNameController.text.trim().isEmpty
        ? _hostnameController.text.trim()
        : _displayNameController.text.trim();
    final (kind, suffix) = switch (_authMode) {
      _HostAuthInputMode.password => (IdentityKind.password, 'Password'),
      _HostAuthInputMode.privateKey => (IdentityKind.privateKey, 'Key'),
      _HostAuthInputMode.sshAgent => (IdentityKind.sshAgent, 'SSH Agent'),
      _HostAuthInputMode.savedOrNone => throw StateError(
        'Saved credential mode',
      ),
    };
    return IdentityCreateDraft(
      kind: kind,
      displayName: '$name $suffix',
      usernameHint: _usernameController.text,
      password: _passwordController.text,
      privateKeyPem: _privateKeyController.text,
      privateKeyPassphrase: _keyPassphraseController.text,
      agent: kind == IdentityKind.sshAgent
          ? _agentConfig(_agentSocketController, _agentPublicKeyController)
          : null,
    );
  }

  String _title(AppLocalizations l10n) {
    return switch (widget.mode) {
      _HostFormMode.add => l10n.hostAddTitle,
      _HostFormMode.edit => l10n.hostEditTitle,
      _HostFormMode.duplicate => l10n.hostDuplicateTitle,
    };
  }

  Future<void> _loadOptions() async {
    try {
      final capabilities = ref.read(platformCapabilitiesProvider);
      final identities = await ref.read(identityRepositoryProvider).list();
      final hostConfigs = await ref.read(hostRepositoryProvider).list();
      final savedGroups = await ref.read(hostGroupRepositoryProvider).list();
      final sourceHostId = widget.host?.id;
      final excludedJumpHostId = widget.mode == _HostFormMode.edit
          ? sourceHostId
          : null;
      final hostConfig = sourceHostId == null
          ? null
          : await ref.read(hostRepositoryProvider).read(sourceHostId);
      if (!mounted) {
        return;
      }
      identities.sort(
        (left, right) => left.displayName.toLowerCase().compareTo(
          right.displayName.toLowerCase(),
        ),
      );
      final jumpHosts = {
        for (final host
            in hostConfigs.map((host) => host.toSummary()).toList()..sort(
              (left, right) => left.displayName.toLowerCase().compareTo(
                right.displayName.toLowerCase(),
              ),
            ))
          if (host.id != excludedJumpHostId) host.id: host,
      };
      setState(() {
        _identityOptions = List<IdentityConfig>.unmodifiable(
          identities.where(
            (identity) =>
                _identitySupportedByCapabilities(identity, capabilities),
          ),
        );
        _jumpHostOptions = jumpHosts;
        _groupOptions = List<String>.unmodifiable(
          {
              ...savedGroups,
              ...hostConfigs.map((host) => host.groupId).whereType<String>(),
            }.where((groupId) => groupId != _kNewGroupSentinel).toSet().toList()
            ..sort(
              (left, right) =>
                  left.toLowerCase().compareTo(right.toLowerCase()),
            ),
        );
        if (hostConfig != null) {
          _selectedGroup = hostConfig.groupId;
          _selectedIdentityIds = {...hostConfig.identityIds};
          _selectedJumpHostIds = hostConfig.jumpHostIds.toSet().toList();
          _startupCommandsController.text = hostConfig.startupCommands.join(
            '\n',
          );
          final remoteSessionSettings = hostConfig.remoteSessionSettings;
          _remoteSessionEnabled = remoteSessionSettings.enabled;
          _remoteSessionManager = remoteSessionSettings.manager;
          _remoteSessionNameController.text = remoteSessionSettings.sessionName;
          _remoteSessionCreateIfMissing = remoteSessionSettings.createIfMissing;
          _remoteSessionFallbackToShell = remoteSessionSettings.fallbackToShell;
          _sftpDefaultDirectoryController.text =
              hostConfig.sftpDefaultDirectory;
          _connectTimeoutController.text = hostConfig
              .connectionSettings
              .connectTimeoutSeconds
              .toString();
          _keepAliveIntervalController.text = hostConfig
              .connectionSettings
              .keepAliveIntervalSeconds
              .toString();
          _reconnectAttemptsController.text = hostConfig
              .connectionSettings
              .reconnectAttempts
              .toString();
          _reconnectBackoffController.text = hostConfig
              .connectionSettings
              .reconnectBackoffSeconds
              .toString();
          _localForwards = [...hostConfig.portForwarding.localForwards];
          _remoteForwards = [...hostConfig.portForwarding.remoteForwards];
          _dynamicForwards = [...hostConfig.portForwarding.dynamicForwards];
          _showStartup =
              hostConfig.startupCommands.isNotEmpty ||
              hostConfig.tags.isNotEmpty;
          _showRemoteSession = hostConfig.remoteSessionSettings.enabled;
          _showSftp = hostConfig.sftpDefaultDirectory != '/';
          _showPortForwarding =
              hostConfig.portForwarding.localForwards.isNotEmpty ||
              hostConfig.portForwarding.remoteForwards.isNotEmpty ||
              hostConfig.portForwarding.dynamicForwards.isNotEmpty;
          _showAdvancedConnection =
              hostConfig.connectionSettings != const HostConnectionSettings();
          _writeBackToSshConfig =
              widget.mode == _HostFormMode.edit &&
              hostConfig.writeBackToSshConfig;
        }
        _loadingOptions = false;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingOptions = false;
        _errorMessage = context.l10n.hostConfigurationLoadFailed;
      });
    }
  }

  void _toggleIdentity(IdentityId identityId) {
    final next = {..._selectedIdentityIds};
    if (!next.add(identityId)) {
      next.remove(identityId);
    }
    setState(() {
      _selectedIdentityIds = next;
    });
  }

  void _swapIdentities(IdentityId first, IdentityId second) {
    // Keep unsupported credentials in their original positions.
    setState(() {
      _selectedIdentityIds = {
        for (final id in _selectedIdentityIds)
          if (id == first) second else if (id == second) first else id,
      };
    });
  }

  void _addLocalForward() {
    final localPort = _parsePort(_localForwardLocalPortController.text);
    final remoteHost = _localForwardRemoteHostController.text.trim();
    final remotePort = _parsePort(_localForwardRemotePortController.text);
    if (localPort == null || remoteHost.isEmpty || remotePort == null) {
      _setForwardingError(context.l10n.forwardingLocalValidationError);
      return;
    }
    setState(() {
      _localForwards = [
        ..._localForwards,
        HostLocalPortForward(
          localPort: localPort,
          remoteHost: remoteHost,
          remotePort: remotePort,
        ),
      ];
      _localForwardLocalPortController.clear();
      _localForwardRemotePortController.clear();
      _errorMessage = null;
    });
  }

  void _removeLocalForward(int index) {
    setState(() {
      _localForwards = [
        for (var i = 0; i < _localForwards.length; i += 1)
          if (i != index) _localForwards[i],
      ];
    });
  }

  void _addRemoteForward() {
    final bindHost = _remoteForwardBindHostController.text.trim();
    final bindPort = _parsePort(_remoteForwardBindPortController.text);
    final localHost = _remoteForwardLocalHostController.text.trim();
    final localPort = _parsePort(_remoteForwardLocalPortController.text);
    if (bindHost.isEmpty ||
        bindPort == null ||
        localHost.isEmpty ||
        localPort == null) {
      _setForwardingError(context.l10n.forwardingRemoteValidationError);
      return;
    }
    setState(() {
      _remoteForwards = [
        ..._remoteForwards,
        HostRemotePortForward(
          bindHost: bindHost,
          bindPort: bindPort,
          localHost: localHost,
          localPort: localPort,
        ),
      ];
      _remoteForwardBindPortController.clear();
      _remoteForwardLocalPortController.clear();
      _errorMessage = null;
    });
  }

  void _removeRemoteForward(int index) {
    setState(() {
      _remoteForwards = [
        for (var i = 0; i < _remoteForwards.length; i += 1)
          if (i != index) _remoteForwards[i],
      ];
    });
  }

  void _addDynamicForward() {
    final bindHost = _dynamicForwardBindHostController.text.trim();
    final bindPort = _parsePort(_dynamicForwardBindPortController.text);
    if (bindHost.isEmpty || bindPort == null) {
      _setForwardingError(context.l10n.forwardingDynamicValidationError);
      return;
    }
    setState(() {
      _dynamicForwards = [
        ..._dynamicForwards,
        HostDynamicPortForward(bindHost: bindHost, bindPort: bindPort),
      ];
      _dynamicForwardBindPortController.clear();
      _errorMessage = null;
    });
  }

  void _removeDynamicForward(int index) {
    setState(() {
      _dynamicForwards = [
        for (var i = 0; i < _dynamicForwards.length; i += 1)
          if (i != index) _dynamicForwards[i],
      ];
    });
  }

  void _setForwardingError(String message) {
    setState(() {
      _errorMessage = message;
    });
  }

  Future<void> _deleteIdentity(IdentityConfig identity) async {
    final hosts = await ref.read(hostRepositoryProvider).list();
    if (!mounted) {
      return;
    }
    final linkedHosts = [
      for (final host in hosts)
        if (host.identityIds.contains(identity.id)) host.displayName,
    ];
    final confirmed = await _confirmDialog(
      context,
      title: context.l10n.credentialDeleteTitle,
      body: linkedHosts.isEmpty
          ? context.l10n.credentialDeleteBody
          : context.l10n.credentialDeleteLinkedBody(
              context.l10n.joinMetadata(linkedHosts),
            ),
      confirmLabel: linkedHosts.isEmpty
          ? context.l10n.deleteAction
          : context.l10n.closeAction,
      destructive: linkedHosts.isEmpty,
    );
    if (!confirmed || linkedHosts.isNotEmpty) {
      return;
    }
    try {
      if (identity.secretRecordId case final secretRecordId?) {
        await ref
            .read(syncDeleteTombstoneRepositoryProvider)
            .save(
              SyncDeleteTombstone(
                targetRecordId: secretRecordId,
                targetRecordType: 'identity_secret',
                deletedAt: DateTime.now().toUtc(),
              ),
            );
        await ref.read(vaultRecordRepositoryProvider).delete(secretRecordId);
      }
      await ref
          .read(syncDeleteTombstoneRepositoryProvider)
          .save(
            SyncDeleteTombstone(
              targetRecordId: VaultRecordId('identity:${identity.id.value}'),
              targetRecordType: 'identity',
              deletedAt: DateTime.now().toUtc(),
            ),
          );
      await ref.read(identityRepositoryProvider).delete(identity.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _identityOptions = List<IdentityConfig>.unmodifiable(
          _identityOptions.where((option) => option.id != identity.id),
        );
        _selectedIdentityIds = {..._selectedIdentityIds}..remove(identity.id);
      });
      _showSnackBar(context, context.l10n.credentialDeletedSnack);
    } on Object {
      if (mounted) {
        _showSnackBar(context, context.l10n.credentialDeleteFailedSnack);
      }
    }
  }

  Future<void> _editIdentity(IdentityConfig identity) async {
    final updated = await showSerlinkDialog<bool>(
      context: context,
      useSafeArea: true,
      barrierDismissible: false,
      builder: (context) => _IdentityEditDialog(identity: identity),
    );
    if (updated != true || !mounted) {
      return;
    }
    await _reloadIdentityOptions();
  }

  Future<void> _reloadIdentityOptions() async {
    final capabilities = ref.read(platformCapabilitiesProvider);
    final identities = await ref.read(identityRepositoryProvider).list();
    identities.sort(
      (left, right) => left.displayName.toLowerCase().compareTo(
        right.displayName.toLowerCase(),
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _identityOptions = List<IdentityConfig>.unmodifiable(
        identities.where(
          (identity) =>
              _identitySupportedByCapabilities(identity, capabilities),
        ),
      );
    });
  }

  HostConnectionSettings? _parseConnectionSettings() {
    final connectTimeout = int.tryParse(_connectTimeoutController.text.trim());
    final keepAlive = int.tryParse(_keepAliveIntervalController.text.trim());
    final reconnectAttempts = int.tryParse(
      _reconnectAttemptsController.text.trim(),
    );
    final reconnectBackoff = int.tryParse(
      _reconnectBackoffController.text.trim(),
    );
    if (connectTimeout == null ||
        keepAlive == null ||
        reconnectAttempts == null ||
        reconnectBackoff == null) {
      setState(() {
        _errorMessage = context.l10n.hostConnectionSettingsWholeNumbers;
      });
      return null;
    }
    return HostConnectionSettings(
      connectTimeoutSeconds: connectTimeout,
      keepAliveIntervalSeconds: keepAlive,
      reconnectAttempts: reconnectAttempts,
      reconnectBackoffSeconds: reconnectBackoff,
    );
  }
}

class _HostFormDialogLayout {
  const _HostFormDialogLayout({
    required this.compact,
    required this.dialogWidth,
    required this.contentWidth,
    required this.contentHeight,
    required this.titlePadding,
    required this.contentPadding,
    required this.actionsPadding,
    required this.dialogStyle,
    required this.scrollPadding,
    required this.sectionPadding,
    required this.sectionGap,
    required this.fieldGap,
    required this.inlineGap,
    required this.buttonSize,
  });

  final bool compact;
  final double dialogWidth;
  final double contentWidth;
  final double contentHeight;
  final EdgeInsets titlePadding;
  final EdgeInsets contentPadding;
  final EdgeInsets actionsPadding;
  final FDialogStyleDelta dialogStyle;
  final EdgeInsets scrollPadding;
  final EdgeInsets sectionPadding;
  final double sectionGap;
  final double fieldGap;
  final double inlineGap;
  final SerlinkButtonSize buttonSize;

  static _HostFormDialogLayout resolve(
    BuildContext context,
    PlatformCapabilities capabilities,
  ) {
    final mediaSize = MediaQuery.sizeOf(context);
    final compact =
        capabilities.prefersMobileWorkspaceShell || mediaSize.width < 600;
    final titlePadding = compact
        ? const EdgeInsets.fromLTRB(16, 14, 16, 0)
        : const EdgeInsets.fromLTRB(24, 22, 24, 0);
    final contentPadding = compact
        ? const EdgeInsets.fromLTRB(12, 12, 12, 0)
        : const EdgeInsets.fromLTRB(24, 18, 24, 0);
    final actionsPadding = compact
        ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
        : const EdgeInsets.fromLTRB(24, 18, 24, 24);
    final dialogWidth = compact
        ? math.min(760.0, math.max(300.0, mediaSize.width - 12.0))
        : _adaptiveDialogWidth(context, 728);
    final availableContentHeight = mediaSize.height - (compact ? 204.0 : 140.0);
    final compactMinimumHeight = math.min(
      320.0,
      math.max(180.0, mediaSize.height - 150.0),
    );
    final contentHeight = compact
        ? math.min(
            600.0,
            math.max(compactMinimumHeight, availableContentHeight),
          )
        : math.min(720.0, math.max(360.0, availableContentHeight));

    return _HostFormDialogLayout(
      compact: compact,
      dialogWidth: dialogWidth,
      contentWidth: math.max(280.0, dialogWidth - contentPadding.horizontal),
      contentHeight: contentHeight,
      titlePadding: titlePadding,
      contentPadding: contentPadding,
      actionsPadding: actionsPadding,
      dialogStyle: compact
          ? const FDialogStyleDelta.delta(
              insetPadding: EdgeInsetsGeometryDelta.value(
                EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              ),
            )
          : const FDialogStyleDelta.context(),
      scrollPadding: compact
          ? const EdgeInsets.only(top: 4)
          : const EdgeInsets.only(top: 8, bottom: 2),
      sectionPadding: EdgeInsets.all(
        capabilities.isIOS ? 16 : (compact ? 12 : 16),
      ),
      sectionGap: capabilities.isIOS ? 24 : (compact ? 12 : 16),
      fieldGap: capabilities.isIOS ? 16 : (compact ? 10 : 14),
      inlineGap: compact ? 8 : 12,
      buttonSize: compact ? SerlinkButtonSize.md : SerlinkButtonSize.lg,
    );
  }
}

Set<String> _parseTags(String value) {
  return {
    for (final tag in value.split(',').map((tag) => tag.trim()))
      if (tag.isNotEmpty) tag,
  };
}

List<String> _parseStartupCommands(String value) {
  return [
    for (final command in value.split('\n').map((command) => command.trim()))
      if (command.isNotEmpty) command,
  ];
}

String _identityKindLabel(AppLocalizations l10n, IdentityKind kind) {
  return switch (kind) {
    IdentityKind.password => l10n.identityKindPassword,
    IdentityKind.privateKey => l10n.identityKindPrivateKey,
    IdentityKind.keyboardInteractive => l10n.identityKindKeyboard,
    IdentityKind.openSshCertificate => l10n.identityKindCertificate,
    IdentityKind.sshAgent => l10n.identityKindSshAgent,
    IdentityKind.hardwareKey => l10n.identityKindHardwareKey,
  };
}

IconData _identityKindIcon(IdentityKind kind) {
  return switch (kind) {
    IdentityKind.password => Icons.password_rounded,
    IdentityKind.privateKey => Icons.key_outlined,
    IdentityKind.keyboardInteractive => Icons.keyboard_outlined,
    IdentityKind.openSshCertificate => Icons.verified_user_outlined,
    IdentityKind.sshAgent => Icons.vpn_key_outlined,
    IdentityKind.hardwareKey => Icons.usb_rounded,
  };
}

bool _identitySupportedByCapabilities(
  IdentityConfig identity,
  PlatformCapabilities capabilities,
) {
  if (identity.kind == IdentityKind.openSshCertificate &&
      identity.agent != null) {
    return capabilities.sshAgentAuth;
  }
  return switch (identity.kind) {
    IdentityKind.sshAgent => capabilities.sshAgentAuth,
    IdentityKind.hardwareKey => capabilities.hardwareKeyAuth,
    _ => true,
  };
}
