part of '../workspace_screen.dart';

class _SyncSettingsSection extends ConsumerStatefulWidget {
  const _SyncSettingsSection({required this.vaultState});

  final VaultState? vaultState;

  @override
  ConsumerState<_SyncSettingsSection> createState() =>
      _SyncSettingsSectionState();
}

class _SyncSettingsSectionState extends ConsumerState<_SyncSettingsSection> {
  var _updatingICloud = false;

  Future<void> _toggleICloudSync(bool enabled) async {
    if (_updatingICloud) {
      return;
    }
    setState(() {
      _updatingICloud = true;
    });
    try {
      await _setICloudSync(context, ref, enabled);
    } finally {
      if (mounted) {
        setState(() {
          _updatingICloud = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final vaultState = widget.vaultState;
    final canEdit = vaultState == VaultState.unlocked;
    final webDav = ref.watch(webDavSyncSettingsProvider);
    final iCloudAvailable = ref.watch(iCloudAvailableProvider);
    final knownDevices = canEdit ? ref.watch(syncKnownDevicesProvider) : null;
    final mobile = ref.watch(
      platformCapabilitiesProvider.select(
        (capabilities) => capabilities.prefersMobileWorkspaceShell,
      ),
    );
    final conflicts = ref.watch(syncConflictControllerProvider);
    final autoSync = ref.watch(autoSyncControllerProvider);
    final lastFailure = autoSync.lastFailure;
    final repairPlan = lastFailure == null
        ? null
        : ref.watch(syncRepairServiceProvider).planFor(lastFailure);
    final webDavRow = webDav.when(
      loading: () => _SettingsActionRow(
        icon: Icons.cloud_queue,
        title: 'WebDAV',
        subtitle: l10n.syncLoadingSettings,
        action: null,
      ),
      error: (error, stackTrace) => _SettingsActionRow(
        icon: Icons.cloud_queue,
        title: 'WebDAV',
        subtitle: _syncSettingsErrorMessage(l10n, error),
        action: _SettingsTextButton(
          onPressed: () => _showWebDavSyncDialog(context, ref, null),
          child: Text(l10n.syncConfigureAction),
        ),
      ),
      data: (settings) => _SettingsActionRow(
        icon: Icons.cloud_queue,
        title: 'WebDAV',
        subtitle: _webDavSettingsSubtitle(l10n, settings, autoSync, vaultState),
        action: _SettingsTextButton(
          onPressed: () => _showWebDavSyncDialog(context, ref, settings),
          child: Text(
            settings == null ? l10n.syncConfigureAction : l10n.syncEditAction,
          ),
        ),
      ),
    );

    final iCloudRow = iCloudAvailable.when<Widget?>(
      loading: () => _SettingsActionRow(
        icon: Icons.cloud_outlined,
        title: 'iCloud',
        subtitle: l10n.syncICloudChecking,
        action: null,
      ),
      error: (error, stackTrace) => _SettingsActionRow(
        icon: Icons.cloud_outlined,
        title: 'iCloud',
        subtitle: _syncSettingsErrorMessage(l10n, error),
        action: null,
      ),
      data: (available) {
        if (!available) {
          return null;
        }
        final cloudKit = ref.watch(cloudKitSyncSettingsProvider);
        return cloudKit.when(
              loading: () => _SettingsActionRow(
                icon: Icons.cloud_outlined,
                title: 'iCloud',
                subtitle: l10n.syncICloudChecking,
                action: null,
              ),
              error: (error, stackTrace) => _SettingsActionRow(
                icon: Icons.cloud_outlined,
                title: 'iCloud',
                subtitle: _syncSettingsErrorMessage(l10n, error),
                action: null,
              ),
              data: (settings) {
                final enabled = settings?.enabled ?? false;
                return _SettingsActionRow(
                  icon: Icons.cloud_outlined,
                  title: 'iCloud',
                  subtitle: _iCloudSettingsSubtitle(
                    l10n,
                    enabled,
                    autoSync,
                    vaultState,
                  ),
                  action: _SettingsSwitch(
                    key: const ValueKey('settings-icloud-sync-switch'),
                    value: enabled,
                    onChanged: _updatingICloud ? null : _toggleICloudSync,
                  ),
                );
              },
            ) ??
            _SettingsActionRow(
              icon: Icons.cloud_outlined,
              title: 'iCloud',
              subtitle: l10n.syncICloudChecking,
              action: null,
            );
      },
    );

    return _SettingsSection(
      title: l10n.syncSectionTitle,
      icon: Icons.cloud_sync_outlined,
      children: [
        webDavRow,
        ?iCloudRow,
        if (repairPlan != null) _SyncRepairRow(plan: repairPlan),
        if (conflicts.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) => _SyncConflictRow(
              conflicts: conflicts,
              mobile:
                  mobile ||
                  constraints.maxWidth < _settingsRowCompactBreakpoint,
            ),
          ),
        if (knownDevices != null)
          knownDevices.when(
            loading: () => _SettingsActionRow(
              icon: Icons.devices_outlined,
              title: l10n.syncDevicesTitle,
              subtitle: l10n.syncDevicesLoading,
              action: null,
            ),
            error: (error, stackTrace) => _SettingsActionRow(
              icon: Icons.devices_outlined,
              title: l10n.syncDevicesTitle,
              subtitle: _syncSettingsErrorMessage(l10n, error),
              action: null,
            ),
            data: (devices) => LayoutBuilder(
              builder: (context, constraints) {
                // Below the row compact breakpoint the trailing slot cannot
                // hold multiple buttons; keep the single view button and move
                // the reset action into the devices dialog.
                final compactActions =
                    mobile ||
                    constraints.maxWidth < _settingsRowCompactBreakpoint;
                final viewButton = _SettingsTextButton(
                  key: const ValueKey('settings-sync-devices-view-button'),
                  onPressed: () => _showSyncDevicesDialog(
                    context,
                    ref,
                    devices,
                    allowReset: compactActions,
                  ),
                  child: Text(
                    compactActions
                        ? l10n.syncViewAction
                        : devices.isEmpty
                        ? l10n.syncViewAction
                        : l10n.settingsManageAction,
                  ),
                );
                return _SettingsActionRow(
                  icon: Icons.devices_outlined,
                  title: l10n.syncDevicesTitle,
                  subtitle: _syncDevicesSubtitle(l10n, devices, mobile: true),
                  action: compactActions
                      ? viewButton
                      : Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          alignment: WrapAlignment.end,
                          children: [
                            viewButton,
                            _SettingsTextButton(
                              key: const ValueKey(
                                'settings-sync-devices-reset-button',
                              ),
                              onPressed: () => _rotateSyncDevice(context, ref),
                              child: Text(l10n.syncResetAction),
                            ),
                          ],
                        ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SyncRepairRow extends ConsumerStatefulWidget {
  const _SyncRepairRow({required this.plan});

  final SyncRepairPlan plan;

  @override
  ConsumerState<_SyncRepairRow> createState() => _SyncRepairRowState();
}

class _SyncRepairRowState extends ConsumerState<_SyncRepairRow> {
  var _busy = false;

  Future<void> _handleRepair() async {
    if (_busy) {
      return;
    }
    setState(() {
      _busy = true;
    });
    try {
      await _repairSync(context, ref, widget.plan);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final plan = widget.plan;
    final copy = _syncRepairCopy(l10n, plan);
    final actionLabel = plan.action == SyncRepairAction.resolveRemoteVaultMismatch
        ? l10n.syncResolveAction
        : l10n.syncRepairAction;
    return _SettingsActionRow(
      icon: Icons.build_outlined,
      title: l10n.syncRepairTitle,
      subtitle: copy.message,
      action: _SettingsTextButton(
        key: const ValueKey('settings-sync-repair-button'),
        onPressed: _busy ? null : _handleRepair,
        child: Text(actionLabel),
      ),
    );
  }
}

enum _RemoteVaultMismatchAction { replaceRemote, restoreLocal }

Future<_RemoteVaultMismatchAction?> _promptConfirmedRemoteVaultMismatchAction(
  BuildContext context, {
  required SyncProviderKind providerKind,
  required bool canReplaceRemote,
  Key? restoreButtonKey,
  Key? replaceButtonKey,
}) async {
  final action = await showSerlinkDialog<_RemoteVaultMismatchAction>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final l10n = context.l10n;
      final body = !canReplaceRemote
          ? l10n.syncRemoteVaultMismatchLockedBody
          : switch (providerKind) {
              SyncProviderKind.cloudKit => l10n.syncICloudRemoteVaultMismatchBody,
              SyncProviderKind.webDav => l10n.webDavRemoteVaultMismatchBody,
              _ => l10n.syncRepairRemoteVaultMismatchBody,
            };
      return SerlinkDialog(
        maxWidth: _adaptiveDialogWidth(context, _dialogWidthPrompt),
        title: Text(l10n.webDavRemoteVaultMismatchTitle),
        content: SingleChildScrollView(
          child: SerlinkAlert.warning(message: body),
        ),
        actions: [
          SerlinkTextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancelAction),
          ),
          SerlinkOutlinedButton(
            key: restoreButtonKey,
            onPressed: () => Navigator.of(
              context,
            ).pop(_RemoteVaultMismatchAction.restoreLocal),
            child: Text(l10n.webDavRestoreFromRemoteAction),
          ),
          if (canReplaceRemote)
            SerlinkFilledButton.danger(
              key: replaceButtonKey,
              onPressed: () => Navigator.of(
                context,
              ).pop(_RemoteVaultMismatchAction.replaceRemote),
              child: Text(l10n.webDavReplaceRemoteAction),
            ),
        ],
      );
    },
  );
  if (action == null || !context.mounted) {
    return null;
  }
  final l10n = context.l10n;
  final confirmed = await switch (action) {
    _RemoteVaultMismatchAction.replaceRemote => _confirmDialog(
      context,
      title: l10n.webDavReplaceRemoteConfirmTitle,
      body: l10n.webDavReplaceRemoteConfirmBody,
      confirmLabel: l10n.replaceAction,
      destructive: true,
    ),
    _RemoteVaultMismatchAction.restoreLocal => _confirmDialog(
      context,
      title: l10n.webDavRestoreFromRemoteConfirmTitle,
      body: l10n.webDavRestoreFromRemoteConfirmBody,
      confirmLabel: l10n.webDavRestoreFromRemoteAction,
      destructive: true,
    ),
  };
  if (!confirmed || !context.mounted) {
    return null;
  }
  return action;
}

Future<void> _snapshotLocalVaultBeforeAdoption(WidgetRef ref) async {
  try {
    await (await ref.read(
      automaticVaultBackupServiceProvider.future,
    )).createSnapshot(reason: 'before-remote-restore');
  } on Object {
    // The automatic backup is a safety net only; a snapshot failure must not
    // block an explicit, confirmed restore from the remote vault.
  }
}

Future<void> _adoptRemoteVaultFromSettings(
  WidgetRef ref, {
  required VaultHeader header,
  required SyncProviderKind kind,
}) async {
  await _snapshotLocalVaultBeforeAdoption(ref);
  ref.read(syncConflictControllerProvider.notifier).clear();
  await ref
      .read(vaultSessionControllerProvider.notifier)
      .adoptRemoteVaultHeader(
        header,
        kind: kind,
        notice: kind == SyncProviderKind.cloudKit
            ? VaultSessionNotice.cloudKitRemoteVaultAdopted
            : VaultSessionNotice.webDavRemoteVaultAdopted,
      );
}

Future<void> _confirmAndRebuildRemoteFromLocal(
  BuildContext context,
  WidgetRef ref, {
  required SyncProvider provider,
  required SyncProviderKind kind,
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final confirmed = await _confirmDialog(
    context,
    title: title,
    body: body,
    confirmLabel: confirmLabel,
    destructive: true,
  );
  if (!confirmed || !context.mounted) {
    return;
  }
  final l10n = context.l10n;
  final result = await ref
      .read(syncRunServiceProvider)
      .runRepair(provider, SyncRepairAction.rebuildRemoteFromLocal);
  ref
      .read(autoSyncControllerProvider.notifier)
      .markConflictResolution(result, providerKind: kind);
  ref
      .read(autoSyncControllerProvider.notifier)
      .requestSync(delay: Duration.zero);
  ref.invalidate(syncKnownDevicesProvider);
  if (context.mounted) {
    _showSnackBar(context, l10n.syncRemoteRepaired);
  }
}

Future<void> _resolveSyncRepairRemoteVaultMismatch(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = context.l10n;
  try {
    final target = await _targetSyncProvider(ref);
    if (target == null) {
      throw const SyncRunException(
        'sync.provider_missing',
        'No sync provider is enabled.',
      );
    }
    final provider = target.provider;
    final kind = target.kind;
    RemoteVaultDiscovery? discovery;
    try {
      discovery = await RemoteVaultDiscoveryService(provider).discover();
    } on SyncRunException catch (error) {
      if (error.code == 'sync.remote_header_missing' ||
          error.code == 'sync.remote_header_invalid' ||
          error.code == 'sync.remote_manifest_invalid' ||
          error.code == 'sync.remote_manifest_wrong_vault') {
        if (!context.mounted) {
          return;
        }
        await _confirmAndRebuildRemoteFromLocal(
          context,
          ref,
          provider: provider,
          kind: kind,
          title: l10n.syncRepairRemoteRebuildTitle,
          body: l10n.syncRepairRemoteRebuildBody,
          confirmLabel: l10n.syncRepairAction,
        );
        return;
      }
      rethrow;
    }
    if (!context.mounted) {
      return;
    }
    final localHeader = ref
        .read(vaultSessionControllerProvider.notifier)
        .service
        .header;
    if (discovery == null ||
        (localHeader != null &&
            syncVaultId(discovery.header) == syncVaultId(localHeader))) {
      ref
          .read(autoSyncControllerProvider.notifier)
          .requestSync(delay: Duration.zero);
      return;
    }
    final canReplaceRemote =
        ref.read(vaultSessionControllerProvider).value?.vaultState ==
        VaultState.unlocked;
    final action = await _promptConfirmedRemoteVaultMismatchAction(
      context,
      providerKind: kind,
      canReplaceRemote: canReplaceRemote,
      restoreButtonKey: const ValueKey('sync-remote-mismatch-restore-button'),
      replaceButtonKey: const ValueKey('sync-remote-mismatch-replace-button'),
    );
    if (action == null || !context.mounted) {
      return;
    }
    switch (action) {
      case _RemoteVaultMismatchAction.restoreLocal:
        await _adoptRemoteVaultFromSettings(
          ref,
          header: discovery.header,
          kind: kind,
        );
        if (context.mounted) {
          _showSnackBar(
            context,
            kind == SyncProviderKind.cloudKit
                ? l10n.syncICloudRemoteVaultAdoptedSnack
                : l10n.syncWebDavRemoteVaultAdoptedSnack,
          );
        }
      case _RemoteVaultMismatchAction.replaceRemote:
        final result = await ref
            .read(syncRunServiceProvider)
            .runRepair(provider, SyncRepairAction.rebuildRemoteFromLocal);
        ref
            .read(autoSyncControllerProvider.notifier)
            .markConflictResolution(result, providerKind: kind);
        ref
            .read(autoSyncControllerProvider.notifier)
            .requestSync(delay: Duration.zero);
        ref.invalidate(syncKnownDevicesProvider);
        if (context.mounted) {
          _showSnackBar(context, l10n.syncRemoteRepaired);
        }
    }
  } on Object catch (error) {
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  }
}

Future<void> _repairSync(
  BuildContext context,
  WidgetRef ref,
  SyncRepairPlan plan,
) async {
  if (plan.action == SyncRepairAction.resolveRemoteVaultMismatch) {
    await _resolveSyncRepairRemoteVaultMismatch(context, ref);
    return;
  }
  if (plan.action == SyncRepairAction.reviewLocalClock) {
    await _reviewLocalClock(context, ref, plan);
    return;
  }
  if (plan.action == SyncRepairAction.trustWebDavCertificate) {
    await _trustWebDavCertificate(context, ref, plan);
    return;
  }
  final copy = _syncRepairCopy(context.l10n, plan);
  final confirmed = await _confirmDialog(
    context,
    title: copy.title,
    body: copy.message,
    confirmLabel: context.l10n.syncRepairAction,
    destructive: plan.destructive,
  );
  if (!confirmed || !context.mounted) {
    return;
  }
  final l10n = context.l10n;
  try {
    final target = await _targetSyncProvider(ref);
    final provider = target?.provider;
    if (provider == null) {
      throw const SyncRunException(
        'sync.provider_missing',
        'No sync provider is enabled.',
      );
    }
    if (plan.action == SyncRepairAction.restoreLocalFromRemote) {
      await _snapshotLocalVaultBeforeAdoption(ref);
    }
    final result = await ref
        .read(syncRunServiceProvider)
        .runRepair(provider, plan.action);
    ref
        .read(autoSyncControllerProvider.notifier)
        .markConflictResolution(result, providerKind: target?.kind);
    ref
        .read(autoSyncControllerProvider.notifier)
        .requestSync(delay: Duration.zero);
    ref.invalidate(syncKnownDevicesProvider);
    if (context.mounted) {
      _showSnackBar(context, l10n.syncRemoteRepaired);
    }
  } on Object catch (error) {
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  }
}

WebDavTlsCertificateDetails? _lastFailureWebDavCertificate(WidgetRef ref) {
  final lastFailure = ref.read(autoSyncControllerProvider).lastFailure;
  return lastFailure is SyncProviderException
      ? WebDavTlsCertificateDetails.tryParse(lastFailure.diagnostic)
      : null;
}

Future<void> _trustWebDavCertificate(
  BuildContext context,
  WidgetRef ref,
  SyncRepairPlan plan,
) async {
  final certificate = _lastFailureWebDavCertificate(ref);
  if (certificate == null) {
    _showSnackBar(context, _syncRepairCopy(context.l10n, plan).message);
    return;
  }
  final l10n = context.l10n;
  final decision = await ref
      .read(securityModalServiceProvider)
      .confirmWebDavCertificate(certificate);
  if (decision != CertificateTrustDecision.trustAndSave) {
    return;
  }
  try {
    await ref
        .read(syncSettingsServiceProvider)
        .trustWebDavCertificate(certificate);
    ref.invalidate(webDavSyncSettingsProvider);
    ref
        .read(autoSyncControllerProvider.notifier)
        .requestSync(delay: Duration.zero);
    if (context.mounted) {
      _showSnackBar(context, l10n.syncWebDavCertificateTrustSaved);
    }
  } on Object catch (error) {
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  }
}

Future<void> _reviewLocalClock(
  BuildContext context,
  WidgetRef ref,
  SyncRepairPlan plan,
) async {
  final certificate = _lastFailureWebDavCertificate(ref);
  final copy = _syncRepairCopy(context.l10n, plan);
  await showSerlinkDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final t = context.tokens;
      final l10n = context.l10n;
      final detailStyle = Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: t.textSecondary);
      return SerlinkDialog(
        maxWidth: _adaptiveDialogWidth(context, _dialogWidthSmall),
        title: Text(copy.title),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SerlinkAlert.info(message: copy.message),
              const SizedBox(height: SerlinkSpacing.md),
              Text(
                l10n.syncLocalTimeLabel(_shortLocalDateTime(DateTime.now())),
                style: detailStyle,
              ),
              if (certificate != null) ...[
                const SizedBox(height: SerlinkSpacing.sm),
                Text(
                  l10n.syncEndpointLabel('${certificate.endpoint}'),
                  style: detailStyle,
                ),
                const SizedBox(height: SerlinkSpacing.sm),
                Text(
                  l10n.syncValidFromLabel(
                    _shortLocalDateTime(certificate.validFrom),
                  ),
                  style: detailStyle,
                ),
                const SizedBox(height: SerlinkSpacing.sm),
                Text(
                  l10n.syncValidUntilLabel(
                    _shortLocalDateTime(certificate.validUntil),
                  ),
                  style: detailStyle,
                ),
              ],
            ],
          ),
        ),
        actions: [
          SerlinkFilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.doneAction),
          ),
        ],
      );
    },
  );
}

class _SyncConflictRow extends ConsumerWidget {
  const _SyncConflictRow({required this.conflicts, required this.mobile});

