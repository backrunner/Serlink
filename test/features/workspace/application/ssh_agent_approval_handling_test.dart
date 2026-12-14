import 'dart:async';
import 'dart:convert';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:serlink/app/app_dependencies.dart';
import 'package:serlink/core/ids/entity_id.dart';
import 'package:serlink/core/logging/offline_diagnostic_logger.dart';
import 'package:serlink/core/security/secret_bytes.dart';
import 'package:serlink/features/hosts/domain/host.dart';
import 'package:serlink/features/mcp/application/mcp_approval_notifications.dart';
import 'package:serlink/features/settings/application/app_language_settings.dart';
import 'package:serlink/features/sftp/application/sftp_connection.dart';
import 'package:serlink/features/ssh/application/connection_profile_resolver.dart';
import 'package:serlink/features/ssh/application/ssh_session_service.dart';
import 'package:serlink/features/ssh/data/ssh_agent_client.dart';
import 'package:serlink/features/ssh/domain/connection_profile.dart';
import 'package:serlink/features/terminal/application/terminal_display_settings.dart';
import 'package:serlink/features/workspace/application/workspace_tab_controller.dart';
import 'package:serlink/features/workspace/domain/workspace_tab.dart';
import 'package:serlink/platform/platform_capabilities.dart';

void main() {
  final host = HostSummary(
    id: HostId('netcup-02'),
    displayName: 'netcup-02',
    hostname: '152.53.118.128',
    port: 22,
    username: 'root',
    authKinds: const {HostAuthKind.sshAgent},
    tags: const {},
    trustState: HostTrustState.trusted,
    createdAt: DateTime.utc(2026, 1, 1),
  );

  ProviderContainer makeContainer({
    required _ControllableSshSessionService ssh,
    required _RecordingNotifications notifications,
    Duration noticeDelay = const Duration(milliseconds: 20),
  }) {
    return ProviderContainer(
      overrides: [
        connectionProfileResolverProvider.overrideWithValue(
          _StaticProfileResolver(host),
        ),
        sshSessionServiceProvider.overrideWithValue(ssh),
        sshAgentApprovalNotificationsProvider.overrideWithValue(notifications),
        sshAgentApprovalNoticeDelayProvider.overrideWithValue(noticeDelay),
        terminalHostDisplaySettingsRepositoryProvider.overrideWithValue(
          const _NoopTerminalHostDisplaySettingsRepository(),
        ),
        terminalDisplaySettingsRepositoryProvider.overrideWithValue(
          const _NoopTerminalDisplaySettingsRepository(),
        ),
        appLanguageProvider.overrideWith(_FixedEnglishLanguageController.new),
        offlineDiagnosticLoggerProvider.overrideWithValue(
          _NoopOfflineLogger(),
        ),
        platformCapabilitiesProvider.overrideWithValue(
          const PlatformCapabilities(
            operatingSystem: 'macos',
            targetPlatform: TargetPlatform.macOS,
          ),
        ),
      ],
    );
  }

  test(
    'transitions to authenticating, surfaces debounced background notice, and dismisses when signing finishes',
    () async {
      final ssh = _ControllableSshSessionService();
      final notifications = _RecordingNotifications();
      final container = makeContainer(
        ssh: ssh,
        notifications: notifications,
        noticeDelay: const Duration(milliseconds: 25),
      );
      addTearDown(container.dispose);

      final controller = container.read(
        workspaceTabControllerProvider.notifier,
      );
      final tab = await controller.openTerminal(host);
      expect(tab, isNotNull);
      final sessionId =
          (tab!.content as TerminalTabContent).primaryPane.sessionId;
      await ssh.openStarted.future;

      controller.handleAgentSigningStateChanged(
        sessionId: sessionId,
        hostId: host.id,
        active: true,
      );

      final authTab = container.read(workspaceTabControllerProvider).activeTab!;
      expect(authTab.lifecycle, SessionLifecycleState.authenticating);
      expect(notifications.shown, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 45));
      expect(notifications.shown, hasLength(1));
      expect(notifications.shown.single.body, contains('netcup-02'));
      expect(notifications.dismissed, isEmpty);

      controller.handleAgentSigningStateChanged(
        sessionId: sessionId,
        hostId: host.id,
        active: false,
      );
      expect(notifications.dismissed, [notifications.shown.single.id]);

      ssh.completeShell();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(
        container.read(workspaceTabControllerProvider).activeTab!.lifecycle,
        SessionLifecycleState.connected,
      );
    },
  );

  test(
    'does not emit background notice when cached agent signing completes quickly',
    () async {
      final ssh = _ControllableSshSessionService();
      final notifications = _RecordingNotifications();
      final container = makeContainer(
        ssh: ssh,
        notifications: notifications,
        noticeDelay: const Duration(milliseconds: 80),
      );
      addTearDown(container.dispose);

      final controller = container.read(
        workspaceTabControllerProvider.notifier,
      );
      final tab = await controller.openTerminal(host);
      final sessionId =
          (tab!.content as TerminalTabContent).primaryPane.sessionId;
      await ssh.openStarted.future;

      controller.handleAgentSigningStateChanged(
        sessionId: sessionId,
        hostId: host.id,
        active: true,
      );
      controller.handleAgentSigningStateChanged(
        sessionId: sessionId,
        hostId: host.id,
        active: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));

      expect(notifications.shown, isEmpty);
      expect(notifications.dismissed, isEmpty);
      ssh.completeShell();
    },
  );

  test(
    'closing a connecting tab cancels in-flight SSH agent signing and dismisses active notice',
    () async {
      final ssh = _ControllableSshSessionService();
      final notifications = _RecordingNotifications();
      final container = makeContainer(
        ssh: ssh,
        notifications: notifications,
        noticeDelay: const Duration(milliseconds: 10),
      );
      addTearDown(container.dispose);

      final controller = container.read(
        workspaceTabControllerProvider.notifier,
      );
      final tab = await controller.openTerminal(host);
      final sessionId =
          (tab!.content as TerminalTabContent).primaryPane.sessionId;
      await ssh.openStarted.future;

      controller.handleAgentSigningStateChanged(
        sessionId: sessionId,
        hostId: host.id,
        active: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(notifications.shown, hasLength(1));

      controller.closeTab(tab.id);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(ssh.cancelledSessions, contains(sessionId));
      expect(notifications.dismissed, [notifications.shown.single.id]);
    },
  );

  test(
    'maps nested SSH agent short_read failure to actionable ssh_agent.sign_timed_out',
    () async {
      final ssh = _ControllableSshSessionService();
      final notifications = _RecordingNotifications();
      final container = makeContainer(ssh: ssh, notifications: notifications);
      addTearDown(container.dispose);

      final controller = container.read(
        workspaceTabControllerProvider.notifier,
      );
      await controller.openTerminal(host);
      await ssh.openStarted.future;

      ssh.failShell(
        SSHAuthAbortError(
          'aborted',
          SSHInternalError(
            const SshAgentException('ssh_agent.short_read', 'socket closed'),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final failedTab =
          container.read(workspaceTabControllerProvider).activeTab!;
      expect(failedTab.lifecycle, SessionLifecycleState.failed);
      expect(failedTab.failure?.code, 'ssh_agent.sign_timed_out');
      expect(failedTab.failure?.message, contains('password manager'));
    },
  );
}

class _FixedEnglishLanguageController extends AppLanguageController {
  @override
  Future<AppLanguage> build() async => AppLanguage.english;
}

class _NoopTerminalHostDisplaySettingsRepository
    implements TerminalHostDisplaySettingsRepository {
  const _NoopTerminalHostDisplaySettingsRepository();

  @override
  Future<TerminalDisplaySettings?> readForHost(HostId hostId) async => null;

  @override
  Future<void> saveForHost(
    HostId hostId,
    TerminalDisplaySettings settings,
  ) async {}

  @override
  Future<void> deleteForHost(HostId hostId) async {}
}

class _NoopTerminalDisplaySettingsRepository
    implements TerminalDisplaySettingsRepository {
  const _NoopTerminalDisplaySettingsRepository();

  @override
  Future<TerminalDisplaySettings> read() async =>
      const TerminalDisplaySettings();

  @override
  Future<void> save(TerminalDisplaySettings settings) async {}

  @override
  Future<void> delete() async {}
}

class _NoopOfflineLogger extends OfflineDiagnosticLogger {
  _NoopOfflineLogger();

  @override
  Future<void> record(
    String event, {
    DiagnosticLogLevel level = DiagnosticLogLevel.info,
    Map<String, Object?> details = const {},
  }) async {}
}

class _StaticProfileResolver implements ConnectionProfileResolver {
  const _StaticProfileResolver(this.host);

  final HostSummary host;

  @override
  Future<ConnectionProfileSnapshot> resolve({
    required HostId hostId,
    required SessionId sessionId,
    int terminalColumns = 80,
    int terminalRows = 24,
  }) async {
    return ConnectionProfileSnapshot(
      sessionId: sessionId,
      hostId: host.id,
      hostname: host.hostname,
      port: host.port,
      username: host.username,
      authMethods: [SshPasswordAuth(password: SecretBytes(utf8.encode('x')))],
    );
  }
}

class _RecordingNotifications extends McpApprovalNotifications {
  final shown = <({String id, String title, String body})>[];
  final dismissed = <String>[];

  @override
  Future<void> showNotice({
    required String id,
    required String title,
    required String body,
    int timeoutMs = 120000,
  }) async {
    shown.add((id: id, title: title, body: body));
  }

  @override
  Future<void> dismissNotice(String id) async {
    dismissed.add(id);
  }
}

class _ControllableSshSessionService
    implements SshSessionService, SshCancellableSessionService {
  final openStarted = Completer<void>();
  final _shellCompleter = Completer<SshShellSession>();
  final cancelledSessions = <SessionId>[];

  void completeShell() {
    if (!_shellCompleter.isCompleted) {
      _shellCompleter.complete(_MinimalShellSession());
    }
  }

  void failShell(Object error) {
    if (!_shellCompleter.isCompleted) {
      _shellCompleter.completeError(error);
    }
  }

  @override
  void cancelConnect(SessionId sessionId) {
    cancelledSessions.add(sessionId);
    failShell(
      const SshAgentException(
        'ssh_agent.sign_cancelled',
        'SSH agent signing was cancelled.',
      ),
    );
  }

  @override
  Future<SshShellSession> openShell(ConnectionProfileSnapshot profile) {
    if (!openStarted.isCompleted) {
      openStarted.complete();
    }
    return _shellCompleter.future;
  }

  @override
  Future<SftpConnection> openSftp(ConnectionProfileSnapshot profile) {
    throw UnimplementedError();
  }

  @override
  Future<void> testConnection(ConnectionProfileSnapshot profile) async {}

  @override
  Future<bool> probeShell({required SessionId sessionId}) async => true;

  @override
  Future<void> startLocalForward({
    required SessionId sessionId,
    required int localPort,
    required String remoteHost,
    required int remotePort,
  }) async {}

  @override
  Future<void> stopLocalForward({required SessionId sessionId}) async {}

  @override
  Future<RemoteForwardBinding> startRemoteForward({
    required SessionId sessionId,
    required String bindHost,
    required int bindPort,
    required String localHost,
    required int localPort,
  }) => throw UnimplementedError();

  @override
  Future<void> stopRemoteForward({required SessionId sessionId}) async {}

  @override
  Future<DynamicForwardBinding> startDynamicForward({
    required SessionId sessionId,
    required String bindHost,
    required int bindPort,
  }) => throw UnimplementedError();

  @override
  Future<void> stopDynamicForward({required SessionId sessionId}) async {}
}

class _MinimalShellSession implements SshShellSession {
  final _done = Completer<void>();
  final _stdout = StreamController<List<int>>.broadcast();
  final _stderr = StreamController<List<int>>.broadcast();

  @override
  Stream<List<int>> get stdout => _stdout.stream;
  @override
  Stream<List<int>> get stderr => _stderr.stream;
  @override
  Future<void> get done => _done.future;
  @override
  Future<void> write(List<int> bytes) async {}
  @override
  Future<void> resize({
    required int columns,
    required int rows,
    int? pixelWidth,
    int? pixelHeight,
  }) async {}
  @override
  Future<void> close() async {
    if (!_done.isCompleted) {
      _done.complete();
    }
    await _stdout.close();
    await _stderr.close();
  }
}
