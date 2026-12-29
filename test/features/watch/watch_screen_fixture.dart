import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/app/app_theme.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/features/hosts/application/host_repository.dart';
import 'package:serlink/features/hosts/domain/host.dart';
import 'package:serlink/features/identities/application/identity_repository.dart';
import 'package:serlink/features/identities/domain/identity.dart';
import 'package:serlink/features/mcp/application/command_decision_guard.dart';
import 'package:serlink/features/mcp/data/provider_command_decision_model.dart';
import 'package:serlink/features/snippets/application/snippet_repository.dart';
import 'package:serlink/features/snippets/domain/snippet.dart';
import 'package:serlink/features/ssh/application/known_host_repository.dart';
import 'package:serlink/features/watch/application/watch_controller.dart';
import 'package:serlink/features/watch/data/watch_platform.dart';
import 'package:serlink/features/watch/data/watch_wire.dart';
import 'package:serlink/features/watch/domain/watch_protocol.dart';
import 'package:serlink/features/watch/presentation/watch_screen.dart';
import 'package:serlink/l10n/l10n.dart';
import 'package:serlink/platform/flutter_secure_storage_secret_store.dart';
import 'package:serlink/platform/secret_store.dart';

import 'watch_fixtures.dart';

class TestWatchDevice extends WatchPlatform {
  int prompts = 0;
  bool notifications = false;
  @override
  Future<String> alertStatus(String room) async => notifications ? 'on' : 'off';
  @override
  Future<bool> alerts(
    String room, {
    required bool enabled,
    String? body,
  }) async {
    notifications = enabled;
    return true;
  }

  @override
  Future<bool> ready() async => false;
  @override
  Future<void> active(bool value) async {}
  @override
  Future<Uint8List> sign(
    Uint8List handle,
    Uint8List message,
    String reason,
  ) async {
    prompts++;
    return Uint8List(64);
  }
}

class WatchScreenWire implements WatchWire {
  WatchScreenWire(this.peer);
  final WatchPair peer;
  final _traffic = StreamController<List<int>>.broadcast(sync: true);
  @override
  Stream<List<int>> get incoming => _traffic.stream;
  @override
  bool get realtime => false;
  @override
  Future<void> refresh() async {}
  final actions = <WatchJson>[];
  WatchJson state = {'phase': 'idle'};
  String? echo;
  int seq = 0;
  Future<void> update([String? ack]) async {
    final frame = await peer.seal({
      'type': 'state',
      'seq': ++seq,
      'boot': 'mac',
      'issued': DateTime.now().millisecondsSinceEpoch,
      'echo': echo,
      'epoch': 'test',
      'status': state,
      if (ack != null) 'ack': {'id': ack},
    });
    if (!_traffic.isClosed) _traffic.add([1, ...frame]);
  }

  @override
  Future<void> send(List<int> bytes, {bool alert = false}) async {
    final data = await peer.open(bytes.sublist(1));
    if (data['type'] == 'ping') {
      echo = data['nonce'] as String;
      await update();
    }
    if (data['type'] == 'intent') {
      final action = watchJson(
        jsonDecode(utf8.decode(watchDecode(data['data']))),
      );
      actions.add(action);
      await update(action['id'] as String);
    }
  }

  @override
  Future<void> close({bool erase = false}) => _traffic.close();
}

final _created = DateTime.utc(2026);

