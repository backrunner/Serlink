import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' as mui;

import 'serlink_context.dart';
import 'serlink_dimensions.dart';
import 'serlink_effects.dart';
import 'serlink_scroll.dart';

enum SerlinkButtonVariant { primary, secondary, outline, ghost, danger }

enum SerlinkButtonSize { xs, sm, md, lg }

/// Editing is a full-screen modal task on iPhone, with navigation actions
/// above the keyboard. Desktop keeps the existing dialog presentation.
Future<T?> showSerlinkFormDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
}) {
  if (Theme.of(context).platform != TargetPlatform.iOS) {
    return showSerlinkDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
    );
  }
  return Navigator.of(context).push<T>(
    CupertinoPageRoute<T>(
      fullscreenDialog: true,
      builder: (context) => _SerlinkFormScope(child: builder(context)),
    ),
  );
}

class _SerlinkFormScope extends InheritedWidget {
  const _SerlinkFormScope({required super.child, this.actions = false});

  final bool actions;

  static _SerlinkFormScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SerlinkFormScope>();

  @override
  bool updateShouldNotify(_SerlinkFormScope oldWidget) =>
      actions != oldWidget.actions;
}

Future<T?> showSerlinkDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useRootNavigator = false,
  bool useSafeArea = false,
  RouteSettings? routeSettings,
}) {
  return showFDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    useRootNavigator: useRootNavigator,
    useSafeArea: useSafeArea,
    routeSettings: routeSettings,
    builder: (context, _, _) => builder(context),
  );
}

class SerlinkDialog extends StatelessWidget {
  const SerlinkDialog({
    super.key,
    this.title,
    this.content,
    this.actions = const [],
    this.titlePadding,
    this.contentPadding,
    this.actionsPadding,
    this.constraints,
    this.maxWidth = 920,
    this.style = const FDialogStyleDelta.context(),
  });

