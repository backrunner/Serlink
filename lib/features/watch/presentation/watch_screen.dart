import 'dart:async';
import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:xterm/xterm.dart';

import '../../../app/app_dependencies.dart';
import '../../../core/ids/entity_id.dart';
import '../../../design_system/design_system.dart';
import '../../../l10n/l10n.dart';
import '../../hosts/application/host_store.dart';
import '../../hosts/domain/host.dart';
import '../../identities/domain/identity.dart';
import '../../snippets/domain/snippet.dart';
import '../../ssh/application/known_host_repository.dart';
import '../application/watch_controller.dart';
import '../application/watch_tunnel.dart';
import '../data/watch_ledger.dart';
import '../data/watch_planner.dart';
import '../domain/watch_plan.dart';
import '../domain/watch_protocol.dart';

part 'watch_components.dart';
part 'watch_setup.dart';
part 'watch_status.dart';
part 'watch_terminal_view.dart';

class WatchScreen extends ConsumerStatefulWidget {
  const WatchScreen({super.key}) : _pushed = false;
  const WatchScreen._route() : _pushed = true;
  final bool _pushed;

  static String? indicator(AppLocalizations l, WatchController watch) {
    final engine = watch.engine;
    if (engine == null) return null;
    if (!engine.armed) return engine.paused.isEmpty ? null : l.watchPaused;
    if (!watch.unlocked) return l.watchActive;
    final status = engine.snapshot();
    return status['review'] == null
        ? _phase(l, status['phase'])
        : l.watchReview;
  }

  static Future<void> open(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final controller = ProviderScope.containerOf(context)
        .read(watchControllerProvider);
    if (controller.visible) return;
    controller.visible = true;
    try {
      await navigator.push<void>(
        controller.phone
            ? CupertinoPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => const WatchScreen._route(),
              )
            : MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => const WatchScreen._route(),
              ),
      );
    } finally {
      controller.hide();
    }
  }

  @override
  ConsumerState<WatchScreen> createState() => _WatchScreenState();
}

class _WatchScreenState extends ConsumerState<WatchScreen> {
  var _inner = GlobalKey<NavigatorState>();
  bool _private = false;
  late final WatchController watch;

  @override
  void initState() {
    super.initState();
    watch = ref.read(watchControllerProvider);
    watch.visible = true;
    _private = watch.phone ? watch.link.paired : watch.unlocked;
    watch.addListener(_privacy);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (watch.phone || !watch.link.paired && watch.unlocked) {
        unawaited(watch.loadPair());
      }
    });
  }

  void _privacy() {
    final current = watch.phone ? watch.link.paired : watch.unlocked;
    if (_private && !current && mounted) {
      // Purge private dialogs and all PTY buffers without an outgoing
      // transition, leaving the main workspace navigator untouched.
      setState(() => _inner = GlobalKey<NavigatorState>());
    }
    _private = current;
  }

  @override
  void dispose() {
    watch.removeListener(_privacy);
    // A route's exit animation can finish after the next one has opened.
    // Pushed routes already sealed their link when Navigator.pop completed.
    if (!widget._pushed && watch.visible) watch.hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => NavigatorPopHandler<Object?>(
    onPopWithResult: (result) => _inner.currentState?.pop(result),
    child: Navigator(
      key: _inner,
      onGenerateRoute: (_) => PageRouteBuilder<void>(
        pageBuilder: (context, _, _) => _WatchBody(watch: watch),
      ),
    ),
  );
}

class _WatchBody extends StatefulWidget {
  const _WatchBody({required this.watch});
  final WatchController watch;
  @override
  State<_WatchBody> createState() => _WatchBodyState();
}

