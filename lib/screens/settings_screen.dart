import 'package:flutter/material.dart';
import '../api/api_client.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _api = ApiClient();
  final _morningCtrl = TextEditingController(text: '07:30');
  final _eveningCtrl = TextEditingController(text: '20:00');
  bool _alert = true;
  bool _realtime = true;
  String _style = '休闲';
  String _coldSense = '正常';
  bool _loading = true;
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final pref = await _api.getPushPref(_api.userId);
      setState(() {
        _morningCtrl.text = pref['morning'] ?? '07:30';
        _eveningCtrl.text = pref['evening'] ?? '20:00';
        _alert = pref['alert'] ?? true;
        _realtime = pref['real_time'] ?? true;
      });
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    try {
      await _api.updatePushPref(_api.userId, {
        'morning': _morningCtrl.text,
        'evening': _eveningCtrl.text,
        'alert': _alert,
        'real_time': _realtime,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('设置已保存'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存失败: $e')));
    }
  }

  @override
  void dispose() {
    _morningCtrl.dispose();
    _eveningCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 推送时间
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('推送时间', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _morningCtrl,
                          decoration: const InputDecoration(
                            labelText: '早安推送时间',
                            prefixIcon: Icon(Icons.wb_sunny),
                            border: OutlineInputBorder(),
                            helperText: '格式: HH:MM',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _eveningCtrl,
                          decoration: const InputDecoration(
                            labelText: '晚间推送时间',
                            prefixIcon: Icon(Icons.nights_stay),
                            border: OutlineInputBorder(),
                            helperText: '格式: HH:MM',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 推送类型开关
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('预警推送'),
                        subtitle: const Text('台风、暴雨等天气预警'),
                        value: _alert,
                        onChanged: (v) => setState(() => _alert = v),
                      ),
                      SwitchListTile(
                        title: const Text('实时提醒'),
                        subtitle: const Text('即将下雨、大风等即时提醒'),
                        value: _realtime,
                        onChanged: (v) => setState(() => _realtime = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 穿衣偏好
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('穿衣偏好', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _style,
                          decoration: const InputDecoration(
                            labelText: '穿衣风格',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: '休闲', child: Text('休闲')),
                            DropdownMenuItem(value: '正装', child: Text('正装')),
                            DropdownMenuItem(value: '运动', child: Text('运动')),
                          ],
                          onChanged: (v) => setState(() => _style = v ?? '休闲'),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: _coldSense,
                          decoration: const InputDecoration(
                            labelText: '冷热感知',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(value: '偏冷', child: Text('偏冷 - 容易怕冷')),
                            DropdownMenuItem(value: '正常', child: Text('正常')),
                            DropdownMenuItem(value: '偏热', child: Text('偏热 - 不怕冷')),
                          ],
                          onChanged: (v) => setState(() => _coldSense = v ?? '正常'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 保存按钮
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: const Text('保存设置'),
                  ),
                ),

                const SizedBox(height: 16),

                // 登出
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () async {
                      await _api.clearToken();
                      if (mounted) Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const Scaffold(body: Center(child: Text('已退出')))),
                        (route) => false,
                      );
                    },
                    icon: const Icon(Icons.logout, color: Colors.red),
                    label: const Text('退出登录', style: TextStyle(color: Colors.red)),
                  ),
                ),
              ],
            ),
    );
  }
}
