import 'package:flutter/material.dart';

import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_pressable.dart';

class CodSegment<T> {
  const CodSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// Segmented control (`seg`) for an exclusive choice among 2 to 4 visible options,
/// e.g. « Retenir pour toutes les clientes / Cas particulier ».
class CodSegmented<T> extends StatelessWidget {
  const CodSegmented({super.key, required this.segments, required this.selected, required this.onChanged});

  final List<CodSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Container(
        padding: const EdgeInsets.all(CodProto.segPadding),
        decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodProto.segRadius)),
        child: Row(
          children: [
            for (var i = 0; i < segments.length; i++) ...[
              if (i > 0) const SizedBox(width: CodProto.segPadding),
              Expanded(child: _segment(context, segments[i])),
            ],
          ],
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, CodSegment<T> s) {
    final c = context.cod;
    final on = s.value == selected;
    final radius = BorderRadius.circular(CodProto.segInnerRadius);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: on,
      child: CodPressable(
        onTap: onChanged == null ? null : () => onChanged!(s.value),
        isButton: false,
        borderRadius: radius,
        scaleOnPress: false,
        builder: (context, state) => AnimatedContainer(
          duration: CodMotion.of(context, CodMotion.durationFast),
          constraints: const BoxConstraints(minHeight: CodProto.segButtonH),
          padding: const EdgeInsets.symmetric(horizontal: CodSpace.space2),
          // The prototype's buttons inherit `text-align`: the labels start at the start of their segment, they are not centred.
          alignment: AlignmentDirectional.centerStart,
          decoration: BoxDecoration(
            color: on ? c.surface : null,
            borderRadius: radius,
            boxShadow: on ? CodShadows.level1(context.brightness) : null,
          ),
          child: Text(
            s.label,
            textAlign: TextAlign.start,
            style: CodText.bodySm.copyWith(fontWeight: FontWeight.w600, height: 16 / 13, color: on ? c.text : c.textMuted),
          ),
        ),
      ),
    );
  }
}
