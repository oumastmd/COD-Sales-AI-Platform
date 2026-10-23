import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_pressable.dart';

/// On/off switch (`sw`), immediate effect; the parent row usually carries the label.
class CodSwitch extends StatelessWidget {
  const CodSwitch({super.key, required this.value, required this.onChanged, required this.semanticLabel});

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(CodSpace.radiusFull);
    return Semantics(
      toggled: value,
      child: CodPressable(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        isButton: false,
        semanticLabel: semanticLabel,
        borderRadius: radius,
        scaleOnPress: false,
        builder: (context, state) => Opacity(
          opacity: onChanged == null ? CodOpacity.disabled : 1,
          child: CodSwitchTrack(value: value),
        ),
      ),
    );
  }
}

/// The drawing of a switch without its own tap: for a whole row that toggles it (`swrow`).
class CodSwitchTrack extends StatelessWidget {
  const CodSwitchTrack({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final radius = BorderRadius.circular(CodSpace.radiusFull);
    const inset = 4.0;
    return AnimatedContainer(
      duration: CodMotion.of(context, CodMotion.durationFast),
      width: CodProto.switchW,
      height: CodProto.switchH,
      decoration: BoxDecoration(
        color: value ? c.brandPrimary : c.surface,
        border: Border.all(color: value ? c.brandPrimary : c.borderStrong, width: 1.5),
        borderRadius: radius,
      ),
      child: AnimatedAlign(
        duration: CodMotion.of(context, CodMotion.durationBase),
        curve: CodMotion.easeSpring,
        alignment: value ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: inset - 1.5),
          child: Container(
            width: CodProto.switchKnob,
            height: CodProto.switchKnob,
            decoration: BoxDecoration(color: value ? c.onBrandPrimary : c.borderStrong, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
