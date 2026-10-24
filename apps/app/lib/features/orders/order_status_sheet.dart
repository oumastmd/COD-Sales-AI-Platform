import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config.dart';

import '../../data/models/order.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_pill.dart';
import '../../ui/components/cod_pressable.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/style/status_style.dart';

/// Content of « Changer le statut »: the 12 statuses, the current one marked; pops the one picked.
class OrderStatusSheet extends ConsumerWidget {
  const OrderStatusSheet({super.key, required this.current});

  final OrderStatus current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    // Live mode: the current status and the ones the server accepts from it; the demo lists all twelve like the prototype.
    final statuses = ref.watch(appConfigProvider).isLive ? [current, ...?orderTransitions[current]] : OrderStatus.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, status) in statuses.indexed) ...[
          if (i > 0) const SizedBox(height: CodSpace.space2),
          CodPressable(
            onTap: () => Navigator.of(context).pop(status),
            borderRadius: BorderRadius.circular(12),
            semanticLabel: status.label(l),
            selected: status == current,
            scaleOnPress: false,
            builder: (context, state) {
              final tone = orderStatusTone(c, status);
              return Container(
                constraints: const BoxConstraints(minHeight: CodProto.listItemMinH),
                padding: const EdgeInsets.symmetric(horizontal: CodSpace.space4, vertical: CodSpace.space3),
                decoration: BoxDecoration(
                  color: status == current ? c.surfaceSunken : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.border),
                ),
                child: Row(
                  children: [
                    CodPill(label: status.label(l), fg: tone.fg, bg: tone.bg, icon: orderStatusIcon(status), iconSize: 16),
                    const Spacer(),
                    if (status == current) Text(l.orderStatusCurrent, style: CodText.caption.copyWith(color: c.textMuted)),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
