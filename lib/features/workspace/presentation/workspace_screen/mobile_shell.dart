part of '../workspace_screen.dart';

class MobileWorkspaceScreen extends ConsumerWidget {
  const MobileWorkspaceScreen({super.key});

  static const double _tabletBreakpoint = 768;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workspaceTabControllerProvider);
    final controller = ref.read(workspaceTabControllerProvider.notifier);
    final selectedIndex = _mobileAreaIndex(state.area);
    // Read before Scaffold removes the consumed insets from its descendants.
    final hideBottomNavigation =
        Theme.of(context).platform == TargetPlatform.iOS &&
        MediaQuery.viewInsetsOf(context).bottom > 0;
    final session = ref.watch(vaultSessionControllerProvider).value;
    if (session != null && !session.localDataHealthy) {
      return Scaffold(
        body: SerlinkWindowBackdrop(
          child: _VaultAccessSurface(session: session),
        ),
      );
    }

    return Scaffold(
      body: SerlinkWindowBackdrop(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= _tabletBreakpoint;
            return FScaffold(
              // The outer Material scaffold already applies keyboard insets.
              resizeToAvoidBottomInset: false,
              scaffoldStyle: const FScaffoldStyleDelta.delta(
                backgroundColor: Colors.transparent,
                footerDecoration: DecorationDelta.value(BoxDecoration()),
              ),
              childPad: false,
              sidebar: wide
                  ? _MobileSidebar(
                      selected: state.area,
                      onSelected: (area) => _selectMobileArea(
                        ref,
                        controller,
                        current: state.area,
                        next: area,
                      ),
                    )
                  : null,
              header: _MobileHeader(area: state.area),
              footer: wide || hideBottomNavigation
                  ? null
                  : _MobileBottomNavigation(
                      index: selectedIndex,
                      onChange: (index) => _selectMobileArea(
                        ref,
                        controller,
                        current: state.area,
                        next: _mobileAreaAt(index),
                      ),
                    ),
              child: _MobileMainSurface(state: state),
            );
          },
        ),
      ),
    );
  }
}

class _MobileHeader extends ConsumerWidget {
  const _MobileHeader({required this.area});

  final WorkspaceArea area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(_mobileHeaderCountProvider(area));
    return FHeader(
      key: const ValueKey('mobile-workspace-header'),
      style: const FHeaderStyleDelta.delta(
        constraints: BoxConstraints(minHeight: 54),
        padding: EdgeInsetsGeometryDelta.value(
          EdgeInsets.symmetric(
            horizontal: _mobileSurfaceHorizontalPadding,
            vertical: 9,
          ),
        ),
      ),
      title: _MobileHeaderTitle(
        title: _mobileAreaTitle(context.l10n, area),
        count: count,
      ),
      suffixes: [_MobileHeaderActions(area: area)],
    );
  }
}

// A null count suppresses search and the badge on an empty collection.
// A filtered list with zero matches still needs its search field.
final _mobileHeaderCountProvider = Provider.autoDispose
    .family<int?, WorkspaceArea>((ref, area) {
      switch (area) {
        case WorkspaceArea.hosts:
          final session = ref.watch(vaultSessionControllerProvider).value;
          if (session?.vaultState != VaultState.unlocked) {
            return null;
          }
          final hosts = ref
              .watch(hostSummariesProvider(session!.unlockGeneration))
              .value;
          final query = ref.watch(_workspaceSearchQueryProvider(area));
          return hosts == null || (hosts.isEmpty && query.isEmpty)
              ? null
              : filterHostSummaries(hosts, query).length;
        case WorkspaceArea.sessions:
          final state = ref.watch(workspaceTabControllerProvider);
          return state.tabs.isEmpty ? null : state.tabs.length;
        case WorkspaceArea.transfers:
          final queue = ref.watch(transferQueueStateProvider).value;
          final query = ref.watch(_workspaceSearchQueryProvider(area));
          return queue == null || (queue.tasks.isEmpty && query.isEmpty)
              ? null
              : filterTransferTasks(queue.tasks, query).length;
        case WorkspaceArea.snippets:
          final session = ref.watch(vaultSessionControllerProvider).value;
          if (session?.vaultState != VaultState.unlocked) {
            return null;
          }
          final snippets = ref
              .watch(snippetsProvider(session!.unlockGeneration))
              .value;
          final query = ref.watch(_workspaceSearchQueryProvider(area));
          return snippets == null || (snippets.isEmpty && query.isEmpty)
              ? null
              : filterCommandSnippets(snippets, query).length;
        case WorkspaceArea.settings:
          return null;
      }
    });

