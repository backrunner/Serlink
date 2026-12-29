part of 'gesture_handler.dart';

class _TerminalTouchSelectionControls extends StatefulWidget {
  const _TerminalTouchSelectionControls({
    super.key,
    required this.buffer,
    required this.terminal,
    required this.scrollController,
    required this.view,
    required this.controller,
    required this.pasteCursor,
    required this.pasteAnchor,
    required this.onDismiss,
  });

  final Buffer buffer;
  final Terminal terminal;
  final ScrollController scrollController;
  final TerminalViewState view;
  final TerminalController controller;
  final CellOffset pasteCursor;
  final CellOffset? pasteAnchor;
  final VoidCallback onDismiss;

  @override
  State<_TerminalTouchSelectionControls> createState() =>
      _TerminalTouchSelectionControlsState();
}

class _TerminalTouchSelectionControlsState
    extends State<_TerminalTouchSelectionControls> {
  static const double _toolbarClearance = 66.0;
  static const double _toolbarEstimatedHeight = 50.0;

  final _portalController = OverlayPortalController();
  Offset? _dragOffset;
  bool _draggingStart = false;

  @override
  void initState() {
    super.initState();
    widget.terminal.addListener(_onOutput);
    widget.controller.addListener(_onSelectionChange);
    _portalController.show();
  }

  @override
  void dispose() {
    widget.terminal.removeListener(_onOutput);
    widget.controller.removeListener(_onSelectionChange);
    super.dispose();
  }

  void _onSelectionChange() {
    final selectionMenu = widget.pasteAnchor == null;
    final hasSelection = widget.controller.selection != null;
    if (selectionMenu != hasSelection) {
      widget.onDismiss();
    }
  }

  void _onOutput() {
    if (widget.terminal.buffer != widget.buffer ||
        (widget.pasteAnchor != null
            ? !_canPaste
            : widget.controller.selection == null)) {
      widget.onDismiss();
    } else {
      setState(() {});
    }
  }

  bool get _canPaste =>
      !widget.view.widget.readOnly &&
      widget.terminal.buffer == widget.buffer &&
      widget.pasteCursor ==
          CellOffset(widget.buffer.cursorX, widget.buffer.absoluteCursorY);

  ContextMenuButtonItem _pasteButton() {
    return ContextMenuButtonItem(
      type: ContextMenuButtonType.paste,
      onPressed: () {
        if (_canPaste) {
          Actions.invoke(
            context,
            const PasteTextIntent(SelectionChangedCause.toolbar),
          );
        }
        widget.onDismiss();
      },
    );
  }

  TextSelectionToolbarAnchors _resolveToolbarAnchors({
    required Offset topOverlay,
    required Offset bottomOverlay,
    required EdgeInsets padding,
    required EdgeInsets viewInsets,
    required Size overlaySize,
  }) {
    final minTopAnchor = padding.top + _toolbarClearance;
    final bottomObstruction = max(padding.bottom, viewInsets.bottom);
    final maxBottomAnchor =
        overlaySize.height - bottomObstruction - _toolbarClearance;
    if (topOverlay.dy >= minTopAnchor || bottomOverlay.dy <= maxBottomAnchor) {
      return TextSelectionToolbarAnchors(
        primaryAnchor: topOverlay,
        secondaryAnchor: bottomOverlay,
      );
    }
    final minPinnedY = min(minTopAnchor, overlaySize.height);
    final maxPinnedY = max(
      minPinnedY,
      (maxBottomAnchor + _toolbarEstimatedHeight).clamp(
        0.0,
        overlaySize.height,
      ),
    );
    final pinnedY =
        ((topOverlay.dy + bottomOverlay.dy) / 2).clamp(minPinnedY, maxPinnedY);
    return TextSelectionToolbarAnchors(
      primaryAnchor: Offset(topOverlay.dx, pinnedY),
      secondaryAnchor: Offset(bottomOverlay.dx, pinnedY),
    );
  }

  Widget _buildControls({
    required BuildContext overlayContext,
    required Size viewportSize,
    required Matrix4 toOverlayTransform,
    required Size overlaySize,
    required EdgeInsets overlayPadding,
    required EdgeInsets overlayViewInsets,
  }) {
    final render = widget.view.renderTerminal;
    if (!render.attached || !render.hasSize) {
      return const SizedBox.shrink();
    }
    final lineHeight = render.lineHeight;
    final width = viewportSize.width;
    final height = viewportSize.height;
    if (width <= 0 || height <= 0 || lineHeight <= 0) {
      return const SizedBox.shrink();
    }
    Offset toOverlay(Offset local) =>
        MatrixUtils.transformPoint(toOverlayTransform, local);

    if (widget.pasteAnchor case final cell?) {
      final position = render.getOffset(cell);
      if (!_canPaste ||
          position.dy + lineHeight <= 0 ||
          position.dy >= height) {
        return const SizedBox.shrink();
      }
      final anchorX = (position.dx + render.cellSize.width / 2).clamp(
        0.0,
        width,
      );
      final topOverlay = toOverlay(
        Offset(anchorX, position.dy.clamp(0.0, height)),
      );
      final bottomOverlay = toOverlay(
        Offset(anchorX, (position.dy + lineHeight).clamp(0.0, height)),
      );
      return AdaptiveTextSelectionToolbar.buttonItems(
        anchors: _resolveToolbarAnchors(
          topOverlay: topOverlay,
          bottomOverlay: bottomOverlay,
          padding: overlayPadding,
          viewInsets: overlayViewInsets,
          overlaySize: overlaySize,
        ),
        buttonItems: [_pasteButton()],
      );
    }

    final range = widget.controller.selection?.normalized;
    if (widget.terminal.buffer != widget.buffer ||
        range == null ||
        range.isCollapsed) {
      return const SizedBox.shrink();
    }
    final start = render.getOffset(range.begin);
    final end = render.getOffset(range.end);
    if (end.dy + lineHeight <= 0 || start.dy >= height) {
      return const SizedBox.shrink();
    }
    final localMidX =
        (range.begin.y == range.end.y ? (start.dx + end.dx) / 2 : width / 2)
            .clamp(0.0, width);
    final topOverlay = toOverlay(
      Offset(localMidX, start.dy.clamp(0.0, height)),
    );
    final bottomOverlay = toOverlay(
      Offset(localMidX, (end.dy + lineHeight).clamp(0.0, height)),
    );
    final showStartHandle = start.dy + lineHeight >= 0 &&
        start.dy <= height &&
        start.dx >= 0 &&
        start.dx <= width;
    final showEndHandle = end.dy + lineHeight >= 0 &&
        end.dy <= height &&
        end.dx >= 0 &&
        end.dx <= width;

    return Stack(
      children: [
        if (showStartHandle)
          _handle(
            overlayContext,
            localCell: start,
            overlayCell: toOverlay(start),
            startHandle: true,
          ),
        if (showEndHandle)
          _handle(
            overlayContext,
            localCell: end,
            overlayCell: toOverlay(end),
            startHandle: false,
          ),
        if (_dragOffset == null)
          AdaptiveTextSelectionToolbar.buttonItems(
            anchors: _resolveToolbarAnchors(
              topOverlay: topOverlay,
              bottomOverlay: bottomOverlay,
              padding: overlayPadding,
              viewInsets: overlayViewInsets,
              overlaySize: overlaySize,
            ),
            buttonItems: [
              ContextMenuButtonItem(
                type: ContextMenuButtonType.copy,
                onPressed: () async {
                  if (widget.terminal.buffer != widget.buffer) return;
                  await widget.controller.copySelection(
                    widget.buffer,
                    clearAfterCopy: true,
                  );
                },
              ),
              if (_canPaste) _pasteButton(),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final overlayState = Overlay.maybeOf(context);
    final mergedListenable = Listenable.merge([
      widget.controller,
      widget.scrollController,
    ]);
    if (overlayState == null) {
      return ListenableBuilder(
        listenable: mergedListenable,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final media = MediaQuery.of(context);
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return _buildControls(
              overlayContext: context,
              viewportSize: size,
              toOverlayTransform: Matrix4.identity(),
              overlaySize: size,
              overlayPadding: media.padding,
              overlayViewInsets: media.viewInsets,
            );
          },
        ),
      );
    }

    return OverlayPortal.overlayChildLayoutBuilder(
      controller: _portalController,
      overlayChildBuilder: (portalContext, info) {
        final overlayMedia = MediaQuery.maybeOf(overlayState.context) ??
            MediaQuery.of(portalContext);
        return Positioned.fill(
          child: MediaQuery(
            data: overlayMedia,
            child: ListenableBuilder(
              listenable: mergedListenable,
              builder: (innerContext, _) => _buildControls(
                overlayContext: innerContext,
                viewportSize: info.childSize,
                toOverlayTransform: info.childPaintTransform,
                overlaySize: info.overlaySize,
                overlayPadding: overlayMedia.padding,
                overlayViewInsets: overlayMedia.viewInsets,
              ),
            ),
          ),
        );
      },
      child: const SizedBox.expand(),
    );
  }

  Widget _handle(
    BuildContext context, {
    required Offset localCell,
    required Offset overlayCell,
    required bool startHandle,
  }) {
    final render = widget.view.renderTerminal;
    final lineHeight = render.lineHeight;
    final type = startHandle
        ? TextSelectionHandleType.left
        : TextSelectionHandleType.right;
    final controls = defaultTargetPlatform == TargetPlatform.iOS
        ? cupertinoTextSelectionControls
        : materialTextSelectionControls;
    final origin = overlayCell +
        Offset(0, lineHeight) -
        controls.getHandleAnchor(type, lineHeight);
    // Keep the grip easy to hit even when the selected word is short.
    const hitPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    return Positioned(
      key: ValueKey(type),
      left: origin.dx - hitPadding.left,
      top: origin.dy - hitPadding.top,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (details) {
          if (widget.controller.selection == null) return;
          final center = localCell + Offset(0, lineHeight / 2);
          setState(() {
            _draggingStart = startHandle;
            _dragOffset = center - render.globalToLocal(details.globalPosition);
          });
        },
        onPanUpdate: (details) {
          // Output and viewport changes can move or detach either anchor
          // while the finger is down. Resolve the fixed end on each move.
          final range = widget.controller.selection?.normalized;
          if (range == null ||
              widget.terminal.buffer != widget.buffer ||
              _dragOffset == null) {
            return;
          }
          final fixed = _draggingStart ? range.end : range.begin;
          final point =
              render.globalToLocal(details.globalPosition) + _dragOffset!;
          final target = render.getCellOffset(point);
          final x = (point.dx / render.cellSize.width)
              .round()
              .clamp(0, widget.terminal.viewWidth);
          final line = widget.buffer.lines[target.y];
          var boundary = CellOffset(x, target.y);
          if (line.isWideContinuation(x)) {
            final actsAsStart = boundary.isBefore(fixed);
            boundary = CellOffset(actsAsStart ? x - 1 : x + 1, target.y);
          }
          if (boundary == fixed) return;
          _draggingStart = boundary.isBefore(fixed);
          final begin = _draggingStart ? boundary : fixed;
          final end = _draggingStart ? fixed : boundary;
          widget.controller.setSelection(
            widget.buffer.createAnchorFromOffset(begin),
            widget.buffer.createAnchorFromOffset(end),
          );
        },
        onPanEnd: (_) => setState(() => _dragOffset = null),
        onPanCancel: () => setState(() => _dragOffset = null),
        child: Padding(
          padding: hitPadding,
          child: controls.buildHandle(context, type, lineHeight),
        ),
      ),
    );
  }
}
