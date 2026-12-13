import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;

const apiBase = String.fromEnvironment('API_BASE', defaultValue: 'https://app.thrworker.com');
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
  /// 'employee' or 'manager' (HR / executive); decides which app shell opens.
  static String role = 'employee';
  /// e.g. "HR · ชื่อ" for the manager header pill.
  static String managerLabel = '';
  static void Function()? onUnauthorized;

  static Future<bool> loadToken() async {
    _token = await _storage.read(key: 'token');
    role = await _storage.read(key: 'role') ?? 'employee';
    managerLabel = await _storage.read(key: 'mlabel') ?? '';
    return _token != null;
  }

  static Future<void> logout() async {
    _token = null;
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'role');
    await _storage.delete(key: 'mlabel');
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
              : method == 'DELETE'
                  ? http.delete(uri, headers: headers)
                  : method == 'PUT'
                      ? http.put(uri, headers: headers, body: jsonEncode(body ?? {}))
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
    role = 'employee';
    await _storage.write(key: 'token', value: _token);
    await _storage.write(key: 'role', value: role);
    return data['mustChangePassword'] == true;
  }

  static Future<void> loginManager(String username, String password) async {
    final data = await _send('POST', 'manager/login', {'username': username, 'password': password});
    _token = data['token'] as String;
    role = 'manager';
    managerLabel = '${data['role'] == 'executive' ? 'ผู้บริหาร' : 'HR'} · ${data['name']}';
    await _storage.write(key: 'token', value: _token);
    await _storage.write(key: 'role', value: role);
    await _storage.write(key: 'mlabel', value: managerLabel);
  }

  static Future<Map<String, dynamic>> managerOverview([int range = 7]) async => Map<String, dynamic>.from(await _send('GET', 'manager/overview?range=$range'));
  static Future<Map<String, dynamic>> managerAttendance(String date) async => Map<String, dynamic>.from(await _send('GET', 'manager/attendance?date=$date'));
  static Future<Map<String, dynamic>> managerEmployees(String q, String branch) async =>
      Map<String, dynamic>.from(await _send('GET', 'manager/employees?q=${Uri.encodeQueryComponent(q)}&branch=${Uri.encodeQueryComponent(branch)}'));
  static Future<Map<String, dynamic>> managerEmployee(String id) async => Map<String, dynamic>.from(await _send('GET', 'manager/employees/$id'));
  static String managerPhotoUrl(String id) => '$apiBase/api/v1/manager/photo/$id';
  static Future<Map<String, dynamic>> managerApprovals(String tab, bool done) async =>
      Map<String, dynamic>.from(await _send('GET', 'manager/approvals?tab=$tab&done=${done ? 1 : 0}'));
  static Future<void> managerDecide(String kind, String id, String decision, String note) =>
      _send('POST', 'manager/decide', {'kind': kind, 'id': id, 'decision': decision, 'note': note});

  static Future<List> managerAnnouncements() async => (await _send('GET', 'manager/announcements'))['rows'] as List;
  static Future<void> managerPostAnnouncement(String title, String body) => _send('POST', 'manager/announcements', {'title': title, 'body': body});
  static Future<void> managerDeleteAnnouncement(String id) => _send('DELETE', 'manager/announcements?id=${Uri.encodeQueryComponent(id)}');
  static Future<Map<String, dynamic>> managerHolidays() async => Map<String, dynamic>.from(await _send('GET', 'manager/holidays'));
  static Future<void> managerSaveHoliday(String date, String name) => _send('POST', 'manager/holidays', {'date': date, 'name': name});
  static Future<void> managerDeleteHoliday(String date) => _send('DELETE', 'manager/holidays?date=$date');

  static Future<Map<String, dynamic>> managerTasks(String status) async => Map<String, dynamic>.from(await _send('GET', 'manager/tasks?status=$status'));
  static Future<void> managerDeleteTask(String id) => _send('DELETE', 'manager/tasks?id=${Uri.encodeQueryComponent(id)}');
  static Future<void> managerCreateTask(Map<String, dynamic> body) => _send('POST', 'manager/tasks', body);
  static Future<void> managerCreateFor(Map<String, dynamic> body) => _send('POST', 'manager/create', body);

  static Future<Map<String, dynamic>> managerEmployeeForm(String id) async => Map<String, dynamic>.from(await _send('GET', 'manager/employees/$id/edit'));
  static Future<void> managerSaveEmployee(String? id, Map<String, dynamic> body) => id == null ? _send('POST', 'manager/employees', body) : _send('PUT', 'manager/employees/$id/edit', body);
  static Future<void> managerResetPassword(String id, String password) => _send('POST', 'manager/employees/$id/password', {'password': password});

  static Future<Map<String, dynamic>> managerPayroll(String month) async => Map<String, dynamic>.from(await _send('GET', 'manager/payroll?month=$month'));
  static Future<void> managerPayrollAct(Map<String, dynamic> body) => _send('POST', 'manager/payroll', body);
  /// One-minute link to a leave attachment (kind 'leave') or a task photo (kind 'task', n = index) for HR / executives.
  static Future<Map<String, dynamic>> managerFileLink(String kind, String id, [int n = 0, String doc = '']) async =>
      Map<String, dynamic>.from(await _send('GET', 'manager/files?kind=$kind&id=${Uri.encodeQueryComponent(id)}&n=$n&doc=${Uri.encodeQueryComponent(doc)}'));

  // HR history, files, photo, AI report, PDPA, own password (employee detail for HR / executives)
  static Future<List> managerRecords(String id) async => (await _send('GET', 'manager/employees/$id/records'))['rows'] as List;
  static Future<void> managerAddRecord(String id, Map<String, dynamic> body) => _send('POST', 'manager/employees/$id/records', body);
  static Future<List> managerEmployeeDocs(String id) async => (await _send('GET', 'manager/employees/$id/documents'))['rows'] as List;
  static Future<void> managerDeleteEmployeeDoc(String id, String doc) => _send('DELETE', 'manager/employees/$id/documents?doc=$doc');
  static Future<Map<String, dynamic>> managerAiReport(String id, String month) async => Map<String, dynamic>.from(await _send('GET', 'manager/employees/$id/ai?month=$month'));
  static Future<Map<String, dynamic>> managerAiGenerate(String id, String month) async {
    final uri = Uri.parse('$apiBase/api/v1/manager/employees/$id/ai');
    http.Response res;
    try {
      res = await http.post(uri, headers: {'content-type': 'application/json', 'authorization': 'Bearer $_token'}, body: jsonEncode({'month': month})).timeout(const Duration(seconds: 90));
    } catch (_) {
      throw ApiException('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ หรือ AI ใช้เวลานานเกินไป', 0);
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 400) throw ApiException((data is Map ? data['error'] : null)?.toString() ?? 'เกิดข้อผิดพลาด', res.statusCode);
    return Map<String, dynamic>.from(data as Map);
  }
  static Future<Map<String, dynamic>> managerPayrollAi(String month) async => Map<String, dynamic>.from(await _send('GET', 'manager/payroll/ai?month=$month'));
  static Future<Map<String, dynamic>> managerPayrollAiGenerate(String month) => _postLong('manager/payroll/ai', {'month': month});
  static Future<Map<String, dynamic>> managerAiSettings() async => Map<String, dynamic>.from(await _send('GET', 'manager/ai'));
  /// Asks the AI about the employee data. history = [{role: user|assistant, content}]. Counts as one AI call.
  static Future<Map<String, dynamic>> managerAiChat(String chatId, String question) => _postLong('manager/ai/chat', {'chatId': chatId, 'question': question});
  static Future<List> managerAiChats() async => (await _send('GET', 'manager/ai/chat'))['chats'] as List;
  static Future<List> managerAiChatMessages(String id) async => (await _send('GET', 'manager/ai/chat?id=${Uri.encodeQueryComponent(id)}'))['messages'] as List;
  static Future<void> managerAiChatDelete(String id) => _send('DELETE', 'manager/ai/chat?id=${Uri.encodeQueryComponent(id)}');
  static Future<Map<String, dynamic>> managerAiAction(Map<String, dynamic> body) => _postLong('manager/ai', body);
  /// POST that may wait on a third-party AI call (up to 90 s).
  static Future<Map<String, dynamic>> _postLong(String path, Map<String, dynamic> body) async {
    http.Response res;
    try {
      res = await http.post(Uri.parse('$apiBase/api/v1/$path'), headers: {'content-type': 'application/json', 'authorization': 'Bearer $_token'}, body: jsonEncode(body)).timeout(const Duration(seconds: 90));
    } catch (_) {
      throw ApiException('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ หรือ AI ใช้เวลานานเกินไป', 0);
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 400) throw ApiException((data is Map ? data['error'] : null)?.toString() ?? 'เกิดข้อผิดพลาด', res.statusCode);
    return Map<String, dynamic>.from(data as Map);
  }
  static Future<Map<String, dynamic>> managerIntegrations() async => Map<String, dynamic>.from(await _send('GET', 'manager/integrations'));
  static Future<Map<String, dynamic>> managerIntegrationAction(Map<String, dynamic> body) => _postLong('manager/integrations', body);
  static Future<void> managerAnonymize(String id, String code) => _send('POST', 'manager/employees/$id/anonymize', {'code': code});
  /// Changes the signed-in manager's own password; the old token stops working, so the caller signs out afterwards.
  static Future<void> managerChangeOwnPassword(String current, String next) => _send('POST', 'manager/me/password', {'current': current, 'next': next});

  /// Multipart upload for HR (profile photo: field 'file' only; employee document: plus kind/title).
  static Future<void> managerUpload(String path, String filePath, Map<String, String> fields) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase/api/v1/$path'))
      ..headers['authorization'] = 'Bearer $_token'
      ..fields.addAll(fields)
      ..files.add(await http.MultipartFile.fromPath('file', filePath, contentType: _attachmentType(filePath)));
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
  static Future<Map<String, dynamic>> managerSettings() async => Map<String, dynamic>.from(await _send('GET', 'manager/settings'));
  static Future<void> managerSaveSettings(Map<String, dynamic> body) => _send('POST', 'manager/settings', body);

  static Future<Map<String, dynamic>> managerAudit() async => Map<String, dynamic>.from(await _send('GET', 'manager/audit'));
  static Future<List> managerBranches() async => (await _send('GET', 'manager/branches'))['rows'] as List;
  static Future<void> managerSaveBranch(Map<String, dynamic> body) => _send('POST', 'manager/branches', body);
  static Future<Map<String, dynamic>> managerUsers() async => Map<String, dynamic>.from(await _send('GET', 'manager/users'));
  static Future<void> managerSaveUser(Map<String, dynamic> body) => _send('POST', 'manager/users', body);
  static Future<void> managerDeleteUser(String id) => _send('DELETE', 'manager/users?id=${Uri.encodeQueryComponent(id)}');
  static Future<Map<String, dynamic>> managerDocuments(String branch) async => Map<String, dynamic>.from(await _send('GET', 'manager/documents?branch=${Uri.encodeQueryComponent(branch)}'));
  static Future<void> managerResetDocuments(String branch) => _send('DELETE', 'manager/documents?branch=${Uri.encodeQueryComponent(branch)}');
  static String managerDocAssetUrl(String which, String branch, String v) => '$apiBase/api/v1/manager/documents/asset/$which?branch=${Uri.encodeQueryComponent(branch)}&v=$v';
  static Future<void> managerSaveDocuments(Map<String, String> fields, {String? logoPath, String? signaturePath}) =>
      _multipart('manager/documents', fields, {'logoFile': ?logoPath, 'signatureFile': ?signaturePath});
  static Future<void> managerAttachProof(String id, String filePath) => _multipart('manager/proof', {'id': id}, {'file': filePath});

  /// Downloads a monthly Excel report to a temp file and returns its path.
  static Future<String> managerReport(String month, String type, String dir) async {
    http.Response res;
    try {
      res = await http.get(Uri.parse('$apiBase/m/reports/export?month=$month&type=$type'), headers: {'authorization': 'Bearer $_token'}).timeout(const Duration(seconds: 60));
    } catch (_) {
      throw ApiException('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบอินเทอร์เน็ต', 0);
    }
    if (res.statusCode == 401) { await logout(); onUnauthorized?.call(); }
    if (res.statusCode >= 400) throw ApiException(res.statusCode == 403 ? 'ไม่มีสิทธิ์ดาวน์โหลดรายงานนี้' : 'ดาวน์โหลดไม่สำเร็จ', res.statusCode);
    final file = File('$dir/${type == 'all' ? 'report' : type}-$month.xlsx');
    await file.writeAsBytes(res.bodyBytes);
    return file.path;
  }

  static Future<void> _multipart(String path, Map<String, String> fields, Map<String, String> files) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase/api/v1/$path'))
      ..headers['authorization'] = 'Bearer $_token'
      ..fields.addAll(fields);
    for (final e in files.entries) { req.files.add(await http.MultipartFile.fromPath(e.key, e.value)); }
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
  /// Hands in a task with a note and up to 3 photos (multipart); without photos it is the plain JSON call.
  static Future<void> submitTask(String id, String note, List<String> filePaths) async {
    if (filePaths.isEmpty) return setTaskStatus(id, 'submitted', note);
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase/api/v1/tasks/status'))
      ..headers['authorization'] = 'Bearer $_token'
      ..fields.addAll({'id': id, 'status': 'submitted', 'note': note});
    for (final p in filePaths) {
      req.files.add(await http.MultipartFile.fromPath('files', p, contentType: _attachmentType(p)));
    }
    http.Response res;
    try {
      res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 90)));
    } catch (_) {
      throw ApiException('เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบอินเทอร์เน็ต', 0);
    }
    if (res.statusCode == 401) { await logout(); onUnauthorized?.call(); }
    if (res.statusCode >= 400) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      throw ApiException((data is Map ? data['error'] : null)?.toString() ?? 'เกิดข้อผิดพลาด', res.statusCode);
    }
  }
  static Future<void> saveReport(String text) => _send('POST', 'tasks/report', {'text': text});
  static Future<Map<String, dynamic>> calendar(String month) async => Map<String, dynamic>.from(await _send('GET', 'calendar?m=$month'));
  static Future<String> webLink(String path) async => (await _send('POST', 'web-link', {'path': path}))['url'] as String;
  static Future<Map<String, dynamic>> notifications() async => Map<String, dynamic>.from(await _send('GET', 'notifications'));
  static Future<void> readNotices([String? id]) => _send('POST', 'notifications', id == null ? {} : {'id': id});
  /// The server only accepts JPG/PNG/WebP/PDF and checks the declared type, so state it explicitly (by extension) instead of relying on guessing.
  static MediaType _attachmentType(String path) {
    final ext = path.split('.').last.toLowerCase();
    return switch (ext) {
      'pdf' => MediaType('application', 'pdf'),
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  /// Leave request with an optional attachment (medical certificate) sent as multipart.
  static Future<void> submitLeaveWithFile(Map<String, String> fields, String filePath) async {
    final req = http.MultipartRequest('POST', Uri.parse('$apiBase/api/v1/leaves'))
      ..headers['authorization'] = 'Bearer $_token'
      ..fields.addAll(fields)
      ..files.add(await http.MultipartFile.fromPath('file', filePath, contentType: _attachmentType(filePath)));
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
}
