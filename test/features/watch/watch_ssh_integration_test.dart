import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/hosts/application/host_repository.dart';
import 'package:serlink/features/hosts/domain/host.dart';
import 'package:serlink/features/identities/application/identity_repository.dart';
import 'package:serlink/features/identities/domain/identity.dart';
import 'package:serlink/features/identities/domain/identity_secret.dart';
import 'package:serlink/features/mcp/application/command_decision_guard.dart';
import 'package:serlink/features/mcp/data/provider_command_decision_model.dart';
import 'package:serlink/features/snippets/application/snippet_repository.dart';
import 'package:serlink/features/snippets/domain/snippet.dart';
import 'package:serlink/features/ssh/application/encrypted_connection_profile_resolver.dart';
import 'package:serlink/features/ssh/application/known_host_repository.dart';
import 'package:serlink/features/vault/application/in_memory_vault_service.dart';
import 'package:serlink/features/vault/application/vault_record_repository.dart';
import 'package:serlink/features/vault/application/vault_service.dart';
import 'package:serlink/features/watch/application/watch_controller.dart';
import 'package:serlink/features/watch/application/watch_engine.dart';
import 'package:serlink/features/watch/application/watch_tunnel.dart';
import 'package:serlink/features/watch/data/watch_connection.dart';
import 'package:serlink/features/watch/data/watch_ledger.dart';
import 'package:serlink/features/watch/data/watch_planner.dart';
import 'package:serlink/features/watch/data/watch_platform.dart';
import 'package:serlink/features/watch/domain/watch_plan.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';

import '../../../cli/serlink_watch_relay.dart';
import 'watch_fixtures.dart';
import 'watch_live_fixtures.dart';
import 'watch_tls_fixture.dart';

class _Device extends WatchPlatform {
  final signer = TestSigner();
  @override
  void listen(Future<void> Function(MethodCall)? handler) {}
  @override
  Future<bool> ready() async => false;
  @override
  Future<void> viewing(bool value) async {}
  @override
  Future<void> active(bool value) async {}
  @override
  Future<({Uint8List publicKey, Uint8List handle})> generate() =>
      signer.generate();
  @override
  Future<Uint8List> sign(Uint8List key, Uint8List message, String reason) =>
      signer.sign(key, message, reason);
  @override
  Future<bool> verify(Uint8List key, Uint8List message, Uint8List signature) =>
      signer.verify(key, message, signature);
}

class _LocalTrust extends HttpOverrides {
  _LocalTrust(this.trust);
  final SecurityContext trust;
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(trust);
}

