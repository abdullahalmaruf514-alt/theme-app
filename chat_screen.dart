import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/signaling_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final List<_Msg> _messages = [];
  final String _room = 'general';
  bool _connected = false;

  @override
  void initState() {
    super.initState();
    final sig = context.read<SignalingService>();
    sig.connect('http://localhost:3000');
    sig.onMessage((data) {
      if (!mounted) return;
      setState(() => _messages.add(_Msg(
            text: data['text']?.toString() ?? '',
            isMe: false,
          )));
    });
    sig.joinRoom(_room);
  }

  void _send() {
    if (_controller.text.trim().isEmpty) return;
    final sig = context.read<SignalingService>();
    sig.sendMessage(_room, _controller.text.trim());
    setState(() {
      _messages.add(_Msg(text: _controller.text.trim(), isMe: true));
      _controller.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
        actions: [
          Consumer<SignalingService>(
            builder: (_, sig, __) => Icon(
              sig.connected ? Icons.cloud_done : Icons.cloud_off,
              color: sig.connected ? Colors.green : Colors.red,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[i];
                return Align(
                  alignment: m.isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: m.isMe ? Colors.indigo : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(m.text,
                        style: TextStyle(color: m.isMe ? Colors.white : Colors.black87)),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Msg {
  final String text;
  final bool isMe;
  _Msg({required this.text, required this.isMe});
}