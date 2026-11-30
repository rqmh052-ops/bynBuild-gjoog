import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class Api {
  // ضع هنا رابط السيرفر الخاص بك على Railway (ويمكن تغييره أيضاً من داخل التطبيق)
  static const String defaultServerUrl = 'https://bynbuild-sre-production.up.railway.app';

  static String baseUrl = defaultServerUrl;
  static int uid = 0;

  static Future<void> loadSaved() async {
    final sp = await SharedPreferences.getInstance();
    final savedUrl = sp.getString('server_url') ?? '';
    if (savedUrl.isNotEmpty) baseUrl = _cleanUrl(savedUrl);
    uid = sp.getInt('uid') ?? 0;
  }

  static Future<void> setServerUrl(String url) async {
    baseUrl = _cleanUrl(url);
    final sp = await SharedPreferences.getInstance();
    await sp.setString('server_url', baseUrl);
  }

  static Future<void> setUid(int id) async {
    uid = id;
    final sp = await SharedPreferences.getInstance();
    if (id > 0) {
      await sp.setInt('uid', id);
    } else {
      await sp.remove('uid');
    }
  }

  static String _cleanUrl(String u) {
    var s = u.trim();
    while (s.endsWith('/')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.isNotEmpty && !s.startsWith('http://') && !s.startsWith('https://')) {
      s = 'https://$s';
    }
    return s;
  }

  static String mediaUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$baseUrl$path';
  }

  static Map<String, String> get _headers => {
        'Content-Type': 'application/json; charset=utf-8',
        'x-uid': '$uid',
      };

  static dynamic _parse(http.Response res) {
    final text = utf8.decode(res.bodyBytes);
    dynamic data;
    try {
      data = jsonDecode(text);
    } catch (_) {
      data = text;
    }
    if (res.statusCode >= 400) {
      final msg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'خطأ في الاتصال (${res.statusCode})';
      throw Exception(msg);
    }
    return data;
  }

  static Future<dynamic> get(String path) async {
    final res = await http
        .get(Uri.parse('$baseUrl$path'), headers: _headers)
        .timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http
        .post(
          Uri.parse('$baseUrl$path'),
          headers: _headers,
          body: jsonEncode(body ?? {}),
        )
        .timeout(const Duration(seconds: 20));
    return _parse(res);
  }

  static Future<bool> ping() async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/'))
          .timeout(const Duration(seconds: 10));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<String> uploadFile(String filePath) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
    req.headers['x-uid'] = '$uid';
    req.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await req.send().timeout(const Duration(seconds: 40));
    final res = await http.Response.fromStream(streamed);
    final data = _parse(res);
    return (data['url'] ?? '').toString();
  }

  // ── الحسابات
  static Future<Map<String, dynamic>> signup(
      String name, String handle, String city) async {
    final r = await post('/signup', {'name': name, 'handle': handle, 'city': city});
    return Map<String, dynamic>.from(r);
  }

  static Future<Map<String, dynamic>> login(String handle) async {
    final r = await post('/login', {'handle': handle});
    return Map<String, dynamic>.from(r);
  }

  static Future<Map<String, dynamic>> getUser(int id) async =>
      Map<String, dynamic>.from(await get('/user/$id'));

  static Future<Map<String, dynamic>> updateUser(
      int id, Map<String, dynamic> fields) async =>
      Map<String, dynamic>.from(await post('/user/$id/update', fields));

  static Future<List<Map<String, dynamic>>> searchUsers(String q) async {
    final r = await get('/users/search?s=${Uri.encodeQueryComponent(q)}');
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<Map<String, dynamic>> getProfile(int id) async =>
      Map<String, dynamic>.from(await get('/profile/$id'));

  // ── المنشورات
  static Future<List<Map<String, dynamic>>> getPosts(
      {String mode = '', int? id, String s = ''}) async {
    final q = <String>[];
    if (mode.isNotEmpty) q.add('mode=$mode');
    if (id != null) q.add('id=$id');
    if (s.isNotEmpty) q.add('s=${Uri.encodeQueryComponent(s)}');
    final suffix = q.isEmpty ? '' : '?${q.join('&')}';
    final r = await get('/posts$suffix');
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<void> createPost(String text, {String media = '', String mtype = ''}) =>
      post('/posts', {'text': text, 'media': media, 'mtype': mtype});

  static Future<void> editPost(int id, String text) =>
      post('/posts/$id/edit', {'text': text});

  static Future<void> deletePost(int id) => post('/posts/$id/delete');
  static Future<void> toggleLike(int id) => post('/posts/$id/like');
  static Future<void> toggleSave(int id) => post('/posts/$id/save');

  // ── التعليقات
  static Future<List<Map<String, dynamic>>> getComments(int pid) async {
    final r = await get('/posts/$pid/comments');
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<void> addComment(int pid, String text, {int parent = 0}) =>
      post('/posts/$pid/comments', {'text': text, 'parent': parent});

  static Future<void> deleteComment(int id) => post('/comments/$id/delete');

  // ── المتابعة والحظر
  static Future<void> toggleFollow(int id) => post('/follow/$id');
  static Future<void> blockUser(int id) => post('/block/$id');

  // ── الإشعارات
  static Future<List<Map<String, dynamic>>> getNotifs() async {
    final r = await get('/notifs');
    return List<Map<String, dynamic>>.from(r);
  }

  static Future<int> getNotifCount() async {
    final r = await get('/notifs/count');
    return (r['n'] as num?)?.toInt() ?? 0;
  }

  static Future<void> markNotifsRead() => post('/notifs/read');

  // ── البلاغات والتوثيق والإدارة
  static Future<void> report(String kind, int target, String reason) =>
      post('/reports', {'kind': kind, 'target': target, 'reason': reason});

  static Future<void> requestVerify(String text) =>
      post('/verify-request', {'text': text});

  static Future<Map<String, dynamic>> getAdmin() async =>
      Map<String, dynamic>.from(await get('/admin'));

  static Future<void> decideVerify(int id, bool ok, {String reason = ''}) =>
      post('/admin/verify/$id', {'ok': ok, 'reason': reason});

  static Future<void> handleReport(int id, String action) =>
      post('/admin/report/$id', {'action': action});
}
