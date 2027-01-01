part of '../workspace_screen.dart';

class _LocalForwardDraft {
  const _LocalForwardDraft({
    required this.localPort,
    required this.remoteHost,
    required this.remotePort,
  });

  final int localPort;
  final String remoteHost;
  final int remotePort;
}

class _RemoteForwardDraft {
  const _RemoteForwardDraft({
    required this.bindHost,
    required this.bindPort,
    required this.localHost,
    required this.localPort,
  });

  final String bindHost;
  final int bindPort;
  final String localHost;
  final int localPort;
}

class _DynamicForwardDraft {
  const _DynamicForwardDraft({required this.bindHost, required this.bindPort});

  final String bindHost;
  final int bindPort;
}

enum _ForwardDialogActionKind {
  startLocal,
  stopLocal,
  startRemote,
  stopRemote,
  startDynamic,
  stopDynamic,
}

class _ForwardDialogAction {
  const _ForwardDialogAction._({
    required this.kind,
    this.localDraft,
    this.remoteDraft,
    this.dynamicDraft,
  });

  const _ForwardDialogAction.startLocal(_LocalForwardDraft draft)
    : this._(kind: _ForwardDialogActionKind.startLocal, localDraft: draft);

  const _ForwardDialogAction.stopLocal()
    : this._(kind: _ForwardDialogActionKind.stopLocal);

  const _ForwardDialogAction.startRemote(_RemoteForwardDraft draft)
    : this._(kind: _ForwardDialogActionKind.startRemote, remoteDraft: draft);

  const _ForwardDialogAction.stopRemote()
    : this._(kind: _ForwardDialogActionKind.stopRemote);

  const _ForwardDialogAction.startDynamic(_DynamicForwardDraft draft)
    : this._(kind: _ForwardDialogActionKind.startDynamic, dynamicDraft: draft);

  const _ForwardDialogAction.stopDynamic()
    : this._(kind: _ForwardDialogActionKind.stopDynamic);

  final _ForwardDialogActionKind kind;
  final _LocalForwardDraft? localDraft;
  final _RemoteForwardDraft? remoteDraft;
  final _DynamicForwardDraft? dynamicDraft;
}

class _ForwardingDialog extends StatefulWidget {
  const _ForwardingDialog({
    required this.activeLocalForward,
    required this.activeRemoteForward,
    required this.activeDynamicForward,
  });

  final _LocalForwardDraft? activeLocalForward;
  final _RemoteForwardDraft? activeRemoteForward;
  final _DynamicForwardDraft? activeDynamicForward;

  @override
  State<_ForwardingDialog> createState() => _ForwardingDialogState();
}

class _ForwardingDialogState extends State<_ForwardingDialog> {
  final TextEditingController _localPortController = TextEditingController();
  final TextEditingController _remoteHostController = TextEditingController(
    text: '127.0.0.1',
  );
  final TextEditingController _remotePortController = TextEditingController();
  final TextEditingController _remoteBindHostController = TextEditingController(
    text: '127.0.0.1',
  );
  final TextEditingController _remoteBindPortController =
      TextEditingController();
  final TextEditingController _remoteLocalHostController =
      TextEditingController(text: '127.0.0.1');
  final TextEditingController _remoteLocalPortController =
      TextEditingController();
  final TextEditingController _dynamicBindHostController =
      TextEditingController(text: '127.0.0.1');
  final TextEditingController _dynamicBindPortController =
      TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _localErrorMessage;
  String? _remoteErrorMessage;
  String? _dynamicErrorMessage;

  @override
  void initState() {
    super.initState();
    final local = widget.activeLocalForward;
    if (local != null) {
      _localPortController.text = local.localPort.toString();
      _remoteHostController.text = local.remoteHost;
      _remotePortController.text = local.remotePort.toString();
    }
    final remote = widget.activeRemoteForward;
    if (remote != null) {
      _remoteBindHostController.text = remote.bindHost;
      _remoteBindPortController.text = remote.bindPort.toString();
      _remoteLocalHostController.text = remote.localHost;
      _remoteLocalPortController.text = remote.localPort.toString();
    }
    final dynamic = widget.activeDynamicForward;
    if (dynamic != null) {
      _dynamicBindHostController.text = dynamic.bindHost;
      _dynamicBindPortController.text = dynamic.bindPort.toString();
    }
  }