class _WatchBodyState extends State<_WatchBody> {
  WatchController get w => widget.watch;
  final _scroll = ScrollController();
  bool _editing = false;
  int _operations = 0;
  bool _stopping = false;
  bool get _working => _operations > 0;
  String? _error;
  String? _review;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    w.addListener(_update);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && (w.link.pairing || w.link.paired && !_editing)) {
        setState(() {});
      }
    });
  }

  void _update() {
    if (!mounted) return;
    final review = (w.status?['review'] as WatchJson?)?['id'] as String?;
    final jump = _review != review;
    _review = review;
    if (!w.canConfigure || w.engine?.armed == true) _editing = false;
    if (!w.link.paired && !w.link.pairing) _error = null;
    setState(() {});
    if (jump) {
      if (review != null) FocusScope.of(context).unfocus();
      _top();
    }
  }

  void _top() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  @override
  void dispose() {
    w.removeListener(_update);
    _timer?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _act(
    Future<void> Function() action, {
    bool emergency = false,
  }) async {
    if (_working && !emergency || emergency && _stopping) return;
    setState(() {
      _operations++;
      if (emergency) _stopping = true;
      _error = null;
    });
    try {
      await action();
    } on Object catch (error) {
      if (!mounted) return;
      _error = _errorCode(error);
      _toast(context, _message(context.l10n, _error));
    } finally {
      if (mounted) {
        setState(() {
          _operations--;
          if (emergency) _stopping = false;
        });
      }
    }
  }

  Future<void> _stop() async {
    final l = context.l10n;
    final end = w.status?['end'];
    if (!await _confirm(context, l.watchStop, l.watchStopHint, danger: true) ||
        !mounted ||
        end != w.status?['end']) {
      return;
    }
    if (w.phone) {
      await w.request(WatchAction.stop, {}, l.watchStop);
    } else {
      w.engine!.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l = context.l10n;
    final link = w.link;
    final status = w.status;
    final active = status != null && status['phase'] != 'idle';
    final stop = active && (!w.phone || link.online);
    final locked = !w.phone && !w.unlocked;
    final error = _error ?? w.error ?? link.error;
    return Scaffold(
      backgroundColor: t.surfaceBase,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                color: t.surfaceRaised,
                border: Border(bottom: BorderSide(color: t.borderSubtle)),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: w.phone ? 8 : 16,
                vertical: 6,
              ),
              child: Row(
                children: [
                  SerlinkIconButton(
                    tooltip: l.closeAction,
                    icon: const Icon(Icons.close),
                    constraints: const BoxConstraints.tightFor(
                      width: 44,
                      height: 44,
                    ),
                    onPressed: () =>
                        Navigator.of(context, rootNavigator: true).pop(),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l.watchTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: t.textPrimary,
                      ),
                    ),
                  ),
                  if (stop)
                    SerlinkIconButton(
                      key: const ValueKey('watch-end'),
                      constraints: const BoxConstraints.tightFor(
                        width: 44,
                        height: 44,
                      ),
                      tooltip: l.watchStop,
                      icon: Icon(
                        Icons.stop_circle_outlined,
                        color: t.statusDanger,
                      ),
                      onPressed: _stopping
                          ? null
                          : () => _act(_stop, emergency: true),
                    ),
                  if (w.phone && link.paired)
                    SerlinkIconButton(
                      tooltip: l.watchLock,
                      constraints: const BoxConstraints.tightFor(
                        width: 44,
                        height: 44,
                      ),
                      icon: const Icon(Icons.lock_outline),
                      onPressed: w.seal,
                    ),
                ],
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: _editing || active ? 780 : 610,
                  ),
                  child: SerlinkScrollView(
                    controller: _scroll,
                    padding: EdgeInsets.fromLTRB(
                      w.phone ? 16 : 28,
                      w.phone ? 16 : 26,
                      w.phone ? 16 : 28,
                      40,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 14,
                      children: [
                        if (_working || w.loading || link.revoking)
                          const Center(child: SerlinkLoadingIndicator()),
                        if (w.pauseError && !locked) ...[
                          _Notice(l.watchPausesError, warning: true),
                          _Actions([
                            SerlinkOutlinedButton(
                              onPressed: () => _act(w.restorePauses),
                              child: Text(l.retryAction),
                            ),
                          ]),
                        ],
                        if (error != null && !locked)
                          _Notice(
                            error == 'unknown' && w.phone
                                ? l.watchUnconfirmed
                                : _message(l, error),
                            warning: true,
                          ),
                        if (!locked &&
                            !w.phone &&
                            link.paired &&
                            w.error == 'ledger')
                          _Actions([
                            SerlinkOutlinedButton(
                              key: const ValueKey('watch-retry-ledger'),
                              onPressed: _working
                                  ? null
                                  : () => _act(w.restoreLedger),
                              child: Text(l.retryAction),
                            ),
                          ]),
                        if (locked)
                          _Panel(active ? l.watchActive : l.watchTitle, [
                            _Hint(l.watchMacLocked),
                            if (active) ...[
                              _Heading(
                                l.watchEnds(
                                  _time(context, status['end'] as int),
                                ),
                              ),
                              _Actions([
                                SerlinkFilledButton.danger(
                                  onPressed: () => _act(_stop),
                                  child: Text(l.watchStop),
                                ),
                              ]),
                            ],
                          ], icon: Icons.lock_outline)
                        else if (!link.paired) ...[
                          if (!w.loading && !link.revoking)
                            _Pairing(watch: w, run: _act, working: _working),
                        ] else if (_editing)
                          _Setup(
                            watch: w,
                            onStep: _top,
                            onCancel: () {
                              setState(() => _editing = false);
                              _top();
                            },
                          )
                        else ...[
                          _ConnectionStrip(watch: w),
                          if (w.phone && !link.online && status != null)
                            _Notice(l.watchLastKnown, warning: true),
                          if (link.waiting)
                            _Notice(
                              link.signing ? l.watchSigning : l.watchSent,
                              icon: link.signing
                                  ? Icons.fingerprint
                                  : Icons.schedule,
                            ),
                          if (status != null)
                            _Status(
                              watch: w,
                              data: status,
                              run: _act,
                              stop: _stop,
                              configure: w.canConfigure
                                  ? () {
                                      setState(() {
                                        _editing = true;
                                        _error = null;
                                      });
                                      _top();
                                    }
                                  : null,
                            ),
                          _PairedDevice(watch: w, run: _act),
                        ],
                        if (!locked && !w.phone && !_editing)
                          for (final host in w.engine!.paused.entries)
                            _PausedHost(watch: w, host: host, run: _act),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Run = Future<void> Function(Future<void> Function() action);

class _Pairing extends StatefulWidget {
  const _Pairing({
    required this.watch,
    required this.run,
    required this.working,
  });
  final WatchController watch;
  final _Run run;
  final bool working;
  @override
  State<_Pairing> createState() => _PairingState();
}

class _PairingState extends State<_Pairing> {
  bool _custom = false;
  final _address = TextEditingController();
  final _key = TextEditingController();
  String? _qr;
  Future<Uint8List>? _image;

  @override
  void dispose() {
    _key.clear();
    _key.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final w = widget.watch;
    final l = context.l10n;
    final code = await w.platform.scan(l.watchScan);
    if (code == null || !mounted) return;
    final invitation = WatchInvitation.read(code, DateTime.now());
    final relay = invitation.route.relay;
    if (relay != null &&
        !await _confirm(
          context,
          l.watchConnect,
          l.watchRelayHint,
          detail: _Code(relay),
        )) {
      return;
    }
    if (mounted) await w.pair(invitation, l.watchPairMac);
  }

  Future<void> _invite() async {
    final key = _key.text.trim();
    _key.clear();
    await widget.watch.invite(
      relay: _custom ? _address.text.trim() : null,
      relayKey: _custom ? key : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final w = widget.watch;
    final link = w.link;
    final compare = link.comparison;
    final qr = link.qr;
    if (qr != _qr) {
      _qr = qr;
      _image = qr == null ? null : w.platform.qr(qr);
    }
    if (link.pairing) {
      return _Panel(compare == null ? l.watchScan : l.watchCompare, [
        if (compare == null && _image != null) ...[
          _Hint(l.watchScanSteps),
          Center(
            child: FutureBuilder<Uint8List>(
              future: _image,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Notice(l.watchPairError, warning: true);
                }
                if (!snapshot.hasData) return const SerlinkLoadingIndicator();
                // QR codes require a white quiet zone in both appearances.
                return ColoredBox(
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Image.memory(
                      snapshot.data!,
                      width: 236,
                      height: 236,
                      filterQuality: FilterQuality.none,
                      semanticLabel: l.watchScan,
                    ),
                  ),
                );
              },
            ),
          ),
        ] else if (compare != null) ...[
          _Hint(w.phone ? l.watchComparePhone : l.watchCompareMac),
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${compare.substring(0, 4)} ${compare.substring(4)}',
                key: const ValueKey('watch-comparison'),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontFamily: 'monospace',
                  fontSize: 34,
                  letterSpacing: 3,
                  color: context.tokens.textPrimary,
                ),
              ),
            ),
          ),
        ],
        Center(
          child: _Hint(
            l.watchExpires(
              _remaining(link.invitationEnd!.millisecondsSinceEpoch),
            ),
          ),
        ),
        _Actions([
          if (!w.phone && compare != null)
            SerlinkFilledButton(
              onPressed: widget.working ? null : () => widget.run(link.confirm),
              child: Text(l.watchMatch),
            ),
          SerlinkOutlinedButton(
            onPressed: () => link.lock(erase: !w.phone),
            child: Text(l.cancelAction),
          ),
        ]),
      ], icon: Icons.qr_code_2);
    }
    if (w.stored) {
      return _Panel(w.phone ? l.watchView : l.watchDevice, [
        _Hint(w.phone ? l.watchPhoneLocked : l.watchPairError),
        _Actions([
          SerlinkFilledButton(
            key: const ValueKey('watch-authenticate'),
            onPressed: () => widget.run(() => w.loadPair(authenticate: true)),
            child: Text(
              w.phone ? l.vaultUnlockWithDeviceAction : l.retryAction,
            ),
          ),
          _ForgetButton(watch: w, run: widget.run),
        ]),
      ], icon: Icons.lock_outline);
    }
    if (w.phone) {
      return _Panel(l.watchPairMac, [
        _Hint(l.watchPairSteps),
        _Notice(l.watchPairExplain, icon: Icons.verified_user_outlined),
        SerlinkFilledButton.icon(
          key: const ValueKey('watch-scan'),
          onPressed: widget.working ? null : () => widget.run(_scan),
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l.watchScan),
        ),
      ], icon: Icons.laptop_mac);
    }
    return _Panel(l.watchPairPhone, [
      _Hint(l.watchPairExplain),
      _Choice(
        title: l.watchCloud,
        description: l.watchCloudHint,
        selected: !_custom,
        icon: Icons.cloud_outlined,
        onTap: () => setState(() => _custom = false),
      ),
      _Choice(
        title: l.watchRelay,
        description: l.watchRelayHint,
        selected: _custom,
        icon: Icons.settings_ethernet,
        onTap: () => setState(() => _custom = true),
      ),
      if (_custom) ...[
        _Heading(l.watchRelayAddress),
        _Input(_address, 'wss://relay.example.com'),
        _Heading(l.watchRelayKey),
        _Input(_key, l.watchRelayKey, secret: true),
      ],
      _Actions([
        SerlinkFilledButton.icon(
          key: const ValueKey('watch-qr'),
          onPressed: widget.working ? null : () => widget.run(_invite),
          icon: const Icon(Icons.qr_code),
          label: Text(l.watchShowCode),
        ),
      ]),
    ], icon: Icons.phone_iphone_outlined);
  }
}

