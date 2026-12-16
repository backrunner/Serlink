part of '../workspace_screen.dart';

class _JumpHostSelectionSection extends StatelessWidget {
  const _JumpHostSelectionSection({
    required this.hosts,
    required this.selectedHostIds,
    required this.enabled,
    required this.onChanged,
  });

  final Map<HostId, HostSummary> hosts;
  final List<HostId> selectedHostIds;
  final bool enabled;
  final ValueChanged<List<HostId>> onChanged;

  Future<void> _add(BuildContext context) async {
    final selected = selectedHostIds.toSet();
    final remaining = [
      for (final host in hosts.values)
        if (!selected.contains(host.id)) host,
    ];
    final id = await showSerlinkFormDialog<HostId>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _JumpHostPicker(hosts: remaining),
    );
    if (!context.mounted || id == null) return;
    onChanged([...selectedHostIds, id]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
      }
    });
  }

  void _move(int from, int to) {
    final ids = [...selectedHostIds];
    final id = ids.removeAt(from);
    ids.insert(to, id);
    onChanged(ids);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    final direct = selectedHostIds.isEmpty;
    final canAdd =
        selectedHostIds.where(hosts.containsKey).length < hosts.length;
    final side = context.usesTouchControls ? 44.0 : 32.0;
    Widget action(String key, String label, IconData icon, VoidCallback onTap) {
      return SerlinkIconButton(
        key: ValueKey(key),
        tooltip: label,
        constraints: BoxConstraints.tightFor(width: side, height: side),
        icon: Icon(icon, size: 18),
        onPressed: enabled ? onTap : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              direct ? l10n.hostDirectConnection : l10n.hostJumpHostsHeading,
              style: direct
                  ? Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: t.textSecondary)
                  : Theme.of(context).textTheme.labelLarge,
            ),
            if (canAdd)
              SerlinkOutlinedButton.icon(
                key: const ValueKey('jump-host-add'),
                size: context.usesTouchControls
                    ? SerlinkButtonSize.lg
                    : SerlinkButtonSize.sm,
                icon: const Icon(Icons.add, size: 16),
                label: Text(l10n.hostAddJumpHost),
                onPressed: enabled ? () => _add(context) : null,
              ),
          ],
        ),
        // The order here is the configured SSH route, independent of picker sorting.
        for (final (index, id) in selectedHostIds.indexed) ...[
          if (index == 0)
            const SizedBox(height: 8)
          else
            Divider(height: 1, color: t.borderSubtle),
          Padding(
            key: ValueKey('jump-host-selected-${id.value}'),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                SizedBox(
                  width: context.usesTouchControls ? 20 : 28,
                  child: Text(
                    '${index + 1}',
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: t.accentPrimary),
                  ),
                ),
                Expanded(child: _JumpHostLabel(hosts[id])),
                if (index > 0)
                  action(
                    'jump-host-up-${id.value}',
                    l10n.hostMoveJumpUp,
                    Icons.arrow_upward,
                    () => _move(index, index - 1),
                  ),
                if (index + 1 < selectedHostIds.length)
                  action(
                    'jump-host-down-${id.value}',
                    l10n.hostMoveJumpDown,
                    Icons.arrow_downward,
                    () => _move(index, index + 1),
                  )
                else if (index > 0 && !context.usesTouchControls)
                  SizedBox(width: side),
                action(
                  'jump-host-remove-${id.value}',
                  l10n.removeAction,
                  Icons.close,
                  () => onChanged([...selectedHostIds]..removeAt(index)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _JumpHostLabel extends StatelessWidget {
  const _JumpHostLabel(this.host);

  final HostSummary? host;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final theme = Theme.of(context).textTheme;
    final host = this.host;
    if (host == null) {
      return Text(
        context.l10n.connectionProfileHostNotFoundMessage,
        style: theme.bodySmall?.copyWith(color: t.statusDanger),
      );
    }
    final user = host.username.isEmpty ? '' : '${host.username}@';
    final address = '$user${host.hostname}:${host.port}';
    return SerlinkTooltip(
      message: '${host.displayName}\n$address',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            host.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.titleSmall?.copyWith(
              color: t.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            address,
            maxLines: context.usesTouchControls ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: theme.bodySmall?.copyWith(
              color: t.textSecondary,
              fontSize: 12,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _JumpHostPicker extends StatefulWidget {
  const _JumpHostPicker({required this.hosts});

  final List<HostSummary> hosts;

  @override
  State<_JumpHostPicker> createState() => _JumpHostPickerState();
}

class _JumpHostPickerState extends State<_JumpHostPicker> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late List<HostSummary> _results = widget.hosts;

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _filter(String query) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _results = filterHostSummaries(widget.hosts, query));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final touch = context.usesTouchControls;
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final shortList = widget.hosts.length <= 4;
    return SerlinkDialog(
      maxWidth: 480,
      title: Text(l10n.hostAddJumpHost),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!shortList) ...[
            SerlinkTextField(
              key: const ValueKey('jump-host-search'),
              controller: _search,
              autofocus: !touch,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.search,
              onChanged: _filter,
              onSubmitted: (_) {
                if (_results.length == 1) {
                  Navigator.pop(context, _results.single.id);
                }
              },
              decoration: InputDecoration(
                hintText: l10n.searchHostsPlaceholder,
                prefixIcon: Padding(
                  padding: EdgeInsetsDirectional.only(start: ios ? 10 : 0),
                  child: const Icon(Icons.search, size: 18),
                ),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : SerlinkIconButton(
                        tooltip: l10n.clearSearchTooltip,
                        onPressed: () {
                          _search.clear();
                          _filter('');
                        },
                        icon: const Icon(Icons.close, size: 16),
                      ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Flexible(
            child: SizedBox(
              height: ios ? double.infinity : (shortList ? null : 340),
              child: _results.isEmpty
                  ? Center(child: Text(l10n.hostsNoMatchesTitle))
                  : Scrollbar(
                      controller: _scroll,
                      thumbVisibility: !touch,
                      child: SerlinkScrollFade(
                        child: ListView.builder(
                          key: const ValueKey('jump-host-results'),
                          shrinkWrap: shortList,
                          controller: _scroll,
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          itemCount: _results.length,
                          itemBuilder: (context, index) {
                            final host = _results[index];
                            return SerlinkPressable(
                              key: ValueKey(
                                'jump-host-option-${host.id.value}',
                              ),
                              borderRadius: SerlinkRadii.control,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 9,
                              ),
                              onTap: () => Navigator.pop(context, host.id),
                              child: Row(
                                children: [
                                  Expanded(child: _JumpHostLabel(host)),
                                  Icon(
                                    Icons.add,
                                    color: context.tokens.textMuted,
                                    size: 18,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancelAction),
        ),
      ],
    );
  }
}
