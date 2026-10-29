import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/city.dart';
import '../../data/providers.dart';
import '../../data/repositories/city_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';
import '../questions/questions_state.dart';

/// « Ajouter une ville »: its name, how customers write it, its fee and its delay. [name], [alts] and [fee] prefill the form
/// when the sheet answers a customer's request.
Future<void> showCitySheet(BuildContext context, {String name = '', String alts = '', String fee = ''}) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.citySheetTitle, builder: (_) => _CityForm(name: name, alts: alts, fee: fee));
}

class _CityForm extends ConsumerStatefulWidget {
  const _CityForm({required this.name, required this.alts, required this.fee});

  final String name;
  final String alts;
  final String fee;

  @override
  ConsumerState<_CityForm> createState() => _CityFormState();
}

class _CityFormState extends ConsumerState<_CityForm> {
  late final _name = TextEditingController(text: widget.name);
  late final _alts = TextEditingController(text: widget.alts);
  late final _fee = TextEditingController(text: widget.fee);
  final _delay = TextEditingController(text: '48 h');
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _alts.dispose();
    _fee.dispose();
    _delay.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final name = _name.text.trim();
    final fee = int.tryParse(_fee.text.trim());
    if (name.isEmpty || fee == null || fee == 0) {
      toast.show(CodToastData(l.toastCityInvalid));
      return;
    }
    final alts = [
      for (final alt in _alts.text.split(',')) ...[if (alt.trim().isNotEmpty) alt.trim()],
    ];
    // One request at a time: a second tap while the first is on its way would only meet the first one's name.
    if (_saving) return;
    _saving = true;
    try {
      await ref.read(cityRepositoryProvider).addCity(
        City(name: name, altNames: alts, fee: fee, deliveryHours: parseDelayHours(_delay.text), isNew: true),
      );
    } on CityNameTakenException {
      _saving = false;
      return toast.show(CodToastData(l.cityNameTaken));
    } on Object {
      _saving = false;
      return toast.show(CodToastData(l.saveFailed));
    }
    if (mounted) Navigator.of(context).pop();
    toast.show(CodToastData(l.toastCityAdded(name)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.cityName, controller: _name),
        const SizedBox(height: CodSpace.space3),
        CodTextField(label: l.cityAlts, placeholder: l.cityAltsPlaceholder, controller: _alts),
        const SizedBox(height: CodSpace.space3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: CodSpace.space3,
          children: [
            Expanded(child: CodTextField(label: l.cityFee, controller: _fee, suffix: l.unitDh, keyboardType: TextInputType.number)),
            Expanded(child: CodTextField(label: l.cityDelay, controller: _delay)),
          ],
        ),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: l.cityAddButton, size: CodButtonSize.large, onPressed: _add),
      ],
    );
  }
}
