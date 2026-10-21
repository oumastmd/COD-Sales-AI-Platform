import 'package:flutter/material.dart';

import '../../theme/cod_tokens.dart';

/// Three blinking dots (`typing`): the AI is writing.
class CodTypingDots extends StatefulWidget {
  const CodTypingDots({super.key, required this.semanticLabel});

  final String semanticLabel;

  @override
  State<CodTypingDots> createState() => _CodTypingDotsState();
}

class _CodTypingDotsState extends State<CodTypingDots> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// `blink`: 0.25 at the ends, 1 at 40 % of the cycle, each dot 0.2 s behind the previous one.
  double _opacity(double t) {
    if (t < 0.4) return 0.25 + 0.75 * (t / 0.4);
    if (t < 0.8) return 1 - 0.75 * ((t - 0.4) / 0.4);
    return 0.25;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Semantics(
      label: widget.semanticLabel,
      liveRegion: true,
      child: ExcludeSemantics(
        child: SizedBox(
          height: 24,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Opacity(
                    opacity: _opacity(((_controller.value - i * 0.2 / 1.2) % 1 + 1) % 1),
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: c.ai, shape: BoxShape.circle),
                      child: const SizedBox(width: 6, height: 6),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
