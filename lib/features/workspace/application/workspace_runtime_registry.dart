import 'dart:async';

import 'package:xterm/xterm.dart';

import '../../../core/ids/entity_id.dart';
import '../../sftp/application/sftp_connection.dart';
import '../../ssh/application/ssh_session_service.dart';
import '../../terminal/application/terminal_adapter.dart';
import '../../terminal/application/terminal_paste_guard.dart';
import '../../terminal/application/terminal_zmodem_transfer.dart';

typedef TerminalClipboardRequest = ({
  SessionId sessionId,
  TerminalAdapter adapter,
  String text,
});

class WorkspaceRuntimeRegistry {
  WorkspaceRuntimeRegistry({
    this.terminalPlatform = TerminalTargetPlatform.unknown,
    this.confirmMultilinePaste,
    this.zmodemTransferHandler,
  });

  final TerminalTargetPlatform terminalPlatform;
  final MultilinePasteConfirmation? confirmMultilinePaste;
  final TerminalZModemTransferHandler? zmodemTransferHandler;
  final _clipboardRequests =
      StreamController<TerminalClipboardRequest>.broadcast();
  Stream<TerminalClipboardRequest> get clipboardRequests =>
      _clipboardRequests.stream;
  Future<void> Function(SessionId, String)? outputObserver;
  final _inputEvents =
      StreamController<({SessionId sessionId, String text})>.broadcast();
  Stream<({SessionId sessionId, String text})> get terminalInputs =>
      _inputEvents.stream;
  final Map<SessionId, Terminal> _terminals = {};
  final Map<SessionId, TerminalAdapter> _terminalAdapters = {};
  final Map<SessionId, SftpConnection> _sftpConnections = {};

  Terminal createTerminal({
    required SessionId sessionId,
    bool echoInput = false,
    int maxLines = 10000,
  }) {
    // Reflow stays enabled (the xterm default) so history re-wraps when the
    // user drags the window or splits panes to a new width.
    final terminal = Terminal(maxLines: maxLines, platform: terminalPlatform);
    if (echoInput) {
      terminal.write(r'$ ');
      terminal.onOutput = (data) {
        terminal.write(data.replaceAll('\n', '\r\n'));
      };
    }
    _terminals[sessionId] = terminal;
    return terminal;
  }

  Terminal? terminalFor(SessionId sessionId) {
    return _terminals[sessionId];
  }

  bool hasAttachedTerminal(SessionId sessionId) {
    return _terminalAdapters.containsKey(sessionId);
  }

  void writeTerminal(SessionId sessionId, String text) {
    _terminals[sessionId]?.write(text);
  }

  bool sendTerminalInput(SessionId sessionId, String text) {
    final adapter = _terminalAdapters[sessionId];
    if (adapter == null) {
      return false;
    }
    adapter.sendInput(text);
    return true;
  }

  TerminalAdapter? terminalAdapterFor(SessionId sessionId) =>
      _terminalAdapters[sessionId];

  void attachTerminal({
    required SessionId sessionId,
    required SshShellSession session,
  }) {
    final terminal = _terminals[sessionId];
    if (terminal == null) {
      throw StateError('No terminal exists for session ${sessionId.value}.');
    }
    late final TerminalAdapter adapter;
    adapter = TerminalAdapter(
      terminal: terminal,
      session: session,
      confirmMultilinePaste: confirmMultilinePaste,
      zmodemTransferHandler: zmodemTransferHandler,
      onClipboardRequest: (text) {
        if (identical(_terminalAdapters[sessionId], adapter)) {
          _clipboardRequests.add((
            sessionId: sessionId,
            adapter: adapter,
            text: text,
          ));
        }
      },
      onText: (text) => outputObserver?.call(sessionId, text),
      onInput: (text) {
        if (!_inputEvents.isClosed) {
          _inputEvents.add((sessionId: sessionId, text: text));
        }
      },
    );
    adapter.attach();
    _terminalAdapters[sessionId] = adapter;
  }

  void attachSftp({
    required SessionId sessionId,
    required SftpConnection connection,
  }) {
    _sftpConnections[sessionId] = connection;
  }

  SftpConnection? sftpFor(SessionId sessionId) {
    return _sftpConnections[sessionId];
  }

  Future<void> closeSession(SessionId sessionId) async {
    await _terminalAdapters.remove(sessionId)?.close();
    await _sftpConnections.remove(sessionId)?.close();
  }

  Future<void> discardSession(SessionId sessionId) async {
    await closeSession(sessionId);
    _terminals.remove(sessionId);
  }

  Future<void> dispose() async {
    final sessionIds = {..._terminalAdapters.keys, ..._sftpConnections.keys};
    for (final sessionId in sessionIds) {
      await closeSession(sessionId);
    }
    _terminals.clear();
    await _clipboardRequests.close();
    await _inputEvents.close();
  }
}
