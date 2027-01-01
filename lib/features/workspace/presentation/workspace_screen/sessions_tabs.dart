part of '../workspace_screen.dart';

class _WorkspaceTabs extends ConsumerStatefulWidget {
  const _WorkspaceTabs({required this.state});

  final WorkspaceState state;

  @override
  ConsumerState<_WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends ConsumerState<_WorkspaceTabs> {
  _TerminalToolbarSnapshot? _terminalToolbar;
  String? _terminalToolbarSignature;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final controller = ref.read(workspaceTabControllerProvider.notifier);
    final active = state.activeTab ?? state.tabs.firstOrNull;
    final toolbar = _toolbarFor(active);
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final mobile = capabilities.prefersMobileWorkspaceShell;
    final tabHeight = math.max(
      mobile ? 44.0 : 30.0,
      MediaQuery.textScalerOf(context).scale(20) + 6,
    );
    final tabInset = mobile ? 0.0 : 7.0;
    final tabDragEnabled = !capabilities.isIOS && state.tabs.length > 1;

    void openNewConnection() {
      ref
          .read(_workspaceSearchQueryProvider(WorkspaceArea.hosts).notifier)
          .clear();
      controller.selectArea(WorkspaceArea.hosts);
    }

    if (state.tabs.isEmpty || active == null) {
      return _PlaceholderSurface(
        icon: Icons.terminal_rounded,
        title: context.l10n.sessionsEmptyTitle,
        body: context.l10n.sessionsEmptyBody,
        action: SerlinkFilledButton.icon(
          onPressed: openNewConnection,
          icon: const Icon(Icons.add, size: 18),
          label: Text(context.l10n.tabsNewConnectionTooltip),
        ),
      );
    }

    return Column(
      children: [
        Container(
          height: tabHeight + 2 * tabInset,
          decoration: BoxDecoration(color: context.tokens.surfaceBase),
          child: SafeArea(
            left: mobile,
            right: mobile,
            top: false,
            bottom: false,
            child: Row(
              children: [
                Expanded(
                  child: SerlinkScrollFade(
                    child: ListView.separated(
                      key: const ValueKey('workspace-tab-strip'),
                      scrollDirection: Axis.horizontal,
                      padding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: tabInset,
                      ),
                      itemBuilder: (context, index) {
                        if (!mobile && index == state.tabs.length) {
                          return _NewTabButton(onPressed: openNewConnection);
                        }
                        final tab = state.tabs[index];
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _TabPill(
                              tab: tab,
                              selected: tab.id == active.id,
                              dragEnabled: tabDragEnabled,
                              onTap: () => controller.setActiveTab(tab.id),
                              onDragEnter: () =>
                                  controller.setActiveTab(tab.id),
                              onClose: () => controller.closeTab(tab.id),
                            ),
                            const SizedBox(width: 6),
                          ],
                        );
                      },
                      separatorBuilder: (context, index) =>
                          const SizedBox.shrink(),
                      itemCount: state.tabs.length + (mobile ? 0 : 1),
                    ),
                  ),
                ),
                if (toolbar != null) ...[
                  const SizedBox(width: SerlinkSpacing.sm),
                  _TerminalToolbar(snapshot: toolbar),
                ],
              ],
            ),
          ),
        ),
        Expanded(
          child: _ActiveTabView(
            tab: active,
            onTerminalToolbarChanged: _handleTerminalToolbarChanged,
          ),
        ),
      ],
    );
  }

  _TerminalToolbarSnapshot? _toolbarFor(WorkspaceTabState? active) {
    final toolbar = _terminalToolbar;
    if (active == null ||
        toolbar == null ||
        toolbar.tabId != active.id ||
        (active.content is! TerminalTabContent &&
            active.content is! LocalTerminalTabContent)) {
      return null;
    }
    return toolbar;
  }

  void _handleTerminalToolbarChanged(_TerminalToolbarSnapshot snapshot) {
    _terminalToolbar = snapshot;
    if (_terminalToolbarSignature == snapshot.signature || !mounted) {
      return;
    }
    setState(() {
      _terminalToolbarSignature = snapshot.signature;
    });
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.tab,
    required this.selected,
    required this.dragEnabled,
    required this.onTap,
    required this.onDragEnter,
    required this.onClose,
  });

  final WorkspaceTabState tab;
  final bool selected;
  final bool dragEnabled;
  final VoidCallback onTap;
  final VoidCallback onDragEnter;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final icon = switch (tab.content.kind) {
      WorkspaceTabKind.terminal => Icons.terminal,
      WorkspaceTabKind.sftp => Icons.folder_open,
      WorkspaceTabKind.localTerminal => Icons.computer,
    };
    final stateIcon = switch (tab.lifecycle) {
      SessionLifecycleState.connected => null,
      SessionLifecycleState.connecting ||
      SessionLifecycleState.authenticating ||
      SessionLifecycleState.verifyingHostKey ||
      SessionLifecycleState.resolvingProfile ||
      SessionLifecycleState.reconnecting => Icons.sync,
      SessionLifecycleState.disconnected => Icons.link_off,
      SessionLifecycleState.failed => Icons.error_outline,
      _ => null,
    };
    final stateColor = switch (tab.lifecycle) {
      SessionLifecycleState.failed ||
      SessionLifecycleState.disconnected => t.statusDanger,
      _ => t.statusWarning,
    };

    Widget pill = DecoratedBox(
      key: ValueKey('workspace-tab-${tab.id.value}'),
      decoration: BoxDecoration(
        color: selected ? t.surfaceRaised : Colors.transparent,
        borderRadius: SerlinkRadii.control,
      ),
      child: SerlinkPressable(
        onTap: onTap,
        borderRadius: SerlinkRadii.control,
        hoverColor: t.surfaceOverlay,
        pressedColor: t.surfaceOverlay,
        child: SizedBox(
          height: double.infinity,
          child: Padding(
            padding: const EdgeInsets.only(left: 10, right: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? t.accentPrimary : t.textSecondary,
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    tab.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? t.textPrimary : t.textSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (stateIcon != null) ...[
                  const SizedBox(width: 6),
                  Icon(stateIcon, size: 14, color: stateColor),
                ],
                _TabCloseButton(onPressed: onClose),
              ],
            ),
          ),
        ),
      ),
    );
    pill = Semantics(selected: selected, child: pill);
    if (AppWindow.usesMacStyleChrome) {
      pill = _MacTabWindowDragExclusion(child: pill);
    }
    if (!dragEnabled) {
      return pill;
    }
    if (!_tabCanReceivePaneDrop(tab)) {
      return pill;
    }
    if (!_tabCanDragPane(tab)) {
      return _TabDragTarget(onDragEnter: onDragEnter, child: pill);
    }
    return Draggable<_TerminalTabDragData>(
      data: _TerminalTabDragData(tabId: tab.id),
      feedback: _TerminalDragFeedback(label: tab.title),
      allowedButtonsFilter: _primaryPointerButton,
      childWhenDragging: Opacity(opacity: 0.5, child: pill),
      child: _TabDragTarget(onDragEnter: onDragEnter, child: pill),
    );
  }
}

