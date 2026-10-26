import 'package:flutter/material.dart';

import '../../theme/cod_tokens.dart';

/// The AI status dot (`pulse`): `ai` with a breathing ring while it answers, still `danger` when paused.
class CodPulse extends StatefulWidget {
  const CodPulse({super.key, this.paused = false});

  final bool paused;

  @override
  State<CodPulse> createState() => _CodPulseState();
}

class _CodPulseState extends State<CodPulse> with SingleTickerProviderStateMixin {
  late final _ring = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(CodPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final still = widget.paused || MediaQuery.of(context).disableAnimations;
    if (still) {
      _ring.stop();
      _ring.value = 0;
    } else if (!_ring.isAnimating) {
      _ring.repeat();
    }
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final color = widget.paused ? c.danger : c.ai;
    return SizedBox(
      width: 8,
      height: 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: const SizedBox.expand(),
          ),
          if (!widget.paused)
            AnimatedBuilder(
              animation: _ring,
              builder: (context, _) {
                final t = Curves.easeOut.transform(_ring.value);
                return PositionedDirectional(
                  start: -4,
                  top: -4,
                  end: -4,
                  bottom: -4,
                  child: Opacity(
                    opacity: _ring.isAnimating ? 0.7 * (1 - t) : 0,
                    child: Transform.scale(
                      scale: 0.6 + 1.1 * t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: color, width: 2),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
