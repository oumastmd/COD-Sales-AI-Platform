import 'package:flutter/material.dart';

import '../../core/bidi.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/cod_theme.dart';
import '../../theme/cod_tokens.dart';
import 'cod_auto_text.dart';
import 'cod_section_header.dart';

/// One line of a recap: label and amount, as the AI wrote them to the customer.
typedef CodRecapLine = ({String label, String amount});

/// Order summary the AI sends before the customer confirms (`OrderSummary` in chat): lines, total, address, closing question.
class CodOrderRecap extends StatelessWidget {
  const CodOrderRecap({super.key, required this.lines, required this.total, required this.address, required this.question});

  final List<CodRecapLine> lines;
  final String total;
  final String address;
  final String question;

  @override
  Widget build(BuildContext context) {
    final c = context.cod;
    final l = AppLocalizations.of(context);
    final tabular = const [FontFeature.tabularFigures()];
    final small = CodText.bodySm.copyWith(color: c.text);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 240),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          CodOverline(l.recapTitle, color: c.ai),
          for (final line in lines) ...[
            const SizedBox(height: CodSpace.space2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(line.label, style: small)),
                const SizedBox(width: CodSpace.space4),
                Text(
                  context.ltr(line.amount),
                  style: small.copyWith(fontWeight: FontWeight.w600, fontFeatures: tabular),
                ),
              ],
            ),
          ],
          const SizedBox(height: CodSpace.space2),
          Container(
            padding: const EdgeInsets.only(top: CodSpace.space2),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(l.recapTotal, style: CodText.label.copyWith(color: c.text)),
                ),
                Text(
                  context.ltr(total),
                  style: CodText.heading.copyWith(color: c.text, fontFeatures: tabular, height: 24 / 18),
                ),
              ],
            ),
          ),
          const SizedBox(height: CodSpace.space2),
          Text(address, style: CodText.bodySm.copyWith(color: c.textMuted)),
          const SizedBox(height: CodSpace.space2),
          Text(l.recapParcelOpening, style: CodText.bodySm.copyWith(color: c.ai)),
          const SizedBox(height: CodSpace.space2),
          CodAutoText(
            question,
            style: CodText.bodyLg.copyWith(color: c.text, height: 24 / 16),
          ),
        ],
      ),
    );
  }
}
