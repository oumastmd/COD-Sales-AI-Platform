import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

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

/// A failure nobody caught, as `PlatformDispatcher.onError` receives it: a write the seller made that the API or the database
/// refused, or that the network lost. The screens fire many of them without waiting (a switch, a stock step): one toast says it
/// did not hold. Returns false for anything else (a bug), which keeps its normal course.
bool reportUncaught(ProviderContainer container, Object error) {
  if (error is ApiException) {
    reportApiError(container, error);
    return true;
  }
  if (error is PostgrestException || error is SocketException || error is http.ClientException || error is TimeoutException) {
    final l = lookupAppLocalizations(container.read(localeProvider));
    container.read(codToastProvider.notifier).show(CodToastData(error is PostgrestException ? l.saveFailed : l.apiErrorOffline));
    return true;
  }
  return false;
}
