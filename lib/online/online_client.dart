import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../engine.dart';
import '../storage/key_value_store.dart';
import 'relative_colors.dart';

/// Endereço do servidor online.
///
/// Ordem: o que a pessoa digitou na tela Online (guardado no aparelho), o
/// valor passado no build (`--dart-define=VLUDO_SERVER=ws://...`) e, na web
/// aberta pelo próprio servidor (em `/app/`), o mesmo endereço da página.
/// Fora isso, o servidor na nuvem: o de testes no app "V-Ludo Dev"
/// (`--flavor dev`) e o dos jogadores nos outros casos.
abstract final class OnlineConfig {
  static const _fromBuild = String.fromEnvironment('VLUDO_SERVER');

  /// Servidor dos jogadores (Fly.io, app vludo-server).
  static const cloudServer = 'wss://vludo-server.fly.dev/ws';

  /// Servidor de testes (Fly.io, app vludo-server-dev).
  static const devServer = 'wss://vludo-server-dev.fly.dev/ws';

  /// O servidor na nuvem deste build.
  static String get buildServer => appFlavor == 'dev' ? devServer : cloudServer;

  /// Servidor de testes no PC, na rede Wi-Fi.
  static const localTestServer = 'ws://192.168.1.16:8080/ws';

  static const _key = 'ludo.online.server';

  static String defaultUrl() {
    if (_fromBuild.isNotEmpty) return _fromBuild;
    if (kIsWeb) {
      final base = Uri.base;
      final fromServer =
          (base.scheme == 'http' || base.scheme == 'https') &&
          base.path.startsWith('/app/');
      if (fromServer) {
        final scheme = base.scheme == 'https' ? 'wss' : 'ws';
        return '$scheme://${base.authority}/ws';
      }
    }
    return buildServer;
  }

  static String read(KeyValueStore store) => store.read(_key) ?? defaultUrl();

  static Future<void> write(KeyValueStore store, String url) =>
      url.trim().isEmpty || url.trim() == defaultUrl()
      ? store.remove(_key)
      : store.write(_key, url.trim());
}

/// Situação da conexão com o servidor.
enum OnlineStatus { offline, connecting, online }

/// Lugar de um jogador numa sala online, como o servidor descreve.
class OnlineSeat {
  const OnlineSeat({
    required this.color,
    required this.name,
    this.connected = true,
    this.away = false,
    this.forfeited = false,
  });

  /// [colors] troca as cores do servidor pelas que aparecem na tela daqui.
  factory OnlineSeat.fromJson(
    Map json, [
    RelativeColors colors = RelativeColors.none,
  ]) {
    final color = colors.color(
      PlayerColor.values.byName(json['color'] as String),
    );
    return OnlineSeat(
      color: color,
      name: json['name'] as String? ?? '',
      connected: json['connected'] as bool? ?? true,
      away: json['away'] as bool? ?? false,
      forfeited: json['forfeited'] as bool? ?? false,
    );
  }

  final PlayerColor color;
  final String name;

  /// O mascote segue a cor em que a pessoa aparece nesta tela.
  PlayerColor get avatar => color;
  final bool connected;
  final bool away;
  final bool forfeited;

  /// A máquina está jogando por esta pessoa (caiu, ficou ausente ou saiu).
  bool get replacedByBot => !connected || away || forfeited;
}

/// Sala online atual.
class OnlineRoom {
  const OnlineRoom({
    required this.code,
    required this.quick,
    required this.capacity,
    required this.phase,
    required this.host,
    required this.seats,
  });

  factory OnlineRoom.fromJson(
    Map json, [
    RelativeColors colors = RelativeColors.none,
  ]) => OnlineRoom(
    code: json['code'] as String,
    quick: json['kind'] == 'quick',
    capacity: json['capacity'] as int,
    phase: json['phase'] as String,
    host: switch (PlayerColor.values.asNameMap()[json['host']]) {
      final host? => colors.color(host),
      null => null,
    },
    seats: [
      for (final s in (json['seats'] as List).cast<Map>())
        OnlineSeat.fromJson(s, colors),
    ],
  );

  final String code;

  /// Partida rápida (desconhecidos); senão, sala privada com código.
  final bool quick;
  final int capacity;

  /// `lobby`, `playing` ou `finished`.
  final String phase;
  final PlayerColor? host;
  final List<OnlineSeat> seats;

  bool get waiting => phase == 'lobby';

  OnlineSeat? seatOf(PlayerColor color) =>
      seats.where((s) => s.color == color).firstOrNull;
}

/// Mensagem `game` do servidor: o estado da partida depois de um passo e
/// os eventos que levaram até ele.
class OnlineGameUpdate {
  OnlineGameUpdate(this.state, this.events, this.timeLeft);

