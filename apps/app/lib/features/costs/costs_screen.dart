import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/navigation.dart';
import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../data/models/conversation.dart';
import '../../data/models/stats.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_gauge.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/components/cod_section_header.dart';
import 'cost_bars.dart';
import 'costs_state.dart';

/// « Coûts »: what the month has cost against the budget, day by day, where it comes from, how much of it WhatsApp gives
/// for free and which conversations cost the most.
class CostsScreen extends ConsumerWidget {
  const CostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ledger = ref.watch(costsProvider).value;
    final stats = ref.watch(shopStatsProvider).value;
    if (ledger == null || stats == null) return const SizedBox.shrink();
    final summary = CostsSummary.of(ledger, stats);
    final desktop = context.isDesktop;

    final left = <Widget>[
      _MonthCard(summary: summary, today: ledger.today.date),
      const SizedBox(height: CodSpace.space3),
      _Tiles(summary: summary, goal: stats.costPerOrderGoal),
      const SizedBox(height: CodSpace.space3),
      _ChartCard(days: ledger.days),
    ];
    final right = <Widget>[
      _SplitCard(summary: summary),
      const SizedBox(height: CodSpace.space3),
      _FreeCard(freePercent: stats.freeSharePercent),
      const SizedBox(height: CodSpace.space3),
      const _TipsCard(),
      const SizedBox(height: CodSpace.space3),
      const _TopCard(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(title: l.navCosts),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: desktop ? 880 : double.infinity),
              // `hgrid`: two columns at 1.5 to 1 on a wide window; on a narrow one they follow each other with no space between.
              child: desktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 28,
                      children: [
                        Expanded(flex: 3, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: left)),
                        Expanded(flex: 2, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: right)),
                      ],
                    )
                  : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...left, ...right]),
            ),
          ),
        ),
      ],
    );
  }
}

/// A card titled by an `lbl`, its rows 12 px apart.
class _Titled extends StatelessWidget {
  const _Titled({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CodCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: CodSpace.space3,
      children: [
        Text(title, style: CodText.label.copyWith(color: context.cod.text)),
        ...children,
      ],
    ),
  );
}

/// The month against the budget, with the tick of the alert and the projection.
class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.summary, required this.today});

  final CostsSummary summary;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final month = DateFormat.MMMM(textLocale).format(today);
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          CodOverline(l.costsMonth(month)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: CodSpace.space2,
            children: [
              Text(context.ltr(dh(summary.month.round())), softWrap: false, style: CodText.kpi.copyWith(color: c.text)),
              Flexible(child: Text(l.costsBudget(dh(summary.budget)), style: CodText.bodySm.copyWith(color: c.textMuted))),
            ],
          ),
          CodGauge(value: summary.percent / 100, color: summary.alerting ? c.warning : c.ai, marker: summary.alertPercent / 100),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: CodSpace.space3,
            children: [
              Flexible(
                child: Text(context.ltrIn(l.costsOfBudget('${summary.percent}'), '${summary.percent}$nbsp%'), style: CodText.caption.copyWith(color: c.textMuted)),
              ),
              Flexible(child: Text(l.costsAlertAt('${summary.alertPercent}'), style: CodText.caption.copyWith(color: c.textMuted))),
            ],
          ),
          Text(
            (summary.projectionWithinBudget ? l.costsProjectionUnder : l.costsProjectionOver)(month, dh(summary.projection)),
            style: CodText.bodySm.copyWith(color: c.text),
          ),
        ],
      ),
    );
  }
}

/// A figure with its label and a line under it (`tile`).
class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.note});

  final String label;
  final String value;
  final String note;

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
          CodOverline(label),
          Text(context.ltr(value), style: CodText.kpi.copyWith(color: c.text)),
          Text(note, style: CodText.caption.copyWith(color: c.textMuted)),
        ],
      ),
    );
  }
}

/// The cost of an order and of a conversation.
class _Tiles extends StatelessWidget {
  const _Tiles({required this.summary, required this.goal});

