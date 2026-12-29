import 'dart:convert';

import '../../../core/ids/entity_id.dart';
import '../../hosts/domain/host.dart';
import '../../identities/domain/identity.dart';
import '../../mcp/data/command_risk_policy.dart';
import '../../mcp/domain/command_risk.dart';
import '../../snippets/domain/snippet.dart';
import '../../ssh/application/known_host_repository.dart';
import 'watch_protocol.dart';

enum WatchMode { approvals, onDemand, continuous }

/// Only retain the selected route, never the source host's startup scripts,
/// forwards, directory defaults or other unreviewed work.
class WatchHost {
  WatchHost(HostConfig config, Map<IdentityId, IdentityConfig> identities)
    : id = config.id,
      displayName = config.displayName,
      hostname = config.hostname,
      port = config.port,
      configuredUser = config.username,
      username = login(config, identities),
      identityRevisions = Map.unmodifiable({
        for (final id in config.identityIds)
          if (identities[id] case final identity?)
            id: watchDigest(identity.toJson()),
      }),
      trustState = config.trustState,
      identityIds = List.unmodifiable(config.identityIds),
      jumpHostIds = List.unmodifiable(config.jumpHostIds),
      revision = watchDigest(config.toJson());

  final HostId id;
  final String displayName, hostname, username, configuredUser, revision;
  final Map<IdentityId, String> identityRevisions;
  static String login(
    HostConfig host,
    Map<IdentityId, IdentityConfig> identities,
  ) {
    for (final id in host.identityIds) {
      if (identities[id]?.sshPasswordUsername case final login?) return login;
    }
    return host.username;
  }

  static bool separate(IdentityConfig key, Iterable<IdentityConfig> current) {
    if (key.kind != IdentityKind.privateKey || key.secretRecordId == null) {
      return false;
    }
    final fingerprint = key.publicKeyFingerprint?.trim();
    return !current.any(
      (other) =>
          key.id == other.id ||
          key.secretRecordId == other.secretRecordId ||
          fingerprint != null &&
              fingerprint.isNotEmpty &&
              fingerprint == other.publicKeyFingerprint?.trim(),
    );
  }

  final int port;
  final HostTrustState trustState;
  final List<IdentityId> identityIds;
  final List<HostId> jumpHostIds;
}

/// No secrets or reference to the unlocked vault. Snippets are immutable
/// reviewed revisions. Only the Mac can construct or expand this grant.
class WatchPlan {
  WatchPlan({
    required HostConfig host,
    Map<IdentityId, IdentityConfig> identities = const {},
    required this.pin,
    required this.mode,
    required this.minutes,
    this.interval = 15,
    this.identity,
    this.account,
    this.check,
    this.repair,
    this.automaticRepair = false,
    this.takeover = false,
    this.interactive = false,
    this.mirror = false,
    this.codex,
    this.shareOutput = false,
    this.triage = false,
  }) : host = WatchHost(host, identities);

  final WatchHost host;
  final KnownHostRecord pin;
  final WatchMode mode;
  final int minutes;
  final int interval;
  final IdentityConfig? identity;
  final String? account;
  final CommandSnippet? check;
  final CommandSnippet? repair;
  final bool automaticRepair;
  final bool takeover;
  final bool interactive;
  final bool mirror;
  final String? codex;
  final bool shareOutput;
  final bool triage;

  static const durations = [15, 60, 240, 480, 720, 1440];
  static const intervals = [5, 15, 30, 60];
  static const basicCheck = 'uptime && df -Pk /';
  String get healthCommand => check?.command ?? basicCheck;
  String get name =>
      host.displayName.isEmpty ? host.hostname : host.displayName;
  bool get approvalsOnly => mode == WatchMode.approvals;
  bool get reviewsMcp => approvalsOnly || mirror;
  bool get dedicated => identity != null;

