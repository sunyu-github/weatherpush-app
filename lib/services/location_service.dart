import 'dart:async';
import 'package:geolocator/geolocator.dart';

class LocationService {
  static LocationService? _instance;
  factory LocationService() => _instance ??= LocationService._();
  LocationService._();

  Timer? _timer;
  Position? _lastPosition;
  bool _running = false;

  /// 当前监听回调
  void Function(double lat, double lng)? onLocationUpdate;

  /// 获取单次位置
  Future<Position?> getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) return null;
    }
    if (perm == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
    );
  }

  /// 启动定时上报（每30分钟）
  void startPeriodicReport(void Function(double lat, double lng) reporter) {
    if (_running) return;
    _running = true;

    // 立即上报一次
    _reportOnce(reporter);

    // 每30分钟上报一次
    _timer = Timer.periodic(const Duration(minutes: 30), (_) {
      _reportOnce(reporter);
    });
  }

  Future<void> _reportOnce(void Function(double lat, double lng) reporter) async {
    try {
      final pos = await getCurrentPosition();
      if (pos != null) {
        _lastPosition = pos;
        reporter(pos.latitude, pos.longitude);
        onLocationUpdate?.call(pos.latitude, pos.longitude);
      }
    } catch (_) {}
  }

  /// 停止上报
  void stop() {
    _timer?.cancel();
    _timer = null;
    _running = false;
  }

  /// 获取最后已知位置
  Position? get lastPosition => _lastPosition;

  bool get isRunning => _running;
}
