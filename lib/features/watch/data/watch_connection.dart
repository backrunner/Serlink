import 'dart:async';
import 'dart:convert';

import '../../../core/ids/entity_id.dart';
import '../../../core/security/secret_bytes.dart';
import '../../hosts/application/host_repository.dart';
import '../../identities/application/identity_repository.dart';
import '../../identities/domain/identity.dart';
import '../../identities/domain/identity_secret.dart';
import '../../snippets/application/snippet_repository.dart';
import '../../ssh/application/connection_profile_resolver.dart';
import '../../ssh/application/known_host_repository.dart';
import '../../ssh/application/ssh_session_service.dart';
import '../../ssh/data/dartssh2_ssh_session_service.dart';
import '../../ssh/domain/connection_profile.dart';
import '../../vault/application/vault_record_repository.dart';
import '../../vault/application/vault_service.dart';
import '../domain/watch_plan.dart';
import '../domain/watch_protocol.dart';

abstract interface class WatchConnection {
  String get username;
  Set<VaultRecordId> get dependencies;
  Future<SshManagedConnection> acquire(void Function() validate);
  void close();
}

typedef WatchConnect = Future<WatchConnection?> Function(
  WatchPlan plan,
  void Function() validate,
  Future<void> cancelled,
);

/// Used only during local setup while unlocked. No closure retained by
/// WatchSshConnection points back to a vault service or a credential resolver.
class WatchEnrollment {
  WatchEnrollment({
    required this.hosts,
    required this.pins,
    required this.identities,
    required this.snippets,
    required this.vault,
    required this.records,
    required this.resolver,
  });

  final HostRepository hosts;
  final KnownHostRepository pins;
  final IdentityRepository identities;
  final SnippetRepository snippets;
  final VaultService vault;
  final VaultRecordRepository records;
  final ConnectionProfileResolver resolver;

  Future<WatchConnection?> prepare(
    WatchPlan plan,
    void Function() validate,
    Future<void> cancelled,
  ) async {
    validate();
    final target = plan.host;
    final host = await hosts.read(target.id);
    final pin = await pins.read(target.id);
    if (host == null ||
        watchDigest(host.toJson()) != target.revision ||
        pin == null ||
        watchDigest(pin.toJson()) != watchDigest(plan.pin.toJson())) {
      throw const WatchException('stale');
    }
    final current = <IdentityId, IdentityConfig>{};
    for (final id in target.identityIds) {
      validate();
      final identity = await identities.read(id);
      final revision = target.identityRevisions[id];
      if (identity == null ||
          (revision != null && watchDigest(identity.toJson()) != revision)) {
        throw const WatchException('stale');
      }
      current[id] = identity;
    }
    if (WatchHost.login(host, current) != target.username) {
      throw const WatchException('stale');
    }
    if (plan.identity != null &&
        !WatchHost.separate(plan.identity!, current.values)) {
      throw const WatchException('identity');
    }
    for (final snippet in [plan.check, plan.repair].nonNulls) {
      final current = await snippets.read(snippet.id);
      if (current == null ||
          watchDigest(current.toJson()) != watchDigest(snippet.toJson())) {
        throw const WatchException('stale');
      }
    }
    validate();
    if (plan.approvalsOnly) return null;
    final session = SessionId(watchId());
    final route = plan.identity == null
        ? await resolver.resolve(hostId: target.id, sessionId: session)
        : await _dedicated(plan, session);
    WatchSshConnection? connection;
    var established = false;
    try {
      validate();
      if (route.hostId != target.id ||
          route.hostname != target.hostname ||
          route.port != target.port ||
          route.username != (plan.account ?? target.username) ||
          route.username.isEmpty ||
          route.username.length > 128 ||
          watchUnsafeText(route.username)) {
        throw const WatchException('stale');
      }
      final verified = <HostId, KnownHostRecord>{target.id: pin};
      final dependencies = {...plan.records};
      for (final jump in route.jumpHosts) {
        final record = await pins.read(jump.hostId);
        if (record == null ||
            record.hostname != jump.hostname ||
            record.port != jump.port ||
            record.hostId != jump.hostId) {
          throw const WatchException('trust');
        }
        verified[jump.hostId] = record;
        final spec = await hosts.read(jump.hostId);
        if (spec == null) throw const WatchException('trust');
        dependencies.addAll([
          VaultRecordId('host:${jump.hostId.value}'),
          VaultRecordId('known_host:${jump.hostId.value}'),
          for (final id in spec.identityIds) ...[
            VaultRecordId('identity:${id.value}'),
            VaultRecordId('secret:${id.value}'),
          ],
        ]);
      }
      validate();
      final pending = WatchSshConnection._(
        route.username,
        dependencies,
        verified,
      );
      connection = pending;
      unawaited(cancelled.then((_) => pending.close()));
      await pending._start(route, validate);
      validate();
      if (plan.dedicated) pending._dedicated = route;
      established = true;
      return pending;
    } finally {
      if (!established) connection?.close();
      if (!established || !plan.dedicated) _forgetProfile(route);
    }
  }