class _MobileHeaderTitle extends StatelessWidget {
  const _MobileHeaderTitle({required this.title, this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 1),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            key: const ValueKey('mobile-header-title-row'),
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: t.textPrimary,
                    fontSize: 18.5,
                    fontWeight: FontWeight.w700,
                    height: 1.08,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                _CountBadge(
                  key: const ValueKey('mobile-header-count-badge'),
                  count: count!,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MobileHeaderActions extends ConsumerWidget {
  const _MobileHeaderActions({required this.area});

  final WorkspaceArea area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (area) {
      WorkspaceArea.hosts => _buildHostsActions(context, ref),
      WorkspaceArea.sessions => _buildSessionsActions(context, ref),
      WorkspaceArea.transfers => _buildTransfersActions(context, ref),
      WorkspaceArea.snippets => _buildSnippetsActions(context, ref),
      WorkspaceArea.settings => _watchButton(context, ref),
    };
  }

  Widget _watchButton(BuildContext context, WidgetRef ref) {
    if (!ref.watch(platformCapabilitiesProvider).watch) {
      return const SizedBox.shrink();
    }
    return _MobileHeaderIconButton(
      key: const ValueKey('watch-phone-entry'),
      tooltip: context.l10n.watchInbox,
      icon: Icons.notifications_none_rounded,
      onPressed: () => WatchScreen.open(context, approvals: true),
    );
  }

  Widget _buildHostsActions(BuildContext context, WidgetRef ref) {
    final session = ref.watch(vaultSessionControllerProvider).value;
    if (session?.vaultState != VaultState.unlocked) {
      return _watchButton(context, ref);
    }
    final canSort = ref.watch(
      hostSummariesProvider(session!.unlockGeneration)
          .select((hosts) => (hosts.value?.length ?? 0) > 1),
    );
    return _MobileHeaderActionGroup(
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ref.watch(platformCapabilitiesProvider).watch) ...[
            _watchButton(context, ref),
            const SizedBox(width: _mobileHeaderControlGap),
          ],
          if (canSort) ...[
            _HostSortMenuButton(
              selectedOrder: ref.watch(_hostSortOrderProvider),
              onSelected: ref.read(_hostSortOrderProvider.notifier).setOrder,
              mobile: true,
            ),
            const SizedBox(width: _mobileHeaderControlGap),
          ],
          _MobileHeaderIconButton(
            key: const ValueKey('add-host-button'),
            tooltip: context.l10n.hostsAddTooltip,
            icon: Icons.add,
            onPressed: () => _showAddHostDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionsActions(BuildContext context, WidgetRef ref) {
    return _MobileHeaderActionGroup(
      action: _MobileHeaderIconButton(
        key: const ValueKey('mobile-new-session-button'),
        tooltip: context.l10n.tabsNewConnectionTooltip,
        icon: Icons.add,
        onPressed: () {
          ref
              .read(_workspaceSearchQueryProvider(WorkspaceArea.hosts).notifier)
              .clear();
          ref
              .read(workspaceTabControllerProvider.notifier)
              .selectArea(WorkspaceArea.hosts);
        },
      ),
    );
  }

  Widget _buildTransfersActions(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(transferQueueStateProvider).value;
    if (queue == null || queue.tasks.isEmpty) {
      return const SizedBox.shrink();
    }
    final query = ref.watch(
      _workspaceSearchQueryProvider(WorkspaceArea.transfers),
    );
    final visible = filterTransferTasks(queue.tasks, query);
    final filtered = visible.length != queue.tasks.length;
    final activeCount = visible.where(_transferIsActive).length;
    return _MobileHeaderActionGroup(
      status: activeCount > 0
          ? StatusPill(
              label: context.l10n.transfersActiveCount(activeCount),
              color: context.tokens.statusInfo,
            )
          : null,
      action: _MobileHeaderIconButton(
        key: const ValueKey('clear-transfers-button'),
        tooltip: filtered
            ? context.l10n.transfersClearFilteredHint
            : context.l10n.transfersClearAction,
        icon: Icons.delete_sweep_outlined,
        onPressed: filtered
            ? null
            : () => unawaited(_clearTransfers(context, ref, queue)),
      ),
    );
  }

  Widget _buildSnippetsActions(BuildContext context, WidgetRef ref) {
    final session = ref.watch(vaultSessionControllerProvider).value;
    if (session?.vaultState != VaultState.unlocked) {
      return const SizedBox.shrink();
    }
    return _MobileHeaderActionGroup(
      action: _MobileHeaderIconButton(
        key: const ValueKey('add-snippet-button'),
        tooltip: context.l10n.snippetsAddTooltip,
        icon: Icons.add,
        onPressed: () => _showSnippetDialog(context),
      ),
    );
  }
}

class _MobileHeaderActionGroup extends StatelessWidget {
  const _MobileHeaderActionGroup({this.status, this.action});

  final Widget? status;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status != null) ...[
          status!,
          const SizedBox(width: _mobileHeaderControlGap),
        ],
        ?action,
      ],
    );
  }
}

