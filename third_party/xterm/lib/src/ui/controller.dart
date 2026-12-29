import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:meta/meta.dart';
import 'package:xterm/src/base/disposable.dart';
import 'package:xterm/src/core/buffer/buffer.dart';
import 'package:xterm/src/core/buffer/cell_offset.dart';
import 'package:xterm/src/core/buffer/line.dart';
import 'package:xterm/src/core/buffer/range.dart';
import 'package:xterm/src/core/buffer/range_block.dart';
import 'package:xterm/src/core/buffer/range_line.dart';
import 'package:xterm/src/ui/pointer_input.dart';
import 'package:xterm/src/ui/selection_mode.dart';

class TerminalController with ChangeNotifier {
  TerminalController({
    SelectionMode selectionMode = SelectionMode.line,
    PointerInputs pointerInputs = const PointerInputs({PointerInput.tap}),
    bool suspendPointerInput = false,
  })  : _selectionMode = selectionMode,
        _pointerInputs = pointerInputs,
        _suspendPointerInputs = suspendPointerInput;

  CellAnchor? _selectionBase;
  CellAnchor? _selectionExtent;

  SelectionMode get selectionMode => _selectionMode;
  SelectionMode _selectionMode;

  /// The set of pointer events which will be used as mouse input for the terminal.
  PointerInputs get pointerInput => _pointerInputs;
  PointerInputs _pointerInputs;

  /// True if sending pointer events to the terminal is suspended.
  bool get suspendedPointerInputs => _suspendPointerInputs;
  bool _suspendPointerInputs;

  List<TerminalHighlight> get highlights => _highlights;
  final _highlights = <TerminalHighlight>[];
  int _batchDepth = 0;
  bool _notificationPending = false;

  /// Applies related selection/highlight changes with a single notification.
  T batch<T>(T Function() action) {
    _batchDepth++;
    try {
      return action();
    } finally {
      _batchDepth--;
      if (_batchDepth == 0 && _notificationPending) {
        _notificationPending = false;
        notifyListeners();
      }
    }
  }

  @override
  void notifyListeners() {
    if (_batchDepth > 0) {
      _notificationPending = true;
      return;
    }
    super.notifyListeners();
  }

  /// Removes an owned group in one pass without shifting the list per match.
  void removeHighlights(Iterable<TerminalHighlight> highlights) {
    final removed = highlights.where((h) => h.owner == this).toSet();
    batch(() {
      _highlights.removeWhere(removed.contains);
      for (final highlight in removed) {
        highlight._registered = false;
        highlight.dispose();
      }
      if (removed.isNotEmpty) notifyListeners();
    });
  }

  @override
  void dispose() {
    _selectionBase?.dispose();
    _selectionExtent?.dispose();
    for (final highlight in _highlights) {
      highlight._registered = false;
      highlight.dispose();
    }
    _highlights.clear();
    super.dispose();
  }

  BufferRange? get selection {
    final base = _selectionBase;
    final extent = _selectionExtent;

    if (base == null || extent == null) {
      return null;
    }

    if (!base.attached || !extent.attached) {
      return null;
    }

    return _createRange(base.offset, extent.offset);
  }

  /// Set selection on the terminal from [base] to [extent]. This method takes
  /// the ownership of [base] and [extent] and will dispose them when the
  /// selection is cleared or changed.
  void setSelection(CellAnchor base, CellAnchor extent, {SelectionMode? mode}) {
    _selectionBase?.dispose();
    _selectionBase = base;

    _selectionExtent?.dispose();
    _selectionExtent = extent;

    if (mode != null) {
      _selectionMode = mode;
    }

    notifyListeners();
  }

  BufferRange _createRange(CellOffset begin, CellOffset end) {
    switch (selectionMode) {
      case SelectionMode.line:
        return BufferRangeLine(begin, end);
      case SelectionMode.block:
        return BufferRangeBlock(begin, end);
    }
  }