class _MacTabWindowDragExclusion extends StatefulWidget {
  const _MacTabWindowDragExclusion({required this.child});

  final Widget child;

  @override
  State<_MacTabWindowDragExclusion> createState() =>
      _MacTabWindowDragExclusionState();
}

class _MacTabWindowDragExclusionState
    extends State<_MacTabWindowDragExclusion> {
  final Set<int> _activePointers = {};
  bool _hovered = false;

  void _handlePointerDown(PointerDownEvent event) {
    if (!_primaryPointerButton(event.buttons)) {
      return;
    }
    _activePointers.add(event.pointer);
    unawaited(AppWindow.setWindowDraggingEnabled(false));
  }

  void _handlePointerFinished(PointerEvent event) {
    if (!_activePointers.remove(event.pointer) ||
        _activePointers.isNotEmpty ||
        _hovered) {
      return;
    }
    unawaited(AppWindow.setWindowDraggingEnabled(true));
  }

  void _handleEnter(PointerEnterEvent event) {
    _hovered = true;
    unawaited(AppWindow.setWindowDraggingEnabled(false));
  }

  void _handleExit(PointerExitEvent event) {
    _hovered = false;
    if (_activePointers.isEmpty) {
      unawaited(AppWindow.setWindowDraggingEnabled(true));
    }
  }

  @override
  void dispose() {
    if (_hovered || _activePointers.isNotEmpty) {
      unawaited(AppWindow.setWindowDraggingEnabled(true));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: _handleEnter,
      onExit: _handleExit,
      child: Listener(
        onPointerDown: _handlePointerDown,
        onPointerUp: _handlePointerFinished,
        onPointerCancel: _handlePointerFinished,
        child: widget.child,
      ),
    );
  }
}

class _TabDragTarget extends StatefulWidget {
  const _TabDragTarget({required this.onDragEnter, required this.child});

  final VoidCallback onDragEnter;
  final Widget child;

  @override
  State<_TabDragTarget> createState() => _TabDragTargetState();
}

class _TabDragTargetState extends State<_TabDragTarget> {
  var _hovering = false;