class _Adviser implements WatchPlanner {
  @override
  void cancel() {}
  @override
  Future<WatchProposal> propose(
    String executable,
    String task,
    WatchJson evidence,
  ) async {
    expect(task, 'Verify a harmless operation');
    expect(
      evidence.keys,
      unorderedEquals(['checks', 'passed', 'previousExit']),
    );
    return const WatchProposal(
      'Print the test result',
      'printf "approved-result"',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final root = Platform.environment['SERLINK_SSH_FIXTURE'];
  group(
    'loopback SSH watch',
    () {
      late InMemoryVaultService vault;
      late WatchEngine engine;
      late WatchEnrollment enrollment;
      late HostConfig host;
      late KnownHostRecord pin;
      late CommandSnippet check;
      late IdentityConfig dedicated;
      late WatchConnection? connection;
      late WatchTunnel? phone;
      late bool jobs;

      Future<void> waitFor(bool Function() complete) async {
        final age = Stopwatch()..start();
        while (!complete() && age.elapsed < const Duration(seconds: 8)) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(
          complete(),
          isTrue,
          reason:
              'watch state ${engine.snapshot()['error']}. '
              'Activity ${engine.snapshot()['activity']}. PTY ready ${phone?.ready}',
        );
      }

      setUp(() async {
        final config =
            jsonDecode(await File('$root/fixture.json').readAsString()) as Map;
        jobs = config['commandJobs'] == true;
        final now = DateTime.now();
        vault = InMemoryVaultService(config: const VaultCryptoConfig.testing());
        await vault.initialize(passphrase: 'test watch fixture passphrase');
        final records = InMemoryVaultRecordRepository();
        final hosts = EncryptedHostRepository(vault: vault, records: records);
        final identities = EncryptedIdentityRepository(
          vault: vault,
          records: records,
        );
        final pins = EncryptedKnownHostRepository(
          vault: vault,
          records: records,
        );
        final scripts = EncryptedSnippetRepository(
          vault: vault,
          records: records,
        );
        final resolver = EncryptedConnectionProfileResolver(
          hosts: hosts,
          identities: identities,
          records: records,
          vault: vault,
        );
        enrollment = WatchEnrollment(
          hosts: hosts,
          pins: pins,
          identities: identities,
          snippets: scripts,
          vault: vault,
          records: records,
          resolver: resolver,
        );
        final password = IdentityConfig(
          id: IdentityId('pw'),
          displayName: 'Password',
          kind: IdentityKind.password,
          createdAt: now,
          updatedAt: now,
          secretRecordId: VaultRecordId('secret:pw'),
        );
        dedicated = IdentityConfig(
          id: IdentityId('sk'),
          displayName: 'Temporary key',
          kind: IdentityKind.privateKey,
          createdAt: now,
          updatedAt: now,
          secretRecordId: VaultRecordId('secret:sk'),
        );
        for (final identity in [password, dedicated]) {
          await identities.save(identity);
          final secret = identity == password
              ? const IdentitySecretMaterial(password: 'fixture-only')
              : IdentitySecretMaterial(
                  privateKeyPem: await File('$root/user_key').readAsString(),
                );
          await records.upsert(
            await vault.encryptRecord(
              id: identity.secretRecordId!,
              type: 'identity_secret',
              plaintext: secret.toBytes(),
            ),
          );
        }
        host = HostConfig(
          id: HostId('host'),
          displayName: 'Fixture',
          hostname: '127.0.0.1',
          username: 'serlink-test',
          port: config['ports']['gcm'] as int,
          authKinds: {HostAuthKind.password},
          tags: {},
          trustState: HostTrustState.trusted,
          identityIds: [password.id],
          startupCommands: ['echo unexpected'],
          jumpHostIds: [],
          createdAt: now,
          updatedAt: now,
        );
        await hosts.save(host);
        pin = KnownHostRecord(
          hostId: host.id,
          hostname: host.hostname,
          port: host.port,
          algorithm: 'ssh-ed25519',
          fingerprint: config['fingerprint'] as String,
          createdAt: now,
          updatedAt: now,
        );
        await pins.save(pin);
        check = CommandSnippet(
          id: SnippetId('check'),
          name: 'Check',
          command: 'printf "watch-ok\\n"',
          tags: {},
          confirmBeforeRun: false,
          createdAt: now,
          updatedAt: now,
        );
        await scripts.save(check);
        final store = InMemorySecretStore();
        final ledger = WatchLedger(store);
        await ledger.bind('fixture');
        final pair = await pairDevices(now, TestSigner());
        final macWire = LiveFixtureWire();
        final phoneWire = LiveFixtureWire();
        phone = null;
        engine = WatchEngine(
          connect: (p, check, cancel) async {
            connection = await enrollment.prepare(p, check, cancel);
            return connection;
          },
          ledger: ledger,
          guard: CommandDecisionGuard(
            secrets: store,
            model: ProviderCommandDecisionModel(),
          ),
          planner: CodexWatchPlanner(),
          changed: ({alert = false, reset = false}) {},
          canEnroll: () => vault.state == VaultState.unlocked,
          pauseMcp: (_) {},
          resumeMcp: (_) {},
          openTunnel: (id) {
            final mac = WatchTunnel(id, pair.mac.pair, macWire, DateTime.now);
            phone = WatchTunnel(id, pair.phone.pair, phoneWire, DateTime.now);
            macWire.forward = phone!.receive;
            phoneWire.forward = mac.receive;
            return mac;
          },
        );
        addTearDown(() {
          engine.dispose();
          phone?.close();
          pair.phone.pair.close();
          pair.mac.pair.close();
        });
      });
      WatchPlan plan({bool separate = false}) => WatchPlan(
        host: host,
        pin: pin,
        mode: WatchMode.onDemand,
        minutes: 15,
        check: check,
        takeover: true,
        interactive: true,
        identity: separate ? dedicated : null,
        account: separate ? 'serlink-test' : null,
      );

      test('a changed server fingerprint rejects enrollment', () async {
        pin = pin.copyWith(fingerprint: 'SHA256:unexpected');
        await enrollment.pins.save(pin);
        await expectLater(engine.arm(plan()), throwsA(isA<WatchException>()));
        expect(engine.armed, isFalse);
      });

      test('paired controllers sign a task, review it, take over and revoke across WSS and SSH', () async {
        if (!jobs) {
          markTestSkipped('The loopback fixture requires --command-jobs.');
          return;
        }
        final (tls, trust) = await watchTestCertificates();
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          tls,
        );
        final key = watchId(32);
        WatchRelay(key).serve(server);
        addTearDown(() => server.close(force: true));
        await HttpOverrides.runWithHttpOverrides(() async {
          final paused = <HostId>{};
          WatchController device(WatchSide side) {
            final secrets = InMemorySecretStore();
            final result = WatchController(
              side: side,
              platform: _Device(),
              secrets: secrets,
              guard: CommandDecisionGuard(
                secrets: secrets,
                model: ProviderCommandDecisionModel(),
              ),
              connect: enrollment.prepare,
              pauseMcp: paused.add,
              resumeMcp: paused.remove,
              planner: _Adviser(),
            );
            result.visible = true;
            addTearDown(result.dispose);
            return result;
          }

          final mac = device(WatchSide.mac);
          final mobile = device(WatchSide.phone);
          final active = mac.engine!;
          mac.vault(partition: 'qa', unlocked: true);
          await waitFor(() => !mac.loading);
          expect(await mac.mcpAllowed(host.id), isTrue);
          await mac.invite(
            relay: 'wss://127.0.0.1:${server.port}',
            relayKey: key,
          );
          await mobile.pair(
            WatchInvitation.read(mac.link.qr!, DateTime.now()),
            'enroll',
          );
          await waitFor(() => mac.link.comparison != null);
          expect(mac.link.comparison, mobile.link.comparison);
          await mac.link.confirm();
          await waitFor(() => mac.canConfigure && mobile.link.online);
          await active.arm(
            WatchPlan(
              host: host,
              pin: pin,
              mode: WatchMode.onDemand,
              minutes: 60,
              check: check,
              codex: '/opt/test/codex',
              takeover: true,
              interactive: true,
            ),
          );
          await waitFor(() => mobile.status?['phase'] == 'standby');
          await vault.lock();
          mac.locked();
          Future<void> send(
            WatchAction action, [
            WatchJson args = const {},
          ]) async {
            await mobile.request(action, args, action.name);
            await waitFor(() => !mobile.link.waiting);
            expect(mobile.link.error, isNull);
          }

          await send(WatchAction.activate, {'minutes': 15});
          await send(WatchAction.inspect);
          await waitFor(() => mobile.status?['output'] == 'watch-ok\n');
          expect(mobile.status?['exit'], 0);
          await send(WatchAction.assign, {
            'task': 'Verify a harmless operation',
          });
          await waitFor(() => mobile.status?['review'] != null);
          final review = watchJson(mobile.status!['review']);
          expect(review['command'], 'printf "approved-result"');
          expect(mobile.status?['output'], 'watch-ok\n');
          await send(WatchAction.allow, {
            'id': review['id'],
            'digest': review['digest'],
          });
          await waitFor(() => mobile.status?['output'] == 'approved-result');
          expect(mobile.status?['exit'], 0);
          expect(vault.state, VaultState.locked);
          await send(WatchAction.takeover);
          expect(mobile.status?['phase'], 'manual');
          expect(paused, {host.id});
          final id = watchId();
          final live = mobile.link.openTunnel(id);
          final text = StringBuffer();
          final listener = live.messages.listen((data) {
            if (data['op'] == 'bytes') {
              text.write(utf8.decode(watchDecode(data['data'])));
            }
          });
          addTearDown(listener.cancel);
          await send(WatchAction.terminal, {'id': id});
          await waitFor(() => text.toString().contains('fixture-ready'));
          live.write(utf8.encode('unicode\n'));
          await waitFor(() => text.toString().contains('中文🙂'));
          await send(WatchAction.stop);
          await waitFor(() => !live.live && !active.armed);
          expect(mobile.status?['phase'], 'idle');
          await send(WatchAction.disconnect);
          await waitFor(() => !mobile.stored && !mac.stored);
          expect(await mac.link.hasPair(), isFalse);
          expect(await mobile.link.hasPair(), isFalse);
          expect(await mac.mcpAllowed(host.id), isFalse);
          expect(vault.state, VaultState.locked);
        }, _LocalTrust(trust));
      }, skip: root == null || !File('/usr/bin/openssl').existsSync());

      for (final separate in [false, true]) {
        test(
          'post-lock check, takeover PTY, drop and reconnect rights for separate=$separate',
          () async {
            if (!jobs) {
              markTestSkipped('The loopback fixture requires --command-jobs.');
              return;
            }
            if (separate) {
              host = HostConfig.fromJson({
                ...host.toJson(),
                'username': 'other',
              });
              await enrollment.hosts.save(host);
            }
            await engine.arm(plan(separate: separate));
            await vault.lock();
            engine.vaultLocked();
            engine.handle(WatchAction.activate, {'minutes': 15});
            engine.handle(WatchAction.inspect, {});
            await waitFor(() => !engine.busy);
            expect(engine.snapshot()['error'], isNull);
            expect(engine.snapshot()['output'], 'watch-ok\n');
            expect(engine.snapshot()['exit'], 0);
            expect(vault.state, VaultState.locked);
            engine.handle(WatchAction.takeover, {});
            engine.handle(WatchAction.terminal, {'id': watchId()});
            final buffer = StringBuffer();
            final listener = phone!.messages.listen((data) {
              if (data['op'] == 'bytes') {
                buffer.write(utf8.decode(watchDecode(data['data'])));
              }
            });
            addTearDown(listener.cancel);
            await waitFor(() => buffer.toString().contains('fixture-ready'));
            expect(buffer.toString(), isNot(contains('unexpected')));
            phone!.resize(93, 32);
            phone!.write(utf8.encode('size\n'));
            await waitFor(() => buffer.toString().contains('size:93x32'));
            phone!.write(utf8.encode('drop\n'));
            await waitFor(() => !engine.busy);
            engine.handle(WatchAction.manual, {
              'command': 'printf "after-drop"',
            });
            await waitFor(() => !engine.busy);
            expect(engine.snapshot()['output'], separate ? 'after-drop' : null);
            expect(engine.snapshot()['error'], separate ? null : 'connection');
            expect(vault.state, VaultState.locked);
            engine.stop();
            await expectLater(
              connection!.acquire(() {}),
              throwsA(isA<WatchException>()),
            );
          },
        );
      }
    },
    skip: root == null
        ? 'Start the disposable loopback fixture with --command-jobs.'
        : false,
  );
}
