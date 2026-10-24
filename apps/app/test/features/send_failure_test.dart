import 'dart:ui';

import 'package:cod_sales_app/features/conversations/send_failure.dart';
import 'package:cod_sales_app/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('fr'));

  test('says in plain words why WhatsApp refused a message', () {
    expect(sendFailureReason(l, 'Graph API answered 400: (#131030) Recipient phone number not in allowed list'), l.sendFailNotAllowed);
    expect(sendFailureReason(l, 'Graph API answered 401: (#190) Error validating access token: Session has expired'), l.sendFailToken);
    expect(sendFailureReason(l, "Graph API answered 404: (#132001) Template name does not exist in the translation"), l.sendFailTemplate);
    expect(sendFailureReason(l, 'Graph API answered 400: (#131047) Re-engagement message'), l.sendFailWindow);
    expect(sendFailureReason(l, 'no WhatsApp number to send from or to'), l.sendFailNoNumber);
  });

  test('keeps a neutral sentence for what it does not know or when nothing was stored', () {
    expect(sendFailureReason(l, 'something new'), l.sendFailOther);
    expect(sendFailureReason(l, null), l.sendFailOther);
    expect(sendFailureReason(l, '  '), l.sendFailOther);
  });
}
