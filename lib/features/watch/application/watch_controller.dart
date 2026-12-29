import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/ids/entity_id.dart';
import '../../../platform/secret_store.dart';
import '../../mcp/application/command_decision_guard.dart';
import '../../sync/data/cloudkit_sync_provider.dart';
import '../data/watch_connection.dart';
import '../data/watch_ledger.dart';
import '../data/watch_official_relay.dart';
import '../data/watch_pauses.dart';
import '../data/watch_planner.dart';
import '../data/watch_platform.dart';
import '../data/watch_wire.dart';
import '../domain/watch_protocol.dart';
import 'watch_engine.dart';
import 'watch_link.dart';

class WatchController extends ChangeNotifier with WidgetsBindingObserver {
  WatchController({
    required this.side,
    required this.platform,
    required SecretStore secrets,
    required WatchConnect connect,
    required CommandDecisionGuard guard,
    required void Function(HostId) pauseMcp,
    required void Function(HostId) resumeMcp,
    WatchWireFactory openWire = openWatchWire,
    WatchRoomIssuer issueRoom = requestOfficialWatchRoom,
    WatchPlanner? planner,
    Future<bool> Function()? cloudAvailable,
  }) : _secrets = secrets,
       _cloudAvailable = cloudAvailable ?? CloudKitSyncProvider.isAvailable {
    if (!phone) {
      _engine = WatchEngine(
        connect: connect,
        ledger: WatchLedger(secrets),
        guard: guard,
        planner: planner ?? CodexWatchPlanner(),
        openTunnel: (id) => link.openTunnel(id),
        changed: _changed,
        remind: (id) => link.remind(id),
        canEnroll: () => unlocked && !_disposed && _pausesReady,
        persistPause: (host, paused) => _pauses!.change(host, paused),
        pauseMcp: pauseMcp,
        resumeMcp: resumeMcp,
      );
    }
    link = WatchLink(
      side: side,
      crypto: platform,
      secrets: secrets,
      readState: _macStatus,
      dispatch: (intent) => _engine!.handle(intent.action, intent.arguments),
      onRevoked: _revoked,
      openWire: openWire,
      issueRoom: issueRoom,
    );
    link.addListener(_update);
    platform.listen((call) async {
      if (call.method == 'wake') link.tick(push: true);
      if (call.method == 'open') _open();
    });
    WidgetsBinding.instance.addObserver(this);
    if (phone) {
      unawaited(
        platform
            .ready()
            .then((open) {
              if (open) _open();
            })
            .catchError((Object _) {}),
      );
    }
  }

  final SecretStore _secrets;
  final WatchSide side;
  final WatchPlatform platform;
  final Future<bool> Function() _cloudAvailable;
  late final WatchLink link;
  WatchEngine? _engine;
  WatchEngine? get engine => _engine;
  bool get phone => side == WatchSide.phone;
  bool _unlocked = false;
  int _resets = 0;
  bool get unlocked => _unlocked && _resets == 0;
  bool _disposed = false;
  bool _activity = false;
  bool _openRequested = false;
  bool _background = false;
  String? _partition, _bound, _cloudRoom;
  WatchPauses? _pauses;
  Future<void>? _pauseLoad;
  bool _pausesReady = false;
  bool pauseError = false;
  bool stored = false;
  bool loading = false;
  String? error;
  VoidCallback? _openView;
  bool _visible = false;
  bool _approvals = false;
  bool get approvals => phone && _approvals;

  void showApprovals(bool value) {
    if (!phone || _disposed) return;
    _approvals = value;
    if (!visible) return;
    if (value && !_background && link.paired) link.checkStatus();
    _emit();
  }

  bool get visible => _visible;
  set visible(bool value) {
    if (_visible == value) return;
    _visible = value;
    // A manual open can win the race with the post-frame notification tap.
    if (value) _openRequested = false;
    if (!value) _approvals = false;
    if (phone) unawaited(platform.viewing(value).catchError((Object _) {}));
  }

  int _revision = 0;
  bool get canConfigure =>
      !phone &&
      link.paired &&
      unlocked &&
      _pausesReady &&
      _engine!.ledger.ready;
  WatchJson? get status => phone ? link.remote : _engine!.snapshot();

  set openView(VoidCallback callback) {
    _openView = callback;
    if (_openRequested) _open();
  }

  void _open() {
    if (_disposed || !phone) return;
    if (visible) {
      showApprovals(true);
      return;
    }
    _openRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_openRequested || _disposed || visible || _openView == null) return;
      _openRequested = false;
      _openView!();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  WatchJson _macStatus() {
    final engine = _engine!;
    final state = engine.snapshot();
    // During Keychain restore a missing history is not an empty history.
    if (!engine.ledger.ready) {
      state.remove('log');
      if (error == 'ledger') state['error'] = 'ledger';
    }
    return state;
  }

