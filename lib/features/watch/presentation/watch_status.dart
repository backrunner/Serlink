part of 'watch_screen.dart';

class _WatchSections extends StatelessWidget {
  const _WatchSections({required this.watch});
  final WatchController watch;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SerlinkSegmentedControl<bool>(
      key: const ValueKey('watch-sections'),
      value: watch.approvals,
      onChanged: watch.showApprovals,
      segments: [
        SerlinkSegment(
          value: false,
          label: l.watchOverview,
          icon: Icons.monitor_heart_outlined,
        ),
        SerlinkSegment(
          value: true,
          label: l.watchInboxTab,
          icon: Icons.notifications_none_rounded,
        ),
      ],
    );
  }
}

class _ConnectionStrip extends StatelessWidget {
  const _ConnectionStrip({required this.watch});
  final WatchController watch;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final link = watch.link;
    final ok = watch.phone ? link.currentStatus : link.online;
    final color = ok
        ? context.tokens.statusSuccess
        : context.tokens.textSecondary;
    return Row(
      children: [
        Icon(
          ok ? Icons.verified_user_outlined : Icons.sync,
          color: color,
          size: 20,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(
                ok
                    ? l.watchOnline
                    : watch.phone
                    ? l.watchOffline
                    : l.watchPhoneAway,
              ),
              if (link.lastSeen case final seen?)
                _Hint(
                  l.watchLastSeen(_time(context, seen.millisecondsSinceEpoch)),
                ),
            ],
          ),
        ),
        SerlinkIconButton(
          key: const ValueKey('watch-refresh'),
          tooltip: l.watchRefresh,
          onPressed: watch.phone
              ? (link.waiting ? null : link.checkStatus)
              : () => link.tick(push: true, probe: true),
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }
}

class _Permissions extends StatelessWidget {
  const _Permissions({
    required this.plan,
    this.user,
    this.identity,
    this.path,
    this.minutes,
  });
  final WatchJson plan;
  final String? user, identity, path;
  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final mode = WatchMode.values.byName(plan['mode'] as String);
    return _Panel(l.watchDetails, [
      _Heading(plan['name'] as String),
      _Hint(
        user == null || user!.isEmpty
            ? plan['endpoint'] as String
            : '$user@${plan['endpoint']}',
      ),
      if (user == 'root') _Notice(l.watchRootAccess, warning: true),
      _Code(plan['pin'] as String),
      _Heading(_mode(l, mode)),
      if (minutes != null) _Hint(_duration(l, minutes!)),
      if (mode != WatchMode.approvals) ...[
        _Hint(
          plan['dedicated'] == true ? l.watchDedicatedHint : l.watchKeepHint,
        ),
        if (identity != null) Text(identity!),
        if (mode == WatchMode.continuous)
          _Hint(
            l.joinMetadata([
              l.watchInterval,
              _duration(l, plan['interval'] as int),
            ]),
          ),
        _Heading(l.watchCheck),
        _Code(plan['check'] as String),
        if (plan['repair'] case final String repair) ...[
          _Heading(l.watchRepair),
          _Code(repair),
          if (plan['autoRepair'] == true)
            _Notice(l.watchAutoRisk, warning: true)
          else
            _Hint(l.watchRepairHint),
        ],
        if (plan['codex'] == true) ...[
          _Heading(l.watchPlanner),
          if (path != null) _Code(path!),
          _Hint(l.watchPlannerHint),
          if (plan['triage'] == true) _Hint(l.watchTriage),
          if (plan['shareOutput'] == true)
            _Notice(l.watchShareRisk, warning: true),
        ],
        if (plan['takeover'] == true) ...[
          _Hint(l.watchManualHint),
          if (mode == WatchMode.onDemand) _Hint(l.watchTakeoverLimit),
        ],
        if (plan['interactive'] == true) _Notice(l.watchPtyHint, warning: true),
      ],
      if (plan['mirror'] == true) _Hint(l.watchMirrorHint),
    ], icon: Icons.shield_outlined);
  }
}

class _Status extends StatefulWidget {
  const _Status({
    required this.watch,
    required this.data,
    required this.run,
    required this.stop,
    required this.configure,
  });
  final WatchController watch;
  final WatchJson data;
  final _Run run;
  final Future<void> Function() stop;
  final VoidCallback? configure;
  @override
  State<_Status> createState() => _StatusState();
}

