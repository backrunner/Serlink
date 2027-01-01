part of '../workspace_screen.dart';

class _TransfersSurface extends ConsumerWidget {
  const _TransfersSurface();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final queue = ref.watch(transferQueueStateProvider);
    final state = queue.value;
    final mobile = ref.watch(
      platformCapabilitiesProvider.select(
        (capabilities) => capabilities.prefersMobileWorkspaceShell,
      ),
    );
    final searchQuery = ref.watch(
      _workspaceSearchQueryProvider(WorkspaceArea.transfers),
    );
    final filteredTasks = state == null
        ? const <TransferTask>[]
        : filterTransferTasks(state.tasks, searchQuery);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!mobile)
          _TransfersHeader(
            tasks: filteredTasks,
            hasHiddenTasks:
                state != null && filteredTasks.length < state.tasks.length,
            onClear: state == null || state.tasks.isEmpty
                ? null
                : () => unawaited(_clearTransfers(context, ref, state)),
          ),
        Expanded(
          child: queue.when(
            skipLoadingOnReload: true,
            skipLoadingOnRefresh: true,
            loading: () => _PlaceholderSurface(
              title: l10n.transfersTitle,
              body: l10n.transfersPreparing,
              loading: true,
            ),
            error: (error, stackTrace) => _PlaceholderSurface(
              title: l10n.transfersTitle,
              body: error.toString(),
            ),
            data: (state) {
              if (state.tasks.isEmpty) {
                return _PlaceholderSurface(
                  icon: Icons.swap_vert_rounded,
                  title: l10n.transfersEmptyTitle,
                  body: l10n.transfersEmptyBody,
                );
              }
              if (filteredTasks.isEmpty) {
                return _PlaceholderSurface(
                  icon: Icons.search_off_outlined,
                  title: l10n.hostsNoMatchesTitle,
                  body: l10n.transfersNoMatchesBody,
                );
              }
              return _TransferTaskList(tasks: filteredTasks);
            },
          ),
        ),
      ],
    );
  }
}

class _TransfersHeader extends StatelessWidget {
  const _TransfersHeader({
    required this.tasks,
    required this.hasHiddenTasks,
    required this.onClear,
  });

  final List<TransferTask> tasks;
  final bool hasHiddenTasks;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    final activeCount = tasks.where(_transferIsActive).length;

    return _WorkspaceListHeader(
      title: l10n.transfersTitle,
      count: tasks.length,
      beforeAction: const _WorkspaceHeaderSearch(area: WorkspaceArea.transfers),
      status: activeCount > 0
          ? StatusPill(
              label: l10n.transfersActiveCount(activeCount),
              color: t.statusInfo,
            )
          : null,
      action: onClear == null
          ? null
          : SerlinkTooltip(
              message: hasHiddenTasks
                  ? l10n.transfersClearFilteredHint
                  : l10n.transfersClearAction,
              child: SerlinkIconButton(
                key: const ValueKey('clear-transfers-button'),
                onPressed: hasHiddenTasks ? null : onClear,
                icon: const Icon(Icons.delete_sweep_outlined),
              ),
            ),
    );
  }
}

class _TransferTaskList extends ConsumerWidget {
  const _TransferTaskList({required this.tasks});

  final List<TransferTask> tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = ref.watch(
      platformCapabilitiesProvider.select(
        (capabilities) => capabilities.prefersMobileWorkspaceShell,
      ),
    );
    return SerlinkScrollFade(
      child: ListView.builder(
        key: const PageStorageKey('transfers-list'),
        padding: compact ? _mobileSurfaceListPadding : SerlinkSizes.listPadding,
        scrollCacheExtent: const ScrollCacheExtent.pixels(960),
        itemCount: tasks.length,
        addAutomaticKeepAlives: false,
        addSemanticIndexes: false,
        findChildIndexCallback: (key) {
          if (key is! ValueKey<String>) {
            return null;
          }
          final position = tasks.indexWhere(
            (task) => task.id.value == key.value,
          );
          if (position == -1) {
            return null;
          }
          return tasks.length - 1 - position;
        },
        itemBuilder: (context, index) {
          final task = tasks[tasks.length - 1 - index];
          return Padding(
            key: ValueKey(task.id.value),
            padding: EdgeInsets.only(bottom: index == tasks.length - 1 ? 0 : 8),
            child: RepaintBoundary(child: _TransferTaskRow(task: task)),
          );
        },
      ),
    );
  }
}

class _TransferTaskRow extends ConsumerWidget {
  const _TransferTaskRow({required this.task});

