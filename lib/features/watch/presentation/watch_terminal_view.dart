part of 'watch_screen.dart';

class _TerminalView extends StatefulWidget {
  const _TerminalView({
    required this.tunnel,
    required this.watch,
    required this.title,
    required this.stop,
  });
  final WatchTunnel tunnel;
  final WatchController watch;
  final String title;
  final Future<void> Function() stop;
  @override
  State<_TerminalView> createState() => _TerminalViewState();
}

class _TerminalViewState extends State<_TerminalView> {
  final _terminal = Terminal(
    maxLines: 1000,
    platform: TerminalTargetPlatform.ios,
  );
  late final StreamSubscription<String> _stream;
  WatchTunnel get tunnel => widget.tunnel;
  bool _painting = false;

  @override
  void initState() {
    super.initState();
    _terminal.onOutput = (value) {
      // Suppress parser-generated replies and clipboard escape responses.
      if (!_painting && tunnel.ready) tunnel.write(utf8.encode(value));
    };
    _terminal.onResize = (width, height, _, _) => tunnel.resize(width, height);
    _stream = tunnel.messages
        .map<List<int>>((message) {
          if (message['op'] == 'ready') {
            tunnel.resize(_terminal.viewWidth, _terminal.viewHeight);
            if (mounted) setState(() {});
            return [];
          }
          return watchDecode(message['data']);
        })
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((chunk) {
          _painting = true;
          try {
            _terminal.write(chunk);
          } finally {
            _painting = false;
          }
        }, onError: (Object _) => tunnel.close());
    widget.watch.addListener(_changed);
    unawaited(
      tunnel.done.then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  void _changed() {
    final link = widget.watch.link;
    if (!link.paired ||
        !link.online ||
        !link.waiting && link.error != null ||
        widget.watch.status?['phase'] != 'manual') {
      tunnel.close();
    }
  }

  @override
  void dispose() {
    widget.watch.removeListener(_changed);
    _terminal.onOutput = null;
    _terminal.onResize = null;
    unawaited(_stream.cancel());
    tunnel.close();
    super.dispose();
  }

  Future<void> _stop() async {
    try {
      await widget.stop();
    } on Object catch (error) {
      if (mounted) _toast(context, _message(context.l10n, _errorCode(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: context.tokens.surfaceBase,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                SerlinkIconButton(
                  tooltip: l.closeAction,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SerlinkIconButton(
                  tooltip: l.watchStop,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  onPressed: _stop,
                  icon: Icon(
                    Icons.stop_circle_outlined,
                    color: context.tokens.statusDanger,
                  ),
                ),
              ],
            ),
            if (!tunnel.live)
              _Notice(l.watchTerminalClosed, warning: true)
            else if (!tunnel.ready)
              _Notice(l.watchStarting),
            Expanded(
              child: TerminalView(
                _terminal,
                readOnly: !tunnel.ready,
                deferKeyboardActivation: true,
                textStyle: const TerminalStyle(fontSize: 13),
                deleteDetection: true,
                padding: const EdgeInsets.all(8),
                keyboardType: TextInputType.text,
                simulateScroll: false,
                enablePasteShortcut: false,
                onInsertText: (text) {
                  if (text != '\r' && watchUnsafeText(text)) {
                    _toast(context, l.watchBlocked);
                    return null;
                  }
                  return text;
                },
              ),
            ),
            if (tunnel.ready)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const {
                      'Esc': '\x1b',
                      'Tab': '\t',
                      'Ctrl+C': '\x03',
                      'Ctrl+D': '\x04',
                      '↑': '\x1b[A',
                      '↓': '\x1b[B',
                      '←': '\x1b[D',
                      '→': '\x1b[C',
                    }.entries)
                      CupertinoButton(
                        onPressed: () => tunnel.write(utf8.encode(entry.value)),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(entry.key),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
