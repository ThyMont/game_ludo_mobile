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
/// aberta pelo próprio servidor (em `/play/` ou `/app/`), o mesmo endereço da página.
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
          (base.path.startsWith('/play/') || base.path.startsWith('/app/'));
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
    this.ready = true,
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
      ready: json['ready'] as bool? ?? true,
    );
  }

  final PlayerColor color;
  final String name;

  /// O mascote segue a cor em que a pessoa aparece nesta tela.
  PlayerColor get avatar => color;
  final bool connected;
  final bool away;
  final bool forfeited;

  /// Quer a próxima partida; falso para quem ainda não pediu a revanche.
  final bool ready;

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
    this.canRematch = false,
    this.fillBots,
    this.inviteUrl,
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
    canRematch: json['rematch'] as bool? ?? false,
    fillBots: json['fillBots'] as bool?,
    inviteUrl: json['inviteUrl'] as String?,
  );

  final String code;

  /// Partida rápida (desconhecidos); senão, sala privada com código.
  final bool quick;
  final int capacity;

  /// `lobby`, `playing` ou `finished`.
  final String phase;
  final PlayerColor? host;
  final List<OnlineSeat> seats;

  /// O servidor aceita revanche nesta sala (os antigos não conhecem).
  final bool canRematch;

  /// A máquina vai ocupar os lugares vazios. Os servidores antigos não têm
  /// a opção (null).
  final bool? fillBots;

  bool get waiting => phase == 'lobby';

  /// Endereço da página do convite; vazio, é o do próprio servidor. Os
  /// servidores antigos não têm a página (null).
  final String? inviteUrl;

  /// Quem já está na sala de espera para jogar.
  Iterable<OnlineSeat> get readySeats => seats.where((s) => s.ready);

  OnlineSeat? seatOf(PlayerColor color) =>
      seats.where((s) => s.color == color).firstOrNull;
}

/// Mensagem `game` do servidor: o estado da partida depois de um passo e
/// os eventos que levaram até ele.
class OnlineGameUpdate {
  OnlineGameUpdate(
    this.state,
    this.events,
    this.timeLeft, {
    this.rejoined = false,
  });

  factory OnlineGameUpdate.fromJson(
    Map json, [
    RelativeColors colors = RelativeColors.none,
    bool rejoined = false,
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
      rejoined: rejoined,
    );
  }

  final GameState state;
  final List<GameEvent> events;

  /// Quanto falta para a máquina jogar por quem está na vez.
  final Duration? timeLeft;

  /// Primeiro estado depois de entrar ou voltar à sala. O que foi pedido
  /// antes da queda pode ter se perdido: vale recomeçar daqui.
  final bool rejoined;
}

/// Apresentação do app, logo ao conectar: o servidor confere as versões.
Map<String, Object?> _hello(int? build) => {
  'type': 'hello',
  'protocol': onlineProtocol,
  'build': ?build,
};

/// O que o servidor disse na última conferida.
enum ServerCheck {
  /// Não respondeu (sem internet ou fora do ar).
  down,
  up,

  /// Respondeu que esta versão do app é antiga demais.
  updateRequired,
}

