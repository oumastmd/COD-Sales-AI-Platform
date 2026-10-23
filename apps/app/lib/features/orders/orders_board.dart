import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formats.dart';
import '../../data/models/order.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_badge.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/labels/enum_labels.dart';
import '../../ui/style/status_style.dart';
import 'order_actions.dart';
import 'order_card.dart';
import 'orders_state.dart';

/// The desktop board (`kan`): one column per stage, orders dragged from a column to another to change their status.
class OrdersBoard extends ConsumerWidget {
  const OrdersBoard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersByAgeProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(CodSpace.space6, 4, CodSpace.space6, CodSpace.space6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, column) in BoardColumn.values.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _BoardColumnView(
                column: column,
                orders: [
                  for (final order in orders)
                    if (column.statuses.contains(order.status)) order,
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BoardColumnView extends ConsumerWidget {
  const _BoardColumnView({required this.column, required this.orders});

  final BoardColumn column;
  final List<Order> orders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final first = column.statuses.first;
    final label = switch (column) {
      BoardColumn.done => l.ordersColumnDone,
      BoardColumn.exceptions => l.ordersColumnExceptions,
      _ => first.label(l),
    };
    final icon = column == BoardColumn.exceptions ? CodIcons.alert : orderStatusIcon(first);
    final accent = column == BoardColumn.exceptions ? c.danger : orderStatusTone(c, first).fg;
    final total = orders.fold(0, (sum, order) => sum + order.total);

    return Semantics(
      container: true,
      label: label,
      child: DragTarget<int>(
        onAcceptWithDetails: (details) => dropOnColumn(context, ref, column, details.data),
        builder: (context, candidates, rejected) => DecoratedBox(
          decoration: BoxDecoration(color: c.surfaceSunken, borderRadius: BorderRadius.circular(CodSpace.radiusLg)),
          child: _ShrinkingColumn(
            builder: (bar) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
                  child: Row(
                    children: [
                      CodIcon(icon, size: CodSize.iconSm, color: accent),
                      const SizedBox(width: CodSpace.space2),
                      Expanded(
                        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: CodText.label.copyWith(color: c.text)),
                      ),
                      const SizedBox(width: CodSpace.space2),
                      CodBadge(count: orders.length, variant: CodBadgeVariant.onSunken),
                    ],
                  ),
                ),
                const SizedBox(height: CodSpace.space2),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(dh(total), style: CodText.caption.copyWith(color: c.textMuted)),
                ),
                const SizedBox(height: CodSpace.space2),
                Container(
                  height: bar,
                  decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2)),
                ),
                for (final order in orders) ...[
                  const SizedBox(height: CodSpace.space2),
                  _DraggableCard(key: ValueKey(order.id), order: order, showStatus: column.mixed),
                ],
                if (orders.isEmpty) ...[
                  const SizedBox(height: CodSpace.space2),
                  _DropHint(label: l.ordersColumnDrop),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrollable body of a column. Its colour bar is a flex item that shrinks first (`flex-shrink` in the prototype): a column
/// whose content does not fit loses the 3 px bar, and its cards come up by 3 px.
class _ShrinkingColumn extends StatefulWidget {
  const _ShrinkingColumn({required this.builder});

  /// Builds the content for a bar of the given height.
  final Widget Function(double bar) builder;

  @override
  State<_ShrinkingColumn> createState() => _ShrinkingColumnState();
}

class _ShrinkingColumnState extends State<_ShrinkingColumn> {
  static const _bar = 3.0;
  static const _padding = 10.0;
  final _content = GlobalKey();
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final box = _content.currentContext?.findRenderObject() as RenderBox?;
          if (!mounted || box == null || !box.hasSize) return;
          final natural = box.size.height + (_collapsed ? _bar : 0) + 2 * _padding;
          final overflows = natural > constraints.maxHeight + 0.5;
          if (overflows != _collapsed) setState(() => _collapsed = overflows);
        });
        return SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.all(_padding),
          child: KeyedSubtree(key: _content, child: widget.builder(_collapsed ? 0 : _bar)),
        );
      },
    );
  }
}

/// A card that can be dragged to another column; a long press first on touch screens, which also scroll.
class _DraggableCard extends StatelessWidget {
  const _DraggableCard({super.key, required this.order, required this.showStatus});

  final Order order;
  final bool showStatus;

  @override
  Widget build(BuildContext context) {
    final touch = switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => true,
      _ => false,
    };
    final card = OrderBoardCard(order: order, showStatus: showStatus);
    return LayoutBuilder(
      builder: (context, constraints) {
        final ghost = Material(
          type: MaterialType.transparency,
          child: Opacity(
            opacity: 0.85,
            child: SizedBox(
              width: constraints.maxWidth,
              child: IgnorePointer(child: OrderBoardCard(order: order, showStatus: showStatus)),
            ),
          ),
        );
        return touch
            ? LongPressDraggable<int>(data: order.id, maxSimultaneousDrags: 1, feedback: ghost, child: card)
            : Draggable<int>(data: order.id, maxSimultaneousDrags: 1, feedback: ghost, child: card);
      },
    );
  }
}

/// « Déposez une commande ici »: what an empty column shows.
class _DropHint extends StatelessWidget {
  const _DropHint({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    return CustomPaint(
      painter: _DashedBorderPainter(color: c.borderStrong, radius: CodSpace.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: CodSpace.space4),
        child: Text(label, textAlign: TextAlign.center, style: CodText.caption.copyWith(color: c.textMuted)),
      ),
    );
  }
}

/// A 1 px dashed outline with rounded corners (`border: 1px dashed`).
class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (var distance = 0.0; distance < metric.length; distance += 6) {
        canvas.drawPath(metric.extractPath(distance, distance + 3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) => old.color != color || old.radius != radius;
}
