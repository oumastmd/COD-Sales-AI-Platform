import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/api_client.dart';
import '../data/providers.dart';
import '../l10n/app_localizations.dart';
import '../ui/components/cod_toast.dart';
import 'app_state.dart';

/// What the seller reads when an action sent to the API fails. The screens fire their actions and move on (the demo never
/// fails), so a failure ends here: one toast, in the language of the app, and a lost session leads back to the sign-in.
void reportApiError(ProviderContainer container, ApiException error) {
  final l = lookupAppLocalizations(container.read(localeProvider));
  final message = switch (error.kind) {
    ApiErrorKind.unauthorized => l.apiErrorSession,
    ApiErrorKind.forbidden => l.apiErrorForbidden,
    ApiErrorKind.conflict => l.apiErrorConflict,
    ApiErrorKind.server => l.apiErrorServer,
    ApiErrorKind.offline => l.apiErrorOffline,
    ApiErrorKind.rejected => l.apiErrorRejected,
  };
  container.read(codToastProvider.notifier).show(CodToastData(message));
  if (error.kind == ApiErrorKind.unauthorized) container.read(authRepositoryProvider).signOut();
}
