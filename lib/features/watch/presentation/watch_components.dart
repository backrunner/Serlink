part of 'watch_screen.dart';

String _message(AppLocalizations l, String? code) => switch (code) {
  'biometry' => l.watchBiometryError,
  'camera' => l.watchCameraError,
  'cloud' => l.watchCloudError,
  'relay' || 'frame' => l.watchRelayError,
  'relayConnect' => l.watchRelayConnectError,
  'officialRelay' => l.watchOfficialError,
  'relayBusy' => l.watchOfficialBusy,
  'officialOnly' => l.watchOfficialOnly,
  'pair' || 'invitation' => l.watchPairError,
  'planner' => l.watchPlannerError,
  'trust' => l.watchTrustError,
  'identity' => l.watchIdentityError,
  'check' => l.watchScriptError,
  'repair' => l.watchRepairError,
  'connection' => l.watchConnectionError,
  'scope' || 'rejected' => l.watchScopeError,
  'stale' => l.watchStale,
  'changed' => l.watchChanged,
  'unknown' => l.watchUnknown,
  'unhealthy' => l.watchUnhealthy,
  'busy' => l.watchBusy,
  'ledger' => l.watchLedgerError,
  'pauses' => l.watchPauseSaveError,
  'alerts' => l.watchNotificationError,
  'declined' => l.watchReviewDenied,
  'expired' => l.watchReviewExpired,
  'blocked' => l.watchBlocked,
  'offline' => l.watchTransportError,
  _ => l.watchUnavailable,
};

String _errorCode(Object error) => switch (error) {
  WatchException(:final code) || PlatformException(:final code) => code,
  _ => 'unavailable',
};

String _mode(AppLocalizations l, WatchMode mode) => switch (mode) {
  WatchMode.approvals => l.watchApprovals,
  WatchMode.onDemand => l.watchOnDemand,
  WatchMode.continuous => l.watchContinuous,
};

String _modeHint(AppLocalizations l, WatchMode mode) => switch (mode) {
  WatchMode.approvals => l.watchApprovalsHint,
  WatchMode.onDemand => l.watchOnDemandHint,
  WatchMode.continuous => l.watchContinuousHint,
};

String _duration(AppLocalizations l, int minutes) => minutes >= 60
    ? l.watchHours(minutes ~/ 60)
    : l.settingsMcpApprovalTimeoutMinutes(minutes);

String _remaining(int until) {
  final seconds = ((until - DateTime.now().millisecondsSinceEpoch) / 1000)
      .ceil()
      .clamp(0, 86400);
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

String _time(BuildContext context, int milliseconds) {
  final value = DateTime.fromMillisecondsSinceEpoch(milliseconds);
  final local = MaterialLocalizations.of(context);
  final time = local.formatTimeOfDay(
    TimeOfDay.fromDateTime(value),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
  return DateUtils.isSameDay(value, DateTime.now())
      ? time
      : '${local.formatShortDate(value)} $time';
}

String _phase(AppLocalizations l, Object? phase) => switch (phase) {
  'arming' => l.watchStarting,
  'standby' => l.watchStandby,
  'active' => l.watchActive,
  'manual' => l.watchManual,
  'halted' => l.watchHalted,
  'approvals' => l.watchApprovals,
  _ => l.watchIdle,
};

void _toast(BuildContext context, String message) =>
    showSerlinkToast(context, message, closeLabel: context.l10n.closeAction);

class _Panel extends StatelessWidget {
  const _Panel(this.title, this.children, {this.icon, this.tone, super.key});
  final String title;
  final IconData? icon;
  final Color? tone;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return SurfacePanel(
      padding: EdgeInsets.all(context.usesTouchControls ? 16 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 21, color: tone ?? t.accentPrimary),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: t.textPrimary,
                    fontSize: context.usesTouchControls ? 18 : 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontSize: context.usesTouchControls ? 16 : 14,
      color: context.tokens.textPrimary,
      fontWeight: FontWeight.w600,
    ),
  );
}

class _Hint extends StatelessWidget {
  const _Hint(this.text, {this.warning = false});
  final String text;
  final bool warning;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: warning
          ? context.tokens.statusDanger
          : context.tokens.textSecondary,
      fontSize: context.usesTouchControls ? 15 : 13,
      height: 1.42,
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.warning = false, this.icon, super.key});
  final String text;
  final bool warning;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final color = warning
        ? context.tokens.statusDanger
        : context.tokens.accentPrimary;
    return Semantics(
      liveRegion: warning,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: SerlinkRadii.control,
          color: color.withValues(alpha: 0.08),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon ??
                    (warning
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline),
                color: color,
                size: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    height: 1.4,
                    color: context.tokens.textPrimary,
                    fontSize: context.usesTouchControls ? 15 : 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Code extends StatelessWidget {
  const _Code(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.tokens.surfaceSunken,
      border: Border.all(color: context.tokens.borderSubtle),
      borderRadius: SerlinkRadii.control,
    ),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: SelectableText(
        text,
        textDirection: TextDirection.ltr,
        style: TextStyle(
          fontFamily: 'JetBrainsMono Nerd Font Mono',
          fontFamilyFallback: const ['Menlo', 'Consolas', 'monospace'],
          fontSize: context.usesTouchControls ? 15 : 13,
          color: context.tokens.textPrimary,
          height: 1.5,
        ),
      ),
    ),
  );
}