  final TransferTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final t = context.tokens;
    final capabilities = ref.watch(platformCapabilitiesProvider);
    final queue = ref.read(transferQueueControllerProvider);
    final progress = task.totalBytes == null || task.totalBytes == 0
        ? null
        : task.transferredBytes / task.totalBytes!;
    final isActive =
        task.state == TransferState.running ||
        task.state == TransferState.paused;
    final canOpen =
        task.state == TransferState.completed &&
        ((capabilities.openLocalFile &&
                (task.itemKind == TransferItemKind.file ||
                    capabilities.isDesktop)) ||
            (task.itemKind == TransferItemKind.file &&
                capabilities.documentExport));

    final row = SerlinkContextMenu(
      actions: [
        if (canOpen)
          SerlinkMenuAction(
            label: capabilities.isIOS
                ? l10n.openExternalAction
                : capabilities.openLocalFile
                ? l10n.settingsOpenAction
                : l10n.settingsExportAction,
            icon: Icons.open_in_new,
            onPressed: () =>
                unawaited(_openCompletedTransfer(context, ref, task)),
          ),
        if (task.state == TransferState.running)
          SerlinkMenuAction(
            label: l10n.pauseAction,
            icon: Icons.pause,
            onPressed: () => unawaited(queue.pause(task.id)),
          ),
        if (task.state == TransferState.paused)
          SerlinkMenuAction(
            label: l10n.resumeAction,
            icon: Icons.play_arrow,
            onPressed: () => unawaited(queue.resume(task.id)),
          ),
        if (queue.canRetry(task.id))
          SerlinkMenuAction(
            label: l10n.retryAction,
            icon: Icons.refresh,
            onPressed: () => unawaited(queue.retry(task.id)),
          ),
        if (_transferIsActive(task))
          SerlinkMenuAction(
            label: l10n.cancelAction,
            icon: Icons.close,
            onPressed: () => unawaited(queue.cancel(task.id)),
          ),
        SerlinkMenuAction(
          label: l10n.transferDeleteMenu,
          icon: Icons.delete_outline,
          onPressed: () => unawaited(_deleteTransfer(context, ref, task)),
        ),
      ],
      child: MouseRegion(
        cursor: canOpen ? SystemMouseCursors.click : MouseCursor.defer,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: canOpen && capabilities.prefersTouchUi
              ? () => unawaited(_openCompletedTransfer(context, ref, task))
              : null,
          onDoubleTap: canOpen && !capabilities.prefersTouchUi
              ? () => unawaited(_openCompletedTransfer(context, ref, task))
              : null,
          child: ListRow(
            padding: capabilities.prefersMobileWorkspaceShell
                ? const EdgeInsets.fromLTRB(16, 14, 16, 14)
                : const EdgeInsets.all(SerlinkSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TransferSummary(task: task),
                if (isActive) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: SerlinkRadii.pill,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: t.surfaceSunken,
                      color: t.accentPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 2,
                    children: [
                      Text(
                        _transferProgressLabel(l10n, task),
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: t.textSecondary),
                      ),
                      if (task.bytesPerSecond != null)
                        Text(
                          l10n.joinMetadata([
                            '${_formatBytes(task.bytesPerSecond!.round())}/s',
                            if (task.eta case final eta?)
                              l10n.transferEtaLeft(_formatDuration(eta)),
                          ]),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: t.textMuted),
                        ),
                    ],
                  ),
                ],
                if (task.state == TransferState.failed &&
                    task.failure != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    task.failure!.message,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: t.statusDanger),
                  ),
                ],
                if (canOpen && capabilities.isIOS) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: SerlinkTextButton.icon(
                      onPressed: () =>
                          unawaited(_openCompletedTransfer(context, ref, task)),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: Text(l10n.openExternalAction),
                    ),
                  ),
                ],
                if (_transferHasInlineActions(task, queue)) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    runSpacing: 4,
                    children: [
                      if (task.state == TransferState.running)
                        SerlinkTextButton(
                          onPressed: () => queue.pause(task.id),
                          child: Text(l10n.pauseAction),
                        ),
                      if (task.state == TransferState.paused)
                        SerlinkTextButton(
                          onPressed: () => queue.resume(task.id),
                          child: Text(l10n.resumeAction),
                        ),
                      if (queue.canRetry(task.id))
                        SerlinkTextButton(
                          onPressed: () => queue.retry(task.id),
                          child: Text(l10n.retryAction),
                        ),
                      if (task.state == TransferState.running ||
                          task.state == TransferState.paused ||
                          task.state == TransferState.queued)
                        SerlinkTextButton(
                          onPressed: () => queue.cancel(task.id),
                          child: Text(l10n.cancelAction),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (capabilities.prefersMobileWorkspaceShell) {
      return _SwipeActionsRow(
        actions: [
          _SwipeRowAction(
            keyPrefix: 'mobile-transfer-${task.id.value}-delete',
            label: l10n.transferDeleteMenu,
            icon: Icons.delete_outline,
            onPressed: () => unawaited(_deleteTransfer(context, ref, task)),
            danger: true,
          ),
        ],
        child: row,
      );
    }
    return row;
  }
}