  void validate(CommandRiskPolicy policy) {
    if (!durations.contains(minutes) ||
        !intervals.contains(interval) ||
        name.length > 192 ||
        host.hostname.length > 255 ||
        watchUnsafeText(name) ||
        watchUnsafeText(host.hostname) ||
        host.username.length > 128 ||
        watchUnsafeText(host.username) ||
        host.trustState == HostTrustState.changed ||
        pin.hostId != host.id ||
        pin.hostname != host.hostname ||
        pin.port != host.port ||
        pin.fingerprint.isEmpty ||
        pin.algorithm.isEmpty) {
      throw const WatchException('trust');
    }
    if (codex == null && (shareOutput || triage) ||
        codex != null &&
            (!codex!.startsWith('/') ||
                !codex!.endsWith('/codex') ||
                watchUnsafeText(codex!))) {
      throw const WatchException('planner');
    }
    if (interactive && !takeover || !dedicated && account != null) {
      throw const WatchException('scope');
    }
    if (approvalsOnly &&
        (dedicated ||
            takeover ||
            codex != null ||
            check != null ||
            repair != null ||
            automaticRepair)) {
      throw const WatchException('scope');
    }
    if (dedicated &&
        (identity!.kind != IdentityKind.privateKey ||
            identity!.secretRecordId == null ||
            host.identityIds.contains(identity!.id) ||
            !RegExp(r'^[a-z_][a-z0-9_-]{0,62}$').hasMatch(account ?? '') ||
            account == 'root' ||
            account == host.username ||
            account == host.configuredUser ||
            host.jumpHostIds.isNotEmpty)) {
      throw const WatchException('identity');
    }
    if (check != null &&
        (check!.confirmBeforeRun ||
            !automaticAllowed(policy, check!.command))) {
      throw const WatchException('check');
    }
    if (repair != null &&
        (check == null ||
            repair!.id == check!.id ||
            !reviewable(policy, repair!.command))) {
      throw const WatchException('repair');
    }
    if (automaticRepair &&
        (repair == null ||
            repair!.confirmBeforeRun ||
            !automaticAllowed(policy, repair!.command))) {
      throw const WatchException('repair');
    }
  }

  static bool reviewable(CommandRiskPolicy policy, String text) {
    if (text.trim().isEmpty ||
        utf8.encode(text).length > 4096 ||
        watchUnsafeText(text, multiline: true)) {
      return false;
    }
    final risk = policy.assess(text, destructiveOnly: true);
    return risk.level != CommandRiskLevel.blocked &&
        !risk.disconnectRisk &&
        !const {
          'system_power',
          'remote_access_lockout',
          'iptables_flush',
        }.contains(risk.matchedRule);
  }

  static bool automaticAllowed(CommandRiskPolicy policy, String text) =>
      reviewable(policy, text) &&
      policy.assess(text).level == CommandRiskLevel.safe;

  Set<VaultRecordId> get records => {
    VaultRecordId('host:${host.id.value}'),
    VaultRecordId('known_host:${host.id.value}'),
    for (final id in host.identityIds) ...[
      VaultRecordId('identity:${id.value}'),
      VaultRecordId('secret:${id.value}'),
    ],
    if (identity != null) ...[
      VaultRecordId('identity:${identity!.id.value}'),
      identity!.secretRecordId!,
    ],
    if (check != null) VaultRecordId('snippet:${check!.id.value}'),
    if (repair != null) VaultRecordId('snippet:${repair!.id.value}'),
  };

  WatchJson describe() => {
    'name': name,
    'endpoint': '${host.hostname}:${host.port}',
    'pin': pin.fingerprint,
    'mode': mode.name,
    'dedicated': dedicated,
    'takeover': takeover,
    'interactive': interactive,
    'mirror': reviewsMcp,
    'codex': codex != null,
    'shareOutput': shareOutput,
    'triage': triage,
    if (!approvalsOnly) ...{
      'interval': interval,
      'autoRepair': automaticRepair,
      'check': healthCommand,
      if (repair != null) 'repair': repair!.command,
    },
  };
}

// A reviewer must see exactly the command that will be sent. Never strip
// controls, reorder bidirectional text, or truncate a command for approval.
final _forbidden = RegExp(
  r'[\x00-\x09\x0b-\x1f\x7f-\x9f\u00ad\u061c\u200b-\u200f\u2028-\u202e\u2066-\u2069\ufeff]',
);
bool watchUnsafeText(String value, {bool multiline = false}) =>
    _forbidden.hasMatch(value) || (!multiline && value.contains('\n'));

String watchPreview(String value, int maxChars) {
  final cleaned = value.replaceAll(_forbidden, ' ');
  if (cleaned.length <= maxChars) return cleaned;
  if (maxChars < 1) return '';
  if (maxChars == 1) return '…';
  final cut = maxChars - 1;
  final end = cleaned.codeUnitAt(cut - 1);
  return '${cleaned.substring(0, end >= 0xd800 && end <= 0xdbff ? cut - 1 : cut)}…';
}