  final List<SyncRecordConflict> conflicts;
  final bool mobile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final reviewButton = _SettingsTextButton(
      key: const ValueKey('settings-sync-conflicts-view-button'),
      onPressed: () => _reviewSyncConflicts(context, ref, conflicts),
      child: Text(mobile ? l10n.syncViewAction : l10n.syncReviewAction),
    );
    return _SettingsActionRow(
      icon: Icons.report_problem_outlined,
      title: l10n.syncConflictsTitle,
      subtitle: l10n.syncConflictsSubtitle(conflicts.length),
      action: mobile
          ? reviewButton
          : Wrap(
              spacing: 4,
              runSpacing: 4,
              alignment: WrapAlignment.end,
              children: [
                reviewButton,
                _SettingsTextButton(
                  onPressed: () => _resolveSyncConflicts(
                    context,
                    ref,
                    SyncConflictResolution.useRemote,
                    conflicts,
                  ),
                  child: Text(l10n.syncUseRemoteAction),
                ),
                _SettingsTextButton(
                  onPressed: () => _resolveSyncConflicts(
                    context,
                    ref,
                    SyncConflictResolution.keepLocal,
                    conflicts,
                  ),
                  child: Text(l10n.syncKeepLocalAction),
                ),
              ],
            ),
    );
  }
}

