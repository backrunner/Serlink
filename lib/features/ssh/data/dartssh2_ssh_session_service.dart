// ignore_for_file: implementation_imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:dartssh2/src/ssh_message.dart';

import '../../../core/ids/entity_id.dart';
import '../../../core/logging/offline_diagnostic_logger.dart';
import '../../sftp/application/sftp_connection.dart';
import '../../sftp/data/dartssh2_sftp_connection.dart';
import '../../identities/domain/identity_agent.dart';
import '../application/ssh_session_service.dart';
import '../domain/connection_profile.dart';
import 'ssh_agent_client.dart';
import 'ssh_agent_discovery.dart';
import 'ssh_diagnostic_details.dart';

typedef SshSocketFactory = Future<SSHSocket> Function(
  String host,
  int port, {
  Duration? timeout,
});

class DartSsh2SessionService
    implements
        SshSessionService,
        SshCommandService,
        SshSessionPeerService,
        SshCancellableSessionService {
  static const _probeTimeout = Duration(seconds: 5);
  static const _explicitAgentQueryTimeout = Duration(seconds: 15);

  DartSsh2SessionService({
    SshSocketFactory socketFactory = SSHSocket.connect,
    Future<HostKeyDecision> Function(HostKeyPrompt prompt)? confirmHostKey,
    SshAgentClient agentClient = const LocalSshAgentClient(),
    DiagnosticLogger diagnosticLogger = const NoopDiagnosticLogger(),
    SshAgentSigningObserver? onAgentSigningChanged,
  }) : this._(
         socketFactory,
         confirmHostKey,
         agentClient,
         diagnosticLogger,
         onAgentSigningChanged,
       );

  DartSsh2SessionService._(
    this._socketFactory,
    this._confirmHostKey,
    this._agentClient,
    this._diagnosticLogger,
    this._onAgentSigningChanged,
  );

  final SshSocketFactory _socketFactory;
  final Future<HostKeyDecision> Function(HostKeyPrompt prompt)? _confirmHostKey;
  final SshAgentClient _agentClient;
  final DiagnosticLogger _diagnosticLogger;
  final SshAgentSigningObserver? _onAgentSigningChanged;
  final Map<SessionId, _SshClientChain> _clientChains = {};
  final Map<SessionId, void Function()> _pendingConnectCancels = {};
  final Map<SessionId, ServerSocket> _localForwards = {};
  final _forwardSockets = <SessionId, Set<Socket>>{};
  final Map<SessionId, SSHRemoteForward> _remoteForwards = {};
  final Map<SessionId, SSHDynamicForward> _dynamicForwards = {};
  final Map<SessionId, List<ServerSocket>> _profileLocalForwards = {};
  final Map<SessionId, List<SSHRemoteForward>> _profileRemoteForwards = {};
  final Map<SessionId, List<SSHDynamicForward>> _profileDynamicForwards = {};

  /// Never enter the workspace registry. In particular, a retained transport
  /// must not be discoverable or borrowable by a normal MCP client.
  Future<SshManagedConnection> openManagedConnection(
    ConnectionProfileSnapshot profile,
  ) async {
    if (_confirmHostKey == null) {
      throw StateError('A managed connection requires host key verification');
    }
    return _ManagedConnection(await _connect(profile, purpose: 'managed'));
  }

  @override
  Future<SshShellSession> openShell(ConnectionProfileSnapshot profile) async {
    final chain = await _connect(profile, purpose: 'shell');
    late final SSHSession session;
    try {
      session = await chain.target.shell(
        pty: SSHPtyConfig(
          width: profile.terminalColumns,
          height: profile.terminalRows,
        ),
      );
    } on Object catch (error, stackTrace) {
      await _logSessionFailure(
        profile,
        'shell',
        'openChannel',
        error,
        stackTrace,
      );
      await chain.close();
      rethrow;
    }
    _clientChains[profile.sessionId] = chain;
    try {
      await _startProfileForwarding(profile, chain.target);
    } on Object catch (error, stackTrace) {
      await _logSessionFailure(
        profile,
        'shell',
        'forwarding',
        error,
        stackTrace,
      );
      session.close();
      await _closeSessionResources(profile.sessionId);
      rethrow;
    }
    await _diagnosticLogger.record(
      'ssh.shell.ready',
      details: _connectionLogDetails(profile, purpose: 'shell'),
    );
    final shell = DartSsh2ShellSession(
      session: session,
      onClose: () => _closeSessionResources(profile.sessionId),
    );
    unawaited(
      shell.done.then(
        (_) => _diagnosticLogger.record(
          'ssh.shell.closed',
          details: {
            ..._connectionLogDetails(profile, purpose: 'shell'),
            'exitCode': session.exitCode,
            'exitSignal': session.exitSignal?.signalName,
          },
        ),
        onError: (Object error, StackTrace stackTrace) =>
            _logSessionFailure(profile, 'shell', 'session', error, stackTrace),
      ),
    );
    return shell;
  }

  @override
  Future<SshCommandProcess> openCommand({
    required SessionId sessionId,
    String? cwd,
  }) async {
    final client = _activeClient(sessionId);
    String quote(String value) => "'${value.replaceAll("'", "'\\''")}'";
    final command = cwd == null
        ? 'exec sh -s'
        : 'cd -- ${quote(cwd)} && exec sh -s';
    return _DartSsh2CommandProcess(await client.execute(command));
  }

  @override
  Future<SftpConnection> openSftp(ConnectionProfileSnapshot profile) async {
    final chain = await _connect(profile, purpose: 'sftp');
    late final SftpClient sftp;
    try {
      sftp = await chain.target.sftp();
    } on Object catch (error, stackTrace) {
      await _logSessionFailure(
        profile,
        'sftp',
        'openChannel',
        error,
        stackTrace,
      );
      await chain.close();
      rethrow;
    }
    _clientChains[profile.sessionId] = chain;
    try {
      await _startProfileForwarding(profile, chain.target);
    } on Object catch (error, stackTrace) {
      await _logSessionFailure(
        profile,
        'sftp',
        'forwarding',
        error,
        stackTrace,
      );
      await sftp.close();
      await _closeSessionResources(profile.sessionId);
      rethrow;
    }
    return DartSsh2SftpConnection(
      sftpClient: sftp,
      sshClient: chain.target,
      onClose: () => _closeSessionResources(profile.sessionId),
    );
  }

  @override
  Future<void> testConnection(ConnectionProfileSnapshot profile) async {
    final chain = await _connect(profile, purpose: 'test');
    try {
      await chain.target.ping();
    } finally {
      await chain.close();
    }
  }

  @override
  Future<bool> probeShell({required SessionId sessionId}) async {
    final client = _clientChains[sessionId]?.target;
    if (client == null || client.isClosed) {
      return false;
    }
    try {
      // dartssh2's keepalive ping has no timeout of its own and hangs
      // forever on a silently dead socket, so bound it here.
      await client.ping().timeout(_probeTimeout);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> startLocalForward({
    required SessionId sessionId,
    required int localPort,
    required String remoteHost,
    required int remotePort,
  }) async {
    final client = _activeClient(sessionId);

    await stopLocalForward(sessionId: sessionId);
    final server = await ServerSocket.bind(
      InternetAddress.loopbackIPv4,
      localPort,
    );
    _localForwards[sessionId] = server;
    final sockets = _forwardSockets[sessionId] = <Socket>{};

    unawaited(
      server.forEach((socket) {
        if (!identical(_localForwards[sessionId], server)) {
          socket.destroy();
          return;
        }
        sockets.add(socket);
        unawaited(
          _pipeForward(client, socket, remoteHost, remotePort)
              .catchError((Object _) {
                socket.destroy();
              })
              .whenComplete(() => sockets.remove(socket)),
        );
      }),
    );
  }

  @override
  Future<void> stopLocalForward({required SessionId sessionId}) async {
    final server = _localForwards.remove(sessionId);
    for (final socket in _forwardSockets.remove(sessionId) ?? <Socket>{}) {
      socket.destroy();
    }
    await server?.close();
  }

  @override
  Future<RemoteForwardBinding> startRemoteForward({
    required SessionId sessionId,
    required String bindHost,
    required int bindPort,
    required String localHost,
    required int localPort,
  }) async {
    final client = _activeClient(sessionId);
    await stopRemoteForward(sessionId: sessionId);
    final forward = await client.forwardRemote(host: bindHost, port: bindPort);
    if (forward == null) {
      throw StateError('Remote port forward request was rejected.');
    }
    _remoteForwards[sessionId] = forward;
    unawaited(
      forward.connections.forEach((channel) {
        unawaited(_pipeRemoteForward(channel, localHost, localPort));
      }),
    );
    return RemoteForwardBinding(
      bindHost: forward.host.isEmpty ? '0.0.0.0' : forward.host,
      bindPort: forward.port,
      localHost: localHost,
      localPort: localPort,
    );
  }

  @override
  Future<void> stopRemoteForward({required SessionId sessionId}) async {
    _remoteForwards.remove(sessionId)?.close();
  }

  @override
  Future<DynamicForwardBinding> startDynamicForward({
    required SessionId sessionId,
    required String bindHost,
    required int bindPort,
  }) async {
    final client = _activeClient(sessionId);
    await stopDynamicForward(sessionId: sessionId);
    final forward = await client.forwardDynamic(
      bindHost: bindHost,
      bindPort: bindPort,
    );
    _dynamicForwards[sessionId] = forward;
    return DynamicForwardBinding(
      bindHost: forward.host,
      bindPort: forward.port,
    );
  }

  @override
  Future<void> stopDynamicForward({required SessionId sessionId}) async {
    await _dynamicForwards.remove(sessionId)?.close();
  }

  Future<void> _closeSessionResources(SessionId sessionId) async {
    await stopLocalForward(sessionId: sessionId);
    await _stopProfileLocalForwards(sessionId);
    await stopDynamicForward(sessionId: sessionId);
    await _stopProfileDynamicForwards(sessionId);
    await stopRemoteForward(sessionId: sessionId);
    await _stopProfileRemoteForwards(sessionId);
    await _clientChains.remove(sessionId)?.close();
  }

  @override
  SshSessionPeer? peerFor(SessionId sessionId) {
    final chain = _clientChains[sessionId];
    return chain == null || chain.target.isClosed ? null : chain.peer;
  }

  SSHClient _activeClient(SessionId sessionId) {
    final client = _clientChains[sessionId]?.target;
    if (client == null || client.isClosed) {
      throw StateError('No active SSH client for session ${sessionId.value}.');
    }
    return client;
  }

  Future<void> _startProfileForwarding(
    ConnectionProfileSnapshot profile,
    SSHClient client,
  ) async {
    final forwarding = profile.portForwarding;
    if (forwarding.isEmpty) {
      return;
    }
    for (final forward in forwarding.localForwards) {
      await _startProfileLocalForward(
        sessionId: profile.sessionId,
        client: client,
        forward: forward,
      );
    }
    for (final forward in forwarding.remoteForwards) {
      await _startProfileRemoteForward(
        sessionId: profile.sessionId,
        client: client,
        forward: forward,
      );
    }
    for (final forward in forwarding.dynamicForwards) {
      await _startProfileDynamicForward(
        sessionId: profile.sessionId,
        client: client,
        forward: forward,
      );
    }
  }

  Future<void> _startProfileLocalForward({
    required SessionId sessionId,
    required SSHClient client,
    required SshLocalPortForward forward,
  }) async {
    final server = await ServerSocket.bind(
      InternetAddress.loopbackIPv4,
      forward.localPort,
    );
    (_profileLocalForwards[sessionId] ??= []).add(server);
    unawaited(
      server.forEach((socket) {
        unawaited(
          _pipeForward(client, socket, forward.remoteHost, forward.remotePort),
        );
      }),
    );
  }

  Future<void> _startProfileRemoteForward({
    required SessionId sessionId,
    required SSHClient client,
    required SshRemotePortForward forward,
  }) async {
    final remoteForward = await client.forwardRemote(
      host: forward.bindHost,
      port: forward.bindPort,
    );
    if (remoteForward == null) {
      throw StateError('Remote port forward request was rejected.');
    }
    (_profileRemoteForwards[sessionId] ??= []).add(remoteForward);
    unawaited(
      remoteForward.connections.forEach((channel) {
        unawaited(
          _pipeRemoteForward(channel, forward.localHost, forward.localPort),
        );
      }),
    );
  }

  Future<void> _startProfileDynamicForward({
    required SessionId sessionId,
    required SSHClient client,
    required SshDynamicPortForward forward,
  }) async {
    final dynamicForward = await client.forwardDynamic(
      bindHost: forward.bindHost,
      bindPort: forward.bindPort,
    );
    (_profileDynamicForwards[sessionId] ??= []).add(dynamicForward);
  }

  Future<void> _stopProfileLocalForwards(SessionId sessionId) async {
    final forwards = _profileLocalForwards.remove(sessionId);
    if (forwards == null) {
      return;
    }
    for (final forward in forwards) {
      await forward.close();
    }
  }

  Future<void> _stopProfileRemoteForwards(SessionId sessionId) async {
    final forwards = _profileRemoteForwards.remove(sessionId);
    if (forwards == null) {
      return;
    }
    for (final forward in forwards) {
      forward.close();
    }
  }

  Future<void> _stopProfileDynamicForwards(SessionId sessionId) async {
    final forwards = _profileDynamicForwards.remove(sessionId);
    if (forwards == null) {
      return;
    }
    for (final forward in forwards) {
      await forward.close();
    }
  }

  @override
  void cancelConnect(SessionId sessionId) {
    _pendingConnectCancels.remove(sessionId)?.call();
  }

  Future<_SshClientChain> _connect(
    ConnectionProfileSnapshot profile, {
    required String purpose,
  }) async {
    final details = _connectionLogDetails(profile, purpose: purpose);
    await _diagnosticLogger.record('ssh.connect.start', details: details);
    final clients = <SSHClient>[];
    final stopwatch = Stopwatch()..start();
    var stage = 'socket';
    var hop = 0;
    final cancelCompleter = Completer<void>();
    SSHSocket? activeSocket;
    void cancelInFlight() {
      if (!cancelCompleter.isCompleted) {
        cancelCompleter.complete();
      }
      activeSocket?.destroy();
      for (final client in clients.reversed) {
        unawaited(client.close());
      }
    }

    _pendingConnectCancels[profile.sessionId] = cancelInFlight;
    try {
      DartSsh2AuthMaterial? preloadedTargetMaterial;
      if (profile.jumpHosts.isEmpty) {
        stage = 'authentication';
        preloadedTargetMaterial = await DartSsh2AuthMaterial.loadAuthMethods(
          profile.authMethods,
          agentClient: _agentClient,
        );
        if (cancelCompleter.isCompleted) {
          throw const SshAgentException(
            'ssh_agent.sign_cancelled',
            'SSH connection was cancelled.',
          );
        }
        stage = 'socket';
      }

      SSHSocket socket;
      if (profile.jumpHosts.isEmpty) {
        socket = await _socketFactory(
          profile.hostname,
          profile.port,
          timeout: profile.connectTimeout,
        );
        activeSocket = socket;
        if (cancelCompleter.isCompleted) {
          socket.destroy();
          throw const SshAgentException(
            'ssh_agent.sign_cancelled',
            'SSH connection was cancelled.',
          );
        }
      } else {
        final firstJump = profile.jumpHosts.first;
        socket = await _socketFactory(
          firstJump.hostname,
          firstJump.port,
          timeout: firstJump.connectTimeout,
        );
        activeSocket = socket;
        if (cancelCompleter.isCompleted) {
          socket.destroy();
          throw const SshAgentException(
            'ssh_agent.sign_cancelled',
            'SSH connection was cancelled.',
          );
        }
        for (var index = 0; index < profile.jumpHosts.length; index += 1) {
          final jump = profile.jumpHosts[index];
          hop = index;
          stage = 'authentication';
          final jumpClient = await _createClient(
            socket,
            _SshEndpoint.fromJump(jump),
            releaseAuth: purpose == 'managed',
            sessionId: profile.sessionId,
            diagnostics: {...details, 'hop': hop},
            cancel: cancelCompleter.future,
          );
          clients.add(jumpClient);
          _observeTransport(jumpClient, details: details, hop: hop);
          await jumpClient.authenticated;
          final nextJump = index + 1 < profile.jumpHosts.length
              ? profile.jumpHosts[index + 1]
              : null;
          stage = 'jumpForward';
          socket = await jumpClient.forwardLocal(
            nextJump?.hostname ?? profile.hostname,
            nextJump?.port ?? profile.port,
          );
          activeSocket = socket;
        }
      }

      hop = profile.jumpHosts.length;
      stage = 'authentication';
      final chain = _SshClientChain(clients);
      final target = await _createClient(
        socket,
        _SshEndpoint.fromProfile(profile),
        onVerified: chain.verified,
        releaseAuth: purpose == 'managed',
        sessionId: profile.sessionId,
        diagnostics: {...details, 'hop': hop},
        preloadedMaterial: preloadedTargetMaterial,
        cancel: cancelCompleter.future,
      );
      clients.add(target);
      _observeTransport(target, details: details, hop: hop);
      await target.authenticated;
      await _diagnosticLogger.record(
        'ssh.connect.success',
        details: {...details, 'elapsedMs': stopwatch.elapsedMilliseconds},
      );
      return chain;
    } on Object catch (error, stackTrace) {
      if (!cancelCompleter.isCompleted) {
        cancelCompleter.complete();
      }
      await _diagnosticLogger.record(
        'ssh.connect.failure',
        level: DiagnosticLogLevel.error,
        details: {
          ...details,
          'stage': stage,
          'hop': hop,
          'elapsedMs': stopwatch.elapsedMilliseconds,
          ...sshDiagnosticDetails(error, stackTrace: stackTrace),
        },
      );
      await _SshClientChain(clients).close();
      rethrow;
    } finally {
      if (identical(
        _pendingConnectCancels[profile.sessionId],
        cancelInFlight,
      )) {
        _pendingConnectCancels.remove(profile.sessionId);
      }
    }
  }

  Map<String, Object?> _connectionLogDetails(
    ConnectionProfileSnapshot profile, {
    required String purpose,
  }) {
    return {
      'sessionId': profile.sessionId.value,
      'hostId': profile.hostId.value,
      'purpose': purpose,
      'jumpHosts': profile.jumpHosts.length,
      'authMethods': _authMethodKinds(profile.authMethods),
      'automaticReconnect': profile.reconnectPolicy.isAutomatic,
      'connectTimeoutSeconds': profile.connectTimeout.inSeconds,
    };
  }

  void _observeTransport(
    SSHClient client, {
    required Map<String, Object?> details,
    required int hop,
  }) {
    unawaited(
      client.done.then(
        (_) => _diagnosticLogger.record(
          'ssh.transport.closed',
          details: {...details, 'hop': hop},
        ),
        onError: (Object error, StackTrace stackTrace) =>
            _diagnosticLogger.record(
              'ssh.transport.failure',
              level: DiagnosticLogLevel.error,
              details: {
                ...details,
                'hop': hop,
                ...sshDiagnosticDetails(error, stackTrace: stackTrace),
              },
            ),
      ),
    );
  }

  List<String> _authMethodKinds(List<SshAuthMethod> authMethods) {
    return [
      for (final method in authMethods)
        switch (method) {
          SshPasswordAuth() => 'password',
          SshPrivateKeyAuth() => 'privateKey',
          SshKeyboardInteractiveAuth() => 'keyboardInteractive',
          SshAgentAuth() => 'agent',
          SshOpenSshCertificateAuth() => 'openSshCertificate',
          SshHardwareKeyAuth() => 'hardwareKey',
        },
    ];
  }

  Future<void> _logSessionFailure(
    ConnectionProfileSnapshot profile,
    String purpose,
    String stage,
    Object error,
    StackTrace stackTrace,
  ) => _diagnosticLogger.record(
    'ssh.$purpose.failure',
    level: DiagnosticLogLevel.error,
    details: {
      ..._connectionLogDetails(profile, purpose: purpose),
      'stage': stage,
      ...sshDiagnosticDetails(error, stackTrace: stackTrace),
    },
  );

  Future<SSHClient> _createClient(
    SSHSocket socket,
    _SshEndpoint endpoint, {
    required SessionId sessionId,
    required Map<String, Object?> diagnostics,
    required bool releaseAuth,
    void Function(SshSessionPeer)? onVerified,
    DartSsh2AuthMaterial? preloadedMaterial,
    Future<void>? cancel,
  }) async {
    final DartSsh2AuthMaterial material;
    try {
      material =
          preloadedMaterial ??
          await DartSsh2AuthMaterial.loadAuthMethods(
            endpoint.authMethods,
            agentClient: _agentClient,
          );
    } on Object {
      await socket.close();
      rethrow;
    }
    final signCancel = Completer<void>();
    void triggerSignCancel() {
      if (!signCancel.isCompleted) {
        signCancel.complete();
      }
    }

    if (cancel != null) {
      unawaited(cancel.whenComplete(triggerSignCancel));
    }
    // dartssh2 retains the callbacks for the lifetime of the transport.
    // A managed connection must not keep parsed credentials in their
    // closures after authenticating, even when it remains open for hours.
    DartSsh2AuthMaterial? available = material;
    final candidateCount = material.identities.length;
    var probes = 0;
    var signRequests = 0;
    var signSuccesses = 0;
    final client = SSHClient(
      socket,
      username: endpoint.username,
      identities: material.identities.isEmpty
          ? null
          : [
              for (var index = 0; index < candidateCount; index++)
                SSHIdentity.custom(
                  type: material.identities[index].type,
                  publicKey: material.identities[index].toPublicKey(),
                  shouldProbe: material.identities[index].shouldProbe,
                  comment: material.identities[index].comment,
                  signer: (data) async {
                    final identity = available?.identities[index];
                    if (identity == null) {
                      throw StateError('Authentication has finished');
                    }
                    signRequests++;
                    final timer = Stopwatch()..start();
                    final agentKey = _agentKeyPairOf(identity);
                    await _diagnosticLogger.record(
                      'ssh.auth.sign.start',
                      details: diagnostics,
                    );
                    Future<SSHSignature> sign() async {
                      if (agentKey == null) return identity.sign(data);
                      _onAgentSigningChanged?.call(
                        sessionId: sessionId,
                        hostId: endpoint.hostId,
                        active: true,
                      );
                      try {
                        return await agentKey.signWithCancel(
                          data,
                          cancel: signCancel.future,
                        );
                      } finally {
                        // Resolve the approval wait before any diagnostic I/O.
                        _onAgentSigningChanged?.call(
                          sessionId: sessionId,
                          hostId: endpoint.hostId,
                          active: false,
                        );
                      }
                    }

                    try {
                      final result = await sign();
                      signSuccesses++;
                      await _diagnosticLogger.record(
                        'ssh.auth.sign.success',
                        details: {
                          ...diagnostics,
                          'elapsedMs': timer.elapsedMilliseconds,
                        },
                      );
                      return result;
                    } on Object catch (error) {
                      await _diagnosticLogger.record(
                        'ssh.auth.sign.failure',
                        level: DiagnosticLogLevel.error,
                        details: {
                          ...diagnostics,
                          'elapsedMs': timer.elapsedMilliseconds,
                          'code': error is SshAgentException
                              ? error.code
                              : 'ssh.sign_failed',
                        },
                      );
                      rethrow;
                    }
                  },
                ),
            ],
      printDebug: (message) {
        if (message?.startsWith('Probing public key for identity:') ?? false) {
          probes++;
        }
      },
      onPasswordRequest: material.password == null
          ? null
          : () => available?.password,
      onUserInfoRequest: material.keyboardInteractiveResponses.isEmpty
          ? null
          : (_) => available?.keyboardInteractiveResponses,
      keepAliveInterval: endpoint.keepAliveInterval,
      algorithms: _sshAlgorithms,
      onVerifyHostKey: (algorithm, fingerprint) {
        return _verifyHostKey(endpoint, algorithm, fingerprint, onVerified);
      },
    );
    // Authentication and _observeTransport already report the failure.
    // Cancel pending signing on either outcome without rethrowing a second,
    // unhandled copy of the SSH error from this cleanup listener.
    unawaited(
      client.done.then<void>(
        (_) => triggerSignCancel(),
        onError: (Object _, StackTrace _) => triggerSignCancel(),
      ),
    );
    Future<void> summarize(bool authenticated) {
      if (releaseAuth) available = null;
      return _diagnosticLogger.record(
        'ssh.auth.summary',
        details: {
          ...diagnostics,
          'candidateIdentities': candidateCount,
          'publicKeyProbes': probes,
          'signRequests': signRequests,
          'signSuccesses': signSuccesses,
          'authenticated': authenticated,
        },
      );
    }

    unawaited(
      client.authenticated.then<void>(
        (_) => summarize(true),
        onError: (Object _, StackTrace _) => summarize(false),
      ),
    );
    return client;
  }

  Future<bool> _verifyHostKey(
    _SshEndpoint endpoint,
    String algorithm,
    Uint8List fingerprint,
    void Function(SshSessionPeer)? onVerified,
  ) async {
    final confirmHostKey = _confirmHostKey;
    if (confirmHostKey == null) {
      return true;
    }
    final key = HostKeyPrompt(
      hostId: endpoint.hostId,
      hostname: endpoint.hostname,
      port: endpoint.port,
      algorithm: algorithm,
      // dartssh2 passes the OpenSSH-style `SHA256:<base64>` fingerprint as
      // UTF-8 bytes; decode it back to the display/compare string.
      fingerprint: utf8.decode(fingerprint),
    );
    if (await confirmHostKey(key) == HostKeyDecision.cancel) return false;
    onVerified?.call(SshSessionPeer(key, endpoint.username));
    return true;
  }
}

class DartSsh2AuthMaterial {
  const DartSsh2AuthMaterial({
    required this.identities,
    required this.keyboardInteractiveResponses,
    this.password,
  });

  final List<SSHIdentity> identities;
  final String? password;
  final List<String> keyboardInteractiveResponses;

  /// Resolve automatic agent selection before creating the SSH client. Only
  /// public identity lists are queried; signing stays pinned to that endpoint.
  static Future<DartSsh2AuthMaterial> loadAuthMethods(
    List<SshAuthMethod> authMethods, {
    SshAgentClient agentClient = const LocalSshAgentClient(),
    Future<List<DiscoveredSshAgent>> Function()? discoverAgents,
    SshAgentIdentityQuery? queryIdentities,
  }) async {
    if (agentClient is! LocalSshAgentClient) {
      return DartSsh2AuthMaterial.fromAuthMethods(
        authMethods,
        agentClient: agentClient,
      );
    }
    final query =
        queryIdentities ??
        ((String endpoint) => querySshAgentIdentities(
          endpoint,
          timeout: DartSsh2SessionService._explicitAgentQueryTimeout,
        ));
    final cache = <String, List<SshAgentIdentity>>{};
    List<DiscoveredSshAgent>? discovered;
    Future<IdentityAgentConfig> resolve(
      IdentityAgentConfig config, {
      Uint8List? certificateKey,
    }) async {
      final explicit = config.socketPath ?? agentClient.socketPath;
      String path;
      if (explicit != null && explicit.trim().isNotEmpty) {
        path = SshAgentSocketPathResolver.resolve(socketPath: explicit)!;
        cache[path] ??= await query(path);
      } else {
        discovered ??= await (discoverAgents ?? SshAgentDiscovery().discover)();
        final selected = config.publicKey?.trim();
        final filter = selected == null || selected.isEmpty
            ? certificateKey
            : _parsePublicKeyLine(selected);
        final eligible = discovered!
            .where(
              (endpoint) => endpoint.identities.any(
                (identity) =>
                    filter == null ||
                    _sameBytes(
                      filter,
                      _underlyingPublicKey(identity.publicKeyBlob),
                    ),
              ),
            )
            .toList();
        final DiscoveredSshAgent chosen;
        if (eligible.length == 1 &&
            (filter != null || discovered!.length == 1)) {
          chosen = eligible.single;
        } else if (discovered!.length > 1) {
          throw const UnsupportedSshAuthException(
            'ssh_auth.agent_ambiguous',
            'Choose an agent endpoint or a key before connecting.',
          );
        } else {
          throw UnsupportedSshAuthException(
            discovered!.isEmpty
                ? 'ssh_auth.agent_unavailable'
                : 'ssh_auth.agent_empty',
            'No matching SSH agent identity is available.',
          );
        }
        path = chosen.socketPath;
        cache[path] = chosen.identities;
      }
      return IdentityAgentConfig(socketPath: path, publicKey: config.publicKey);
    }

    final resolved = <SshAuthMethod>[];
    try {
      for (final method in authMethods) {
        resolved.add(switch (method) {
          SshAgentAuth(:final agent) => SshAgentAuth(
            agent: await resolve(agent),
          ),
          SshHardwareKeyAuth(:final agent) => SshHardwareKeyAuth(
            agent: await resolve(agent),
          ),
          SshOpenSshCertificateAuth(
            :final agent,
            :final certificate,
            :final privateKeyPem,
            :final passphrase,
          )
              when agent != null =>
            SshOpenSshCertificateAuth(
              agent: await resolve(
                agent,
                certificateKey: _OpenSshUserCertificate.parse(
                  utf8.decode(certificate.copyBytes()),
                ).publicKey,
              ),
              certificate: certificate,
              privateKeyPem: privateKeyPem,
              passphrase: passphrase,
            ),
          _ => method,
        });
      }
    } on UnsupportedSshAuthException {
      rethrow;
    } on Object {
      throw const UnsupportedSshAuthException(
        'ssh_auth.agent_unavailable',
        'SSH agent could not be queried.',
      );
    }
    return DartSsh2AuthMaterial.fromAuthMethods(
      resolved,
      agentClient: agentClient,
      agentIdentityCache: cache,
    );
  }

  factory DartSsh2AuthMaterial.fromProfile(
    ConnectionProfileSnapshot profile, {
    SshAgentClient agentClient = const LocalSshAgentClient(),
  }) {
    return DartSsh2AuthMaterial.fromAuthMethods(
      profile.authMethods,
      agentClient: agentClient,
    );
  }

  factory DartSsh2AuthMaterial.fromAuthMethods(
    List<SshAuthMethod> authMethods, {
    SshAgentClient agentClient = const LocalSshAgentClient(),
    Map<String, List<SshAgentIdentity>> agentIdentityCache = const {},
  }) {
    final identities = <SSHIdentity>[];
    final keyboardResponses = <String>[];
    String? passwordValue;
    var agentRequested = false;

    List<SSHIdentity> agentKeys(IdentityAgentConfig config) {
      agentRequested = true;
      try {
        final client = agentClient;
        final endpoint = client is LocalSshAgentClient
            ? SshAgentSocketPathResolver.resolve(
                socketPath: config.socketPath ?? client.socketPath,
              )
            : config.socketPath;
        final selected = config.publicKey?.trim();
        final filter = selected == null || selected.isEmpty
            ? null
            : _parsePublicKeyLine(selected);
        return [
          for (final identity
              in agentIdentityCache[endpoint] ??
                  agentClient.listIdentities(socketPath: endpoint))
            if (filter == null ||
                _sameBytes(
                  filter,
                  _underlyingPublicKey(identity.publicKeyBlob),
                ))
              SshAgentKeyPair(
                identity: identity,
                agent: agentClient,
                socketPath: endpoint,
              ),
        ];
      } on SshAgentException catch (error) {
        throw UnsupportedSshAuthException(
          'ssh_auth.agent_unavailable',
          error.message,
        );
      } on UnsupportedSshAuthException {
        rethrow;
      } on Object {
        throw const UnsupportedSshAuthException(
          'ssh_auth.agent_unavailable',
          'SSH agent returned invalid identity data.',
        );
      }
    }

    for (final method in authMethods) {
      switch (method) {
        case SshPasswordAuth(:final password):
          passwordValue ??= utf8.decode(password.copyBytes());
        case SshPrivateKeyAuth(:final privateKeyPem, :final passphrase):
          identities.addAll(
            SSHKeyPair.fromPem(
              utf8.decode(privateKeyPem.copyBytes()),
              passphrase == null ? null : utf8.decode(passphrase.copyBytes()),
            ),
          );
        case SshKeyboardInteractiveAuth(:final responses):
          keyboardResponses.addAll([
            for (final response in responses) utf8.decode(response.copyBytes()),
          ]);
        case SshAgentAuth(:final agent):
          identities.addAll(agentKeys(agent));
        case SshOpenSshCertificateAuth(
          :final privateKeyPem,
          :final certificate,
          :final passphrase,
          :final agent,
        ):
          if (agent == null && privateKeyPem == null) {
            throw const UnsupportedSshAuthException(
              'ssh_auth.certificate_invalid',
              'A certificate requires a private key or an SSH agent.',
            );
          }
          final userCertificate = _OpenSshUserCertificate.parse(
            utf8.decode(certificate.copyBytes()),
          );
          final keys = agent != null
              ? agentKeys(agent)
              : SSHKeyPair.fromPem(
                  utf8.decode(privateKeyPem!.copyBytes()),
                  passphrase == null
                      ? null
                      : utf8.decode(passphrase.copyBytes()),
                );
          final matching = keys
              .where(
                (key) => _sameBytes(
                  _underlyingPublicKey(key.toPublicKey().encode()),
                  userCertificate.publicKey,
                ),
              )
              .toList();
          if (matching.isEmpty) {
            throw const UnsupportedSshAuthException(
              'ssh_auth.certificate_invalid',
              'The certificate does not match an available signing key.',
            );
          }
          identities.addAll(
            matching
                .take(1)
                .map(
                  (keyPair) => _OpenSshCertificateKeyPair(
                    keyPair: keyPair,
                    certificate: userCertificate,
                  ),
                ),
          );
        case SshHardwareKeyAuth(:final agent):
          identities.addAll(agentKeys(agent));
      }
    }

    if (passwordValue == null &&
        identities.isEmpty &&
        keyboardResponses.isEmpty) {
      if (agentRequested) {
        throw const UnsupportedSshAuthException(
          'ssh_auth.agent_empty',
          'SSH agent has no loaded identities.',
        );
      }
      throw const UnsupportedSshAuthException(
        'ssh_auth.empty',
        'Connection profile does not contain a supported authentication method.',
      );
    }

    return DartSsh2AuthMaterial(
      identities: identities,
      password: passwordValue,
      keyboardInteractiveResponses: keyboardResponses,
    );
  }
}

class DartSsh2ShellSession implements SshShellSession {
  DartSsh2ShellSession({
    required SSHSession session,
    Future<void> Function()? onClose,
  }) : this._(session, onClose);

  DartSsh2ShellSession._(this._session, this._onClose) {
    _done = _session.done.whenComplete(_cleanup);
  }

  final SSHSession _session;
  final Future<void> Function()? _onClose;
  late final Future<void> _done;
  bool _closed = false;

  @override
  Stream<List<int>> get stdout => _session.stdout;

  @override
  Stream<List<int>> get stderr => _session.stderr;

  @override
  Future<void> get done => _done;

  @override
  Future<void> write(List<int> bytes) async {
    _session.write(Uint8List.fromList(bytes));
  }

  @override
  Future<void> resize({
    required int columns,
    required int rows,
    int? pixelWidth,
    int? pixelHeight,
  }) async {
    _session.resizeTerminal(columns, rows, pixelWidth ?? 0, pixelHeight ?? 0);
  }

  @override
  Future<void> close() async {
    _session.close();
    await _cleanup();
    await _session.done.catchError((Object _) {});
  }

  Future<void> _cleanup() async {
    if (_closed) {
      return;
    }
    _closed = true;
    await _onClose?.call();
  }
}

class _SshEndpoint {
  const _SshEndpoint({
    required this.hostId,
    required this.hostname,
    required this.port,
    required this.username,
    required this.authMethods,
    this.keepAliveInterval,
  });

  factory _SshEndpoint.fromProfile(ConnectionProfileSnapshot profile) {
    return _SshEndpoint(
      hostId: profile.hostId,
      hostname: profile.hostname,
      port: profile.port,
      username: profile.username,
      authMethods: profile.authMethods,
      keepAliveInterval: profile.keepAliveInterval,
    );
  }

  factory _SshEndpoint.fromJump(SshJumpHostSnapshot jump) {
    return _SshEndpoint(
      hostId: jump.hostId,
      hostname: jump.hostname,
      port: jump.port,
      username: jump.username,
      authMethods: jump.authMethods,
      keepAliveInterval: jump.keepAliveInterval,
    );
  }

  final HostId hostId;
  final String hostname;
  final int port;
  final String username;
  final List<SshAuthMethod> authMethods;
  final Duration? keepAliveInterval;
}

class _ManagedConnection implements SshManagedConnection {
  _ManagedConnection(this._chain);
  final _SshClientChain _chain;
  bool _closed = false;

  SSHClient get _client {
    if (_closed) throw StateError('Managed connection closed');
    return _chain.target;
  }

  @override
  Future<bool> probe() async {
    try {
      await _client.ping().timeout(DartSsh2SessionService._probeTimeout);
      return !_closed;
    } on Object {
      return false;
    }
  }

  @override
  Future<SshCommandProcess> openCommand() async =>
      _DartSsh2CommandProcess(await _client.execute('exec sh -s'));

  @override
  Future<SshShellSession> openTerminal() async =>
      DartSsh2ShellSession(session: await _client.shell());

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _chain.close();
  }
}

class _SshClientChain {
  _SshClientChain(this.clients);

  final List<SSHClient> clients;
  SshSessionPeer? peer;
  void verified(SshSessionPeer value) => peer = value;

  SSHClient get target => clients.last;

  Future<void> close() async {
    for (final client in clients.reversed) {
      await client.close();
    }
  }
}

/// dartssh2 4.0 narrowed its default algorithm proposal to modern OpenSSH
/// defaults, which would break connections to older routers, NAS boxes, and
/// embedded servers that only offer SHA-1 kex, `ssh-rsa` host keys, or CBC
/// ciphers. Keep the modern algorithms preferred first, then append the
/// legacy set that dartssh2 2.x proposed by default so existing servers keep
/// working.
const _sshAlgorithms = SSHAlgorithms(
  kex: [
    SSHKexType.x25519Rfc,
    SSHKexType.x25519,
    SSHKexType.nistp521,
    SSHKexType.nistp384,
    SSHKexType.nistp256,
    SSHKexType.dhGexSha256,
    SSHKexType.dh14Sha256,
    SSHKexType.dh14Sha1,
    SSHKexType.dhGexSha1,
    SSHKexType.dh1Sha1,
  ],
  hostkey: [
    SSHHostkeyType.ed25519,
    SSHHostkeyType.rsaSha512,
    SSHHostkeyType.rsaSha256,
    SSHHostkeyType.ecdsa521,
    SSHHostkeyType.ecdsa384,
    SSHHostkeyType.ecdsa256,
    SSHHostkeyType.rsaSha1,
  ],
  cipher: [
    SSHCipherType.aes256gcm,
    SSHCipherType.aes128gcm,
    SSHCipherType.chacha20poly1305,
    SSHCipherType.aes256ctr,
    SSHCipherType.aes128ctr,
    SSHCipherType.aes256cbc,
    SSHCipherType.aes128cbc,
  ],
  mac: [
    SSHMacType.hmacSha256Etm,
    SSHMacType.hmacSha512Etm,
    SSHMacType.hmacSha256,
    SSHMacType.hmacSha512,
    SSHMacType.hmacSha1,
    SSHMacType.hmacSha256_96,
    SSHMacType.hmacSha512_96,
    SSHMacType.hmacMd5,
  ],
);

class _OpenSshUserCertificate {
  const _OpenSshUserCertificate({
    required this.algorithm,
    required this.blob,
    required this.publicKey,
  });

  final String algorithm;
  final Uint8List blob;
  final Uint8List publicKey;

  static _OpenSshUserCertificate parse(String value) {
    final parts = value.trim().split(RegExp(r'\s+'));
    if (parts.length < 2 || !parts.first.endsWith('-cert-v01@openssh.com')) {
      throw const UnsupportedSshAuthException(
        'ssh_auth.certificate_invalid',
        'OpenSSH certificate material is not a certificate public-key line.',
      );
    }
    try {
      final blob = base64Decode(parts[1]);
      final reader = SSHMessageReader(blob);
      if (reader.readUtf8() != parts.first) {
        throw const FormatException('Certificate algorithm mismatch');
      }
      reader.readString(); // nonce
      final rawType = switch (parts.first) {
        'sk-ssh-ed25519-cert-v01@openssh.com' => 'sk-ssh-ed25519@openssh.com',
        'sk-ecdsa-sha2-nistp256-cert-v01@openssh.com' =>
          'sk-ecdsa-sha2-nistp256@openssh.com',
        _ => parts.first.replaceFirst('-cert-v01@openssh.com', ''),
      };
      final fieldCount = switch (rawType) {
        'ssh-rsa' => 2,
        'ssh-ed25519' => 1,
        'ecdsa-sha2-nistp256' ||
        'ecdsa-sha2-nistp384' ||
        'ecdsa-sha2-nistp521' => 2,
        'sk-ssh-ed25519@openssh.com' => 2,
        'sk-ecdsa-sha2-nistp256@openssh.com' => 3,
        _ => throw const FormatException('Unsupported certificate key type'),
      };
      final publicKey = SSHMessageWriter()..writeUtf8(rawType);
      for (var index = 0; index < fieldCount; index++) {
        publicKey.writeString(reader.readString());
      }
      reader.readUint64(); // serial
      if (reader.readUint32() != 1) {
        throw const FormatException('A user certificate is required');
      }
      reader.readString(); // key ID
      reader.readString(); // principals
      reader.readUint64(); // valid after
      reader.readUint64(); // valid before
      for (var index = 0; index < 5; index++) {
        reader.readString(); // options, extensions, reserved, CA key, signature
      }
      if (!reader.isDone) {
        throw const FormatException('Trailing certificate data');
      }
      return _OpenSshUserCertificate(
        algorithm: parts.first,
        blob: blob,
        publicKey: publicKey.takeBytes(),
      );
    } on Object {
      throw const UnsupportedSshAuthException(
        'ssh_auth.certificate_invalid',
        'OpenSSH certificate public-key payload is invalid.',
      );
    }
  }
}

SshAgentKeyPair? _agentKeyPairOf(SSHIdentity identity) => switch (identity) {
  final SshAgentKeyPair pair => pair,
  final _OpenSshCertificateKeyPair cert => _agentKeyPairOf(cert.keyPair),
  _ => null,
};

class _OpenSshCertificateKeyPair implements SSHIdentity {
  const _OpenSshCertificateKeyPair({
    required this.keyPair,
    required this.certificate,
  });

  final SSHIdentity keyPair;
  final _OpenSshUserCertificate certificate;

  @override
  String? get comment => keyPair.comment;

  @override
  bool get shouldProbe => keyPair.shouldProbe;

  @override
  String get type => certificate.algorithm == 'ssh-rsa-cert-v01@openssh.com'
      ? 'rsa-sha2-256-cert-v01@openssh.com'
      : certificate.algorithm;

  @override
  FutureOr<SSHSignature> sign(Uint8List data) => keyPair.sign(data);

  @override
  SSHHostKey toPublicKey() => _RawSshHostKey(certificate.blob);
}

Uint8List _parsePublicKeyLine(String value) {
  try {
    final parts = value.trim().split(RegExp(r'\s+'));
    final blob = base64Decode(parts[1]);
    if (SSHMessageReader(blob).readUtf8() != parts.first) {
      throw const FormatException();
    }
    return _underlyingPublicKey(blob);
  } on Object {
    throw const UnsupportedSshAuthException(
      'ssh_auth.agent_unavailable',
      'The selected agent public key is invalid.',
    );
  }
}

Uint8List _underlyingPublicKey(Uint8List blob) {
  final type = SSHMessageReader(blob).readUtf8();
  return type.endsWith('-cert-v01@openssh.com')
      ? _OpenSshUserCertificate.parse('$type ${base64Encode(blob)}').publicKey
      : blob;
}

bool _sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}

