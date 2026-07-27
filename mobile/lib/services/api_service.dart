import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

typedef TokenGetter = Future<String?> Function();

class ApiService {
  ApiService({this.getIdToken, this.getDevFirebaseUid});

  final TokenGetter? getIdToken;
  final String? Function()? getDevFirebaseUid;

  String get base {
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    if (fromDefine.isNotEmpty) {
      return fromDefine.replaceAll(RegExp(r'/$'), '');
    }
    return dotenv.env['API_BASE_URL']?.replaceAll(RegExp(r'/$'), '') ?? 'http://localhost:4000';
  }

  Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    final token = await getIdToken?.call();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    } else if (dotenv.env['DEV_AUTH_BYPASS'] == '1') {
      headers['x-dev-firebase-uid'] =
          getDevFirebaseUid?.call() ?? dotenv.env['DEV_FIREBASE_UID'] ?? 'dev_firebase_user_1';
    }
    return headers;
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final uri = Uri.parse('$base$path').replace(queryParameters: query);
    final res = await http.get(uri, headers: await _headers());
    return _decode(res);
  }

  Future<dynamic> post(String path, [Object? body]) async {
    final uri = Uri.parse('$base$path');
    final res = await http.post(
      uri,
      headers: await _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(res);
  }

  Future<dynamic> put(String path, [Object? body]) async {
    final uri = Uri.parse('$base$path');
    final res = await http.put(
      uri,
      headers: await _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(res);
  }

  Future<dynamic> patch(String path, [Object? body]) async {
    final uri = Uri.parse('$base$path');
    final res = await http.patch(
      uri,
      headers: await _headers(),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(res);
  }

  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    String fileField = 'photo',
    List<int>? fileBytes,
    String? filename,
    String mimeType = 'image/jpeg',
  }) async {
    final uri = Uri.parse('$base$path');
    final req = http.MultipartRequest('POST', uri);
    final h = await _headers();
    h.remove('Content-Type');
    req.headers.addAll(h);
    req.fields.addAll(fields);
    if (fileBytes != null && fileBytes.isNotEmpty) {
      req.files.add(
        http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: filename ?? 'photo.jpg',
          contentType: MediaType.parse(mimeType),
        ),
      );
    }
    final streamed = await req.send();
    final res = await http.Response.fromStream(streamed);
    return _decode(res);
  }

  dynamic _decode(http.Response res) {
    final text = res.body;
    if (text.isEmpty) {
      if (res.statusCode >= 400) {
        throw ApiException(res.statusCode, 'Request failed');
      }
      return null;
    }
    final data = jsonDecode(text);
    if (res.statusCode >= 400) {
      throw ApiException(res.statusCode, data is Map ? '${data['error']}' : text);
    }
    return data;
  }
}

class ApiException implements Exception {
  ApiException(this.status, this.message);
  final int status;
  final String message;

  @override
  String toString() => 'ApiException($status): $message';
}
