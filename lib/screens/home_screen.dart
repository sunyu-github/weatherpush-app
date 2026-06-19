import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../services/location_service.dart';
import 'chat_screen.dart';
import 'settings_screen.dart';
import 'closet_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = ApiClient();
  final _locSvc = LocationService();
  final _cityCtrl = TextEditingController();

  Map<String, dynamic>? _weather;
  Map<String, dynamic>? _forecast;
  List<dynamic> _alerts = [];
  String _cityId = '101010100'; // 默认北京
  String _cityName = '北京';
  bool _loading = true;
  bool _locationFixed = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _api.loadToken();

    // 先获取位置
    final pos = await _locSvc.getCurrentPosition();
    if (pos != null) {
      // 上报位置到后端
      try {
        await _api.reportLocation(pos.latitude, pos.longitude);
        // 用位置做实时天气检查
        final check = await _api.realtimeCheck(_api.userId, pos.latitude, pos.longitude);
        if (check['need_alert'] == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(check['message'] ?? ''), backgroundColor: Colors.orange),
            );
          }
        }
        _locationFixed = true;
      } catch (_) {}
    }

    // 启动定时位置上报（每30分钟）
    _locSvc.startPeriodicReport((lat, lng) {
      _api.reportLocation(lat, lng).catchError((_) {});
    });

    await _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _api.getWeatherNow(_cityId),
        _api.getForecast(_cityId),
        _api.getAlert(_cityId),
      ]);
      setState(() {
        _weather = results[0] as Map<String, dynamic>;
        _forecast = results[1] as Map<String, dynamic>;
        _alerts = results[2] as List<dynamic>;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('获取天气失败: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _searchCity() async {
    final keyword = _cityCtrl.text.trim();
    if (keyword.isEmpty) return;
    try {
      final cities = await _api.searchCity(keyword);
      if (cities.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('未找到城市')));
        return;
      }
      if (mounted) {
        _showCityPicker(cities.cast<Map<String, dynamic>>());
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('搜索失败: $e')));
    }
  }

  void _showCityPicker(List<Map<String, dynamic>> cities) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => ListView(
        children: cities.map((c) => ListTile(
          title: Text(c['name'] ?? ''),
          subtitle: Text('${c['province'] ?? ''} ${c['adm2'] ?? ''}'),
          onTap: () {
            Navigator.pop(ctx);
            setState(() {
              _cityId = c['location_id'] ?? c['id'] ?? _cityId;
              _cityName = c['name'] ?? _cityName;
            });
            _fetchWeather();
          },
        )).toList(),
      ),
    );
  }

  @override
  void dispose() {
    _locSvc.stop();
    _cityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = theme.brightness == Brightness.dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text(_cityName),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchWeather,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchWeather,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _weather == null
                ? const Center(child: Text('暂无天气数据'))
                : _buildContent(theme),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'closet',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ClosetScreen())),
            child: const Icon(Icons.checkroom),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'chat',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(cityId: _cityId, cityName: _cityName))),
            child: const Icon(Icons.chat),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 预警横幅
          if (_alerts.isNotEmpty)
            ...(_alerts.map((a) => Card(
              color: Colors.red.shade50,
              child: ListTile(
                leading: const Icon(Icons.warning_amber, color: Colors.red),
                title: Text(a['title'] ?? '预警', style: const TextStyle(color: Colors.red)),
                subtitle: Text(a['detail'] ?? ''),
              ),
            ))),

          // 城市搜索
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cityCtrl,
                  decoration: const InputDecoration(
                    hintText: '搜索城市',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onSubmitted: (_) => _searchCity(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _searchCity, icon: const Icon(Icons.search)),
            ],
          ),
          const SizedBox(height: 16),

          // 实况天气
          if (_weather != null) _buildNowCard(theme),

          const SizedBox(height: 16),

          // 7天预报
          if (_forecast != null)
            _buildForecastCard(theme),
        ],
      ),
    );
  }

  Widget _buildNowCard(ThemeData theme) {
    final w = _weather!;
    final temp = w['temp']?.toString() ?? '--';
    final feels = w['feels_like']?.toString() ?? '--';
    final cond = w['condition'] ?? '--';
    final humid = w['humidity']?.toString() ?? '--';
    final windDir = w['wind_dir'] ?? '';
    final windScale = w['wind_scale']?.toString() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text('$temp°C', style: theme.textTheme.displayLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(cond, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _infoChip(Icons.thermostat, '体感', '${feels}°C'),
                _infoChip(Icons.water_drop, '湿度', '${humid}%'),
                _infoChip(Icons.air, '风力', '$windDir$windScale级'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.grey),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildForecastCard(ThemeData theme) {
    final days = _forecast!['days'] as List<dynamic>? ?? [];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('7天预报', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const Divider(),
            ...days.take(5).map((d) {
              final day = d as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    SizedBox(width: 60, child: Text(day['date']?.toString().substring(5) ?? '')),
                    SizedBox(width: 60, child: Text(day['condition_day'] ?? '')),
                    const Spacer(),
                    Text('${day['temp_min']}° / ${day['temp_max']}°C'),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