  Future<ConnectionProfileSnapshot> _dedicated(
    WatchPlan plan,
    SessionId session,
  ) async {
    final expected = plan.identity!;
    final identity = await identities.read(expected.id);
    if (identity == null ||
        identity.kind != IdentityKind.privateKey ||
        watchDigest(identity.toJson()) != watchDigest(expected.toJson()) ||
        identity.secretRecordId?.value != 'secret:${identity.id.value}') {
      throw const WatchException('identity');
    }
    final record = await records.read(identity.secretRecordId!);
    if (record == null ||
        record.type != 'identity_secret' ||
        record.id != identity.secretRecordId) {
      throw const WatchException('identity');
    }
    final plaintext = await vault.decryptRecord(record);
    final IdentitySecretMaterial material;
    try {
      material = IdentitySecretMaterial.fromBytes(plaintext);
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
    if (material.privateKeyPem?.isNotEmpty != true) {
      throw const WatchException('identity');
    }
    return ConnectionProfileSnapshot(
      hostId: plan.host.id,
      sessionId: session,
      hostname: plan.host.hostname,
      port: plan.host.port,
      username: plan.account!,
      authMethods: [
        SshPrivateKeyAuth(
          privateKeyPem: SecretBytes(utf8.encode(material.privateKeyPem!)),
          passphrase: material.privateKeyPassphrase == null
              ? null
              : SecretBytes(utf8.encode(material.privateKeyPassphrase!)),
        ),
      ],
    );
  }
}

void _forgetProfile(ConnectionProfileSnapshot profile) {
  for (final auth in [
    ...profile.authMethods,
    for (final hop in profile.jumpHosts) ...hop.authMethods,
  ]) {
    switch (auth) {
      case SshPrivateKeyAuth():
        auth.privateKeyPem.destroy();
        auth.passphrase?.destroy();
      case SshPasswordAuth():
        auth.password.destroy();
      case SshOpenSshCertificateAuth():
        auth.privateKeyPem?.destroy();
        auth.certificate.destroy();
        auth.passphrase?.destroy();
      case SshKeyboardInteractiveAuth():
        for (final response in auth.responses) {
          response.destroy();
        }
      case SshHardwareKeyAuth() || SshAgentAuth():
        break;
    }
  }
}

class WatchSshConnection implements WatchConnection {
  WatchSshConnection._(
    this.username,
    this.dependencies,
    Map<HostId, KnownHostRecord> pins,
  ) : _service = DartSsh2SessionService(
        confirmHostKey: (prompt) async => matches(pins[prompt.hostId], prompt)
            ? HostKeyDecision.trustOnce
            : HostKeyDecision.cancel,
      );

  static bool matches(KnownHostRecord? pin, HostKeyPrompt prompt) =>
      pin != null &&
      pin.hostId == prompt.hostId &&
      pin.hostname == prompt.hostname &&
      pin.port == prompt.port &&
      pin.algorithm == prompt.algorithm &&
      pin.fingerprint == prompt.fingerprint;

  @override
  final String username;
  @override
  final Set<VaultRecordId> dependencies;
  final DartSsh2SessionService _service;
  SshManagedConnection? _live;
  ConnectionProfileSnapshot? _dedicated;
  SessionId? _connecting;
  bool _closed = false;

  Future<SshManagedConnection> _start(
    ConnectionProfileSnapshot profile,
    void Function() validate,
  ) async {
    if (_closed || _connecting != null) {
      throw const WatchException('connection');
    }
    validate();
    _connecting = profile.sessionId;
    try {
      final request = _service.openManagedConnection(profile);
      final connection = await request.timeout(
        const Duration(seconds: 90),
        onTimeout: () {
          _service.cancelConnect(profile.sessionId);
          unawaited(
            request.then((late) => late.close()).catchError((Object _) {}),
          );
          throw const WatchException('connection');
        },
      );
      try {
        if (_closed) throw const WatchException('stale');
        validate();
        if (!await connection.probe() || _closed) {
          throw const WatchException('connection');
        }
        validate();
      } on Object {
        unawaited(connection.close().catchError((Object _) {}));
        rethrow;
      }
      _live = connection;
      return connection;
    } finally {
      _connecting = null;
    }
  }

  @override
  Future<SshManagedConnection> acquire(void Function() validate) async {
    final existing = _live;
    validate();
    if (!_closed && existing != null && await existing.probe()) {
      validate();
      if (!_closed && identical(existing, _live)) return existing;
    }
    validate();
    if (_closed || !identical(existing, _live)) {
      throw const WatchException('stale');
    }
    _live = null;
    unawaited(existing?.close().catchError((Object _) {}));
    // Reconnect only before opening a channel, never replay an accepted job.
    final route = _dedicated;
    if (route == null) throw const WatchException('connection');
    return _start(route, validate);
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    if (_connecting case final id?) _service.cancelConnect(id);
    if (_dedicated case final route?) _forgetProfile(route);
    _dedicated = null;
    unawaited(_live?.close().catchError((Object _) {}));
    _live = null;
  }
}
