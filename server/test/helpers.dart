import 'dart:convert';

import 'package:vludo_server/vludo_server.dart';

/// Jogador de mentira: guarda tudo o que o servidor manda.
class FakePeer implements Peer {
  final messages = <Map<String, Object?>>[];

  @override
  void send(Map<String, Object?> message) =>
      messages.add(jsonDecode(jsonEncode(message)) as Map<String, Object?>);

  Map<String, Object?> last(String type) =>
      messages.lastWhere((m) => m['type'] == type);

  List<Map<String, Object?>> all(String type) =>
      messages.where((m) => m['type'] == type).toList();
}

class Player {
  Player(Lobby lobby) : this._(lobby, FakePeer());
  Player._(Lobby lobby, this.peer) : session = lobby.connect(peer);
  final FakePeer peer;
  final Session session;

  void say(Map<String, Object?> msg) => session.onText(jsonEncode(msg));
  String get color => peer.last('joined')['color'] as String;
  String get code => peer.last('joined')['code'] as String;
  Map<String, Object?> get game => peer.last('game');
  String? get error => peer.messages.lastOrNull?['type'] == 'error'
      ? peer.messages.last['code'] as String
      : null;
}
