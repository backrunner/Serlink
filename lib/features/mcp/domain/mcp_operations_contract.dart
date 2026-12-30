part of 'mcp_contract.dart';

final _pageFields = <String, JsonSchema>{
  'query': JsonSchema.string(
    maxLength: 256,
    description: 'Case-insensitive search of visible fields.',
  ),
  'cursor': JsonSchema.integer(
    minimum: 0,
    description: 'Start at zero, then use nextCursor with the same filters.',
  ),
  'limit': JsonSchema.integer(
    minimum: 1,
    maximum: 200,
    description: 'Page size, default 50.',
  ),
};
final _itemKind = JsonSchema.string(
  enumValues: ['file', 'directory'],
  description: 'Default file. Directory recursively transfers the tree.',
);
final _session = JsonSchema.string(
  minLength: 1,
  description: 'Your controlled session ID.',
);
final _wait = JsonSchema.integer(minimum: 0, maximum: 30000);
final _snippetRef = <String, JsonSchema>{
  'snippetId': JsonSchema.string(minLength: 1),
  'revision': JsonSchema.string(
    minLength: 1,
    description: 'Exact revision from list_snippets.',
  ),
};
final _draftFields = <String, JsonSchema>{
  'name': JsonSchema.string(minLength: 1, maxLength: 256),
  'command': JsonSchema.string(minLength: 1, maxLength: 262144),
  'tags': JsonSchema.array(
    items: JsonSchema.string(maxLength: 128),
    maxItems: 64,
  ),
  'confirmBeforeRun': JsonSchema.boolean(
    description: 'Default true on create. Omit on update to preserve.',
  ),
};
final _targets = JsonSchema.array(
  items: JsonSchema.string(minLength: 1),
  minItems: 1,
  maxItems: 16,
  uniqueItems: true,
);
final _batchFields = <String, JsonSchema>{
  'hostIds': _targets,
  'sessionIds': _targets,
  'command': JsonSchema.string(minLength: 1, maxLength: 262144),
  'cwd': JsonSchema.string(),
  'preview': JsonSchema.boolean(
    description: 'Defaults true. Review targets before submitting with false.',
  ),
  'concurrency': JsonSchema.integer(minimum: 1, maximum: 4),
  'stopOnFailure': JsonSchema.boolean(
    description: 'Default true. Already running commands may finish.',
  ),
};

MapEntry<String, SerlinkMcpTool> _operation(
  String suffix,
  String description,
  Map<String, JsonSchema> properties,
  List<String> required,
) {
  final name = 'serlink_$suffix';
  return MapEntry(
    name,
    SerlinkMcpTool(
      name: name,
      description: description,
      inputSchema: JsonSchema.object(
        properties: properties,
        required: required,
        additionalProperties: false,
      ),
    ),
  );
}

