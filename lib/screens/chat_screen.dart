import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/signaling_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.prefs, required this.onToggleTheme});
  final SharedPreferences prefs;
  final VoidCallback onToggleTheme;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  late String _name = widget.prefs.getString('name') ?? 'User';
  late String _room = widget.prefs.getString('room') ?? 'general';
  late String _server =
      widget.prefs.getString('server') ?? 'http://192.168.0.100:3000';

  @override
  void initState() {
    super.initState();
    _load();
    final sig = context.read<SignalingService>();
    sig.onMessage((data) {
      if (!mounted || data['room'] != _room) return;
      _add({
        'text': '${data['text'] ?? ''}',
        'name': '${data['name'] ?? ''}',
        'time': DateTime.now().millisecondsSinceEpoch,
        'me': false,
      });
    });
    sig.connect(_server, _room);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _load() {
    final saved = widget.prefs.getString('history_$_room');
    _messages = saved == null
        ? []
        : List<Map<String, dynamic>>.from(
            (jsonDecode(saved) as List).map((e) => Map<String, dynamic>.from(e)));
  }

  void _save() =>
      widget.prefs.setString('history_$_room', jsonEncode(_messages));

  void _add(Map<String, dynamic> message) {
    setState(() {
      _messages.add(message);
      if (_messages.length > 200) _messages.removeAt(0);
    });
    _save();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final sig = context.read<SignalingService>();
    if (!sig.connected) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Server connected nei')));
      return;
    }
    sig.sendMessage(_room, _name, text);
    _add({
      'text': text,
      'name': _name,
      'time': DateTime.now().millisecondsSinceEpoch,
      'me': true,
    });
    _controller.clear();
  }

  Future<void> _settings() async {
    var name = _name, room = _room, server = _server;
    Widget field(String label, String value, ValueChanged<String> onChanged) =>
        TextFormField(
          initialValue: value,
          decoration: InputDecoration(labelText: label),
          onChanged: onChanged,
        );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Settings'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            field('Name', name, (v) => name = v),
            field('Room', room, (v) => room = v),
            field('Server URL', server, (v) => server = v),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      if (name.trim().isNotEmpty) _name = name.trim();
      if (room.trim().isNotEmpty) _room = room.trim();
      if (server.trim().isNotEmpty) _server = server.trim();
      _load();
    });
    widget.prefs
      ..setString('name', _name)
      ..setString('room', _room)
      ..setString('server', _server);
    context.read<SignalingService>().connect(_server, _room);
  }

  void _clear() {
    setState(_messages.clear);
    widget.prefs.remove('history_$_room');
  }

  String _clock(int ms) => TimeOfDay.fromDateTime(
          DateTime.fromMillisecondsSinceEpoch(ms))
      .format(context);

  @override
  Widget build(BuildContext context) {
    final connected = context.watch<SignalingService>().connected;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text('# $_room'),
        actions: [
          Icon(connected ? Icons.cloud_done : Icons.cloud_off,
              color: connected ? Colors.green : Colors.red),
          IconButton(
              onPressed: widget.onToggleTheme,
              icon: const Icon(Icons.brightness_6)),
          IconButton(onPressed: _clear, icon: const Icon(Icons.delete_outline)),
          IconButton(onPressed: _settings, icon: const Icon(Icons.settings)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final m = _messages[_messages.length - 1 - i];
                final me = m['me'] == true;
                final color = me ? colors.onPrimary : colors.onSurface;
                return Align(
                  alignment: me ? Alignment.centerRight : Alignment.centerLeft,
                  child: GestureDetector(
                    onLongPress: () =>
                        Clipboard.setData(ClipboardData(text: m['text'])),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 420),
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: me
                            ? colors.primary
                            : colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!me)
                            Text(m['name'],
                                style: TextStyle(
                                    color: colors.primary,
                                    fontWeight: FontWeight.bold)),
                          Text(m['text'], style: TextStyle(color: color)),
                          Text(_clock(m['time']),
                              style: TextStyle(color: color, fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder()),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ]),
      ),
    );
  }
}
