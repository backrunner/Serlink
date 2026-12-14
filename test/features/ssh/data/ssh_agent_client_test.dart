// ignore_for_file: implementation_imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:dartssh2/src/hostkey/hostkey_rsa.dart';
import 'package:dartssh2/src/ssh_agent.dart';
import 'package:dartssh2/src/ssh_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/features/ssh/application/ssh_agent_identity_catalog.dart';
import 'package:serlink/features/ssh/data/ssh_agent_client.dart';

void main() {
  Uint8List makeKeyBlob(String type, List<int> payload) {
    final w = SSHMessageWriter()
      ..writeUtf8(type)
      ..writeString(Uint8List.fromList(payload));
    return w.takeBytes();
  }

  Uint8List frameResponse(Uint8List body) {
    return (SSHMessageWriter()..writeString(body)).takeBytes();
  }

  test('sshAgentPublicKeyFingerprint formats SHA256 and rejects malformed input', () {
    final blob = makeKeyBlob('ssh-ed25519', [1, 2, 3, 4]);
    final line = 'ssh-ed25519 ${base64Encode(blob)} alice@host';
    final fp = sshAgentPublicKeyFingerprint(line);
    expect(fp, startsWith('SHA256:'));
    expect(fp, isNot(contains('=')));

    expect(sshAgentPublicKeyFingerprint('ssh-ed25519'), isNull);
    expect(sshAgentPublicKeyFingerprint('ssh-ed25519 !!!invalid!!!'), isNull);
    expect(sshAgentPublicKeyFingerprint('ssh-ed25519 '), isNull);
  });

  test('SshAgentSocketPathResolver handles explicit paths, tilde, and null bytes', () {
    expect(
      SshAgentSocketPathResolver.resolve(socketPath: '  /tmp/custom.sock  '),
      '/tmp/custom.sock',
    );
    expect(
      () => SshAgentSocketPathResolver.resolve(socketPath: '/tmp/bad\u0000.sock'),
      throwsA(
        isA<SshAgentException>().having(
          (e) => e.code,
          'code',
          'ssh_agent.socket_error',
        ),
      ),
    );
    final home = Platform.environment['HOME'];
    if (!Platform.isWindows && home != null) {
      expect(
        SshAgentSocketPathResolver.resolve(socketPath: '~/.ssh/agent.sock'),
        '$home/.ssh/agent.sock',
      );
    }
  });

  test('SshAgentKeyPair maps RSA and certificate types, flags, and blocks toPem', () {
    final recordedFlags = <int>[];
    final fakeAgent = _FakeSshAgentClient((flags) {
      recordedFlags.add(flags);
      return Uint8List.fromList([1, 2, 3]);
    });

    final rsaPair = SshAgentKeyPair(
      identity: SshAgentIdentity(
        publicKeyBlob: makeKeyBlob('ssh-rsa', [9, 9]),
        comment: 'rsa-key',
      ),
      agent: fakeAgent,
    );
    expect(rsaPair.name, 'ssh-rsa');
    expect(rsaPair.comment, 'rsa-key');
    expect(rsaPair.shouldProbe, isTrue);
    expect(rsaPair.type, SSHRsaSignatureType.sha256);
    expect(rsaPair.toPublicKey().encode(), rsaPair.identity.publicKeyBlob);
    rsaPair.sign(Uint8List.fromList([7]));
    expect(recordedFlags.last, SSHAgentProtocol.rsaSha2_256);
    expect(rsaPair.toPem, throwsUnsupportedError);

    final certPair = SshAgentKeyPair(
      identity: SshAgentIdentity(
        publicKeyBlob: makeKeyBlob('ssh-rsa-cert-v01@openssh.com', [8, 8]),
        comment: '',
      ),
      agent: fakeAgent,
    );
    expect(certPair.type, 'rsa-sha2-256-cert-v01@openssh.com');
    certPair.sign(Uint8List.fromList([7]));
    expect(recordedFlags.last, SSHAgentProtocol.rsaSha2_256);

    final edPair = SshAgentKeyPair(
      identity: SshAgentIdentity(
        publicKeyBlob: makeKeyBlob('ssh-ed25519', [5, 5]),
        comment: 'ed',
      ),
      agent: fakeAgent,
    );
    expect(edPair.type, 'ssh-ed25519');
    edPair.sign(Uint8List.fromList([7]));
    expect(recordedFlags.last, 0);
  });

  test(
    'LocalSshAgentClient and querySshAgentIdentities handle agent protocol responses over Unix socket',
    () async {
      final root = await Directory('/tmp').createTemp('serlink-mock-agent-');
      addTearDown(() => root.delete(recursive: true));
      final sockPath = '${root.path}/a.sock';
      final blob = makeKeyBlob('ssh-ed25519', [10, 20, 30]);

      late Uint8List Function(int requestType) responder;
      final server = await ServerSocket.bind(
        InternetAddress(sockPath, type: InternetAddressType.unix),
        0,
      );
      addTearDown(server.close);
      server.listen((client) async {
        final data = await client.first;
        // Framed request: 4-byte length + 1-byte message type + ...
        final requestType = data.length >= 5 ? data[4] : 0;
        final reply = responder(requestType);
        if (reply.isNotEmpty) {
          client.add(reply);
          await client.flush();
        }
        await client.close();
      });

      // 1. Valid identities list via querySshAgentIdentities and LocalSshAgentClient
      responder = (_) {
        final w = SSHMessageWriter()
          ..writeUint8(SSHAgentProtocol.identitiesAnswer)
          ..writeUint32(1)
          ..writeString(blob)
          ..writeUtf8('mock-key');
        return frameResponse(w.takeBytes());
      };
      final queried = await querySshAgentIdentities(sockPath);
      expect(queried, hasLength(1));
      expect(queried.single.comment, 'mock-key');
      expect(queried.single.keyType, 'ssh-ed25519');

      final choices = await loadSshAgentIdentities(sockPath);
      expect(choices.single.label, 'mock-key');
      expect(choices.single.fingerprint, startsWith('SHA256:'));

      final client = LocalSshAgentClient(socketPath: sockPath);
      final syncIdentities = await Isolate.run(() => client.listIdentities());
      expect(syncIdentities.single.comment, 'mock-key');

      // 2. Agent failure returns empty list for identities
      responder = (_) => frameResponse(Uint8List.fromList([SSHAgentProtocol.failure]));
      expect(await querySshAgentIdentities(sockPath), isEmpty);
      expect(await Isolate.run(() => client.listIdentities()), isEmpty);

      // 3. Unexpected response code throws unexpected_response
      responder = (_) => frameResponse(Uint8List.fromList([99]));
      await expectLater(
        querySshAgentIdentities(sockPath),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.unexpected_response',
          ),
        ),
      );

      // 4. Excessive identity count throws invalid_length
      responder = (_) {
        final w = SSHMessageWriter()
          ..writeUint8(SSHAgentProtocol.identitiesAnswer)
          ..writeUint32(5000);
        return frameResponse(w.takeBytes());
      };
      await expectLater(
        querySshAgentIdentities(sockPath),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.invalid_length',
          ),
        ),
      );

      // 5. Short read throws short_read
      responder = (_) => Uint8List(0);
      await expectLater(
        querySshAgentIdentities(sockPath),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.short_read',
          ),
        ),
      );

      // 6. Sign response success, failure, and unexpected code
      final expectedSig = Uint8List.fromList([42, 43, 44]);
      responder = (_) {
        final w = SSHMessageWriter()
          ..writeUint8(SSHAgentProtocol.signResponse)
          ..writeString(expectedSig);
        return frameResponse(w.takeBytes());
      };
      final signed = await SshAgentKeyPair(
        identity: SshAgentIdentity(publicKeyBlob: blob, comment: 'mock-key'),
        agent: client,
      ).sign(Uint8List.fromList([1, 2]));
      expect(signed.encode(), expectedSig);

      responder = (_) => frameResponse(Uint8List.fromList([SSHAgentProtocol.failure]));
      await expectLater(
        Isolate.run(
          () => client.sign(
            publicKeyBlob: blob,
            data: Uint8List.fromList([1]),
            flags: 0,
          ),
        ),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.sign_rejected',
          ),
        ),
      );

      responder = (_) => frameResponse(Uint8List.fromList([77]));
      await expectLater(
        Isolate.run(
          () => client.sign(
            publicKeyBlob: blob,
            data: Uint8List.fromList([1]),
            flags: 0,
          ),
        ),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.unexpected_response',
          ),
        ),
      );

      // 7. Missing socket throws socket_error
      expect(
        () => LocalSshAgentClient(
          socketPath: '${root.path}/nonexistent.sock',
        ).listIdentities(),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.socket_error',
          ),
        ),
      );
    },
    skip: Platform.isWindows,
  );

  test(
    'signSshAgentAsync cancels pending approval immediately and closes the agent socket',
    () async {
      final root = await Directory('/tmp').createTemp('serlink-cancel-agent-');
      addTearDown(() => root.delete(recursive: true));
      final sockPath = '${root.path}/a.sock';
      final blob = makeKeyBlob('ssh-ed25519', [1, 2, 3]);

      final requestReceived = Completer<void>();
      final clientDisconnected = Completer<void>();
      final server = await ServerSocket.bind(
        InternetAddress(sockPath, type: InternetAddressType.unix),
        0,
      );
      addTearDown(server.close);
      server.listen((client) {
        client.listen(
          (_) {
            if (!requestReceived.isCompleted) {
              requestReceived.complete();
            }
            // Hold the connection open as a password manager awaiting Touch ID.
          },
          onDone: () {
            if (!clientDisconnected.isCompleted) {
              clientDisconnected.complete();
            }
          },
        );
      });

      final cancel = Completer<void>();
      final pair = SshAgentKeyPair(
        identity: SshAgentIdentity(publicKeyBlob: blob, comment: '1p-key'),
        agent: LocalSshAgentClient(socketPath: sockPath),
      );
      final future = Future.value(
        pair.signWithCancel(Uint8List.fromList([7, 8, 9]), cancel: cancel.future),
      );

      await requestReceived.future.timeout(const Duration(seconds: 2));
      cancel.complete();

      await expectLater(
        future,
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.sign_cancelled',
          ),
        ),
      );
      await clientDisconnected.future.timeout(const Duration(seconds: 2));
    },
    skip: Platform.isWindows,
  );

  test(
    'signSshAgentAsync reports short_read when agent closes socket before approving',
    () async {
      final root = await Directory('/tmp').createTemp('serlink-eof-agent-');
      addTearDown(() => root.delete(recursive: true));
      final sockPath = '${root.path}/a.sock';
      final blob = makeKeyBlob('ssh-ed25519', [4, 5, 6]);

      final server = await ServerSocket.bind(
        InternetAddress(sockPath, type: InternetAddressType.unix),
        0,
      );
      addTearDown(server.close);
      server.listen((client) async {
        await client.first;
        // Close without replying (e.g. 1Password approval timed out).
        await client.close();
      });

      await expectLater(
        signSshAgentAsync(
          endpoint: sockPath,
          publicKeyBlob: blob,
          data: Uint8List.fromList([1, 2, 3]),
          flags: 0,
        ),
        throwsA(
          isA<SshAgentException>().having(
            (e) => e.code,
            'code',
            'ssh_agent.short_read',
          ),
        ),
      );
    },
    skip: Platform.isWindows,
  );
}

class _FakeSshAgentClient implements SshAgentClient {
  _FakeSshAgentClient(this._onSign);

  final Uint8List Function(int flags) _onSign;

  @override
  List<SshAgentIdentity> listIdentities({String? socketPath}) => const [];

  @override
  Uint8List sign({
    required Uint8List publicKeyBlob,
    required Uint8List data,
    required int flags,
    String? socketPath,
  }) => _onSign(flags);
}