final _operations = Map.fromEntries([
  _operation(
    'history',
    'Read local tool receipts and command or batch outcomes across restarts for this grant. Unknown means verify remote state and never replay. No source or output. Use nextCursor for older records.',
    {
      'kind': JsonSchema.string(enumValues: ['tool', 'command', 'batch']),
      'id': JsonSchema.string(
        minLength: 1,
        description: 'Exact receipt, command or batch ID.',
      ),
      'cursor': JsonSchema.integer(minimum: 1),
      'limit': JsonSchema.integer(minimum: 1, maximum: 100),
    },
    [],
  ),
  _operation(
    'list_snippets',
    'Request names, tags, IDs and revisions only. Returns items, hasMore and nextCursor.',
    {..._pageFields, 'tag': JsonSchema.string()},
    [],
  ),
  _operation(
    'get_snippet',
    'Request separate one-time consent to share this snippet source. Keep secret values out of snippets.',
    _snippetRef,
    ['snippetId', 'revision'],
  ),
  _operation(
    'run_snippet',
    'Run the exact stored revision as a managed job. Respects confirmation and command policy. Source stays private. Poll command_status.',
    {
      ..._snippetRef,
      'sessionId': _session,
      'cwd': JsonSchema.string(),
      'timeoutMs': _wait,
      'maxChars': JsonSchema.integer(minimum: 1, maximum: 65536),
    },
    ['sessionId', 'snippetId', 'revision'],
  ),
  _operation(
    'create_snippet',
    'Save a new snippet with in-app approval. Does not execute it.',
    _draftFields,
    ['name', 'command'],
  ),
  _operation(
    'update_snippet',
    'Replace a snippet after approval. Omitted tags and confirmation settings are preserved.',
    {..._snippetRef, ..._draftFields},
    ['snippetId', 'revision', 'name', 'command'],
  ),
  _operation(
    'delete_snippet',
    'Delete a snippet at the specified revision after confirmation. Deletion can sync.',
    _snippetRef,
    ['snippetId', 'revision'],
  ),
  _operation(
    'list_transfers',
    'Recover transfers in this SFTP session, newest first. Returns items, hasMore and nextCursor.',
    {
      'sessionId': _session,
      ..._pageFields,
      'includeHistory': JsonSchema.boolean(
        description: 'Include completed and interrupted tasks from prior sessions on this host with the same grant. Historical IDs support explicit retry or continuation.',
      ),
      'state': JsonSchema.string(
        enumValues: [
          'queued',
          'running',
          'paused',
          'completed',
          'canceled',
          'failed',
        ],
      ),
    },
    ['sessionId'],
  ),
  _operation(
    'transfer_continue',
    'Only on explicit request for a failed or canceled regular file. New ID and fresh SFTP policy check. Upload verifies the remote prefix against a new snapshot. Download needs expected full sha256 and writes a fresh file. No fallback to restart.',
    {
      'sessionId': _session,
      'taskId': JsonSchema.string(minLength: 1),
      'sha256': JsonSchema.string(
        pattern: r'^[0-9a-fA-F]{64}$',
        description: 'Required only for downloads. Use the expected SHA-256 from a trusted source.',
      ),
    },
    ['sessionId', 'taskId'],
  ),
  for (final action in ['pause', 'resume', 'retry'])
    _operation(
      'transfer_$action',
      action == 'retry'
          ? 'Only on explicit request after failure or cancellation. Restarts from zero with a new task ID and fresh SFTP policy check.'
          : 'Apply $action to a live transfer owned by this SFTP session.',
      {'sessionId': _session, 'taskId': JsonSchema.string()},
      ['sessionId', 'taskId'],
    ),
  _operation(
    'sftp_manage',
    'Read a bounded UTF-8 preview, calculate SHA-256, write text, mkdir, rename, chmod or remove a file or empty directory. Use rename with destination, sha256 and atomic=true for checked POSIX replacement of a staged upload. No automatic cleanup on failure.',
    {
      'sessionId': _session,
      'path': JsonSchema.string(),
      'action': JsonSchema.string(
        enumValues: [
          'read',
          'sha256',
          'write',
          'mkdir',
          'rename',
          'chmod',
          'delete',
          'rmdir',
        ],
      ),
      'destination': JsonSchema.string(),
      'mode': JsonSchema.string(pattern: r'^[0-7]{3}$'),
      'text': JsonSchema.string(maxLength: 65536),
      'maxBytes': JsonSchema.integer(minimum: 1, maximum: 65536),
      'sha256': JsonSchema.string(pattern: r'^[0-9a-fA-F]{64}$'),
      'atomic': JsonSchema.boolean(),
    },
    ['sessionId', 'action', 'path'],
  ),
  _operation(
    'sftp_batch',
    'Queue up to 16 uploads or downloads in order. SFTP policy applies separately to each item. Stop at the first failure. Recover accepted tasks with list_transfers. Never replay a batch.',
    {
      'sessionId': _session,
      'direction': JsonSchema.string(enumValues: ['upload', 'download']),
      'items': JsonSchema.array(
        minItems: 1,
        maxItems: 16,
        items: JsonSchema.object(
          properties: {
            'remotePath': JsonSchema.string(),
            'localPath': JsonSchema.string(),
            'itemKind': _itemKind,
          },
          required: ['remotePath'],
          additionalProperties: false,
        ),
      ),
    },
    ['sessionId', 'direction', 'items'],
  ),
  _operation(
    'reconnect_session',
    'Request a fresh connection for a failed or disconnected session. Never replays commands.',
    {'sessionId': _session},
    ['sessionId'],
  ),
  _operation(
    'local_forward',
    'Manage an approved loopback-only port forward for a new agent terminal. Both ports required for start. Stops on release.',
    {
      'sessionId': _session,
      'action': JsonSchema.string(enumValues: ['start', 'status', 'stop']),
      'localPort': JsonSchema.integer(minimum: 1024, maximum: 65535),
      'remotePort': JsonSchema.integer(minimum: 1, maximum: 65535),
    },
    ['sessionId', 'action'],
  ),
  _operation(
    'batch_exec',
    'Preview or submit one complete job per distinct host. Supply either hostIds or sessionIds. Requires approval and per-target command checks. Poll batch_control. Never replay accepted work.',
    _batchFields,
    ['command'],
  ),
  _operation(
    'batch_control',
    'List, inspect, interrupt or release batches. Inspect individual jobs with command_status. Release after draining results, closing auto-opened sessions.',
    {
      'action': JsonSchema.string(
        enumValues: ['list', 'status', 'cancel', 'release'],
      ),
      'batchId': JsonSchema.string(),
      'waitMs': _wait,
      'afterCompleted': JsonSchema.integer(
        minimum: 0,
        maximum: 16,
        description: 'With waitMs, return on the next target result. Pass the last completedCount, initially 0. Omit to wait for all.',
      ),
      'includeOutput': JsonSchema.boolean(
        description: 'Include first page per target on status. Continue with command_status.',
      ),
      'maxChars': JsonSchema.integer(minimum: 1, maximum: 4096),
    },
    ['action'],
  ),
]);
