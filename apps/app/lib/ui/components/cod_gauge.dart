import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

/// Budget gauge (`gauge`): 10 px track, coloured fill, and a tick at the alert threshold.
class CodGauge extends StatelessWidget {
  const CodGauge({super.key, required this.value, required this.color, this.marker = 0.8, this.height = 10, this.semanticLabel});

  /// Filled share, 0 to 1 (clamped).
  final double value;
  final Color color;

  /// Position of the alert tick, 0 to 1; none when null (the bars that split a cost).
  final double? marker;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: LayoutBuilder(
            builder: (context, constraints) => Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodSpace.radiusFull)),
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: constraints.maxWidth * value.clamp(0, 1),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(CodSpace.radiusFull)),
                  ),
                ),
                if (marker != null)
                  PositionedDirectional(
                    start: constraints.maxWidth * marker!,
                    top: -4,
                    bottom: -4,
                    width: 2,
                    child: ColoredBox(color: c.text),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
