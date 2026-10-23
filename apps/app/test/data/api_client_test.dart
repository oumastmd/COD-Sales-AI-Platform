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
}
