import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:xterm/src/terminal.dart';
import 'package:xterm/src/ui/controller.dart';
import 'package:xterm/src/ui/selection_mode.dart';

class TerminalActions extends StatefulWidget {
  const TerminalActions({
    super.key,
    required this.terminal,
    required this.controller,
    this.onPaste,
    this.enablePasteShortcut = true,
    required this.child,
  });

  final Terminal terminal;

  final TerminalController controller;

  final Future<void> Function()? onPaste;
  final bool enablePasteShortcut;

  final Widget child;

  @override
  State<TerminalActions> createState() => _TerminalActionsState();
}

class _TerminalActionsState extends State<TerminalActions> {
  var _pasteInFlight = false;

  Future<void> _handlePaste(PasteTextIntent intent) async {
    if (_pasteInFlight ||
        (!widget.enablePasteShortcut &&
            intent.cause == SelectionChangedCause.keyboard)) {
      return;
    }
    _pasteInFlight = true;
    try {
      final onPaste = widget.onPaste;
      if (onPaste != null) {
        await onPaste();
        return;
      }
      final terminal = widget.terminal;
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (mounted && identical(terminal, widget.terminal) && text != null) {
        terminal.paste(text);
        widget.controller.clearSelection();
      }
    } finally {
      _pasteInFlight = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Actions(
      actions: {
        PasteTextIntent: CallbackAction<PasteTextIntent>(
          onInvoke: _handlePaste,
        ),
        CopySelectionTextIntent: CallbackAction<CopySelectionTextIntent>(
          onInvoke: (intent) async {
            final selection = widget.controller.selection;

            if (selection == null) {
              return;
            }

            final text = widget.terminal.buffer.getText(selection);

            await Clipboard.setData(ClipboardData(text: text));

            return null;
          },
        ),
        SelectAllTextIntent: CallbackAction<SelectAllTextIntent>(
          onInvoke: (intent) {
            widget.controller.setSelection(
              widget.terminal.buffer.createAnchor(
                0,
                widget.terminal.buffer.height - widget.terminal.viewHeight,
              ),
              widget.terminal.buffer.createAnchor(
                widget.terminal.viewWidth,
                widget.terminal.buffer.height - 1,
              ),
              mode: SelectionMode.line,
            );
            return null;
          },
        ),
      },
      child: widget.child,
    );
  }
}
