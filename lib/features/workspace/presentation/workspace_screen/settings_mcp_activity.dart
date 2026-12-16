part of '../workspace_screen.dart';

Future<void> _showMcpActivity(
  BuildContext context,
  WidgetRef ref,
  McpActivityStore store,
) async {
  final session = ref.read(vaultSessionControllerProvider).value;
  if (session == null || session.vaultState != VaultState.unlocked) {
    _showSnackBar(context, context.l10n.settingsMcpAuthorizationUnavailable);
    return;
  }
  await showSerlinkDialog<void>(
    context: context,
    builder: (_) => _McpActivityDialog(store, session.unlockGeneration),
  );
}

class _McpActivityDialog extends ConsumerStatefulWidget {
  const _McpActivityDialog(this.store, this.generation);

  final McpActivityStore store;
  final int generation;

  @override
  ConsumerState<_McpActivityDialog> createState() => _McpActivityDialogState();
}

class _McpActivityDialogState extends ConsumerState<_McpActivityDialog> {
  final _cursors = <int>[];
  var _items = <Map<String, Object?>>[];
  bool _loading = true;
  bool _incomplete = false;
  int? _next;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  bool _unlocked(VaultSessionState? session) =>
      session?.vaultState == VaultState.unlocked &&
      session?.unlockGeneration == widget.generation;

  Future<void> _load({bool clear = false}) async {
    setState(() => _loading = true);
    try {
      if (clear) await widget.store.clear();
      if (!mounted ||
          !_unlocked(ref.read(vaultSessionControllerProvider).value)) {
        return;
      }
      final page = await widget.store.page(
        before: _cursors.lastOrNull,
        limit: 20,
      );
      if (!mounted ||
          !_unlocked(ref.read(vaultSessionControllerProvider).value)) {
        return;
      }
      _items = page['items'] as List<Map<String, Object?>>;
      _next = page['nextCursor'] as int?;
      _incomplete = page['incomplete'] == true;
    } on Object {
      _items = [];
      _next = null;
      _incomplete = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _clear() async {
    final l10n = context.l10n;
    final confirmed = await _confirmDialog(
      context,
      title: l10n.agentActivityClear,
      body: l10n.agentActivityConfirm,
      confirmLabel: l10n.deleteAction,
      destructive: true,
    );
    if (!confirmed ||
        !mounted ||
        !_unlocked(ref.read(vaultSessionControllerProvider).value)) {
      return;
    }
    _cursors.clear();
    await _load(clear: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unlocked = _unlocked(ref.watch(vaultSessionControllerProvider).value);
    final names = unlocked
        ? _mcpHostDisplayNames(ref)
        : const <HostId, String>{};
    return SerlinkDialog(
      title: Text(l10n.agentActivityTitle),
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthMedium),
      content: !unlocked
          ? Text(l10n.settingsMcpAuthorizationUnavailable)
          : SizedBox(
              height: math.min(420.0, MediaQuery.sizeOf(context).height * 0.6),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SerlinkScrollFade(
                      child: ListView.builder(
                        key: ValueKey(_cursors.lastOrNull),
                        primary: false,
                        itemCount: _items.length + 1,
                        itemBuilder: (context, index) {
                          if (index > 0) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _receipt(_items[index - 1], names),
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.agentActivityNotice),
                              if (_incomplete)
                                SerlinkAlert.warning(
                                  message: l10n.agentActivityIncomplete,
                                ),
                              if (_items.isEmpty && !_incomplete)
                                Text(l10n.agentActivityEmpty),
                              Wrap(
                                spacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  SerlinkIconButton(
                                    icon: const Icon(Icons.refresh),
                                    tooltip: l10n.sftpRefreshTooltip,
                                    onPressed: () {
                                      _cursors.clear();
                                      unawaited(_load());
                                    },
                                  ),
                                  if (_cursors.isNotEmpty)
                                    _SettingsTextButton(
                                      onPressed: () {
                                        _cursors.removeLast();
                                        unawaited(_load());
                                      },
                                      child: Text(l10n.agentActivityNewer),
                                    ),
                                  if (_next case final cursor?)
                                    _SettingsTextButton(
                                      onPressed: () {
                                        _cursors.add(cursor);
                                        unawaited(_load());
                                      },
                                      child: Text(l10n.agentActivityOlder),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
            ),
      actions: [
        if (unlocked && !_loading && (_items.isNotEmpty || _incomplete))
          SerlinkTextButton(
            key: const ValueKey('mcp-activity-clear'),
            onPressed: _clear,
            child: Text(l10n.agentActivityClear),
          ),
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.closeAction),
        ),
      ],
    );
  }

  Widget _receipt(Map<String, Object?> item, Map<HostId, String> names) {
    final l10n = context.l10n;
    final title = switch (item['kind']) {
      'command' => l10n.agentActivityCommand,
      'batch' => l10n.agentActivityBatch,
      _ => l10n.joinMetadata([
        item['tool'] as String,
        if (item['action'] case final String operation) operation,
      ]),
    };
    final date = DateTime.parse(item['recordedAt'] as String).toLocal();
    final status = switch (item['outcome'] ?? item['state']) {
      'returned' => l10n.agentActivityReturned,
      'partial' => l10n.agentActivityPartial,
      'error' || 'failed' => l10n.transferStateFailed,
      'finished' => l10n.agentActivityDispatched,
      'exited' => null,
      _ => l10n.agentActivityUnknown,
    };
    final id = item['commandId'] ?? item['taskId'] ?? item['batchId'];
    return _McpCard(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        Text(
          l10n.joinMetadata([
            item['client'] as String,
            if (item['hostId'] case final String id)
              _mcpHostLabel(names, HostId(id)),
            date.toString().split('.').first,
          ]),
        ),
        Text(
          l10n.joinMetadata([
            ?status,
            if (item['exitCode'] case final int code)
              '${l10n.agentActivityExit} $code',
            if (item['error'] case final String code) code,
            if (item['elapsedMs'] case final int ms) '$ms ms',
          ]),
        ),
        if (id != null)
          SelectableText('$id', style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
