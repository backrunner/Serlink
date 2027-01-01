part of '../workspace_screen.dart';

const _kNewGroupSentinel = '__new_group__';

class _HostGroupField extends StatelessWidget {
  const _HostGroupField({
    required this.groupOptions,
    required this.selectedGroup,
    required this.creatingNewGroup,
    required this.newGroupController,
    required this.fieldGap,
    required this.onChanged,
  });

  final List<String> groupOptions;
  final String? selectedGroup;
  final bool creatingNewGroup;
  final TextEditingController newGroupController;
  final double fieldGap;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final selectValue = creatingNewGroup
        ? _kNewGroupSentinel
        : (selectedGroup ?? '');
    return Column(
      children: [
        if (groupOptions.length > _inlineGroupLimit)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: SerlinkRadii.control,
              border: Border.all(color: context.tokens.borderSubtle),
            ),
            child: SerlinkPressable(
              key: const ValueKey('host-group-select'),
              onTap: () async {
                final result = await _pickHostGroup(
                  context,
                  groupOptions,
                  selectValue,
                );
                if (context.mounted && result != null) onChanged(result);
              },
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _groupOptionLabel(l10n, selectValue),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.expand_more,
                    size: 18,
                    color: context.tokens.textSecondary,
                  ),
                ],
              ),
            ),
          )
        else
          SerlinkSelect<String>(
            key: const ValueKey('host-group-select'),
            value: selectValue,
            hintText: l10n.hostGroupLabel,
            items: [
              SerlinkSelectItem(
                value: '',
                label: l10n.hostGroupNone,
                icon: Icons.block,
              ),
              for (final group in groupOptions)
                SerlinkSelectItem(
                  value: group,
                  label: group,
                  icon: Icons.folder_outlined,
                ),
              SerlinkSelectItem(
                value: _kNewGroupSentinel,
                label: l10n.hostGroupNew,
                icon: Icons.create_new_folder_outlined,
              ),
            ],
            onChanged: onChanged,
          ),
        if (creatingNewGroup) ...[
          SizedBox(height: fieldGap),
          SerlinkTextField(
            key: const ValueKey('host-new-group-field'),
            controller: newGroupController,
            decoration: InputDecoration(hintText: l10n.hostGroupNewHint),
            textInputAction: TextInputAction.next,
            autofocus: true,
          ),
        ],
      ],
    );
  }
}

class _PrivateKeyFields extends ConsumerStatefulWidget {
  const _PrivateKeyFields({
    super.key,
    required this.privateKeyController,
    required this.passphraseController,
    this.onKeyChanged,
  });

  final TextEditingController privateKeyController;
  final TextEditingController passphraseController;
  final VoidCallback? onKeyChanged;

  @override
  ConsumerState<_PrivateKeyFields> createState() => _PrivateKeyFieldsState();
}

class _PrivateKeyFieldsState extends ConsumerState<_PrivateKeyFields> {
  bool _manualEntry = false;
  bool _importing = false;
  String? _fileName;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.privateKeyController.addListener(_keyChanged);
  }

  @override
  void didUpdateWidget(covariant _PrivateKeyFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.privateKeyController != widget.privateKeyController) {
      oldWidget.privateKeyController.removeListener(_keyChanged);
      widget.privateKeyController.addListener(_keyChanged);
      _fileName = null;
    }
  }

  @override
  void dispose() {
    widget.privateKeyController.removeListener(_keyChanged);
    super.dispose();
  }

  void _keyChanged() {
    setState(() {
      _fileName = null;
      _error = null;
    });
  }

  Future<void> _importKey() async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final file = await ref
          .read(documentGatewayProvider)
          .pickTextFile(
            acceptedTypeGroups: [
              XTypeGroup(label: context.l10n.credentialSshPrivateKeyTypeLabel),
            ],
          );
      if (!mounted || file == null) return;
      if (file.contents.trim().isEmpty) {
        setState(() => _error = context.l10n.credentialPrivateKeyImportFailed);
        return;
      }
      widget.privateKeyController.text = file.contents;
      widget.onKeyChanged?.call();
      setState(() {
        _fileName = file.name;
        _manualEntry = false;
      });
    } on Object {
      if (mounted) {
        setState(() => _error = context.l10n.credentialPrivateKeyImportFailed);
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SerlinkFilledButton.icon(
              key: const ValueKey('host-import-private-key-button'),
              size: SerlinkButtonSize.md,
              onPressed: _importing ? null : _importKey,
              icon: const Icon(Icons.file_open_outlined, size: 18),
              label: Text(l10n.credentialImportPrivateKeyAction),
            ),
            Semantics(
              expanded: _manualEntry,
              child: SerlinkOutlinedButton.icon(
                key: const ValueKey('private-key-manual-entry-toggle'),
                size: SerlinkButtonSize.md,
                onPressed: _importing
                    ? null
                    : () => setState(() => _manualEntry = !_manualEntry),
                icon: Icon(
                  _manualEntry ? Icons.expand_less : Icons.edit_note_rounded,
                  size: 18,
                ),
                label: Text(
                  _manualEntry
                      ? l10n.credentialHidePrivateKeyInputAction
                      : l10n.credentialPastePrivateKeyAction,
                ),
              ),
            ),
          ],
        ),
        if (_manualEntry || widget.privateKeyController.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            widget.privateKeyController.text.isEmpty
                ? l10n.credentialPrivateKeyFileHint
                : (_fileName ?? l10n.credentialPrivateKeyLoaded),
            key: const ValueKey('private-key-import-status'),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.tokens.textSecondary),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 8),
          SerlinkAlert.danger(message: _error!, compact: true),
        ],
        SerlinkDisclosureBody(
          expanded: _manualEntry,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SerlinkTextField(
              key: const ValueKey('host-private-key-field'),
              controller: widget.privateKeyController,
              minLines: 5,
              maxLines: 8,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => widget.onKeyChanged?.call(),
              decoration: InputDecoration(labelText: l10n.hostPrivateKeyLabel),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SerlinkTextField(
          key: const ValueKey('host-key-passphrase-field'),
          controller: widget.passphraseController,
          decoration: InputDecoration(labelText: l10n.hostKeyPassphraseLabel),
          obscureText: true,
        ),
      ],
    );
  }
}

class _AdvancedConnectionSettingsSection extends StatelessWidget {
  const _AdvancedConnectionSettingsSection({
    required this.expanded,
    required this.connectTimeoutController,
    required this.keepAliveIntervalController,
    required this.reconnectAttemptsController,
    required this.reconnectBackoffController,
    required this.compact,
    required this.onToggle,
  });