/// Confere se o servidor em [url] responde e se aceita esta versão do app:
/// abre a conexão, se apresenta, espera uma resposta e fecha.
///
/// Sem [build] (não deu para ler a versão instalada), nunca pede para
/// atualizar: o aviso poderia continuar mesmo com o app novo.
Future<ServerCheck> probeServer(
  String url, {
  int? build,
  Duration timeout = const Duration(seconds: 5),
}) async {
  WebSocketChannel? channel;
  try {
    channel = WebSocketChannel.connect(Uri.parse(url));
    await channel.ready.timeout(timeout);
    channel.sink
      ..add(jsonEncode(_hello(build)))
      ..add(jsonEncode({'type': 'ping'}));
    // A recusa da versão chega antes da resposta ao `ping`.
    final answer = jsonDecode(
      await channel.stream.first.timeout(timeout) as String,
    );
    final refused = answer is Map && answer['code'] == 'update_required';
    return refused && build != null
        ? ServerCheck.updateRequired
        : ServerCheck.up;
  } on Object {
    return ServerCheck.down;
  } finally {
    unawaited(channel?.sink.close().catchError((Object _) {}));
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
    this.build,
    SocketConnector? connector,
    this.retryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
      Duration(seconds: 8),
    ],
    this.heartbeat = const Duration(seconds: 6),
    this.connectTimeout = const Duration(seconds: 10),
  }) : _connector = connector ?? ((uri) => WebSocketChannel.connect(uri));

  final String url;
  final KeyValueStore store;
  final SocketConnector _connector;

  /// Número do build instalado, que o servidor confere.
  final int? build;

  /// A cor preferida de quem joga aqui, lida ao entrar ou voltar para uma
  /// sala. Sem ela, valem as cores do servidor.
  final PlayerColor Function()? preferredColor;

  /// Cores do servidor → cores desta tela, na sala atual.
  RelativeColors _colors = RelativeColors.none;

  /// Última descrição da sala, como veio do servidor.
  Map? _rawRoom;

  /// Esperas entre as tentativas de reconectar (a última se repete).
  final List<Duration> retryDelays;

  /// De quanto em quanto tempo confere se o servidor ainda responde. Quando
  /// a rede some (troca de Wi-Fi, celular dormindo), a conexão pode morrer
  /// sem avisar, e a pessoa ficaria tocando na tela sem nada acontecer.
  final Duration heartbeat;

  /// Quanto espera uma tentativa de conexão antes de desistir dela.
  final Duration connectTimeout;

  static const _sessionKey = 'ludo.online.session';

  OnlineStatus _status = OnlineStatus.offline;
  OnlineStatus get status => _status;

  /// A conexão está caída (tentando voltar).
  bool get channelDown => _status != OnlineStatus.online;

  /// Último erro do servidor (código, ex.: `no_room`), até a próxima ação.
  String? error;

  /// Não conseguiu falar com o servidor.
  bool unreachable = false;

  /// Este app é antigo demais para o servidor: só jogando depois de
  /// atualizar.
  bool updateRequired = false;

  OnlineRoom? room;

  /// A cor de quem joga aqui, como aparece nesta tela.
  PlayerColor? me;

  /// Esperando na fila da partida rápida: quantos já estão nela.
  int? queueWaiting;

  /// Pedido de revanche ainda sem resposta. Se a conexão cair, ele vai de
  /// novo quando ela voltar.
  Map<String, Object?>? _rematch;
  bool get rematching => _rematch != null;

  /// Segredo do lugar atual, para pedir a revanche.
  String? _token;

  /// Última atualização da partida (null antes de ela começar).
  OnlineGameUpdate? game;

  /// Quando acaba o tempo de quem está na vez (relógio deste aparelho).
  DateTime? turnDeadline;

  /// A pessoa perdeu a partida rápida por ficar ausente.
  bool forfeited = false;

  /// A partida em andamento não existe mais no servidor (ex.: todos saíram
  /// e a sala foi apagada, ou o servidor reiniciou).
  bool matchLost = false;

  final _updates = StreamController<OnlineGameUpdate>.broadcast();

  /// Cada mensagem `game`, na ordem em que chegou.
  Stream<OnlineGameUpdate> get updates => _updates.stream;

  WebSocketChannel? _channel;
  StreamSubscription<Object?>? _sub;
  Timer? _retry;
  Timer? _pulse;

  /// Chegou alguma coisa do servidor desde a última conferida.
  bool _heard = true;
  bool _rejoined = false;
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

  /// Partida com amigos de que a pessoa saiu sem desistir, com o número de
  /// jogadores. Enquanto ela não escolher entre [returnToMatch] e [giveUp],
  /// o app não volta sozinho para a partida e a máquina joga por ela.
  ({String code, int players})? get pausedMatch {
    final saved = savedSession;
    if (saved == null) return null;
    final players = (jsonDecode(store.read(_sessionKey)!) as Map)['left'];
    return players is int ? (code: saved.code, players: players) : null;
  }

  /// Pediu para voltar a uma partida guardada e espera a resposta.
  bool get returning => _returning;
  bool _returning = false;

  /// Há uma partida online para continuar neste aparelho?
  static bool hasSavedSession(KeyValueStore store) =>
      store.read(_sessionKey) != null;

  /// Conecta (se ainda não estiver) e, havendo partida guardada, volta a ela.
  Future<void> connect() async {
    if (_disposed || _status != OnlineStatus.offline) return;
    _retry?.cancel();
    _status = OnlineStatus.connecting;
    _notify();
    WebSocketChannel? opening;
    try {
      opening = _connector(Uri.parse(url));
      await opening.ready.timeout(connectTimeout);
    } on Object {
      if (opening != null) _close(opening);
      if (_disposed) return;
      _status = OnlineStatus.offline;
      unreachable = true;
      _scheduleRetry();
      _notify();
      return;
    }
    final channel = opening;
    if (_disposed) {
      _close(channel);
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
    send(_hello(build));
    _ping(heartbeat);
    final saved = savedSession;
    if (_rematch case final request?) {
      send(request);
    } else if (saved != null && pausedMatch == null) {
      send({'type': 'resume', 'code': saved.code, 'token': saved.token});
    }
    _notify();
  }

  /// O app voltou para a frente: a conexão pode ter morrido enquanto ele
  /// dormia. Confere já, em vez de esperar a próxima conferida.
  void checkNow() {
    if (_disposed) return;
    if (_status == OnlineStatus.offline) {
      _attempt = 0;
      unawaited(connect());
    } else if (_status == OnlineStatus.online) {
      _ping(const Duration(seconds: 3));
    }
  }

  /// Pergunta se o servidor está aí e espera a resposta por [wait]. Sem
  /// nenhuma mensagem dele nesse tempo, a conexão é dada como caída.
  void _ping(Duration wait) {
    _heard = false;
    send({'type': 'ping'});
    _pulse?.cancel();
    _pulse = Timer(wait, () => _heard ? _ping(heartbeat) : _onClosed());
  }

  void send(Map<String, Object?> message) {
    final channel = _channel;
    if (channel == null) return;
    channel.sink.add(jsonEncode(message));
  }

  void createRoom({
    required String name,
    required PlayerColor avatar,
    int players = 4,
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

  /// Na sala de espera: a máquina ocupa ou não os lugares vazios.
  void setFillBots(bool value) => _ask({'type': 'fillBots', 'value': value});

  /// Joga de novo com a mesma sala de amigos, depois do fim da partida.
  void rematch({required String name, required PlayerColor avatar}) {
    game = null;
    turnDeadline = null;
    _ask(
      _rematch = {
        'type': 'rematch',
        'code': room!.code,
        'token': _token,
        'name': name,
        'avatar': avatar.name,
      },
    );
  }

  void roll() => send({'type': 'roll'});

  /// Retoma o controle quando a máquina está jogando por esta pessoa.
  void takeBack() => send({'type': 'back'});

  void move(int piece) => send({'type': 'move', 'piece': piece});

  /// Sai da partida com amigos sem desistir: o lugar fica guardado.
  ///
  /// Cai a conexão em vez de mandar `leave`: se o 1º lugar acabou de sair, o
  /// `leave` tiraria a pessoa da partida de vez.
  void pauseMatch() {
    final saved = savedSession, players = game?.state.players.length;
    _clearRoom();
    if (saved != null && players != null) {
      _saveSession(saved.code, saved.token, left: players);
    }
    _drop();
    unawaited(connect());
    _notify();
  }

  /// Volta à partida de que a pessoa tinha saído.
  void returnToMatch() {
    final saved = savedSession;
    if (saved == null) return;
    error = null;
    _returning = true;
    _saveSession(saved.code, saved.token);
    send({'type': 'resume', 'code': saved.code, 'token': saved.token});
    _notify();
  }

  /// Desiste da partida de que a pessoa tinha saído. A máquina já joga no
  /// lugar dela, e sem o segredo do lugar não dá mais para voltar.
  void giveUp() => _forgetRoom();

  /// Sai da sala ou da fila. Na partida rápida, conta como derrota.
  void leave() {
    send({'type': 'leave'});
    _forgetRoom();
  }

  /// Esquece a sala (a partida acabou para esta pessoa, que voltou para o
  /// menu). O servidor também precisa saber, senão ele recusa a próxima.
  void finishRoom() {
    if (room != null) send({'type': 'leave'});
    _forgetRoom();
  }

  void _ask(Map<String, Object?> message) {
    error = null;
    send(message);
    _notify();
  }

  void _saveSession(String code, String token, {int? left}) => unawaited(
    store.write(
      _sessionKey,
      jsonEncode({'url': url, 'code': code, 'token': token, 'left': ?left}),
    ),
  );

  void _forgetRoom() {
    _clearRoom();
    unawaited(store.remove(_sessionKey));
    _notify();
  }

  void _clearRoom() {
    room = null;
    _rawRoom = null;
    _colors = RelativeColors.none;
    me = null;
    game = null;
    queueWaiting = null;
    _rematch = null;
    _token = null;
    turnDeadline = null;
    forfeited = false;
    matchLost = false;
    _returning = false;
  }

  void _onData(Object? data) {
    _heard = true;
    if (data is! String) return;
    final Map msg;
    try {
      msg = jsonDecode(data) as Map;
    } on FormatException {
      return;
    }
    switch (msg['type']) {
      case 'pong':
        return;
      case 'queued':
        queueWaiting = msg['waiting'] as int?;
      case 'joined':
        queueWaiting = null;
        _rematch = null;
        _returning = false;
        _token = msg['token'] as String?;
        forfeited = false;
        _rejoined = true;
        final seat = PlayerColor.values.byName(msg['color'] as String);
        _colors = RelativeColors.forSeat(seat, preferredColor?.call() ?? seat);
        me = _colors.color(seat);
        // O servidor pode descrever a sala antes de dizer qual é o lugar.
        if (_rawRoom case final raw?) room = OnlineRoom.fromJson(raw, _colors);
        _saveSession(msg['code'] as String, msg['token'] as String);
      case 'room':
        final raw = _rawRoom = msg['room'] as Map;
        room = OnlineRoom.fromJson(raw, _colors);
        // Partida terminada não tem para onde voltar.
        if (room!.phase == 'finished') unawaited(store.remove(_sessionKey));
      case 'game':
        final update = OnlineGameUpdate.fromJson(msg, _colors, _rejoined);
        _rejoined = false;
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
        // Servidor antigo, que não conhece `ping` ou `back`.
        if (code == 'bad_message') return;
        final wasReturning = _returning;
        _returning = false;
        // O pedido para entrar na fila foi recusado.
        if (code != 'in_queue') queueWaiting = null;
        if (code == 'update_required') {
          updateRequired = true;
          // Com uma partida na tela, ela avisa que acabou.
          if (game != null) matchLost = true;
          unawaited(store.remove(_sessionKey));
          break;
        }
        if (rematching) {
          // A revanche já começou, lotou ou a sala acabou.
          _forgetRoom();
          error = code == 'bad_token' || code == 'no_room' ? 'room_gone' : code;
          break;
        }
        final gone = code == 'bad_token' || code == 'no_room';
        if (game != null && (gone || code == 'forfeited')) {
          // Não deu para voltar à partida que está na tela: ela avisa.
          if (gone) {
            matchLost = true;
          } else {
            forfeited = true;
          }
          unawaited(store.remove(_sessionKey));
          break;
        }
        if (gone && room != null) {
          // A sala de espera acabou enquanto a conexão estava caída.
          room = null;
          _rawRoom = null;
          me = null;
        }
        // Demorou demais para voltar à sala de espera: o lugar foi liberado.
        error = code == 'bad_token' ? 'seat_lost' : code;
        // A partida acabou enquanto a pessoa estava fora.
        if (wasReturning && gone) error = 'room_gone';
        // Lugar guardado que já não existe: esquece.
        if (code == 'bad_token' ||
            code == 'forfeited' ||
            (code == 'no_room' && room == null)) {
          unawaited(store.remove(_sessionKey));
        }
    }
    _notify();
  }

  void _close(WebSocketChannel channel) =>
      unawaited(channel.sink.close().then((_) {}, onError: (Object _) {}));

  /// Larga a conexão atual.
  void _drop() {
    _pulse?.cancel();
    _sub?.cancel();
    _sub = null;
    if (_channel case final channel?) _close(channel);
    _channel = null;
    _status = OnlineStatus.offline;
  }

  void _onClosed() {
    _drop();
    if (_disposed) return;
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
    _pulse?.cancel();
    _sub?.cancel();
    if (_channel case final channel?) _close(channel);
    unawaited(_updates.close());
    super.dispose();
  }
}
