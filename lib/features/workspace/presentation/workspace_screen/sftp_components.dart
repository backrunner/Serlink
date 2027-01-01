part of '../workspace_screen.dart';

typedef _RemoteFileResult = ({String? text, bool openExternally});

class _RemoteFileDialog extends StatefulWidget {
  const _RemoteFileDialog({
    required this.entry,
    required this.preview,
    this.canOpenExternally = false,
  });

  final SftpEntry entry;
  final SftpFilePreview preview;
  final bool canOpenExternally;

  @override
  State<_RemoteFileDialog> createState() => _RemoteFileDialogState();
}

class _RemoteFileDialogState extends State<_RemoteFileDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.preview.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final l10n = context.l10n;
    return SerlinkDialog(
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthWide),
      title: Text(widget.entry.name, overflow: TextOverflow.ellipsis),
      content: SizedBox(
        width: 720,
        // Keep the fixed height on roomy windows, but clamp it so the
        // dialog (title + actions included) never overflows short windows.
        height: math.max(
          240.0,
          math.min(460.0, MediaQuery.sizeOf(context).height - 180),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (preview.truncated) ...[
              SerlinkAlert.info(
                message: l10n.remoteFilePreviewLimited(
                  _formatBytes(preview.bytesRead),
                ),
                compact: true,
              ),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: SerlinkTextField(
                key: const ValueKey('remote-file-editor'),
                controller: _controller,
                readOnly: preview.truncated,
                expands: true,
                maxLines: null,
                minLines: null,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(fontFamily: 'monospace'),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.canOpenExternally)
          SerlinkTextButton(
            onPressed: _openExternally,
            child: Text(l10n.openExternalAction),
          ),
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(preview.truncated ? l10n.closeAction : l10n.cancelAction),
        ),
        if (!preview.truncated)
          SerlinkFilledButton(
            onPressed: () => Navigator.of(context).pop<_RemoteFileResult>((
              text: _controller.text,
              openExternally: false,
            )),
            child: Text(l10n.saveAction),
          ),
      ],
    );
  }

  Future<void> _openExternally() async {
    if (_controller.text != widget.preview.text) {
      final l10n = context.l10n;
      final discard = await _confirmDialog(
        context,
        title: l10n.remoteFileDiscardTitle,
        body: l10n.remoteFileDiscardBody,
        confirmLabel: l10n.remoteFileDiscardAndOpenAction,
      );
      if (!mounted || !discard) return;
    }
    if (mounted) {
      Navigator.of(context)
          .pop<_RemoteFileResult>((text: null, openExternally: true));
    }
  }
}

class _SftpDefaultDirectoryDialog extends StatefulWidget {
  const _SftpDefaultDirectoryDialog({
    required this.initialValue,
    required this.failedPath,
    required this.failureMessage,
  });

  final String initialValue;
  final String failedPath;
  final String failureMessage;

  @override
  State<_SftpDefaultDirectoryDialog> createState() =>
      _SftpDefaultDirectoryDialogState();
}

class _SftpDefaultDirectoryDialogState
    extends State<_SftpDefaultDirectoryDialog> {
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SerlinkDialog(
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthPrompt),
      title: Text(l10n.sftpDefaultDirectoryDialogTitle),
      content: SizedBox(
        width: 480,
        child: SerlinkScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SerlinkAlert.warning(
                message: l10n.sftpDefaultDirectoryFailedMessage(
                  widget.failedPath,
                  widget.failureMessage,
                ),
                compact: true,
              ),
              const SizedBox(height: 12),
              SerlinkTextField(
                key: const ValueKey('sftp-default-directory-field'),
                controller: _controller,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: l10n.sftpStartFolderLabel,
                  hintText: l10n.sftpStartFolderHint,
                  errorText: _errorMessage,
                ),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelAction),
        ),
        SerlinkFilledButton(
          key: const ValueKey('sftp-default-directory-submit-button'),
          onPressed: _submit,
          child: Text(l10n.connectAction),
        ),
      ],
    );
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty || !value.startsWith('/')) {
      setState(() {
        _errorMessage = context.l10n.sftpAbsolutePathError;
      });
      return;
    }
    Navigator.of(context).pop(value);
  }
}

