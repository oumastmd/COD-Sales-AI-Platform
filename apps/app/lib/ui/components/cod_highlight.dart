import 'package:flutter/material.dart';

import '../../theme/cod_tokens.dart';

/// Draws the eye to something that just changed (`.hl`): a 3 px ring of `accent` that holds for 70 % of 2.6 s,
/// then fades out. It plays when [active] turns on and when the widget is built already active.
class CodHighlight extends StatefulWidget {
  const CodHighlight({super.key, required this.active, required this.radius, required this.child});

  final bool active;

  /// Corner radius of [child], which the ring follows.
  final double radius;
  final Widget child;

  @override
  State<CodHighlight> createState() => _CodHighlightState();
}

class _CodHighlightState extends State<CodHighlight> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    if (widget.active) _controller.forward();
  }

  @override
  void didUpdateWidget(CodHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final ring = context.cod.accent;
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        final fade = t <= 0.7 ? 0.0 : Curves.easeOut.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
        final showing = _controller.status == AnimationStatus.forward;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: showing ? [BoxShadow(color: ring.withValues(alpha: 1 - fade), spreadRadius: 3 * (1 - fade))] : null,
          ),
          child: child,
        );
      },
    );
  }
}