  @override
  Widget build(BuildContext context) {
    return DragTarget<_TerminalTabDragData>(
      onWillAcceptWithDetails: (_) {
        if (!_hovering) {
          _hovering = true;
          widget.onDragEnter();
        }
        return true;
      },
      onMove: (_) {
        if (!_hovering) {
          _hovering = true;
          widget.onDragEnter();
        }
      },
      onLeave: (_) => _hovering = false,
      onAcceptWithDetails: (_) => _hovering = false,
      builder: (context, _, _) => widget.child,
    );
  }
}

bool _tabCanDragPane(WorkspaceTabState tab) {
  return switch (tab.content) {
    TerminalTabContent(:final panes) ||
    LocalTerminalTabContent(:final panes) => panes.length == 1,
    SftpTabContent() => false,
  };
}

bool _tabCanReceivePaneDrop(WorkspaceTabState tab) {
  return switch (tab.content) {
    TerminalTabContent() || LocalTerminalTabContent() => true,
    SftpTabContent() => false,
  };
}

class _TabCloseButton extends StatelessWidget {
  const _TabCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: SerlinkTooltip(
        message: context.l10n.tabsCloseTooltip,
        child: SerlinkPressable(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(4),
          hoverColor: t.accentPrimary.withValues(alpha: 0.08),
          pressedColor: t.accentPrimary.withValues(alpha: 0.14),
          child: SizedBox.square(
            dimension: context.usesTouchControls ? 44 : 22,
            child: Icon(Icons.close, size: 14, color: t.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _NewTabButton extends StatelessWidget {
  const _NewTabButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SerlinkTooltip(
      message: context.l10n.tabsNewConnectionTooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surfaceSunken,
          borderRadius: SerlinkRadii.control,
          border: Border.all(color: t.borderSubtle),
        ),
        child: SerlinkPressable(
          onTap: onPressed,
          borderRadius: SerlinkRadii.control,
          child: SizedBox.square(
            dimension: 30,
            child: Icon(Icons.add, size: 17, color: t.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _ActiveTabView extends ConsumerWidget {
  const _ActiveTabView({
    required this.tab,
    required this.onTerminalToolbarChanged,
  });

  final WorkspaceTabState tab;
  final ValueChanged<_TerminalToolbarSnapshot> onTerminalToolbarChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(workspaceTabControllerProvider.notifier);
    if (tab.content is SftpTabContent &&
        (tab.lifecycle == SessionLifecycleState.disconnected ||
            tab.lifecycle == SessionLifecycleState.failed)) {
      return _PlaceholderSurface(
        icon: Icons.link_off,
        title: l10n.sftpErrorTitle,
        body: tab.failure == null
            ? l10n.connectionInactive
            : localizedSessionFailureMessage(l10n, tab.failure!),
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            SerlinkFilledButton(
              onPressed: () => controller.reconnect(tab.id),
              child: Text(l10n.reconnectAction),
            ),
            SerlinkTextButton(
              onPressed: () => controller.closeTab(tab.id),
              child: Text(l10n.closeAction),
            ),
          ],
        ),
      );
    }

    return switch (tab.content) {
      TerminalTabContent(
        :final panes,
        :final showSplit,
        :final layout,
        :final activePane,
      ) =>
        _TerminalPane(
          key: ValueKey(panes.map((pane) => pane.sessionId.value).join(':')),
          tabId: tab.id,
          hostId: tab.hostId,
          title: tab.title,
          panes: panes,
          showSplit: showSplit,
          layout: layout,
          activePane: activePane,
          local: false,
          onOpenSftp: () =>
              controller.openSftpFromTerminalPane(tab.id, activePane),
          onToolbarSnapshotChanged: onTerminalToolbarChanged,
        ),
      LocalTerminalTabContent(
        :final panes,
        :final showSplit,
        :final layout,
        :final activePane,
      ) =>
        _TerminalPane(
          key: ValueKey(panes.map((pane) => pane.sessionId.value).join(':')),
          tabId: tab.id,
          hostId: null,
          title: l10n.localShellTitle,
          panes: panes,
          showSplit: showSplit,
          layout: layout,
          activePane: activePane,
          local: true,
          onOpenSftp: () =>
              controller.openSftpFromTerminalPane(tab.id, activePane),
          onToolbarSnapshotChanged: onTerminalToolbarChanged,
        ),
      SftpTabContent(:final sessionId, :final currentPath, :final rootPath) =>
        _SftpPane(
          key: ValueKey('${sessionId.value}:$rootPath'),
          tabId: tab.id,
          hostId: tab.hostId,
          sourceMachineName: _sourceMachineNameFromTabTitle(l10n, tab.title),
          sessionId: sessionId,
          path: currentPath,
          rootPath: rootPath,
          lifecycle: tab.lifecycle,
          onOpenTerminal: tab.hostId == null
              ? null
              : () => controller.openTerminalFromTab(tab.id),
        ),
    };
  }
}
