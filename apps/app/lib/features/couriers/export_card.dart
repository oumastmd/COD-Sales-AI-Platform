import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/bidi.dart';
import '../../core/clock.dart';
import '../../core/formats.dart';
import '../../data/models/order.dart';
import '../../app/config.dart';
import '../../core/file_download.dart';
import '../../data/models/product.dart';
import '../../data/streams.dart';
import '../../l10n/app_localizations.dart';
import 'order_export.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import '../../ui/components/cod_button.dart';
import '../../ui/components/cod_card.dart';
import '../../ui/components/cod_icon.dart';
import '../../ui/components/cod_segmented.dart';
import '../../ui/components/cod_toast.dart';
import 'couriers_state.dart';

/// « Export »: how many confirmed orders are ready, the file format, the first four lines and the button that makes the
/// file (simulated: a toast says it is ready).
class ExportCard extends ConsumerWidget {
  const ExportCard({super.key, required this.ready});

  final List<Order> ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.cod;
    final format = ref.watch(exportFormatProvider);
    final now = ref.watch(clockProvider);
    final customers = ref.watch(customersByIdProvider);
    final formatName = format == ExportFormat.csv ? l.exportCsv : l.exportExcel;
    final rows = [
      for (final order in ready.take(4))
        [
          // `td.num` in the prototype: the order number and the total; the name and the city carry no class.
          context.ltr('#${order.id}'),
          customers[order.customerId]?.name ?? '',
          customers[order.customerId]?.city ?? '',
          context.ltr(dh(order.total)),
        ],
    ];

    return CodCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: CodSpace.space3,
        children: [
          Row(
            spacing: CodSpace.space3,
            children: [
              Text(context.ltr('${ready.length}'), style: CodText.kpi.copyWith(color: c.text)),
              Expanded(child: Text(l.exportReady(ready.length), style: CodText.bodySm.copyWith(color: c.textMuted))),
            ],
          ),
          CodSegmented<ExportFormat>(
            segments: [CodSegment(value: ExportFormat.csv, label: l.exportCsv), CodSegment(value: ExportFormat.excel, label: l.exportExcel)],
            selected: format,
            onChanged: ref.read(exportFormatProvider.notifier).set,
          ),
          _OrdersTable(
            headers: [l.exportColNumber, l.exportColCustomer, l.exportColCity, l.exportColTotal],
            rows: rows,
          ),
          CodButton(
            label: l.exportButton(ready.length, formatName),
            icon: CodIcons.download,
            // Nothing to export: the file would be empty.
            onPressed: ready.isEmpty
                ? null
                : () async {
                    final toast = ref.read(codToastProvider.notifier);
                    final live = ref.read(appConfigProvider).isLive;
                    // What is written is a table of text that Excel opens: the file is a .csv in both formats.
                    final fileName = 'commandes-${pad2(now.day)}-${pad2(now.month)}.${live ? 'csv' : format.extension}';
                    final products = {for (final p in ref.read(productsProvider).value ?? const <Product>[]) p.id: p};
                    final table = ordersTable(ready, customers, products, separator: format == ExportFormat.csv ? ',' : ';');
                    // The web build downloads the file; where it cannot, the toast only announces it (the guided demo).
                    if (live) await downloadTextFile(fileName, table);
                    toast.show(CodToastData(l.toastExportReady(fileName, ready.length)));
                  },
          ),
        ],
      ),
    );
  }
}

/// The small table (`table`): 12 px text, 8 px of padding, a rule above each line; the last column ends the line.
/// The columns share the width in proportion to what they hold, like a browser's automatic layout.
class _OrdersTable extends StatelessWidget {
  const _OrdersTable({required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final direction = Directionality.of(context);
    final style = CodText.caption.copyWith(fontWeight: FontWeight.w400, color: c.text, fontFeatures: const [FontFeature.tabularFigures()]);
    final headStyle = style.copyWith(fontWeight: FontWeight.w700);

    double width(String text, TextStyle style) =>
        (TextPainter(text: TextSpan(text: text, style: style), textDirection: direction, maxLines: 1)..layout()).width + 16;
    final weights = <int, TableColumnWidth>{
      for (var i = 0; i < headers.length; i++)
        i: FlexColumnWidth(
          rows.fold(width(headers[i], headStyle), (widest, row) => math.max(widest, width(row[i], style))),
        ),
    };

    // A line of the body is 33 px: the 1 px rule above it comes on top of the 8 px of padding.
    TableCell cell(String text, int column, TextStyle style, {bool body = false}) => TableCell(
      child: Padding(
        padding: EdgeInsets.fromLTRB(CodSpace.space2, body ? CodSpace.space2 + 1 : CodSpace.space2, CodSpace.space2, CodSpace.space2),
        child: Text(text, textAlign: column == headers.length - 1 ? TextAlign.end : TextAlign.start, style: style),
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(border: Border.all(color: c.border), borderRadius: BorderRadius.circular(CodSpace.radiusMd + 2)),
      child: Table(
        columnWidths: weights,
        children: [
          TableRow(
            decoration: BoxDecoration(color: c.surfaceSunken),
            children: [for (var i = 0; i < headers.length; i++) cell(headers[i], i, headStyle)],
          ),
          for (final row in rows)
            TableRow(
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.border))),
              children: [for (var i = 0; i < row.length; i++) cell(row[i], i, style, body: true)],
            ),
        ],
      ),
    );
  }
}
