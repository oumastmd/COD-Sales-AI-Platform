import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_sheet.dart';
import '../../ui/components/cod_text_field.dart';
import '../../ui/components/cod_toast.dart';

/// « Autre écriture »: one more way customers write the name of [cityName].
Future<void> showAltNameSheet(BuildContext context, String cityName) {
  final l = AppLocalizations.of(context);
  return showCodSheet<void>(context, title: l.cityAltSheetTitle(cityName), builder: (_) => _AltNameForm(cityName: cityName));
}

class _AltNameForm extends ConsumerStatefulWidget {
  const _AltNameForm({required this.cityName});

  final String cityName;

  @override
  ConsumerState<_AltNameForm> createState() => _AltNameFormState();
}

class _AltNameFormState extends ConsumerState<_AltNameForm> {
  final _alt = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _alt.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final l = AppLocalizations.of(context);
    final toast = ref.read(codToastProvider.notifier);
    final alt = _alt.text.trim();
    if (alt.isEmpty) return;
    if (_busy) return;
    _busy = true;
    try {
      await ref.read(cityRepositoryProvider).addAltName(widget.cityName, alt);
    } on Object {
      _busy = false;
      return toast.show(CodToastData(l.saveFailed));
    }
    if (mounted) Navigator.of(context).pop();
    toast.show(CodToastData(l.toastCityAltAdded(alt, widget.cityName)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CodTextField(label: l.cityAlts, placeholder: l.cityAltsPlaceholder, controller: _alt),
        const SizedBox(height: CodSpace.space3),
        CodButton(label: l.cityAltAdd, size: CodButtonSize.large, onPressed: _add),
      ],
    );
  }
}
