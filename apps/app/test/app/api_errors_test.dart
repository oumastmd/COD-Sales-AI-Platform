import 'package:cod_sales_app/app/api_errors.dart';
import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:cod_sales_app/ui/components/cod_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each kind of failure tells the seller what to do, in a toast', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    String? say(ApiErrorKind kind) {
      reportApiError(container, ApiException(kind));
      return container.read(codToastProvider)?.text;
    }

    expect(say(ApiErrorKind.forbidden), contains('pas le droit'));
    expect(say(ApiErrorKind.conflict), contains('changé entre-temps'));
    expect(say(ApiErrorKind.offline), contains('Pas de connexion'));
    expect(say(ApiErrorKind.server), contains('serveur'));
    expect(say(ApiErrorKind.rejected), contains('refusée'));
    expect(say(ApiErrorKind.unauthorized), contains('session a expiré'));
  });
}
