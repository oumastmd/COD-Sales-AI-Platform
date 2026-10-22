import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_button.dart';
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

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    if (_name.text.trim().isEmpty) return;
    await ref.read(courierRepositoryProvider).addCourier(name: _name.text, phone: _phone.text.trim());
    if (mounted) Navigator.of(context).pop();
    toast.show(CodToastData(l.toastCourierAdded));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.courierName, controller: _name),
        const SizedBox(height: CodSpace.space3),
        CodTextField(label: l.courierPhone, controller: _phone, prefix: '+212', keyboardType: TextInputType.phone),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: l.courierSave, size: CodButtonSize.large, onPressed: _add),
      ],
    );
  }
}
