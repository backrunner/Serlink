import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../platform/secret_store.dart';
import '../data/watch_official_relay.dart';
import '../data/watch_wire.dart';
import '../domain/watch_protocol.dart';
import 'watch_tunnel.dart';

/// One Mac and one explicitly paired phone. The phone only ever has a
/// rendering of Mac state. All authority, timers, and decisions live on Mac.
class WatchLink extends ChangeNotifier {
  WatchLink({
    required this.side,
    required this.crypto,
    required this.secrets,
    required this.readState,
    required this.dispatch,
    required this.onRevoked,
    this.openWire = openWatchWire,
    this.issueRoom = requestOfficialWatchRoom,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final WatchSide side;
  final WatchSigner crypto;
  final SecretStore secrets;
  final WatchWireFactory openWire;
  final WatchRoomIssuer issueRoom;
  final WatchJson Function() readState;
  final void Function(WatchIntent intent) dispatch;
  final VoidCallback onRevoked;
  final DateTime Function() _now;
  final _gate = WatchIntentGate();
  WatchTunnel? _tunnel;

  WatchTunnel openTunnel(String id) {
    final wire = _wire;
    if (!online || wire is! LiveWatchWire || _tunnel?.live == true) {
      throw const WatchException('offline');
    }
    _tunnel?.close();
    return _tunnel = WatchTunnel(id, _pair!, wire, _now);
  }

  final _boot = watchId();
  SecretRef get _ref => SecretRef('serlink.watch.pair.1.${side.name}');
  SecretProtection get _protection => side == WatchSide.mac
      ? SecretProtection.deviceLocal
      : SecretProtection.biometricCurrentSet;
  int _revision = 0;
  WatchOffer? _offer;
  WatchWire? _checking;
  bool _offering = false;
  bool get offering => _offering || pairing;
  WatchCandidate? _candidate;
  WatchInvitation? _invitation;
  WatchPair? _pair;
  String _partition = '';
  WatchWire? _wire;
  StreamSubscription<List<int>>? _listener;
  Timer? _ticker;
  Timer? _publishTimer;
  bool _disposed = false;
  bool _saving = false;
  bool _revoking = false;
  bool get revoking => _revoking;
  String? _disconnect;
  bool _publishing = false;
  Completer<void>? _flushed;
  bool _changed = false;
  bool _notifyPhone = false;
  String? _reminder;
  bool _checkingStatus = false;
  bool _hasReview = false;
  DateTime? _lastCheck;
  Object? _stateSocket;
  Object? _probeSocket;
  Future<void> _storage = Future.value();
  int _inflight = 0;
  String? _echo;
  int? _echoIssued;
  String? _probe;
  String? _remoteBoot;
  String? _remoteEpoch;
  int _lastSequence = -1;
  int _sequence = 0;
  WatchJson? _ack;
  DateTime? _lastPing;
  DateTime? _lastPoll;
  DateTime? _lastSeen;
  DateTime? _waitingSince;
  String? _waiting;
  String? _uncertain;
  WatchJson? _remote;
  String? _error;
  String? get error => _error;
  bool get paired => _pair != null;
  bool get pairing => _invitation != null;
  bool get waiting => _waiting != null;
  bool get signing => waiting && _waitingSince == null;
  bool get realtime => _wire?.realtime ?? false;
  WatchAlerts? get _alerts => switch (_wire) {
    WatchAlertWire(:final alerts) => alerts,
    _ => null,
  };

  bool get alertDelayed {
    if (side == WatchSide.phone) return _remote?['alertDelayed'] == true;
    return _alerts?.delayed ?? false;
  }

  bool get canTestAlerts =>
      paired && side == WatchSide.mac && _alerts?.canTest == true;

  Future<void> testAlerts() async {
    if (!canTestAlerts || readState()['review'] != null) {
      throw const WatchException('busy');
    }
    final pair = _pair;
    try {
      await _alerts!.test();
    } finally {
      if (pair == _pair) {
        publish();
        _emit();
      }
    }
  }

  bool get checkingStatus => _checkingStatus;
  bool get currentStatus => online && !checkingStatus && _error != 'offline';

  // Wait for a reply to a live challenge. A cached state or an old push
  // is never evidence that the approval list is empty.
  void checkStatus() {
    if (side != WatchSide.phone || !paired || waiting) return;
    final now = _now();
    if (_lastCheck != null &&
        watchFresh(
          _lastCheck!.millisecondsSinceEpoch,
          now,
          const Duration(seconds: 2),
        )) {
      return;
    }
    _lastCheck = now;
    // An unanswered heartbeat may predate this user-initiated check.
    // Further retries can keep using the new challenge on a slow network.
    if (!_checkingStatus) _probe = null;
    _checkingStatus = true;
    _lastPing = null;
    tick(push: true, probe: true);
    _emit();
  }

  bool get _sameSocket {
    final wire = _wire;
    return side != WatchSide.phone ||
        wire is! LiveWatchWire ||
        _stateSocket != null && identical(_stateSocket, wire.connection);
  }

  DateTime? get lastSeen => _lastSeen;
  bool get online =>
      paired &&
      _sameSocket &&
      _lastSeen != null &&
      watchFresh(
        _lastSeen!.millisecondsSinceEpoch,
        _now(),
        const Duration(seconds: 45),
      );
  WatchJson? get remote => _remote;
  String? get qr => _offer?.invitation.qr;
  String? get comparison => _candidate?.code;
  String? get room => _pair?.route.room;
  String? get alertRoom => _pair?.route.alertRoom;
  WatchRoute? get _route => _pair?.route ?? _invitation?.route;
  bool get worker => _route?.worker ?? false;
  bool get official => _route?.official ?? false;
  String? get relay => _route?.relay;
  DateTime? get invitationEnd => _invitation == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(_invitation!.issued)
            .add(watchInvitationLifetime);

  Future<void> _store(Future<void> Function() operation) {
    final next = _storage.then((_) => operation());
    _storage = next.catchError((Object _) {});
    return next;
  }

  Future<bool> hasPair() async {
    await _storage;
    return secrets.contains(_ref, protection: _protection);
  }

  Future<bool> unlock({String partition = 'phone'}) async {
    if (paired || pairing || _disposed || _revoking) return false;
    final revision = ++_revision;
    await _storage;
    if (revision != _revision) return false;
    final bytes = await secrets.read(_ref, protection: _protection);
    if (bytes == null || revision != _revision) return false;
    final pair = WatchPair.restore(bytes, side, partition);
    _pair = pair;
    _partition = partition;
    _connect(pair.route);
    return true;
  }

  Future<void> invite(
    String partition, {
    String? relay,
    String? relayKey,
    bool worker = false,
    bool relayAlerts = false,
  }) async {
    if (side != WatchSide.mac ||
        partition.isEmpty ||
        _revoking ||
        paired ||
        offering ||
        _disposed) {
      throw const WatchException('pair');
    }
    final revision = ++_revision;
    _offering = true;
    try {
      final String room;
      String? macTicket, phoneTicket;
      if (relay == WatchRoute.officialRelay) {
        if (!worker || relayKey != null) throw const WatchException('relay');
        final issued = await issueRoom();
        if (revision != _revision) return;
        room = issued.room;
        macTicket = issued.mac;
        phoneTicket = issued.phone;
      } else {
        room = watchId(24);
        if (relay != null) {
          macTicket = await WatchRoute.ticketFor(
            relayKey ?? '',
            room,
            workerSide: worker ? WatchSide.mac : null,
          );
          if (worker) {
            phoneTicket = await WatchRoute.ticketFor(
              relayKey ?? '',
              room,
              workerSide: WatchSide.phone,
            );
          }
        }
      }
      final route = WatchRoute(
        room: room,
        relay: relay,
        worker: worker,
        relayAlertRoom: relayAlerts ? watchId(24) : null,
        ticket: macTicket,
      );
      if (revision != _revision) return;
      // Never show a code until the actual endpoint accepts this room.
      // Keep that socket so a probe cannot block the real connection.
      if (!route.cloud) {
        final wire = _checking = openWire(route, side);
        try {
          await wire.refresh().timeout(const Duration(seconds: 12));
          if (wire is LiveWatchWire && wire.connection == null) {
            throw const WatchException('relay');
          }
        } on Object {
          if (revision != _revision) return;
          throw WatchException(
            route.official ? 'officialRelay' : 'relayConnect',
          );
        }
      }
      if (revision != _revision) return;
      final offer = await WatchOffer.create(
        route,
        _now(),
        phoneTicket: phoneTicket,
      );
      if (revision != _revision) {
        offer.close();
        return;
      }
      _partition = partition;
      _offer = offer;
      _invitation = offer.invitation;
      final checked = _checking;
      _checking = null;
      _connect(route, checked: checked);
    } finally {
      if (revision == _revision) {
        _offering = false;
        unawaited(_checking?.close().catchError((Object _) {}));
        _checking = null;
      }
    }
  }

  Future<void> join(WatchInvitation invitation, String reason) async {
    if (side != WatchSide.phone ||
        paired ||
        pairing ||
        _disposed ||
        !invitation.active(_now())) {
      throw const WatchException('invitation');
    }
    final revision = ++_revision;
    final key = await crypto.generate();
    if (revision != _revision || !invitation.active(_now())) {
      throw const WatchException('invitation');
    }
    final candidate = await WatchCandidate.scan(
      invitation,
      publicKey: key.publicKey,
      keyHandle: key.handle,
      crypto: crypto,
      reason: reason,
    );
    if (revision != _revision || !invitation.active(_now())) {
      candidate.pair.close();
      throw const WatchException('invitation');
    }
    _partition = 'phone';
    _invitation = invitation;
    _candidate = candidate;
    _connect(invitation.route);
  }

  Future<void> confirm() async {
    if (side != WatchSide.mac ||
        _saving ||
        _candidate == null ||
        _invitation?.active(_now()) != true) {
      throw const WatchException('invitation');
    }
    await _saveCandidate();
    publish();
  }

  Future<void> _saveCandidate() async {
    final revision = _revision;
    final pending = _candidate!;
    _saving = true;
    try {
      await _store(() async {
        final data = await pending.pair.serialize(_partition);
        if (revision != _revision) return;
        await secrets.write(_ref, data, protection: _protection);
        // Check existence without reading the biometric-protected value.
        if (!await secrets.contains(_ref, protection: _protection)) {
          throw const WatchException('pair');
        }
        if (revision != _revision || _invitation?.active(_now()) != true) {
          await _deletePair();
          throw const WatchException('invitation');
        }
      });
      if (revision != _revision) return;
      _candidate = null;
      _pair = pending.pair;
      _offer?.close();
      _offer = null;
      _invitation = null;
      _lastPing = null;
      _error = null;
      _gate.reset();
    } finally {
      if (revision == _revision) _saving = false;
    }
    _emit();
  }

  void _connect(WatchRoute route, {WatchWire? checked}) {
    _error = null;
    final wire = checked ?? openWire(route, side);
    _wire = wire;
    _listener = wire.incoming.listen((frame) {
      if (!identical(_wire, wire) ||
          frame.isEmpty ||
          frame.length > watchMaxFrame ||
          _inflight >= 6) {
        return;
      }
      if (frame.first == 2) {
        _tunnel?.receive(frame.sublist(1));
        return;
      }
      _inflight++;
      unawaited(
        _receive(
              frame,
              _revision,
              wire is LiveWatchWire ? wire.connection : null,
            )
            .catchError((Object _) {
              // Invalid or stale traffic is not a user decision. Never surface
              // peer-controlled error text or abort the local approval dialog.
            })
            .whenComplete(() => _inflight--),
      );
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    tick();
    _emit();
  }

  void tick({bool push = false, bool probe = false}) {
    final wire = _wire;
    if (wire == null) return;
    final now = _now();
    if (_invitation?.active(now) == false) {
      lock();
      _error = 'invitation';
      _emit();
      return;
    }
    bool due(DateTime? last, int seconds) =>
        last == null ||
        !watchFresh(
          last.millisecondsSinceEpoch,
          now,
          Duration(seconds: seconds),
        );
    // A locked phone can miss the wake entirely. Poll the return slot
    // promptly while its user still has time to review a live request.
    final idleMac = side == WatchSide.mac && !online && paired && !_hasReview;
    if (push || due(_lastPoll, idleMac ? 20 : 2)) {
      _lastPoll = now;
      unawaited(
        wire.refresh().timeout(const Duration(seconds: 12)).catchError((
          Object _,
        ) {
          if (identical(wire, _wire)) _fail('offline');
        }),
      );
    }
    if (_waitingSince != null && due(_waitingSince, 30)) {
      _uncertain = _waiting;
      _waiting = null;
      _waitingSince = null;
      _error = 'unknown';
      _emit();
    }
    final socket = wire is LiveWatchWire ? wire.connection : null;
    final reconnected =
        socket != null &&
        !identical(socket, _stateSocket) &&
        !identical(socket, _probeSocket);
    if (side == WatchSide.phone &&
        !waiting &&
        !_saving &&
        (reconnected ||
            due(_lastPing, _checkingStatus || !online ? 5 : 15) ||
            probe && due(_lastPing, 2))) {
      _lastPing = now;
      unawaited(
        _ping(wire).catchError((Object _) {
          if (identical(_wire, wire)) _fail('offline');
        }),
      );
    }
    if (pairing || waiting || _lastSeen != null && due(_lastSeen, 45)) _emit();
  }

  Future<void> _ping(WatchWire wire) async {
    if (_candidate case final candidate?) {
      await wire.send([0, ...utf8.encode(jsonEncode(candidate.join))]);
    } else if (_pair case final pair?) {
      // Only a reply to a challenge sent on this connection can establish
      // its status. The relay may deliver an old frame after reconnecting.
      Object? socket;
      if (wire is LiveWatchWire) {
        await wire.refresh();
        if (!identical(_wire, wire) || waiting) return;
        socket = wire.connection;
        if (socket == null) throw const WatchException('offline');
        if (!identical(socket, _probeSocket)) _probe = null;
        _probeSocket = socket;
      }
      // Reuse the challenge until answered. A slow CloudKit round-trip
      // must not make the expected answer obsolete every five seconds.
      final nonce = _probe ??= watchId();
      final frame = await pair.seal({
        'type': 'ping',
        'nonce': nonce,
        'issued': _now().millisecondsSinceEpoch,
      });
      if (!identical(_wire, wire) || waiting || _probe != nonce) return;
      if (wire is LiveWatchWire) {
        wire.sendLive(socket!, [1, ...frame]);
      } else {
        await wire.send([1, ...frame]);
      }
    }
  }

  Future<void> _receive(List<int> frame, int revision, Object? socket) async {
    if (frame.first == 0 && side == WatchSide.mac && frame.length <= 1024) {
      if (paired) {
        // A phone can miss the first welcome, e.g. while reconnecting.
        if (_echo == null) publish();
        return;
      }
      if (_candidate != null || _offer == null) return;
      final join = watchJson(jsonDecode(utf8.decode(frame.sublist(1))));
      final candidate = await _offer!.accept(join, _now(), crypto);
      if (revision != _revision || _candidate != null || _offer == null) {
        candidate.pair.close();
        return;
      }
      _candidate = candidate;
      _emit();
      return;
    }
    final pair = _pair ?? (side == WatchSide.phone ? _candidate?.pair : null);
    if (frame.first != 1 || pair == null) return;
    final data = await pair.open(frame.sublist(1));
    if (revision != _revision) return;
    if (side == WatchSide.phone) {
      final wire = _wire;
      if (wire is LiveWatchWire &&
          (socket == null || !identical(wire.connection, socket))) {
        return;
      }
      if (data['type'] == 'revoked' &&
          _disconnect != null &&
          data['id'] == _disconnect &&
          watchFresh(watchInt(data['issued']), _now(), watchIntentLifetime)) {
        try {
          await forget();
        } on Object {
          _fail('pair');
        }
        return;
      }
      if (data['type'] != 'state' ||
          !watchFresh(
            watchInt(data['issued']),
            _now(),
            const Duration(seconds: 45),
          )) {
        return;
      }
      if (!paired) {
        if (_saving || _invitation?.active(_now()) != true) return;
        try {
          await _saveCandidate();
        } on Object {
          if (revision == _revision) _fail('biometry');
          return;
        }
        tick();
        return;
      }
      final boot = watchString(data['boot']);
      final sequence = watchInt(data['seq']);
      final answered =
          _probe != null &&
          data['echo'] == _probe &&
          identical(socket, _probeSocket);
      if ((boot != _remoteBoot || !_sameSocket) && !answered) return;
      if (boot == _remoteBoot && sequence <= _lastSequence) return;
      if (answered) {
        _checkingStatus = false;
        _stateSocket = socket;
        _probe = null;
        _probeSocket = null;
        _echo = data['echo'] as String;
      } else if (data['echo'] != _echo || _echo == null) {
        return;
      }
      _remoteBoot = boot;
      _lastSequence = sequence;
      _remoteEpoch = watchString(data['epoch']);
      _remote = watchJson(data['status']);
      _lastSeen = _now();
      if (_error == 'offline') _error = null;
      final ack = _ack = data['ack'] as WatchJson?;
      final pending = _waiting ?? _uncertain;
      if (pending != null &&
          ack != null &&
          (ack['id'] == pending || ack['rejected'] == pending)) {
        _waiting = _uncertain = null;
        _waitingSince = null;
        _error = ack['id'] == pending ? ack['error'] as String? : 'stale';
      }
      _emit();
      return;
    }

    if (data['type'] == 'ping') {
      if (!watchFresh(
        watchInt(data['issued']),
        _now(),
        const Duration(seconds: 40),
      )) {
        return;
      }
      final nonce = watchString(data['nonce']);
      final issued = watchInt(data['issued']);
      // The phone reuses its challenge until it sees a reply. A later ping
      // asking for the same reply can follow a lost or failed state write.
      // Never refresh presence from an exact replay of that ping.
      if (nonce == _echo && _echoIssued != null && issued <= _echoIssued!) {
        return;
      }
      _echo = nonce;
      _echoIssued = issued;
      _lastSeen = _now();
      _error = null;
      publish();
      _emit();
      return;
    }
    if (data['type'] != 'intent') return;
    final intent = await _gate.consume(pair, crypto, data, _now);
    if (revision != _revision) return;
    _lastSeen = _now();
    // Two valid signatures can arrive out of order after an ambiguous
    // timeout. Only one command can spend a given receipt. Preserve the
    // accepted receipt so a late frame cannot obscure a successful result.
    if (!intent.action.interrupts && intent.previous != _ack?['id']) {
      _ack = {...?_ack, 'rejected': intent.id};
      publish();
      _emit();
      return;
    }
    if (intent.action == WatchAction.disconnect) {
      await _revokeFromPhone(pair, intent.id);
      return;
    }
    try {
      dispatch(intent);
      _ack = {'id': intent.id};
    } on WatchException catch (error) {
      _ack = {'id': intent.id, 'error': error.code};
    } on Object {
      _ack = {'id': intent.id, 'error': 'rejected'};
    }
    publish();
    _emit();
  }

  // Detach the transport synchronously, before any storage or network wait.
  // Only the final acknowledgement can use it, and only after the Mac
  // pairing has actually been deleted. The phone then erases both slots.
  Future<void> _revokeFromPhone(WatchPair pair, String id) async {
    final wire = _wire!;
    _revoking = true;
    _wire = null;
    _pair = null;
    final deletion = forget(erase: false);
    var removed = false;
    try {
      await deletion;
      removed = true;
      final receipt = await pair.seal({
        'type': 'revoked',
        'id': id,
        'issued': _now().millisecondsSinceEpoch,
      });
      await wire.send([1, ...receipt]).timeout(const Duration(seconds: 15));
    } on Object {
      if (!removed) _error = 'pair';
    } finally {
      pair.close();
      unawaited(
        wire
            .close(erase: removed && pair.route.relayAlertRoom != null)
            .catchError((Object _) {}),
      );
      _revoking = false;
      _emit();
    }
  }

  Future<void> request(
    WatchAction action,
    WatchJson arguments,
    String reason,
  ) async {
    final pair = _pair;
    final epoch = _remoteEpoch;
    if (side != WatchSide.phone ||
        pair == null ||
        !online ||
        !action.interrupts && !currentStatus ||
        epoch == null) {
      throw const WatchException('offline');
    }
    if (waiting && !action.interrupts) {
      throw const WatchException('busy');
    }
    final previous = _ack?['id'] as String?;
    final id = watchId();
    _waiting = id;
    _uncertain = null;
    if (action == WatchAction.disconnect) _disconnect = id;
    _waitingSince = null;
    _error = null;
    _emit();
    void checkPending() {
      if (_waiting != id ||
          _pair != pair ||
          _remoteEpoch != epoch ||
          !online ||
          !action.interrupts && _ack?['id'] != previous) {
        throw const WatchException('stale');
      }
    }

    try {
      final signed = await WatchIntent.sign(
        pair: pair,
        crypto: crypto,
        epoch: epoch,
        previous: previous,
        action: action,
        arguments: arguments,
        now: _now(),
        reason: reason,
        id: id,
      );
      checkPending();
      final frame = await pair.seal(signed);
      checkPending();
      _waitingSince = _now();
      _emit();
      try {
        await _wire!.send([1, ...frame]).timeout(const Duration(seconds: 15));
      } on Object {
        // The write may have reached the Mac. Keep the receipt slot open
        // and never retry an action automatically.
        if (_waiting == id) _fail('unknown');
      }
    } on Object {
      if (_waiting == id) {
        _waiting = null;
        if (_disconnect == id) _disconnect = null;
        _waitingSince = null;
        _emit();
      }
      rethrow;
    }
  }

  void invalidate() {
    _gate.reset();
    publish();
  }

  void remind(String id) {
    if (side != WatchSide.mac || !paired || alertRoom == null || online) return;
    _reminder = id;
    publish();
  }

  /// Coalesce output; never publish an old snapshot after a newer one.
  void publish({bool alert = false}) {
    if (side != WatchSide.mac || !paired) return;
    _changed = true;
    _notifyPhone |= alert;
    if (_publishing || _publishTimer != null) return;
    _publishTimer = Timer(Duration(milliseconds: realtime ? 60 : 250), () {
      _publishTimer = null;
      unawaited(_publish());
    });
  }

  Future<void> flush() async {
    if (!paired || side != WatchSide.mac) return;
    final completion = _flushed ??= Completer<void>();
    _changed = true;
    if (!_publishing) {
      _publishTimer?.cancel();
      _publishTimer = null;
      unawaited(_publish());
    }
    await completion.future;
  }

  void _finishPublish() {
    _flushed?.complete();
    _flushed = null;
  }

  Future<void> _publish() async {
    final pair = _pair;
    final wire = _wire;
    if (pair == null || wire == null) return;
    final alert = _notifyPhone;
    final reminder = _reminder;
    _reminder = null;
    _notifyPhone = _changed = false;
    _publishing = true;
    try {
      final status = readState();
      _hasReview = status['review'] != null;
      if (!_hasReview && pair.route.relayAlertRoom != null) {
        _alerts?.discardQueued();
      }
      final frame = await pair.seal({
        'type': 'state',
        'seq': ++_sequence,
        'boot': _boot,
        'issued': _now().millisecondsSinceEpoch,
        'echo': _echo,
        'epoch': _gate.epoch,
        'ack': _ack,
        'status': alertDelayed ? {...status, 'alertDelayed': true} : status,
      });
      if (pair != _pair) return;
      // A relay alert is only a hint to fetch a pending review. Don't wake
      // a locked phone for a routine status update or a withdrawn prompt.
      final current = (alert || reminder != null)
          ? readState()['review'] as WatchJson?
          : null;
      final wake =
          alert && pair.route.cloud ||
          current != null &&
              current['id'] == (status['review'] as WatchJson?)?['id'] &&
              (alert && pair.route.relayAlertRoom != null ||
                  reminder != null && reminder == current['id'] && !online);
      await wire
          .send([1, ...frame], alert: wake)
          .timeout(const Duration(seconds: 15));
    } on Object {
      if (pair == _pair) _fail('offline');
    } finally {
      _publishing = false;
      if (_changed) {
        publish();
      } else {
        _finishPublish();
      }
    }
  }

  void _fail(String code) {
    _error = code;
    _emit();
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// Synchronous fence before closing any asynchronous transport or storage.
  void lock({bool erase = false}) {
    _tunnel?.close();
    _tunnel = null;
    _revision++;
    _gate.reset();
    _ticker?.cancel();
    _publishTimer?.cancel();
    _publishTimer = null;
    _notifyPhone = _changed = _saving = _checkingStatus = false;
    _reminder = null;
    _stateSocket = _probeSocket = null;
    _lastCheck = null;
    _hasReview = false;
    _finishPublish();
    unawaited(_listener?.cancel());
    unawaited(_wire?.close(erase: erase).catchError((Object _) {}));
    _wire = null;
    _offering = false;
    unawaited(_checking?.close().catchError((Object _) {}));
    _checking = null;
    _offer?.close();
    _offer = null;
    _candidate?.pair.close();
    _candidate = null;
    _invitation = null;
    _pair?.close();
    _pair = null;
    _probe = _echo = _remoteBoot = _remoteEpoch = _waiting = _disconnect = null;
    _uncertain = null;
    _waitingSince = _lastSeen = _lastPing = _lastPoll = null;
    _remote = _ack = null;
    _echoIssued = null;
    _lastSequence = -1;
    _error = null;
    _emit();
  }

  Future<void> _deletePair() async {
    await secrets.delete(_ref);
    // A successful platform call must also remove any older Keychain entry
    // reachable by the compatibility lookup. Never acknowledge a partial erase.
    if (await secrets.contains(_ref, protection: _protection)) {
      throw const WatchException('pair');
    }
  }

  Future<void> forget({bool erase = true}) {
    lock(erase: erase);
    onRevoked();
    return _store(_deletePair).catchError((Object _) {
      _fail('pair');
      throw const WatchException('pair');
    });
  }

  @override
  void dispose() {
    _disposed = true;
    lock();
    super.dispose();
  }
}
