import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Fades only the edges hiding more content. Wrap the scroll viewport itself,
/// keeping headers, actions and scrollbars outside this mask.
class SerlinkScrollFade extends StatelessWidget {
  const SerlinkScrollFade({
    super.key,
    required this.child,
    this.fadeExtent = 20,
  }) : assert(fadeExtent >= 0);

  final Widget child;
  final double fadeExtent;

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    // Dialogs with explicit scrollbars already disable the automatic one.
    // Keep their inherited scroll settings intact.
    if (behavior != const MaterialScrollBehavior()) {
      return _ScrollFadeMask(fadeExtent: fadeExtent, child: child);
    }
    return ScrollConfiguration(
      behavior: _FadeScrollBehavior(fadeExtent),
      child: child,
    );
  }
}

/// Insert the mask inside the platform scrollbar, using the scrollable's own
/// controller. Restore normal behavior for fields and lists inside its rows.
class _FadeScrollBehavior extends MaterialScrollBehavior {
  const _FadeScrollBehavior(this.fadeExtent);

  final double fadeExtent;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => super.buildScrollbar(
    context,
    _ScrollFadeMask(
      fadeExtent: fadeExtent,
      child: ScrollConfiguration(
        behavior: const MaterialScrollBehavior(),
        child: child,
      ),
    ),
    details,
  );

  @override
  bool shouldNotify(_FadeScrollBehavior oldDelegate) =>
      fadeExtent != oldDelegate.fadeExtent;
}

class _ScrollFadeMask extends StatefulWidget {
  const _ScrollFadeMask({required this.fadeExtent, required this.child});

  final double fadeExtent;
  final Widget child;

  @override
  State<_ScrollFadeMask> createState() => _ScrollFadeMaskState();
}

class _ScrollFadeMaskState extends State<_ScrollFadeMask> {
  double _leading = 0;
  double _trailing = 0;
  AxisDirection _direction = AxisDirection.down;
  ScrollMetrics? _pendingMetrics;

  void _update(ScrollMetrics metrics) {
    // Resize and filtering can report metrics after the last frame. Coalesce
    // updates without waiting for another scroll to schedule a frame.
    final scheduled = _pendingMetrics != null;
    _pendingMetrics = metrics;
    if (scheduled) return;
    scheduleMicrotask(() {
      if (!mounted) return;
      final metrics = _pendingMetrics!;
      _pendingMetrics = null;
      final leading = metrics.extentBefore.clamp(0.0, widget.fadeExtent);
      final trailing = metrics.extentAfter.clamp(0.0, widget.fadeExtent);
      if (_leading != leading ||
          _trailing != trailing ||
          _direction != metrics.axisDirection) {
        setState(() {
          _leading = leading;
          _trailing = trailing;
          _direction = metrics.axisDirection;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) _update(notification.metrics);
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.depth == 0) _update(notification.metrics);
          return false;
        },
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            final vertical = axisDirectionToAxis(_direction) == Axis.vertical;
            final reversed =
                _direction == AxisDirection.up ||
                _direction == AxisDirection.left;
            final length = vertical ? bounds.height : bounds.width;
            final start = reversed ? _trailing : _leading;
            final end = reversed ? _leading : _trailing;
            final startStop = length > 0 ? math.min(start / length, 0.5) : 0.0;
            final endStop = length > 0 ? math.min(end / length, 0.5) : 0.0;
            return LinearGradient(
              begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
              end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
              colors: [
                start > 0 ? Colors.transparent : Colors.white,
                Colors.white,
                Colors.white,
                end > 0 ? Colors.transparent : Colors.white,
              ],
              stops: [0, startStop, 1 - endStop, 1],
            ).createShader(bounds);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Shared scrolling content for forms, previews and compact menus.
/// Clamp by default so overscroll cannot shift compact dialog content.
class SerlinkScrollView extends StatelessWidget {
  const SerlinkScrollView({
    super.key,
    this.controller,
    this.scrollDirection = Axis.vertical,
    this.physics,
    this.padding,
    required this.child,
  });

  final ScrollController? controller;
  final Axis scrollDirection;
  final ScrollPhysics? physics;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => SerlinkScrollFade(
    child: SingleChildScrollView(
      controller: controller,
      scrollDirection: scrollDirection,
      physics: physics ?? const ClampingScrollPhysics(),
      padding: padding,
      child: child,
    ),
  );
}