  @override
  void dispose() {
    _localPortController.dispose();
    _remoteHostController.dispose();
    _remotePortController.dispose();
    _remoteBindHostController.dispose();
    _remoteBindPortController.dispose();
    _remoteLocalHostController.dispose();
    _remoteLocalPortController.dispose();
    _dynamicBindHostController.dispose();
    _dynamicBindPortController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final local = widget.activeLocalForward;
    final remote = widget.activeRemoteForward;
    final dynamic = widget.activeDynamicForward;
    final sectionGap = context.usesTouchControls ? 10.0 : 16.0;
    final viewportHeight = math.min(
      560.0,
      math.max(320.0, MediaQuery.sizeOf(context).height - 180.0),
    );
    final dialogWidth = _adaptiveDialogWidth(context, _dialogWidthMedium);
    final contentWidth = math.max(280.0, dialogWidth - 48.0);
    return SerlinkDialog(
      style: context.usesTouchControls
          ? _mobileFormDialogStyle
          : const FDialogStyleDelta.context(),
      maxWidth: dialogWidth,
      title: Text(l10n.forwardingDialogTitle),
      content: _DialogScrollFrame(
        width: contentWidth,
        height: viewportHeight,
        controller: _scrollController,
        fillHeight: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ForwardSection(
              title: l10n.forwardingLocalTitle,
              subtitle: local == null
                  ? l10n.forwardingLocalSubtitle
                  : '127.0.0.1:${local.localPort} → ${local.remoteHost}:${local.remotePort}',
              active: local != null,
              onPressed: local == null
                  ? _submitLocal
                  : () =>
                        Navigator.of(context)
                            .pop(const _ForwardDialogAction.stopLocal()),
              errorMessage: _localErrorMessage,
              fields: [
                SerlinkTextField(
                  key: const ValueKey('local-forward-local-port-field'),
                  controller: _localPortController,
                  decoration: InputDecoration(
                    labelText: l10n.forwardingLocalPortLabel,
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                ),
                _ForwardEndpointFields(
                  keyPrefix: 'local-forward-remote',
                  hostLabel: l10n.forwardingRemoteHostLabel,
                  hostController: _remoteHostController,
                  portLabel: l10n.forwardingRemotePortLabel,
                  portController: _remotePortController,
                  onSubmit: _submitLocal,
                ),
              ],
            ),
            SizedBox(height: sectionGap),
            _ForwardSection(
              title: l10n.forwardingRemoteTitle,
              subtitle: remote == null
                  ? l10n.forwardingRemoteSubtitle
                  : '${remote.bindHost}:${remote.bindPort} → ${remote.localHost}:${remote.localPort}',
              active: remote != null,
              onPressed: remote == null
                  ? _submitRemote
                  : () =>
                        Navigator.of(context)
                            .pop(const _ForwardDialogAction.stopRemote()),
              errorMessage: _remoteErrorMessage,
              fields: [
                _ForwardEndpointFields(
                  keyPrefix: 'remote-forward-bind',
                  hostLabel: l10n.forwardingBindHostLabel,
                  hostController: _remoteBindHostController,
                  portLabel: l10n.forwardingBindPortLabel,
                  portController: _remoteBindPortController,
                ),
                _ForwardEndpointFields(
                  keyPrefix: 'remote-forward-local',
                  hostLabel: l10n.forwardingLocalHostLabel,
                  hostController: _remoteLocalHostController,
                  portLabel: l10n.forwardingLocalPortLabel,
                  portController: _remoteLocalPortController,
                  onSubmit: _submitRemote,
                ),
              ],
            ),
            SizedBox(height: sectionGap),
            _ForwardSection(
              title: l10n.forwardingSocksTitle,
              subtitle: dynamic == null
                  ? l10n.forwardingSocksSubtitle
                  : '${dynamic.bindHost}:${dynamic.bindPort}',
              active: dynamic != null,
              onPressed: dynamic == null
                  ? _submitDynamic
                  : () =>
                        Navigator.of(context)
                            .pop(const _ForwardDialogAction.stopDynamic()),
              errorMessage: _dynamicErrorMessage,
              fields: [
                _ForwardEndpointFields(
                  keyPrefix: 'dynamic-forward-bind',
                  hostLabel: l10n.forwardingBindHostLabel,
                  hostController: _dynamicBindHostController,
                  portLabel: l10n.forwardingBindPortLabel,
                  portController: _dynamicBindPortController,
                  onSubmit: _submitDynamic,
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        SerlinkTextButton(
          size: SerlinkButtonSize.md,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.closeAction),
        ),
      ],
    );
  }

  void _submitLocal() {
    final localPort = _parsePort(_localPortController.text);
    final remotePort = _parsePort(_remotePortController.text);
    final remoteHost = _remoteHostController.text.trim();
    if (localPort == null || remotePort == null || remoteHost.isEmpty) {
      setState(() {
        _localErrorMessage = context.l10n.forwardingLocalValidationError;
      });
      return;
    }
    Navigator.of(context).pop(
      _ForwardDialogAction.startLocal(
        _LocalForwardDraft(
          localPort: localPort,
          remoteHost: remoteHost,
          remotePort: remotePort,
        ),
      ),
    );
  }

  void _submitRemote() {
    final bindHost = _remoteBindHostController.text.trim();
    final bindPort = _parsePort(_remoteBindPortController.text);
    final localHost = _remoteLocalHostController.text.trim();
    final localPort = _parsePort(_remoteLocalPortController.text);
    if (bindHost.isEmpty ||
        localHost.isEmpty ||
        bindPort == null ||
        localPort == null) {
      setState(() {
        _remoteErrorMessage = context.l10n.forwardingRemoteValidationError;
      });
      return;
    }
    Navigator.of(context).pop(
      _ForwardDialogAction.startRemote(
        _RemoteForwardDraft(
          bindHost: bindHost,
          bindPort: bindPort,
          localHost: localHost,
          localPort: localPort,
        ),
      ),
    );
  }

  void _submitDynamic() {
    final bindHost = _dynamicBindHostController.text.trim();
    final bindPort = _parsePort(_dynamicBindPortController.text);
    if (bindHost.isEmpty || bindPort == null) {
      setState(() {
        _dynamicErrorMessage = context.l10n.forwardingDynamicValidationError;
      });
      return;
    }
    Navigator.of(context).pop(
      _ForwardDialogAction.startDynamic(
        _DynamicForwardDraft(bindHost: bindHost, bindPort: bindPort),
      ),
    );
  }
}

class _ForwardEndpointFields extends StatelessWidget {
  const _ForwardEndpointFields({
    required this.keyPrefix,
    required this.hostLabel,
    required this.hostController,
    required this.portLabel,
    required this.portController,
    this.onSubmit,
  });

  final String keyPrefix;
  final String hostLabel;
  final TextEditingController hostController;
  final String portLabel;
  final TextEditingController portController;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final host = SerlinkTextField(
      key: ValueKey('$keyPrefix-host-field'),
      controller: hostController,
      decoration: InputDecoration(labelText: hostLabel),
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.next,
    );
    final port = SerlinkTextField(
      key: ValueKey('$keyPrefix-port-field'),
      controller: portController,
      decoration: InputDecoration(labelText: portLabel),
      keyboardType: TextInputType.number,
      textInputAction: onSubmit == null
          ? TextInputAction.next
          : TextInputAction.done,
      onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 400 ||
            MediaQuery.textScalerOf(context).scale(14) > 17) {
          return Column(children: [host, const SizedBox(height: 10), port]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: host),
            const SizedBox(width: 12),
            Expanded(child: port),
          ],
        );
      },
    );
  }
}

