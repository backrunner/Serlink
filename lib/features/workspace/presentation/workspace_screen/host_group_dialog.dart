part of '../workspace_screen.dart';

const _inlineGroupLimit = 8;

String _groupOptionLabel(AppLocalizations l10n, String option) =>
    switch (option) {
      '' => l10n.hostGroupNone,
      _kNewGroupSentinel => l10n.hostGroupNew,
      _ => option,
    };

Future<String?> _pickHostGroup(
  BuildContext context,
  List<String> groups,
  String selected,
) {
  final l10n = context.l10n;
  return showSerlinkFormDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (context) => SerlinkDialog(
      title: Text(l10n.hostGroupLabel),
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthPrompt),
      content: _SearchableOptions<String>(
        keyPrefix: 'host-group',
        hint: l10n.searchAction,
        items: ['', _kNewGroupSentinel, ...groups],
        filter: (options, query) {
          final term = normalizeWorkspaceSearchQuery(query);
          if (term == null) return options;
          return [
            for (final option in options)
              if (_groupOptionLabel(l10n, option).toLowerCase().contains(term))
                option,
          ];
        },
        onUniqueSubmit: (option) => Navigator.pop(context, option),
        itemBuilder: (option) => Semantics(
          selected: option == selected,
          child: SerlinkPressable(
            key: ValueKey('host-group-option-$option'),
            onTap: () => Navigator.pop(context, option),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: [
                Icon(
                  switch (option) {
                    '' => Icons.folder_off_outlined,
                    _kNewGroupSentinel => Icons.create_new_folder_outlined,
                    _ => Icons.folder_outlined,
                  },
                  size: 18,
                  color: context.tokens.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(_groupOptionLabel(l10n, option))),
                if (option == selected)
                  Icon(
                    Icons.check,
                    size: 18,
                    color: context.tokens.accentPrimary,
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelAction),
        ),
      ],
    ),
  );
}

SerlinkMenuAction _newHostGroupAction(BuildContext context, {HostId? hostId}) {
  return SerlinkMenuAction(
    label: context.l10n.hostGroupNew,
    icon: Icons.create_new_folder_outlined,
    onPressed: () => _createHostGroup(context, hostId: hostId),
  );
}

Future<void> _createHostGroup(BuildContext context, {HostId? hostId}) =>
    showSerlinkFormDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _HostGroupDialog(hostId: hostId),
    );

class _HostGroupDialog extends ConsumerStatefulWidget {
  const _HostGroupDialog({required this.hostId});

  final HostId? hostId;

  @override
  ConsumerState<_HostGroupDialog> createState() => _HostGroupDialogState();
}

class _HostGroupDialogState extends ConsumerState<_HostGroupDialog> {
  final _name = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty || name == _kNewGroupSentinel) {
      setState(() => _error = l10n.hostGroupNameRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final groups = ref.read(hostGroupRepositoryProvider);
      final names = {
        ...await groups.list(),
        for (final host in await ref.read(hostRepositoryProvider).list())
          if (host.groupId != null) host.groupId!,
      };
      if (!mounted) return;
      if (names.any(
        (existing) => existing.toLowerCase() == name.toLowerCase(),
      )) {
        setState(() {
          _saving = false;
          _error = l10n.hostGroupNameExists;
        });
        return;
      }
      if (widget.hostId case final hostId?) {
        // Moving the host also persists the new group.
        await _moveHostToGroup(ref, hostId, name);
      } else {
        await groups.save(name);
        if (!mounted) return;
        ref.invalidate(hostGroupNamesProvider);
        ref
            .read(_workspaceSearchQueryProvider(WorkspaceArea.hosts).notifier)
            .clear();
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = widget.hostId == null
              ? l10n.hostGroupSaveFailed
              : l10n.hostGroupMoveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopScope(
      canPop: !_saving,
      child: SerlinkDialog(
        maxWidth: _adaptiveDialogWidth(context, _dialogWidthCompact),
        title: Text(l10n.hostGroupCreateTitle),
        content: SerlinkTextField(
          key: const ValueKey('host-group-name-field'),
          controller: _name,
          autofocus: true,
          enabled: !_saving,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: l10n.hostGroupNewHint,
            errorText: _error,
          ),
        ),
        actions: [
          SerlinkTextButton(
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.cancelAction),
          ),
          SerlinkFilledButton(
            key: const ValueKey('host-group-create-button'),
            onPressed: _saving ? null : _save,
            child: Text(_saving ? l10n.savingAction : l10n.createAction),
          ),
        ],
      ),
    );
  }
}