Future<void> _reviewSyncConflicts(
  BuildContext context,
  WidgetRef ref,
  List<SyncRecordConflict> conflicts,
) async {
  final result = await showSerlinkDialog<SyncRunResult>(
    context: context,
    barrierDismissible: false,
    builder: (context) => _SyncConflictReviewDialog(conflicts: conflicts),
  );
  if (result != null && context.mounted) {
    _showSnackBar(
      context,
      context.l10n.syncConflictsResolvedSnack(result.recordsUploaded),
    );
  }
}

Future<void> _resolveSyncConflicts(
  BuildContext context,
  WidgetRef ref,
  SyncConflictResolution resolution,
  List<SyncRecordConflict> conflicts,
) async {
  final useRemote = resolution == SyncConflictResolution.useRemote;
  final confirmed = await _confirmDialog(
    context,
    title: useRemote
        ? context.l10n.syncUseRemoteTitle
        : context.l10n.syncKeepLocalTitle,
    body: useRemote
        ? context.l10n.syncUseRemoteBody
        : context.l10n.syncKeepLocalBody,
    confirmLabel: useRemote
        ? context.l10n.syncUseRemoteAction
        : context.l10n.syncKeepLocalAction,
    destructive: true,
  );
  if (!confirmed || !context.mounted) {
    return;
  }
  final resolved = await _applySyncConflictResolution(
    context,
    ref,
    resolution,
    conflicts,
  );
  if (resolved != null && context.mounted) {
    _showSnackBar(
      context,
      context.l10n.syncConflictsResolvedSnack(resolved.recordsUploaded),
    );
  }
}

