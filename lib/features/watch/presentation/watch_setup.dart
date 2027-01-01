part of 'watch_screen.dart';

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    this.description,
    required this.selected,
    required this.onTap,
    this.icon,
    super.key,
  });
  final String title;
  final String? description;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: SerlinkRadii.control,
          border: Border.all(
            color: selected ? t.accentPrimary : t.borderSubtle,
          ),
          color: selected
              ? t.accentPrimary.withValues(alpha: 0.06)
              : t.surfaceRaised,
        ),
        child: SerlinkPressable(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: description == null
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  color: selected ? t.accentPrimary : t.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    _Heading(title),
                    if (description case final detail?) _Hint(detail),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 20,
                color: selected ? t.accentPrimary : t.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Picker<T extends Object> extends StatelessWidget {
  const _Picker({
    required this.title,
    required this.values,
    required this.current,
    required this.label,
    required this.detail,
    required this.choose,
    this.empty,
    super.key,
  });
  final String title;
  final String? empty;
  final List<T> values;
  final T? current;
  final String Function(T item) label, detail;
  final ValueChanged<T?> choose;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = context.tokens;
    final selected = current;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        _Heading(title),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: t.borderSubtle),
            borderRadius: SerlinkRadii.control,
          ),
          child: Row(
            children: [
              Expanded(
                child: SerlinkPressable(
                  padding: const EdgeInsets.all(12),
                  onTap: values.isEmpty
                      ? null
                      : () async {
                          final result = await showSerlinkDialog<T>(
                            context: context,
                            useSafeArea: true,
                            builder: (_) => _Candidates<T>(picker: this),
                          );
                          if (result != null && context.mounted) choose(result);
                        },
                  child: Row(
                    children: [
                      Expanded(
                        child: selected == null
                            ? _Hint(empty ?? l.selectAction)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 4,
                                children: [
                                  Text(label(selected)),
                                  _Hint(detail(selected)),
                                ],
                              ),
                      ),
                      Icon(Icons.unfold_more, color: t.textMuted, size: 19),
                    ],
                  ),
                ),
              ),
              if (selected != null && empty != null)
                SerlinkIconButton(
                  tooltip: l.removeAction,
                  onPressed: () => choose(null),
                  icon: const Icon(Icons.close, size: 18),
                ),
            ],
          ),
        ),
        if (values.isEmpty) _Hint(l.hostsNoMatchesTitle),
      ],
    );
  }
}

class _Candidates<T extends Object> extends StatefulWidget {
  const _Candidates({required this.picker});
  final _Picker<T> picker;
  @override
  State<_Candidates<T>> createState() => _CandidatesState<T>();
}