class _PausedHost extends ConsumerWidget {
  const _PausedHost({
    required this.watch,
    required this.host,
    required this.run,
  });
  final WatchController watch;
  final MapEntry<HostId, String> host;
  final _Run run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final generation = ref
        .watch(vaultSessionControllerProvider)
        .value
        ?.unlockGeneration;
    final current = generation == null
        ? null
        : ref
              .watch(hostSummariesProvider(generation))
              .value
              ?.where((h) => h.id == host.key)
              .firstOrNull;
    return _Panel(current?.displayName ?? host.value, [
      if (current != null) _Hint('${current.hostname}:${current.port}'),
      _Hint(l.watchPauseHint),
      if (watch.engine!.pauseUnsaved(host.key))
        _Notice(l.watchPauseSaveError, warning: true),
      _Actions([
        if (watch.engine!.pauseUnsaved(host.key))
          SerlinkOutlinedButton(
            key: ValueKey('watch-retry-pause-${host.key.value}'),
            onPressed: () => run(() => watch.engine!.retryPause(host.key)),
            child: Text(l.retryAction),
          ),
        SerlinkOutlinedButton(
          onPressed: watch.engine!.plan?.host.id == host.key
              ? null
              : () => run(() async {
                  final target = current == null
                      ? host.value
                      : '${current.hostname}:${current.port}';
                  if (await _confirm(
                        context,
                        l.watchResume,
                        l.watchResumeHint,
                        detail: _Heading(target),
                      ) &&
                      context.mounted &&
                      watch.unlocked) {
                    await watch.engine!.resume(host.key);
                  }
                }),
          child: Text(l.watchResume),
        ),
      ]),
    ], icon: Icons.pause_circle_outline);
  }
}