Future<SyncRunResult?> _applySyncConflictResolution(
  BuildContext context,
  WidgetRef ref,
  SyncConflictResolution resolution,
  List<SyncRecordConflict> acceptedConflicts,
) async {
  final l10n = context.l10n;
  ({SyncProvider provider, SyncProviderKind kind})? target;
  try {
    target = await _targetSyncProvider(ref);
    final provider = target?.provider;
    if (provider == null) {
      throw const SyncRunException(
        'sync.provider_missing',
        'No sync provider is enabled.',
      );
    }
    final result = await ref
        .read(syncRunServiceProvider)
        .resolveConflicts(
          provider,
          resolution,
          acceptedConflicts: acceptedConflicts,
        );
    ref.read(syncConflictControllerProvider.notifier).clear();
    ref
        .read(autoSyncControllerProvider.notifier)
        .markConflictResolution(result, providerKind: target?.kind);
    ref
        .read(autoSyncControllerProvider.notifier)
        .requestSync(delay: Duration.zero);
    ref.invalidate(syncKnownDevicesProvider);
    return result;
  } on SyncRunConflictException catch (error) {
    ref
        .read(syncConflictControllerProvider.notifier)
        .setConflicts(error.conflicts, providerKind: target?.kind);
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  } on Object catch (error) {
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  }
  return null;
}

