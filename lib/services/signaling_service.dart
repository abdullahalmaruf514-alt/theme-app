import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SignalingService extends ChangeNotifier {
  IO.Socket? _socket;
  bool _connected = false;
  bool get connected => _connected;

  final List<void Function(Map<String, dynamic>)> _messageListeners = [];
  final List<void Function(Map<String, dynamic>)> _offerListeners = [];
  final List<void Function(Map<String, dynamic>)> _answerListeners = [];
  final List<void Function(Map<String, dynamic>)> _iceListeners = [];

  void onMessage(void Function(Map<String, dynamic>) cb) => _messageListeners.add(cb);
  void onOffer(void Function(Map<String, dynamic>) cb) => _offerListeners.add(cb);
  void onAnswer(void Function(Map<String, dynamic>) cb) => _answerListeners.add(cb);
  void onIce(void Function(Map<String, dynamic>) cb) => _iceListeners.add(cb);

  void connect(String serverUrl, String room) {
    disconnect(notify: false);
    _socket = IO.io(serverUrl, IO.OptionBuilder()
        .setTransports(['websocket'])
        .enableAutoConnect()
        .enableForceNew()
        .build());

    _socket!.onConnect((_) {
      _connected = true;
      joinRoom(room);
      notifyListeners();
    });

    _socket!.onDisconnect((_) {
      _connected = false;
      notifyListeners();
    });

    _socket!.on('message', (data) {
      final m = Map<String, dynamic>.from(data);
      for (final cb in _messageListeners) cb(m);
    });

    _socket!.on('offer', (data) {
      final m = Map<String, dynamic>.from(data);
      for (final cb in _offerListeners) cb(m);
    });

    _socket!.on('answer', (data) {
      final m = Map<String, dynamic>.from(data);
      for (final cb in _answerListeners) cb(m);
    });

    _socket!.on('ice-candidate', (data) {
      final m = Map<String, dynamic>.from(data);
      for (final cb in _iceListeners) cb(m);
    });
  }

  void disconnect({bool notify = true}) {
    _socket?.dispose();
    _socket = null;
    _connected = false;
    if (notify) notifyListeners();
  }

  void joinRoom(String room) => _socket?.emit('join', room);

  void sendMessage(String room, String name, String text) {
    _socket?.emit('message', {'room': room, 'name': name, 'text': text});
  }

  void sendOffer(String to, Map<String, dynamic> offer) {
    _socket?.emit('offer', {'to': to, 'offer': offer});
  }

  void sendAnswer(String to, Map<String, dynamic> answer) {
    _socket?.emit('answer', {'to': to, 'answer': answer});
  }

  void sendIceCandidate(String to, Map<String, dynamic> candidate) {
    _socket?.emit('ice-candidate', {'to': to, 'candidate': candidate});
  }
}