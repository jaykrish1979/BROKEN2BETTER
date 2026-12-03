import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  ApiException(this.statusCode, this.body, {this.uri});

  final int statusCode;
  final String body;
  final Uri? uri;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  @override
  String toString() => 'ApiException($statusCode): $body';
}

/// Shared HTTP helper. Sends JWT when present and keeps `X-User-Id` so the
/// OCR slice (PR #1) still authenticates before the Nest JWT slice lands.
class ApiClient {
  ApiClient({
    http.Client? client,
    required this.baseUrl,
    this.accessToken,
    this.userId,
    this.onUnauthorized,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  String baseUrl;
  String? accessToken;
  String? userId;
  Future<bool> Function()? onUnauthorized;

  Map<String, String> headers({bool json = true}) {
    return {
      if (json) 'Content-Type': 'application/json',
      if (json) 'Accept': 'application/json',
      if (accessToken != null && accessToken!.isNotEmpty)
        'Authorization': 'Bearer $accessToken',
      if (userId != null && userId!.isNotEmpty) 'X-User-Id': userId!,
    };
  }

  Uri uri(String path, [Map<String, String?>? query]) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final suffix = path.startsWith('/') ? path : '/$path';
    final u = Uri.parse('$root$suffix');
    if (query == null) return u;
    final filtered = <String, String>{
      for (final e in query.entries)
        if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
    };
    return u.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  Future<dynamic> get(String path, {Map<String, String?>? query}) {
    return _send(() => _client.get(uri(path, query), headers: headers()));
  }

  Future<dynamic> post(String path, {Object? body}) {
    return _send(
      () => _client.post(
        uri(path),
        headers: headers(),
        body: body == null ? null : jsonEncode(body),
      ),
    );
  }

  Future<dynamic> patch(String path, {Object? body}) {
    return _send(
      () => _client.patch(
        uri(path),
        headers: headers(),
        body: body == null ? null : jsonEncode(body),
      ),
    );
  }

  Future<dynamic> delete(String path) {
    return _send(() => _client.delete(uri(path), headers: headers()));
  }

  Future<dynamic> _send(Future<http.Response> Function() run, {bool retried = false}) async {
    late http.Response res;
    try {
      res = await run().timeout(const Duration(seconds: 15));
    } on SocketException catch (e) {
      throw ApiException(0, 'offline: $e');
    } on HttpException catch (e) {
      throw ApiException(0, 'offline: $e');
    }

    if (res.statusCode == 401 && !retried && onUnauthorized != null) {
      final ok = await onUnauthorized!();
      if (ok) return _send(run, retried: true);
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(res.statusCode, res.body, uri: res.request?.url);
    }
    if (res.body.isEmpty) return null;
    return jsonDecode(res.body);
  }
}