class _TransferSummary extends StatelessWidget {
  const _TransferSummary({required this.task});

  final TransferTask task;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final upload = task.direction == TransferDirection.upload;
    final name = _fileName(upload ? task.localPath : task.remotePath);
    final machine = _transferMachineTag(l10n, task);
    final status = StatusPill(
      label: _transferStateLabel(l10n, task.state),
      color: _transferStateColor(task.state, t),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final stacked = constraints.maxWidth < 120 + 180 * scale;
        return Row(
          children: [
            Icon(
              task.itemKind == TransferItemKind.directory
                  ? Icons.folder_outlined
                  : upload
                  ? Icons.upload_outlined
                  : Icons.download_outlined,
              size: 18,
              color: t.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: t.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    machine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: t.textSecondary),
                  ),
                  if (stacked) ...[const SizedBox(height: 6), status],
                ],
              ),
            ),
            if (!stacked) ...[const SizedBox(width: 10), status],
            const SizedBox(width: 4),
            SerlinkIconButton(
              key: ValueKey('transfer-details-${task.id.value}'),
              tooltip: l10n.viewDetailsAction,
              constraints: BoxConstraints.tight(
                Size.square(context.usesTouchControls ? 44 : 32),
              ),
              icon: const Icon(Icons.info_outline, size: 18),
              onPressed: () => _showDetails(context, name, machine),
            ),
          ],
        );
      },
    );
  }

  void _showDetails(BuildContext context, String name, String machine) {
    final l10n = context.l10n;
    final upload = task.direction == TransferDirection.upload;
    final local = (l10n.transferLocalPathLabel, task.localPath);
    final remote = (l10n.transferRemotePathLabel, task.remotePath);
    showSerlinkDialog<void>(
      context: context,
      builder: (context) => SerlinkDialog(
        maxWidth: _adaptiveDialogWidth(context, _dialogWidthPrompt),
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        content: SerlinkScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(machine),
              for (final (label, path)
                  in upload ? [local, remote] : [remote, local]) ...[
                const SizedBox(height: 14),
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                const SizedBox(height: 4),
                SelectableText(path),
              ],
              if (task.state == TransferState.failed &&
                  task.failure != null) ...[
                const SizedBox(height: 14),
                SerlinkAlert.danger(
                  message: task.failure!.message,
                  compact: true,
                ),
              ],
            ],
          ),
        ),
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

Future<void> _clearTransfers(
  BuildContext context,
  WidgetRef ref,
  TransferQueueState state,
) async {
  final l10n = context.l10n;
  final activeCount = state.tasks.where(_transferIsActive).length;
  final confirmed = await _confirmDialog(
    context,
    title: l10n.transferClearTitle,
    body: activeCount == 0
        ? l10n.transferClearBody(state.tasks.length)
        : l10n.transferClearActiveBody(state.tasks.length, activeCount),
    confirmLabel: l10n.transfersClearAction,
    destructive: true,
  );
  if (!context.mounted || !confirmed) {
    return;
  }
  await ref.read(transferQueueControllerProvider).clear();
  if (context.mounted) {
    _showSnackBar(context, l10n.transferClearedSnack);
  }
}

Future<void> _deleteTransfer(
  BuildContext context,
  WidgetRef ref,
  TransferTask task,
) async {
  final l10n = context.l10n;
  final localType = await FileSystemEntity.type(
    task.localPath,
    followLinks: false,
  );
  if (!context.mounted) {
    return;
  }

  var deleteLocalFile = false;
  if (localType != FileSystemEntityType.notFound) {
    final choice = await _showTransferDeleteDialog(
      context,
      task: task,
      localType: localType,
    );
    if (!context.mounted || choice == null) {
      return;
    }
    deleteLocalFile = choice == _TransferDeleteChoice.transferAndLocalFile;
  }

  await ref.read(transferQueueControllerProvider).delete(task.id);
  if (deleteLocalFile) {
    try {
      await _deleteLocalPath(task.localPath, localType);
    } on Object {
      if (context.mounted) {
        _showSnackBar(context, l10n.transferRemoveLocalFailedSnack);
      }
      return;
    }
  }
  if (context.mounted) {
    _showSnackBar(
      context,
      deleteLocalFile
          ? l10n.transferAndLocalDeletedSnack
          : l10n.transferDeletedSnack,
    );
  }
}