class _SftpEntryRow extends StatelessWidget {
  const _SftpEntryRow({
    required this.entry,
    required this.onTap,
    required this.onRename,
    required this.onMove,
    required this.onChmod,
    required this.onDelete,
    required this.onDownload,
  });

  final SftpEntry entry;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onMove;
  final VoidCallback onChmod;
  final VoidCallback onDelete;
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final directory = entry.type == SftpEntryType.directory;
    final size = directory ? '' : _formatBytes(entry.size);
    final permissions = entry.permissions?.symbolic ?? '';
    final type = _entryTypeLabel(l10n, entry.type);
    final metadata = _sftpEntryMetadataLabel(l10n, entry);
    final actions = [
      if (onDownload != null)
        SerlinkMenuAction(
          label: l10n.downloadAction,
          onPressed: onDownload,
          icon: Icons.download_outlined,
        ),
      SerlinkMenuAction(
        label: l10n.renameAction,
        onPressed: onRename,
        icon: Icons.drive_file_rename_outline,
      ),
      SerlinkMenuAction(
        label: l10n.moveAction,
        onPressed: onMove,
        icon: Icons.drive_file_move_outline,
      ),
      SerlinkMenuAction(
        label: l10n.sftpChangePermissionsTitle,
        onPressed: onChmod,
        icon: Icons.admin_panel_settings_outlined,
      ),
      SerlinkMenuAction(
        label: l10n.deleteAction,
        onPressed: onDelete,
        icon: Icons.delete_outline,
      ),
    ];
    final details = [
      entry.path,
      l10n.joinMetadata([type, if (size.isNotEmpty) size]),
      if (permissions.isNotEmpty) permissions,
      if (metadata.isNotEmpty) metadata,
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final compact =
            context.usesTouchControls ||
            constraints.maxWidth < 220 + 320 * scale;
        final showType =
            entry.type == SftpEntryType.symlink ||
            entry.type == SftpEntryType.unknown ||
            (permissions.isEmpty && size.isEmpty);
        final subtitle = compact
            ? l10n.joinMetadata([
                if (showType) type,
                if (permissions.isNotEmpty) permissions,
                if (size.isNotEmpty) size,
              ])
            : l10n.joinMetadata([type, if (metadata.isNotEmpty) metadata]);
        final title = Text(
          entry.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
        return SerlinkListTile(
          dense: true,
          leading: Icon(
            directory ? Icons.folder_outlined : Icons.description_outlined,
          ),
          title: compact
              ? title
              : SerlinkTooltip(message: details.join('\n'), child: title),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: compact
              ? SerlinkMenuButton(
                  key: ValueKey('sftp-entry-actions-${entry.path}'),
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  tooltip: l10n.sftpEntryActionsTooltip,
                  icon: const Icon(Icons.more_horiz, size: 20),
                  actions: [
                    SerlinkMenuAction(
                      label: l10n.viewDetailsAction,
                      icon: Icons.info_outline,
                      onPressed: () => _showDetails(context, details),
                    ),
                    ...actions,
                  ],
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(size),
                    const SizedBox(width: 16),
                    SizedBox(width: 96 * scale, child: Text(permissions)),
                    if (onDownload == null) const SizedBox(width: 30),
                    for (final action in actions)
                      SerlinkIconButton(
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        tooltip: action.label,
                        onPressed: action.onPressed,
                        icon: Icon(action.icon, size: 16),
                      ),
                  ],
                ),
          onTap: onTap,
        );
      },
    );
  }

  void _showDetails(BuildContext context, List<String> details) {
    final l10n = context.l10n;
    showSerlinkDialog<void>(
      context: context,
      builder: (context) => SerlinkDialog(
        maxWidth: _adaptiveDialogWidth(context, _dialogWidthPrompt),
        title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        content: SerlinkScrollView(child: SelectableText(details.join('\n'))),
        actions: [
          SerlinkTextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.closeAction),
          ),
        ],
      ),
    );
  }
}
