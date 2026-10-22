import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_list.dart';
import 'cod_pressable.dart';
import 'cod_switch.dart';

/// A row that is itself the switch (`swrow`): title, one line of help, and the drawing of the switch at the end.
/// With [padded] false it sits inside a card, with no side margins (`min-height: 44px` there).
class CodSwitchRow extends StatelessWidget {
  const CodSwitchRow({super.key, required this.title, this.subtitle, required this.value, required this.onChanged, this.padded = true});

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CodPressable(
      onTap: () => onChanged(!value),
      semanticLabel: title,
      toggled: value,
      scaleOnPress: false,
      builder: (context, state) {
        final content = Row(
          spacing: CodSpace.space3,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: CodText.label.copyWith(color: c.text)),
                  if (subtitle != null) Text(subtitle!, style: CodText.caption.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            CodSwitchTrack(value: value),
          ],
        );
        return ExcludeSemantics(
          child: padded
              ? CodRowBox(
                  padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space2),
                  color: state.hovered ? c.surfaceHover : null,
                  child: content,
                )
              : Container(constraints: const BoxConstraints(minHeight: CodSize.touchTarget), child: content),
        );
      },
    );
  }
}
