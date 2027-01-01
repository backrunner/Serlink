part of '../workspace_screen.dart';

const EdgeInsets _terminalViewportPadding = EdgeInsets.fromLTRB(10, 12, 10, 8);
const double _terminalMinPaneWidth = 320;
const double _terminalMinPaneHeight = 220;
const double _terminalPaneGap = 8;
const double _terminalDividerHitSize = 8;
const Duration _terminalDividerRevealDelay = Duration(milliseconds: 360);

/// Single and split panes must route every paste to the same guarded action.
class _WorkspaceTerminalView extends ConsumerWidget {
  const _WorkspaceTerminalView({
    required this.terminal,
    required this.terminalViewKey,
    required this.controller,
    required this.focusNode,
    required this.autofocus,
    required this.settings,
    required this.onKeyEvent,
    required this.onInsertText,
    required this.onPaste,
  });

  final Terminal terminal;
  final GlobalKey<TerminalViewState> terminalViewKey;
  final TerminalController controller;
  final FocusNode focusNode;
  final bool autofocus;
  final TerminalDisplaySettings settings;
  final FocusOnKeyEventCallback? onKeyEvent;
  final TerminalInsertTextInterceptor? onInsertText;
  final Future<void> Function()? onPaste;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final macOS = capabilities.isMacOS;
    final paste = macOS ? ref.watch(terminalPasteSettingsProvider).value : null;
    return TerminalView(
      terminal,
      key: terminalViewKey,
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      padding: _terminalViewportPadding,
      theme: settings.terminalThemeFor(Theme.of(context).brightness),
      textStyle: settings.textStyle,
      keyboardType: TextInputType.text,
      deleteDetection: capabilities.terminalSoftwareKeyboardDeleteDetection,
      deferKeyboardActivation: capabilities.prefersTouchUi,
      simulateScroll: !capabilities.prefersTouchUi,
      onKeyEvent: onKeyEvent,
      onInsertText: onInsertText,
      onPaste: onPaste,
      // Never fall back to direct paste while the Mac preference is loading.
      enablePasteShortcut: !macOS || paste?.shortcut == true,
      onLocalSecondaryTap: !macOS
          ? null
          : (details, cell) => paste == null
                ? null
                : _rightClick(context, paste, details.globalPosition, cell),
    );
  }

  FutureOr<Intent?> _rightClick(
    BuildContext context,
    TerminalPasteSettings paste,
    Offset position,
    CellOffset cell,
  ) {
    final selection = controller.selection?.normalized;
    final canCopy = selection != null && !selection.isCollapsed;
    // Selection endpoints are exclusive in the painted terminal.
    final onSelection =
        canCopy &&
        selection.contains(cell) &&
        (selection is BufferRangeBlock
            ? cell.x < selection.end.x
            : cell != selection.end);
    final menu = paste.rightClick == TerminalRightClick.menu;
    if (!menu && !onSelection) {
      return paste.rightClick == TerminalRightClick.paste
          ? const PasteTextIntent(SelectionChangedCause.tap)
          : null;
    }

    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final l10n = context.l10n;
    final t = context.tokens;
    PopupMenuItem<Intent> item(
      Intent intent,
      IconData icon,
      String title,
      String? shortcut,
    ) => PopupMenuItem(
      value: intent,
      height: 38,
      child: Row(
        children: [
          Icon(icon, size: 16, color: t.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.bodyMedium),
          ),
          if (shortcut != null)
            Text(
              shortcut,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: t.textMuted),
            ),
        ],
      ),
    );
    return showMenu<Intent>(
      context: context,
      position: RelativeRect.fromSize(
        overlay.globalToLocal(position) & Size.zero,
        overlay.size,
      ),
      color: t.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: SerlinkRadii.control,
        side: BorderSide(color: t.borderSubtle),
      ),
      constraints: const BoxConstraints.tightFor(width: 196),
      menuPadding: const EdgeInsets.symmetric(vertical: 4),
      items: [
        if (canCopy)
          item(
            CopySelectionTextIntent.copy,
            Icons.copy_outlined,
            l10n.copyAction,
            '⌘C',
          ),
        if (menu)
          item(
            const PasteTextIntent(SelectionChangedCause.toolbar),
            Icons.content_paste,
            l10n.pasteAction,
            paste.shortcut ? '⌘V' : null,
          ),
      ],
    );
  }
}

