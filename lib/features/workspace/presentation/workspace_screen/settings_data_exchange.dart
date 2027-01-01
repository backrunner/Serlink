part of '../workspace_screen.dart';

Future<void> _showDataExchangeDialog(
  BuildContext context,
  WidgetRef ref, {
  required bool canImportHostData,
}) {
  return showSerlinkDialog<void>(
    context: context,
    builder: (dialogContext) {
      Future<void> runAction(_DataExchangeAction action) async {
        Navigator.of(dialogContext).pop();
        await Future<void>.delayed(Duration.zero);
        if (!context.mounted) {
          return;
        }
        switch (action) {
          case _DataExchangeAction.exportVaultBackup:
            await _exportVaultBackup(context, ref);
          case _DataExchangeAction.exportDiagnosticBundle:
            await _exportDiagnosticBundle(context, ref);
          case _DataExchangeAction.exportHostMetadata:
            await _exportHostMetadata(context, ref);
          case _DataExchangeAction.exportOpenSshConfig:
            await _exportOpenSshConfig(context, ref);
          case _DataExchangeAction.exportIdentityMetadata:
            await _exportIdentityMetadata(context, ref);
          case _DataExchangeAction.importVaultBackup:
            await _importVaultBackup(context, ref);
          case _DataExchangeAction.importOpenSshConfig:
            await _importOpenSshConfig(context, ref);
          case _DataExchangeAction.importKnownHosts:
            await _importKnownHosts(context, ref);
          case _DataExchangeAction.importOpenSshCertificate:
            await _importOpenSshCertificate(context, ref);
        }
      }

      return _DataExchangeDialog(
        canImportHostData: canImportHostData,
        onActionSelected: (action) => unawaited(runAction(action)),
      );
    },
  );
}

enum _DataExchangeAction {
  exportVaultBackup,
  exportDiagnosticBundle,
  exportHostMetadata,
  exportOpenSshConfig,
  exportIdentityMetadata,
  importVaultBackup,
  importOpenSshConfig,
  importKnownHosts,
  importOpenSshCertificate,
}

class _DataExchangeDialog extends StatefulWidget {
  const _DataExchangeDialog({
    required this.canImportHostData,
    required this.onActionSelected,
  });

  final bool canImportHostData;
  final ValueChanged<_DataExchangeAction> onActionSelected;

  @override
  State<_DataExchangeDialog> createState() => _DataExchangeDialogState();
}

class _DataExchangeDialogState extends State<_DataExchangeDialog> {
  var _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final canImportHostData = widget.canImportHostData;
    final onActionSelected = widget.onActionSelected;

    return SerlinkDialog(
      maxWidth: _adaptiveDialogWidth(context, _dialogWidthDataExchange),
      contentPadding: EdgeInsets.zero,
      title: Row(
        children: [
          Expanded(child: Text(l10n.dataExchangeTitle)),
          _SettingsDetailsButton(
            key: const ValueKey('data-exchange-details-button'),
            expanded: _showDetails,
            onPressed: () => setState(() => _showDetails = !_showDetails),
          ),
          SerlinkIconButton(
            key: const ValueKey('data-exchange-close-button'),
            tooltip: l10n.closeAction,
            visualDensity: VisualDensity.compact,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 720),
        child: SerlinkScrollView(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!canImportHostData) ...[
                  Text(
                    l10n.dataExchangeSubtitle,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: t.textSecondary),
                  ),
                  const SizedBox(height: 12),
                ],
                SurfaceSection(
                  title: l10n.dataExchangeExportSection,
                  children: [
                    _DataExchangeActionTile(
                      icon: Icons.lock_outline,
                      title: l10n.dataExchangeExportBackupTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeExportBackupSubtitle
                          : null,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.exportVaultBackup,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.support_agent_outlined,
                      title: l10n.dataExchangeExportDiagnosticBundleTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeExportDiagnosticBundleSubtitle
                          : null,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.exportDiagnosticBundle,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.dns_outlined,
                      title: l10n.dataExchangeExportHostMetadataTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeExportHostMetadataSubtitle
                          : null,
                      enabled: canImportHostData,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.exportHostMetadata,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.terminal_outlined,
                      title: l10n.dataExchangeExportOpenSshConfigTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeExportOpenSshConfigSubtitle
                          : null,
                      enabled: canImportHostData,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.exportOpenSshConfig,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.badge_outlined,
                      title: l10n.dataExchangeExportIdentityMetadataTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeExportIdentityMetadataSubtitle
                          : null,
                      enabled: canImportHostData,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.exportIdentityMetadata,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SurfaceSection(
                  title: l10n.dataExchangeImportSection,
                  children: [
                    _DataExchangeActionTile(
                      icon: Icons.restore_outlined,
                      title: l10n.dataExchangeImportBackupTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeImportBackupSubtitle
                          : null,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.importVaultBackup,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.terminal_outlined,
                      title: l10n.dataExchangeImportOpenSshConfigTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeImportOpenSshConfigSubtitle
                          : null,
                      enabled: canImportHostData,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.importOpenSshConfig,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.verified_outlined,
                      title: l10n.dataExchangeImportKnownHostsTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeImportKnownHostsSubtitle
                          : null,
                      enabled: canImportHostData,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.importKnownHosts,
                      ),
                    ),
                    _DataExchangeActionTile(
                      icon: Icons.key_outlined,
                      title: l10n.dataExchangeImportOpenSshCertificateTitle,
                      subtitle: _showDetails
                          ? l10n.dataExchangeImportOpenSshCertificateSubtitle
                          : null,
                      enabled: canImportHostData,
                      onPressed: () => onActionSelected(
                        _DataExchangeAction.importOpenSshCertificate,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DataExchangeActionTile extends StatelessWidget {
  const _DataExchangeActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onPressed,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;

    return Semantics(
      enabled: enabled,
      button: true,
      hint: enabled ? null : context.l10n.dataExchangeLockedSubtitle,
      child: Opacity(
        opacity: enabled ? 1 : 0.65,
        child: SerlinkPressable(
          onTap: enabled ? onPressed : null,
          borderRadius: SerlinkRadii.control,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            children: [
              SizedBox.square(
                dimension: 40,
                child: Center(
                  child: Icon(icon, size: 20, color: t.textSecondary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: t.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: t.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                enabled ? Icons.chevron_right : Icons.lock_outline,
                size: 20,
                color: t.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