  final bool expanded;
  final TextEditingController connectTimeoutController;
  final TextEditingController keepAliveIntervalController;
  final TextEditingController reconnectAttemptsController;
  final TextEditingController reconnectBackoffController;
  final bool compact;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fieldGap = compact ? 10.0 : 14.0;
    final inlineGap = compact ? 8.0 : 12.0;
    return _HostCollapsibleSection(
      title: l10n.hostAdvancedConnectionTitle,
      icon: Icons.tune_rounded,
      expanded: expanded,
      compact: compact,
      onToggle: onToggle,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _ConnectionNumberField(
                  key: const ValueKey('host-connect-timeout-field'),
                  controller: connectTimeoutController,
                  label: l10n.hostTimeoutLabel,
                ),
              ),
              SizedBox(width: inlineGap),
              Expanded(
                child: _ConnectionNumberField(
                  key: const ValueKey('host-keepalive-interval-field'),
                  controller: keepAliveIntervalController,
                  label: l10n.hostKeepaliveLabel,
                ),
              ),
            ],
          ),
          SizedBox(height: fieldGap),
          Row(
            children: [
              Expanded(
                child: _ConnectionNumberField(
                  key: const ValueKey('host-reconnect-attempts-field'),
                  controller: reconnectAttemptsController,
                  label: l10n.hostAutoReconnectLabel,
                ),
              ),
              SizedBox(width: inlineGap),
              Expanded(
                child: _ConnectionNumberField(
                  key: const ValueKey('host-reconnect-backoff-field'),
                  controller: reconnectBackoffController,
                  label: l10n.hostBackoffLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HostCollapsibleSection extends StatefulWidget {
  const _HostCollapsibleSection({
    required this.title,
    required this.icon,
    required this.expanded,
    required this.compact,
    required this.onToggle,
    required this.child,
  });

  final String title;
  final IconData icon;
  final bool expanded;
  final bool compact;
  final VoidCallback onToggle;
  final Widget child;

  @override
  State<_HostCollapsibleSection> createState() =>
      _HostCollapsibleSectionState();
}

class _HostCollapsibleSectionState extends State<_HostCollapsibleSection> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final inset = Theme.of(context).platform == TargetPlatform.iOS
        ? 16.0
        : (widget.compact ? 12.0 : 16.0);
    return _HostSectionFrame(
      padding: EdgeInsets.all(inset),
      borderColor: _hovered ? t.borderStrong : t.borderSubtle,
      header: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Semantics(
          expanded: widget.expanded,
          child: SerlinkPressable(
            onTap: widget.onToggle,
            borderRadius: widget.expanded
                ? const BorderRadius.vertical(top: SerlinkRadii.dialogR)
                : SerlinkRadii.dialog,
            hoverColor: t.surfaceOverlay,
            pressedColor: t.textPrimary.withValues(alpha: 0.12),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: inset, vertical: 12),
              child: _HostSectionHeading(
                title: widget.title,
                icon: widget.icon,
                trailing: AnimatedRotation(
                  turns: widget.expanded ? 0.25 : 0,
                  duration: SerlinkDisclosureBody.durationOf(context),
                  curve: Curves.easeInOutCubic,
                  child: Icon(
                    Icons.arrow_forward_ios,
                    size: 13,
                    color: t.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      expanded: widget.expanded,
      child: widget.child,
    );
  }
}

class _ConnectionNumberField extends StatelessWidget {
  const _ConnectionNumberField({
    super.key,
    required this.controller,
    required this.label,
  });

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SerlinkTextField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
    );
  }
}

class _RemoteSessionSection extends StatelessWidget {
  const _RemoteSessionSection({
    required this.enabled,
    required this.manager,
    required this.sessionNameController,
    required this.createIfMissing,
    required this.fallbackToShell,
    required this.compact,
    required this.onEnabledChanged,
    required this.onManagerChanged,
    required this.onCreateIfMissingChanged,
    required this.onFallbackToShellChanged,
  });

  final bool enabled;
  final HostRemoteSessionManager manager;
  final TextEditingController sessionNameController;
  final bool createIfMissing;
  final bool fallbackToShell;
  final bool compact;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<HostRemoteSessionManager> onManagerChanged;
  final ValueChanged<bool> onCreateIfMissingChanged;
  final ValueChanged<bool> onFallbackToShellChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fieldGap = compact ? 10.0 : 14.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SerlinkSwitchListTile(
          value: enabled,
          onChanged: onEnabledChanged,
          title: Text(l10n.hostRemoteSessionEnableTitle),
          contentPadding: EdgeInsets.zero,
        ),
        SizedBox(height: fieldGap),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SerlinkSegmentedControl<HostRemoteSessionManager>(
            value: manager,
            enabled: enabled,
            compact: compact,
            onChanged: onManagerChanged,
            segments: [
              SerlinkSegment(
                value: HostRemoteSessionManager.auto,
                label: l10n.hostRemoteSessionManagerAuto,
                icon: Icons.auto_awesome_outlined,
              ),
              SerlinkSegment(
                value: HostRemoteSessionManager.tmux,
                label: l10n.hostRemoteSessionManagerTmux,
                icon: Icons.view_column_outlined,
              ),
              SerlinkSegment(
                value: HostRemoteSessionManager.screen,
                label: l10n.hostRemoteSessionManagerScreen,
                icon: Icons.screenshot_monitor_outlined,
              ),
            ],
          ),
        ),
        SizedBox(height: fieldGap),
        SerlinkTextField(
          key: const ValueKey('host-remote-session-name-field'),
          controller: sessionNameController,
          enabled: enabled,
          maxLength: 64,
          decoration: InputDecoration(
            labelText: l10n.hostRemoteSessionNameLabel,
            counterText: '',
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_.-]')),
          ],
          textInputAction: TextInputAction.next,
        ),
        SizedBox(height: fieldGap),
        SerlinkSwitchListTile(
          value: createIfMissing,
          onChanged: enabled ? onCreateIfMissingChanged : null,
          title: Text(l10n.hostRemoteSessionCreateIfMissing),
          contentPadding: EdgeInsets.zero,
        ),
        SizedBox(height: fieldGap),
        SerlinkSwitchListTile(
          value: fallbackToShell,
          onChanged: enabled ? onFallbackToShellChanged : null,
          title: Text(l10n.hostRemoteSessionFallbackToShell),
          contentPadding: EdgeInsets.zero,
        ),
      ],
    );
  }
}

