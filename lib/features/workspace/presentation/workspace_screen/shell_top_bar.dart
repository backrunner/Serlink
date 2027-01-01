part of '../workspace_screen.dart';

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return SurfaceToolbar(
      child: Row(
        children: [
          const Expanded(child: _WindowDragRegion()),
          if (AppWindow.usesTrailingWindowControls) ...[
            const _WindowControls(),
          ],
        ],
      ),
    );
  }
}

class _WorkspaceHeaderSearch extends ConsumerStatefulWidget {
  const _WorkspaceHeaderSearch({
    super.key,
    required this.area,
    this.mobile = false,
  });

  final WorkspaceArea area;
  final bool mobile;

  @override
  ConsumerState<_WorkspaceHeaderSearch> createState() =>
      _WorkspaceHeaderSearchState();
}

class _WorkspaceHeaderSearchState
    extends ConsumerState<_WorkspaceHeaderSearch> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = _workspaceSearchQueryProvider(widget.area);
    final query = ref.watch(provider);
    if (_searchController.text != query) {
      _searchController.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    return ConstrainedBox(
      constraints: widget.mobile
          ? const BoxConstraints()
          : const BoxConstraints(minWidth: 180, maxWidth: 300),
      child: _WorkspaceSearchPill(
        fieldKey: widget.mobile
            ? const ValueKey('mobile-workspace-search-field')
            : const ValueKey('workspace-search-field'),
        controller: _searchController,
        placeholder: _workspaceSearchPlaceholder(context.l10n, widget.area),
        enabled: true,
        hasQuery: query.isNotEmpty,
        onChanged: (value) {
          ref.read(provider.notifier).setQuery(value);
        },
        onClear: () {
          _searchController.clear();
          ref.read(provider.notifier).clear();
        },
      ),
    );
  }
}

/// Compact pill-shaped search input with hover/focus border states, prefix
/// glyph, and an inline clear button.
class _WorkspaceSearchPill extends StatefulWidget {
  const _WorkspaceSearchPill({
    required this.fieldKey,
    required this.controller,
    required this.placeholder,
    required this.enabled,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String placeholder;
  final bool enabled;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  State<_WorkspaceSearchPill> createState() => _WorkspaceSearchPillState();
}

class _WorkspaceSearchPillState extends State<_WorkspaceSearchPill> {
  final FocusNode _focusNode = FocusNode();
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocus);
  }

  void _handleFocus() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final touch = context.usesTouchControls;
    final height = math.max(
      touch ? 44.0 : 34.0,
      MediaQuery.textScalerOf(context).scale(13.5) * 1.4 + 10,
    );
    final focused = widget.enabled && _focusNode.hasFocus;
    final hovered = widget.enabled && _hovered;
    final borderColor = focused
        ? t.accentPrimary
        : hovered
        ? t.borderStrong
        : t.borderSubtle;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 130),
        opacity: widget.enabled ? 1 : 0.56,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          height: height,
          padding: const EdgeInsets.only(left: 12, right: 2),
          decoration: BoxDecoration(
            color: focused ? t.surfaceBase : t.surfaceSunken,
            borderRadius: SerlinkRadii.pill,
            border: Border.all(color: borderColor, width: focused ? 1.4 : 1),
          ),
          child: Row(
            children: [
              Icon(
                Icons.search,
                size: 15,
                color: focused ? t.accentPrimary : t.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  label: widget.placeholder,
                  child: SerlinkTextField(
                    textInputAction: TextInputAction.search,
                    autocorrect: false,
                    enableSuggestions: false,
                    key: widget.fieldKey,
                    controller: widget.controller,
                    enabled: widget.enabled,
                    focusNode: _focusNode,
                    style: TextStyle(color: t.textPrimary, fontSize: 13.5),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      hintText: widget.placeholder,
                      hintStyle: TextStyle(color: t.textMuted, fontSize: 13.5),
                    ),
                    onChanged: widget.onChanged,
                  ),
                ),
              ),
              if (widget.enabled && widget.hasQuery)
                SerlinkIconButton(
                  key: const ValueKey('workspace-clear-search'),
                  tooltip: context.l10n.clearSearchTooltip,
                  constraints: BoxConstraints.tightFor(
                    width: touch ? 44 : 30,
                    height: touch ? 44 : 30,
                  ),
                  icon: Icon(
                    Icons.cancel,
                    color: t.textSecondary,
                    size: touch ? 18 : 16,
                  ),
                  onPressed: () {
                    widget.onClear();
                    _focusNode.requestFocus();
                  },
                )
              else
                const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }
}
