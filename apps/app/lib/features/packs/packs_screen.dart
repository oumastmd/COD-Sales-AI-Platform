import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/offer.dart';
import '../../data/providers.dart';
import '../../data/repositories/catalog_repository.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_app_bar.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_icon_avatar.dart';
import '../../ui/components/cod_list.dart';
import '../../ui/components/cod_photo.dart';
import '../../ui/components/cod_section_header.dart';
import '../../ui/components/cod_switch.dart';
import '../../ui/components/cod_toast.dart';
import '../../ui/labels/event_labels.dart';
import 'offer_sheet.dart';
import 'pack_sheet.dart';

/// « Packs et offres »: the fixed-price parures, and the offers the AI proposes during their dates.
class PacksScreen extends ConsumerWidget {
  const PacksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final packs = ref.watch(packsProvider).value ?? const <Pack>[];
    final offers = ref.watch(offersProvider).value ?? const <Offer>[];
    final now = ref.watch(clockProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodAppBar(
          title: l.navPacks,
          actions: [
            CodButton(label: l.packsCreateOffer, icon: CodIcons.plus, size: CodButtonSize.small, onPressed: () => showOfferSheet(context)),
          ],
        ),
        Expanded(
          child: CodBody(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: context.isDesktop ? 880 : double.infinity),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CodSectionHeader(
                    title: l.packsSectionPacks,
                    top: CodSpace.space1,
                    bottom: 6,
                    trailing: CodButton(
                      label: l.packsCreatePack,
                      icon: CodIcons.plus,
                      size: CodButtonSize.small,
                      variant: CodButtonVariant.outline,
                      onPressed: () => showPackSheet(context),
                    ),
                  ),
                  Text(l.packsFixedPrices, style: CodText.caption.copyWith(color: c.textMuted)),
                  const SizedBox(height: 10),
                  for (final (i, pack) in packs.indexed) ...[
                    if (i > 0) const SizedBox(height: CodSpace.space3),
                    _PackCard(pack: pack, featured: i == 0 || pack.isNew),
                  ],
                  CodSectionHeader(
                    title: l.packsSectionOffers,
                    trailing: Text(l.packsOffersHint, style: CodText.caption.copyWith(color: c.textMuted)),
                  ),
                  CodList(children: [for (final offer in offers) _OfferRow(key: ValueKey(offer.id), offer: offer, now: now)]),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A pack (`card`): its drawing, what is inside, its price against the sum of the jewels, and how many were sold.
class _PackCard extends StatelessWidget {
  const _PackCard({required this.pack, required this.featured});

  final Pack pack;

  /// The first pack and a pack just created are outlined in `accent`.
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return CodCard(
      borderColor: featured ? c.accent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Row(
            spacing: CodSpace.space3,
            children: [
              const CodPhoto(width: 56, height: 56, artSize: 42),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pack.name, style: CodText.label.copyWith(color: c.text)),
                    Text(pack.composition, style: CodText.caption.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(context.ltr(dh(pack.price)), style: CodText.price.copyWith(color: c.accentInk)),
                  Text(
                    dh(pack.separatePrice),
                    style: CodText.caption.copyWith(color: c.textMuted, decoration: TextDecoration.lineThrough, decorationColor: c.textMuted),
                  ),
                ],
              ),
            ],
          ),
          Row(
            spacing: CodSpace.space2,
            children: [
              CodTag(label: dh(pack.price - pack.separatePrice), tone: CodTagTone.accent),
              Expanded(child: Text(packSold(l, pack), style: CodText.caption.copyWith(color: c.textMuted))),
            ],
          ),
        ],
      ),
    );
  }
}

/// An offer (`swrow`): its kind, name and dates, where it stands, and the switch the seller uses to stop or restart it.
class _OfferRow extends ConsumerWidget {
  const _OfferRow({super.key, required this.offer, required this.now});

  final Offer offer;
  final DateTime now;

  /// Switches the offer; says why when it cannot be switched on (nothing is changed then).
  Future<void> _toggle(BuildContext context, WidgetRef ref, bool active) async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    try {
      await ref.read(catalogRepositoryProvider).setOfferActive(offer.id, active);
    } on OfferIncompleteException {
      toast.show(CodToastData(l.offerIncomplete));
    } on Object {
      toast.show(CodToastData(l.saveFailed));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final (state, tone) = offer.isPast(now)
        ? (l.offerStateEnded, CodTagTone.neutral)
        : offer.isScheduled(now)
        ? (l.offerStateScheduled, CodTagTone.info)
        : offer.active
        ? (l.offerStateActive, CodTagTone.success)
        : (l.offerStateOff, CodTagTone.neutral);
    final icon = offer.kind == OfferKind.freeShipping ? CodIcons.truck : CodIcons.tag;
    return CodRowBox(
      padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space2),
      child: Row(
        spacing: CodSpace.space3,
        children: [
          CodIconAvatar(icon: icon, fg: c.accentInk, bg: c.accentSoft, size: 36),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(offer.name, style: CodText.label.copyWith(color: c.text)),
                Text(offerDates(l, offer), style: CodText.caption.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          CodTag(label: state, tone: tone),
          CodSwitch(
            value: offer.active,
            semanticLabel: l.offerToggle(offer.name),
            onChanged: (active) => _toggle(context, ref, active),
          ),
        ],
      ),
    );
  }
}