Future<SyncRunResult?> _applySyncConflictMerges(
  BuildContext context,
  WidgetRef ref,
  List<SyncMergedConflict> merges,
) async {
  final l10n = context.l10n;
  ({SyncProvider provider, SyncProviderKind kind})? target;
  try {
    target = await _targetSyncProvider(ref);
    final provider = target?.provider;
    if (provider == null) {
      throw const SyncRunException(
        'sync.provider_missing',
        'No sync provider is enabled.',
      );
    }
    final result = await ref
        .read(syncRunServiceProvider)
        .applyMergedConflicts(provider, merges: merges);
    ref.read(syncConflictControllerProvider.notifier).clear();
    ref
        .read(autoSyncControllerProvider.notifier)
        .markConflictResolution(result, providerKind: target?.kind);
    ref
        .read(autoSyncControllerProvider.notifier)
        .requestSync(delay: Duration.zero);
    ref.invalidate(syncKnownDevicesProvider);
    return result;
  } on SyncRunConflictException catch (error) {
    ref
        .read(syncConflictControllerProvider.notifier)
        .setConflicts(error.conflicts, providerKind: target?.kind);
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  } on Object catch (error) {
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  }
  return null;
}

Future<({SyncProvider provider, SyncProviderKind kind})?> _targetSyncProvider(
  WidgetRef ref,
) async {
  final conflictProviderKind = ref
      .read(syncConflictControllerProvider.notifier)
      .providerKind;
  final failedProviderKind = ref
      .read(autoSyncControllerProvider)
      .lastProviderKind;
  final preferred = await _syncProviderForKind(
    ref,
    conflictProviderKind ?? failedProviderKind,
  );
  if (preferred != null) {
    return preferred;
  }
  final provider = await ref
      .read(syncSettingsServiceProvider)
      .activeSyncProvider();
  if (provider == null) {
    return null;
  }
  return (provider: provider, kind: (await provider.capabilities()).kind);
}

