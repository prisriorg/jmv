import 'dart:convert';

import 'package:http/http.dart' as http;

const apiBaseUrl = 'https://jmv.devsri.com/api';

class ApiService {
  const ApiService._();

  static String? authToken;
  static void Function()? onUnauthorized;

  static Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$apiBaseUrl$path').replace(queryParameters: query);

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (authToken != null && authToken!.isNotEmpty)
      'Authorization': 'Bearer $authToken',
  };

  static void _checkUnauthorized(String path, int statusCode) {
    if (statusCode == 401 && !path.startsWith('/auth/')) {
      onUnauthorized?.call();
    }
  }

  static Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await http
        .get(_uri(path, query), headers: _headers)
        .timeout(const Duration(seconds: 8));
    _checkUnauthorized(path, res.statusCode);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('GET $path failed (${res.statusCode})');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<List<Map<String, dynamic>>> getList(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await http
        .get(_uri(path, query), headers: _headers)
        .timeout(const Duration(seconds: 8));
    _checkUnauthorized(path, res.statusCode);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('GET $path failed (${res.statusCode})');
    }
    final decoded = jsonDecode(res.body) as List<dynamic>;
    return decoded.cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await http
        .post(_uri(path), headers: _headers, body: jsonEncode(body))
        .timeout(const Duration(seconds: 8));
    _checkUnauthorized(path, res.statusCode);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('POST $path failed (${res.statusCode})');
    }
    if (res.body.isEmpty) return const {};
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<void> put(String path) async {
    final res = await http
        .put(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 8));
    _checkUnauthorized(path, res.statusCode);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('PUT $path failed (${res.statusCode})');
    }
  }

  static Future<void> delete(String path) async {
    final res = await http
        .delete(_uri(path), headers: _headers)
        .timeout(const Duration(seconds: 8));
    _checkUnauthorized(path, res.statusCode);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('DELETE $path failed (${res.statusCode})');
    }
  }
}
