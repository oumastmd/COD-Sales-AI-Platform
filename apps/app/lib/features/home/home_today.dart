import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/navigation.dart';
import '../../app/screens.dart';
import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/models/stats.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_gauge.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_sparkline.dart';
import 'home_state.dart';

/// Signed whole number with the typographic minus: `+3`, `−4`.
String signed(num value) => value < 0 ? '−${value.abs()}' : '+$value';

/// « Aujourd’hui », « Coût du jour » and « Raccourcis »: the right column on desktop.
class HomeTodaySection extends ConsumerWidget {
  const HomeTodaySection({super.key, required this.home});

  final HomeState home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final stats = home.stats;
    final trend = home.ledger.days.sublist(home.ledger.days.length - 14);
    List<num> series(num Function(DayStats d) pick) => [for (final d in trend) pick(d)];
    final tiles = [
      _Kpi(
        label: l.homeKpiOrders,
        value: '${home.ordersToday}',
        delta: l.homeDeltaVsYesterday(signed(stats.ordersDeltaVsYesterday)),
        trend: series((d) => d.orders),
      ),
      _Kpi(
        label: l.homeKpiRevenue,
        value: dh(home.revenueToday),
        delta: l.valuePercent(signed(stats.revenueToday.delta)),
        trend: series((d) => d.conversations),
      ),
      _Kpi(
        label: l.homeKpiFirstReply,
        value: l.valueSeconds('${stats.firstResponseSeconds.value}'),
        delta: l.valueSeconds(signed(stats.firstResponseSeconds.delta)),
        trend: series((d) => d.firstResponseSeconds),
      ),
      _Kpi(
        label: l.homeKpiAiHandled,
        value: l.valuePercent('${stats.aiHandledPercent.value}'),
        delta: l.valuePoints(signed(stats.aiHandledPercent.delta)),
        trend: series((d) => d.autoPercent),
      ),
    ];
    final over = home.budgetShare >= stats.budgetAlertPercent / 100;
    final freeShare = l.valuePercent('${stats.freeSharePercent}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodSectionHeader(
          title: l.homeToday,
          trailing: CodButton(
            label: l.homeStats,
            size: CodButtonSize.small,
            variant: CodButtonVariant.ghost,
            onPressed: () => context.openScreen(AppScreen.stats),
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[0]),
              const SizedBox(width: CodSpace.space3),
              Expanded(child: tiles[1]),
            ],
          ),
        ),
        const SizedBox(height: CodSpace.space3),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[2]),
              const SizedBox(width: CodSpace.space3),
              Expanded(child: tiles[3]),
            ],
          ),
        ),
        const SizedBox(height: CodSpace.space3),
        CodCard(
          onTap: () => context.openScreen(AppScreen.costs),
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: CodOverline(l.homeDayCost)),
                  CodTag(label: context.ltrIn(l.homeFreeShare(freeShare), freeShare), tone: CodTagTone.whatsapp),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(context.ltr(dh2(home.dayCost)), style: CodText.kpi.copyWith(color: c.text)),
                  const SizedBox(width: CodSpace.space2),
                  Flexible(
                    child: Text(l.homePerOrder(dh2(home.costPerOrder)), style: CodText.bodySm.copyWith(color: c.textMuted)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CodGauge(value: home.budgetShare, color: over ? c.warning : c.ai, marker: stats.budgetAlertPercent / 100),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.homeMonthSoFar(dh(home.monthCost.round()), dh(stats.monthlyBudget)),
                      style: CodText.caption.copyWith(color: c.textMuted),
                    ),
                  ),
                  Text(l.homeBudgetAlert(stats.budgetAlertPercent), style: CodText.caption.copyWith(color: c.textMuted)),
                ],
              ),
            ],
          ),
        ),
        CodSectionHeader(title: l.homeShortcuts),
        CodList(
          children: [
            CodListRow(
              onTap: () => context.openScreen(AppScreen.sandbox),
              leading: CodIcon(CodIcons.flask, color: c.text),
              trailing: CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
              child: Text(l.homeShortcutSandbox, style: CodText.label.copyWith(color: c.text)),
            ),
            CodListRow(
              onTap: () => context.openScreen(AppScreen.learned),
              leading: CodIcon(CodIcons.book, color: c.text),
              trailing: CodBadge(count: home.learnedCount, variant: CodBadgeVariant.neutral),
              child: Text(l.navLearned, style: CodText.label.copyWith(color: c.text)),
            ),
            CodListRow(
              onTap: () => context.openTab(AppScreen.lock),
              leading: CodIcon(CodIcons.lock, color: c.text),
              trailing: CodIcon(CodIcons.chevronRight, size: CodSize.iconSm, color: c.textMuted),
              child: Text(l.homeShortcutLock, style: CodText.label.copyWith(color: c.text)),
            ),
          ],
        ),
      ],
    );
  }
}

/// KPI tile (`KpiTile`): label, value, change and sparkline; opens the statistics.
class _Kpi extends StatelessWidget {
  const _Kpi({required this.label, required this.value, required this.delta, required this.trend});

  final String label;
  final String value;
  final String delta;
  final List<num> trend;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodCard(
      onTap: () => context.openScreen(AppScreen.stats),
      semanticLabel: '$label, $value, $delta',
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: 14),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CodOverline(label),
            const SizedBox(height: CodSpace.space1),
            Text(context.ltr(value), style: CodText.kpi.copyWith(color: c.text)),
            const SizedBox(height: CodSpace.space1),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.ltr(delta),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CodText.caption.copyWith(color: c.success),
                  ),
                ),
                CodSparkline(values: trend, color: c.chart1),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
