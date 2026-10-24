import 'dart:async';
import 'dart:convert';

import 'package:cod_sales_app/app/config.dart';
import 'package:cod_sales_app/data/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ApiClient _client(MockClientHandler handler, {String? token = 'jwt'}) =>
    ApiClient(
      baseUrl: 'http://api.test',
      accessToken: () => token,
      client: MockClient(handler),
    );

void main() {
  test('sends the seller token and decodes JSON', () async {
    late http.Request seen;
    final api = _client((request) async {
      seen = request;
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    expect(await api.post('/orders/1/validate', body: {'a': 1}), {'ok': true});
    expect(seen.headers['Authorization'], 'Bearer jwt');
    expect(seen.url.toString(), 'http://api.test/orders/1/validate');
    expect(jsonDecode(seen.body), {'a': 1});
  });

  test('translates each failure into a kind the screens can act on', () async {
    Future<ApiErrorKind> kindOf(int status) async {
      final api = _client(
        (_) async =>
            http.Response(jsonEncode({'error': 'order_changed'}), status),
      );
      try {
        await api.get('/x');
      } on ApiException catch (e) {
        return e.kind;
      }
      throw StateError('no error');
    }

    expect(await kindOf(401), ApiErrorKind.unauthorized);
    expect(await kindOf(403), ApiErrorKind.forbidden);
    expect(await kindOf(409), ApiErrorKind.conflict);
    expect(await kindOf(422), ApiErrorKind.rejected);
    expect(await kindOf(503), ApiErrorKind.server);
  });

  test('keeps the API error code, and survives a non-JSON body', () async {
    final api = _client(
      (_) async => http.Response('<html>bad gateway</html>', 502),
    );
    await expectLater(
      api.get('/x'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
    final coded = _client(
      (_) async => http.Response(jsonEncode({'error': 'order_changed'}), 409),
    );
    await expectLater(
      coded.get('/x'),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'order_changed'),
      ),
    );
  });

  test('a network failure is offline', () async {
    final api = _client((_) async => throw http.ClientException('no route'));
    await expectLater(
      api.get('/x'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.offline),
      ),
    );
  });

  test('demo is the default data source and the defaults are local', () {
    final config = AppConfig.fromEnvironment();
    expect(config.dataSource, DataSource.demo);
    expect(config.apiUrl, startsWith('http://127.0.0.1'));
  });

  test('sends the same POST once while it is on its way (a double tap on a slow button), and counts what is pending', () async {
    var requests = 0;
    final release = Completer<void>();
    final api = _client((request) async {
      requests++;
      await release.future;
      return http.Response(jsonEncode({'ok': true}), 200);
    });
    expect(api.pending.value, 0);
    final first = api.post('/escalations/e1/answer', body: {'text': 'Oui'});
    final second = api.post('/escalations/e1/answer', body: {'text': 'Oui'});
    final third = api.post('/escalations/e1/answer', body: {'text': 'Oui'});
    await Future<void>.delayed(Duration.zero);
    expect(api.pending.value, 1);
    release.complete();
    expect(await Future.wait([first, second, third]), [
      {'ok': true},
      {'ok': true},
      {'ok': true},
    ]);
    expect(requests, 1);
    expect(api.pending.value, 0);
    // Once finished, the same action may be sent again; another body is another request.
    await api.post('/escalations/e1/answer', body: {'text': 'Oui'});
    await api.post('/escalations/e1/answer', body: {'text': 'Non'});
    expect(requests, 3);
  });

  test('the counter goes back to zero when a request fails', () async {
    final api = _client((request) async => http.Response('{}', 500));
    await expectLater(api.post('/x'), throwsA(isA<ApiException>()));
    expect(api.pending.value, 0);
  });
}
