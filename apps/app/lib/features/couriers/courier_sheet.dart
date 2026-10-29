import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats.dart';
import '../../data/models/city.dart';
import '../../data/providers.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_chip.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';

/// « Ajouter un livreur »: a name and a phone number. A name is all that is needed.
Future<void> showCourierSheet(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.courierSheetTitle, builder: (_) => const _CourierForm());
}

class _CourierForm extends ConsumerStatefulWidget {
  const _CourierForm();

  @override
  ConsumerState<_CourierForm> createState() => _CourierFormState();
}

class _CourierFormState extends ConsumerState<_CourierForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  // The cities the seller picked; until she picks, the first city she serves.
  Set<String>? _picked;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  bool _saving = false;

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    if (_name.text.trim().isEmpty || _saving) return;
    // A number is optional; one that is typed must be a Moroccan mobile, with or without its leading 0.
    final phone = _phone.text.trim();
    if (phone.isNotEmpty && moroccanMobile(phone) == null) return toast.show(CodToastData(l.courierPhoneInvalid));
    _saving = true;
    try {
      await ref.read(courierRepositoryProvider).addCourier(name: _name.text, phone: phone, cities: _cities());
    } on Object {
      _saving = false;
      return toast.show(CodToastData(l.saveFailed));
    }
    if (mounted) Navigator.of(context).pop();
    toast.show(CodToastData(l.toastCourierAdded));
  }

  List<String> _served = const [];

  List<String> _cities() {
    final picked = _picked;
    return picked == null ? _served.take(1).toList() : [for (final name in _served) if (picked.contains(name)) name];
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    _served = [for (final city in ref.watch(citiesProvider).value ?? const <City>[]) if (city.served) city.name];
    final served = _served;
    final selected = _cities().toSet();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.courierName, controller: _name),
        const SizedBox(height: CodSpace.space3),
        CodTextField(label: l.courierPhone, controller: _phone, prefix: '+212', keyboardType: TextInputType.phone),
        const SizedBox(height: CodSpace.space3),
        CodChoiceField(
          label: l.courierCities,
          chips: [
            for (final name in served)
              CodChip(label: name, selected: selected.contains(name), onTap: () => setState(() => _picked = selected.contains(name) ? ({...selected}..remove(name)) : {...selected, name})),
          ],
        ),
        const SizedBox(height: CodChoiceField.gapAfter),
        CodButton(label: l.courierSave, size: CodButtonSize.large, onPressed: _add),
      ],
    );
  }
}
