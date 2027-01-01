part of '../workspace_screen.dart';

class _SnippetsSurface extends ConsumerWidget {
  const _SnippetsSurface();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final vaultSession = ref.watch(vaultSessionControllerProvider);
    final searchQuery = ref.watch(
      _workspaceSearchQueryProvider(WorkspaceArea.snippets),
    );
    final mobile = ref.watch(
      platformCapabilitiesProvider.select(
        (capabilities) => capabilities.prefersMobileWorkspaceShell,
      ),
    );

    return vaultSession.when(
      skipLoadingOnReload: false,
      skipLoadingOnRefresh: false,
      loading: () => _PlaceholderSurface(
        title: l10n.snippetsTitle,
        body: l10n.snippetsLoading,
        loading: true,
      ),
      error: (error, stackTrace) => _PlaceholderSurface(
        title: l10n.snippetsTitle,
        body: error.toString(),
      ),
      data: (session) {
        if (session.vaultState != VaultState.unlocked) {
          return _VaultAccessSurface(session: session);
        }
        final snippets = ref.watch(snippetsProvider(session.unlockGeneration));
        return snippets.when(
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          loading: () => _PlaceholderSurface(
            title: l10n.snippetsTitle,
            body: l10n.snippetsLoading,
            loading: true,
          ),
          error: (error, stackTrace) => _PlaceholderSurface(
            title: l10n.snippetsTitle,
            body: error.toString(),
          ),
          data: (items) {
            final filteredItems = filterCommandSnippets(items, searchQuery);
            return Column(
              children: [
                if (!mobile)
                  _SnippetsHeader(
                    count: filteredItems.length,
                    onAdd: () => _showSnippetDialog(context),
                  ),
                Expanded(
                  child: items.isEmpty
                      ? _SnippetsEmptyState(
                          onAdd: () => _showSnippetDialog(context),
                        )
                      : filteredItems.isEmpty
                      ? _PlaceholderSurface(
                          icon: Icons.search_off_outlined,
                          title: l10n.hostsNoMatchesTitle,
                          body: l10n.snippetsNoMatchesBody,
                        )
                      : SerlinkScrollFade(
                          child: ListView.separated(
                            key: const PageStorageKey('snippets-list'),
                            padding: mobile
                                ? _mobileSurfaceListPadding
                                : SerlinkSizes.listPadding,
                            itemCount: filteredItems.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final snippet = filteredItems[index];
                              return _SnippetRow(
                                snippet: snippet,
                                onInsert: () => _insertSnippet(
                                  context,
                                  ref,
                                  snippet,
                                  submit: false,
                                ),
                                onRun: () => _insertSnippet(
                                  context,
                                  ref,
                                  snippet,
                                  submit: true,
                                ),
                                onEdit: () => _showSnippetDialog(
                                  context,
                                  snippet: snippet,
                                ),
                                onDelete: () =>
                                    _deleteSnippet(context, ref, snippet),
                              );
                            },
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SnippetsHeader extends ConsumerWidget {
  const _SnippetsHeader({required this.count, required this.onAdd});

  final int count;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return _WorkspaceListHeader(
      title: l10n.snippetsTitle,
      count: count,
      beforeAction: const _WorkspaceHeaderSearch(area: WorkspaceArea.snippets),
      action: SerlinkTooltip(
        message: l10n.snippetsAddTooltip,
        child: SerlinkIconButton(
          key: const ValueKey('add-snippet-button'),
          onPressed: onAdd,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}

class _WorkspaceListHeader extends StatelessWidget {
  const _WorkspaceListHeader({
    required this.title,
    required this.count,
    this.status,
    this.beforeAction,
    this.action,
  });

  final String title;
  final int count;
  final Widget? status;
  final Widget? beforeAction;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep the search field in the same row while filtering changes the
        // counts and the active-transfer status appears or disappears.
        final stacked =
            beforeAction != null && constraints.maxWidth < 200 + 255 * scale;
        final toolbar = SurfaceToolbar(
          height: math.max(SerlinkSizes.pageHeaderHeight, 30 * scale),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: t.textPrimary,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CountBadge(count: count),
                    if (status != null) ...[const SizedBox(width: 8), status!],
                  ],
                ),
              ),
              if (!stacked && beforeAction != null) ...[
                const SizedBox(width: 8),
                SizedBox(
                  width: (constraints.maxWidth - 340 * scale)
                      .clamp(150, 300)
                      .toDouble(),
                  child: beforeAction!,
                ),
                const SizedBox(width: 8),
              ],
              ?action,
            ],
          ),
        );
        if (!stacked) return toolbar;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            toolbar,
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SerlinkSpacing.md,
              ),
              child: beforeAction!,
            ),
          ],
        );
      },
    );
  }
}

