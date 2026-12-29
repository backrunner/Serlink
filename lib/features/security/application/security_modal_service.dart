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

/// For the activity record only. Closing the mirror never grants a command.
enum ReviewClosure { cancelled, approvedOnMac, deniedOnMac, timedOut }

/// A second view of the active dialog. It cannot grant a longer-lived scope.
abstract interface class RemoteCommandReview {
  Future<bool> get answer;
  void withdraw({ReviewClosure reason = ReviewClosure.cancelled});
}

typedef CommandReviewMirror = RemoteCommandReview? Function(
  AgentCommandPrompt prompt,
  Duration remaining,
);

class AgentCommandPrompt {
  const AgentCommandPrompt({
    required this.clientName,
    required this.hostDisplayName,
    required this.command,
    required this.ruleDescription,
    this.allowSession = true,
    this.isolatedShell = false,
    this.rawInput = false,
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
  final bool rawInput;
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
    this.directoryFiles,
    this.continuation = false,
  });

  final String clientName;
  final String hostDisplayName;
  final String localPath;
  final String remotePath;
  final int sizeBytes;
  final List<String>? directoryFiles;
  final bool continuation;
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

/// Dedicated full-dialog consent for actions outside terminal execution.
/// A modal service without this capability must fail closed.
enum AgentOperation {
  batch,
  snippetList,
  snippetRead,
  snippetCreate,
  snippetUpdate,
  snippetDelete,
  fileRead,
  fileWrite,
  fileMkdir,
  fileRename,
  fileChmod,
  fileDelete,
  fileRmdir,
  forward,
  reconnect,
}

abstract interface class AgentOperationApproval {
  Future<AgentAccessDecision> confirmOperation({
    required String clientName,
    required AgentOperation action,
    required String details,
  });
}