Future<({SyncProvider provider, SyncProviderKind kind})?> _syncProviderForKind(
  WidgetRef ref,
  SyncProviderKind? kind,
) async {
  return switch (kind) {
    SyncProviderKind.cloudKit =>
      ref.read(platformCapabilitiesProvider).cloudKitSync &&
              (await ref.read(syncSettingsServiceProvider).readCloudKit())
                      ?.enabled ==
                  true
          ? (
              provider: ref.read(cloudKitSyncProviderFactoryProvider)(),
              kind: SyncProviderKind.cloudKit,
            )
          : null,
    SyncProviderKind.webDav =>
      (await ref.read(syncSettingsServiceProvider).readWebDav())?.enabled ==
              true
          ? (
              provider: await ref.read(webDavSyncProviderFactoryProvider)(
                ref.read(syncSettingsServiceProvider),
              ),
              kind: SyncProviderKind.webDav,
            )
          : null,
    _ => null,
  };
}

Future<void> _persistICloudSyncSetting(
  WidgetRef ref, {
  required bool enabled,
  required VaultHeader? header,
}) async {
  await ref.read(syncSettingsServiceProvider).saveCloudKit(enabled);
  if (header != null) {
    final vaultId = syncVaultId(header);
    await ref
        .read(cloudKitSyncShadowSettingsStoreProvider)
        .save(vaultId: vaultId, enabled: enabled);
    if (!enabled) {
      await ref
          .read(encryptedSnapshotStagingRepositoryProvider)
          .clear(providerKind: SyncProviderKind.cloudKit, vaultId: vaultId);
      await ref
          .read(pendingRemoteResetRepositoryProvider)
          .clear(providerKind: SyncProviderKind.cloudKit, vaultId: vaultId);
    }
  }
  ref.invalidate(cloudKitSyncSettingsProvider);
}

