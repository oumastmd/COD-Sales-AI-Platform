import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

/// Page dots (`dots`): the current page is a 20 px pill in the brand colour, the others 8 px dots.
class CodPageDots extends StatelessWidget {
  const CodPageDots({super.key, required this.count, required this.current, this.mainAxisAlignment = MainAxisAlignment.start});

  final int count;
  final int current;
  final MainAxisAlignment mainAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: mainAxisAlignment,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: CodMotion.of(context, CodMotion.durationFast),
              width: i == current ? 20 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? c.brandPrimary : c.border,
                borderRadius: BorderRadius.circular(CodSpace.radiusFull),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