class _SingleTerminalViewport extends StatefulWidget {
  const _SingleTerminalViewport({
    required this.tabId,
    required this.terminal,
    required this.controller,
    required this.focusNode,
    required this.terminalViewKey,
    required this.settings,
    required this.pane,
    required this.local,
    required this.onReconnect,
    required this.onDropTabPane,
    this.onKeyEvent,
    this.onInsertText,
    this.onPaste,
  });

  final WorkspaceTabId tabId;
  final Terminal terminal;
  final TerminalController controller;
  final FocusNode focusNode;
  final GlobalKey<TerminalViewState> terminalViewKey;
  final TerminalDisplaySettings settings;
  final TerminalPaneState pane;
  final bool local;
  final VoidCallback onReconnect;
  final void Function(WorkspaceTabId sourceTabId, _TerminalPaneDropPlacement)
  onDropTabPane;
  final FocusOnKeyEventCallback? onKeyEvent;
  final TerminalInsertTextInterceptor? onInsertText;
  final Future<void> Function()? onPaste;

  @override
  State<_SingleTerminalViewport> createState() =>
      _SingleTerminalViewportState();
}

class _SingleTerminalViewportState extends State<_SingleTerminalViewport> {
  _TerminalPaneDropPlacement? _dropPlacement;

  bool _acceptsTabDrop(_TerminalTabDragData data) {
    return data.tabId != widget.tabId;
  }

  void _updateDropPlacement(Offset globalOffset) {
    final next = _terminalPaneDropPlacementForOffset(context, globalOffset);
    if (_dropPlacement != next) {
      setState(() => _dropPlacement = next);
    }
  }

  void _clearDropPlacement() {
    if (_dropPlacement != null) {
      setState(() => _dropPlacement = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DragTarget<_TerminalTabDragData>(
      onWillAcceptWithDetails: (details) {
        final accepted = _acceptsTabDrop(details.data);
        if (accepted) {
          _updateDropPlacement(details.offset);
        }
        return accepted;
      },
      onMove: (details) => _updateDropPlacement(details.offset),
      onLeave: (_) => _clearDropPlacement(),
      onAcceptWithDetails: (details) {
        final placement =
            _dropPlacement ??
            _terminalPaneDropPlacementForOffset(context, details.offset);
        _clearDropPlacement();
        widget.onDropTabPane(details.data.tabId, placement);
      },
      builder: (context, candidates, _) {
        final dropActive = candidates.isNotEmpty;
        return Stack(
          children: [
            _WorkspaceTerminalView(
              terminal: widget.terminal,
              terminalViewKey: widget.terminalViewKey,
              controller: widget.controller,
              focusNode: widget.focusNode,
              autofocus: true,
              settings: widget.settings,
              onKeyEvent: widget.onKeyEvent,
              onInsertText: widget.onInsertText,
              onPaste: widget.onPaste,
            ),
            if (_terminalPaneNeedsOverlay(widget.pane.lifecycle))
              _TerminalPaneRecoveryOverlay(
                pane: widget.pane,
                local: widget.local,
                onReconnect: widget.onReconnect,
                onClose: null,
              ),
            _AgentPaneBadge(sessionId: widget.pane.sessionId),
            if (dropActive) _TerminalPaneDropScrim(placement: _dropPlacement),
          ],
        );
      },
    );
  }
}

_TerminalPaneDropPlacement _terminalPaneDropPlacementForOffset(
  BuildContext context,
  Offset globalOffset,
) {
  final box = context.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) {
    return _TerminalPaneDropPlacement.right;
  }
  final localOffset = box.globalToLocal(globalOffset);
  final horizontalEdge = math.min(
    localOffset.dx,
    box.size.width - localOffset.dx,
  );
  final verticalEdge = math.min(
    localOffset.dy,
    box.size.height - localOffset.dy,
  );
  if (horizontalEdge < verticalEdge) {
    return localOffset.dx < box.size.width / 2
        ? _TerminalPaneDropPlacement.left
        : _TerminalPaneDropPlacement.right;
  }
  return localOffset.dy < box.size.height / 2
      ? _TerminalPaneDropPlacement.top
      : _TerminalPaneDropPlacement.bottom;
}

/// Marks a pane controlled by an MCP client. SFTP shows the client name and
/// releases control without closing the connection; terminals keep a corner chip.
class _AgentPaneBadge extends ConsumerWidget {
  const _AgentPaneBadge({required this.sessionId, this.sftp = false});

