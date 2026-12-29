import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/ssh/application/ssh_session_service.dart';
import 'package:serlink/features/terminal/application/terminal_adapter.dart';
import 'package:serlink/features/terminal/application/terminal_zmodem_transfer.dart';
import 'package:xterm/xterm.dart';

void main() {
  for (final useZModem in [false, true]) {
    test('accepts real SSH Uint8List streams (zmodem=$useZModem)', () async {
      final terminal = Terminal();
      final session = _TypedShellSession();
      final adapter = TerminalAdapter(
        terminal: terminal,
        session: session,
        zmodemTransferHandler: useZModem
            ? const _NoopZModemTransferHandler()
            : null,
      );
      adapter.attach();
      addTearDown(adapter.close);
      final bytes = utf8.encode('中文🙂');
      session.emitStdout(bytes.sublist(0, 1));
      session.emitStdout(bytes.sublist(1));
      session.emitStderr(utf8.encode('stderr-ready'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(terminal.buffer.getText(), contains('中文🙂'));
      expect(terminal.buffer.getText(), contains('stderr-ready'));
      terminal.textInput('typed-input\r');
      await Future<void>.delayed(Duration.zero);
      expect(utf8.decode(session.writes.single), 'typed-input\r');
    });
  }
  for (final useZModem in [false, true]) {
    test(
      'decodes split UTF-8 independently on stdout and stderr (zmodem=$useZModem)',
      () async {
        final terminal = Terminal();
        final session = _FakeShellSession();
        final adapter = TerminalAdapter(
          terminal: terminal,
          session: session,
          zmodemTransferHandler: useZModem
              ? const _NoopZModemTransferHandler()
              : null,
        );
        adapter.attach();
        addTearDown(adapter.close);
        final stdout = utf8.encode('\u4e2d\u6587');
        final stderr = utf8.encode('\u65e5\u672c');
        session.emitStdout(stdout.sublist(0, 1));
        session.emitStderr(stderr.sublist(0, 2));
        await Future<void>.delayed(Duration.zero);
        session.emitStdout(stdout.sublist(1));
        session.emitStderr(stderr.sublist(2));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(terminal.buffer.getText(), contains('\u4e2d\u6587'));
        expect(terminal.buffer.getText(), contains('\u65e5\u672c'));
        expect(terminal.buffer.getText(), isNot(contains('\ufffd')));
      },
    );
  }

  test('forwards terminal output to shell session', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    terminal.onOutput?.call('ls -la\r');
    await Future<void>.delayed(Duration.zero);

    expect(utf8.decode(session.writes.single), 'ls -la\r');

    await adapter.close();
  });

  test('does not forward declined multiline paste to shell session', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(
      terminal: terminal,
      session: session,
      confirmMultilinePaste: (_) async => false,
    );

    adapter.attach();
    terminal.onOutput?.call('\x1b[200~ls\npwd\x1b[201~');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(session.writes, isEmpty);

    await adapter.close();
  });

  test('forwards accepted multiline paste with original delimiters', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    var preview = '';
    final adapter = TerminalAdapter(
      terminal: terminal,
      session: session,
      confirmMultilinePaste: (value) async {
        preview = value;
        return true;
      },
    );

    adapter.attach();
    terminal.onOutput?.call('\x1b[200~ls\npwd\x1b[201~');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(preview, 'ls\npwd');
    expect(utf8.decode(session.writes.single), '\x1b[200~ls\npwd\x1b[201~');

    await adapter.close();
  });

  test('writes stdout and stderr bytes into terminal buffer', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    session.emitStdout(utf8.encode('hello\r\n'));
    session.emitStderr(utf8.encode('warning\r\n'));
    await Future<void>.delayed(Duration.zero);

    final text = terminal.buffer.getText();
    expect(text, contains('hello'));
    expect(text, contains('warning'));

    await adapter.close();
  });

  test(
    'writes stdout through zmodem mux when transfer handler is configured',
    () async {
      final terminal = Terminal();
      final session = _FakeShellSession();
      final adapter = TerminalAdapter(
        terminal: terminal,
        session: session,
        zmodemTransferHandler: const _NoopZModemTransferHandler(),
      );

      adapter.attach();
      session.emitStdout(utf8.encode('hello\r\n'));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(terminal.buffer.getText(), contains('hello'));

      await adapter.close();
    },
  );

  test('forwards terminal output through zmodem mux', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(
      terminal: terminal,
      session: session,
      zmodemTransferHandler: const _NoopZModemTransferHandler(),
    );

    adapter.attach();
    terminal.onOutput?.call('pwd\r');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(utf8.decode(session.writes.single), 'pwd\r');

    await adapter.close();
  });

  test('batches burst stdout without dropping terminal output', () async {
    final terminal = Terminal(maxLines: 1000);
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    for (var i = 0; i < 240; i += 1) {
      session.emitStdout(utf8.encode('line-$i\r\n'));
    }
    await Future<void>.delayed(Duration.zero);

    final text = terminal.buffer.getText();
    expect(text, contains('line-0'));
    expect(text, contains('line-239'));

    await adapter.close();
  });

  test('flushes pending terminal output before close', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    session.emitStdout(utf8.encode('last line\r\n'));

    await adapter.close();

    expect(terminal.buffer.getText(), contains('last line'));
  });

  test('forwards resize events and restores callbacks on close', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    var previousResizeCalled = false;
    terminal.onResize = (_, _, _, _) {
      previousResizeCalled = true;
    };
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    terminal.resize(120, 32, 1000, 700);
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(previousResizeCalled, isTrue);
    expect(session.resizes.single, (120, 32, 1000, 700));

    await adapter.close();

    expect(session.closed, isTrue);
    previousResizeCalled = false;
    terminal.resize(100, 30);
    expect(previousResizeCalled, isTrue);
    expect(session.resizes, hasLength(1));
  });

  test('coalesces resize bursts before forwarding to shell session', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    terminal.resize(100, 28, 800, 560);
    terminal.resize(105, 29, 840, 580);
    terminal.resize(120, 32, 1000, 700);
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(session.resizes, [(120, 32, 1000, 700)]);

    await adapter.close();
  });

  test('ignores repeated resize events with unchanged dimensions', () async {
    final terminal = Terminal();
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    terminal.resize(120, 32, 1000, 700);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    terminal.resize(120, 32, 1000, 700);
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(session.resizes, [(120, 32, 1000, 700)]);

    await adapter.close();
  });

  test('syncs terminal size that was measured before attach', () async {
    final terminal = Terminal();
    terminal.resize(110, 30, 900, 600);
    final session = _FakeShellSession();
    final adapter = TerminalAdapter(terminal: terminal, session: session);

    adapter.attach();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    expect(session.resizes, [(110, 30, 900, 600)]);

    await adapter.close();
  });

  test(
    'paste awaits multiline confirmation and writes to shell session',
    () async {
      final terminal = Terminal();
      final session = _FakeShellSession();
      final decision = Completer<bool>();
      final adapter = TerminalAdapter(
        terminal: terminal,
        session: session,
        confirmMultilinePaste: (_) => decision.future,
      );

      adapter.attach();
      var finished = false;
      final future = adapter.paste('echo 1\necho 2').then((_) {
        finished = true;
      });

      await Future<void>.delayed(Duration.zero);
      expect(finished, isFalse);
      expect(session.writes, isEmpty);

      decision.complete(true);
      await future;
      expect(finished, isTrue);
      expect(utf8.decode(session.writes.single), 'echo 1\necho 2');

      await adapter.close();
    },
  );

  test(
    'offers OSC 52 text across chunks and rejects clear and read requests',
    () async {
      final terminal = Terminal();
      final session = _FakeShellSession();
      final clipboardRequests = <String>[];
      final forwardedOsc = <(String, List<String>)>[];
      terminal.onPrivateOSC = (code, args) {
        forwardedOsc.add((code, List<String>.from(args)));
      };
      final adapter = TerminalAdapter(
        terminal: terminal,
        session: session,
        onClipboardRequest: clipboardRequests.add,
      );
      adapter.attach();

      // Vim "+y (`c`), Vim "*y (`p`), and tmux (`''` with ST terminator),
      // including split chunks, wrapped whitespace, and unpadded base64.
      final vimClip = base64Encode(utf8.encode('vim 编辑模式 🙂\nline 2'));
      session.emitStdout(utf8.encode('\x1b]52;c;${vimClip.substring(0, 6)}'));
      await Future<void>.delayed(Duration.zero);
      session.emitStdout(
        utf8.encode(
          '${vimClip.substring(6, 12)}\r\n${vimClip.substring(12)}\x07',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(clipboardRequests, ['vim 编辑模式 🙂\nline 2']);

      final unpadded = base64Encode(utf8.encode('primary yank'))
          .replaceAll('=', '');
      session.emitStdout(utf8.encode('\x1b]52;p;$unpadded\x07'));
      await Future<void>.delayed(Duration.zero);
      expect(clipboardRequests.last, 'primary yank');

      final tmuxClip = base64Encode(utf8.encode('tmux osc52'));
      session.emitStdout(utf8.encode('\x1b]52;;$tmuxClip\x1b\\'));
      await Future<void>.delayed(Duration.zero);
      expect(clipboardRequests.last, 'tmux osc52');

      final countBeforeProbes = clipboardRequests.length;
      session.emitStdout(
        utf8.encode(
          '\x1b]52;c;\x07\x1b]52;c;?\x07\x1b]52;;?\x1b\\'
          '\x1b]52;q;$tmuxClip\x07\x1b]52;invalidc;$tmuxClip\x07'
          '\x1b]52;c;%%%invalid%%%\x07\x1b]52;c;/w==\x07'
          '\x1b]133;A\x07visible-after',
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(clipboardRequests, hasLength(countBeforeProbes));
      expect(session.writes, isEmpty);
      expect(terminal.buffer.getText(), contains('visible-after'));
      expect(forwardedOsc, hasLength(1));
      expect(forwardedOsc.single.$1, '133');

      await adapter.close();
      forwardedOsc.clear();
      terminal.write('\x1b]52;c;$tmuxClip\x07');
      expect(forwardedOsc, hasLength(1));
      expect(forwardedOsc.single.$1, '52');
      expect(forwardedOsc.single.$2, ['c', tmuxClip]);
      expect(clipboardRequests, hasLength(countBeforeProbes));
    },
  );
}

class _NoopZModemTransferHandler implements TerminalZModemTransferHandler {
  const _NoopZModemTransferHandler();

  @override
  Future<bool> receiveOffer(ZModemOffer offer) async {
    offer.skip();
    return false;
  }

  @override
  Future<Iterable<ZModemOffer>> requestFiles() async => const [];
}

class _FakeShellSession implements SshShellSession {
  final StreamController<List<int>> _stdout = StreamController<List<int>>(
    sync: true,
  );
  final StreamController<List<int>> _stderr = StreamController<List<int>>(
    sync: true,
  );
  final Completer<void> _done = Completer<void>();
  final List<List<int>> writes = [];
  final List<(int, int, int, int)> resizes = [];
  bool closed = false;

  void emitStdout(List<int> bytes) {
    _stdout.add(bytes);
  }

  void emitStderr(List<int> bytes) {
    _stderr.add(bytes);
  }

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  @override
  Stream<List<int>> get stderr => _stderr.stream;

  @override
  Future<void> get done => _done.future;

  @override
  Future<void> write(List<int> bytes) async {
    writes.add(bytes);
  }

  @override
  Future<void> resize({
    required int columns,
    required int rows,
    int? pixelWidth,
    int? pixelHeight,
  }) async {
    resizes.add((columns, rows, pixelWidth ?? 0, pixelHeight ?? 0));
  }

  @override
  Future<void> close() async {
    closed = true;
    if (!_done.isCompleted) {
      _done.complete();
    }
    await _stdout.close();
    await _stderr.close();
  }
}

class _TypedShellSession extends _FakeShellSession {
  @override
  Stream<Uint8List> get stdout => super.stdout.map(Uint8List.fromList);
  @override
  Stream<Uint8List> get stderr => super.stderr.map(Uint8List.fromList);
}
