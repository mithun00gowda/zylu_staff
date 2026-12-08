import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// A failure that is safe to show to the user.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// HTTP 422 from Laravel validation: `{"message": ..., "errors": {"field": ["msg"]}}` (FR-18).
class ValidationException extends ApiException {
  ValidationException(super.message, this.errors) : super(statusCode: 422);

  final Map<String, List<String>> errors;

  String? firstError(String field) => errors[field]?.firstOrNull;
}

/// Thin JSON-over-HTTP wrapper. The [http.Client] is injected so tests can pass a MockClient.
class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;
  static const _timeout = Duration(seconds: 10);
  static const _headers = {'Accept': 'application/json', 'Content-Type': 'application/json'};

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl$path').replace(queryParameters: (query == null || query.isEmpty) ? null : query);

  Future<Map<String, dynamic>> getJson(String path, {Map<String, String>? query}) =>
      _send(() => _client.get(_uri(path, query), headers: _headers));

  Future<Map<String, dynamic>> postJson(String path, Map<String, dynamic> body) =>
      _send(() => _client.post(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<Map<String, dynamic>> putJson(String path, Map<String, dynamic> body) =>
      _send(() => _client.put(_uri(path), headers: _headers, body: jsonEncode(body)));

  Future<void> delete(String path) => _send(() => _client.delete(_uri(path), headers: _headers));

  Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
    } on http.ClientException {
      throw ApiException('Could not reach the server. Is the API running at $baseUrl?');
    }

    if (response.statusCode == 204) return const {};

    Map<String, dynamic>? body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      body = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300 && body != null) return body;

    final message = (body?['message'] as String?) ?? 'Unexpected server response (${response.statusCode}).';
    if (response.statusCode == 422 && body?['errors'] is Map) {
      final errors = (body!['errors'] as Map).map(
        (k, v) => MapEntry(k as String, (v as List).map((e) => e.toString()).toList()),
      );
      throw ValidationException(message, errors);
    }
    throw ApiException(message, statusCode: response.statusCode);
  }

  void close() => _client.close();
}