/// Small pill that shows a count next to a section title.
class _CountBadge extends StatelessWidget {
  const _CountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surfaceSunken,
        borderRadius: SerlinkRadii.pill,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          count.toString(),
          style: TextStyle(
            color: t.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

class _SnippetsEmptyState extends StatelessWidget {
  const _SnippetsEmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PlaceholderSurface(
      icon: Icons.code_rounded,
      title: l10n.snippetsEmptyTitle,
      body: l10n.snippetsEmptyBody,
      action: SerlinkFilledButton.icon(
        key: const ValueKey('empty-add-snippet-button'),
        onPressed: onAdd,
        icon: const Icon(Icons.add, size: 18),
        label: Text(l10n.snippetsAddAction),
      ),
    );
  }
}

class _SnippetRow extends ConsumerWidget {
  const _SnippetRow({
    required this.snippet,
    required this.onInsert,
    required this.onRun,
    required this.onEdit,
    required this.onDelete,
  });

  final CommandSnippet snippet;
  final VoidCallback onInsert;
  final VoidCallback onRun;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final mobile = ref
        .watch(platformCapabilitiesProvider)
        .prefersMobileWorkspaceShell;
    final title = SerlinkTooltip(
      message: snippet.name,
      child: Text(
        snippet.name,
        maxLines: mobile ? 2 : 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w700, color: t.textPrimary),
      ),
    );
    final actions = _SnippetRowActions(
      snippet: snippet,
      mobile: mobile,
      onInsert: onInsert,
      onRun: onRun,
      onEdit: onEdit,
      onDelete: onDelete,
    );
    final tags = context.l10n.joinMetadata(snippet.tags.toList()..sort());
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mobile)
          Row(
            children: [
              Expanded(child: title),
              const SizedBox(width: 4),
              actions,
            ],
          )
        else
          title,
        const SizedBox(height: 6),
        ShellCodePreview(code: snippet.command),
        if (tags.isNotEmpty) ...[
          const SizedBox(height: 6),
          SerlinkTooltip(
            message: tags,
            child: Text(
              tags,
              key: ValueKey('snippet-tags-${snippet.id.value}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: t.textMuted),
            ),
          ),
        ],
      ],
    );
    return ListRow(
      onTap: onEdit,
      padding: mobile
          ? const EdgeInsets.fromLTRB(14, 6, 12, 12)
          : const EdgeInsets.all(SerlinkSpacing.lg),
      child: mobile
          ? details
          : Row(
              children: [
                Expanded(child: details),
                const SizedBox(width: 12),
                actions,
              ],
            ),
    );
  }
}

class _SnippetRowActions extends StatelessWidget {
  const _SnippetRowActions({
    required this.snippet,
    required this.mobile,
    required this.onInsert,
    required this.onRun,
    required this.onEdit,
    required this.onDelete,
  });

