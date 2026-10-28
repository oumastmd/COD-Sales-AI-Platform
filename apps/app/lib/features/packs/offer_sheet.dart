import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../data/models/offer.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';

String offerKindLabel(AppLocalizations l, OfferKind kind) => switch (kind) {
  OfferKind.freeShipping => l.offerTypeShip,
  OfferKind.secondHalfPrice => l.offerTypeHalf,
  OfferKind.specialPrice => l.offerTypePrice,
};

/// `01/11` as a day of [year]; null when it is not a real day of the year.
DateTime? parseDayMonth(String text, int year) {
  final match = RegExp(r'^\s*(\d{1,2})\s*/\s*(\d{1,2})\s*$').firstMatch(text);
  if (match == null) return null;
  final day = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final date = DateTime.utc(year, month, day);
  return date.month == month && date.day == day ? date : null;
}

/// « Créer une offre »: its kind and its dates; the AI proposes it during them.
Future<void> showOfferSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.offerSheetTitle, builder: (_) => const _OfferForm());
}

class _OfferForm extends ConsumerStatefulWidget {
  const _OfferForm();

  @override
  ConsumerState<_OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends ConsumerState<_OfferForm> {
  final _from = TextEditingController(text: '01/11');
  final _to = TextEditingController(text: '30/11');
  var _kind = OfferKind.freeShipping;
  bool _saving = false;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final year = ref.read(clockProvider).year;
    final from = parseDayMonth(_from.text, year);
    var to = parseDayMonth(_to.text, year);
    if (from == null || to == null) {
      toast.show(CodToastData(l.toastOfferDatesInvalid));
      return;
    }
    // An end before the start means the next year (« 15/12 » to « 15/01 »).
    if (to.isBefore(from)) to = DateTime.utc(year + 1, to.month, to.day);
    // One request at a time: a second tap would make a second offer.
    if (_saving) return;
    _saving = true;
    try {
      await ref.read(catalogRepositoryProvider).createOffer(kind: _kind, name: offerKindLabel(l, _kind), from: from, to: to);
    } on Object {
      _saving = false;
      return toast.show(CodToastData(l.saveFailed));
    }
    if (mounted) Navigator.of(context).pop();
    toast.show(CodToastData(l.toastOfferCreated));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.offerType, style: CodText.label.copyWith(color: c.text)),
        const SizedBox(height: 6),
        CodSegmented<OfferKind>(
          selected: _kind,
          onChanged: (kind) => setState(() => _kind = kind),
          segments: [for (final kind in OfferKind.values) CodSegment(value: kind, label: offerKindLabel(l, kind))],
        ),
        const SizedBox(height: CodSpace.space3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CodSpace.space3,
          children: [
            Expanded(child: CodTextField(label: l.offerFrom, controller: _from)),
            Expanded(child: CodTextField(label: l.offerTo, controller: _to)),
          ],
        ),
        const SizedBox(height: CodSpace.space3),
        Text(l.offerHint, style: CodText.bodySm.copyWith(color: c.textMuted)),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: l.offerCreate, size: CodButtonSize.large, onPressed: _create),
      ],
    );
  }
}