Future<void> _openCompletedTransfer(
  BuildContext context,
  WidgetRef ref,
  TransferTask task,
) async {
  if (task.state != TransferState.completed) {
    return;
  }
  final localType = await FileSystemEntity.type(task.localPath);
  if (!context.mounted) {
    return;
  }
  if (localType == FileSystemEntityType.notFound) {
    _showSnackBar(context, context.l10n.transferCompletedMissingSnack);
    return;
  }
  try {
    final capabilities = ref.read(platformCapabilitiesProvider);
    if (capabilities.openLocalFile) {
      final opened = await ref
          .read(documentGatewayProvider)
          .openLocalFile(task.localPath);
      if (!opened && context.mounted) {
        _showSnackBar(context, context.l10n.transferOpenFailedSnack);
      }
      return;
    }
    if (localType == FileSystemEntityType.file && capabilities.documentExport) {
      await ref
          .read(documentGatewayProvider)
          .exportLocalFile(
            task.localPath,
            suggestedName: _fileName(task.localPath),
          );
      return;
    }
    throw UnsupportedError('Opening files is not supported.');
  } on Object {
    if (context.mounted) {
      _showSnackBar(context, context.l10n.transferOpenFailedSnack);
    }
  }
}

enum _TransferDeleteChoice { transferOnly, transferAndLocalFile }

Future<_TransferDeleteChoice?> _showTransferDeleteDialog(
  BuildContext context, {
  required TransferTask task,
  required FileSystemEntityType localType,
}) {
  final l10n = context.l10n;
  final localKind = _localEntityKindLabel(l10n, localType);
  return showSerlinkDialog<_TransferDeleteChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return SerlinkDialog(
        title: Text(l10n.transferDeleteTitle),
        content: SerlinkAlert.warning(
          message: l10n.transferDeleteLocalBody(localKind, task.localPath),
        ),
        actions: [
          SerlinkTextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancelAction),
          ),
          SerlinkTextButton(
            onPressed: () =>
                Navigator.of(context).pop(_TransferDeleteChoice.transferOnly),
            child: Text(l10n.transferRemoveOnlyAction),
          ),
          SerlinkFilledButton.danger(
            onPressed: () =>
                Navigator.of(context)
                    .pop(_TransferDeleteChoice.transferAndLocalFile),
            child: Text(l10n.transferDeleteLocalTooAction(localKind)),
          ),
        ],
      );
    },
  );
}

Future<void> _deleteLocalPath(String path, FileSystemEntityType localType) {
  return switch (localType) {
    FileSystemEntityType.directory => Directory(path).delete(recursive: true),
    FileSystemEntityType.link => Link(path).delete(),
    _ => File(path).delete(),
  };
}

bool _transferHasInlineActions(
  TransferTask task,
  TransferQueueController queue,
) {
  return task.state == TransferState.running ||
      task.state == TransferState.paused ||
      task.state == TransferState.queued ||
      queue.canRetry(task.id);
}

bool _transferIsActive(TransferTask task) {
  return task.state == TransferState.queued ||
      task.state == TransferState.running ||
      task.state == TransferState.paused;
}

String _transferMachineTag(AppLocalizations l10n, TransferTask task) {
  final machine = task.sourceMachineName?.trim();
  final displayName = machine == null || machine.isEmpty
      ? l10n.transferRemoteMachineFallback
      : machine;
  return task.direction == TransferDirection.download
      ? l10n.transferMachineFrom(displayName)
      : l10n.transferMachineTo(displayName);
}

String _localEntityKindLabel(AppLocalizations l10n, FileSystemEntityType type) {
  return switch (type) {
    FileSystemEntityType.directory => l10n.transferFolderKind,
    FileSystemEntityType.link => l10n.transferLinkKind,
    _ => l10n.transferFileKind,
  };
}

String _sourceMachineNameFromTabTitle(AppLocalizations l10n, String title) {
  final name = title.split(' /').first.trim();
  return name.isEmpty ? l10n.transferRemoteMachineFallback : name;
}

Color _transferStateColor(TransferState state, SerlinkTokens t) {
  return switch (state) {
    TransferState.queued => t.textMuted,
    TransferState.running => t.statusInfo,
    TransferState.paused => t.statusWarning,
    TransferState.completed => t.statusSuccess,
    TransferState.failed => t.statusDanger,
    TransferState.canceled => t.textMuted,
  };
}