class _CandidatesState<T extends Object> extends State<_Candidates<T>> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  late List<T> options = widget.picker.values;
  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _filter(String text) {
    final picker = widget.picker;
    final query = text.trim().toLowerCase();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(
      () => options = query.isEmpty
          ? picker.values
          : picker.values
                .where(
                  (item) => '${picker.label(item)} ${picker.detail(item)}'
                      .toLowerCase()
                      .contains(query),
                )
                .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = widget.picker;
    return SerlinkDialog(
      maxWidth: 500,
      title: Text(p.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          _Input(
            _search,
            l.searchAction,
            changed: _filter,
            autofocus: true,
            key: const ValueKey('watch-search'),
          ),
          Flexible(
            child: SizedBox(
              height: 300,
              child: options.isEmpty
                  ? Center(child: Text(l.hostsNoMatchesTitle))
                  : ListView.builder(
                      controller: _scroll,
                      itemCount: options.length,
                      itemBuilder: (context, index) {
                        final item = options[index];
                        return SerlinkPressable(
                          onTap: () => Navigator.pop(context, item),
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  spacing: 3,
                                  children: [
                                    Text(
                                      p.label(item),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      p.detail(item),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.tokens.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (item == p.current)
                                Icon(
                                  Icons.check,
                                  color: context.tokens.accentPrimary,
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
      actions: [
        SerlinkTextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancelAction),
        ),
      ],
    );
  }
}

class _Setup extends ConsumerStatefulWidget {
  const _Setup({
    required this.watch,
    required this.onStep,
    required this.onCancel,
  });
  final WatchController watch;
  final VoidCallback onStep, onCancel;
  @override
  ConsumerState<_Setup> createState() => _SetupState();
}

class _SetupState extends ConsumerState<_Setup> {
  int _step = 0;
  WatchMode _modeValue = WatchMode.approvals;
  int _minutes = 60, _interval = 15;
  HostConfig? _host;
  KnownHostRecord? _pin;
  IdentityConfig? _identity;
  CommandSnippet? _check, _repair;
  bool _auto = false,
      _takeover = false,
      _interactive = false,
      _mirror = false,
      _ai = false,
      _triage = false,
      _share = false,
      _dedicated = false,
      _loading = true,
      _guard = false;
  final _account = TextEditingController();
  final _codex = TextEditingController();
  String? _error;
  List<HostConfig> _hosts = [];
  Map<IdentityId, IdentityConfig> _identities = {};
  List<KnownHostRecord> _pins = [];
  List<CommandSnippet> _scripts = [];
  WatchPlan? _plan;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _account.dispose();
    _codex.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final (hosts, pins, keys, scripts, guard) = await (
        ref.read(hostRepositoryProvider).list(),
        ref.read(knownHostRepositoryProvider).list(),
        ref.read(identityRepositoryProvider).list(),
        ref.read(snippetRepositoryProvider).list(),
        ref.read(commandDecisionGuardProvider).readSettings(),
      ).wait;
      if (!mounted || !widget.watch.canConfigure) return;
      final verified = {for (final pin in pins) pin.hostId: pin};
      _pins = pins;
      _hosts = hosts.where((h) {
        final pin = verified[h.id];
        return pin != null &&
            h.trustState != HostTrustState.changed &&
            pin.hostname == h.hostname &&
            pin.port == h.port &&
            !widget.watch.engine!.paused.containsKey(h.id);
      }).toList()..sort((a, b) => _name(a).compareTo(_name(b)));
      _identities = {for (final key in keys) key.id: key};
      _scripts = scripts;
      _guard = guard.enabled;
    } on Object {
      _error = 'unavailable';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _name(HostConfig host) =>
      host.displayName.isEmpty ? host.hostname : host.displayName;

  void _chooseHost(HostConfig? host) {
    if (host?.id == _host?.id) return;
    setState(() {
      _host = host;
      _pin = _pins.where((p) => p.hostId == host?.id).firstOrNull;
      _plan = null;
      _identity = null;
      _account.clear();
      _check = _repair = null;
      _auto = _dedicated = _mirror = _takeover = _interactive = false;
      _ai = _triage = _share = false;
      _error = null;
    });
  }

  WatchPlan _build() {
    if (_host == null || _pin == null) throw const WatchException('trust');
    final execute = _modeValue != WatchMode.approvals;
    final key = execute && _dedicated;
    if (key && _identity == null) throw const WatchException('identity');
    final plan = WatchPlan(
      host: _host!,
      identities: _identities,
      pin: _pin!,
      mode: _modeValue,
      minutes: _minutes,
      interval: _interval,
      identity: key ? _identity : null,
      account: key ? _account.text.trim() : null,
      check: execute ? _check : null,
      repair: execute ? _repair : null,
      automaticRepair: execute && _auto,
      takeover: execute && _takeover,
      interactive:
          execute &&
          _takeover &&
          _interactive &&
          widget.watch.link.realtime &&
          !_guard,
      mirror: execute && _mirror,
      codex: execute && _ai ? _codex.text.trim() : null,
      triage: execute && _ai && _triage,
      shareOutput: execute && _ai && _share,
    );
    plan.validate(ref.read(commandRiskPolicyProvider));
    return plan;
  }

  void _move(int step) {
    try {
      if (step == 2) _plan = _build();
      setState(() {
        _step = step;
        _error = null;
      });
      widget.onStep();
    } on Object catch (error) {
      setState(() => _error = _errorCode(error));
      _toast(context, _message(context.l10n, _error));
    }
  }

  void _start() {
    final w = widget.watch;
    if (!w.canConfigure || _plan == null) return;
    if (!_plan!.approvalsOnly && _plan!.interactive && !w.link.realtime) return;
    final show = context;
    unawaited(
      w.engine!.arm(_plan!).catchError((Object error) {
        if (show.mounted) _toast(show, _message(show.l10n, _errorCode(error)));
      }),
    );
    widget.onStep();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final approvals = _modeValue == WatchMode.approvals;
    final count = approvals ? 2 : 3;
    final index = _step == 2 ? count : _step + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                switch (_step) {
                  0 => l.watchSetup,
                  1 => l.watchSettings,
                  _ => l.watchReviewSetup,
                },
                style: TextStyle(
                  color: context.tokens.textPrimary,
                  fontSize: 21,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            _Hint('$index / $count'),
          ],
        ),
        if (_loading)
          const Center(child: SerlinkLoadingIndicator())
        else if (_step == 0) ...[
          _Panel(l.watchChoose, [
            if (_hosts.isEmpty)
              _Hint(l.watchNoHosts)
            else
              _Picker<HostConfig>(
                key: const ValueKey('watch-host'),
                title: l.navHosts,
                values: _hosts,
                current: _host,
                label: _name,
                detail: (h) =>
                    '${WatchHost.login(h, _identities)}@${h.hostname}:${h.port}',
                choose: _chooseHost,
              ),
            _Heading(l.watchDuration),
            SerlinkSelect<int>(
              value: _minutes,
              items: [
                for (final m in WatchPlan.durations)
                  SerlinkSelectItem(value: m, label: _duration(l, m)),
              ],
              onChanged: (v) => setState(() => _minutes = v),
            ),
          ], icon: Icons.dns_outlined),
          _Panel(l.watchMode, [
            _Hint(l.watchSetupHint),
            for (final mode in WatchMode.values)
              _Choice(
                key: ValueKey('watch-mode-${mode.name}'),
                title: _mode(l, mode),
                description: _modeHint(l, mode),
                selected: _modeValue == mode,
                onTap: () => setState(() => _modeValue = mode),
              ),
          ], icon: Icons.schedule),
        ] else if (_step == 1)
          ..._options(context)
        else ...[
          _Permissions(
            plan: _plan!.describe(),
            user: _plan!.account ?? _plan!.host.username,
            identity: _plan!.identity?.displayName,
            path: _plan!.codex,
            minutes: _plan!.minutes,
          ),
          _Notice(
            approvals ? l.watchApprovalsHint : l.watchConsentHint,
            icon: Icons.verified_user_outlined,
          ),
        ],
        if (_error != null) _Notice(_message(l, _error), warning: true),
        _Actions([
          if (_step != 0)
            SerlinkOutlinedButton(
              key: const ValueKey('watch-back'),
              onPressed: () => _move(approvals ? 0 : _step - 1),
              child: Text(l.watchBack),
            ),
          if (_step == 2)
            SerlinkFilledButton(
              key: const ValueKey('watch-start'),
              onPressed: _start,
              child: Text(l.watchStart),
            )
          else
            SerlinkFilledButton(
              key: const ValueKey('watch-next'),
              onPressed: _host == null
                  ? null
                  : () => _move(_step == 0 && !approvals ? 1 : 2),
              child: Text(
                _step == 0 && !approvals ? l.watchNext : l.watchReviewSetup,
              ),
            ),
          SerlinkTextButton(
            onPressed: widget.onCancel,
            child: Text(l.cancelAction),
          ),
        ]),
      ],
    );
  }

  List<Widget> _options(BuildContext context) {
    final l = context.l10n;
    final host = _host!;
    final policy = ref.read(commandRiskPolicyProvider);
    final checks = _scripts
        .where(
          (s) =>
              !s.confirmBeforeRun &&
              WatchPlan.automaticAllowed(policy, s.command),
        )
        .toList();
    final repairs = _scripts
        .where(
          (s) => s.id != _check?.id && WatchPlan.reviewable(policy, s.command),
        )
        .toList();
    final canAuto =
        _repair != null &&
        !_repair!.confirmBeforeRun &&
        WatchPlan.automaticAllowed(policy, _repair!.command);
    final current = host.identityIds
        .map((id) => _identities[id])
        .nonNulls
        .toList();
    final keys = _identities.values
        .where((k) => WatchHost.separate(k, current))
        .toList();
    return [
      _Panel(_name(host), [
        _Hint(
          '${WatchHost.login(host, _identities)}@${host.hostname}:${host.port}',
        ),
        _Choice(
          title: l.watchKeep,
          description: l.watchKeepHint,
          selected: !_dedicated,
          onTap: () => setState(() => _dedicated = false),
        ),
        if (host.jumpHostIds.isEmpty && keys.isEmpty)
          _Hint(l.watchNeedIdentity),
        if (host.jumpHostIds.isEmpty && keys.isNotEmpty)
          _Choice(
            title: l.watchDedicated,
            description: l.watchDedicatedHint,
            selected: _dedicated,
            onTap: () => setState(() => _dedicated = true),
          ),
        if (_dedicated) ...[
          _Picker<IdentityConfig>(
            title: l.watchKey,
            values: keys,
            current: _identity,
            label: (k) => k.displayName,
            detail: (k) => k.publicKeyFingerprint ?? k.id.value,
            choose: (v) => setState(() {
              _identity = v;
              _account.text = v?.usernameHint ?? '';
            }),
          ),
          _Heading(l.watchAccount),
          _Input(_account, l.watchAccount, limit: 63),
        ],
        _Notice(l.watchConsentHint, icon: Icons.lock_clock_outlined),
      ], icon: Icons.key),
      _Panel(l.watchCheck, [
        if (_modeValue == WatchMode.continuous) ...[
          _Heading(l.watchInterval),
          SerlinkSelect<int>(
            value: _interval,
            items: [
              for (final m in WatchPlan.intervals)
                SerlinkSelectItem(value: m, label: _duration(l, m)),
            ],
            onChanged: (v) => setState(() => _interval = v),
          ),
        ],
        _Hint(l.watchCheckHint),
        if (checks.isNotEmpty)
          _Picker<CommandSnippet>(
            title: l.watchCheck,
            values: checks,
            current: _check,
            empty: l.watchDefaultCheck,
            label: (s) => s.name,
            detail: (s) => watchPreview(s.command, 120),
            choose: (v) => setState(() {
              _check = v;
              _repair = null;
              _auto = false;
            }),
          ),
        _Code(_check?.command ?? WatchPlan.basicCheck),
        if (_check != null && repairs.isNotEmpty) ...[
          _Picker<CommandSnippet>(
            title: l.watchRepair,
            values: repairs,
            current: _repair,
            empty: l.watchNone,
            label: (s) => s.name,
            detail: (s) => watchPreview(s.command, 120),
            choose: (v) => setState(() {
              _repair = v;
              _auto = false;
            }),
          ),
          if (_repair != null) ...[
            _Code(_repair!.command),
            _Hint(l.watchRepairHint),
            if (canAuto)
              _Toggle(
                l.watchAutoRepair,
                _auto,
                (value) => setState(() => _auto = value),
              ),
            if (_auto) _Notice(l.watchAutoRisk, warning: true),
          ],
        ],
      ], icon: Icons.monitor_heart_outlined),
      _Panel(l.watchTitle, [
        _Toggle(
          l.watchPlanner,
          _ai,
          (v) => setState(() {
            _ai = v;
            if (!v) _share = _triage = false;
            if (v && _codex.text.isEmpty) {
              _codex.text = CodexWatchPlanner.discover() ?? '';
            }
          }),
          key: const ValueKey('watch-planner-toggle'),
          hint: _ai ? l.watchPlannerHint : null,
        ),
        if (_ai) ...[
          _Heading(l.watchPlannerPath),
          _Input(_codex, '/Applications/Codex.app/Contents/Resources/codex'),
          _Toggle(l.watchTriage, _triage, (v) => setState(() => _triage = v)),
          _Toggle(l.watchShare, _share, (v) => setState(() => _share = v)),
          if (_share) _Notice(l.watchShareRisk, warning: true),
        ],
        _Toggle(
          l.watchMirror,
          _mirror,
          (v) => setState(() => _mirror = v),
          hint: _mirror ? l.watchMirrorHint : null,
        ),
        _Toggle(
          l.watchManualPermission,
          _takeover,
          (v) => setState(() {
            _takeover = v;
            if (!v) _interactive = false;
          }),
          key: const ValueKey('watch-manual-toggle'),
          hint: _takeover ? l.watchManualHint : null,
        ),
        if (_takeover && widget.watch.link.realtime)
          _Toggle(
            l.watchPty,
            _interactive,
            _guard ? null : (v) => setState(() => _interactive = v),
            hint: l.watchPtyHint,
          ),
      ], icon: Icons.admin_panel_settings_outlined),
    ];
  }
}
