import 'package:flutter/material.dart';
import '../api/api_client.dart';

class ClosetScreen extends StatefulWidget {
  const ClosetScreen({super.key});

  @override
  State<ClosetScreen> createState() => _ClosetScreenState();
}

class _ClosetScreenState extends State<ClosetScreen> {
  final _api = ApiClient();
  List<dynamic> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await _api.getCloset();
      setState(() => _items = resp['items'] as List<dynamic>? ?? []);
    } catch (_) {}
    setState(() => _loading = false);
  }

  Future<void> _add() async {
    final nameCtrl = TextEditingController();
    String category = '上装';
    String thickness = '中';
    String color = '';
    String style = '休闲';

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('添加单品'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: '名称', border: OutlineInputBorder())),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: '分类', border: OutlineInputBorder()),
                  items: '上装,下装,外套,鞋子,配饰'.split(',').map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setDState(() => category = v ?? '上装'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: thickness,
                  decoration: const InputDecoration(labelText: '厚度', border: OutlineInputBorder()),
                  items: '薄,中,厚,加厚'.split(',').map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setDState(() => thickness = v ?? '中'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: style,
                  decoration: const InputDecoration(labelText: '风格', border: OutlineInputBorder()),
                  items: '休闲,正装,运动'.split(',').map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setDState(() => style = v ?? '休闲'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: TextEditingController(text: color),
                  decoration: const InputDecoration(labelText: '颜色', border: OutlineInputBorder()),
                  onChanged: (v) => color = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('添加')),
          ],
        ),
      ),
    );

    if (result == true && nameCtrl.text.isNotEmpty) {
      try {
        await _api.addClosetItem({
          'name': nameCtrl.text,
          'category': category,
          'thickness': thickness,
          'color': color,
          'style': style,
        });
        _load();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('添加失败: $e')));
      }
    }
  }

  Future<void> _delete(String id) async {
    try {
      await _api.deleteClosetItem(id);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('删除失败: $e')));
    }
  }

  String _categoryIcon(String category) {
    switch (category) {
      case '上装': return '👔';
      case '下装': return '👖';
      case '外套': return '🧥';
      case '鞋子': return '👟';
      case '配饰': return '🧣';
      default: return '👕';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的衣橱'),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _add),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('衣橱还是空的，点右上角添加'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (ctx, i) {
                      final item = _items[i] as Map<String, dynamic>;
                      return Card(
                        child: ListTile(
                          leading: Text(_categoryIcon(item['category'] ?? ''), style: const TextStyle(fontSize: 28)),
                          title: Text(item['name'] ?? ''),
                          subtitle: Text('${item['category'] ?? ''} · ${item['thickness'] ?? ''} · ${item['color'] ?? ''}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _delete(item['id']),
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
