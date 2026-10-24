import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Why a call to the API failed, in terms the screens can act on.
enum ApiErrorKind {
  /// 401: the session is gone or expired; go back to the sign-in.
  unauthorized,

  /// 403: the seller may not do this.
  forbidden,

  /// 409: the record changed in the meantime (an order validated elsewhere…); read it again.
  conflict,

  /// 400/404/422: the request itself is wrong.
  rejected,

  /// 5xx: the server failed.
  server,

  /// No network, or the server did not answer.
  offline,
}

class ApiException implements Exception {
  const ApiException(this.kind, {this.status, this.code, this.detail});

  final ApiErrorKind kind;
  final int? status;

  /// The API's error code when it sent one (`order_changed`…).
  final String? code;
  final String? detail;

  @override
  String toString() => 'ApiException($kind, status: $status, code: $code)';
}

/// The only door to the API (the seller's actions that have an effect). Adds the seller's Supabase token to every call.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.accessToken,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final String baseUrl;

  /// The current Supabase access token, or null when signed out.
  final String? Function() accessToken;
  final http.Client _client;
  final Duration timeout;

  /// How many requests are on their way: the app shows a progress bar while it is above zero, so every action reacts at once.
  final ValueNotifier<int> pending = ValueNotifier<int>(0);

  /// The same POST (same address, same body) sent while the first is still on its way is the first: a double tap, or four taps on a
  /// slow button, make ONE request (seen: four taps on « Envoyer à la cliente » made four requests).
  final Map<String, Future<Object?>> _inFlight = {};

  Future<Object?> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);
  Future<Object?> post(String path, {Object? body}) {
    final key = '$path|${body == null ? '' : jsonEncode(body)}';
    final running = _inFlight[key];
    if (running != null) return running;
    final request = _tracked(() => _send('POST', path, body: body));
    _inFlight[key] = request;
    return request.whenComplete(() => _inFlight.remove(key));
  }

  Future<Object?> _tracked(Future<Object?> Function() send) async {
    pending.value++;
    try {
      return await send();
    } finally {
      pending.value--;
    }
  }

  Future<Object?> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final request = http.Request(method, uri);
    final token = accessToken();
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
    } on TimeoutException {
      throw const ApiException(ApiErrorKind.offline);
    } on http.ClientException {
      throw const ApiException(ApiErrorKind.offline);
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(response.body);
    }
    throw _error(response);
  }

  ApiException _error(http.Response response) {
    String? code;
    String? detail;
    try {
      final json = jsonDecode(response.body);
      if (json is Map<String, Object?>) {
        code = json['error'] as String? ?? json['code'] as String?;
        detail = json['message'] as String?;
      }
    } on FormatException {
      // Not JSON (a proxy page…): the status alone tells enough.
    }
    final status = response.statusCode;
    final kind = switch (status) {
      401 => ApiErrorKind.unauthorized,
      403 => ApiErrorKind.forbidden,
      409 => ApiErrorKind.conflict,
      >= 500 => ApiErrorKind.server,
      _ => ApiErrorKind.rejected,
    };
    return ApiException(kind, status: status, code: code, detail: detail);
  }

  void close() {
    pending.dispose();
    _client.close();
  }
}