class _StatusState extends State<_Status> {
  final _task = TextEditingController();
  final _manual = TextEditingController();
  bool _details = false;
  bool _log = false;
  bool _expandedOutput = false;
  WatchController get w => widget.watch;
  WatchJson get status => widget.data;
  WatchJson get plan => watchJson(status['plan']);
  bool get ready => !w.phone || w.link.currentStatus && !w.link.waiting;
  bool get busy => status['busy'] == true || status['review'] != null;

  @override
  void didUpdateWidget(_Status oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data['output'] != status['output']) _expandedOutput = false;
    if (oldWidget.data['end'] != status['end'] ||
        oldWidget.data['phase'] != status['phase']) {
      _manual.clear();
      _task.clear();
      _details = false;
    }
  }

  @override
  void dispose() {
    _manual.dispose();
    _task.dispose();
    super.dispose();
  }

  Future<void> _request(
    WatchAction action,
    String label, [
    WatchJson args = const {},
  ]) async {
    final l = context.l10n;
    final review = status['review'] as WatchJson?;
    final target = review?['source'] == 'mcp' && review?['user'] != null
        ? "${review!['user']}@${plan['endpoint']}"
        : _target;
    if (w.phone) {
      await w.request(action, args, l.watchAuthenticate(label, target));
    } else if (w.unlocked &&
        action != WatchAction.assign &&
        action != WatchAction.manual) {
      w.engine!.handle(action, args);
    }
  }

  Future<void> _takeover() async {
    final l = context.l10n;
    final end = status['end'];
    if (await _confirm(
          context,
          l.watchTakeover,
          [
            l.watchTakeoverHint,
            if (plan['takeover'] != true)
              l.watchNoCommand
            else if (plan['mode'] == WatchMode.onDemand.name)
              status['until'] == null
                  ? l.watchShortControl
                  : l.watchUntil(_time(context, status['until'] as int)),
          ].join('\n\n'),
          danger: true,
        ) &&
        mounted &&
        end == status['end']) {
      await _request(WatchAction.takeover, l.watchTakeover);
    }
  }

  Future<void> _manualCommand() async {
    final l = context.l10n;
    final command = _manual.text;
    final end = status['end'];
    if (command.trim().isEmpty || watchUnsafeText(command, multiline: true)) {
      throw const WatchException('blocked');
    }
    if (await _confirm(
          context,
          l.watchRun,
          l.watchReviewHint,
          detail: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [_Heading(_target), _Code(command)],
          ),
        ) &&
        mounted &&
        end == status['end']) {
      await _request(WatchAction.manual, l.watchRun, {'command': command});
      if (mounted) _manual.clear();
    }
  }

  Future<void> _terminal() async {
    final l = context.l10n;
    final end = status['end'];
    if (!await _confirm(
          context,
          l.watchPty,
          l.watchPtyHint,
          detail: _Heading(_target),
        ) ||
        !mounted ||
        end != status['end']) {
      return;
    }
    final id = watchId();
    final tunnel = w.link.openTunnel(id);
    try {
      await _request(WatchAction.terminal, l.watchPty, {'id': id});
      if (!mounted || !tunnel.live || !w.link.paired) return;
      await Navigator.of(context).push<void>(
        CupertinoPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => _TerminalView(
            tunnel: tunnel,
            watch: w,
            title: _target,
            stop: widget.stop,
          ),
        ),
      );
    } finally {
      tunnel.close();
    }
  }

  String get _target => status['user'] == null
      ? plan['endpoint'] as String
      : '${status['user']}@${plan['endpoint']}';

  Widget _activation(AppLocalizations l, bool canAct) {
    final end = status['end'] as int;
    final remaining = end - DateTime.now().millisecondsSinceEpoch;
    final options = <int, String>{};
    for (final minutes in [15, 30]) {
      if (remaining <= Duration(minutes: minutes).inMilliseconds) {
        options[minutes] = l.watchActivateUntil(_time(context, end));
        break;
      }
      options[minutes] = l.watchActivate(_duration(l, minutes));
    }
    return _Actions([
      for (final entry in options.entries)
        SerlinkOutlinedButton(
          key: ValueKey('watch-activate-${entry.key}'),
          onPressed: canAct && remaining > 0
              ? () => widget.run(
                  () => _request(WatchAction.activate, entry.value, {
                    'minutes': entry.key,
                  }),
                )
              : null,
          child: Text(entry.value),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final phase = status['phase'];
    final review = status['review'] as WatchJson?;
    final activity = status['activity'];
    final now = DateTime.now().millisecondsSinceEpoch;
    final deadline = (status['until'] ?? status['end']) as int?;
    final canAct = ready && !busy && (deadline == null || now < deadline);
    final manual = phase == 'manual' || status['pausedByUser'] == true;
    final error = status['error'] as String?;
    final log = status['log'] as List? ?? const [];
    if (w.approvals) {
      final history = log
          .map((row) => WatchReceipt.parse(watchJson(row)))
          .where((row) => row.isApproval)
          .take(WatchLedger.approvalLimit);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (!w.link.currentStatus)
            _Notice(
              l.watchInboxWaiting,
              key: const ValueKey('watch-inbox-waiting'),
              icon: Icons.sync,
            )
          else if (review != null)
            _review(context, review)
          else if (!w.link.waiting)
            _Notice(
              l.watchInboxEmpty,
              key: const ValueKey('watch-inbox-empty'),
              icon: Icons.check_circle_outline,
            ),
          if (history.isNotEmpty ||
              error == 'ledger' ||
              w.link.currentStatus && status['log'] is List)
            _Panel(
              l.watchReviewHistory,
              [
                if (error == 'ledger')
                  _Notice(l.watchLedgerError, warning: true),
                if (history.isEmpty && error != 'ledger')
                  _Hint(l.watchNoReviews),
                for (final row in history) _receipt(context, row),
                if (history.isNotEmpty) _Hint(l.watchHistoryHint),
              ],
              key: const ValueKey('watch-review-history'),
              icon: Icons.history,
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (error != null) _Notice(_message(l, error), warning: true),
        if (w.phone && status['pauseSaveFailed'] == true)
          _Notice(l.watchPauseSaveError, warning: true),
        if (phase == 'idle')
          _Panel(w.phone ? l.watchIdle : l.watchReady, [
            _Hint(w.phone ? l.watchIdleHint : l.watchMacIdleHint),
            if (!w.phone)
              _Actions([
                SerlinkFilledButton.icon(
                  key: const ValueKey('watch-setup'),
                  onPressed: widget.configure,
                  icon: const Icon(Icons.add),
                  label: Text(l.watchSetup),
                ),
              ]),
          ], icon: Icons.shield_outlined)
        else ...[
          if (review != null) _review(context, review),
          _Panel(plan['name'] as String, [
            _Hint(_target),
            _Actions.inline([
              StatusPill(
                label: _phase(l, phase),
                color: phase == 'halted'
                    ? context.tokens.statusDanger
                    : context.tokens.accentPrimary,
              ),
              _Hint(l.watchEnds(_time(context, status['end'] as int))),
            ]),
            if (status['until'] case final int until)
              _Hint(l.watchUntil(_time(context, until))),
            if (status['next'] case final int next)
              _Hint(l.watchUpcoming(_time(context, next))),
            if ((status['checks'] as int? ?? 0) > 0)
              _Hint(
                l.watchCounts(status['passed'] as int, status['checks'] as int),
              ),
            if (activity != null && review == null)
              _Notice(switch (activity) {
                'thinking' => l.watchThinking,
                'repair' => l.watchRepair,
                'verify' => l.watchVerify,
                'proposal' => l.watchProposal,
                'manual' => l.watchRun,
                'terminal' => l.watchPty,
                _ => l.watchCheck,
              }, icon: Icons.schedule),
            if (w.phone && phase == 'standby') _activation(l, canAct),
            if (w.phone && phase == 'active')
              _Actions([
                SerlinkFilledButton.icon(
                  key: const ValueKey('watch-inspect'),
                  onPressed: canAct
                      ? () => widget.run(
                          () => _request(WatchAction.inspect, l.watchInspect),
                        )
                      : null,
                  icon: const Icon(Icons.monitor_heart_outlined),
                  label: Text(l.watchInspect),
                ),
              ]),
            if (manual) _Hint(l.watchPauseHint),
            _Actions([
              if (!manual && phase != 'arming')
                SerlinkOutlinedButton(
                  key: const ValueKey('watch-takeover'),
                  onPressed: !w.phone || w.link.online
                      ? () => widget.run(_takeover)
                      : null,
                  child: Text(l.watchTakeover),
                ),
              SerlinkTextButton(
                onPressed: !w.phone || w.link.online
                    ? () => widget.run(widget.stop)
                    : null,
                child: Text(
                  l.watchStop,
                  style: TextStyle(color: context.tokens.statusDanger),
                ),
              ),
            ]),
          ], icon: Icons.dns_outlined),
          if (w.phone && phase == 'manual' && plan['takeover'] == true)
            _Panel(l.watchCommand, [
              _Hint(l.watchManualHint),
              _Input(
                _manual,
                'pwd',
                multiline: true,
                limit: 4096,
                enabled: canAct,
                changed: (_) => setState(() {}),
                key: const ValueKey('watch-manual-input'),
              ),
              _Actions([
                SerlinkFilledButton(
                  onPressed: canAct && _manual.text.trim().isNotEmpty
                      ? () => widget.run(_manualCommand)
                      : null,
                  child: Text(l.watchRun),
                ),
                if (plan['interactive'] == true && w.link.realtime)
                  SerlinkOutlinedButton(
                    onPressed: canAct ? () => widget.run(_terminal) : null,
                    child: Text(l.watchPty),
                  ),
              ]),
            ], icon: Icons.terminal),
          if (review == null &&
              (status['task'] != null || status['summary'] != null))
            _Panel(l.watchProposal, [
              if (status['task'] case final String task) _Hint(task),
              if (status['summary'] case final String summary) Text(summary),
            ], icon: Icons.auto_awesome_outlined),
          if (status['exit'] case final int exit)
            _Panel(l.watchResult, [
              _Heading(l.watchExitCode(exit)),
              if (status['truncated'] == true) _Hint(l.watchTruncated),
              if (status['output'] case final String output
                  when output.isNotEmpty)
                ..._output(l, output),
            ], icon: Icons.terminal),
          if (w.phone &&
              plan['codex'] == true &&
              phase == 'active' &&
              review == null)
            _Panel(l.watchAssign, [
              _Hint(l.watchTaskHint),
              if (plan['shareOutput'] == true)
                _Notice(l.watchShareRisk, warning: true),
              _Input(
                _task,
                l.watchObjective,
                multiline: true,
                limit: 1000,
                enabled: canAct,
                changed: (_) => setState(() {}),
                key: const ValueKey('watch-task-input'),
              ),
              _Actions([
                SerlinkFilledButton.icon(
                  key: const ValueKey('watch-assign'),
                  onPressed: canAct && _task.text.trim().isNotEmpty
                      ? () => widget.run(() async {
                          await _request(WatchAction.assign, l.watchAssign, {
                            'task': _task.text,
                          });
                          if (mounted) _task.clear();
                        })
                      : null,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(l.watchAssign),
                ),
              ]),
            ], icon: Icons.auto_awesome_outlined),
          if (w.phone && plan['codex'] != true && !manual && phase != 'arming')
            _Hint(l.watchTasksOff),
          _Actions([
            SerlinkOutlinedButton.icon(
              onPressed: () => setState(() => _details = !_details),
              icon: Icon(_details ? Icons.expand_less : Icons.expand_more),
              label: Text(l.watchDetails),
            ),
          ]),
          if (_details)
            _Permissions(plan: plan, user: status['user'] as String?),
        ],
        if (log.isNotEmpty)
          _Panel(l.watchLog, [
            for (final row in log.take(_log ? 24 : 4))
              _receipt(context, WatchReceipt.parse(watchJson(row))),
            if (log.length > 4)
              SerlinkTextButton(
                onPressed: () => setState(() => _log = !_log),
                child: Icon(
                  _log ? Icons.expand_less : Icons.expand_more,
                  semanticLabel: l.watchLog,
                ),
              ),
          ], icon: Icons.history),
      ],
    );
  }

  List<Widget> _output(AppLocalizations l, String text) {
    final lines = text.split('\n');
    final long = text.length > 240 || lines.length > 5;
    final excerpt = _expandedOutput || !long
        ? text
        : watchPreview(lines.take(5).join('\n'), 240);
    return [
      _Code(excerpt),
      if (long)
        _Actions([
          SerlinkTextButton(
            key: const ValueKey('watch-expand-output'),
            onPressed: () => setState(() => _expandedOutput = !_expandedOutput),
            child: Text(
              _expandedOutput ? l.watchLessOutput : l.watchShowOutput,
            ),
          ),
        ]),
    ];
  }

  Widget _review(BuildContext context, WatchJson data) {
    final l = context.l10n;
    final mcp = data['source'] == 'mcp';
    final until = data['deadline'] as int;
    if (DateTime.now().millisecondsSinceEpoch >= until) {
      return _Notice(
        l.watchReviewExpired,
        key: const ValueKey('watch-expired-review'),
        icon: Icons.timer_off_outlined,
        warning: true,
      );
    }
    final enabled = ready && (w.phone ? w.link.currentStatus : !mcp);
    Future<void> decide(bool allow) => _request(
      allow ? WatchAction.allow : WatchAction.deny,
      allow ? l.watchApprove : l.denyAction,
      {'id': data['id'], 'digest': data['digest']},
    );
    return _Panel(
      l.watchReview,
      [
        _Actions.inline([
          StatusPill(
            label: switch (data['source']) {
              'codex' => 'Codex',
              'repair' => l.watchRepair,
              _ => 'MCP',
            },
            color: context.tokens.statusWarning,
          ),
          _Hint(l.watchExpires(_remaining(until))),
        ]),
        _Heading(
          mcp && data['user'] != null
              ? "${data['user']}@${plan['endpoint']}"
              : mcp
              ? plan['endpoint'] as String
              : _target,
        ),
        if ((mcp ? data['user'] : status['user']) == 'root')
          _Notice(l.watchRootAccess, warning: true),
        if (data['client'] case final String client) _Hint(client),
        if (data['source'] == 'codex' && status['task'] != null) ...[
          _Heading(l.watchTask),
          _Hint(status['task'] as String),
        ],
        if (data['reason'] case final String reason) ...[
          _Heading(l.watchAdvice),
          _Hint(reason),
        ],
        _Hint(data['isolated'] == true ? l.watchIsolated : l.watchExisting),
        if (mcp && data['isolated'] != true)
          _Hint(l.watchClientShell, warning: true),
        if (data['cwd'] case final String cwd) _Code(cwd),
        if (data['rule'] case final String rule
            when rule != 'standard_approval')
          _Hint(l.securityAgentCommandRuleLabel(rule), warning: true),
        _Code(
          data['command'] as String,
          key: const ValueKey('watch-exact-command'),
        ),
        _Hint(l.watchReviewHint),
        _Actions([
          SerlinkOutlinedButton(
            key: const ValueKey('watch-deny'),
            onPressed: enabled ? () => widget.run(() => decide(false)) : null,
            child: Text(l.denyAction),
          ),
          SerlinkFilledButton(
            key: const ValueKey('watch-allow'),
            onPressed: enabled ? () => widget.run(() => decide(true)) : null,
            child: Text(l.watchApprove),
          ),
        ]),
      ],
      key: ValueKey(data['id']),
      icon: Icons.shield_outlined,
      tone: context.tokens.statusWarning,
    );
  }
}

Widget _receipt(BuildContext context, WatchReceipt row) {
  final l = context.l10n;
  final label = switch (row.run) {
    WatchRun.shift => l.watchTitle,
    WatchRun.check => l.watchCheck,
    WatchRun.repair => l.watchRepair,
    WatchRun.verify => l.watchVerify,
    WatchRun.proposal => l.watchProposal,
    WatchRun.manual => l.watchCommand,
    WatchRun.mcp => 'MCP',
    WatchRun.terminal => l.watchPty,
  };
  final outcome = switch (row.outcome) {
    WatchOutcome.pending => l.watchPending,
    WatchOutcome.interrupted || WatchOutcome.unknown => l.watchUnknown,
    WatchOutcome.ok => l.watchSucceeded,
    WatchOutcome.failed => l.watchFailed,
    WatchOutcome.blocked => l.watchBlocked,
    WatchOutcome.declined =>
      row.isApproval ? l.watchReviewDenied : l.watchDeclined,
    WatchOutcome.approved => l.watchApproved,
    WatchOutcome.expired => l.watchExpired,
    WatchOutcome.stopped =>
      row.isApproval ? l.watchReviewClosed : l.watchStopped,
    WatchOutcome.takeover => l.watchManual,
    WatchOutcome.started => l.watchStarted,
    WatchOutcome.changed => l.watchChanged,
    WatchOutcome.unavailable => l.watchUnavailable,
    WatchOutcome.activated => l.watchActive,
    WatchOutcome.recovered => l.watchRecovered,
  };
  final problem = const {
    WatchOutcome.unknown,
    WatchOutcome.blocked,
    WatchOutcome.failed,
    WatchOutcome.unavailable,
    WatchOutcome.interrupted,
    WatchOutcome.expired,
  }.contains(row.outcome);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 3,
    children: [
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        children: [Text(label), _Hint(_time(context, row.at))],
      ),
      _Hint(
        l.joinMetadata([
          outcome,
          if (row.exit case final exit?) l.watchExitCode(exit),
        ]),
        warning: problem,
      ),
    ],
  );
}