  final SessionId sessionId;
  final bool sftp;

  Future<void> _closeAgentSession(WidgetRef ref) async {
    try {
      await ref
          .read(agentSessionBridgeProvider)
          .closeSession(sessionId, keepConnection: sftp);
    } on Object {
      // The session may already be gone; the badge disappears on refresh.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(agentSessionsProvider).value;
    AgentSessionHandle? handle;
    for (final candidate in sessions ?? const <AgentSessionHandle>[]) {
      if (candidate.sessionId == sessionId) {
        handle = candidate;
        break;
      }
    }
    if (handle == null ||
        (sftp && handle.state != AgentSessionState.connected)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final t = context.tokens;
    final badge = SerlinkTooltip(
      message: l10n.agentPaneBadgeTooltip(handle.clientName),
      child: Container(
        padding: const EdgeInsets.only(left: 8, right: 2),
        decoration: BoxDecoration(
          color: t.surfaceRaised.withValues(alpha: 0.92),
          borderRadius: SerlinkRadii.control,
          border: Border.all(color: t.accentPrimary.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.smart_toy_outlined, size: 12, color: t.accentPrimary),
            const SizedBox(width: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: Text(
                sftp
                    ? '${l10n.hostAuthAgentSegment} (${handle.clientName})'
                    : l10n.hostAuthAgentSegment,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: t.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SerlinkIconButton(
              key: ValueKey(
                sftp ? 'sftp-agent-badge-release' : 'agent-pane-badge-close',
              ),
              tooltip: sftp
                  ? l10n.agentSftpReleaseTooltip
                  : l10n.agentPaneBadgeCloseTooltip,
              constraints: const BoxConstraints.tightFor(width: 20, height: 20),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              iconSize: 12,
              color: t.textSecondary,
              onPressed: () => unawaited(_closeAgentSession(ref)),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
    return sftp
        ? Padding(
            key: const ValueKey('sftp-agent-badge'),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Align(alignment: Alignment.centerRight, child: badge),
          )
        : Positioned(
            key: const ValueKey('agent-pane-badge'),
            top: 6,
            right: 6,
            child: badge,
          );
  }
}

class _TerminalPaneDropScrim extends StatelessWidget {
  const _TerminalPaneDropScrim({required this.placement});

  final _TerminalPaneDropPlacement? placement;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final preview = placement;
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.accentPrimary.withValues(alpha: 0.06),
            border: Border.all(color: t.accentPrimary.withValues(alpha: 0.72)),
          ),
          child: preview == null
              ? const SizedBox.expand()
              : _TerminalPaneDropPlacementPreview(placement: preview),
        ),
      ),
    );
  }
}

class _TerminalPaneDropPlacementPreview extends StatelessWidget {
  const _TerminalPaneDropPlacementPreview({required this.placement});

  final _TerminalPaneDropPlacement placement;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final alignment = switch (placement) {
      _TerminalPaneDropPlacement.left => Alignment.centerLeft,
      _TerminalPaneDropPlacement.right => Alignment.centerRight,
      _TerminalPaneDropPlacement.top => Alignment.topCenter,
      _TerminalPaneDropPlacement.bottom => Alignment.bottomCenter,
    };
    final widthFactor = switch (placement) {
      _TerminalPaneDropPlacement.left ||
      _TerminalPaneDropPlacement.right => 0.45,
      _ => 1.0,
    };
    final heightFactor = switch (placement) {
      _TerminalPaneDropPlacement.top ||
      _TerminalPaneDropPlacement.bottom => 0.45,
      _ => 1.0,
    };
    return Align(
      key: ValueKey('terminal-pane-drop-preview-${placement.name}'),
      alignment: alignment,
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        heightFactor: heightFactor,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: t.accentPrimary.withValues(alpha: 0.16),
            border: Border.all(color: t.accentPrimary.withValues(alpha: 0.86)),
          ),
        ),
      ),
    );
  }
}