List<SftpEntry> _sortedEntries(List<SftpEntry> entries) {
  return [...entries]..sort((left, right) {
    final typeCompare = _entryRank(left.type).compareTo(_entryRank(right.type));
    if (typeCompare != 0) {
      return typeCompare;
    }
    return left.name.toLowerCase().compareTo(right.name.toLowerCase());
  });
}

List<SftpEntry> _filterEntries(List<SftpEntry> entries, String filter) {
  final query = filter.trim().toLowerCase();
  if (query.isEmpty) {
    return entries;
  }
  return [
    for (final entry in entries)
      if (entry.name.toLowerCase().contains(query) ||
          entry.path.toLowerCase().contains(query) ||
          (entry.owner?.toLowerCase().contains(query) ?? false) ||
          (entry.group?.toLowerCase().contains(query) ?? false) ||
          (entry.permissions?.octal.contains(query) ?? false))
        entry,
  ];
}

String _sftpEmptyBody(
  AppLocalizations l10n, {
  required List<SftpEntry> allEntries,
  required List<SftpEntry> visibleEntries,
  required String filterText,
  required bool showHidden,
}) {
  if (filterText.trim().isNotEmpty) {
    return l10n.sftpNoEntriesFilter;
  }
  if (!showHidden && allEntries.isNotEmpty && visibleEntries.isEmpty) {
    return l10n.sftpHiddenOnly;
  }
  return l10n.sftpNoVisible;
}

String _sftpEntryMetadataLabel(AppLocalizations l10n, SftpEntry entry) {
  final ownerGroup = _ownerGroupLabel(entry);
  final parts = [
    if (entry.modifiedAt case final modifiedAt?)
      _shortLocalDateTime(modifiedAt).replaceFirst('T', ' '),
    ?ownerGroup,
  ];
  return l10n.joinMetadata(parts);
}

String? _ownerGroupLabel(SftpEntry entry) {
  final owner = entry.owner?.trim();
  final group = entry.group?.trim();
  if ((owner == null || owner.isEmpty) && (group == null || group.isEmpty)) {
    return null;
  }
  return '${owner?.isEmpty ?? true ? '-' : owner}:'
      '${group?.isEmpty ?? true ? '-' : group}';
}

int _entryRank(SftpEntryType type) {
  return switch (type) {
    SftpEntryType.directory => 0,
    SftpEntryType.symlink => 1,
    SftpEntryType.file => 2,
    SftpEntryType.unknown => 3,
  };
}

String _entryTypeLabel(AppLocalizations l10n, SftpEntryType type) {
  return switch (type) {
    SftpEntryType.directory => l10n.sftpDirectoryLabel,
    SftpEntryType.file => l10n.sftpFileLabel,
    SftpEntryType.symlink => l10n.sftpSymlinkLabel,
    SftpEntryType.unknown => l10n.sftpUnknownLabel,
  };
}

String _formatBytes(int? bytes) {
  if (bytes == null) {
    return '';
  }
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit += 1;
  }
  if (unit == 0) {
    return '$bytes ${units[unit]}';
  }
  return '${value.toStringAsFixed(value >= 10 ? 0 : 1)} ${units[unit]}';
}

String _transferProgressLabel(AppLocalizations l10n, TransferTask task) {
  final total = task.totalBytes;
  if (total == null) {
    return l10n.transferBytesTransferred(_formatBytes(task.transferredBytes));
  }
  return '${_formatBytes(task.transferredBytes)} / ${_formatBytes(total)}';
}

String _transferStateLabel(AppLocalizations l10n, TransferState state) {
  return switch (state) {
    TransferState.queued => l10n.transferStateQueued,
    TransferState.running => l10n.transferStateRunning,
    TransferState.paused => l10n.transferStatePaused,
    TransferState.completed => l10n.transferStateCompleted,
    TransferState.failed => l10n.transferStateFailed,
    TransferState.canceled => l10n.transferStateCanceled,
  };
}

String _formatDuration(Duration duration) {
  final seconds = duration.inSeconds;
  if (seconds < 60) {
    return '${seconds}s';
  }
  final minutes = seconds ~/ 60;
  final remainingSeconds = seconds % 60;
  if (minutes < 60) {
    return '${minutes}m ${remainingSeconds}s';
  }
  final hours = minutes ~/ 60;
  final remainingMinutes = minutes % 60;
  return '${hours}h ${remainingMinutes}m';
}
