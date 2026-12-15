part of 'agent_session_bridge.dart';

String _revision(CommandSnippet snippet) => base64Url.encode(
  const DartSha256().hashSync(utf8.encode(jsonEncode(snippet.toJson()))).bytes,
);

Map<String, Object?> _snippetMetadata(CommandSnippet snippet) => {
  'id': snippet.id.value,
  'name': snippet.name,
  'tags': snippet.tags.toList()..sort(),
  'confirmBeforeRun': snippet.confirmBeforeRun,
  'revision': _revision(snippet),
  'updatedAt': snippet.updatedAt.toUtc().toIso8601String(),
};

extension AgentSnippets on AgentSessionBridge {
  Future<CommandSnippet> _checkedSnippet(SnippetId id, String revision) async {
    final value = await _ref.read(snippetRepositoryProvider).read(id);
    if (value == null) throw const McpBridgeException('snippet_not_found');
    if (_revision(value) != revision) {
      throw const McpBridgeException('snippet_changed');
    }
    return value;
  }

  Future<List<Map<String, Object?>>> listSnippets(String client) async {
    final validate = await _snippetAccess(client);
    await _approveOperation(client, AgentOperation.snippetList, '', validate);
    final values = await _ref.read(snippetRepositoryProvider).list();
    validate();
    return values.map(_snippetMetadata).toList();
  }

  Future<void Function()> _snippetAccess(String client) async {
    final generation = _requireUnlockedVault().unlockGeneration;
    final grant = await _ensureDiscovery(client);
    void validate() {
      if (_requireUnlockedVault().unlockGeneration != generation ||
          !_authorization.isValid(grant)) {
        throw const McpBridgeException('authorization_required');
      }
      McpRequestContext.current?.checkActive();
    }

    validate();
    return validate;
  }

  Future<Map<String, Object?>> runSnippet(
    String client,
    Map<String, dynamic> args,
  ) async {
    final session = SessionId(args['sessionId'] as String);
    final owner = _requireAuthorizedSession(client, session);
    final generation = _requireUnlockedVault().unlockGeneration;
    final value = await _checkedSnippet(
      SnippetId(args['snippetId'] as String),
      args['revision'] as String,
    );
    if (!identical(_requireAuthorizedSession(client, session), owner) ||
        generation != _requireUnlockedVault().unlockGeneration) {
      throw const McpBridgeException('authorization_required');
    }
    return _startJob(
      clientName: client,
      sessionId: session,
      command: value.command,
      snippet: value,
      cwd: args['cwd'] as String?,
      maxChars: args['maxChars'] as int? ?? 65536,
      wait: Duration(
        milliseconds: (args['timeoutMs'] as int? ?? 1000).clamp(0, 30000),
      ),
    );
  }

  Future<Map<String, Object?>> editSnippet(
    String client,
    AgentOperation operation,
    Map<String, dynamic> args,
  ) {
    // Serialize edits from concurrent clients and check the revision again
    // after the prompt in case sync or a user edit changed it.
    final result = _snippetQueue.then((_) async {
      final validate = await _snippetAccess(client);
      final previous = operation == AgentOperation.snippetCreate
          ? null
          : await _checkedSnippet(
              SnippetId(args['snippetId'] as String),
              args['revision'] as String,
            );
      validate();
      final writing =
          operation == AgentOperation.snippetCreate ||
          operation == AgentOperation.snippetUpdate;
      final draft = writing
          ? SnippetDraft(
              name: args['name'] as String,
              command: args['command'] as String,
              tags:
                  (args['tags'] as List?)?.cast<String>().toSet() ??
                  previous?.tags ??
                  {},
              confirmBeforeRun:
                  args['confirmBeforeRun'] as bool? ??
                  previous?.confirmBeforeRun ??
                  true,
            )
          : null;
      if (draft != null) {
        if (draft.name.trim().isEmpty ||
            draft.command.trim().isEmpty ||
            draft.name.contains(RegExp(r'[\x00-\x1f\x7f]'))) {
          throw const McpBridgeException('invalid_arguments');
        }
        _validateSnippetDraft(draft);
      }
      final details = [
        if (previous != null) jsonEncode(previous.name),
        if (draft != null)
          jsonEncode({
            'name': draft.name,
            'tags': draft.tags.toList(),
            'confirmBeforeRun': draft.confirmBeforeRun,
          }),
        if (draft != null)
          draft.command
        else if (previous != null)
          previous.command,
      ].join('\n\n');
      await _approveOperation(client, operation, details, validate);
      if (previous != null) {
        await _checkedSnippet(previous.id, _revision(previous));
      }
      validate();
      if (operation == AgentOperation.snippetRead) {
        return {..._snippetMetadata(previous!), 'command': previous.command};
      }
      final writer = _ref.read(snippetWriteServiceProvider);
      if (operation == AgentOperation.snippetDelete) {
        await writer.delete(previous!.id);
        validate();
        return <String, Object?>{'deleted': previous.id.value};
      }
      final saved = previous == null
          ? await writer.create(draft!)
          : await writer.update(previous.id, draft!);
      validate();
      return _snippetMetadata(saved);
    });
    _snippetQueue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  void _validateSnippetDraft(SnippetDraft draft) {
    try {
      McpCommandApproval.validateInput(
        draft.command,
        rawInput: false,
        script: true,
      );
    } on CommandDecisionException catch (e) {
      throw McpBridgeException('command_blocked', e.code);
    }
    final risk = _riskPolicy.assess(draft.command, destructiveOnly: true);
    if (risk.level == CommandRiskLevel.blocked) {
      throw McpBridgeException('command_blocked', risk.matchedRule);
    }
  }
}