class _SplitTerminalViewport extends StatelessWidget {
  const _SplitTerminalViewport({
    required this.tabId,
    required this.panes,
    required this.terminals,
    required this.controllers,
    required this.focusNodes,
    required this.terminalViewKeys,
    required this.globalSettings,
    required this.layout,
    required this.activePane,
    required this.local,
    required this.onActivatePane,
    required this.onClosePane,
    required this.onReconnectPane,
    required this.onSwapPanes,
    required this.onDropTabPane,
    required this.onResizeSplit,
    this.onKeyEvent,
    this.onInsertText,
    required this.onPaste,
  });

  final WorkspaceTabId tabId;
  final List<TerminalPaneState> panes;
  final List<Terminal> terminals;
  final List<TerminalController> controllers;
  final List<FocusNode> focusNodes;
  final List<GlobalKey<TerminalViewState>> terminalViewKeys;
  final TerminalDisplaySettings globalSettings;
  final TerminalPaneLayout layout;
  final int activePane;
  final bool local;
  final ValueChanged<int> onActivatePane;
  final ValueChanged<int> onClosePane;
  final ValueChanged<int> onReconnectPane;
  final void Function(int fromPaneIndex, int toPaneIndex) onSwapPanes;
  final void Function(
    WorkspaceTabId sourceTabId,
    int targetPaneIndex,
    _TerminalPaneDropPlacement placement,
  )
  onDropTabPane;
  final void Function(List<int> splitPath, double ratio) onResizeSplit;
  final FocusOnKeyEventCallback? onKeyEvent;
  final TerminalInsertTextInterceptor? onInsertText;
  final Future<void> Function(int paneIndex) onPaste;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(_terminalPaneGap),
      child: _buildLayout(context, layout, const []),
    );
  }

  Widget _buildLayout(
    BuildContext context,
    TerminalPaneLayout layout,
    List<int> path,
  ) {
    return switch (layout) {
      TerminalPaneLeaf(:final paneIndex) => _buildPane(context, paneIndex),
      TerminalPaneSplit(
        :final axis,
        :final first,
        :final second,
        :final ratio,
      ) =>
        _ResizableTerminalSplit(
          axis: axis,
          ratio: ratio,
          minFirstExtent: _minExtentForLayout(first, axis),
          minSecondExtent: _minExtentForLayout(second, axis),
          onRatioChanged: (nextRatio) => onResizeSplit(path, nextRatio),
          first: _buildLayout(context, first, [...path, 0]),
          second: _buildLayout(context, second, [...path, 1]),
        ),
    };
  }

  double _minExtentForLayout(TerminalPaneLayout layout, Axis axis) {
    return switch (layout) {
      TerminalPaneLeaf() =>
        axis == Axis.horizontal
            ? _terminalMinPaneWidth
            : _terminalMinPaneHeight,
      TerminalPaneSplit(axis: final splitAxis, :final first, :final second) =>
        splitAxis == axis
            ? _minExtentForLayout(first, axis) +
                  _terminalDividerHitSize +
                  _minExtentForLayout(second, axis)
            : math.max(
                _minExtentForLayout(first, axis),
                _minExtentForLayout(second, axis),
              ),
    };
  }

  Widget _buildPane(BuildContext context, int paneIndex) {
    final index = paneIndex.clamp(0, panes.length - 1);
    final pane = panes[index];
    final paneLocal = pane.endpoint?.isLocal ?? local;
    return _TerminalViewportPane(
      tabId: tabId,
      terminal: terminals[index],
      controller: controllers[index],
      focusNode: focusNodes[index],
      terminalViewKey: terminalViewKeys[index],
      settings: pane.displaySettings ?? globalSettings,
      active: activePane == index || focusNodes[index].hasFocus,
      paneIndex: index,
      label: context.l10n.terminalPaneSessionLabel(index + 1),
      lifecycle: pane.lifecycle,
      local: paneLocal,
      pane: pane,
      canClose: panes.length > 1,
      onKeyEvent: onKeyEvent,
      onInsertText: onInsertText,
      onPaste: () => onPaste(index),
      onTap: () => onActivatePane(index),
      onClose: () => onClosePane(index),
      onReconnect: () => onReconnectPane(index),
      onSwapPanes: (fromPaneIndex) => onSwapPanes(fromPaneIndex, index),
      onDropTabPane: (sourceTabId, placement) =>
          onDropTabPane(sourceTabId, index, placement),
    );
  }
}