class _Hosts implements HostRepository {
  static final rows = List.generate(
    1300,
    (i) => HostConfig(
      id: HostId('host-$i'),
      displayName: 'Compute',
      hostname: 'node-$i.test',
      username: 'worker',
      port: 22,
      authKinds: {HostAuthKind.privateKey},
      identityIds: [],
      trustState: HostTrustState.trusted,
      tags: {},
      startupCommands: [],
      jumpHostIds: [],
      createdAt: _created,
      updatedAt: _created,
    ),
  );
  @override
  Future<List<HostConfig>> list() async => rows;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pins implements KnownHostRepository {
  @override
  Future<List<KnownHostRecord>> list() async => [
    for (final h in _Hosts.rows)
      KnownHostRecord(
        hostId: h.id,
        hostname: h.hostname,
        port: h.port,
        algorithm: 'ssh-ed25519',
        fingerprint: 'SHA256:fixture',
        createdAt: _created,
        updatedAt: _created,
      ),
  ];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Keys implements IdentityRepository {
  @override
  Future<List<IdentityConfig>> list() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Snippets implements SnippetRepository {
  @override
  Future<List<CommandSnippet>> list() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

WatchJson watchScreenStatus({bool review = false, String phase = 'active'}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return {
    'phase': phase,
    'busy': review,
    'user': 'ops',
    'end': now + 3600000,
    'checks': 5,
    'passed': 4,
    'next': now + 600000,
    'exit': 1,
    'output': 'disk usage 89%',
    'plan': {
      'name': 'Edge gateway',
      'endpoint': 'edge.test:22',
      'mode': 'continuous',
      'pin': 'SHA256:fixture',
      'dedicated': false,
      'mirror': true,
      'interval': 15,
      'codex': true,
      'check': 'df -Pk /',
      'takeover': true,
    },
    if (review) 'task': 'Check disk usage',
    if (review)
      'review': {
        'id': 'decision',
        'digest': 'binding',
        'deadline': now + 180000,
        'source': 'codex',
        'isolated': true,
        'command': 'df -h /var/log && du -sh /var/log/app',
        'reason': 'Check disk usage before deciding how to recover.',
      },
    'log': [
      {
        'id': 'latest',
        'at': now,
        'run': 'check',
        'outcome': 'failed',
        'exit': 1,
      },
      {
        'id': 'older',
        'at': now - 900000,
        'run': 'check',
        'outcome': 'ok',
        'exit': 0,
      },
    ],
  };
}

Future<void> pumpWatchView(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

Future<void> tapWatchControl(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  await tester.ensureVisible(target);
  await pumpWatchView(tester);
  await tester.tap(target);
  await pumpWatchView(tester);
}

class WatchScreenHarness {
  WatchScreenHarness({InMemorySecretStore? store})
    : store = store ?? InMemorySecretStore();
  final InMemorySecretStore store;
  final platform = TestWatchDevice();
  late final WatchScreenWire wire;
  late final WatchController controller;
  late final CommandDecisionGuard guard;
  Future<void> prepare(
    WidgetTester tester, {
    required bool phone,
    bool paired = true,
  }) async {
    final side = phone ? WatchSide.phone : WatchSide.mac;
    final pair = (await tester.runAsync(
      () => pairDevices(DateTime.now(), TestSigner()),
    ))!;
    final local = phone ? pair.phone.pair : pair.mac.pair;
    final peer = phone ? pair.mac.pair : pair.phone.pair;
    wire = WatchScreenWire(peer);
    if (paired) {
      await store.write(
        SecretRef('serlink.watch.pair.1.${side.name}'),
        await local.serialize(phone ? 'phone' : 'vault'),
        protection: phone
            ? SecretProtection.biometricCurrentSet
            : SecretProtection.deviceLocal,
      );
    }
    local.close();
    guard = CommandDecisionGuard(
      secrets: store,
      model: ProviderCommandDecisionModel(),
    );
    controller = WatchController(
      side: side,
      platform: platform,
      secrets: store,
      guard: guard,
      pauseMcp: (_) {},
      resumeMcp: (_) {},
      connect: (_, _, _) async => null,
      openWire: (_, _) => wire,
      cloudAvailable: () async => true,
    );
    addTearDown(() {
      controller.dispose();
      peer.close();
    });
    if (!phone) controller.vault(partition: 'vault', unlocked: true);
  }

  Future<void> show(
    WidgetTester tester, {
    required String language,
    double scale = 1,
    bool dark = false,
    Size? size,
    bool native = false,
  }) async {
    final phone = controller.phone;
    if (!native) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize =
          size ?? (phone ? const Size(390, 844) : const Size(960, 700));
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
    }
    final target = phone ? TargetPlatform.iOS : TargetPlatform.macOS;
    final style = phone
        ? (dark ? SerlinkTheme.foruiDarkTouch : SerlinkTheme.foruiLightTouch)
        : (dark ? SerlinkTheme.foruiDark : SerlinkTheme.foruiLight);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchControllerProvider.overrideWithValue(controller),
          commandDecisionGuardProvider.overrideWithValue(guard),
          hostRepositoryProvider.overrideWithValue(_Hosts()),
          identityRepositoryProvider.overrideWithValue(_Keys()),
          knownHostRepositoryProvider.overrideWithValue(_Pins()),
          snippetRepositoryProvider.overrideWithValue(_Snippets()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(language),
          theme: dark
              ? SerlinkTheme.dark(platform: target)
              : SerlinkTheme.light(platform: target),
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            FLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: FTheme(
              data: style(platform: target),
              platform: phone ? FPlatformVariant.iOS : FPlatformVariant.macOS,
              child: child!,
            ),
          ),
          home: const RepaintBoundary(
            key: ValueKey('watch-view'),
            child: WatchScreen(),
          ),
        ),
      ),
    );
    await pumpWatchView(tester);
  }
}
