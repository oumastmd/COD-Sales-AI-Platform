import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_icon.dart';

/// A choice among a list of values (`select` with `inp`): label above, the value in a 48 px field with a chevron.
class CodSelect<T> extends StatelessWidget {
  const CodSelect({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> options;
  final String Function(T option) optionLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(child: Text(label, style: CodText.caption.copyWith(color: c.text))),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          child: Container(
            height: CodProto.inputH,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderStrong),
              borderRadius: BorderRadius.circular(CodSpace.radiusMd),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                icon: CodIcon(CodIcons.chevronDown, size: CodSize.iconSm, color: c.text),
                style: CodText.body.copyWith(color: c.text),
                dropdownColor: c.surfaceRaised,
                borderRadius: BorderRadius.circular(CodSpace.radiusMd),
                items: [for (final option in options) DropdownMenuItem<T>(value: option, child: Text(optionLabel(option)))],
                onChanged: (next) {
                  if (next != null) onChanged(next);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
