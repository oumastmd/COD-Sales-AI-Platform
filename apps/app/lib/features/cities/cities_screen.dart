import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_state.dart';
import '../../core/bidi.dart';
import '../../core/formats.dart';
import '../../app/config.dart';
import '../../core/debouncer.dart';
import 'alt_name_sheet.dart';
import '../../data/models/city.dart';
import '../../data/models/escalation.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_highlight.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_list_state.dart';
import '../../ui/components/cod_states.dart';
import '../../ui/components/cod_switch.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/components/cod_wrap_row.dart';
import 'city_sheet.dart';

/// « Villes et livraison »: the only source of delivery fees the AI may quote.
class CitiesScreen extends ConsumerWidget {
  const CitiesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final cities = ref.watch(citiesProvider).value ?? const <City>[];
    final display = ref.watch(listDisplayProvider);
    final request = (ref.watch(escalationsProvider).value ?? const <Escalation>[]).where((e) => e.reason == EscalationReason.city).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navCities,
          actions: [
            CodButton(label: l.citiesAdd, icon: CodIcons.plus, size: CodButtonSize.small, onPressed: () => showCitySheet(context)),
          ],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (request != null) ...[_RequestCard(request: request), const SizedBox(height: CodSpace.space3)],
                  Text(l.citiesRule, style: CodText.bodySm.copyWith(color: c.textMuted)),
                  const SizedBox(height: CodSpace.space3),
                  switch (display) {
                    ListDisplay.loading => const Column(
                      spacing: CodSpace.space2,
                      children: [CodSkeleton(height: 72), CodSkeleton(height: 72), CodSkeleton(height: 72)],
                    ),
                    ListDisplay.error => CodEmptyState(
                      title: l.citiesLoadError,
                      action: CodButton(
                        label: l.actionRetry,
                        variant: CodButtonVariant.outline,
                        onPressed: () => ref.read(listDisplayProvider.notifier).set(ListDisplay.normal),
                      ),
                    ),
                    ListDisplay.empty => CodEmptyState(title: l.citiesEmptyTitle, message: l.citiesEmptyHint),
                    ListDisplay.normal when cities.isEmpty => CodEmptyState(title: l.citiesEmptyTitle, message: l.citiesEmptyHint),
                    ListDisplay.normal => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CodList(children: [for (final city in cities) _CityRow(key: ValueKey(city.name), city: city)]),
                        const SizedBox(height: CodSpace.space2),
                        Text(l.citiesCaption, style: CodText.caption.copyWith(color: c.textMuted)),
                      ],
                    ),
                  },
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// « Tiznit demandée par Imane R. »: a customer asked for a city that is not in the table; adding it answers her.
class _RequestCard extends ConsumerWidget {
  const _RequestCard({required this.request});

  final Escalation request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final conversation = ref.watch(conversationsByIdProvider)[request.conversationId];
    // The prototype falls back on customer k3 when the conversation is not found.
    final customer = ref.watch(customersByIdProvider)[conversation?.customerId ?? 'k3'];
    final city = request.city ?? '';
    return Container(
      padding: const EdgeInsets.all(CodSpace.space4),
      decoration: BoxDecoration(color: c.infoSoft, borderRadius: BorderRadius.circular(CodSpace.radiusLg), border: Border.all(color: Colors.transparent)),
      child: Row(
        spacing: CodSpace.space3,
        children: [
          CodIcon(CodIcons.city, color: c.info),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.citiesRequestTitle(city, customer?.shortName ?? ''), style: CodText.label.copyWith(color: c.text)),
                Text(l.citiesRequestSub, style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          CodButton(
            label: l.citiesAdd,
            size: CodButtonSize.small,
            onPressed: () => showCitySheet(context, name: city, alts: city.toLowerCase(), fee: '25'),
          ),
        ],
      ),
    );
  }
}

/// A city (`li`): its name and spellings, its fee (editable), its delay, and whether it is served.
class _CityRow extends ConsumerStatefulWidget {
  const _CityRow({super.key, required this.city});

  final City city;

  @override
  ConsumerState<_CityRow> createState() => _CityRowState();
}

class _CityRowState extends ConsumerState<_CityRow> {
  final _fee = Debouncer();

  City get city => widget.city;

  static TextStyle _tagStyle() => CodText.labelSm.copyWith(letterSpacing: 0);

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final delay = deliveryLabel(city.deliveryHours);

    final name = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: CodSpace.space1,
      children: [
        Flexible(child: Text(city.name, style: CodText.label.copyWith(color: c.text))),
        if (city.isNew) CodTag(label: l.citiesNewTag, tone: CodTagTone.success),
      ],
    );
    final spellings = Wrap(
      spacing: CodSpace.space1,
      runSpacing: CodSpace.space1,
      children: [
        for (final alt in city.altNames)
          Directionality(textDirection: autoDirection(alt, fallback: Directionality.of(context)), child: CodTag(label: alt)),
        // Not in the guided demo: the prototype has no such button.
        if (ref.watch(appConfigProvider).isLive)
          CodButton(label: l.citiesAddAlt, variant: CodButtonVariant.ghost, size: CodButtonSize.small, onPressed: () => showAltNameSheet(context, city.name)),
      ],
    );
    final delayWidth = TextPainter(
      text: TextSpan(text: delay, style: _tagStyle()),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();

    return CodHighlight(
      active: city.isNew,
      radius: 0,
      child: CodRowBox(
        child: CodWrapRow(
          gap: CodSpace.space3,
          parts: [
            CodWrapPart(
              grows: true,
              width: 140,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  name,
                  const SizedBox(height: CodSpace.space1),
                  spellings,
                ],
              ),
            ),
            CodWrapPart(
              width: 104,
              child: SizedBox(
                width: 104,
                child: CodTextField(
                  key: ValueKey('${city.name}-fee'),
                  semanticLabel: l.citiesFeeLabel(city.name),
                  initialValue: '${city.fee}',
                  suffix: l.unitDh,
                  height: 44,
                  keyboardType: TextInputType.number,
                  onChanged: (text) {
                    // A cleared field is the seller about to type another fee: writing 0 would give free delivery to the whole city.
                    final fee = int.tryParse(text.trim());
                    if (fee == null || fee < 0) return;
                    final repository = ref.read(cityRepositoryProvider);
                    _fee.run(() => repository.setFee(city.name, fee));
                  },
                ),
              ),
            ),
            CodWrapPart(
              width: 48 > delayWidth.width + 16 ? 48 : delayWidth.width + 16,
              child: CodTag(label: delay, minWidth: 48),
            ),
            CodWrapPart(
              width: CodProto.switchW,
              child: CodSwitch(
                value: city.served,
                semanticLabel: l.citiesServedLabel(city.name),
                onChanged: (served) {
                  ref.read(cityRepositoryProvider).setServed(city.name, served);
                  ref.read(codToastProvider.notifier).show(CodToastData(served ? l.toastCityOn(city.name) : l.toastCityOff(city.name)));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