class _HostPortForwardingSection extends StatelessWidget {
  const _HostPortForwardingSection({
    required this.localForwards,
    required this.remoteForwards,
    required this.dynamicForwards,
    required this.localPortController,
    required this.localRemoteHostController,
    required this.localRemotePortController,
    required this.remoteBindHostController,
    required this.remoteBindPortController,
    required this.remoteLocalHostController,
    required this.remoteLocalPortController,
    required this.dynamicBindHostController,
    required this.dynamicBindPortController,
    required this.onAddLocal,
    required this.onRemoveLocal,
    required this.onAddRemote,
    required this.onRemoveRemote,
    required this.onAddDynamic,
    required this.onRemoveDynamic,
  });

  final List<HostLocalPortForward> localForwards;
  final List<HostRemotePortForward> remoteForwards;
  final List<HostDynamicPortForward> dynamicForwards;
  final TextEditingController localPortController;
  final TextEditingController localRemoteHostController;
  final TextEditingController localRemotePortController;
  final TextEditingController remoteBindHostController;
  final TextEditingController remoteBindPortController;
  final TextEditingController remoteLocalHostController;
  final TextEditingController remoteLocalPortController;
  final TextEditingController dynamicBindHostController;
  final TextEditingController dynamicBindPortController;
  final VoidCallback onAddLocal;
  final ValueChanged<int> onRemoveLocal;
  final VoidCallback onAddRemote;
  final ValueChanged<int> onRemoveRemote;
  final VoidCallback onAddDynamic;
  final ValueChanged<int> onRemoveDynamic;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.hostPortForwardingHint,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: context.tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        _ForwardSection(
          title: l10n.forwardingLocalTitle,
          subtitle: l10n.forwardingLocalSubtitle,
          active: false,
          startLabel: l10n.createAction,
          onPressed: onAddLocal,
          errorMessage: null,
          fields: [
            SerlinkTextField(
              key: const ValueKey('host-local-forward-local-port-field'),
              controller: localPortController,
              decoration: InputDecoration(
                labelText: l10n.forwardingLocalPortLabel,
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
            ),
            _ForwardEndpointFields(
              keyPrefix: 'host-local-forward-remote',
              hostLabel: l10n.forwardingRemoteHostLabel,
              hostController: localRemoteHostController,
              portLabel: l10n.forwardingRemotePortLabel,
              portController: localRemotePortController,
              onSubmit: onAddLocal,
            ),
          ],
        ),
        _HostForwardingRuleList(
          entries: [
            for (final forward in localForwards)
              '127.0.0.1:${forward.localPort} → '
                  '${forward.remoteHost}:${forward.remotePort}',
          ],
          onRemove: onRemoveLocal,
        ),
        const SizedBox(height: 16),
        _ForwardSection(
          title: l10n.forwardingRemoteTitle,
          subtitle: l10n.forwardingRemoteSubtitle,
          active: false,
          startLabel: l10n.createAction,
          onPressed: onAddRemote,
          errorMessage: null,
          fields: [
            _ForwardEndpointFields(
              keyPrefix: 'host-remote-forward-bind',
              hostLabel: l10n.forwardingBindHostLabel,
              hostController: remoteBindHostController,
              portLabel: l10n.forwardingBindPortLabel,
              portController: remoteBindPortController,
            ),
            _ForwardEndpointFields(
              keyPrefix: 'host-remote-forward-local',
              hostLabel: l10n.forwardingLocalHostLabel,
              hostController: remoteLocalHostController,
              portLabel: l10n.forwardingLocalPortLabel,
              portController: remoteLocalPortController,
              onSubmit: onAddRemote,
            ),
          ],
        ),
        _HostForwardingRuleList(
          entries: [
            for (final forward in remoteForwards)
              '${forward.bindHost}:${forward.bindPort} → '
                  '${forward.localHost}:${forward.localPort}',
          ],
          onRemove: onRemoveRemote,
        ),
        const SizedBox(height: 16),
        _ForwardSection(
          title: l10n.forwardingSocksTitle,
          subtitle: '',
          active: false,
          startLabel: l10n.createAction,
          onPressed: onAddDynamic,
          errorMessage: null,
          fields: [
            _ForwardEndpointFields(
              keyPrefix: 'host-dynamic-forward-bind',
              hostLabel: l10n.forwardingBindHostLabel,
              hostController: dynamicBindHostController,
              portLabel: l10n.forwardingBindPortLabel,
              portController: dynamicBindPortController,
              onSubmit: onAddDynamic,
            ),
          ],
        ),
        _HostForwardingRuleList(
          entries: [
            for (final forward in dynamicForwards)
              '${forward.bindHost}:${forward.bindPort}',
          ],
          onRemove: onRemoveDynamic,
        ),
      ],
    );
  }
}

class _HostForwardingRuleList extends StatelessWidget {
  const _HostForwardingRuleList({
    required this.entries,
    required this.onRemove,
  });

  final List<String> entries;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surfaceSunken,
          borderRadius: SerlinkRadii.control,
          border: Border.all(color: t.borderSubtle),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < entries.length; index += 1) ...[
              Padding(
                padding: const EdgeInsets.only(left: 12, right: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entries[index],
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: t.textSecondary),
                      ),
                    ),
                    SerlinkTooltip(
                      message: context.l10n.removeAction,
                      child: SerlinkIconButton(
                        onPressed: () => onRemove(index),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
              if (index < entries.length - 1)
                Divider(height: 1, color: t.borderSubtle),
            ],
          ],
        ),
      ),
    );
  }
}

class _HostFormSection extends StatelessWidget {
  const _HostFormSection({
    required this.title,
    required this.icon,
    required this.child,
    required this.padding,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final insets = padding.resolve(Directionality.of(context));
    return _HostSectionFrame(
      padding: padding,
      header: Padding(
        padding: EdgeInsets.fromLTRB(insets.left, 12, insets.right, 12),
        child: _HostSectionHeading(title: title, icon: icon),
      ),
      child: child,
    );
  }
}

/// Keep the title and its fields in one visibly bounded group, including when
/// the surrounding dialog uses the same raised surface as the form body.
class _HostSectionFrame extends StatelessWidget {
  const _HostSectionFrame({
    required this.header,
    required this.padding,
    required this.child,
    this.expanded = true,
    this.borderColor,
  });

