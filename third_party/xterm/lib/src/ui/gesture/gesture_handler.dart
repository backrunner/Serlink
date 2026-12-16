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

  Buffer? _touchSelectionBuffer;
  CellOffset? _pasteCell;

  bool get _usesTouchToolbar =>
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.fuchsia;

  @override
  void didUpdateWidget(TerminalGestureHandler oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.terminalController != oldWidget.terminalController ||
        (_pasteCell != null && widget.readOnly)) {
      _touchSelectionBuffer = null;
      _pasteCell = null;
    }
  }

  void _showTouchSelection() {
    if (_usesTouchToolbar &&
        widget.terminalController.selection?.isCollapsed == false) {
      setState(() {
        _pasteCell = null;
        _touchSelectionBuffer = terminalView.widget.terminal.buffer;
      });
    }
  }

  void _hideTouchSelection() {
    if (_touchSelectionBuffer != null) {
      setState(() {
        _touchSelectionBuffer = null;
        _pasteCell = null;
      });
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
      onTertiaryTapDown: onSecondaryTapDown,
      onTertiaryTapUp: onSecondaryTapUp,
      onLongPressStart: onLongPressStart,
      onLongPressMoveUpdate: onLongPressMoveUpdate,
      onLongPressUp: _showTouchSelection,
      onDragStart: onDragStart,
      onDragUpdate: onDragUpdate,
      onDoubleTapDown: onDoubleTapDown,
      child: widget.child,
    );
    if (!_usesTouchToolbar) return detector;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        detector,
        if (_touchSelectionBuffer case final buffer?
            when buffer == terminalView.widget.terminal.buffer)
          Positioned.fill(
            child: _TerminalTouchSelectionControls(
              key: ObjectKey(buffer),
              terminal: terminalView.widget.terminal,
              scrollController: widget.scrollController,
              buffer: buffer,
              view: terminalView,
              controller: widget.terminalController,
              pasteCell: _pasteCell,
              onDismiss: _hideTouchSelection,
            ),
          ),
      ],
    );
  }

  bool get _shouldSendTapEvent =>
      !widget.readOnly &&
      widget.terminalController.shouldSendPointerInput(PointerInput.tap);

  void _tapDown(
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
  }

  void _tapUp(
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

  void onSecondaryTapDown(TapDownDetails details) {
    _tapDown(widget.onSecondaryTapDown, details, TerminalMouseButton.right);
  }

  void onSecondaryTapUp(TapUpDetails details) {
    _tapUp(widget.onSecondaryTapUp, details, TerminalMouseButton.right);
  }

  void onTertiaryTapDown(TapDownDetails details) {
    _tapDown(widget.onTertiaryTapDown, details, TerminalMouseButton.middle);
  }

  void onTertiaryTapUp(TapUpDetails details) {
    _tapUp(widget.onTertiaryTapUp, details, TerminalMouseButton.right);
  }

  void onDoubleTapDown(TapDownDetails details) {
    renderTerminal.selectWord(details.localPosition);
    if (details.kind == PointerDeviceKind.touch) _showTouchSelection();
  }

  void onLongPressStart(LongPressStartDetails details) {
    _lastLongPressStartDetails = details;
    final terminal = terminalView.widget.terminal;
    final buffer = terminal.buffer;
    final cell = renderTerminal.getCellOffset(details.localPosition);
    // The blank space after a prompt is an easier touch target than one cell.
    if (_usesTouchToolbar &&
        !widget.readOnly &&
        terminal.cursorVisibleMode &&
        cell.y == buffer.absoluteCursorY &&
        (cell.x == buffer.cursorX ||
            (cell.x > buffer.cursorX &&
                buffer.cursorX >= buffer.currentLine.getTrimmedLength()))) {
      widget.terminalController.clearSelection();
      setState(() {
        _pasteCell = CellOffset(buffer.cursorX, buffer.absoluteCursorY);
        _touchSelectionBuffer = buffer;
      });
      return;
    }
    _hideTouchSelection();
    renderTerminal.selectWord(details.localPosition);
  }

  void onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (_pasteCell != null) {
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

    details.kind == PointerDeviceKind.mouse
        ? renderTerminal.selectCharacters(details.localPosition)
        : renderTerminal.selectWord(details.localPosition);
  }

  void onDragUpdate(DragUpdateDetails details) {
    renderTerminal.selectCharacters(
      _lastDragStartDetails!.localPosition,
      details.localPosition,
    );
  }
}
