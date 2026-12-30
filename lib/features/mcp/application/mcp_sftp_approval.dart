import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../../platform/secret_store.dart';
import 'command_decision_guard.dart';

enum McpSftpApprovalMode { standard, bypass, model }

class McpSftpApprovalSettings {
  const McpSftpApprovalSettings({
    this.mode = McpSftpApprovalMode.standard,
    this.revision = '',
    this.modelConsent,
  });

  final McpSftpApprovalMode mode;
  final String revision;

  /// Separate consent to send SFTP metadata to this particular model.
  final String? modelConsent;
}

/// Device-local policy. Terminal permissions never grant file access.
class McpSftpApproval {
  McpSftpApproval(this._secrets);

  static const storageKey = SecretRef('serlink.mcp.sftp-approval.v1');
  final SecretStore _secrets;
  Future<void> _pending = Future.value();
  int _generation = 0;

  int get generation => _generation;

  Future<McpSftpApprovalSettings> read() async {
    try {
      const timeout = Duration(seconds: 10);
      await _pending.timeout(timeout);
      final bytes = await _secrets.read(storageKey).timeout(timeout);
      if (bytes == null) return const McpSftpApprovalSettings();
      final value = jsonDecode(utf8.decode(bytes)) as Map;
      final mode = McpSftpApprovalMode.values.byName(value['mode'] as String);
      final revision = value['revision'] as String;
      final consent = value['modelConsent'] as String?;
      if (revision.isEmpty ||
          (mode == McpSftpApprovalMode.model && (consent ?? '').isEmpty)) {
        throw const FormatException('Invalid SFTP policy');
      }
      return McpSftpApprovalSettings(
        mode: mode,
        revision: revision,
        modelConsent: consent,
      );
    } on Object {
      throw const CommandDecisionException('sftp_approval_unavailable');
    }
  }

  Future<void> save(
    McpSftpApprovalMode mode, {
    CommandDecisionSettings? consentedModel,
  }) {
    if (mode == McpSftpApprovalMode.model &&
        consentedModel?.readyForSftp != true) {
      throw const CommandDecisionException('sftp_model_required');
    }
    _generation++;
    final result = _pending.then(
      (_) => _secrets.write(
        storageKey,
        utf8.encode(
          jsonEncode({
            'mode': mode.name,
            'revision': const Uuid().v4(),
            if (mode == McpSftpApprovalMode.model)
              'modelConsent': consentedModel!.modelRevision,
          }),
        ),
      ),
    );
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