  final Widget header;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final bool expanded;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      // Paint one outline above the clipped header and hover fill, without an
      // inset that would give their rounded corners a second, mismatched edge.
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: borderColor ?? t.borderSubtle),
        borderRadius: SerlinkRadii.dialog,
      ),
      child: ClipRRect(
        borderRadius: SerlinkRadii.dialog,
        child: ColoredBox(
          color: t.surfaceSunken,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: Color.alphaBlend(
                  t.surfaceBase.withValues(alpha: 0.7),
                  t.surfaceSunken,
                ),
                child: header,
              ),
              SerlinkDisclosureBody(
                expanded: expanded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Divider(height: 1, color: t.borderSubtle),
                    Padding(padding: padding, child: child),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HostSectionHeading extends StatelessWidget {
  const _HostSectionHeading({
    required this.title,
    required this.icon,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        Icon(icon, size: 18, color: t.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: TextStyle(
                color: t.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

class _HostAuthenticationFields extends StatelessWidget {
  const _HostAuthenticationFields({
    required this.authMode,
    required this.loadingOptions,
    required this.passwordController,
    required this.passwordVisible,
    required this.privateKeyController,
    required this.keyPassphraseController,
    required this.agentSocketController,
    required this.agentPublicKeyController,
    required this.showSshAgent,
    required this.identityOptions,
    required this.selectedIdentityIds,
    required this.onAuthModeChanged,
    required this.onTogglePasswordVisible,
    required this.onToggleIdentity,
    required this.onSwapIdentities,
    required this.onEditIdentity,
    required this.onDeleteIdentity,
    required this.onSubmit,
    required this.compact,
  });

  final _HostAuthInputMode authMode;
  final bool loadingOptions;
  final TextEditingController passwordController;
  final bool passwordVisible;
  final TextEditingController privateKeyController;
  final TextEditingController keyPassphraseController;
  final TextEditingController agentSocketController;
  final TextEditingController agentPublicKeyController;
  final bool showSshAgent;
  final List<IdentityConfig> identityOptions;
  final Set<IdentityId> selectedIdentityIds;
  final ValueChanged<_HostAuthInputMode> onAuthModeChanged;
  final VoidCallback onTogglePasswordVisible;
  final ValueChanged<IdentityId> onToggleIdentity;
  final void Function(IdentityId, IdentityId) onSwapIdentities;
  final ValueChanged<IdentityConfig> onEditIdentity;
  final ValueChanged<IdentityConfig> onDeleteIdentity;
  final VoidCallback onSubmit;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SerlinkScrollView(
          scrollDirection: Axis.horizontal,
          child: Align(
            alignment: Alignment.centerLeft,
            child: SerlinkSegmentedControl<_HostAuthInputMode>(
              value: authMode,
              segments: [
                SerlinkSegment(
                  value: _HostAuthInputMode.password,
                  icon: Icons.password,
                  label: l10n.hostAuthPasswordSegment,
                ),
                SerlinkSegment(
                  value: _HostAuthInputMode.privateKey,
                  icon: Icons.key,
                  label: l10n.hostAuthKeySegment,
                ),
                if (showSshAgent)
                  SerlinkSegment(
                    value: _HostAuthInputMode.sshAgent,
                    icon: Icons.vpn_key_outlined,
                    label: l10n.hostAuthAgentSegment,
                  ),
                SerlinkSegment(
                  value: _HostAuthInputMode.savedOrNone,
                  icon: Icons.badge_outlined,
                  label: l10n.hostAuthSavedSegment,
                ),
              ],
              onChanged: onAuthModeChanged,
              compact: compact,
            ),
          ),
        ),
        SizedBox(height: compact ? 10 : 14),
        switch (authMode) {
          _HostAuthInputMode.password => SerlinkTextField(
            key: const ValueKey('host-password-field'),
            controller: passwordController,
            decoration: InputDecoration(
              labelText: l10n.hostPasswordLabel,
              suffixIcon: SerlinkIconButton(
                key: const ValueKey('host-password-visibility-toggle'),
                tooltip: passwordVisible
                    ? l10n.hostHidePasswordTooltip
                    : l10n.hostShowPasswordTooltip,
                onPressed: onTogglePasswordVisible,
                icon: Icon(
                  passwordVisible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 19,
                ),
              ),
            ),
            obscureText: !passwordVisible,
            onSubmitted: (_) => onSubmit(),
          ),
          _HostAuthInputMode.privateKey => _PrivateKeyFields(
            privateKeyController: privateKeyController,
            passphraseController: keyPassphraseController,
          ),
          _HostAuthInputMode.sshAgent => _AgentFields(
            socketController: agentSocketController,
            publicKeyController: agentPublicKeyController,
          ),
          _HostAuthInputMode.savedOrNone => _SavedCredentialFields(
            identityOptions: identityOptions,
            selectedIdentityIds: selectedIdentityIds,
            loadingOptions: loadingOptions,
            onToggleIdentity: onToggleIdentity,
            onSwapIdentities: onSwapIdentities,
            onEditIdentity: onEditIdentity,
            onDeleteIdentity: onDeleteIdentity,
          ),
        },
      ],
    );
  }
}

IdentityAgentConfig _agentConfig(
  TextEditingController socket,
  TextEditingController publicKey,
) => IdentityAgentConfig(
  socketPath: socket.text.trim().isEmpty ? null : socket.text.trim(),
  publicKey: publicKey.text.trim().isEmpty ? null : publicKey.text.trim(),
);

class _AgentFields extends ConsumerStatefulWidget {
  const _AgentFields({
    required this.socketController,
    required this.publicKeyController,
    this.hardwareKey = false,
  });

  final TextEditingController socketController;
  final TextEditingController publicKeyController;
  final bool hardwareKey;

  @override
  ConsumerState<_AgentFields> createState() => _AgentFieldsState();
}

class _AgentFieldsState extends ConsumerState<_AgentFields> {
  bool _importing = false;
  bool _customEndpoint = false;
  DiscoveredSshAgent? _chosenProvider;
  bool _manualPublicKey = false;
  String? _selectedLabel;
  String? _selectedFingerprint;
  String? _error;

  Future<void> _findEndpoint({bool refresh = false}) async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      if (refresh) ref.invalidate(sshAgentPickerLocationsProvider);
      final current = widget.socketController.text.trim();
      final selected = await showSerlinkDialog<DiscoveredSshAgent>(
        context: context,
        builder: (_) => _AgentEndpointDialog(current: current),
      );
      if (mounted && selected != null) {
        final changed =
            widget.socketController.text.trim() != selected.socketPath;
        widget.socketController.text = selected.socketPath;
        if (changed) widget.publicKeyController.clear();
        setState(() {
          _chosenProvider = selected;
          _customEndpoint = false;
          if (changed) {
            _selectedLabel = null;
            _selectedFingerprint = null;
            _manualPublicKey = false;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _selectAgentKey(SshAgentIdentityChoice selected) {
    widget.publicKeyController.text = selected.publicKey;
    if (selected.socketPath case final endpoint?) {
      widget.socketController.text = endpoint;
    }
    setState(() {
      _selectedLabel = selected.label;
      _selectedFingerprint = selected.fingerprint;
      _manualPublicKey = false;
      _error = null;
    });
  }

  Future<void> _importPublicKey() async {
    setState(() {
      _importing = true;
      _error = null;
    });
    try {
      final file = await ref.read(documentGatewayProvider).pickTextFile();
      if (!mounted || file == null) return;
      final parts = file.contents.trim().split(RegExp(r'\s+'));
      if (parts.length < 2 ||
          !(parts.first.startsWith('ssh-') ||
              parts.first.startsWith('ecdsa-') ||
              parts.first.startsWith('sk-'))) {
        throw const FormatException('Expected a public key');
      }
      base64Decode(parts[1]);
      widget.publicKeyController.text = file.contents.trim();
      setState(() {
        _selectedLabel = file.name;
        _selectedFingerprint = null;
        _manualPublicKey = false;
      });
    } on Object {
      if (mounted) {
        setState(() => _error = context.l10n.agentPublicKeyImportFailed);
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  void _clearSelection() {
    widget.publicKeyController.clear();
    setState(() {
      _selectedLabel = null;
      _selectedFingerprint = null;
      _manualPublicKey = false;
      _error = null;
    });
  }

  Widget _keySelection(TextEditingValue value) {
    final l10n = context.l10n;
    final t = context.tokens;
    final publicKey = value.text.trim();
    final selected = publicKey.isNotEmpty;
    final comment = publicKey.split(RegExp(r'\s+')).skip(2).join(' ');
    final title = selected
        ? (_selectedLabel ??
              (comment.isEmpty ? l10n.agentPublicKeySelected : comment))
        : l10n.agentAllKeysTitle;
    final fingerprint = selected
        ? (_selectedFingerprint ?? sshAgentPublicKeyFingerprint(publicKey))
        : null;
    final subtitle = fingerprint ?? l10n.agentPublicKeyHint;
    final options = SerlinkMenuButton(
      key: const ValueKey('agent-key-options-button'),
      tooltip: l10n.agentKeyOptionsTooltip,
      enabled: !_importing,
      icon: const Icon(Icons.more_horiz, size: 20),
      actions: [
        SerlinkMenuAction(
          label: l10n.agentImportPublicKeyAction,
          icon: Icons.file_open_outlined,
          onPressed: _importPublicKey,
        ),
        SerlinkMenuAction(
          label: _manualPublicKey
              ? l10n.agentHidePublicKeyInputAction
              : l10n.agentEnterPublicKeyAction,
          icon: Icons.edit_outlined,
          onPressed: () => setState(() => _manualPublicKey = !_manualPublicKey),
        ),
        if (selected)
          SerlinkMenuAction(
            label: l10n.agentUseAllKeysAction,
            icon: Icons.layers_clear_outlined,
            onPressed: _clearSelection,
          ),
      ],
    );
    return Column(
      key: const ValueKey('agent-selected-key-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.agentAuthenticationKeyLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            options,
          ],
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.socketController,
          builder: (context, endpoint, _) => _AgentKeySelect(
            key: ValueKey(endpoint.text.trim()),
            endpoint: endpoint.text.trim(),
            publicKey: publicKey,
            title: title,
            fingerprint: fingerprint,
            enabled: !_importing,
            onSelected: _selectAgentKey,
            onClear: _clearSelection,
          ),
        ),
        if (selected) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 42, end: 12),
            child: SerlinkTooltip(
              message: subtitle,
              child: Text(
                subtitle,
                key: const ValueKey('agent-selected-key-fingerprint'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: t.textSecondary,
                  fontFamily: fingerprint == null ? null : 'monospace',
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isMacOS) ref.watch(sshAgentPickerLocationsProvider.future);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                l10n.agentProviderLabel,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            const SizedBox(width: 6),
            SerlinkTooltip(
              message: widget.hardwareKey
                  ? l10n.agentHardwareKeyNote
                  : l10n.hostSshAgentNote,
              child: Icon(
                Icons.info_outline,
                size: 15,
                color: context.tokens.textSecondary,
              ),
            ),
            const Spacer(),
            SerlinkMenuButton(
              key: const ValueKey('agent-provider-options-button'),
              tooltip: l10n.agentProviderOptionsTooltip,
              enabled: !_importing,
              icon: const Icon(Icons.more_horiz, size: 20),
              actions: [
                SerlinkMenuAction(
                  label: l10n.agentRefreshProvidersAction,
                  icon: Icons.refresh,
                  onPressed: () => _findEndpoint(refresh: true),
                ),
                SerlinkMenuAction(
                  label: _customEndpoint
                      ? l10n.agentHideEndpointAction
                      : l10n.agentManualEndpointAction,
                  icon: Icons.tune,
                  onPressed: () =>
                      setState(() => _customEndpoint = !_customEndpoint),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.socketController,
          builder: (context, value, _) {
            final endpoint = value.text.trim();
            final provider = _chosenProvider?.socketPath == endpoint
                ? _chosenProvider
                : null;
            final label = endpoint.isEmpty
                ? l10n.agentChooseEndpointTitle
                : (provider?.providerHint ??
                      sshAgentProviderHint(endpoint) ??
                      (endpoint.contains('com.apple.launchd')
                          ? l10n.agentSystemTitle
                          : l10n.agentLocalTitle));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FTextField(
                  key: const ValueKey('agent-discover-endpoint-button'),
                  control: FTextFieldControl.lifted(
                    value: TextEditingValue(
                      text: provider == null
                          ? label
                          : '$label (${l10n.agentDiscoveredKeysCount(provider.identities.length)})',
                    ),
                    onChange: (_) {},
                  ),
                  size: FTextFieldSizeVariant.lg,
                  readOnly: true,
                  enableInteractiveSelection: false,
                  enabled: !_importing,
                  onTap: _findEndpoint,
                  onTapAlwaysCalled: true,
                  onSubmit: (_) => _findEndpoint(),
                  prefixBuilder: (context, _, _) => _agentFieldIcon(
                    context,
                    Icons.key_outlined,
                    key: const ValueKey('agent-provider-icon'),
                  ),
                  suffixBuilder: (context, _, _) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: Icon(
                      Icons.expand_more,
                      size: 18,
                      color: context.tokens.textSecondary,
                    ),
                  ),
                ),
                if (endpoint.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 42,
                      end: 12,
                    ),
                    child: _endpointText(
                      context,
                      endpoint,
                      textKey: const ValueKey('agent-selected-provider-path'),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
        if (_customEndpoint) ...[
          const SizedBox(height: 10),
          SerlinkTextField(
            key: const ValueKey('agent-socket-field'),
            controller: widget.socketController,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: l10n.agentManualEndpointAction,
              hintText: l10n.agentSocketHint,
            ),
          ),
        ],
        const SizedBox(height: 16),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: widget.publicKeyController,
          builder: (context, value, _) => _keySelection(value),
        ),
        if (_manualPublicKey) ...[
          const SizedBox(height: 12),
          SerlinkTextField(
            key: const ValueKey('agent-public-key-field'),
            controller: widget.publicKeyController,
            autocorrect: false,
            enableSuggestions: false,
            minLines: 2,
            maxLines: 3,
            onChanged: (_) => setState(() {
              _selectedLabel = null;
              _selectedFingerprint = null;
            }),
            decoration: InputDecoration(
              labelText: l10n.agentPublicKeyLabel,
              hintText: l10n.agentPublicKeyHint,
            ),
          ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 12),
          SerlinkAlert.danger(message: _error!, compact: true),
        ],
      ],
    );
  }
}

Widget _endpointText(BuildContext context, String endpoint, {Key? textKey}) {
  final style = Theme.of(context).textTheme.bodySmall
      ?.copyWith(color: context.tokens.textSecondary);
  return LayoutBuilder(
    builder: (context, constraints) {
      final text = Text(
        endpoint,
        key: textKey,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
      final painter = TextPainter(
        text: TextSpan(text: endpoint, style: style),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final truncated = painter.didExceedMaxLines;
      painter.dispose();
      return truncated
          ? SerlinkTooltip(message: endpoint, preferBelow: true, child: text)
          : text;
    },
  );
}

class _AgentEndpointDialog extends ConsumerStatefulWidget {
  const _AgentEndpointDialog({required this.current});

  final String current;

  @override
  ConsumerState<_AgentEndpointDialog> createState() =>
      _AgentEndpointDialogState();
}

class _AgentEndpointDialogState extends ConsumerState<_AgentEndpointDialog> {
  late Future<List<DiscoveredSshAgent>> _request = _discover();

  Future<List<DiscoveredSshAgent>> _discover() async {
    final endpoints = await ref.read(sshAgentEndpointLoaderProvider)();
    return endpoints.toList()..sort((a, b) {
      final byKeys = b.identities.length.compareTo(a.identities.length);
      return byKeys == 0 ? a.socketPath.compareTo(b.socketPath) : byKeys;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FutureBuilder<List<DiscoveredSshAgent>>(
      future: _request,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final endpoints = snapshot.data ?? const <DiscoveredSshAgent>[];
        return SerlinkDialog(
          maxWidth: _adaptiveDialogWidth(context, _dialogWidthMedium),
          title: Text(l10n.agentChooseEndpointTitle),
          content: SizedBox(
            width: 560,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: SerlinkScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (loading)
                      SizedBox(
                        height: 96,
                        child: Center(
                          child: SerlinkLoadingIndicator(
                            semanticsLabel: l10n.loadingSemantics,
                          ),
                        ),
                      )
                    else if (snapshot.hasError)
                      SerlinkAlert.danger(
                        message: l10n.sshAuthAgentUnavailableMessage,
                        compact: true,
                      )
                    else if (endpoints.isEmpty)
                      SerlinkAlert.info(
                        message: l10n.agentDiscoveryEmptyMessage,
                        compact: true,
                      )
                    else
                      for (final endpoint in endpoints) _row(endpoint),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            SerlinkTextButton(
              key: const ValueKey('agent-refresh-providers-button'),
              onPressed: loading
                  ? null
                  : () {
                      ref.invalidate(sshAgentPickerLocationsProvider);
                      setState(() {
                        _request = _discover();
                      });
                    },
              child: Text(l10n.agentRefreshProvidersAction),
            ),
            SerlinkTextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancelAction),
            ),
          ],
        );
      },
    );
  }

  Widget _row(DiscoveredSshAgent endpoint) {
    final l10n = context.l10n;
    final label =
        endpoint.providerHint ??
        (endpoint.isSystem ? l10n.agentSystemTitle : l10n.agentLocalTitle);
    return ListRow(
      onTap: () => Navigator.of(context).pop(endpoint),
      padding: const EdgeInsets.all(12),
      selected: widget.current == endpoint.socketPath,
      child: Row(
        children: [
          const Icon(Icons.hub_outlined, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label (${l10n.agentDiscoveredKeysCount(endpoint.identities.length)})',
                ),
                const SizedBox(height: 4),
                _endpointText(context, endpoint.socketPath),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _agentFieldIcon(BuildContext context, IconData icon, {Key? key}) =>
    Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 10),
      child: SizedBox.square(
        dimension: 20,
        child: Icon(
          key: key,
          icon,
          size: 18,
          color: context.tokens.textSecondary,
        ),
      ),
    );

class _AgentKeySelect extends ConsumerStatefulWidget {
  const _AgentKeySelect({
    super.key,
    required this.endpoint,
    required this.publicKey,
    required this.title,
    required this.fingerprint,
    required this.enabled,
    required this.onSelected,
    required this.onClear,
  });

  final String endpoint;
  final String publicKey;
  final String title;
  final String? fingerprint;
  final bool enabled;
  final ValueChanged<SshAgentIdentityChoice> onSelected;
  final VoidCallback onClear;

  @override
  ConsumerState<_AgentKeySelect> createState() => _AgentKeySelectState();
}

class _AgentKeySelectState extends ConsumerState<_AgentKeySelect> {
  Future<List<SshAgentIdentityChoice>>? _request;
  Map<String, SshAgentIdentityChoice> _choices = const {};

  String _choiceValue(String publicKey, String endpoint) =>
      '$endpoint\n$publicKey';

  Future<Iterable<String>> _filter(String query) async {
    final request = _request ??= ref.read(sshAgentIdentityLoaderProvider)(
      widget.endpoint.isEmpty ? null : widget.endpoint,
    );
    final choices = await request;
    if (!mounted) return const [];
    _choices = {
      for (final choice in choices)
        _choiceValue(choice.publicKey, choice.socketPath ?? widget.endpoint):
            choice,
    };
    final normalized = query.trim().toLowerCase();
    return [
      if (normalized.isEmpty ||
          context.l10n.agentAllKeysTitle.toLowerCase().contains(normalized))
        '',
      for (final MapEntry(key: value, value: choice) in _choices.entries)
        if ('${choice.label} ${choice.fingerprint} ${choice.socketPath ?? ''}'
            .toLowerCase()
            .contains(normalized))
          value,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FSelect<String>.searchBuilder(
      key: const ValueKey('agent-select-key-button'),
      control: FSelectControl.lifted(
        value: widget.publicKey.isEmpty
            ? ''
            : _choiceValue(widget.publicKey, widget.endpoint),
        onChange: (value) {
          if (value == null) return;
          if (value.isEmpty) {
            widget.onClear();
          } else {
            widget.onSelected(_choices[value]!);
          }
        },
      ),
      popoverControl: FPopoverControl.managed(
        // Refresh on the next open, while reusing one request during search.
        onChange: (shown) {
          if (!shown) _request = null;
        },
      ),
      enabled: widget.enabled,
      size: FTextFieldSizeVariant.lg,
      format: (_) => widget.title,
      builder: (context, _, _, child) => SerlinkTooltip(
        message: [widget.title, ?widget.fingerprint].join('\n'),
        child: child,
      ),
      prefixBuilder: (context, _, _) => _agentFieldIcon(
        context,
        widget.publicKey.isEmpty ? Icons.layers_outlined : Icons.key_outlined,
        key: const ValueKey('agent-key-icon'),
      ),
      suffixBuilder: (context, _, _) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 12),
        child: Icon(
          Icons.expand_more,
          size: 18,
          color: context.tokens.textSecondary,
        ),
      ),
      searchFieldProperties: FSelectSearchFieldProperties(
        hint: l10n.agentSearchKeysHint,
        autocorrect: false,
        enableSuggestions: false,
      ),
      contentConstraints: const FAutoWidthPortalConstraints(maxHeight: 320),
      filter: _filter,
      contentErrorBuilder: (context, _, _) => Padding(
        padding: const EdgeInsets.all(12),
        child: Text(l10n.sshAuthAgentUnavailableMessage),
      ),
      contentEmptyBuilder: (context, _) => Padding(
        padding: const EdgeInsets.all(12),
        child: Text(l10n.agentNoMatchingKeysMessage),
      ),
      contentBuilder: (context, query, values) => [
        for (final value in values)
          if (value.isEmpty)
            FSelectItem<String>(
              value: '',
              prefix: const SizedBox.square(
                dimension: 20,
                child: Icon(Icons.layers_outlined, size: 18),
              ),
              title: Text(l10n.agentAllKeysTitle),
              subtitle: _choices.isEmpty
                  ? Text(l10n.sshAuthAgentEmptyMessage)
                  : null,
            )
          else if (_choices[value] case final choice?)
            FSelectItem<String>(
              value: value,
              prefix: const SizedBox.square(
                dimension: 20,
                child: Icon(Icons.key_outlined, size: 18),
              ),
              title: SerlinkTooltip(
                message: [
                  choice.label,
                  choice.fingerprint,
                  ?choice.socketPath,
                ].join('\n'),
                child: Text(
                  choice.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              subtitle: SerlinkTooltip(
                message: choice.fingerprint,
                child: Text(
                  choice.fingerprint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
      ],
    );
  }
}

class _SavedCredentialFields extends StatefulWidget {
  const _SavedCredentialFields({
    required this.identityOptions,
    required this.selectedIdentityIds,
    required this.loadingOptions,
    required this.onToggleIdentity,
    required this.onSwapIdentities,
    required this.onEditIdentity,
    required this.onDeleteIdentity,
  });

  final List<IdentityConfig> identityOptions;
  final Set<IdentityId> selectedIdentityIds;
  final bool loadingOptions;
  final ValueChanged<IdentityId> onToggleIdentity;
  final void Function(IdentityId, IdentityId) onSwapIdentities;
  final ValueChanged<IdentityConfig> onEditIdentity;
  final ValueChanged<IdentityConfig> onDeleteIdentity;

  @override
  State<_SavedCredentialFields> createState() => _SavedCredentialFieldsState();
}

class _SavedCredentialFieldsState extends State<_SavedCredentialFields> {
  static const _inlineLimit = 3;
  final _search = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _updateSearch() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final byId = {
      for (final identity in widget.identityOptions) identity.id: identity,
    };
    // Preserve the host's configured identity order; sorting is presentation
    // only and must not change the order in which SSH tries its credentials.
    final selected = [for (final id in widget.selectedIdentityIds) ?byId[id]];
    final terms = _search.text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty)
        .toList();
    bool matches(IdentityConfig identity) {
      if (terms.isEmpty) return true;
      final metadata = [
        identity.displayName,
        ?identity.usernameHint,
        ?identity.certificatePrincipal,
        _identityKindLabel(l10n, identity.kind),
        identity.kind.name,
      ].join(' ').toLowerCase();
      return terms.every(metadata.contains);
    }

    final remaining = widget.identityOptions
        .where(
          (identity) =>
              !widget.selectedIdentityIds.contains(identity.id) &&
              matches(identity),
        )
        .toList();
    final searchable =
        widget.identityOptions.length > _inlineLimit || _search.text.isNotEmpty;

    Widget row(IdentityConfig identity, {int? index}) =>
        _CredentialSelectionRow(
          key: ValueKey('credential-row-${identity.id.value}'),
          identity: identity,
          selected: index != null,
          position: index != null && selected.length > 1 ? index + 1 : null,
          onMoveUp: index != null && index > 0
              ? () =>
                    widget.onSwapIdentities(identity.id, selected[index - 1].id)
              : null,
          onMoveDown: index != null && index + 1 < selected.length
              ? () =>
                    widget.onSwapIdentities(identity.id, selected[index + 1].id)
              : null,
          enabled: !widget.loadingOptions,
          onToggle: widget.onToggleIdentity,
          onEdit: widget.onEditIdentity,
          onDelete: widget.onDeleteIdentity,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.identityOptions.isEmpty)
          const _CredentialsEmptyState()
        else
          AnimatedOpacity(
            duration: const Duration(milliseconds: 130),
            opacity: widget.loadingOptions ? 0.54 : 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (selected.length > 1) ...[
                  Text(
                    l10n.hostCredentialOrder,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                ],
                for (var index = 0; index < selected.length; index += 1) ...[
                  if (index > 0) const SizedBox(height: 8),
                  row(selected[index], index: index),
                ],
                if (remaining.isNotEmpty || _search.text.isNotEmpty) ...[
                  if (selected.isNotEmpty) const SizedBox(height: 12),
                  if (searchable) ...[
                    SerlinkTextField(
                      key: const ValueKey('credential-search'),
                      controller: _search,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.search,
                      onChanged: (_) => _updateSearch(),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search, size: 18),
                        hintText: l10n.hostCredentialSearchHint,
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : SerlinkIconButton(
                                key: const ValueKey('credential-search-clear'),
                                tooltip: l10n.clearSearchTooltip,
                                onPressed: () {
                                  _search.clear();
                                  _updateSearch();
                                },
                                icon: const Icon(Icons.close, size: 16),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (remaining.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        selected.any(matches)
                            ? l10n.hostCredentialMatchesSelected
                            : l10n.hostsNoMatchesTitle,
                        textAlign: TextAlign.center,
                      ),
                    )
                  else if (selected.isNotEmpty || searchable) ...[
                    Text(
                      '${selected.isEmpty ? l10n.credentialsDialogTitle : l10n.hostOtherCredentialsTitle} (${remaining.length})',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: context.tokens.textSecondary),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (remaining.length <= _inlineLimit)
                    for (var index = 0; index < remaining.length; index++) ...[
                      if (index > 0) const SizedBox(height: 6),
                      row(remaining[index]),
                    ]
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: math.min(
                          280,
                          MediaQuery.sizeOf(context).height * 0.32,
                        ),
                      ),
                      child: Scrollbar(
                        controller: _scroll,
                        thumbVisibility: !context.usesTouchControls,
                        child: ScrollConfiguration(
                          behavior: ScrollConfiguration.of(context)
                              .copyWith(scrollbars: false),
                          child: SerlinkScrollFade(
                            child: ListView.separated(
                              key: const ValueKey('credential-results'),
                              controller: _scroll,
                              shrinkWrap: true,
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              itemCount: remaining.length,
                              itemBuilder: (_, index) => row(remaining[index]),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 6),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Keep errors in view even when the form is scrolled or the keyboard is up.
class _EditorContent extends StatelessWidget {
  const _EditorContent({required this.error, required this.child});

  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(child: child),
          if (error case final message?)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * 0.45,
              ),
              child: Semantics(
                liveRegion: true,
                child: SerlinkScrollView(
                  padding: const EdgeInsets.only(top: 8),
                  child: SerlinkAlert.danger(message: message, compact: true),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CredentialsEmptyState extends StatelessWidget {
  const _CredentialsEmptyState();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
      decoration: BoxDecoration(
        color: t.surfaceSunken,
        borderRadius: SerlinkRadii.control,
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.badge_outlined, size: 20, color: t.textMuted),
          const SizedBox(height: 8),
          Text(
            l10n.hostNoSavedCredentials,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: t.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CredentialSelectionRow extends StatelessWidget {
  const _CredentialSelectionRow({
    super.key,
    required this.identity,
    required this.selected,
    required this.position,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.enabled,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final IdentityConfig identity;
  final bool selected;
  final int? position;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final bool enabled;
  final ValueChanged<IdentityId> onToggle;
  final ValueChanged<IdentityConfig> onEdit;
  final ValueChanged<IdentityConfig> onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    final subtitle = l10n.joinMetadata([
      _identityKindLabel(l10n, identity.kind),
      if (identity.usernameHint case final username?)
        l10n.identityUserLabel(username),
      if (identity.certificatePrincipal case final principal?)
        l10n.identityPrincipalLabel(principal),
    ]);
    final side = context.usesTouchControls ? 44.0 : 32.0;
    final controls = [
      if (onMoveUp != null)
        SerlinkIconButton(
          key: ValueKey('credential-up-${identity.id.value}'),
          tooltip: l10n.hostMoveJumpUp,
          constraints: BoxConstraints.tightFor(width: side, height: side),
          onPressed: enabled ? onMoveUp : null,
          icon: const Icon(Icons.arrow_upward, size: 18),
        ),
      if (onMoveDown != null)
        SerlinkIconButton(
          key: ValueKey('credential-down-${identity.id.value}'),
          tooltip: l10n.hostMoveJumpDown,
          constraints: BoxConstraints.tightFor(width: side, height: side),
          onPressed: enabled ? onMoveDown : null,
          icon: const Icon(Icons.arrow_downward, size: 18),
        ),
      SerlinkIconButton(
        key: ValueKey('credential-edit-${identity.id.value}'),
        tooltip: l10n.hostEditCredentialTooltip,
        constraints: BoxConstraints.tightFor(width: side, height: side),
        onPressed: enabled ? () => onEdit(identity) : null,
        icon: const Icon(Icons.edit_outlined, size: 18),
      ),
    ];
    return SerlinkContextMenu(
      enabled: enabled,
      actions: [
        SerlinkMenuAction(
          label: l10n.hostEditCredentialTooltip,
          icon: Icons.edit_outlined,
          onPressed: () => onEdit(identity),
        ),
        SerlinkMenuAction(
          label: l10n.credentialsDeleteTooltip,
          icon: Icons.delete_outline,
          onPressed: () => onDelete(identity),
        ),
      ],
      child: ListRow(
        selected: selected,
        onTap: enabled ? () => onToggle(identity.id) : null,
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: selected || context.usesTouchControls ? 10 : 6,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stack =
                position != null &&
                constraints.maxWidth <
                    side * controls.length +
                        48 +
                        MediaQuery.textScalerOf(context).scale(120);
            final summary = Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected
                        ? t.accentPrimary.withValues(alpha: 0.16)
                        : t.surfaceSunken,
                    borderRadius: SerlinkRadii.control,
                  ),
                  alignment: Alignment.center,
                  child: position == null
                      ? Icon(
                          _identityKindIcon(identity.kind),
                          size: 18,
                          color: selected ? t.accentPrimary : t.textSecondary,
                        )
                      : Text(
                          '$position',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: t.accentPrimary),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SerlinkTooltip(
                    message: '${identity.displayName}\n$subtitle',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          identity.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: t.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: t.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!stack) ...controls,
              ],
            );
            if (!stack) return summary;
            return Column(
              children: [
                summary,
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: controls,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
