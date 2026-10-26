import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';

/// A card holding fields 16 px apart (`card pad col g16`).
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Container(
      padding: const EdgeInsets.all(CodSpace.space4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(CodSpace.radiusLg),
        border: Border.all(color: c.border),
        boxShadow: CodShadows.level1(context.brightness),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: CodSpace.space4, children: children),
    );
  }
}

/// A label, a control and a line of help (`field`).
class SettingsField extends StatelessWidget {
  const SettingsField({super.key, required this.label, required this.hint, required this.child, this.hintFirst = false});

  final String label;
  final String hint;
  final Widget child;

  /// The help sits between the label and the control.
  final bool hintFirst;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final help = Text(hint, style: CodText.caption.copyWith(color: c.textMuted));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Text(label, style: CodText.label.copyWith(color: c.text)),
        if (hintFirst) help,
        child,
        if (!hintFirst) help,
      ],
    );
  }
}
