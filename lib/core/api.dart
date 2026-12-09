import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://workhrapp.vercel.app');
const _storage = FlutterSecureStorage();

class ApiException implements Exception {
  final String message;
  final int status;
  ApiException(this.message, this.status);
  @override
  String toString() => message;
}

class Api {
  static String? _token;
  static void Function()? onUnauthorized;

  static Future<bool> loadToken() async {
    _token = await _storage.read(key: 'token');
    return _token != null;
  }

  static Future<void> logout() async {
    _token = null;
    await _storage.delete(key: 'token');
  }

  static Future<dynamic> _send(String method, String path, [Map<String, dynamic>? body]) async {
    final uri = Uri.parse('$apiBase/api/v1/$path');
    final headers = {
      'content-type': 'application/json',
      if (_token != null) 'authorization': 'Bearer $_token',
    };
    http.Response res;
    try {
      res = await (method == 'GET'
              ? http.get(uri, headers: headers)
              : http.post(uri, headers: headers, body: jsonEncode(body ?? {})))
          .timeout(const Duration(seconds: 20));
    } catch (_) {
      throw ApiException('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบอินเทอร์เน็ต', 0);
    }
    final data = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode == 401 && _token != null) {
      await logout();
      onUnauthorized?.call();
    }
    if (res.statusCode >= 400) {
      throw ApiException((data is Map ? data['error'] : null)?.toString() ?? 'เกิดข้อผิดพลาด', res.statusCode);
    }
    return data;
  }

  static Future<bool> login(String code, String password) async {
    final data = await _send('POST', 'auth/login', {'employeeCode': code, 'password': password});
    _token = data['token'] as String;
    await _storage.write(key: 'token', value: _token);
    return data['mustChangePassword'] == true;
  }

  static Future<Map<String, dynamic>> home() async => Map<String, dynamic>.from(await _send('GET', 'home'));
  static Future<Map<String, dynamic>> attendance(String month) async =>
      Map<String, dynamic>.from(await _send('GET', 'attendance?month=$month'));
  static Future<Map<String, dynamic>> profile() async => Map<String, dynamic>.from(await _send('GET', 'profile'));
  static String get avatarUrl => '$apiBase/api/v1/avatar';
  static Map<String, String> get authHeaders => {'authorization': 'Bearer $_token'};
  static Future<Map<String, dynamic>> me() async => Map<String, dynamic>.from(await _send('GET', 'me'));
  static Future<Map<String, dynamic>> leaves() async => Map<String, dynamic>.from(await _send('GET', 'leaves'));
  static Future<void> submitLeave(Map<String, dynamic> body) => _send('POST', 'leaves', body);
  static Future<List> requests() async => (await _send('GET', 'requests'))['requests'] as List;
  static Future<void> submitRequest(Map<String, dynamic> body) => _send('POST', 'requests', body);
  static Future<List> payslips() async => (await _send('GET', 'payslips'))['payslips'] as List;
  static Future<void> changePassword(String current, String next) async {
    final data = await _send('POST', 'change-password', {'current': current, 'next': next});
    _token = data['token'] as String;
    await _storage.write(key: 'token', value: _token);
  }
  static Future<Map<String, dynamic>> tasks() async => Map<String, dynamic>.from(await _send('GET', 'tasks'));
  static Future<void> setTaskStatus(String id, String status, [String note = '']) => _send('POST', 'tasks/status', {'id': id, 'status': status, 'note': note});
  static Future<void> saveReport(String text) => _send('POST', 'tasks/report', {'text': text});
  static Future<Map<String, dynamic>> calendar(String month) async => Map<String, dynamic>.from(await _send('GET', 'calendar?m=$month'));
  static Future<String> webLink(String path) async => (await _send('POST', 'web-link', {'path': path}))['url'] as String;
  static Future<Map<String, dynamic>> notifications() async => Map<String, dynamic>.from(await _send('GET', 'notifications'));
  static Future<void> readNotices() => _send('POST', 'notifications', {});
  /// Leave request with an optional attachment (medical certificate) sent as multipart.
  static Future<void> submitLeaveWithFile(Map<String, String> fields, String filePath) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase/api/v1/leaves'))
      ..headers['authorization'] = 'Bearer $_token'
      ..fields.addAll(fields)
      ..files.add(await http.MultipartFile.fromPath('file', filePath));
    http.Response res;
    try {
      res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 60)));
    } catch (_) {
      throw ApiException('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบอินเทอร์เน็ต', 0);
    }
    if (res.statusCode == 401) { await logout(); onUnauthorized?.call(); }
    if (res.statusCode >= 400) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      throw ApiException((data is Map ? data['error'] : null)?.toString() ?? 'เกิดข้อผิดพลาด', res.statusCode);
    }
  }
  static Future<void> punch(String type) => _send('POST', 'punch', {'type': type});
}