  factory OnlineGameUpdate.fromJson(
    Map json, [
    RelativeColors colors = RelativeColors.none,
  ]) {
    final ms = json['timeLeftMs'] as int?;
    return OnlineGameUpdate(
      colors.state(
        GameState.fromJson((json['state'] as Map).cast<String, Object?>()),
      ),
      [
        for (final e in (json['events'] as List).cast<Map>())
          colors.event(eventFromJson(e.cast<String, Object?>())),
      ],
      ms == null ? null : Duration(milliseconds: ms),
    );
  }

  final GameState state;
  final List<GameEvent> events;

  /// Quanto falta para a máquina jogar por quem está na vez.
  final Duration? timeLeft;
}

/// Confere se o servidor em [url] responde: abre a conexão e fecha logo.
Future<bool> probeServer(
  String url, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  try {
    final channel = WebSocketChannel.connect(Uri.parse(url));
    await channel.ready.timeout(timeout);
    unawaited(channel.sink.close());
    return true;
  } on Object {
    return false;
  }
}

typedef SocketConnector = WebSocketChannel Function(Uri uri);

/// Conversa com o servidor online: abre a conexão, envia os pedidos e
/// guarda o que o servidor contou (sala, fila, partida).
///
/// Se a conexão cair no meio de uma sala, tenta voltar sozinho, com o
/// código e o segredo do lugar guardados no aparelho. Assim, mesmo fechando
/// o app, dá para voltar à partida.
class OnlineClient extends ChangeNotifier {
  OnlineClient({
    required this.url,
    required this.store,
    this.preferredColor,
    SocketConnector? connector,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
    ],
  }) : _connector = connector ?? ((uri) => WebSocketChannel.connect(uri));

  final String url;
  final KeyValueStore store;
  final SocketConnector _connector;

  /// A cor preferida de quem joga aqui, lida ao entrar ou voltar para uma
  /// sala. Sem ela, valem as cores do servidor.
  final PlayerColor Function()? preferredColor;

  /// Cores do servidor → cores desta tela, na sala atual.
  RelativeColors _colors = RelativeColors.none;

  /// Última descrição da sala, como veio do servidor.
  Map? _rawRoom;

  /// Esperas entre as tentativas de reconectar (a última se repete).
  final List<Duration> retryDelays;

  static const _sessionKey = 'ludo.online.session';

  OnlineStatus _status = OnlineStatus.offline;
  OnlineStatus get status => _status;

  /// A conexão está caída (tentando voltar).
  bool get channelDown => _status != OnlineStatus.online;

  /// Último erro do servidor (código, ex.: `no_room`), até a próxima ação.
  String? error;

  /// Não conseguiu falar com o servidor.
  bool unreachable = false;

  OnlineRoom? room;

  /// A cor de quem joga aqui, como aparece nesta tela.
  PlayerColor? me;

  /// Esperando na fila da partida rápida: quantos já estão nela.
  int? queueWaiting;

  /// Última atualização da partida (null antes de ela começar).
  OnlineGameUpdate? game;

  /// Quando acaba o tempo de quem está na vez (relógio deste aparelho).
  DateTime? turnDeadline;

  /// A pessoa perdeu a partida rápida por ficar ausente.
  bool forfeited = false;

  final _updates = StreamController<OnlineGameUpdate>.broadcast();

  /// Cada mensagem `game`, na ordem em que chegou.
  Stream<OnlineGameUpdate> get updates => _updates.stream;

  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _sub;
  Timer? _retry;
  int _attempt = 0;
  bool _disposed = false;

  /// Sala e segredo guardados para voltar depois de cair.
  ({String code, String token})? get savedSession {
    final raw = store.read(_sessionKey);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map;
      if (j['url'] != url) return null;
      return (code: j['code'] as String, token: j['token'] as String);
    } on Object {
      return null;
    }
  }

  /// Há uma partida online para continuar neste aparelho?
  static bool hasSavedSession(KeyValueStore store) =>
      store.read(_sessionKey) != null;

  /// Conecta (se ainda não estiver) e, havendo partida guardada, volta a ela.
  Future<void> connect() async {
    if (_disposed || _status != OnlineStatus.offline) return;
    _retry?.cancel();
    _status = OnlineStatus.connecting;
    _notify();
    final WebSocketChannel channel;
    try {
      channel = _connector(Uri.parse(url));
      await channel.ready;
    } on Object {
      _status = OnlineStatus.offline;
      unreachable = true;
      _scheduleRetry();
      _notify();
      return;
    }
    if (_disposed) {
      unawaited(channel.sink.close());
      return;
    }
    _channel = channel;
    _status = OnlineStatus.online;
    unreachable = false;
    _attempt = 0;
    _sub = channel.stream.listen(
      _onData,
      onDone: _onClosed,
      onError: (Object _) => _onClosed(),
      cancelOnError: true,
    );
    final saved = savedSession;
    if (saved != null) {
      send({'type': 'resume', 'code': saved.code, 'token': saved.token});
    }
    _notify();
  }

  void send(Map<String, Object?> message) {
    final channel = _channel;
    if (channel == null) return;
    channel.sink.add(jsonEncode(message));
  }

  void createRoom({
    required String name,
    required PlayerColor avatar,
    required int players,
  }) => _ask({
    'type': 'create',
    'name': name,
    'avatar': avatar.name,
    'players': players,
  });

  void joinRoom({
    required String code,
    required String name,
    required PlayerColor avatar,
  }) => _ask({
    'type': 'join',
    'code': code.trim().toUpperCase(),
    'name': name,
    'avatar': avatar.name,
  });

  void quickMatch({required String name, required PlayerColor avatar}) {
    queueWaiting = 1;
    _ask({'type': 'quick', 'name': name, 'avatar': avatar.name});
  }

  void startNow() => _ask({'type': 'start'});

  void roll() => send({'type': 'roll'});

  void move(int piece) => send({'type': 'move', 'piece': piece});

  /// Sai da sala ou da fila. Na partida rápida, conta como derrota.
  void leave() {
    send({'type': 'leave'});
    _forgetRoom();
  }

  /// Esquece a sala (partida terminou e a pessoa voltou para o menu).
  void finishRoom() {
    if (room != null && game != null && game!.state.isFinished) {
      send({'type': 'leave'});
    }
    _forgetRoom();
  }

  void _ask(Map<String, Object?> message) {
    error = null;
    send(message);
    _notify();
  }

  void _forgetRoom() {
    room = null;
    _rawRoom = null;
    _colors = RelativeColors.none;
    me = null;
    game = null;
    queueWaiting = null;
    turnDeadline = null;
    forfeited = false;
    unawaited(store.remove(_sessionKey));
    _notify();
  }

  void _onData(Object? data) {
    if (data is! String) return;
    final Map msg;
    try {
      msg = jsonDecode(data) as Map;
    } on FormatException {
      return;
    }
    switch (msg['type']) {
      case 'queued':
        queueWaiting = msg['waiting'] as int?;
      case 'joined':
        queueWaiting = null;
        forfeited = false;
        final seat = PlayerColor.values.byName(msg['color'] as String);
        _colors = RelativeColors.forSeat(seat, preferredColor?.call() ?? seat);
        me = _colors.color(seat);
        // O servidor pode descrever a sala antes de dizer qual é o lugar.
        if (_rawRoom case final raw?) room = OnlineRoom.fromJson(raw, _colors);
        unawaited(
          store.write(
            _sessionKey,
            jsonEncode({
              'url': url,
              'code': msg['code'],
              'token': msg['token'],
            }),
          ),
        );
      case 'room':
        final raw = _rawRoom = msg['room'] as Map;
        room = OnlineRoom.fromJson(raw, _colors);
        // Partida terminada não tem para onde voltar.
        if (room!.phase == 'finished') unawaited(store.remove(_sessionKey));
      case 'game':
        final update = OnlineGameUpdate.fromJson(msg, _colors);
        game = update;
        final left = update.timeLeft;
        turnDeadline = left == null ? null : DateTime.now().add(left);
        _updates.add(update);
      case 'forfeited':
        forfeited = true;
        unawaited(store.remove(_sessionKey));
      case 'left':
        break;
      case 'error':
        final code = msg['code'] as String?;
        // Lugar da sala de espera que se perdeu ao cair: só esquece.
        error = code == 'bad_token' ? null : code;
        // Lugar guardado que já não existe: esquece.
        if (code == 'bad_token' ||
            code == 'forfeited' ||
            (code == 'no_room' && room == null)) {
          unawaited(store.remove(_sessionKey));
        }
    }
    _notify();
  }

  void _onClosed() {
    _sub?.cancel();
    _sub = null;
    _channel = null;
    if (_disposed) return;
    _status = OnlineStatus.offline;
    // Na fila, a vaga se perde; na sala, tenta voltar.
    queueWaiting = null;
    _scheduleRetry();
    _notify();
  }

  void _scheduleRetry() {
    if (_disposed) return;
    final delay = retryDelays[_attempt.clamp(0, retryDelays.length - 1)];
    _attempt++;
    _retry?.cancel();
    _retry = Timer(delay, connect);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _sub?.cancel();
    unawaited(_channel?.sink.close());
    unawaited(_updates.close());
    super.dispose();
  }
}