  final CommandSnippet snippet;
  final bool mobile;
  final VoidCallback onInsert;
  final VoidCallback onRun;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final size = mobile
        ? const BoxConstraints.tightFor(width: 44, height: 44)
        : null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SerlinkIconButton(
          key: ValueKey('snippet-insert-${snippet.id.value}'),
          tooltip: l10n.snippetInsertTooltip,
          constraints: size,
          onPressed: onInsert,
          icon: const Icon(Icons.input_outlined),
        ),
        SerlinkIconButton(
          key: ValueKey('snippet-run-${snippet.id.value}'),
          tooltip: l10n.snippetRunTooltip,
          constraints: size,
          onPressed: onRun,
          icon: const Icon(Icons.play_arrow_outlined),
        ),
        if (mobile)
          SerlinkMenuButton(
            key: ValueKey('snippet-actions-${snippet.id.value}'),
            tooltip: l10n.snippetActionsTooltip,
            icon: const Icon(Icons.more_horiz),
            constraints: size,
            actions: [
              SerlinkMenuAction(
                label: l10n.snippetEditTooltip,
                icon: Icons.edit_outlined,
                onPressed: onEdit,
              ),
              SerlinkMenuAction(
                label: l10n.snippetDeleteTooltip,
                icon: Icons.delete_outline,
                onPressed: onDelete,
              ),
            ],
          )
        else ...[
          SerlinkIconButton(
            key: ValueKey('snippet-edit-${snippet.id.value}'),
            tooltip: l10n.snippetEditTooltip,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          SerlinkIconButton(
            key: ValueKey('snippet-delete-${snippet.id.value}'),
            tooltip: l10n.snippetDeleteTooltip,
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ],
    );
  }
}

Future<void> _showSnippetDialog(
  BuildContext context, {
  CommandSnippet? snippet,
}) {
  return showSerlinkFormDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _SnippetDialog(snippet: snippet),
  );
}

Future<void> _showTerminalSnippetPicker(BuildContext context) async {
  await showSerlinkDialog<void>(
    context: context,
    useSafeArea: true,
    builder: (context) => const _TerminalSnippetPickerDialog(),
  );
}

class _TerminalSnippetPickerDialog extends ConsumerWidget {
  const _TerminalSnippetPickerDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final session = ref.watch(vaultSessionControllerProvider).value;
    final generation = session?.vaultState == VaultState.unlocked
        ? session!.unlockGeneration
        : null;
    final snippets = generation == null
        ? null
        : ref.watch(snippetsProvider(generation));
    return SerlinkDialog(
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthMedium),
      title: Row(
        children: [
          Expanded(
            child: Text(
              l10n.snippetsTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (generation != null) ...[
            const SizedBox(width: 8),
            SerlinkIconButton(
              key: const ValueKey('terminal-snippet-add-button'),
              constraints: context.usesTouchControls
                  ? const BoxConstraints.tightFor(width: 44, height: 44)
                  : null,
              tooltip: l10n.snippetsAddTooltip,
              onPressed: () => _showSnippetDialog(context),
              icon: const Icon(Icons.add),
            ),
          ],
        ],
      ),
      content: SizedBox(
        width: 560,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: generation == null
              ? Text(l10n.snippetsLockedBody)
              : snippets!.when(
                  skipLoadingOnReload: true,
                  skipLoadingOnRefresh: true,
                  loading: () =>
                      _DynamicStatusText(label: l10n.snippetsLoading),
                  error: (error, stackTrace) => Text(error.toString()),
                  data: (items) {
                    if (items.isEmpty) {
                      return SerlinkScrollView(
                        key: const ValueKey('terminal-snippets-empty-state'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: _DialogStateView(
                            state: _DialogState(
                              icon: Icons.code_rounded,
                              title: l10n.snippetsEmptyTitle,
                              body: l10n.snippetsEmptyBody,
                            ),
                          ),
                        ),
                      );
                    }
                    return _SearchableOptions<CommandSnippet>(
                      keyPrefix: 'terminal-snippet',
                      hint: l10n.searchSnippetsPlaceholder,
                      items: items,
                      filter: filterCommandSnippets,
                      spacing: 8,
                      itemBuilder: (snippet) =>
                          _TerminalSnippetPickerRow(snippet: snippet),
                    );
                  },
                ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelAction),
        ),
      ],
    );
  }
}

class _TerminalSnippetPickerRow extends ConsumerWidget {
  const _TerminalSnippetPickerRow({required this.snippet});

