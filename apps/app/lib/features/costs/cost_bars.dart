import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/formats.dart';
import '../../data/models/stats.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_pressable.dart';

/// The cost of each of the 30 days as a stack: the AI at the bottom, WhatsApp above (`bars`). Tapping a bar selects its
/// day; the bars rise from the bottom when the chart appears.
class CostBars extends StatelessWidget {
  const CostBars({super.key, required this.days, required this.selected, required this.onSelect});

  final List<DayStats> days;
  final int selected;
  final ValueChanged<int> onSelect;

  /// The tallest bar is 140 px of the 150 px the chart has.
  static const _tallest = 140.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final tallest = days.fold(0.0, (most, d) => math.max(most, d.total));
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l.costsChartLabel,
      child: SizedBox(
        height: 150,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 3,
          children: [
            for (final (i, day) in days.indexed)
              Expanded(
                child: CodPressable(
                  onTap: () => onSelect(i),
                  semanticLabel: l.costsBarLabel(dayMonth(day.date), dh2(day.total)),
                  borderRadius: BorderRadius.circular(3),
                  scaleOnPress: false,
                  builder: (context, state) => DecoratedBox(
                    decoration: BoxDecoration(color: i == selected ? c.brandPrimarySoft : null, borderRadius: BorderRadius.circular(3)),
                    child: _Rise(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: (day.whatsappCost / tallest * _tallest).roundToDouble(),
                            decoration: BoxDecoration(color: c.chart2, borderRadius: const BorderRadius.vertical(top: Radius.circular(3))),
                          ),
                          Container(height: (day.aiCost / tallest * _tallest).roundToDouble(), color: c.chart1),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A bar grows from its foot (`grow`, 480 ms); nothing moves when animations are reduced.
class _Rise extends StatelessWidget {
  const _Rise({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 480),
      curve: const Cubic(0.05, 0.7, 0.1, 1),
      child: child,
      builder: (context, t, child) => Align(alignment: Alignment.bottomCenter, heightFactor: 1, child: Transform.scale(scaleY: t, alignment: Alignment.bottomCenter, child: child)),
    );
  }
}
