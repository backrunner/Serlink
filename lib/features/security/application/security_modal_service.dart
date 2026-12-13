import '../../ssh/application/ssh_session_service.dart';
import '../../sync/domain/webdav_tls_certificate_details.dart';

enum ExportDecision { cancel, confirm }

enum DestructiveDecision { cancel, confirm }

enum CertificateTrustDecision { cancel, trustAndSave }

enum AgentAccessDecision { deny, allow }

enum AgentCommandDecision { deny, allowOnce, allowSession, allowTask }

class AgentAccessPrompt {
  const AgentAccessPrompt({
    required this.clientName,
    required this.hostDisplayName,
    required this.hostId,
    this.discoveryStrict,
    this.existingSessionId,
    this.rememberClient = false,
  });

  final String clientName;
  final String hostDisplayName;
  final String hostId;

  /// Non-null for discovery consent; true limits it to names and IDs.
  final bool? discoveryStrict;

  /// A separate consent to read and control this existing connection.
  final String? existingSessionId;
  final bool rememberClient;
}

class AgentCommandPrompt {
  const AgentCommandPrompt({
    required this.clientName,
    required this.hostDisplayName,
    required this.command,
    required this.ruleDescription,
    this.allowSession = true,
    this.isolatedShell = false,
    this.workingDirectory,
    this.taskDirectory,
    this.disconnectRisk = false,
  });

  final String clientName;
  final String hostDisplayName;
  final String command;
  final String ruleDescription;
  final bool allowSession;

  final bool isolatedShell;
  final String? workingDirectory;

  /// Non-null only for recognizable operations in an explicit isolated cwd.
  /// The UI must disclose file replacement and remote symlink limitations.
  final String? taskDirectory;

  /// True when running [command] may drop the active SSH session or lock out
  /// remote access to the host.
  final bool disconnectRisk;

  bool get hasDisconnectRisk =>
      disconnectRisk ||
      const {
        'system_power',
        'remote_access_lockout',
        'iptables_flush',
      }.contains(ruleDescription);
}

class AgentUploadPrompt {
  const AgentUploadPrompt({
    required this.clientName,
    required this.hostDisplayName,
    required this.localPath,
    required this.remotePath,
    required this.sizeBytes,
  });

  final String clientName;
  final String hostDisplayName;
  final String localPath;
  final String remotePath;
  final int sizeBytes;
}

class ExportPreview {
  const ExportPreview({
    required this.title,
    required this.encrypted,
    required this.sensitiveFields,
  });

  final String title;
  final bool encrypted;
  final List<String> sensitiveFields;
}

abstract interface class SecurityModalService {
  Future<HostKeyDecision> confirmHostKey(HostKeyPrompt prompt);
  Future<CertificateTrustDecision> confirmWebDavCertificate(
    WebDavTlsCertificateDetails certificate,
  );
  Future<ExportDecision> confirmExport(ExportPreview preview);
  Future<DestructiveDecision> confirmDestructiveAction(String title);
  Future<bool> confirmMultilinePaste(String preview);
  Future<AgentAccessDecision> confirmAgentAccess(AgentAccessPrompt prompt);
  Future<AgentCommandDecision> confirmAgentCommand(AgentCommandPrompt prompt);
  Future<AgentAccessDecision> confirmAgentUpload(AgentUploadPrompt prompt);
}