  void _changed({bool alert = false, bool reset = false}) {
    if (_disposed) return;
    final active = _engine!.armed;
    if (_activity != active) {
      _activity = active;
      unawaited(platform.active(active).catchError((Object _) {}));
    }
    if (reset) link.invalidate();
    link.publish(alert: alert);
    _emit();
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  void _update() {
    if (link.paired) {
      _cloudRoom = link.alertRoom;
      stored = true;
      if (!phone && _bound != link.room) unawaited(restoreLedger());
    } else if (link.error == 'pair') {
      stored = true;
    }
    _emit();
  }

  Future<void> restoreLedger() async {
    final room = link.room;
    if (_disposed || phone || !link.paired || room == null || _engine!.armed) {
      return;
    }
    _bound = room;
    error = null;
    try {
      await _engine!.ledger.bind(room);
      if (_disposed || _bound != room) return;
      link.publish();
      _emit();
    } on Object {
      if (_disposed || _bound != room) return;
      error = 'ledger';
      link.publish();
      _emit();
    }
  }

  void _revoked() {
    error = null;
    final room = _cloudRoom;
    _cloudRoom = null;
    if (room != null) {
      unawaited(
        platform.alerts(room, enabled: false).catchError((Object _) => false),
      );
    }
    _revision++;
    _engine?.reset();
    _bound = null;
    stored = false;
    loading = false;
    unawaited(
      _engine?.ledger.bind(null, erase: true).catchError((Object _) {}),
    );
    _emit();
  }

  Future<void> restorePauses() async {
    if (phone || _partition == null || _disposed || _pausesReady) return;
    final partition = _partition!;
    final pauses = _pauses = WatchPauses(_secrets, partition);
    try {
      final ids = await pauses.load();
      if (_disposed || pauses != _pauses) return;
      pauseError = false;
      _pausesReady = true;
      _engine!.restorePauses(ids);
    } on Object {
      if (!_disposed && pauses == _pauses) {
        pauseError = true;
        _emit();
      }
    }
  }

  /// Runs before the MCP bridge creates or borrows a session, including
  /// hosts with remembered client consent from an earlier app launch.
  Future<bool> mcpAllowed(HostId host) async {
    final partition = _partition;
    if (partition == null || _disposed || phone || _resets != 0) return false;
    await _pauseLoad;
    return !_disposed &&
        _resets == 0 &&
        partition == _partition &&
        _pausesReady &&
        !_engine!.paused.containsKey(host);
  }

  /// Startup only reconnects a paired control link. Reboot never restores
  /// execution permissions, SSH keys, queued approvals or timers.
  void vault({required String? partition, required bool unlocked}) {
    if (phone || _disposed) return;
    final old = _partition;
    _partition = partition;
    _unlocked = unlocked && partition != null;
    if (old != partition) {
      _pausesReady = false;
      _pauses = null;
      pauseError = false;
      // Do not display the previous vault's host IDs or names if the
      // new vault's Keychain lookup is delayed or unavailable.
      if (old != null) _engine!.restorePauses({});
      _pauseLoad = restorePauses();
    }
    if (old != null && old != partition) {
      unawaited(
        forget().catchError((Object _) {
          error = 'pair';
          _emit();
        }),
      );
      return;
    }
    if (!_unlocked) {
      _cancelInvitation();
      _engine!.vaultLocked();
    }
    if (partition != null && old != partition) {
      unawaited(loadPair());
    }
    _emit();
  }

  void _cancelInvitation() {
    // A CloudKit availability check can complete after a lock and quick
    // unlock, before the link has even begun the relay preflight.
    if (!loading && !link.paired) _revision++;
    if (link.offering) link.lock(erase: true);
  }

  void locked() {
    _unlocked = false;
    if (!phone) {
      _cancelInvitation();
      _engine!.vaultLocked();
    }
    _emit();
  }

  Future<void> loadPair({bool authenticate = false}) async {
    if (_disposed || loading || link.paired || link.pairing) return;
    final revision = ++_revision;
    loading = true;
    error = null;
    _emit();
    try {
      final exists = await link.hasPair();
      if (_disposed || revision != _revision) return;
      stored = exists;
      if (!exists || phone && !authenticate) return;
      if (phone && (!visible || _background) || !phone && _partition == null) {
        return;
      }
      final connected = await link.unlock(
        partition: phone ? 'phone' : _partition!,
      );
      if (!connected && revision == _revision) {
        error = phone ? 'biometry' : 'pair';
      }
    } on Object {
      if (revision == _revision) error = phone ? 'biometry' : 'pair';
    } finally {
      if (revision == _revision) {
        loading = false;
        _emit();
      }
    }
  }

  Future<void> invite({
    String? relay,
    String? relayKey,
    bool worker = false,
    bool relayAlerts = false,
  }) async {
    final revision = _revision;
    if (phone || !unlocked || !visible || stored || loading || link.revoking) {
      throw const WatchException('scope');
    }
    if ((relay == null || relayAlerts) &&
        !await _cloudAvailable().timeout(
          const Duration(seconds: 10),
          onTimeout: () => false,
        )) {
      throw const WatchException('cloud');
    }
    if (revision != _revision || !visible || !unlocked) {
      throw const WatchException('stale');
    }
    await link.invite(
      _partition!,
      relay: relay,
      relayKey: relayKey,
      worker: worker,
      relayAlerts: relayAlerts,
    );
    if ((!unlocked || !visible) && link.pairing) link.lock(erase: true);
  }

  Future<void> pair(WatchInvitation invitation, String reason) async {
    if (!phone || stored || !visible || _background) {
      throw const WatchException('scope');
    }
    final revision = _revision;
    if (invitation.route.cloud && !await _cloudAvailable()) {
      throw const WatchException('cloud');
    }
    if (!visible || _background || revision != _revision) {
      throw const WatchException('stale');
    }
    await link.join(invitation, reason);
  }

  Future<void> testAlerts() async {
    if (phone || !visible || !unlocked || _disposed || !link.paired) {
      throw const WatchException('scope');
    }
    await link.testAlerts();
  }

  Future<bool> changeAlerts(
    String room, {
    required bool enabled,
    required String body,
  }) async {
    if (!phone ||
        !visible ||
        _background ||
        _disposed ||
        room != link.alertRoom) {
      throw const WatchException('scope');
    }
    final saved = await platform.alerts(room, enabled: enabled, body: body);
    // The permission prompt can outlive the route. A locked phone keeps its
    // subscription. An old approval must not resubscribe a revoked pairing.
    if (enabled && saved && _cloudRoom != room) {
      await platform.alerts(room, enabled: false);
      return false;
    }
    return saved;
  }

  Future<void> request(
    WatchAction action,
    WatchJson args,
    String reason,
  ) async {
    if (!phone || !visible || _background) throw const WatchException('scope');
    await link.request(action, args, reason);
  }

  Future<void> forget({bool local = false}) async {
    try {
      await link.forget(erase: !local);
    } on Object {
      stored = true;
      error = 'pair';
      _emit();
      throw const WatchException('pair');
    }
  }

  /// A reset revokes even a retained connection. End it before contacting
  /// other sync providers or waiting for a backup. A failed reset must not
  /// automatically restart the watch or drop the user's existing host pauses.
  Future<T> duringVaultReset<T>(Future<T> Function() reset) async {
    if (phone || _disposed) return reset();
    _resets++;
    try {
      if (_resets == 1) {
        // Invalidate a pending invitation without abandoning a pair lookup.
        if (!loading) _revision++;
        if (link.offering) link.lock(erase: true);
        _engine!.stop(outcome: WatchOutcome.changed);
        _emit();
      }
      return await reset();
    } finally {
      _resets--;
      if (_resets == 0) _emit();
    }
  }

  Future<void> clearVault() async {
    if (phone) return;
    if (stored || link.paired || link.pairing || loading) await forget();
    final pauses = _pauses;
    if (pauses != null) {
      await pauses.clear();
      if (!_disposed && _pauses == pauses) _engine!.restorePauses({});
    }
  }

  Future<void> endForQuit() async {
    final engine = _engine;
    if (engine == null) return;
    engine.stop();
    await _pauses?.settled.timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
    try {
      await engine.ledger.settled
          .then((_) => link.flush())
          .timeout(const Duration(seconds: 2));
    } on Object {
      // An offline phone will expire the old state. Quitting never waits
      // indefinitely on a notification or a Keychain operation.
    }
  }

  void hide() {
    if (_disposed) return;
    visible = false;
    if (phone || !link.paired && !loading) seal();
  }

  void seal() {
    _revision++;
    loading = false;
    if (phone || !link.paired) link.lock(erase: !phone && link.pairing);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.resumed) {
      _background = false;
      if (phone && visible) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_disposed && visible && !_background) {
            unawaited(platform.viewing(true).catchError((Object _) {}));
          }
        });
        WidgetsBinding.instance.scheduleFrame();
      }
      _engine?.tick();
      link.tick(push: true);
    } else if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _background = true;
      if (phone) seal();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    WidgetsBinding.instance.removeObserver(this);
    platform.listen(null);
    visible = false;
    if (_activity) unawaited(platform.active(false).catchError((Object _) {}));
    link.removeListener(_update);
    _engine?.dispose();
    link.dispose();
    super.dispose();
  }
}
