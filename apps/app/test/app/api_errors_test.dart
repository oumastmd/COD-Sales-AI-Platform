import 'dart:async';
import 'dart:io';

import 'package:cod_sales_app/app/api_errors.dart';
import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:cod_sales_app/ui/components/cod_toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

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

  test('a write that the database refused or the network lost says so; anything else keeps its course', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(reportUncaught(container, const PostgrestException(message: 'duplicate key', code: '23505')), isTrue);
    expect(container.read(codToastProvider)?.text, contains('échoué'));
    expect(reportUncaught(container, const SocketException('no route')), isTrue);
    expect(container.read(codToastProvider)?.text, contains('Pas de connexion'));
    expect(reportUncaught(container, TimeoutException('slow')), isTrue);
    expect(reportUncaught(container, const ApiException(ApiErrorKind.server)), isTrue);
    expect(container.read(codToastProvider)?.text, contains('serveur'));
    expect(reportUncaught(container, StateError('a bug')), isFalse, reason: 'a programming error is not hidden behind a toast');
  });
}