class _RawSshHostKey implements SSHHostKey {
  const _RawSshHostKey(this._encoded);

  final Uint8List _encoded;

  @override
  Uint8List encode() => _encoded;
}

Future<void> _pipeForward(
  SSHClient client,
  Socket socket,
  String remoteHost,
  int remotePort,
) async {
  try {
    final channel = await client.forwardLocal(remoteHost, remotePort);
    final remoteToLocal = socket.addStream(channel.stream);
    final localToRemote = channel.sink.addStream(socket);
    await Future.wait([remoteToLocal, localToRemote]);
    await channel.close();
  } finally {
    await socket.close();
  }
}

Future<void> _pipeRemoteForward(
  SSHForwardChannel channel,
  String localHost,
  int localPort,
) async {
  Socket? socket;
  try {
    socket = await Socket.connect(localHost, localPort);
    final remoteToLocal = socket.addStream(channel.stream);
    final localToRemote = channel.sink.addStream(socket);
    await Future.wait([remoteToLocal, localToRemote]);
    await channel.close();
  } finally {
    await socket?.close();
  }
}

class _DartSsh2CommandProcess implements SshCommandProcess {
  _DartSsh2CommandProcess(this._session);
  final SSHSession _session;
  @override
  Stream<List<int>> get stdout => _session.stdout;
  @override
  Stream<List<int>> get stderr => _session.stderr;
  @override
  Future<void> get done => _session.done;
  @override
  int? get exitCode => _session.exitCode;
  @override
  String? get exitSignal => _session.exitSignal?.signalName;
  @override
  Future<void> write(List<int> bytes) async {
    // The channel handles SSH window flow control. Flushing the shared socket
    // here races with window-adjust/PTY packets while IOSink is stream-bound.
    _session.write(Uint8List.fromList(bytes));
  }

  @override
  Future<void> closeInput() => _session.stdin.close();
  @override
  Future<void> interrupt() async => _session.kill(SSHSignal.INT);
  @override
  Future<void> close() async => _session.close();
}