class _ForwardSection extends StatefulWidget {
  const _ForwardSection({
    required this.title,
    required this.subtitle,
    required this.active,
    required this.onPressed,
    required this.errorMessage,
    required this.fields,
    this.startLabel,
  });

  final String title;
  final String subtitle;
  final bool active;
  final VoidCallback onPressed;
  final String? errorMessage;
  final List<Widget> fields;
  final String? startLabel;

  @override
  State<_ForwardSection> createState() => _ForwardSectionState();
}

class _ForwardSectionState extends State<_ForwardSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (widget.active) {
      return _DialogSection(
        title: widget.title,
        subtitle: widget.subtitle,
        action: SerlinkFilledButton.danger(
          size: SerlinkButtonSize.md,
          onPressed: widget.onPressed,
          child: Text(l10n.stopAction),
        ),
        children: const [],
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.tokens.surfaceBase,
        borderRadius: SerlinkRadii.dialog,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            expanded: _expanded,
            child: SerlinkListTile(
              title: Text(widget.title),
              trailing: AnimatedRotation(
                turns: _expanded ? 0.5 : 0,
                duration: SerlinkDisclosureBody.durationOf(context),
                child: const Icon(Icons.keyboard_arrow_down, size: 20),
              ),
              contentPadding: const EdgeInsets.all(14),
              onTap: () => setState(() => _expanded = !_expanded),
            ),
          ),
          SerlinkDisclosureBody(
            expanded: _expanded,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.subtitle.isNotEmpty) Text(widget.subtitle),
                  for (final field in widget.fields) ...[
                    const SizedBox(height: 10),
                    field,
                  ],
                  if (widget.errorMessage case final error?) ...[
                    const SizedBox(height: 8),
                    SerlinkAlert.danger(message: error, compact: true),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: SerlinkFilledButton(
                      size: SerlinkButtonSize.md,
                      onPressed: widget.onPressed,
                      child: Text(widget.startLabel ?? l10n.startAction),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

int? _parsePort(String value) {
  final port = int.tryParse(value.trim());
  if (port == null || port < 1 || port > 65535) {
    return null;
  }
  return port;
}
