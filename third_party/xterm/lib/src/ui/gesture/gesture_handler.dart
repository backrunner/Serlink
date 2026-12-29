import 'dart:math' show max, min;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart'
    show AdaptiveTextSelectionToolbar, materialTextSelectionControls;
import 'package:xterm/src/core/buffer/buffer.dart';
import 'package:xterm/src/core/buffer/cell_offset.dart';
import 'package:xterm/src/core/mouse/button.dart';
import 'package:xterm/src/core/mouse/button_state.dart';
import 'package:xterm/src/terminal.dart';
import 'package:xterm/src/terminal_view.dart';
import 'package:xterm/src/ui/controller.dart';
import 'package:xterm/src/ui/gesture/gesture_detector.dart';
import 'package:xterm/src/ui/pointer_input.dart';
import 'package:xterm/src/ui/render.dart';

part 'touch_selection_controls.dart';

class TerminalGestureHandler extends StatefulWidget {
  const TerminalGestureHandler({
    super.key,
    required this.terminalView,
    required this.terminalController,
    required this.scrollController,
    this.child,
    this.onTapUp,
    this.onSingleTapUp,
    this.onTapDown,
    this.onSecondaryTapDown,
    this.onSecondaryTapUp,
    this.onTertiaryTapDown,
    this.onTertiaryTapUp,
    this.readOnly = false,
  });

  final TerminalViewState terminalView;

  final TerminalController terminalController;

  final ScrollController scrollController;

  final Widget? child;

  final GestureTapUpCallback? onTapUp;

  final GestureTapUpCallback? onSingleTapUp;

  final GestureTapDownCallback? onTapDown;

  final GestureTapDownCallback? onSecondaryTapDown;

  final GestureTapUpCallback? onSecondaryTapUp;

  final GestureTapDownCallback? onTertiaryTapDown;

  final GestureTapUpCallback? onTertiaryTapUp;

  final bool readOnly;

  @override
  State<TerminalGestureHandler> createState() => _TerminalGestureHandlerState();
}

class _TerminalGestureHandlerState extends State<TerminalGestureHandler> {
  TerminalViewState get terminalView => widget.terminalView;

  RenderTerminal get renderTerminal => terminalView.renderTerminal;

  DragStartDetails? _lastDragStartDetails;

  LongPressStartDetails? _lastLongPressStartDetails;

  Terminal? _secondaryPasteTarget;
  ({Buffer buffer, CellOffset cursor, CellOffset? pasteAnchor})? _touchMenu;

