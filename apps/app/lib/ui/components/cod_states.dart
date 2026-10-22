import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/display_text.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';
import 'cod_illustration.dart';

/// Loading placeholder shaped like the final content (`skel`); the shimmer stops with « reduce motion ».
class CodSkeleton extends StatefulWidget {
  const CodSkeleton({super.key, this.width, this.height = 16, this.circle = false});

  final double? width;
  final double height;
  final bool circle;

  @override
  State<CodSkeleton> createState() => _CodSkeletonState();
}

class _CodSkeletonState extends State<CodSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.stop();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: Container(
        width: widget.width,
        height: widget.height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          borderRadius: widget.circle ? null : BorderRadius.circular(CodProto.skeletonRadius),
          shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
        ),
        child: reduced
            ? null
            : AnimatedBuilder(
                animation: _shimmer,
                builder: (context, _) => FractionalTranslation(
                  translation: Offset(_shimmer.value * 2 - 1, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [c.surfaceHover.withValues(alpha: 0), c.surfaceHover, c.surfaceHover.withValues(alpha: 0)]),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
      ),
    );
  }
}

/// Empty or error state (`empty`): icon (prototype) or illustration (design system), a title, one sentence,
/// at most one action. Errors say what happened and what is kept, then offer « Réessayer ».
class CodEmptyState extends StatelessWidget {
  const CodEmptyState({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.illustration,
    this.action,
    this.error = false,
    this.iconColor,
  });

  final String title;
  final String? message;
  final CodIcons? icon;
  final CodIllustrations? illustration;
  final Widget? action;

  /// Draws the icon in `danger`.
  final bool error;

  /// Colour of the icon in place of the muted one (the green check of an empty queue).
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space6, vertical: CodSpace.space10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null) CodIllustration(illustration!),
          if (illustration == null && icon != null) CodIcon(icon!, size: CodSize.iconLg, color: iconColor ?? (error ? c.danger : c.textMuted)),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center, style: context.display(CodText.titleSm).copyWith(color: c.text)),
          if (message != null) ...[
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(message!, textAlign: TextAlign.center, style: CodText.bodySm.copyWith(color: c.textMuted)),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    );
  }
}

/// Loading spinner (`cod-spinner`): 18 px ring, 2 px stroke, one quarter open, 700 ms per turn.
class CodSpinner extends StatefulWidget {
  const CodSpinner({super.key, this.color, this.size = 18});

  final Color? color;
  final double size;

  @override
  State<CodSpinner> createState() => _CodSpinnerState();
}

class _CodSpinnerState extends State<CodSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.stop();
    } else if (!_turn.isAnimating) {
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _turn,
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _ArcPainter(widget.color ?? context.cod.brandSecondary),
        ),
      );
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 1.5,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.color != color;
}