const double _mobileHeaderActionSide = 44;
const double _mobileHeaderActionIconSize = 19;
const double _mobileHeaderControlGap = 10;
const double _mobileSurfaceHorizontalPadding = 16;
const double _mobileSurfaceTopGap = 8;
const double _mobileSurfaceBottomPadding = 12;
const EdgeInsets _mobileSurfaceListPadding = EdgeInsets.fromLTRB(
  _mobileSurfaceHorizontalPadding,
  _mobileSurfaceTopGap,
  _mobileSurfaceHorizontalPadding,
  _mobileSurfaceBottomPadding,
);
const EdgeInsets _mobileSearchBarPadding = EdgeInsets.fromLTRB(16, 10, 16, 8);

class _MobileHeaderIconButton extends StatelessWidget {
  const _MobileHeaderIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SerlinkIconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      constraints: const BoxConstraints.tightFor(
        width: _mobileHeaderActionSide,
        height: _mobileHeaderActionSide,
      ),
      iconSize: _mobileHeaderActionIconSize,
    );
  }
}

class _MobileMainSurface extends ConsumerWidget {
  const _MobileMainSurface({required this.state});

  final WorkspaceState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final area = state.area;
    final searchable = switch (area) {
      WorkspaceArea.hosts ||
      WorkspaceArea.snippets ||
      WorkspaceArea.transfers => ref.watch(
        _mobileHeaderCountProvider(area).select((count) => count != null),
      ),
      WorkspaceArea.sessions || WorkspaceArea.settings => false,
    };
    return Column(
      children: [
        if (searchable)
          Padding(
            key: const ValueKey('mobile-workspace-search-bar'),
            padding: _mobileSearchBarPadding,
            child: _WorkspaceHeaderSearch(
              key: ValueKey(area),
              area: area,
              mobile: true,
            ),
          ),
        Expanded(child: _MainSurface(state: state)),
      ],
    );
  }
}

class _MobileSidebar extends StatelessWidget {
  const _MobileSidebar({required this.selected, required this.onSelected});

