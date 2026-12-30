part of '../workspace_screen.dart';

class _McpSftpApprovalSection extends ConsumerStatefulWidget {
  const _McpSftpApprovalSection();

  @override
  ConsumerState<_McpSftpApprovalSection> createState() =>
      _McpSftpApprovalSectionState();
}

class _McpSftpApprovalSectionState
    extends ConsumerState<_McpSftpApprovalSection> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final policy = ref.watch(mcpSftpApprovalSettingsProvider);
    final model = ref.watch(commandDecisionSettingsProvider).value;
    final mode = policy.value?.mode ?? McpSftpApprovalMode.standard;
    final disabled = _saving || !policy.hasValue || policy.hasError;
    final renew =
        mode == McpSftpApprovalMode.model &&
        (model?.readyForSftp != true ||
            policy.value?.modelConsent != model?.modelRevision);
    final description = switch (mode) {
      McpSftpApprovalMode.standard => l10n.settingsMcpSftpStandardHint,
      McpSftpApprovalMode.bypass => l10n.settingsMcpSftpBypassHint,
      McpSftpApprovalMode.model when renew => l10n.settingsMcpSftpRenew,
      McpSftpApprovalMode.model => l10n.settingsMcpSftpModelHint,
    };
    return _McpCard(
      children: [
        Row(
          children: [
            Icon(
              Icons.folder_outlined,
              size: 18,
              color: context.tokens.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.settingsMcpSftpTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          policy.hasError ? l10n.settingsMcpSftpUnavailable : description,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (mode == McpSftpApprovalMode.model && !renew && model != null)
          Text(model.model, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        ExcludeFocus(
          excluding: disabled,
          child: IgnorePointer(
            ignoring: disabled,
            child: SerlinkSelect<McpSftpApprovalMode>(
              key: const ValueKey('settings-mcp-sftp-approval'),
              compact: true,
              value: mode,
              items: [
                SerlinkSelectItem(
                  value: McpSftpApprovalMode.standard,
                  label: l10n.settingsMcpSftpStandard,
                ),
                SerlinkSelectItem(
                  value: McpSftpApprovalMode.bypass,
                  label: l10n.settingsMcpSftpBypass,
                ),
                SerlinkSelectItem(
                  value: McpSftpApprovalMode.model,
                  label: l10n.settingsMcpSftpModel,
                ),
              ],
              onChanged: (value) {
                if (!disabled && value != mode) unawaited(_save(value));
              },
            ),
          ),
        ),
        if (renew)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _SettingsTextButton(
              key: const ValueKey('settings-mcp-sftp-renew'),
              onPressed: disabled
                  ? null
                  : () => _save(McpSftpApprovalMode.model),
              child: Text(l10n.settingsMcpGuardConfigure),
            ),
          ),
      ],
    );
  }

  Future<void> _save(McpSftpApprovalMode mode) async {
    final l10n = context.l10n;
    setState(() => _saving = true);
    try {
      CommandDecisionSettings? model;
      if (mode == McpSftpApprovalMode.model) {
        final guard = ref.read(commandDecisionGuardProvider);
        model = await guard.readSettings();
        if (!mounted) return;
        if (!model.readyForSftp) {
          final initial = model;
          final saved = await showSerlinkFormDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (_) =>
                _McpCommandGuardDialog(initial: initial, forSftp: true),
          );
          if (!mounted || saved != true) return;
          model = await guard.readSettings();
          if (!mounted) return;
        }
      }
      if (mode != McpSftpApprovalMode.standard && !await _confirm(model)) {
        return;
      }
      if (!mounted) return;
      await ref.read(mcpSftpApprovalProvider).save(mode, consentedModel: model);
      if (mounted) ref.invalidate(mcpSftpApprovalSettingsProvider);
    } on Object {
      if (mounted) _showSnackBar(context, l10n.settingsMcpSftpUnavailable);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirm(CommandDecisionSettings? model) async {
    final l10n = context.l10n;
    final accepted = await showSerlinkDialog<bool>(
      context: context,
      builder: (context) => SerlinkDialog(
        maxWidth: _adaptiveDialogWidth(context, 480),
        title: Text(l10n.settingsMcpSftpTitle),
        content: SerlinkScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (model == null)
                Text(l10n.settingsMcpSftpBypassHint)
              else ...[
                Text(switch (model.connection.provider) {
                  CommandDecisionProvider.typesafe => 'TypeSafe Jev',
                  CommandDecisionProvider.gemini => 'Google Gemini Decision',
                  CommandDecisionProvider.cloudflare => 'Cloudflare Clef',
                  CommandDecisionProvider.local =>
                    l10n.settingsMcpGuardLocalProvider,
                }, style: Theme.of(context).textTheme.titleSmall),
                Text(model.model),
                if (model.connection.endpoint.isNotEmpty)
                  Text(model.connection.endpoint),
                if (model.connection.accountId.isNotEmpty)
                  Text(model.connection.accountId),
                const SizedBox(height: 12),
                Text(l10n.settingsMcpSftpSharing),
                const SizedBox(height: 12),
                Text(l10n.settingsMcpSftpModelHint),
              ],
            ],
          ),
        ),
        actions: [
          SerlinkTextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelAction),
          ),
          SerlinkFilledButton(
            key: const ValueKey('settings-mcp-sftp-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsEnableAction),
          ),
        ],
      ),
    );
    return accepted == true;
  }
}
