import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiError implements Exception {
  ApiError(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

class Api {
  static String server = '127.0.0.1:8080', code = '';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    server = p.getString('server') ?? server;
    code = p.getString('code') ?? '';
  }

  static Future<void> pair(String s, String c) async {
    server = s;
    code = c;
    final p = await SharedPreferences.getInstance();
    await p.setString('server', s);
    await p.setString('code', c);
  }

  static Future<dynamic> call(String path, [Object? body]) async {
    final url = Uri.parse('http://$server/$path');
    final headers = {'X-Key': code, 'Content-Type': 'application/json'};
    final r = await (body == null ? http.get(url, headers: headers) : http.post(url, headers: headers, body: jsonEncode(body)))
        .timeout(const Duration(seconds: 15));
    final data = jsonDecode(utf8.decode(r.bodyBytes));
    if (r.statusCode != 200) throw ApiError(r.statusCode, '${data['detail']}');
    return data;
  }
}