  final WorkspaceArea selected;
  final ValueChanged<WorkspaceArea> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      width: 220,
      child: DecoratedBox(
        decoration: BoxDecoration(color: context.tokens.surfaceSunken),
        child: SafeArea(
          right: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(8, 4, 8, 12),
                  child: _BrandMark(),
                ),
                _NavItem(
                  icon: Icons.dns_outlined,
                  label: l10n.navHosts,
                  selected: selected == WorkspaceArea.hosts,
                  onTap: () => onSelected(WorkspaceArea.hosts),
                ),
                _NavItem(
                  icon: Icons.terminal_outlined,
                  label: l10n.navSessions,
                  selected: selected == WorkspaceArea.sessions,
                  onTap: () => onSelected(WorkspaceArea.sessions),
                ),
                _NavItem(
                  icon: Icons.sync_alt_outlined,
                  label: l10n.navTransfers,
                  selected: selected == WorkspaceArea.transfers,
                  onTap: () => onSelected(WorkspaceArea.transfers),
                ),
                _NavItem(
                  icon: Icons.code_outlined,
                  label: l10n.navSnippets,
                  selected: selected == WorkspaceArea.snippets,
                  onTap: () => onSelected(WorkspaceArea.snippets),
                ),
                const Spacer(),
                _NavItem(
                  icon: Icons.settings_outlined,
                  label: l10n.navSettings,
                  selected: selected == WorkspaceArea.settings,
                  onTap: () => onSelected(WorkspaceArea.settings),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileBottomNavigation extends StatelessWidget {
  const _MobileBottomNavigation({required this.index, required this.onChange});

  final int index;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      final t = context.tokens;
      return IosNativeTabBar(
        key: const ValueKey('mobile-workspace-bottom-navigation'),
        index: index,
        labels: [
          l10n.navHosts,
          l10n.navSessions,
          l10n.navTransfers,
          l10n.navSnippets,
          l10n.navSettings,
        ],
        onChanged: onChange,
        tint: t.accentPrimary,
        brightness: Theme.of(context).brightness,
        fallback: CupertinoTabBar(
          currentIndex: index,
          height: 49,
          onTap: onChange,
          activeColor: t.accentPrimary,
          inactiveColor: t.textSecondary,
          backgroundColor: t.surfaceRaised.withValues(alpha: 0.96),
          border: Border(top: BorderSide(color: t.borderSubtle, width: 0.5)),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(CupertinoIcons.square_stack_3d_up),
              activeIcon: const Icon(CupertinoIcons.square_stack_3d_up_fill),
              label: l10n.navHosts,
            ),
            BottomNavigationBarItem(
              icon: const Icon(CupertinoIcons.macwindow),
              label: l10n.navSessions,
            ),
            BottomNavigationBarItem(
              icon: const Icon(CupertinoIcons.arrow_up_arrow_down),
              label: l10n.navTransfers,
            ),
            BottomNavigationBarItem(
              icon: const Icon(CupertinoIcons.chevron_left_slash_chevron_right),
              label: l10n.navSnippets,
            ),
            BottomNavigationBarItem(
              icon: const Icon(CupertinoIcons.gear_alt),
              activeIcon: const Icon(CupertinoIcons.gear_alt_fill),
              label: l10n.navSettings,
            ),
          ],
        ),
      );
    }
    return FBottomNavigationBar(
      key: const ValueKey('mobile-workspace-bottom-navigation'),
      index: index,
      onChange: onChange,
      children: [
        FBottomNavigationBarItem(
          icon: const Icon(Icons.dns_outlined),
          label: Text(l10n.navHosts),
        ),
        FBottomNavigationBarItem(
          icon: const Icon(Icons.terminal_outlined),
          label: Text(l10n.navSessions),
        ),
        FBottomNavigationBarItem(
          icon: const Icon(Icons.sync_alt_outlined),
          label: Text(l10n.navTransfers),
        ),
        FBottomNavigationBarItem(
          icon: const Icon(Icons.code_outlined),
          label: Text(l10n.navSnippets),
        ),
        FBottomNavigationBarItem(
          icon: const Icon(Icons.settings_outlined),
          label: Text(l10n.navSettings),
        ),
      ],
    );
  }
}

void _selectMobileArea(
  WidgetRef ref,
  WorkspaceTabController controller, {
  required WorkspaceArea current,
  required WorkspaceArea next,
}) {
  if (next != current) {
    ref.read(vaultSessionControllerProvider.notifier).resetUnlockFailureState();
  }
  controller.selectArea(next);
}

int _mobileAreaIndex(WorkspaceArea area) {
  return switch (area) {
    WorkspaceArea.hosts => 0,
    WorkspaceArea.sessions => 1,
    WorkspaceArea.transfers => 2,
    WorkspaceArea.snippets => 3,
    WorkspaceArea.settings => 4,
  };
}

WorkspaceArea _mobileAreaAt(int index) {
  return switch (index) {
    0 => WorkspaceArea.hosts,
    1 => WorkspaceArea.sessions,
    2 => WorkspaceArea.transfers,
    3 => WorkspaceArea.snippets,
    _ => WorkspaceArea.settings,
  };
}

String _mobileAreaTitle(AppLocalizations l10n, WorkspaceArea area) {
  return switch (area) {
    WorkspaceArea.hosts => l10n.navHosts,
    WorkspaceArea.sessions => l10n.navSessions,
    WorkspaceArea.transfers => l10n.navTransfers,
    WorkspaceArea.snippets => l10n.navSnippets,
    WorkspaceArea.settings => l10n.navSettings,
  };
}