class _ResizableTerminalSplit extends StatelessWidget {
  const _ResizableTerminalSplit({
    required this.axis,
    required this.ratio,
    required this.minFirstExtent,
    required this.minSecondExtent,
    required this.first,
    required this.second,
    required this.onRatioChanged,
  });

  final Axis axis;
  final double ratio;
  final double minFirstExtent;
  final double minSecondExtent;
  final Widget first;
  final Widget second;
  final ValueChanged<double> onRatioChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final totalExtent = axis == Axis.horizontal
            ? constraints.maxWidth
            : constraints.maxHeight;
        final dividerExtent = _terminalDividerHitSize;
        final availableExtent = math.max(0, totalExtent - dividerExtent);
        final minRatio = availableExtent <= 0
            ? 0.1
            : (minFirstExtent / availableExtent).clamp(0.1, 0.9).toDouble();
        final maxRatio = availableExtent <= 0
            ? 0.9
            : (1 - minSecondExtent / availableExtent)
                  .clamp(minRatio, 0.9)
                  .toDouble();
        final effectiveRatio = ratio.clamp(minRatio, maxRatio).toDouble();
        final firstExtent = (availableExtent * effectiveRatio).toDouble();
        final secondExtent = math
            .max(0, availableExtent - firstExtent)
            .toDouble();
        final divider = _TerminalSplitDivider(
          axis: axis,
          onDragDelta: (delta) {
            if (availableExtent <= 0) {
              return;
            }
            final logicalDelta = axis == Axis.horizontal ? delta.dx : delta.dy;
            final nextRatio = (firstExtent + logicalDelta) / availableExtent;
            onRatioChanged(nextRatio.clamp(minRatio, maxRatio).toDouble());
          },
        );
        if (axis == Axis.horizontal) {
          return Row(
            children: [
              SizedBox(width: firstExtent, child: first),
              divider,
              SizedBox(width: secondExtent, child: second),
            ],
          );
        }
        return Column(
          children: [
            SizedBox(height: firstExtent, child: first),
            divider,
            SizedBox(height: secondExtent, child: second),
          ],
        );
      },
    );
  }
}

class _TerminalSplitDivider extends StatefulWidget {
  const _TerminalSplitDivider({required this.axis, required this.onDragDelta});

  final Axis axis;
  final ValueChanged<Offset> onDragDelta;

  @override
  State<_TerminalSplitDivider> createState() => _TerminalSplitDividerState();
}

class _TerminalSplitDividerState extends State<_TerminalSplitDivider> {
  Timer? _revealTimer;
  bool _hovered = false;
  bool _revealed = false;
  bool _dragging = false;

  bool get _visible => _revealed || _dragging;

  @override
  void dispose() {
    _revealTimer?.cancel();
    super.dispose();
  }

  void _scheduleReveal() {
    _hovered = true;
    _revealTimer?.cancel();
    _revealTimer = Timer(_terminalDividerRevealDelay, () {
      if (mounted) {
        setState(() => _revealed = true);
      }
    });
  }

  void _hide() {
    _hovered = false;
    _revealTimer?.cancel();
    if (_revealed || _dragging) {
      setState(() {
        _revealed = false;
        _dragging = false;
      });
    }
  }