  final CostsSummary summary;
  final int goal;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Expanded(child: _Tile(label: l.costsPerOrder, value: dh2(summary.perOrder), note: l.costsGoal(dh(goal)))),
          Expanded(
            child: _Tile(label: l.costsPerConversation, value: dh2(summary.perConversation), note: l.costsConversations(fmtNum(summary.conversations))),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

/// The 30 days as bars, the legend, the first and last date and the figures of the day picked.
class _ChartCard extends ConsumerWidget {
  const _ChartCard({required this.days});

  final List<DayStats> days;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final selected = ref.watch(selectedCostDayProvider).clamp(0, days.length - 1);
    final day = days[selected];
    final muted = CodText.caption.copyWith(color: c.textMuted);
    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: CodSpace.space3,
            children: [
              Flexible(child: Text(l.costsLastDays, style: CodText.label.copyWith(color: c.text))),
              Row(
                spacing: CodSpace.space3,
                children: [
                  Row(spacing: 4, children: [_Dot(color: c.chart1), Text(l.whoAi, style: CodText.caption.copyWith(color: c.text))]),
                  Row(spacing: 4, children: [_Dot(color: c.chart2), Text(l.costsLegendWhatsapp, style: CodText.caption.copyWith(color: c.text))]),
                ],
              ),
            ],
          ),
          CostBars(days: days, selected: selected, onSelect: ref.read(selectedCostDayProvider.notifier).set),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text(dayMonth(days.first.date), style: muted), Text(dayMonth(days.last.date), style: muted)],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: CodSpace.space3, vertical: 10),
            decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodSpace.radiusMd + 2)),
            child: Row(
              spacing: CodSpace.space3,
              children: [
                Text(context.ltr(dayMonth(day.date)), style: CodText.label.copyWith(color: c.text, fontFeatures: const [FontFeature.tabularFigures()])),
                Expanded(
                  child: Text(
                    l.costsDayDetail(day.orders, day.conversations, day.freePercent),
                    style: CodText.bodySm.copyWith(color: c.text),
                  ),
                ),
                Text(
                  context.ltr(dh2(day.total)),
                  style: CodText.body.copyWith(fontWeight: FontWeight.w600, color: c.text, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where the cost comes from: WhatsApp, the AI, the hosting, each against the whole month.
class _SplitCard extends StatelessWidget {
  const _SplitCard({required this.summary});

  final CostsSummary summary;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final parts = [
      (l.costsSplitWhatsapp, summary.whatsapp, c.chart2),
      (l.costsSplitAi, summary.ai, c.chart1),
      (l.costsSplitHosting, summary.hosting, c.chart5),
    ];
    return _Titled(
      title: l.costsSplitTitle,
      children: [
        for (final (label, amount, color) in parts)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: CodSpace.space1,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                spacing: CodSpace.space3,
                children: [
                  Flexible(child: Text(label, style: CodText.bodySm.copyWith(color: c.text))),
                  Text(
                    context.ltr(dh(amount.round())),
                    style: CodText.bodySm.copyWith(fontWeight: FontWeight.w600, color: c.text, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ],
              ),
              CodGauge(value: summary.share(amount) / 100, color: color, marker: null, height: 8),
            ],
          ),
      ],
    );
  }
}

/// How much of the traffic WhatsApp does not charge, and why.
class _FreeCard extends StatelessWidget {
  const _FreeCard({required this.freePercent});

  final int freePercent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return _Titled(
      title: l.costsFreeTitle,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(CodSpace.radiusFull),
          child: SizedBox(
            height: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: freePercent, child: ColoredBox(color: c.whatsapp)),
                Expanded(flex: 100 - freePercent, child: ColoredBox(color: c.chart5)),
              ],
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: CodSpace.space3,
          children: [
            Flexible(
              child: Text(
                context.ltrIn(l.costsFreeShare(freePercent), '$freePercent$nbsp%'),
                style: CodText.bodySm.copyWith(color: c.whatsappInk, fontWeight: FontWeight.w600),
              ),
            ),
            Flexible(
              child: Text(
                context.ltrIn(l.costsPaidShare(100 - freePercent), '${100 - freePercent}$nbsp%'),
                style: CodText.bodySm.copyWith(color: c.textMuted),
              ),
            ),
          ],
        ),
        Text(l.costsFreeExplain, style: CodText.bodySm.copyWith(color: c.textMuted)),
      ],
    );
  }
}

/// Three ways to spend less.
class _TipsCard extends StatelessWidget {
  const _TipsCard();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return _Titled(
      title: l.costsTipsTitle,
      children: [
        for (final tip in [l.costsTipAds, l.costsTipBatch, l.costsTipConfirm])
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: CodSpace.space2,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: CodIcon(CodIcons.check, size: CodSize.iconSm, color: c.success),
              ),
              Expanded(child: Text(tip, style: CodText.bodySm.copyWith(color: c.text))),
            ],
          ),
      ],
    );
  }
}

/// The three conversations that cost the most outside a free window; each opens.
class _TopCard extends ConsumerWidget {
  const _TopCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final customers = ref.watch(customersByIdProvider);
    final paid = [for (final conv in ref.watch(conversationsProvider).value ?? const <Conversation>[]) if (conv.freeUntil == null) conv]
      ..sort((a, b) => b.cost.compareTo(a.cost));
    final top = paid.take(3).toList();
    return CodCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(CodSpace.space4, 14, CodSpace.space4, 6),
            child: Text(l.costsTopTitle, style: CodText.label.copyWith(color: c.text)),
          ),
          for (final (i, conv) in top.indexed)
            CodListScope(
              hasDivider: i < top.length - 1,
              child: CodPressable(
                onTap: () => context.openConversation(conv.id),
                isButton: true,
                builder: (context, state) => CodRowBox(
                  color: state.hovered ? c.surfaceHover : null,
                  child: Row(
                    spacing: CodSpace.space3,
                    children: [
                      Expanded(
                        child: Text(
                          '${customers[conv.customerId]?.shortName ?? ''} · ${customers[conv.customerId]?.city ?? ''}',
                          style: CodText.bodySm.copyWith(color: c.text),
                        ),
                      ),
                      // At its natural width unless the row is very narrow: then it shortens, the name keeps room.
                      ConstrainedBox(constraints: const BoxConstraints(maxWidth: 150), child: CodTag(label: l.costsOutsideFree)),
                      Text(
                        context.ltr(dh2(conv.cost)),
                        style: CodText.bodySm.copyWith(fontWeight: FontWeight.w600, color: c.text, fontFeatures: const [FontFeature.tabularFigures()]),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