  /// Controls how the terminal behaves when the user selects a range of text.
  /// The default is [SelectionMode.line]. Setting this to [SelectionMode.block]
  /// enables block selection mode.
  void setSelectionMode(SelectionMode newSelectionMode) {
    // If the new mode is the same as the old mode,
    // nothing has to be changed.
    if (_selectionMode == newSelectionMode) {
      return;
    }
    // Set the new mode.
    _selectionMode = newSelectionMode;
    notifyListeners();
  }

  /// An alternate screen can keep its lines alive after a switch back to
  /// the shell. Never apply those anchors to the new screen's contents.
  @internal
  void clearInvalidSelection(Buffer buffer) {
    final base = _selectionBase;
    final extent = _selectionExtent;
    if (base == null || extent == null) return;
    bool belongsToBuffer(CellAnchor anchor) =>
        anchor.attached &&
        anchor.y >= 0 &&
        anchor.y < buffer.lines.length &&
        identical(anchor.line, buffer.lines[anchor.y]);
    if (!belongsToBuffer(base) || !belongsToBuffer(extent)) {
      clearSelection();
    }
  }

  /// Use the same cell range for the toolbar, accessory and keyboard. Only
  /// clear the original selection once the platform accepts the text.
  Future<bool> copySelection(Buffer buffer,
      {bool clearAfterCopy = false}) async {
    clearInvalidSelection(buffer);
    final range = selection;
    if (range == null || range.isCollapsed) return false;
    final text = buffer.getText(range);
    if (text.isEmpty) return false;
    final base = _selectionBase;
    try {
      await Clipboard.setData(ClipboardData(text: text));
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
    if (clearAfterCopy &&
        identical(base, _selectionBase) &&
        base?.attached == true) {
      clearSelection();
    }
    return true;
  }

  /// Clears the current selection.
  void clearSelection() {
    _selectionBase?.dispose();
    _selectionBase = null;
    _selectionExtent?.dispose();
    _selectionExtent = null;
    notifyListeners();
  }

  // Select which type of pointer events are send to the terminal.
  void setPointerInputs(PointerInputs pointerInput) {
    _pointerInputs = pointerInput;
    notifyListeners();
  }

  // Toggle sending pointer events to the terminal.
  void setSuspendPointerInput(bool suspend) {
    _suspendPointerInputs = suspend;
    notifyListeners();
  }

  // Returns true if this type of PointerInput should be send to the Terminal.
  @internal
  bool shouldSendPointerInput(PointerInput pointerInput) {
    // Always return false if pointer input is suspended.
    return _suspendPointerInputs
        ? false
        : _pointerInputs.inputs.contains(pointerInput);
  }

  /// Creates a new highlight on the terminal from [p1] to [p2] with the given
  /// [color]. The highlight will be removed when the returned object is
  /// disposed. This takes ownership of both anchors and disposes them too.
  TerminalHighlight highlight({
    required CellAnchor p1,
    required CellAnchor p2,
    required Color color,
  }) {
    final highlight = TerminalHighlight(
      this,
      p1: p1,
      p2: p2,
      color: color,
    );

    _highlights.add(highlight);
    highlight._registered = true;
    notifyListeners();

    highlight.registerCallback(() {
      if (highlight._registered) {
        highlight._registered = false;
        _highlights.remove(highlight);
        notifyListeners();
      }
    });

    return highlight;
  }
}

class TerminalHighlight with Disposable {
  bool _registered = false;
  final TerminalController owner;

  final CellAnchor p1;

  final CellAnchor p2;

  final Color color;

  TerminalHighlight(
    this.owner, {
    required this.p1,
    required this.p2,
    required this.color,
  });

  @override
  void dispose() {
    if (disposed) return;
    p1.dispose();
    p2.dispose();
    super.dispose();
  }

  /// Returns the range of the highlight. May be null if the anchors that
  /// define the highlight are not attached to the terminal.
  BufferRange? get range {
    if (!p1.attached || !p2.attached) {
      return null;
    }
    return BufferRangeLine(p1.offset, p2.offset);
  }
}