  void _showForDrag() {
    _revealTimer?.cancel();
    if (!_revealed || !_dragging) {
      setState(() {
        _revealed = true;
        _dragging = true;
      });
    }
  }

  void _endDrag() {
    if (_dragging) {
      setState(() {
        _dragging = false;
        _revealed = _hovered;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return MouseRegion(
      cursor: widget.axis == Axis.horizontal
          ? SystemMouseCursors.resizeColumn
          : SystemMouseCursors.resizeRow,
      onEnter: (_) => _scheduleReveal(),
      onExit: (_) => _hide(),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onPanStart: (_) => _showForDrag(),
        onPanUpdate: (details) {
          _showForDrag();
          widget.onDragDelta(details.delta);
        },
        onPanEnd: (_) => _endDrag(),
        onPanCancel: _endDrag,
        child: SizedBox(
          width: widget.axis == Axis.horizontal
              ? _terminalDividerHitSize
              : null,
          height: widget.axis == Axis.vertical ? _terminalDividerHitSize : null,
          child: Center(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              opacity: _visible ? 1 : 0,
              child: Container(
                width: widget.axis == Axis.horizontal ? 1 : double.infinity,
                height: widget.axis == Axis.horizontal ? double.infinity : 1,
                color: t.accentPrimary.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TerminalViewportPane extends StatefulWidget {
  const _TerminalViewportPane({
    required this.tabId,
    required this.terminal,
    required this.controller,
    required this.focusNode,
    required this.terminalViewKey,
    required this.settings,
    required this.active,
    required this.paneIndex,
    required this.label,
    required this.lifecycle,
    required this.local,
    required this.pane,
    required this.canClose,
    this.onKeyEvent,
    this.onInsertText,
    this.onPaste,
    required this.onTap,
    required this.onClose,
    required this.onReconnect,
    required this.onSwapPanes,
    required this.onDropTabPane,
  });

  final Terminal terminal;
  final TerminalController controller;
  final FocusNode focusNode;
  final GlobalKey<TerminalViewState> terminalViewKey;
  final TerminalDisplaySettings settings;
  final bool active;
  final int paneIndex;
  final String label;
  final SessionLifecycleState lifecycle;
  final bool local;
  final TerminalPaneState pane;
  final bool canClose;
  final FocusOnKeyEventCallback? onKeyEvent;
  final TerminalInsertTextInterceptor? onInsertText;
  final Future<void> Function()? onPaste;
  final VoidCallback onTap;
  final VoidCallback onClose;
  final VoidCallback onReconnect;
  final ValueChanged<int> onSwapPanes;
  final void Function(WorkspaceTabId sourceTabId, _TerminalPaneDropPlacement)
  onDropTabPane;
  final WorkspaceTabId tabId;

  @override
  State<_TerminalViewportPane> createState() => _TerminalViewportPaneState();
}

class _TerminalViewportPaneState extends State<_TerminalViewportPane> {
  _TerminalPaneDropPlacement? _dropPlacement;

  bool _acceptsPaneDrop(Object? data) {
    if (data is _TerminalPaneDragData) {
      return data.paneIndex != widget.paneIndex;
    }
    if (data is _TerminalTabDragData) {
      return data.tabId != widget.tabId;
    }
    return false;
  }

  void _updateDropPlacement(Object? data, Offset globalOffset) {
    final next = data is _TerminalTabDragData
        ? _terminalPaneDropPlacementForOffset(context, globalOffset)
        : null;
    if (_dropPlacement != next) {
      setState(() => _dropPlacement = next);
    }
  }

  void _clearDropPlacement() {
    if (_dropPlacement != null) {
      setState(() => _dropPlacement = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final status = _terminalPaneStatusLabel(
      context.l10n,
      widget.lifecycle,
      widget.local,
    );
    return DragTarget<Object>(
      onWillAcceptWithDetails: (details) {
        final accepted = _acceptsPaneDrop(details.data);
        if (accepted) {
          _updateDropPlacement(details.data, details.offset);
        }
        return accepted;
      },
      onMove: (details) => _updateDropPlacement(details.data, details.offset),
      onLeave: (_) => _clearDropPlacement(),
      onAcceptWithDetails: (details) {
        final data = details.data;
        final placement =
            _dropPlacement ??
            _terminalPaneDropPlacementForOffset(context, details.offset);
        _clearDropPlacement();
        if (data is _TerminalPaneDragData &&
            data.paneIndex != widget.paneIndex) {
          widget.onSwapPanes(data.paneIndex);
        } else if (data is _TerminalTabDragData) {
          widget.onDropTabPane(data.tabId, placement);
        }
      },
      builder: (context, candidates, _) {
        final dropActive = candidates.isNotEmpty;
        final paneBorderColor = dropActive
            ? t.accentPrimary.withValues(alpha: 0.72)
            : widget.active
            ? t.accentPrimary.withValues(alpha: 0.5)
            : Colors.transparent;
        return Material(
          color: t.surfaceSunken,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: SerlinkRadii.dialog,
            side: BorderSide(color: paneBorderColor),
          ),
          child: SerlinkPressable(
            onTap: widget.onTap,
            borderRadius: SerlinkRadii.dialog,
            hoverColor: widget.active
                ? Colors.transparent
                : t.accentPrimary.withValues(alpha: 0.06),
            pressedColor: widget.active
                ? Colors.transparent
                : t.accentPrimary.withValues(alpha: 0.1),
            child: Column(
              children: [
                Draggable<_TerminalPaneDragData>(
                  data: _TerminalPaneDragData(paneIndex: widget.paneIndex),
                  feedback: _TerminalDragFeedback(label: widget.label),
                  allowedButtonsFilter: _primaryPointerButton,
                  childWhenDragging: Opacity(
                    opacity: 0.5,
                    child: _TerminalPaneHeader(
                      label: widget.label,
                      status: status,
                      active: widget.active,
                      canClose: widget.canClose,
                      onClose: widget.onClose,
                    ),
                  ),
                  child: _TerminalPaneHeader(
                    label: widget.label,
                    status: status,
                    active: widget.active,
                    canClose: widget.canClose,
                    onClose: widget.onClose,
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      _WorkspaceTerminalView(
                        terminal: widget.terminal,
                        terminalViewKey: widget.terminalViewKey,
                        controller: widget.controller,
                        focusNode: widget.focusNode,
                        autofocus: widget.active,
                        settings: widget.settings,
                        onKeyEvent: widget.onKeyEvent,
                        onInsertText: widget.onInsertText,
                        onPaste: widget.onPaste,
                      ),
                      if (_terminalPaneNeedsOverlay(widget.lifecycle))
                        _TerminalPaneRecoveryOverlay(
                          pane: widget.pane,
                          local: widget.local,
                          onReconnect: widget.onReconnect,
                          onClose: widget.canClose ? widget.onClose : null,
                        ),
                      _AgentPaneBadge(sessionId: widget.pane.sessionId),
                      if (dropActive)
                        _TerminalPaneDropScrim(placement: _dropPlacement),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TerminalPaneHeader extends StatelessWidget {
  const _TerminalPaneHeader({
    required this.label,
    required this.status,
    required this.active,
    required this.canClose,
    required this.onClose,
  });

  final String label;
  final String? status;
  final bool active;
  final bool canClose;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 32,
      width: double.infinity,
      padding: const EdgeInsets.only(left: 10, right: 8),
      decoration: BoxDecoration(
        color: active ? t.accentPrimary.withValues(alpha: 0.16) : t.surfaceBase,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              status == null ? label : '$label ($status)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: active ? t.textPrimary : t.textSecondary,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (canClose)
            SerlinkTooltip(
              message: context.l10n.terminalClosePaneTooltip,
              child: SerlinkIconButton(
                constraints: const BoxConstraints.tightFor(
                  width: 20,
                  height: 20,
                ),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                iconSize: 13,
                color: t.textSecondary,
                icon: const Icon(Icons.close),
              ),
            ),
        ],
      ),
    );
  }
}

class _TerminalDragFeedback extends StatelessWidget {
  const _TerminalDragFeedback({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          borderRadius: SerlinkRadii.control,
          border: Border.all(color: t.accentPrimary),
          boxShadow: serlinkShadow(t, elevation: 12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: t.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _TerminalPaneDragData {
  const _TerminalPaneDragData({required this.paneIndex});

  final int paneIndex;
}

class _TerminalTabDragData {
  const _TerminalTabDragData({required this.tabId});

  final WorkspaceTabId tabId;
}

enum _TerminalPaneDropPlacement { left, right, top, bottom }

bool _primaryPointerButton(int buttons) {
  return buttons == kPrimaryButton;
}

class _TerminalPaneRecoveryOverlay extends StatelessWidget {
  const _TerminalPaneRecoveryOverlay({
    required this.pane,
    required this.local,
    required this.onReconnect,
    required this.onClose,
  });

  final TerminalPaneState pane;
  final bool local;
  final VoidCallback onReconnect;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final message =
        (pane.failure == null
            ? null
            : localizedSessionFailureMessage(l10n, pane.failure!)) ??
        (local ? l10n.localShellInactive : l10n.connectionInactive);
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surfaceSunken.withValues(alpha: 0.88),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SerlinkScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.link_off, size: 24, color: t.statusDanger),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: t.textPrimary, height: 1.25),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      SerlinkFilledButton(
                        onPressed: onReconnect,
                        size: SerlinkButtonSize.sm,
                        child: Text(
                          local ? l10n.restartAction : l10n.reconnectAction,
                        ),
                      ),
                      if (onClose != null)
                        SerlinkTextButton(
                          onPressed: onClose,
                          size: SerlinkButtonSize.sm,
                          child: Text(l10n.closeAction),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

bool _terminalPaneNeedsOverlay(SessionLifecycleState lifecycle) {
  return lifecycle == SessionLifecycleState.disconnected ||
      lifecycle == SessionLifecycleState.failed;
}

String? _terminalPaneStatusLabel(
  AppLocalizations l10n,
  SessionLifecycleState lifecycle,
  bool local,
) {
  return switch (lifecycle) {
    SessionLifecycleState.connected => null,
    _ => _terminalPaneLifecycleLabel(l10n, lifecycle, local: local),
  };
}

String _terminalPaneLifecycleLabel(
  AppLocalizations l10n,
  SessionLifecycleState lifecycle, {
  required bool local,
}) {
  if (local) {
    return switch (lifecycle) {
      SessionLifecycleState.connected => l10n.terminalLifecycleRunning,
      SessionLifecycleState.connecting ||
      SessionLifecycleState.reconnecting ||
      SessionLifecycleState.resolvingProfile => l10n.terminalLifecycleStarting,
      SessionLifecycleState.disconnected => l10n.terminalLifecycleExited,
      SessionLifecycleState.failed => l10n.terminalLifecycleFailed,
      SessionLifecycleState.disconnecting => l10n.terminalLifecycleStopping,
      SessionLifecycleState.verifyingHostKey ||
      SessionLifecycleState.authenticating ||
      SessionLifecycleState.idle => l10n.terminalLifecycleStarting,
    };
  }
  return switch (lifecycle) {
    SessionLifecycleState.connected => l10n.terminalLifecycleConnected,
    SessionLifecycleState.connecting => l10n.terminalLifecycleConnecting,
    SessionLifecycleState.reconnecting => l10n.terminalLifecycleReconnecting,
    SessionLifecycleState.disconnected => l10n.terminalLifecycleDisconnected,
    SessionLifecycleState.failed => l10n.terminalLifecycleFailed,
    SessionLifecycleState.resolvingProfile => l10n.terminalLifecyclePreparing,
    SessionLifecycleState.verifyingHostKey => l10n.terminalLifecycleVerifying,
    SessionLifecycleState.authenticating =>
      l10n.terminalLifecycleAuthenticating,
    SessionLifecycleState.disconnecting => l10n.terminalLifecycleDisconnecting,
    SessionLifecycleState.idle => l10n.terminalLifecycleIdle,
  };
}