  final Widget? title;
  final Widget? content;
  final List<Widget> actions;
  final EdgeInsetsGeometry? titlePadding;
  final EdgeInsetsGeometry? contentPadding;
  final EdgeInsetsGeometry? actionsPadding;
  final BoxConstraints? constraints;
  final double maxWidth;
  final FDialogStyleDelta style;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    if (_SerlinkFormScope.maybeOf(context) != null) {
      return CupertinoPageScaffold(
        backgroundColor: t.surfaceBase,
        navigationBar: CupertinoNavigationBar(
          backgroundColor: t.surfaceBase,
          automaticBackgroundVisibility: false,
          automaticallyImplyLeading: false,
          transitionBetweenRoutes: false,
          middle: title,
          leading: actions.isEmpty
              ? null
              : _SerlinkFormScope(actions: true, child: actions.first),
          trailing: actions.length < 2
              ? null
              : _SerlinkFormScope(actions: true, child: actions.last),
        ),
        child: SafeArea(
          child: DefaultTextStyle(
            style: Theme.of(context).textTheme.bodyLarge!
                .copyWith(color: t.textPrimary, fontSize: 17, height: 1.3),
            child: SizedBox.expand(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(scrollbars: false),
                  child: content ?? const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
    }
    // A single horizontal inset keeps the title, scrolling body and footer
    // on the same edges, including dialogs with custom vertical spacing.
    final direction = Directionality.of(context);
    final inset =
        titlePadding?.resolve(direction).left ??
        (MediaQuery.sizeOf(context).width < 600 ? 16.0 : 24.0);
    EdgeInsets alignedPadding(EdgeInsetsGeometry? value, EdgeInsets fallback) {
      final resolved = (value ?? fallback).resolve(direction);
      return EdgeInsets.fromLTRB(inset, resolved.top, inset, resolved.bottom);
    }

    return FDialog(
      style: style,
      clipBehavior: Clip.antiAlias,
      constraints:
          constraints ??
          BoxConstraints(minWidth: math.min(360, maxWidth), maxWidth: maxWidth),
      builder: (context, style) {
        final titleStyle = style.titleTextStyle.copyWith(
          color: t.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          height: 1.2,
        );
        final bodyStyle = style.bodyTextStyle.copyWith(
          color: t.textSecondary,
          fontSize: 13.5,
          height: 1.42,
        );
        return DefaultTextStyle.merge(
          style: TextStyle(color: t.textPrimary),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null)
                Padding(
                  padding: alignedPadding(
                    titlePadding,
                    const EdgeInsets.fromLTRB(24, 22, 24, 0),
                  ),
                  child: DefaultTextStyle.merge(
                    style: titleStyle,
                    child: title!,
                  ),
                ),
              if (content != null)
                Flexible(
                  child: Padding(
                    padding: alignedPadding(
                      contentPadding,
                      const EdgeInsets.fromLTRB(24, 18, 24, 0),
                    ),
                    child: DefaultTextStyle.merge(
                      style: bodyStyle,
                      child: ScrollConfiguration(
                        behavior: ScrollConfiguration.of(context)
                            .copyWith(scrollbars: false),
                        child: content!,
                      ),
                    ),
                  ),
                ),
              if (actions.isNotEmpty)
                Padding(
                  padding: alignedPadding(
                    actionsPadding,
                    const EdgeInsets.fromLTRB(24, 18, 24, 24),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: actions,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class SerlinkFilledButton extends StatelessWidget {
  const SerlinkFilledButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : icon = null,
       label = null,
       variant = SerlinkButtonVariant.primary;

  const SerlinkFilledButton.tonal({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : icon = null,
       label = null,
       variant = SerlinkButtonVariant.secondary;

  const SerlinkFilledButton.danger({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : icon = null,
       label = null,
       variant = SerlinkButtonVariant.danger;

  const SerlinkFilledButton.icon({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : child = null,
       variant = SerlinkButtonVariant.primary;

  final VoidCallback? onPressed;
  final Widget? child;
  final Widget? icon;
  final Widget? label;
  final ButtonStyle? style;
  final SerlinkButtonVariant variant;
  final SerlinkButtonSize size;

  @override
  Widget build(BuildContext context) {
    return _SerlinkButtonCore(
      onPressed: onPressed,
      variant: variant,
      size: size,
      prefix: icon,
      child: child ?? label!,
    );
  }
}

class SerlinkOutlinedButton extends StatelessWidget {
  const SerlinkOutlinedButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : icon = null,
       label = null;

  const SerlinkOutlinedButton.icon({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : child = null;

  final VoidCallback? onPressed;
  final Widget? child;
  final Widget? icon;
  final Widget? label;
  final ButtonStyle? style;
  final SerlinkButtonSize size;

  @override
  Widget build(BuildContext context) {
    return _SerlinkButtonCore(
      onPressed: onPressed,
      variant: SerlinkButtonVariant.outline,
      size: size,
      prefix: icon,
      child: child ?? label!,
    );
  }
}

class SerlinkTextButton extends StatelessWidget {
  const SerlinkTextButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : icon = null,
       label = null,
       danger = false;

  const SerlinkTextButton.icon({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : child = null,
       danger = false;

  const SerlinkTextButton.danger({
    super.key,
    required this.onPressed,
    required this.child,
    this.style,
    this.size = SerlinkButtonSize.lg,
  }) : icon = null,
       label = null,
       danger = true;

  final VoidCallback? onPressed;
  final Widget? child;
  final Widget? icon;
  final Widget? label;
  final ButtonStyle? style;
  final bool danger;
  final SerlinkButtonSize size;

  @override
  Widget build(BuildContext context) {
    return _SerlinkButtonCore(
      onPressed: onPressed,
      variant: danger
          ? SerlinkButtonVariant.danger
          : SerlinkButtonVariant.ghost,
      size: size,
      prefix: icon,
      child: child ?? label!,
    );
  }
}

class SerlinkIconButton extends StatelessWidget {
  const SerlinkIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
    this.style,
    this.padding,
    this.constraints,
    this.visualDensity,
    this.splashRadius,
    this.iconSize,
    this.color,
    this.selectedIcon,
    this.isSelected,
    this.variant = SerlinkButtonVariant.ghost,
  });

  final VoidCallback? onPressed;
  final Widget icon;
  final String? tooltip;
  final ButtonStyle? style;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final VisualDensity? visualDensity;
  final double? splashRadius;
  final double? iconSize;
  final Color? color;
  final Widget? selectedIcon;
  final bool? isSelected;
  final SerlinkButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final resolvedIcon = isSelected == true && selectedIcon != null
        ? selectedIcon!
        : icon;
    final styleStates = <WidgetState>{
      if (onPressed == null) WidgetState.disabled,
      if (isSelected == true) WidgetState.selected,
    };
    final styleFixedSize = style?.fixedSize?.resolve(styleStates);
    final styleMinimumSize = style?.minimumSize?.resolve(styleStates);
    final stylePadding = style?.padding?.resolve(styleStates);
    final styleColor = style?.foregroundColor?.resolve(styleStates);
    final side =
        _iconButtonSide(constraints) ??
        _sizeSide(styleFixedSize) ??
        _sizeSide(styleMinimumSize);
    Widget button = FButton.icon(
      onPress: onPressed,
      variant: _foruiButtonVariant(variant),
      size: _iconButtonSize(side),
      selected: isSelected ?? false,
      style: FButtonStyleDelta.delta(
        iconContentStyle: FButtonIconContentStyleDelta.delta(
          constraints: side == null
              ? null
              : BoxConstraints.tight(Size.square(side)),
          padding: EdgeInsetsGeometryDelta.value(
            padding ?? stylePadding ?? EdgeInsets.zero,
          ),
        ),
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: iconSize, color: color ?? styleColor),
        child: resolvedIcon,
      ),
    );
    if (tooltip case final tooltip?) {
      button = FTooltip(
        tipBuilder: (context, _) => Text(tooltip),
        child: Semantics(label: tooltip, button: true, child: button),
      );
    }
    return button;
  }
}

class SerlinkTooltip extends StatelessWidget {
  const SerlinkTooltip({
    super.key,
    required this.message,
    required this.child,
    this.preferBelow = false,
  });

  final String message;
  final Widget child;
  final bool preferBelow;

  @override
  Widget build(BuildContext context) {
    return FTooltip(
      tipAnchor: preferBelow ? Alignment.topLeft : Alignment.bottomCenter,
      childAnchor: preferBelow ? Alignment.bottomLeft : Alignment.topCenter,
      arrow: preferBelow ? null : FPortalArrowAlignment.childCenter,
      style: preferBelow
          ? FTooltipStyleDelta.delta(
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: DecorationDelta.value(
                BoxDecoration(
                  color: context.tokens.surfaceRaised,
                  borderRadius: SerlinkRadii.control,
                  border: Border.all(color: context.tokens.borderSubtle),
                  boxShadow: serlinkShadow(context.tokens, elevation: 8),
                ),
              ),
              textStyle: TextStyleDelta.value(
                (Theme.of(context).textTheme.bodySmall ?? const TextStyle())
                    .copyWith(color: context.tokens.textPrimary),
              ),
              padding: const EdgeInsetsDelta.value(
                EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
            )
          : const FTooltipStyleDelta.context(),
      tipBuilder: (context, _) => Text(message),
      child: Semantics(label: message, child: child),
    );
  }
}

class SerlinkLoadingIndicator extends StatelessWidget {
  const SerlinkLoadingIndicator({super.key, this.semanticsLabel});

  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return FCircularProgress(
      size: FCircularProgressSizeVariant.lg,
      semanticsLabel: semanticsLabel,
    );
  }
}

class SerlinkMenuAction {
  const SerlinkMenuAction({
    required this.label,
    this.onPressed,
    this.icon,
    this.children = const [],
    this.checked = false,
  }) : assert(onPressed == null || children.length == 0);

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final List<SerlinkMenuAction> children;
  final bool checked;
}

class SerlinkMenuButton extends StatelessWidget {
  const SerlinkMenuButton({
    super.key,
    required this.actions,
    required this.icon,
    this.tooltip,
    this.constraints,
    this.iconSize,
    this.enabled = true,
  });

  final List<SerlinkMenuAction> actions;
  final Widget icon;
  final String? tooltip;
  final BoxConstraints? constraints;
  final double? iconSize;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return FPopoverMenu(
      menuBuilder: (context, controller, _) => [
        FItemGroup(
          children: [
            for (final action in actions)
              FItem(
                title: Text(action.label),
                prefix: action.icon == null
                    ? null
                    : Icon(action.icon, size: 16),
                onPress: action.onPressed == null
                    ? null
                    : () {
                        controller.hide();
                        action.onPressed!();
                      },
              ),
          ],
        ),
      ],
      builder: (context, controller, _) => SerlinkIconButton(
        tooltip: tooltip,
        onPressed: enabled ? controller.toggle : null,
        icon: icon,
        constraints: constraints,
        iconSize: iconSize,
      ),
    );
  }
}

class SerlinkContextMenu extends StatefulWidget {
  const SerlinkContextMenu({
    super.key,
    required this.actions,
    this.child,
    this.builder,
    this.enabled = true,
  }) : assert(child != null || builder != null);

  final List<SerlinkMenuAction> actions;
  final Widget? child;
  final Widget Function(BuildContext context, bool active)? builder;
  final bool enabled;

  @override
  State<SerlinkContextMenu> createState() => _SerlinkContextMenuState();
}

class _SerlinkContextMenuState extends State<SerlinkContextMenu> {
  static const double _menuWidth = 224;
  static const double _rowHeight = 38;
  static const double _verticalPadding = 6;
  static const double _screenMargin = 8;

  static _SerlinkContextMenuState? _openMenu;

  OverlayEntry? _entry;
  Rect? _menuRect;
  Rect? _submenuRect;
  bool _listeningForGlobalPointers = false;

  @override
  void dispose() {
    _hideMenu(disposing: true);
    super.dispose();
  }

  void _hideMenu({bool disposing = false}) {
    final wasOpen = _entry != null;
    if (_openMenu == this) {
      _openMenu = null;
    }
    _detachGlobalPointerRoute();
    _entry?.remove();
    _entry = null;
    _menuRect = null;
    _submenuRect = null;
    if (wasOpen && mounted && !disposing) setState(() {});
  }

  void _showMenuAt(Offset globalPosition) {
    if (!widget.enabled || widget.actions.isEmpty) {
      return;
    }
    _openMenu?._hideMenu();
    _hideMenu();

    final overlay = Overlay.maybeOf(context);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    if (overlay == null || overlayBox == null || !overlayBox.hasSize) {
      return;
    }

    final overlaySize = overlayBox.size;
    final localPosition = overlayBox.globalToLocal(globalPosition);
    final availableWidth = math.max(0.0, overlaySize.width - _screenMargin * 2);
    final availableHeight = math.max(
      _rowHeight,
      overlaySize.height - _screenMargin * 2,
    );
    final menuWidth = math.min(_menuWidth, availableWidth);
    final naturalHeight =
        widget.actions.length * _rowHeight + _verticalPadding * 2;
    final menuHeight = math.min(naturalHeight, availableHeight);

    var left = localPosition.dx;
    if (left + menuWidth + _screenMargin > overlaySize.width) {
      left = localPosition.dx - menuWidth;
    }
    final maxLeft = math.max(
      _screenMargin,
      overlaySize.width - menuWidth - _screenMargin,
    );
    left = left.clamp(_screenMargin, maxLeft).toDouble();

    var top = localPosition.dy;
    if (top + menuHeight + _screenMargin > overlaySize.height) {
      top = localPosition.dy - menuHeight;
    }
    final maxTop = math.max(
      _screenMargin,
      overlaySize.height - menuHeight - _screenMargin,
    );
    top = top.clamp(_screenMargin, maxTop).toDouble();
    _menuRect = Rect.fromLTWH(left, top, menuWidth, menuHeight);

    _entry = OverlayEntry(
      builder: (context) => _SerlinkContextMenuOverlay(
        left: left,
        top: top,
        width: menuWidth,
        maxHeight: menuHeight,
        actions: widget.actions,
        onDismiss: _hideMenu,
        onSubmenuRectChanged: (rect) => _submenuRect = rect,
      ),
    );
    overlay.insert(_entry!);
    _openMenu = this;
    _attachGlobalPointerRoute();
    setState(() {});
  }

  void _attachGlobalPointerRoute() {
    if (_listeningForGlobalPointers) {
      return;
    }
    GestureBinding.instance.pointerRouter.addGlobalRoute(
      _handleGlobalPointerEvent,
    );
    _listeningForGlobalPointers = true;
  }

  void _detachGlobalPointerRoute() {
    if (!_listeningForGlobalPointers) {
      return;
    }
    GestureBinding.instance.pointerRouter.removeGlobalRoute(
      _handleGlobalPointerEvent,
    );
    _listeningForGlobalPointers = false;
  }

  void _handleGlobalPointerEvent(PointerEvent event) {
    if (event is! PointerDownEvent) {
      return;
    }
    final menuRect = _menuRect;
    if (_entry == null || menuRect == null) {
      return;
    }
    final overlay = Overlay.maybeOf(context);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    if (overlay == null || overlayBox == null || !overlayBox.hasSize) {
      _hideMenu();
      return;
    }
    final localPosition = overlayBox.globalToLocal(event.position);
    if (!menuRect.contains(localPosition) &&
        !(_submenuRect?.contains(localPosition) ?? false)) {
      _hideMenu();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Tap-down callbacks can fire on both nested targets before a winner.
      onSecondaryTapUp: widget.enabled
          ? (details) => _showMenuAt(details.globalPosition)
          : null,
      onLongPressStart: widget.enabled
          ? (details) => _showMenuAt(details.globalPosition)
          : null,
      child: widget.builder?.call(context, _entry != null) ?? widget.child,
    );
  }
}

class _SerlinkContextMenuOverlay extends StatefulWidget {
  const _SerlinkContextMenuOverlay({
    required this.left,
    required this.top,
    required this.width,
    required this.maxHeight,
    required this.actions,
    required this.onDismiss,
    required this.onSubmenuRectChanged,
  });

  final double left;
  final double top;
  final double width;
  final double maxHeight;
  final List<SerlinkMenuAction> actions;
  final VoidCallback onDismiss;
  final ValueChanged<Rect?> onSubmenuRectChanged;

  @override
  State<_SerlinkContextMenuOverlay> createState() =>
      _SerlinkContextMenuOverlayState();
}

class _SerlinkContextMenuOverlayState
    extends State<_SerlinkContextMenuOverlay> {
  final _focusNode = FocusNode();
  SerlinkMenuAction? _submenu;
  Rect? _submenuRect;
  Timer? _closeSubmenuTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _closeSubmenuTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  void _closeSubmenu() {
    _closeSubmenuTimer?.cancel();
    if (_submenu == null) return;
    setState(() {
      _submenu = null;
      _submenuRect = null;
    });
    widget.onSubmenuRectChanged(null);
  }

  void _hoverAction(SerlinkMenuAction action, BuildContext itemContext) {
    _closeSubmenuTimer?.cancel();
    if (action.children.isNotEmpty) {
      _openSubmenu(action, itemContext);
    } else if (_submenu != null) {
      // Allow a diagonal movement from the parent row into the submenu.
      _closeSubmenuTimer = Timer(
        const Duration(milliseconds: 180),
        _closeSubmenu,
      );
    }
  }

  void _openSubmenu(SerlinkMenuAction action, BuildContext itemContext) {
    _closeSubmenuTimer?.cancel();
    if (identical(action, _submenu)) return;
    final box = itemContext.findRenderObject() as RenderBox?;
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize || !overlay.hasSize) {
      return;
    }
    final itemTopLeft = overlay.globalToLocal(box.localToGlobal(Offset.zero));
    final itemBottomRight = overlay.globalToLocal(
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    );
    const margin = _SerlinkContextMenuState._screenMargin;
    final width = math.min(
      widget.width,
      math.max(0.0, overlay.size.width - margin * 2),
    );
    final height = math.min(
      action.children.length * _SerlinkContextMenuState._rowHeight + 12,
      math.max(
        _SerlinkContextMenuState._rowHeight,
        overlay.size.height - margin * 2,
      ),
    );
    var left = widget.left + widget.width - 2;
    if (left + width + margin > overlay.size.width) {
      left = widget.left - width + 2;
    }
    left = left.clamp(
      margin,
      math.max(margin, overlay.size.width - width - margin),
    );
    final top = (itemTopLeft.dy - 6).clamp(
      margin,
      math.max(margin, overlay.size.height - height - margin),
    );
    final rect = Rect.fromLTWH(left, top.toDouble(), width, height);
    // Keep the branch tied to its actual row even when the root is scrollable.
    if (itemBottomRight.dy < widget.top ||
        itemTopLeft.dy > widget.top + widget.maxHeight) {
      return;
    }
    setState(() {
      _submenu = action;
      _submenuRect = rect;
    });
    widget.onSubmenuRectChanged(rect);
  }

  Widget _panel(List<SerlinkMenuAction> actions, {required bool root}) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surfaceRaised,
        borderRadius: SerlinkRadii.control,
        boxShadow: serlinkShadow(t, elevation: 12),
      ),
      child: ClipRRect(
        borderRadius: SerlinkRadii.control,
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (_) {
            if (root && _submenu != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _closeSubmenu();
              });
            }
            return false;
          },
          child: SerlinkScrollView(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final action in actions)
                  Builder(
                    builder: (itemContext) => _SerlinkContextMenuItem(
                      action: action,
                      active: identical(action, _submenu),
                      onHover: root
                          ? () => _hoverAction(action, itemContext)
                          : null,
                      onSelected: action.children.isNotEmpty
                          ? () => _openSubmenu(action, itemContext)
                          : action.onPressed == null
                          ? null
                          : () {
                              widget.onDismiss();
                              action.onPressed!();
                            },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final submenu = _submenu;
    final submenuRect = _submenuRect;
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          if (_submenu == null) {
            widget.onDismiss();
          } else {
            _closeSubmenu();
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Stack(
        children: [
          Positioned(
            left: widget.left,
            top: widget.top,
            width: widget.width,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: widget.maxHeight),
              child: _panel(widget.actions, root: true),
            ),
          ),
          if (submenu != null && submenuRect != null)
            Positioned.fromRect(
              rect: submenuRect,
              child: MouseRegion(
                onEnter: (_) => _closeSubmenuTimer?.cancel(),
                child: _panel(submenu.children, root: false),
              ),
            ),
        ],
      ),
    );
  }
}

class _SerlinkContextMenuItem extends StatefulWidget {
  const _SerlinkContextMenuItem({
    required this.action,
    required this.onSelected,
    this.onHover,
    this.active = false,
  });

  final SerlinkMenuAction action;
  final VoidCallback? onSelected;
  final VoidCallback? onHover;
  final bool active;

  @override
  State<_SerlinkContextMenuItem> createState() =>
      _SerlinkContextMenuItemState();
}

class _SerlinkContextMenuItemState extends State<_SerlinkContextMenuItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: MouseRegion(
        cursor: widget.onSelected == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onEnter: (_) {
          setState(() => _hovered = true);
          widget.onHover?.call();
        },
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSelected,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOut,
            height: _SerlinkContextMenuState._rowHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: (_hovered && widget.onSelected != null) || widget.active
                  ? t.accentPrimary.withValues(alpha: 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(
              children: [
                if (widget.action.icon != null) ...[
                  Icon(widget.action.icon, size: 16, color: t.textSecondary),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    widget.action.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: widget.onSelected == null
                          ? t.textMuted
                          : t.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (widget.action.children.isNotEmpty)
                  Icon(Icons.chevron_right, size: 16, color: t.textSecondary)
                else if (widget.action.checked)
                  Icon(Icons.check, size: 16, color: t.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SerlinkTextField extends StatelessWidget {
  const SerlinkTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.decoration,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.expands = false,
    this.readOnly = false,
    this.enabled = true,
    this.inputFormatters,
    this.style,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.selectAllOnFocus,
    this.scrollController,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextAlign textAlign;
  final bool autofocus;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final int? minLines;
  final int? maxLines;
  final int? maxLength;
  final bool expands;
  final bool readOnly;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final GestureTapCallback? onTap;
  final bool? selectAllOnFocus;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final inputDecoration = decoration ?? const InputDecoration();
    final collapsed = inputDecoration.isCollapsed ?? false;
    final borderless =
        inputDecoration.border == InputBorder.none ||
        inputDecoration.enabledBorder == InputBorder.none;
    if (collapsed && borderless) {
      return _SerlinkInlineTextInput(
        controller: controller,
        focusNode: focusNode,
        hint: inputDecoration.hintText,
        hintStyle: inputDecoration.hintStyle,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        textAlign: textAlign,
        autofocus: autofocus,
        obscureText: obscureText,
        autocorrect: autocorrect,
        enableSuggestions: enableSuggestions,
        minLines: minLines,
        maxLines: maxLines,
        maxLength: maxLength,
        expands: expands,
        readOnly: readOnly,
        enabled: enabled,
        inputFormatters: inputFormatters,
        style: style,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
        onEditingComplete: onEditingComplete,
        onTap: onTap,
        selectAllOnFocus: selectAllOnFocus,
        scrollController: scrollController,
      );
    }
    if (_SerlinkFormScope.maybeOf(context) != null) {
      final t = context.tokens;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (inputDecoration.labelText != null) ...[
            Text(
              inputDecoration.labelText!,
              style: TextStyle(color: t.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 6),
          ],
          CupertinoTextField(
            controller: controller,
            focusNode: focusNode,
            placeholder: inputDecoration.hintText,
            placeholderStyle: TextStyle(color: t.textMuted, fontSize: 16),
            style: style ?? TextStyle(color: t.textPrimary, fontSize: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: t.surfaceSunken,
              borderRadius: SerlinkRadii.control,
              border: Border.all(
                color: inputDecoration.errorText == null
                    ? t.borderSubtle
                    : t.statusDanger,
                width: 0.5,
              ),
            ),
            prefix: inputDecoration.prefixIcon,
            suffix: inputDecoration.suffixIcon,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textCapitalization: textCapitalization,
            textAlign: textAlign,
            autofocus: autofocus,
            obscureText: obscureText,
            autocorrect: autocorrect,
            enableSuggestions: enableSuggestions,
            minLines: minLines,
            maxLines: maxLines,
            maxLength: maxLength,
            expands: expands,
            readOnly: readOnly,
            enabled: enabled,
            inputFormatters: inputFormatters,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            onEditingComplete: onEditingComplete,
            onTap: onTap,
            scrollController: scrollController,
          ),
          if (inputDecoration.errorText != null ||
              inputDecoration.helperText != null) ...[
            const SizedBox(height: 6),
            Text(
              inputDecoration.errorText ?? inputDecoration.helperText!,
              style: TextStyle(
                color: inputDecoration.errorText == null
                    ? t.textSecondary
                    : t.statusDanger,
                fontSize: 13,
              ),
            ),
          ],
        ],
      );
    }
    return FTextField(
      control: FTextFieldControl.managed(
        controller: controller,
        onChange: (value) => onChanged?.call(value.text),
      ),
      size: collapsed
          ? FTextFieldSizeVariant.sm
          : context.usesTouchControls
          ? FTextFieldSizeVariant.md
          : FTextFieldSizeVariant.lg,
      label: inputDecoration.labelText == null
          ? null
          : Text(inputDecoration.labelText!),
      hint: inputDecoration.hintText,
      description: inputDecoration.helperText == null
          ? null
          : Text(inputDecoration.helperText!),
      error: inputDecoration.errorText == null
          ? null
          : Text(inputDecoration.errorText!),
      prefixBuilder: inputDecoration.prefixIcon == null
          ? null
          : (context, fieldStyle, variants) => FTextField.prefixIconBuilder(
              context,
              fieldStyle,
              variants,
              inputDecoration.prefixIcon!,
            ),
      suffixBuilder: inputDecoration.suffixIcon == null
          ? null
          : (context, fieldStyle, variants) => Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: IconTheme(
                data: fieldStyle.iconStyle.resolve(variants),
                child: inputDecoration.suffixIcon!,
              ),
            ),
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      textAlign: textAlign,
      autofocus: autofocus,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      expands: expands,
      readOnly: readOnly,
      enabled: enabled,
      inputFormatters: inputFormatters,
      onSubmit: onSubmitted,
      onEditingComplete: onEditingComplete,
      onTap: onTap,
      selectAllOnFocus: selectAllOnFocus,
      scrollController: scrollController,
      style: _textFieldStyleDelta(
        textStyle: style,
        hintStyle: inputDecoration.hintStyle,
        contentPadding: inputDecoration.contentPadding,
        borderless: borderless,
        collapsed: collapsed,
      ),
    );
  }
}

class _SerlinkInlineTextInput extends StatefulWidget {
  const _SerlinkInlineTextInput({
    this.controller,
    this.focusNode,
    this.hint,
    this.hintStyle,
    this.keyboardType,
    this.textInputAction,
    required this.textCapitalization,
    required this.textAlign,
    required this.autofocus,
    required this.obscureText,
    required this.autocorrect,
    required this.enableSuggestions,
    this.minLines,
    this.maxLines,
    this.maxLength,
    required this.expands,
    required this.readOnly,
    required this.enabled,
    this.inputFormatters,
    this.style,
    this.onChanged,
    this.onSubmitted,
    this.onEditingComplete,
    this.onTap,
    this.selectAllOnFocus,
    this.scrollController,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? hint;
  final TextStyle? hintStyle;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextAlign textAlign;
  final bool autofocus;
  final bool obscureText;
  final bool autocorrect;
  final bool enableSuggestions;
  final int? minLines;
  final int? maxLines;
  final int? maxLength;
  final bool expands;
  final bool readOnly;
  final bool enabled;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onEditingComplete;
  final GestureTapCallback? onTap;
  final bool? selectAllOnFocus;
  final ScrollController? scrollController;

  @override
  State<_SerlinkInlineTextInput> createState() =>
      _SerlinkInlineTextInputState();
}

class _SerlinkInlineTextInputState extends State<_SerlinkInlineTextInput> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  late bool _ownsController;
  late bool _ownsFocusNode;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController();
    _focusNode = widget.focusNode ?? FocusNode();
    _ownsController = widget.controller == null;
    _ownsFocusNode = widget.focusNode == null;
    _controller.addListener(_handleControllerChanged);
    _focusNode.addListener(_handleFocusChanged);
  }

  @override
  void didUpdateWidget(_SerlinkInlineTextInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controller.removeListener(_handleControllerChanged);
      if (_ownsController) {
        _controller.dispose();
      }
      _controller = widget.controller ?? TextEditingController();
      _ownsController = widget.controller == null;
      _controller.addListener(_handleControllerChanged);
    }
    if (oldWidget.focusNode != widget.focusNode) {
      _focusNode.removeListener(_handleFocusChanged);
      if (_ownsFocusNode) {
        _focusNode.dispose();
      }
      _focusNode = widget.focusNode ?? FocusNode();
      _ownsFocusNode = widget.focusNode == null;
      _focusNode.addListener(_handleFocusChanged);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    _focusNode.removeListener(_handleFocusChanged);
    if (_ownsController) {
      _controller.dispose();
    }
    if (_ownsFocusNode) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _handleControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _handleFocusChanged() {
    if (widget.selectAllOnFocus == true && _focusNode.hasFocus) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final baseStyle = DefaultTextStyle.of(context).style.merge(widget.style);
    final textStyle = baseStyle.copyWith(
      color: widget.enabled ? baseStyle.color ?? t.textPrimary : t.textMuted,
      height: baseStyle.height ?? 1.2,
    );
    final hintStyle = textStyle
        .copyWith(color: t.textMuted)
        .merge(widget.hintStyle);
    final showHint =
        widget.hint != null &&
        widget.hint!.isNotEmpty &&
        _controller.text.isEmpty;
    final multiline =
        widget.expands ||
        (widget.minLines ?? 1) > 1 ||
        (widget.maxLines ?? 1) > 1;
    final inputFormatters = [
      ...?widget.inputFormatters,
      if (widget.maxLength case final maxLength?)
        LengthLimitingTextInputFormatter(maxLength),
    ];
    final field = GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: widget.onTap,
      child: EditableText(
        controller: _controller,
        focusNode: _focusNode,
        readOnly: widget.readOnly || !widget.enabled,
        showCursor: widget.enabled && !widget.readOnly,
        autofocus: widget.autofocus && widget.enabled,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        textCapitalization: widget.textCapitalization,
        textAlign: widget.textAlign,
        obscureText: widget.obscureText,
        autocorrect: widget.autocorrect,
        enableSuggestions: widget.enableSuggestions,
        minLines: widget.minLines,
        maxLines: widget.expands ? null : widget.maxLines,
        expands: widget.expands,
        inputFormatters: inputFormatters.isEmpty ? null : inputFormatters,
        scrollController: widget.scrollController,
        style: textStyle,
        cursorColor: t.accentPrimary,
        backgroundCursorColor: Colors.transparent,
        selectionColor: t.accentPrimary.withValues(alpha: 0.22),
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        onEditingComplete: widget.onEditingComplete,
      ),
    );
    return Focus(
      canRequestFocus: widget.enabled,
      descendantsAreFocusable: widget.enabled,
      child: IgnorePointer(
        ignoring: !widget.enabled,
        child: Stack(
          alignment: multiline
              ? AlignmentDirectional.topStart
              : AlignmentDirectional.centerStart,
          children: [
            field,
            if (showHint)
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Text(
                    widget.hint!,
                    overflow: TextOverflow.ellipsis,
                    style: hintStyle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SerlinkTextFormField extends StatelessWidget {
  const SerlinkTextFormField({
    super.key,
    this.controller,
    this.decoration,
    this.textInputAction,
    this.onFieldSubmitted,
  });

  final TextEditingController? controller;
  final InputDecoration? decoration;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return SerlinkTextField(
      controller: controller,
      decoration: decoration,
      textInputAction: textInputAction,
      onSubmitted: onFieldSubmitted,
    );
  }
}

class SerlinkSwitch extends StatelessWidget {
  const SerlinkSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticsLabel,
    this.scale = _serlinkSwitchDefaultScale,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticsLabel;
  final double scale;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      return Semantics(
        label: semanticsLabel,
        child: SizedBox(
          height: 44,
          child: CupertinoSwitch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: context.tokens.switchTrackOn,
            inactiveTrackColor: context.tokens.switchTrackOff,
            thumbColor: context.tokens.onAccent,
          ),
        ),
      );
    }
    return _SerlinkSwitchFrame(
      value: value,
      onChanged: onChanged,
      semanticsLabel: semanticsLabel,
      scale: scale,
    );
  }
}

const double _serlinkSwitchDefaultScale = 0.72;
const double _serlinkSwitchBaseWidth = 59;
const double _serlinkSwitchBaseHeight = 39;
const Size _serlinkSwitchBaseSize = Size(
  _serlinkSwitchBaseWidth,
  _serlinkSwitchBaseHeight,
);

class _SerlinkSwitchFrame extends StatelessWidget {
  const _SerlinkSwitchFrame({
    required this.value,
    required this.onChanged,
    required this.scale,
    this.semanticsLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final double scale;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final resolvedScale = scale.clamp(0.5, 1.0).toDouble();
    return SizedBox.fromSize(
      size: Size(
        _serlinkSwitchBaseWidth * resolvedScale,
        _serlinkSwitchBaseHeight * resolvedScale,
      ),
      child: OverflowBox(
        minWidth: _serlinkSwitchBaseSize.width,
        maxWidth: _serlinkSwitchBaseSize.width,
        minHeight: _serlinkSwitchBaseSize.height,
        maxHeight: _serlinkSwitchBaseSize.height,
        child: Transform.scale(
          scale: resolvedScale,
          child: FSwitch(
            value: value,
            onChange: onChanged,
            enabled: onChanged != null,
            semanticsLabel: semanticsLabel,
          ),
        ),
      ),
    );
  }
}

class SerlinkCheckbox extends StatelessWidget {
  const SerlinkCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool? value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    return FCheckbox(
      value: value ?? false,
      enabled: onChanged != null,
      onChange: onChanged == null ? null : (value) => onChanged!(value),
    );
  }
}

class SerlinkCheckboxListTile extends StatelessWidget {
  const SerlinkCheckboxListTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.contentPadding,
    this.dense,
  });

  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final Widget title;
  final Widget? subtitle;
  final EdgeInsetsGeometry? contentPadding;
  final bool? dense;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: contentPadding ?? EdgeInsets.zero,
      child: FCheckbox(
        value: value ?? false,
        onChange: onChanged == null ? null : (value) => onChanged!(value),
        enabled: onChanged != null,
        label: title,
        description: subtitle,
      ),
    );
  }
}

class SerlinkSwitchListTile extends StatelessWidget {
  const SerlinkSwitchListTile({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    this.subtitle,
    this.contentPadding,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget title;
  final Widget? subtitle;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final enabled = onChanged != null;
    final titleStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: enabled ? t.textPrimary : t.textMuted,
      fontSize: 13.5,
      fontWeight: FontWeight.w600,
      height: 1.25,
    );
    final subtitleStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: enabled ? t.textSecondary : t.textMuted,
      fontSize: 12.2,
      height: 1.28,
    );

    return Padding(
      padding: contentPadding ?? EdgeInsets.zero,
      child: MergeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => onChanged!(!value) : null,
          child: Row(
            crossAxisAlignment: subtitle == null
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: subtitle == null ? 0 : 1),
                child: SerlinkSwitch(value: value, onChanged: onChanged),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    DefaultTextStyle.merge(style: titleStyle, child: title),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      DefaultTextStyle.merge(
                        style: subtitleStyle,
                        child: subtitle!,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SerlinkButtonCore extends StatelessWidget {
  const _SerlinkButtonCore({
    required this.onPressed,
    required this.variant,
    required this.size,
    required this.child,
    this.prefix,
  });

  final VoidCallback? onPressed;
  final SerlinkButtonVariant variant;
  final SerlinkButtonSize size;
  final Widget child;
  final Widget? prefix;

  @override
  Widget build(BuildContext context) {
    if (_SerlinkFormScope.maybeOf(context)?.actions == true) {
      return CupertinoButton(
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: 17,
            fontWeight: variant == SerlinkButtonVariant.primary
                ? FontWeight.w600
                : FontWeight.w400,
            color: onPressed == null
                ? context.tokens.textMuted
                : context.tokens.accentPrimary,
          ),
          child: child,
        ),
      );
    }
    return FButton(
      onPress: onPressed,
      variant: _foruiButtonVariant(variant),
      size: _foruiButtonSize(
        context.usesTouchControls && size == SerlinkButtonSize.lg
            ? SerlinkButtonSize.md
            : size,
      ),
      mainAxisSize: MainAxisSize.min,
      prefix: prefix,
      // Flexible lets long labels shrink on narrow layouts instead of
      // overflowing the button's content row.
      child: Flexible(child: child),
    );
  }
}

FButtonVariant _foruiButtonVariant(SerlinkButtonVariant variant) {
  return switch (variant) {
    SerlinkButtonVariant.primary => FButtonVariant.primary,
    SerlinkButtonVariant.secondary => FButtonVariant.secondary,
    SerlinkButtonVariant.outline => FButtonVariant.outline,
    SerlinkButtonVariant.ghost => FButtonVariant.ghost,
    SerlinkButtonVariant.danger => FButtonVariant.destructive,
  };
}

FButtonSizeVariant _foruiButtonSize(SerlinkButtonSize size) {
  return switch (size) {
    SerlinkButtonSize.xs => FButtonSizeVariant.xs,
    SerlinkButtonSize.sm => FButtonSizeVariant.sm,
    SerlinkButtonSize.md => FButtonSizeVariant.md,
    SerlinkButtonSize.lg => FButtonSizeVariant.lg,
  };
}

FButtonSizeVariant _iconButtonSize(double? side) {
  if (side == null) {
    return FButtonSizeVariant.sm;
  }
  if (side <= 24) {
    return FButtonSizeVariant.xs;
  }
  if (side <= 32) {
    return FButtonSizeVariant.sm;
  }
  if (side <= 36) {
    return FButtonSizeVariant.md;
  }
  return FButtonSizeVariant.lg;
}

double? _iconButtonSide(BoxConstraints? constraints) {
  if (constraints == null) {
    return null;
  }
  final width = constraints.maxWidth.isFinite
      ? constraints.maxWidth
      : constraints.minWidth;
  final height = constraints.maxHeight.isFinite
      ? constraints.maxHeight
      : constraints.minHeight;
  final side = width == 0 ? height : (height == 0 ? width : width);
  if (side <= 0 || side.isInfinite) {
    return null;
  }
  return side;
}

double? _sizeSide(Size? size) {
  if (size == null) {
    return null;
  }
  final side = size.shortestSide;
  if (side <= 0 || side.isInfinite) {
    return null;
  }
  return side;
}

FVariantsDelta<
  FTextFieldVariantConstraint,
  FTextFieldVariant,
  TextStyle,
  TextStyleDelta
>
_textFieldTextStyleDelta(TextStyle style) {
  return FVariantsDelta.delta([
    FVariantOperation.all(TextStyleDelta.value(style)),
  ]);
}

FTextFieldStyleDelta _textFieldStyleDelta({
  required TextStyle? textStyle,
  required TextStyle? hintStyle,
  required EdgeInsetsGeometry? contentPadding,
  required bool borderless,
  required bool collapsed,
}) {
  return FTextFieldStyleDelta.delta(
    contentPadding: contentPadding == null && !collapsed
        ? null
        : EdgeInsetsGeometryDelta.value(contentPadding ?? EdgeInsets.zero),
    color: borderless ? _textFieldColorDelta(Colors.transparent) : null,
    border: borderless ? _textFieldBorderDelta(mui.InputBorder.none) : null,
    contentTextStyle: textStyle == null
        ? null
        : _textFieldTextStyleDelta(textStyle),
    hintTextStyle: hintStyle == null
        ? null
        : _textFieldTextStyleDelta(hintStyle),
  );
}

FVariantsValueDelta<
  FTextFieldVariantConstraint,
  FTextFieldVariant,
  Color?,
  Delta
>
_textFieldColorDelta(Color color) {
  return FVariantsValueDelta.delta([FVariantValueDeltaOperation.all(color)]);
}

FVariantsValueDelta<
  FTextFieldVariantConstraint,
  FTextFieldVariant,
  mui.InputBorder,
  Delta
>
_textFieldBorderDelta(mui.InputBorder border) {
  return FVariantsValueDelta.delta([FVariantValueDeltaOperation.all(border)]);
}