  final CommandSnippet snippet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final size = context.usesTouchControls
        ? const BoxConstraints.tightFor(width: 44, height: 44)
        : null;
    return ListRow(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  snippet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: t.textPrimary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  snippet.command,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'monospace',
                    color: t.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SerlinkIconButton(
            key: ValueKey('terminal-snippet-insert-${snippet.id.value}'),
            tooltip: context.l10n.snippetInsertTooltip,
            constraints: size,
            onPressed: () => _insert(context, ref, submit: false),
            icon: const Icon(Icons.input_outlined),
          ),
          SerlinkIconButton(
            key: ValueKey('terminal-snippet-run-${snippet.id.value}'),
            tooltip: context.l10n.snippetRunTooltip,
            constraints: size,
            onPressed: () => _insert(context, ref, submit: true),
            icon: const Icon(Icons.play_arrow_outlined),
          ),
        ],
      ),
    );
  }

  Future<void> _insert(
    BuildContext context,
    WidgetRef ref, {
    required bool submit,
  }) async {
    final inserted = await _insertSnippet(
      context,
      ref,
      snippet,
      submit: submit,
    );
    if (inserted && context.mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _SnippetDialog extends ConsumerStatefulWidget {
  const _SnippetDialog({this.snippet});

  final CommandSnippet? snippet;

  @override
  ConsumerState<_SnippetDialog> createState() => _SnippetDialogState();
}

class _SnippetDialogState extends ConsumerState<_SnippetDialog> {
  late final TextEditingController _nameController;
  late final ShellCodeController _commandController;
  late final TextEditingController _tagsController;
  late final FocusNode _commandFocusNode;
  late final FocusNode _tagsFocusNode;
  late final List<String> _tags;
  late bool _confirmBeforeRun;
  final ScrollController _scrollController = ScrollController();
  final _nameFocusNode = FocusNode();
  final _editorKey = GlobalKey();
  bool _editorExpanded = false;
  bool _allowClose = false;
  bool _checkingClose = false;
  String? _nameError;
  var _saving = false;
  String? _errorMessage;

  bool get _isEditing => widget.snippet != null;

  @override
  void initState() {
    super.initState();
    final snippet = widget.snippet;
    _nameController = TextEditingController(text: snippet?.name ?? '');
    _commandController = ShellCodeController(text: snippet?.command ?? '');
    _tagsController = TextEditingController();
    _commandFocusNode = FocusNode();
    _tagsFocusNode = FocusNode();
    _tags = (snippet?.tags.toList() ?? [])..sort();
    _confirmBeforeRun = snippet?.confirmBeforeRun ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _commandFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _commandController.dispose();
    _tagsController.dispose();
    _commandFocusNode.dispose();
    _nameFocusNode.dispose();
    _tagsFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final media = MediaQuery.of(context);
    final compact = media.size.width < 600;
    final padding = compact ? 16.0 : 24.0;
    final height = math.max(
      120.0,
      math.min(540.0, media.size.height - media.viewInsets.bottom - 200),
    );
    final apple =
        Theme.of(context).platform == TargetPlatform.macOS ||
        Theme.of(context).platform == TargetPlatform.iOS;
    return PopScope(
      canPop: _allowClose,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestClose());
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
          const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
        },
        child: SerlinkDialog(
          maxWidth: _adaptiveDialogWidth(context, 1000),
          titlePadding: EdgeInsets.fromLTRB(padding, 20, padding, 0),
          contentPadding: EdgeInsets.fromLTRB(padding, 18, padding, 0),
          actionsPadding: EdgeInsets.fromLTRB(padding, 16, padding, 20),
          title: _SnippetDialogTitle(
            title: _isEditing
                ? l10n.snippetDialogEditTitle
                : l10n.snippetDialogAddTitle,
          ),
          content: SizedBox(
            width: 960,
            height: Theme.of(context).platform == TargetPlatform.iOS
                ? double.infinity
                : height,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide =
                    constraints.maxWidth >= 720 &&
                    media.textScaler.scale(14) <= 18;
                final editor = SnippetCodeEditor(
                  key: _editorKey,
                  controller: _commandController,
                  focusNode: _commandFocusNode,
                  expanded: _editorExpanded,
                  enabled: !_saving,
                  onToggleExpanded: () {
                    setState(() => _editorExpanded = !_editorExpanded);
                    _commandFocusNode.requestFocus();
                  },
                );
                final details = _buildDetails(context);
                final Widget content;
                if (_editorExpanded) {
                  content = editor;
                } else if (wide) {
                  content = Row(
                    key: const ValueKey('snippet-editor-columns'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: editor),
                      const SizedBox(width: 24),
                      SizedBox(
                        width: 240,
                        child: SerlinkScrollView(
                          controller: _scrollController,
                          child: details,
                        ),
                      ),
                    ],
                  );
                } else {
                  content = SerlinkScrollView(
                    controller: _scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: math.min(300, math.max(210, height * 0.62)),
                          child: editor,
                        ),
                        const SizedBox(height: 20),
                        details,
                      ],
                    ),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: content),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 8),
                      SerlinkAlert.danger(
                        message: _errorMessage!,
                        compact: true,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          actions: [
            SerlinkTextButton(
              key: const ValueKey('snippet-cancel-button'),
              onPressed: _saving ? null : _requestClose,
              child: Text(l10n.cancelAction),
            ),
            SerlinkTooltip(
              message: '${l10n.saveAction} (${apple ? '⌘' : 'Ctrl'} + Enter)',
              child: SerlinkFilledButton(
                key: const ValueKey('snippet-save-button'),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? l10n.savingAction : l10n.saveAction),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetails(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey('snippet-details'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SerlinkTextField(
          key: const ValueKey('snippet-name-field'),
          controller: _nameController,
          focusNode: _nameFocusNode,
          enabled: !_saving,
          decoration: InputDecoration(
            labelText: l10n.snippetNameLabel,
            hintText: l10n.snippetNamePlaceholder,
            errorText: _nameError,
          ),
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _tagsFocusNode.requestFocus(),
        ),
        const SizedBox(height: 20),
        IgnorePointer(
          ignoring: _saving,
          child: _SnippetTagsField(
            controller: _tagsController,
            focusNode: _tagsFocusNode,
            tags: _tags,
            onChanged: _handleTagInputChanged,
            onRemoveTag: _removeTag,
            onSubmitted: _handleTagInputSubmitted,
          ),
        ),
        const SizedBox(height: 20),
        IgnorePointer(
          ignoring: _saving,
          child: _SnippetConfirmOption(
            value: _confirmBeforeRun,
            label: l10n.snippetConfirmBeforeRun,
            onChanged: (value) => setState(() => _confirmBeforeRun = value),
          ),
        ),
      ],
    );
  }

  Future<void> _requestClose() async {
    if (_saving || _checkingClose) return;
    final original = widget.snippet;
    final changed =
        _nameController.text != (original?.name ?? '') ||
        _commandController.text != (original?.command ?? '') ||
        _confirmBeforeRun != (original?.confirmBeforeRun ?? true) ||
        _currentTags().difference(original?.tags ?? {}).isNotEmpty ||
        (original?.tags ?? <String>{}).difference(_currentTags()).isNotEmpty;
    if (changed) {
      _checkingClose = true;
      final discard = await _confirmDialog(
        context,
        title: context.l10n.snippetDiscardTitle,
        body: context.l10n.snippetDiscardBody,
        confirmLabel: context.l10n.snippetDiscardAction,
      );
      _checkingClose = false;
      if (!discard || !mounted) return;
    }
    _close();
  }

  void _close() {
    setState(() => _allowClose = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _save() async {
    if (_saving || _checkingClose) return;
    final nameMissing = _nameController.text.trim().isEmpty;
    final commandMissing = _commandController.text.trim().isEmpty;
    setState(() {
      _nameError = nameMissing ? context.l10n.snippetErrorNameRequired : null;
      _errorMessage = commandMissing
          ? context.l10n.snippetErrorCommandRequired
          : null;
      if (nameMissing) _editorExpanded = false;
    });
    if (commandMissing || nameMissing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final focus = commandMissing ? _commandFocusNode : _nameFocusNode;
        focus.requestFocus();
        if (focus.context case final context?) {
          Scrollable.ensureVisible(context, alignment: 0.2);
        }
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      final draft = SnippetDraft(
        name: _nameController.text,
        command: _commandController.text,
        tags: _currentTags(),
        confirmBeforeRun: _confirmBeforeRun,
      );
      final service = ref.read(snippetWriteServiceProvider);
      final snippet = widget.snippet;
      if (snippet == null) {
        await service.create(draft);
      } else {
        await service.update(snippet.id, draft);
      }
      ref.invalidate(snippetsProvider);
      if (mounted) {
        _close();
      }
    } on SnippetWriteException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = localizedSnippetWriteExceptionMessage(
            context.l10n,
            error,
          );
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorMessage = context.l10n.snippetSaveFailed;
        });
      }
    }
  }

  void _handleTagInputChanged(String value) {
    if (!_snippetTagDelimiterPattern.hasMatch(value)) {
      return;
    }

    final segments = value.split(_snippetTagDelimiterPattern);
    _addTags(segments.take(segments.length - 1));

    final remaining = segments.last.trimLeft();
    _tagsController.value = TextEditingValue(
      text: remaining,
      selection: TextSelection.collapsed(offset: remaining.length),
    );
  }

  void _handleTagInputSubmitted(String value) {
    _commitPendingTags();
  }

  bool _commitPendingTags() {
    final pendingTags = _parseSnippetTags(_tagsController.text);
    if (pendingTags.isEmpty) {
      return false;
    }
    _addTags(pendingTags);
    _tagsController.clear();
    return true;
  }

  void _addTags(Iterable<String> values) {
    final nextTags = [
      for (final tag in values.map((value) => value.trim()))
        if (tag.isNotEmpty && !_tags.contains(tag)) tag,
    ];
    if (nextTags.isEmpty) {
      return;
    }
    setState(() {
      _tags.addAll(nextTags);
    });
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  Set<String> _currentTags() {
    return {..._tags, ..._parseSnippetTags(_tagsController.text)};
  }
}

class _SnippetDialogTitle extends StatelessWidget {
  const _SnippetDialogTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return Text(title, maxLines: 1, overflow: TextOverflow.ellipsis);
    }
    final t = context.tokens;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: t.accentPrimary.withValues(alpha: 0.13),
            borderRadius: SerlinkRadii.control,
          ),
          child: Icon(Icons.terminal_rounded, size: 20, color: t.accentPrimary),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title)),
      ],
    );
  }
}

