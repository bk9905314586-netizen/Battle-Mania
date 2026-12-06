import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'constants.dart';
import 'l10n.dart';

class ApiException implements Exception {
  final String message;
  final String code;
  final int status;
  final Map<String, String> errors;
  ApiException(this.message, this.code, this.status, [this.errors = const {}]);

  /// Message in the user's language when we have a translation for the error code.
  String get text {
    final tr = L.t('err_$code');
    return tr == 'err_$code' ? message : tr;
  }

  @override
  String toString() => message;
}

List<Map<String, dynamic>> asList(dynamic v) =>
    (v as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

Map<String, dynamic> asMap(dynamic v) => Map<String, dynamic>.from((v as Map?) ?? {});

double toD(dynamic v) => v is num ? v.toDouble() : (double.tryParse('${v ?? 0}') ?? 0);
int toI(dynamic v) => v is num ? v.toInt() : (int.tryParse('${v ?? 0}') ?? 0);

class Api {
  static String? token;
  static void Function()? onUnauthorized;

  static Map<String, String> _headers({bool json = true}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  static Uri _uri(String path, [Map<String, dynamic>? q]) {
    final u = Uri.parse(kApiBase + path);
    if (q == null || q.isEmpty) return u;
    return u.replace(queryParameters: q.map((k, v) => MapEntry(k, '$v')));
  }

  /// Returns the "data" object of a successful response.
  static Future<Map<String, dynamic>> get(String path, {Map<String, dynamic>? q}) async {
    final j = await _send(() => http.get(_uri(path, q), headers: _headers(json: false)));
    return asMap(j['data']);
  }

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic> body = const {}]) async {
    final j = await _send(() => http.post(_uri(path), headers: _headers(), body: jsonEncode(body)));
    return asMap(j['data']);
  }

  static Future<Map<String, dynamic>> upload(String path, String field, String filePath) async {
    final j = await _send(() async {
      final req = http.MultipartRequest('POST', _uri(path));
      req.headers.addAll(_headers(json: false));
      req.files.add(await http.MultipartFile.fromPath(field, filePath));
      return http.Response.fromStream(await req.send());
    });
    return asMap(j['data']);
  }

  static Future<Map<String, dynamic>> _send(Future<http.Response> Function() fn) async {
    http.Response r;
    try {
      r = await fn().timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ApiException('Request timed out', 'timeout', 0);
    } on SocketException {
      throw ApiException('No internet connection', 'network_error', 0);
    } catch (_) {
      throw ApiException('Network error', 'network_error', 0);
    }
    Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException('Server error', 'server_error', r.statusCode);
    }
    if (j['success'] == true) return j;
    final code = (j['code'] ?? 'error').toString();
    if (r.statusCode == 401 && code == 'unauthorized') onUnauthorized?.call();
    final errs = <String, String>{};
    if (j['errors'] is Map) {
      (j['errors'] as Map).forEach((k, v) => errs['$k'] = '$v');
    }
    throw ApiException((j['message'] ?? 'Error').toString(), code, r.statusCode, errs);
  }
}
