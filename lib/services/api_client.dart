import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'session_events.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.errors});
  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;
}

class ApiClient {
  ApiClient({this.token, this.onUnauthorized});
  final String? token;
  final Future<void> Function()? onUnauthorized;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) => _send('GET', path, query: query);
  Future<dynamic> post(String path, {Map<String, dynamic>? body}) => _send('POST', path, body: body);
  Future<dynamic> put(String path, {Map<String, dynamic>? body}) => _send('PUT', path, body: body);

  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? query, Map<String, dynamic>? body}) async {
    var uri = Uri.parse('${ApiConfig.baseUrl}/$path');
    if (query != null) uri = uri.replace(queryParameters: query.map((k, v) => MapEntry(k, '$v')));
    final headers = <String, String>{'Accept': 'application/json', 'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) request.body = jsonEncode(body);
      final streamed = await request.send().timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed);
      final decoded = response.body.isEmpty ? <String, dynamic>{} : jsonDecode(response.body);
      final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{'data': decoded};
      if (response.statusCode == 401 && token != null) await (onUnauthorized ?? SessionEvents.onUnauthorized)?.call();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(_message(map, response.statusCode), statusCode: response.statusCode,
            errors: map['errors'] is Map ? Map<String, dynamic>.from(map['errors']) : null);
      }
      return map['data'];
    } on ApiException { rethrow; }
    on SocketException { throw const ApiException('Unable to connect to GSYS. Check your network connection.'); }
    on TimeoutException { throw const ApiException('The GSYS server did not respond. Please try again.'); }
    on FormatException { throw const ApiException('GSYS returned an invalid response.'); }
    catch (_) { throw const ApiException('Unable to connect to GSYS. Check your network connection.'); }
  }

  String _message(Map<String, dynamic> body, int status) {
    final errors = body['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final value = errors.values.first;
      if (value is List && value.isNotEmpty) return value.first.toString();
    }
    if (body['message'] != null) return body['message'].toString();
    if (status == 403) return 'You do not have permission to access this record.';
    if (status == 404) return 'The requested record was not found.';
    if (status >= 500) return 'GSYS encountered a server error.';
    return 'The request could not be completed.';
  }
}
