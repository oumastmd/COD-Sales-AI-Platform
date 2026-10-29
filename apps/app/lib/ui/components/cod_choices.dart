import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_auto_text.dart';
import 'cod_chip.dart';
import 'cod_icon.dart';

/// Clickable choices sent on WhatsApp (reply buttons, or the rows of a list), drawn in a message bubble. Read only in a real
/// conversation ([onTap] null: the customer taps on her phone); the sandbox passes [onTap] to play the customer.
class CodChoices extends StatelessWidget {
  const CodChoices({super.key, required this.text, required this.choices, this.listButton, this.onTap});

  final String text;

  /// `(title, description)` of each choice, in order.
  final List<({String title, String? description})> choices;

  /// The label of the button that opens a list on the phone; null for reply buttons.
  final String? listButton;
  final void Function(int index)? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (text.isNotEmpty) CodAutoText(text, expand: false, style: CodText.bodyLg.copyWith(color: c.text)),
        if (listButton != null) ...[
          const SizedBox(height: CodSpace.space2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CodIcon(CodIcons.menu, size: CodSize.iconSm, color: c.textMuted),
              const SizedBox(width: CodSpace.space1),
              Text(listButton!, style: CodText.caption.copyWith(color: c.textMuted)),
            ],
          ),
        ],
        const SizedBox(height: CodSpace.space2),
        Wrap(
          spacing: CodSpace.space2,
          runSpacing: CodSpace.space2,
          children: [
            for (final (i, choice) in choices.indexed)
              CodChip(
                label: choice.description == null ? choice.title : '${choice.title} · ${choice.description}',
                onTap: onTap == null ? null : () => onTap!(i),
              ),
          ],
        ),
      ],
    );
  }
}