  bool get _usesTouchToolbar =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.fuchsia;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The overlay can still receive hits when the workspace is offstage.
    if (!TickerMode.valuesOf(context).enabled) _touchMenu = null;
  }

  @override
  void didUpdateWidget(TerminalGestureHandler oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.terminalController != oldWidget.terminalController ||
        (_touchMenu?.pasteAnchor != null && widget.readOnly)) {
      _touchMenu = null;
    }
  }

  void _showTouchSelection({CellOffset? pasteAnchor}) {
    if (!_usesTouchToolbar || !TickerMode.valuesOf(context).enabled) return;
    if (pasteAnchor == null &&
        widget.terminalController.selection?.isCollapsed != false) {
      return;
    }
    final buffer = terminalView.widget.terminal.buffer;
    setState(() {
      _touchMenu = (
        buffer: buffer,
        cursor: CellOffset(buffer.cursorX, buffer.absoluteCursorY),
        pasteAnchor: pasteAnchor,
      );
    });
  }

  void _hideTouchSelection() {
    if (_touchMenu != null) {
      setState(() => _touchMenu = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detector = TerminalGestureDetector(
      deferTouchTaps:
          _usesTouchToolbar && terminalView.widget.deferKeyboardActivation,
      onTapUp: widget.onTapUp,
      onSingleTapUp: onSingleTapUp,
      onTapDown: onTapDown,
      onSecondaryTapDown: onSecondaryTapDown,
      onSecondaryTapUp: onSecondaryTapUp,
      onTertiaryTapDown: onTertiaryTapDown,
      onTertiaryTapUp: onTertiaryTapUp,
      onLongPressStart: onLongPressStart,
      onLongPressMoveUpdate: onLongPressMoveUpdate,
      onLongPressUp: _showTouchSelection,
      onDragStart: onDragStart,
      onDragUpdate: onDragUpdate,
      onDragEnd: onDragEnd,
      onDoubleTapDown: onDoubleTapDown,
      child: widget.child,
    );
    if (!_usesTouchToolbar) return detector;
    final scrolling = ScrollConfiguration.of(context);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        // Otherwise the inner Scrollables can win a vertical pencil drag
        // and report wheel events to Vim before selection starts.
        ScrollConfiguration(
          behavior: scrolling.copyWith(
            dragDevices: {...scrolling.dragDevices}..removeAll(const {
                PointerDeviceKind.stylus,
                PointerDeviceKind.invertedStylus,
              }),
          ),
          child: detector,
        ),
        if (_touchMenu case final menu?
            when menu.buffer == terminalView.widget.terminal.buffer)
          Positioned.fill(
            child: _TerminalTouchSelectionControls(
              key: ObjectKey(menu.buffer),
              terminal: terminalView.widget.terminal,
              scrollController: widget.scrollController,
              buffer: menu.buffer,
              view: terminalView,
              controller: widget.terminalController,
              pasteCursor: menu.cursor,
              pasteAnchor: menu.pasteAnchor,
              onDismiss: _hideTouchSelection,
            ),
          ),
      ],
    );
  }

  bool get _shouldSendTapEvent =>
      !widget.readOnly &&
      widget.terminalController.shouldSendPointerInput(PointerInput.tap);

  bool _tapDown(
    GestureTapDownCallback? callback,
    TapDownDetails details,
    TerminalMouseButton button, {
    bool forceCallback = false,
  }) {
    // Check if the terminal should and can handle the tap down event.
    var handled = false;
    if (_shouldSendTapEvent) {
      handled = renderTerminal.mouseEvent(
        button,
        TerminalMouseButtonState.down,
        details.localPosition,
      );
    }
    // If the event was not handled by the terminal, use the supplied callback.
    if (!handled || forceCallback) {
      callback?.call(details);
    }
    return handled;
  }

  bool _tapUp(
    GestureTapUpCallback? callback,
    TapUpDetails details,
    TerminalMouseButton button, {
    bool forceCallback = false,
  }) {
    // Check if the terminal should and can handle the tap up event.
    var handled = false;
    if (_shouldSendTapEvent) {
      handled = renderTerminal.mouseEvent(
        button,
        TerminalMouseButtonState.up,
        details.localPosition,
      );
    }
    // If the event was not handled by the terminal, use the supplied callback.
    if (!handled || forceCallback) {
      callback?.call(details);
    }
    return handled;
  }

  void onTapDown(TapDownDetails details) {
    _hideTouchSelection();
    // onTapDown is special, as it will always call the supplied callback.
    // The TerminalView depends on it to bring the terminal into focus.
    _tapDown(
      widget.onTapDown,
      details,
      TerminalMouseButton.left,
      forceCallback: true,
    );
  }

  void onSingleTapUp(TapUpDetails details) {
    // A completed primary tap must always reach the view so deferred keyboard
    // activation is independent of terminal mouse reporting mode.
    _tapUp(
      widget.onSingleTapUp,
      details,
      TerminalMouseButton.left,
      forceCallback: true,
    );
  }

  bool get _canHandleRightClick =>
      !_usesTouchToolbar &&
      !widget.readOnly &&
      widget.onSecondaryTapDown == null &&
      widget.onSecondaryTapUp == null;

  void onSecondaryTapDown(TapDownDetails details) {
    // X10 reports only the press. An unhandled release alone doesn't mean
    // the right click belongs to the local terminal.
    final handled = _tapDown(
      widget.onSecondaryTapDown,
      details,
      TerminalMouseButton.right,
    );
    _secondaryPasteTarget =
        !handled && _canHandleRightClick ? terminalView.widget.terminal : null;
  }

  void onSecondaryTapUp(TapUpDetails details) async {
    final target = _secondaryPasteTarget;
    _secondaryPasteTarget = null;
    final handled = _tapUp(
      widget.onSecondaryTapUp,
      details,
      TerminalMouseButton.right,
    );
    if (handled ||
        !_canHandleRightClick ||
        target != terminalView.widget.terminal) {
      return;
    }
    final chooseAction = terminalView.widget.onLocalSecondaryTap;
    Intent action = const PasteTextIntent(SelectionChangedCause.tap);
    if (chooseAction != null) {
      final controller = widget.terminalController;
      final selected = await chooseAction(
        details,
        renderTerminal.getCellOffset(details.localPosition),
      );
      // A menu can outlive the pane or its connection.
      if (selected == null ||
          !mounted ||
          !_canHandleRightClick ||
          target != terminalView.widget.terminal ||
          controller != widget.terminalController) {
        return;
      }
      action = selected;
    }
    terminalView.requestKeyboard();
    Actions.invoke(context, action);
  }

  void onTertiaryTapDown(TapDownDetails details) {
    _tapDown(widget.onTertiaryTapDown, details, TerminalMouseButton.middle);
  }

  void onTertiaryTapUp(TapUpDetails details) {
    _tapUp(widget.onTertiaryTapUp, details, TerminalMouseButton.middle);
  }

  void onDoubleTapDown(TapDownDetails details) {
    if (_usesTouchToolbar) {
      _hideTouchSelection();
      widget.terminalController.clearSelection();
    }
    renderTerminal.selectWord(details.localPosition);
    _showTouchSelection();
  }

  void onLongPressStart(LongPressStartDetails details) {
    _lastLongPressStartDetails = details;
    _hideTouchSelection();
    if (!_usesTouchToolbar) {
      renderTerminal.selectWord(details.localPosition);
      return;
    }
    widget.terminalController.clearSelection();
    final cell = renderTerminal.getCellOffset(details.localPosition);
    renderTerminal.selectWord(details.localPosition);
    // Blank rows and empty prompt cursors remain usable for direct Paste.
    if (!widget.readOnly && widget.terminalController.selection == null) {
      _showTouchSelection(pasteAnchor: cell);
    }
  }

  void onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_touchMenu?.pasteAnchor != null) {
      if (details.offsetFromOrigin.distance <= kTouchSlop) return;
      _hideTouchSelection();
    }
    renderTerminal.selectWord(
      _lastLongPressStartDetails!.localPosition,
      details.localPosition,
    );
  }

  void onDragStart(DragStartDetails details) {
    _lastDragStartDetails = details;
    _hideTouchSelection();

    renderTerminal.selectCharacters(details.localPosition);
  }

  void onDragUpdate(DragUpdateDetails details) {
    renderTerminal.selectCharacters(
      _lastDragStartDetails!.localPosition,
      details.localPosition,
    );
  }

  void onDragEnd(DragEndDetails details) {
    if (_usesTouchToolbar) {
      _showTouchSelection();
    }
  }
}