class _ForgetButton extends StatelessWidget {
  const _ForgetButton({required this.watch, required this.run});
  final WatchController watch;
  final _Run run;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final title = watch.phone ? l.watchForget : l.watchRevoke;
    return SerlinkTextButton(
      onPressed: () => run(() async {
        if (await _confirm(
          context,
          title,
          watch.phone ? l.watchForgetHint : l.watchRevokeHint,
          danger: true,
        )) {
          await watch.forget(local: watch.phone);
        }
      }),
      child: Text(title, style: TextStyle(color: context.tokens.statusDanger)),
    );
  }
}

class _PairedDevice extends StatefulWidget {
  const _PairedDevice({required this.watch, required this.run});
  final WatchController watch;
  final _Run run;
  @override
  State<_PairedDevice> createState() => _PairedDeviceState();
}

class _PairedDeviceState extends State<_PairedDevice> {
  String? _alerts;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final w = widget.watch;
    final room = w.link.room;
    if (!w.phone || w.link.realtime || room == null) return;
    final status = await w.platform
        .alertStatus(room)
        .timeout(const Duration(seconds: 10))
        .catchError((Object _) => 'error');
    if (mounted && w.link.room == room) setState(() => _alerts = status);
  }

  Future<void> _toggle() async {
    final w = widget.watch;
    final room = w.link.room;
    if (room == null) return;
    if (_alerts == 'error') return _load();
    final enabled = _alerts == 'off';
    final saved = await w.platform.alerts(
      room,
      enabled: enabled,
      body: context.l10n.watchAlertBody,
    );
    if (!saved) throw const WatchException('alerts');
    if (mounted && w.link.room == room) {
      setState(() => _alerts = enabled ? 'on' : 'off');
    } else if (enabled && !w.stored) {
      await w.platform.alerts(room, enabled: false);
    }
  }

  Future<void> _disconnect() async {
    final w = widget.watch;
    final l = context.l10n;
    final room = w.link.room;
    if (await _confirm(
          context,
          l.watchDisconnect,
          l.watchDisconnectHint,
          danger: true,
        ) &&
        mounted &&
        room == w.link.room) {
      await w.request(WatchAction.disconnect, {}, l.watchDisconnect);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.watch;
    final l = context.l10n;
    final link = w.link;
    return _Panel(l.watchDevice, [
      _Hint(link.relay ?? l.watchCloud),
      if (w.phone && !link.realtime) ...[
        _Hint(l.watchAlertHint),
        if (_alerts == 'on') _Hint(l.watchAlertsOn),
        if (_alerts == 'muted') _Hint(l.watchAlertsMuted, warning: true),
        if (_alerts == 'error') _Hint(l.watchNotificationError, warning: true),
        _Actions([
          SerlinkOutlinedButton(
            key: const ValueKey('watch-alerts'),
            onPressed: _alerts == null ? null : () => widget.run(_toggle),
            child: Text(switch (_alerts) {
              'on' || 'muted' => l.watchAlertsOff,
              'error' => l.retryAction,
              _ => l.watchAlerts,
            }),
          ),
        ]),
      ],
      if (w.phone && link.realtime) _Hint(l.watchRelayHint),
      _Actions([
        if (w.phone && link.online)
          SerlinkOutlinedButton(
            key: const ValueKey('watch-disconnect'),
            onPressed: () => widget.run(_disconnect),
            child: Text(
              l.watchDisconnect,
              style: TextStyle(color: context.tokens.statusDanger),
            ),
          )
        else
          _ForgetButton(watch: w, run: widget.run),
      ]),
    ], icon: w.phone ? Icons.laptop_mac : Icons.phone_iphone);
  }
}