Future<void> _setICloudSync(
  BuildContext context,
  WidgetRef ref,
  bool enabled,
) async {
  final l10n = context.l10n;
  try {
    final provider = enabled
        ? ref.read(cloudKitSyncProviderFactoryProvider)()
        : null;
    final header = ref
        .read(vaultSessionControllerProvider.notifier)
        .service
        .header;
    if (enabled && provider != null) {
      await ensureRemoteSyncCompatibleForEnable(provider);
      if (header != null) {
        final discovery = await RemoteVaultDiscoveryService(
          provider,
        ).discover();
        if (!context.mounted) {
          return;
        }
        if (discovery != null &&
            syncVaultId(discovery.header) != syncVaultId(header)) {
          final canReplaceRemote =
              ref.read(vaultSessionControllerProvider).value?.vaultState ==
              VaultState.unlocked;
          final action = await _promptConfirmedRemoteVaultMismatchAction(
            context,
            providerKind: SyncProviderKind.cloudKit,
            canReplaceRemote: canReplaceRemote,
            restoreButtonKey: const ValueKey(
              'sync-remote-mismatch-restore-button',
            ),
            replaceButtonKey: const ValueKey(
              'sync-remote-mismatch-replace-button',
            ),
          );
          if (action == null || !context.mounted) {
            return;
          }
          switch (action) {
            case _RemoteVaultMismatchAction.restoreLocal:
              await _adoptRemoteVaultFromSettings(
                ref,
                header: discovery.header,
                kind: SyncProviderKind.cloudKit,
              );
              if (context.mounted) {
                _showSnackBar(context, l10n.syncICloudRemoteVaultAdoptedSnack);
              }
              return;
            case _RemoteVaultMismatchAction.replaceRemote:
              await _persistICloudSyncSetting(
                ref,
                enabled: true,
                header: header,
              );
              final result = await ref
                  .read(syncRunServiceProvider)
                  .runRepair(provider, SyncRepairAction.rebuildRemoteFromLocal);
              ref
                  .read(autoSyncControllerProvider.notifier)
                  .markConflictResolution(
                    result,
                    providerKind: SyncProviderKind.cloudKit,
                  );
              ref
                  .read(autoSyncControllerProvider.notifier)
                  .requestSync(delay: Duration.zero);
              ref.invalidate(syncKnownDevicesProvider);
              if (context.mounted) {
                _showSnackBar(context, l10n.syncICloudEnabledSnack);
              }
              return;
          }
        }
      }
    }
    await _persistICloudSyncSetting(ref, enabled: enabled, header: header);
    if (enabled) {
      if (header == null) {
        await ref
            .read(vaultSessionControllerProvider.notifier)
            .refreshCloudKitVaultDiscovery();
      }
      ref.read(autoSyncControllerProvider.notifier).requestSync();
    }
    if (context.mounted) {
      _showSnackBar(
        context,
        enabled ? l10n.syncICloudEnabledSnack : l10n.syncICloudPausedSnack,
      );
    }
  } on Object catch (error) {
    if (context.mounted) {
      _showSnackBar(context, _syncSettingsErrorMessage(l10n, error));
    }
  }
}

String _iCloudSettingsSubtitle(
  AppLocalizations l10n,
  bool enabled,
  AutoSyncStatus autoSync,
  VaultState? vaultState,
) {
  if (!enabled) {
    return l10n.syncPausedICloudSubtitle;
  }
  return _autoSyncStatusSubtitle(l10n, autoSync, vaultState);
}

