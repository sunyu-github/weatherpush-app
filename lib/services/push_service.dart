import 'package:shared_preferences/shared_preferences.dart';

class PushService {
  static PushService? _instance;
  factory PushService() => _instance ??= PushService._();
  PushService._();

  /// 保存推送 token（来自华为/小米/OPPO/Vivo/APNs SDK）
  Future<void> saveDeviceToken(String token, String platform) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('push_token_$platform', token);
  }

  /// 读取已保存的推送 token
  Future<String?> getDeviceToken(String platform) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('push_token_$platform');
  }

  /// 获取所有已注册的平台
  Future<List<String>> getRegisteredPlatforms() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    return keys
        .where((k) => k.startsWith('push_token_'))
        .map((k) => k.replaceFirst('push_token_', ''))
        .toList();
  }
}
