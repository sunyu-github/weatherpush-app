import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  // 开发环境：WSL2 后端通过 Windows 主机 IP 访问
  // 真机调试改为你电脑的局域网 IP（如 192.168.x.x）
  // 模拟器用 10.0.2.2 (Android) 或 localhost (iOS)
  static const String _defaultBase = 'http://192.168.3.60:8080';

  String _baseUrl;
  String? _token;
  String? _userId;

  ApiClient({String? baseUrl}) : _baseUrl = baseUrl ?? _defaultBase;

  /// 从 SharedPreferences 恢复 token 和 userId
  Future<void> loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    _userId = prefs.getString('auth_user_id');
  }

  /// 保存 token 和 userId
  Future<void> setAuth(String token, String userId) async {
    _token = token;
    _userId = userId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('auth_user_id', userId);
  }

  /// 清除 token（登出）
  Future<void> clearToken() async {
    _token = null;
    _userId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_user_id');
  }

  bool get hasToken => _token != null;
  String get userId => _userId ?? 'unknown';

  Map<String, String> get _headers {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (_token != null) h['Authorization'] = 'Bearer $_token';
    if (_userId != null) h['X-User-ID'] = _userId!;
    return h;
  }

  // =========== 公开接口 ===========

  /// 手机号登录
  Future<Map<String, dynamic>> login(String phone, String code) async {
    final resp = await http.post(
      Uri.parse('$_baseUrl/api/v1/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phone': phone, 'code': code}),
    );
    final body = jsonDecode(resp.body) as Map<String, dynamic>;
    if (resp.statusCode != 200) throw ApiException(body['error'] ?? '登录失败');
    await setAuth(body['token'] as String, body['user_id'] as String? ?? phone);
    return body;
  }

  // =========== 受保护接口 ===========

  /// 实况天气
  Future<Map<String, dynamic>> getWeatherNow(String location) async {
    return (await _get('/api/v1/weather/now?location=$location')) as Map<String, dynamic>;
  }

  /// 7天预报
  Future<Map<String, dynamic>> getForecast(String location) async {
    return (await _get('/api/v1/weather/forecast?location=$location')) as Map<String, dynamic>;
  }

  /// 逐小时预报
  Future<Map<String, dynamic>> getHourly(String location) async {
    return (await _get('/api/v1/weather/hourly?location=$location')) as Map<String, dynamic>;
  }

  /// 预警
  Future<List<dynamic>> getAlert(String location) async {
    final resp = await _get('/api/v1/weather/alert?location=$location');
    return resp is List ? resp : [];
  }

  /// 批量查询
  Future<Map<String, dynamic>> getWeatherBatch(String locations) async {
    return (await _get('/api/v1/weather/batch?locations=$locations')) as Map<String, dynamic>;
  }

  /// 城市搜索
  Future<List<dynamic>> searchCity(String keyword) async {
    final resp = await _get('/api/v1/city/search?keyword=$keyword');
    return resp is List ? resp : [];
  }

  /// 实时天气检查
  Future<Map<String, dynamic>> realtimeCheck(
      String userId, double lat, double lng) async {
    return (await _post('/api/v1/push/realtime-check', {
      'user_id': userId,
      'lat': lat,
      'lng': lng,
    })) as Map<String, dynamic>;
  }

  /// 获取推送偏好
  Future<Map<String, dynamic>> getPushPref(String userId) async {
    return (await _get('/api/v1/push/preference?user_id=$userId')) as Map<String, dynamic>;
  }

  /// 更新推送偏好
  Future<Map<String, dynamic>> updatePushPref(
      String userId, Map<String, dynamic> pref) async {
    return (await _post('/api/v1/push/preference?user_id=$userId', pref)) as Map<String, dynamic>;
  }

  /// 注册设备推送 token
  Future<void> registerDevice(
      String userId, String token, String platform) async {
    await _post('/api/v1/push/register', {
      'user_id': userId,
      'token': token,
      'platform': platform,
    });
  }

  /// 发送聊天消息
  Future<Map<String, dynamic>> chat(String message, String cityId) async {
    return (await _post('/api/v1/chat/send', {
      'message': message,
      'city_id': cityId,
    })) as Map<String, dynamic>;
  }

  /// 获取聊天历史
  Future<Map<String, dynamic>> getChatHistory() async {
    return (await _get('/api/v1/chat/history')) as Map<String, dynamic>;
  }

  /// 清除聊天历史
  Future<void> clearChatHistory() async {
    await _del('/api/v1/chat/history');
  }

  /// 获取衣橱列表
  Future<Map<String, dynamic>> getCloset() async {
    return (await _get('/api/v1/closet')) as Map<String, dynamic>;
  }

  /// 添加衣橱单品
  Future<Map<String, dynamic>> addClosetItem(Map<String, dynamic> item) async {
    return (await _post('/api/v1/closet', item)) as Map<String, dynamic>;
  }

  /// 删除衣橱单品
  Future<void> deleteClosetItem(String id) async {
    await _del('/api/v1/closet?id=$id');
  }

  /// 上报位置
  Future<void> reportLocation(double lat, double lng) async {
    await _post('/api/v1/location/report', {
      'lat': lat,
      'lng': lng,
    });
  }

  /// 健康检查
  Future<Map<String, dynamic>> health() async {
    final resp = await http.get(Uri.parse('$_baseUrl/health'));
    return (jsonDecode(resp.body) as Map<String, dynamic>);
  }

  // =========== 底层 ===========

  Future<dynamic> _get(String path) async {
    final resp = await http.get(Uri.parse('$_baseUrl$path'), headers: _headers);
    return _handle(resp);
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final resp = await http.post(Uri.parse('$_baseUrl$path'),
        headers: _headers, body: jsonEncode(body));
    return _handle(resp);
  }

  Future<dynamic> _del(String path) async {
    final resp =
        await http.delete(Uri.parse('$_baseUrl$path'), headers: _headers);
    return _handle(resp);
  }

  dynamic _handle(http.Response resp) {
    if (resp.body.isEmpty) return null;
    final body = jsonDecode(resp.body);
    if (resp.statusCode == 200 || resp.statusCode == 201) return body;
    final msg = body is Map ? (body['error'] ?? '请求失败') : '请求失败';
    throw ApiException('$msg');
  }
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}