String _webDavSettingsSubtitle(
  AppLocalizations l10n,
  WebDavSyncSettings? settings,
  AutoSyncStatus autoSync,
  VaultState? vaultState,
) {
  if (settings == null) {
    return l10n.syncWebDavNotConfiguredSubtitle;
  }
  final state = settings.enabled
      ? l10n.syncEnabledStatus
      : l10n.syncPausedStatus;
  final security = settings.allowInsecureHttp
      ? l10n.syncHttpAllowedStatus
      : l10n.syncHttpsStatus;
  final sync = settings.enabled
      ? _autoSyncStatusSubtitle(l10n, autoSync, vaultState)
      : null;
  return l10n.joinMetadata([
    state,
    security,
    '${settings.endpoint.host}${settings.basePath}',
    ?sync,
  ]);
}

String _autoSyncStatusSubtitle(
  AppLocalizations l10n,
  AutoSyncStatus status,
  VaultState? vaultState,
) {
  return switch (status.phase) {
    AutoSyncPhase.disabled => switch (vaultState) {
      VaultState.uninitialized => l10n.syncAutoSyncNeedsVault,
      VaultState.locked => l10n.syncAutoSyncNeedsUnlock,
      _ => l10n.syncAutoSyncWaiting,
    },
    AutoSyncPhase.idle =>
      status.lastCompletedAt == null
          ? l10n.syncAutoSyncReady
          : l10n.syncLastSynced(
              _syncLastCompletedTime(status.lastCompletedAt!),
            ),
    AutoSyncPhase.scheduled => l10n.syncAutoSyncQueued,
    AutoSyncPhase.syncing => l10n.syncSyncingAutomatically,
    AutoSyncPhase.conflicts => l10n.syncConflictCount(status.conflictCount),
    AutoSyncPhase.failed => _autoSyncFailureSubtitle(l10n, status),
  };
}

String _autoSyncFailureSubtitle(AppLocalizations l10n, AutoSyncStatus status) {
  final failedAt = status.lastFailedAt;
  final failureStatus = failedAt == null
      ? l10n.syncAutoSyncFailed
      : l10n.syncLastFailed(_syncLastCompletedTime(failedAt));
  final message = status.lastFailureMessage;
  if (message == null || message.isEmpty) {
    return failureStatus;
  }
  return '$failureStatus\n$message';
}

String _syncLastCompletedTime(DateTime value) {
  final local = value.toLocal();
  final now = DateTime.now();
  final datePrefix = _isSameLocalDay(local, now)
      ? ''
      : '${_fourDigits(local.year)}-${_twoDigits(local.month)}-'
            '${_twoDigits(local.day)} ';
  return '$datePrefix${_twoDigits(local.hour)}:${_twoDigits(local.minute)}:'
      '${_twoDigits(local.second)}';
}

bool _isSameLocalDay(DateTime a, DateTime b) {
  final localA = a.toLocal();
  final localB = b.toLocal();
  return localA.year == localB.year &&
      localA.month == localB.month &&
      localA.day == localB.day;
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

String _fourDigits(int value) => value.toString().padLeft(4, '0');

({String title, String message}) _syncRepairCopy(
  AppLocalizations l10n,
  SyncRepairPlan plan,
) {
  return switch (plan.action) {
    SyncRepairAction.reviewLocalClock => (
      title: l10n.syncRepairClockTitle,
      message: l10n.syncRepairClockBody,
    ),
    SyncRepairAction.trustWebDavCertificate => (
      title: l10n.syncRepairTrustCertificateTitle,
      message: l10n.syncRepairTrustCertificateBody,
    ),
    SyncRepairAction.initializeEmptyRemote => (
      title: l10n.syncRepairInitializeRemoteTitle,
      message: l10n.syncRepairInitializeRemoteBody,
    ),
    SyncRepairAction.rebuildRemoteFromLocal => (
      title: l10n.syncRepairRemoteRebuildTitle,
      message: l10n.syncRepairRemoteRebuildBody,
    ),
    SyncRepairAction.resolveRemoteVaultMismatch => (
      title: l10n.syncRepairRemoteVaultMismatchTitle,
      message: l10n.syncRepairRemoteVaultMismatchBody,
    ),
    SyncRepairAction.restoreLocalFromRemote => (
      title: l10n.syncRepairRestoreLocalTitle,
      message: l10n.syncRepairRestoreLocalBody,
    ),
  };
}

String _syncSettingsErrorMessage(AppLocalizations l10n, Object error) {
  if (error is SyncSettingsException) {
    return error.message;
  }
  if (error is SyncDeviceException) {
    return error.message;
  }
  if (error is SyncRunException) {
    return localizedSyncRunExceptionMessage(l10n, error);
  }
  if (error is SyncProviderException) {
    return error.message;
  }
  if (error is VaultException) {
    return localizedVaultExceptionMessage(l10n, error);
  }
  return l10n.syncSettingsLoadFailed;
}
