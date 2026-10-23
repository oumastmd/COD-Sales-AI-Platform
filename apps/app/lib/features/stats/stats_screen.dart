import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/models/stats.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_sparkline.dart';
import '../costs/costs_state.dart';
import '../home/home_today.dart' show signed;
import 'stats_lines.dart';
import 'stats_state.dart';

/// One headline figure of « Statistiques »: its label, value, change, and the curve behind it.
class _Figure {
  const _Figure({required this.label, required this.value, required this.delta, required this.good, required this.trend, required this.color});

  final String label;
  final String value;
  final String delta;

  /// The change is welcome: green, otherwise red.
  final bool good;
  final List<num> trend;
  final Color color;
}

/// « Statistiques »: eight figures with their curves over 7 or 30 days, the conversations and orders day by day, and how
/// the AI did this week.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final ledger = ref.watch(costsProvider).value;
    final stats = ref.watch(shopStatsProvider).value;
    if (ledger == null || stats == null) return const SizedBox.shrink();
    final period = ref.watch(statsPeriodProvider);
    final days = ledger.days.sublist(ledger.days.length - period);
    final summary = CostsSummary.of(ledger, stats);
    final questions = ref.watch(escalationsProvider).value?.length ?? 0;
    final learned = ref.watch(learnedProvider).value?.length ?? 0;
    final desktop = context.isDesktop;

    List<num> trend(num Function(DayStats d) pick) => [for (final d in days) pick(d)];
    String points(num delta) => delta.abs() == 1 ? l.valuePoint(signed(delta)) : l.valuePoints(signed(delta));
    final figures = [
      _Figure(
        label: l.statsKpiFirstReply,
        value: l.valueSeconds('${stats.firstResponseSeconds.value}'),
        delta: l.valueSeconds(signed(stats.firstResponseSeconds.delta)),
        good: stats.firstResponseSeconds.delta <= 0,
        trend: trend((d) => d.firstResponseSeconds),
        color: c.chart1,
      ),
      _Figure(
        label: l.statsKpiAiAlone,
        value: l.valuePercent('${stats.aiHandledPercent.value}'),
        delta: points(stats.aiHandledPercent.delta),
        good: stats.aiHandledPercent.delta >= 0,
        trend: trend((d) => d.autoPercent),
        color: c.chart3,
      ),
      _Figure(
        label: l.statsKpiConversion,
        value: l.valuePercent('${stats.conversionPercent.value}'),
        delta: points(stats.conversionPercent.delta),
        good: stats.conversionPercent.delta >= 0,
        trend: trend((d) => d.orders / d.conversations),
        color: c.chart1,
      ),
      _Figure(
        label: l.statsKpiConfirmation,
        value: l.valuePercent('${stats.confirmationPercent.value}'),
        delta: points(stats.confirmationPercent.delta),
        good: stats.confirmationPercent.delta >= 0,
        trend: trend((d) => d.orders),
        color: c.chart3,
      ),
      _Figure(
        label: l.statsKpiDelivery,
        value: l.valuePercent('${stats.deliveryPercent.value}'),
        delta: points(stats.deliveryPercent.delta),
        good: stats.deliveryPercent.delta >= 0,
        trend: trend((d) => d.conversations),
        color: c.chart2,
      ),
      _Figure(
        label: l.statsKpiReturns,
        value: l.valuePercent('${stats.returnPercent.value}'),
        delta: points(stats.returnPercent.delta),
        good: stats.returnPercent.delta <= 0,
        trend: trend((d) => d.freePercent),
        color: c.chart4,
      ),
      _Figure(
        label: l.statsKpiCostPerOrder,
        value: dh2(summary.perOrder),
        delta: l.statsGoalBelow(dh(stats.costPerOrderGoal)),
        good: summary.perOrder < stats.costPerOrderGoal,
        trend: trend((d) => d.total / d.orders),
        color: c.chart5,
      ),
      _Figure(
        label: l.statsKpiConversations,
        value: fmtNum(days.fold(0, (sum, d) => sum + d.conversations)),
        delta: l.valuePercent(signed(stats.conversationsDeltaPercent)),
        good: stats.conversationsDeltaPercent >= 0,
        trend: trend((d) => d.conversations),
        color: c.chart1,
      ),
    ];

    final columns = desktop ? 4 : 2;
    final quality = [
      (l.statsQualityQuestions, '${stats.questionsAskedBefore + questions}', CodIcons.bell, c.warning, c.warningSoft),
      (l.statsQualityBlocked, '${stats.blockedThisWeek}', CodIcons.shield, c.danger, c.dangerSoft),
      (l.statsQualityLearned, '$learned', CodIcons.book, c.ai, c.aiSoft),
      (l.statsQualityVoice, '${stats.voiceNotesTranscribed}', CodIcons.doc, c.info, c.infoSoft),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navStats),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: CodSegmented<int>(
                        segments: [CodSegment(value: 7, label: l.statsPeriod7), CodSegment(value: 30, label: l.statsPeriod30)],
                        selected: period,
                        onChanged: ref.read(statsPeriodProvider.notifier).set,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var start = 0; start < figures.length; start += columns) ...[
                    if (start > 0) const SizedBox(height: CodSpace.space3),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: CodSpace.space3,
                        children: [for (final figure in figures.skip(start).take(columns)) Expanded(child: _FigureTile(figure: figure))],
                      ),
                    ),
                  ],
                  const SizedBox(height: CodSpace.space3),
                  CodCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CodSpace.space3,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: CodSpace.space3,
                          // `gap: 12px` of `.row` also separates the wrapped lines.
                          runSpacing: CodSpace.space3,
                          children: [
                            Text(l.statsChartTitle, style: CodText.label.copyWith(color: c.text)),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: CodSpace.space3,
                              children: [
                                _Legend(color: c.chart1, label: l.statsLegendConversations),
                                _Legend(color: c.chart2, label: l.statsLegendOrders),
                              ],
                            ),
                          ],
                        ),
                        StatsLines(shown: days, all: ledger.days, semanticLabel: l.statsChartLabel),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(dayMonth(days.first.date), style: CodText.caption.copyWith(color: c.textMuted)),
                            Text(dayMonth(days.last.date), style: CodText.caption.copyWith(color: c.textMuted)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: CodSpace.space3),
                  CodCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: CodSpace.space3,
                      children: [
                        Text(l.statsQualityTitle, style: CodText.label.copyWith(color: c.text)),
                        for (final (label, value, icon, fg, bg) in quality)
                          Row(
                            spacing: CodSpace.space3,
                            children: [
                              CodIconAvatar(icon: icon, fg: fg, bg: bg, size: 32),
                              Expanded(child: Text(label, style: CodText.bodySm.copyWith(color: c.text))),
                              Text(context.ltr(value), style: CodText.label.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()])),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      Text(label, style: CodText.caption.copyWith(color: context.cod.text)),
    ],
  );
}

class _FigureTile extends StatelessWidget {
  const _FigureTile({required this.figure});

  final _Figure figure;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodCard(
      flat: true,
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: CodSpace.space1,
        children: [
          CodOverline(figure.label),
          Text(context.ltr(figure.value), style: CodText.kpi.copyWith(color: c.text)),
          Row(
            spacing: CodSpace.space2,
            children: [
              Expanded(
                child: Text(
                  context.ltr(figure.delta),
                  style: CodText.caption.copyWith(color: figure.good ? c.success : c.danger),
                ),
              ),
              CodSparkline(values: figure.trend, color: figure.color, width: 72, height: 22),
            ],
          ),
        ],
      ),
    );
  }
}