class _SnippetConfirmOption extends StatelessWidget {
  const _SnippetConfirmOption({
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SerlinkPressable(
      onTap: () => onChanged(!value),
      borderRadius: SerlinkRadii.control,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            value ? t.accentPrimary.withValues(alpha: 0.08) : t.surfaceOverlay,
            t.surfaceSunken,
          ),
          borderRadius: SerlinkRadii.control,
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: value
                    ? t.accentPrimary.withValues(alpha: 0.14)
                    : t.surfaceOverlay,
                borderRadius: SerlinkRadii.control,
              ),
              child: Icon(
                Icons.verified_user_outlined,
                size: 17,
                color: value ? t.accentPrimary : t.textMuted,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: t.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            SerlinkSwitch(
              value: value,
              onChanged: onChanged,
              semanticsLabel: label,
            ),
          ],
        ),
      ),
    );
  }
}

class _SnippetTagsField extends StatelessWidget {
  const _SnippetTagsField({
    required this.controller,
    required this.focusNode,
    required this.tags,
    required this.onChanged,
    required this.onSubmitted,
    required this.onRemoveTag,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final List<String> tags;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final ValueChanged<String> onRemoveTag;

  @override
  Widget build(BuildContext context) {
    return SerlinkLabeledField(
      label: context.l10n.snippetTagsLabel,
      child: ListenableBuilder(
        listenable: focusNode,
        builder: (context, _) {
          final t = context.tokens;
          final focused = focusNode.hasFocus;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: focusNode.requestFocus,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              constraints: const BoxConstraints(minHeight: 50),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
              decoration: BoxDecoration(
                color: t.surfaceSunken,
                borderRadius: SerlinkRadii.control,
                border: Border.all(
                  color: focused
                      ? t.accentPrimary.withValues(alpha: 0.72)
                      : t.borderSubtle,
                ),
                boxShadow: focused
                    ? [
                        BoxShadow(
                          color: t.accentPrimary.withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final inputWidth = tags.isEmpty
                      ? constraints.maxWidth
                      : math.min(
                          constraints.maxWidth,
                          math.max(150.0, constraints.maxWidth * 0.36),
                        );
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final tag in tags)
                        _SnippetTagChip(
                          tag: tag,
                          onRemove: () => onRemoveTag(tag),
                        ),
                      SizedBox(
                        width: inputWidth,
                        child: SerlinkTextField(
                          key: const ValueKey('snippet-tags-field'),
                          controller: controller,
                          focusNode: focusNode,
                          decoration: InputDecoration.collapsed(
                            hintText: tags.isEmpty
                                ? context.l10n.snippetAddTagsHint
                                : context.l10n.snippetAddTagHint,
                          ),
                          textInputAction: TextInputAction.done,
                          onChanged: onChanged,
                          onSubmitted: onSubmitted,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SnippetTagChip extends StatelessWidget {
  const _SnippetTagChip({required this.tag, required this.onRemove});

  final String tag;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: Container(
        height: 28,
        padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
        decoration: BoxDecoration(
          color: t.accentPrimary.withValues(alpha: 0.11),
          borderRadius: SerlinkRadii.pill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                tag,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: t.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            SerlinkTooltip(
              message: context.l10n.snippetRemoveTagTooltip,
              child: SerlinkPressable(
                onTap: onRemove,
                borderRadius: SerlinkRadii.pill,
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.close, size: 13, color: t.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final RegExp _snippetTagDelimiterPattern = RegExp(r'[,;，；、\r\n]+');

Set<String> _parseSnippetTags(String value) {
  return {
    for (final tag
        in value.split(_snippetTagDelimiterPattern).map((tag) => tag.trim()))
      if (tag.isNotEmpty) tag,
  };
}

Future<bool> _insertSnippet(
  BuildContext context,
  WidgetRef ref,
  CommandSnippet snippet, {
  required bool submit,
}) async {
  if (submit && snippet.confirmBeforeRun) {
    final confirmed = await _confirmDialog(
      context,
      title: context.l10n.snippetRunTitle,
      body: snippet.command,
      confirmLabel: context.l10n.runAction,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return false;
  }
  final inserted = ref
      .read(workspaceTabControllerProvider.notifier)
      .insertIntoActiveTerminal(snippet.command, submit: submit);
  if (context.mounted) {
    _showSnackBar(
      context,
      inserted
          ? submit
                ? context.l10n.snippetSentSnack
                : context.l10n.snippetInsertedSnack
          : context.l10n.snippetNoTerminalSnack,
    );
  }
  return inserted;
}

Future<void> _deleteSnippet(
  BuildContext context,
  WidgetRef ref,
  CommandSnippet snippet,
) async {
  final confirmed = await _confirmDialog(
    context,
    title: context.l10n.snippetDeleteTitle,
    body: snippet.name,
    confirmLabel: context.l10n.deleteAction,
    destructive: true,
  );
  if (!confirmed) {
    return;
  }
  try {
    await ref.read(snippetWriteServiceProvider).delete(snippet.id);
    ref.invalidate(snippetsProvider);
    if (context.mounted) {
      _showSnackBar(context, context.l10n.snippetDeletedSnack);
    }
  } on Object {
    if (context.mounted) {
      _showSnackBar(context, context.l10n.snippetDeleteFailedSnack);
    }
  }
}