class _Actions extends StatelessWidget {
  const _Actions(this.children) : alignment = WrapAlignment.end;
  const _Actions.inline(this.children) : alignment = WrapAlignment.start;

  final List<Widget> children;
  final WrapAlignment alignment;
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: alignment,
    spacing: 10,
    runSpacing: 10,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  );
}

class _Toggle extends StatelessWidget {
  const _Toggle(this.label, this.value, this.onChanged, {this.hint, super.key});
  final String label;
  final String? hint;
  final bool value;
  final ValueChanged<bool>? onChanged;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 4,
    children: [
      Row(
        children: [
          Expanded(child: _Heading(label)),
          const SizedBox(width: 12),
          SerlinkSwitch(
            semanticsLabel: label,
            value: value,
            scale: 0.8,
            onChanged: onChanged,
          ),
        ],
      ),
      if (hint != null) _Hint(hint!),
    ],
  );
}

class _Input extends StatelessWidget {
  const _Input(
    this.controller,
    this.hint, {
    this.secret = false,
    this.autofocus = false,
    this.multiline = false,
    this.changed,
    this.enabled = true,
    this.limit = 512,
    super.key,
  });
  final TextEditingController controller;
  final String hint;
  final bool secret, autofocus, multiline, enabled;
  final ValueChanged<String>? changed;
  final int limit;
  @override
  Widget build(BuildContext context) {
    final format = [LengthLimitingTextInputFormatter(limit)];
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return CupertinoTextField(
        controller: controller,
        placeholder: hint,
        autofocus: autofocus,
        padding: const EdgeInsets.all(12),
        obscureText: secret,
        enabled: enabled,
        autocorrect: false,
        enableSuggestions: false,
        smartDashesType: SmartDashesType.disabled,
        smartQuotesType: SmartQuotesType.disabled,
        keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
        inputFormatters: format,
        minLines: multiline ? 3 : 1,
        maxLines: multiline ? 7 : 1,
        style: TextStyle(color: context.tokens.textPrimary, fontSize: 16),
        decoration: BoxDecoration(
          color: context.tokens.surfaceSunken,
          borderRadius: SerlinkRadii.control,
          border: Border.all(color: context.tokens.borderSubtle),
        ),
        onChanged: changed,
      );
    }
    return SerlinkTextField(
      controller: controller,
      autofocus: autofocus,
      obscureText: secret,
      enabled: enabled,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: format,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? 7 : 1,
      decoration: InputDecoration(hintText: hint),
      onChanged: changed,
    );
  }
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String message, {
  bool danger = false,
  Widget? detail,
}) async {
  final l = context.l10n;
  return await showSerlinkDialog<bool>(
        context: context,
        useSafeArea: true,
        barrierDismissible: false,
        builder: (dialog) => SerlinkDialog(
          maxWidth: 460,
          title: Text(title),
          content: SerlinkScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [Text(message), ?detail],
            ),
          ),
          actions: [
            SerlinkTextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(l.cancelAction),
            ),
            if (danger)
              SerlinkFilledButton.danger(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(l.confirmAction),
              )
            else
              SerlinkFilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(l.confirmAction),
              ),
          ],
        ),
      ) ??
      false;
}
