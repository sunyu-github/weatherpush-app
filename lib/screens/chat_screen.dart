import 'dart:async';
import 'package:flutter/material.dart';
import '../api/api_client.dart';

class ChatScreen extends StatefulWidget {
  final String cityId;
  final String cityName;
  const ChatScreen({super.key, required this.cityId, required this.cityName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _api = ApiClient();
  final List<ChatMessage> _messages = [];
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final history = await _api.getChatHistory();
      final items = history['history'] as List<dynamic>? ?? [];
      setState(() {
        _messages.add(ChatMessage(role: 'assistant', text: '你好！我是天气小智，问我关于天气的问题吧。'));
        for (final item in items) {
          _messages.add(ChatMessage(
            role: item['role'] == 'user' ? 'user' : 'assistant',
            text: item['content'] ?? '',
          ));
        }
      });
    } catch (_) {
      setState(() => _messages.add(ChatMessage(role: 'assistant', text: '你好！我是天气小智，问我关于天气的问题吧。')));
    }
  }

  Future<void> _send() async {
    final msg = _ctrl.text.trim();
    if (msg.isEmpty) return;
    _ctrl.clear();

    setState(() {
      _messages.add(ChatMessage(role: 'user', text: msg));
      _sending = true;
    });
    _scrollToBottom();

    try {
      final resp = await _api.chat(msg, widget.cityId);
      setState(() {
        _messages.add(ChatMessage(role: 'assistant', text: resp['reply'] ?? '...'));
      });
    } catch (e) {
      setState(() {
        _messages.add(ChatMessage(role: 'assistant', text: '抱歉，暂时无法回答。请稍后再试。'));
      });
    } finally {
      setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 200), () {
      _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('天气小智 - ${widget.cityName}')),
      body: Column(
        children: [
          // 消息列表
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (ctx, i) {
                final m = _messages[i];
                final isUser = m.role == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isUser ? Theme.of(context).colorScheme.primary : Colors.grey.shade200,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: isUser ? const Radius.circular(16) : Radius.zero,
                        bottomRight: isUser ? Radius.zero : const Radius.circular(16),
                      ),
                    ),
                    child: Text(
                      m.text,
                      style: TextStyle(color: isUser ? Colors.white : null),
                    ),
                  ),
                );
              },
            ),
          ),

          // 快捷问句
          if (!_sending && _messages.length <= 2)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _quickChip('今天穿什么？'),
                  _quickChip('会下雨吗？'),
                  _quickChip('明天天气'),
                  _quickChip('温差大吗？'),
                ],
              ),
            ),

          // 输入栏
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: const Offset(0, -2))],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: const InputDecoration(
                        hintText: '问天气...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onSubmitted: (_) => _sending ? null : _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickChip(String text) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(text, style: const TextStyle(fontSize: 13)),
        onPressed: () {
          _ctrl.text = text;
          _send();
        },
      ),
    );
  }
}

class ChatMessage {
  final String role;
  final String text;
  ChatMessage({required this.role, required this.text});
}
