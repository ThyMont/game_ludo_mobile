import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:vludo_engine/bot.dart';
import 'package:vludo_engine/vludo_engine.dart';

/// Quem recebe as mensagens de um lugar da sala. No servidor é a conexão
/// WebSocket; nos testes pode ser uma lista.
abstract interface class Peer {
  void send(Map<String, Object?> message);
}

/// Erro de regra da sala, enviado de volta ao jogador que tentou a ação.
class RoomError implements Exception {
  RoomError(this.code, this.message);
  final String code;
  final String message;

  @override
  String toString() => 'RoomError($code: $message)';
}

enum RoomPhase { lobby, playing, finished }

/// Sala privada (amigos, com código) ou partida rápida (desconhecidos).
enum RoomKind { private, quick }

/// Tempos da sala. Ficam juntos para os testes poderem encurtar.
class RoomTimings {
  const RoomTimings({
    this.botDelay = const Duration(milliseconds: 1200),
    this.turnTimeout = const Duration(seconds: 15),
    this.awayAfter = 3,
    this.reconnectGrace = const Duration(seconds: 20),
    this.lobbyGrace = const Duration(minutes: 5),
  });

  /// Pausa antes de cada ação da máquina, para dar para acompanhar.
  final Duration botDelay;

  /// Quanto tempo alguém conectado pode ficar sem jogar antes de a máquina
  /// fazer a jogada por ele.
  final Duration turnTimeout;

  /// Jogadas automáticas seguidas por tempo esgotado até a pessoa ser
  /// considerada ausente: a máquina passa a jogar sem esperar e, na
  /// partida rápida, conta como derrota.
  final int awayAfter;

  /// Quanto tempo quem caiu tem para voltar antes de a máquina assumir
  /// (sala privada) ou de contar como derrota (partida rápida).
  final Duration reconnectGrace;

  /// Quanto tempo o lugar de quem caiu na sala de espera fica guardado. Dá
  /// para sair do app, mandar o código aos amigos e voltar.
  final Duration lobbyGrace;
}

/// Um lugar na sala: a cor, o apelido e quem está conectado nele.
class Seat {
  Seat(
    this.color,
    this.name,
    this.token, {
    PlayerColor? avatar,
    this.protocol = onlineProtocol,
  }) : avatar = avatar ?? color;

  /// Versão da conversa que o app desta pessoa conhece.
  final int protocol;

  final PlayerColor color;
  final String name;

  /// Cor do mascote do perfil (a imagem do jogador).
  final PlayerColor avatar;

  /// Segredo do lugar, para voltar à partida depois de cair a conexão.
  final String token;

  Peer? peer;

  /// Desistiu da partida rápida (saiu ou não voltou a tempo), ou saiu de
  /// qualquer partida depois do 1º lugar. A máquina joga por ele até o fim e
  /// ele não pode voltar.
  bool forfeited = false;

  /// Quando a conexão caiu, para contar o tempo de volta.
  DateTime? droppedAt;

  /// Na sala de espera, libera o lugar de quem caiu e não voltou.
  Timer? _expiry;

  /// Jogador da máquina que completou a partida.
  bool npc = false;

  /// Jogadas seguidas que a máquina fez porque o tempo acabou.
  int timeouts = 0;

  /// Deixou o tempo acabar várias vezes seguidas: a máquina joga direto.
  bool away = false;

  /// Quer a próxima partida. Só é falso depois que alguém pede revanche,
  /// para quem ainda está vendo o placar.
  bool ready = true;

  /// Conectado e querendo jogar.
  bool get present => connected && ready;

  bool get connected => npc || peer != null;

  /// A máquina está jogando por este lugar.
  bool get byBot => npc || forfeited || away || peer == null;

  Map<String, Object?> toJson() => {
    'color': color.name,
    'name': name,
    'avatar': avatar.name,
    'connected': connected,
    'bot': byBot,
    'forfeited': forfeited,
    'away': away,
    'ready': ready,
  };
}

/// Uma sala de 2 a 4 jogadores. O servidor é o juiz: ele rola o dado e
/// só aceita jogadas que o motor de regras considera válidas.
///
/// Se alguém cai durante a partida, a máquina joga por ele. Na sala
/// privada, a pessoa volta ao lugar quando reconectar. Na partida rápida,
/// sair conta como derrota e não dá para voltar.
///
/// Com 3 ou 4 jogadores, a partida segue depois do 1º lugar até sair o 2º.
/// Quem ganhou pode ficar assistindo. Se só a máquina ainda disputa o 2º
/// lugar, a partida acaba na hora.
class Room {
  Room(
    this.code,
    this.capacity, {
    this.kind = RoomKind.private,
    this.timings = const RoomTimings(),
    Random? random,
    this.engine = const GameEngine(),
    this.onFinished,
    this.inviteUrl = '',
  }) : _random = random ?? Random.secure(),
       _bot = BotStrategy(engine) {
    if (capacity < 2 || capacity > 4) {
      throw RoomError('bad_capacity', 'Uma sala tem de 2 a 4 lugares.');
    }
  }

  final String code;
  final int capacity;
  final String inviteUrl;
  final RoomKind kind;
  final RoomTimings timings;
  final GameEngine engine;
  final Random _random;
  final BotStrategy _bot;

  /// Avisado quando a partida termina (para o servidor registrar).
  final void Function(Room room)? onFinished;

  final List<Seat> seats = [];
  RoomPhase phase = RoomPhase.lobby;
  GameState? state;

  /// As regras desta partida.
  late GameEngine _rules = engine;
  Timer? _timer;

  /// Quando acaba o tempo da jogada atual de quem está conectado.
  DateTime? _deadline;

  /// Cores em uso conforme o tamanho da sala. Com 2 jogadores, ficam em
  /// cantos opostos, como no jogo local. Com 4 lugares, o segundo a entrar
  /// também fica no canto oposto, para o caso de só os dois jogarem.
  List<PlayerColor> get colors => switch (capacity) {
    2 => const [PlayerColor.red, PlayerColor.yellow],
    3 => const [PlayerColor.red, PlayerColor.green, PlayerColor.yellow],
    _ => const [
      PlayerColor.red,
      PlayerColor.yellow,
      PlayerColor.green,
      PlayerColor.blue,
    ],
  };

  /// Quem pode começar a partida: o primeiro que está conectado. Se quem
  /// criou a sala cair na espera, passa ao seguinte até ele voltar.
  Seat? get host =>
      seats.where((s) => s.present).firstOrNull ??
      seats.where((s) => s.connected).firstOrNull ??
      seats.firstOrNull;

  bool get isFull => seats.length == capacity;

  /// Lotou, ou voltou para a revanche tanta gente quanto jogou a última, e
  /// todos estão conectados: a partida pode começar sozinha.
  bool get isReady =>
      (isFull || seats.length == _people) && seats.every((s) => s.present);

  /// Pessoas na última partida desta sala (0 antes da primeira).
  int _people = 0;

  /// A máquina ocupa os lugares vazios quando a partida começar. Vale também
  /// para a revanche.
  bool get fillBots => _fillBots;
  bool _fillBots = false;

  /// Quem comanda a sala liga ou desliga [fillBots] na espera.
  void setFillBots(Seat by, bool value) {
    if (phase != RoomPhase.lobby) {
      throw RoomError('already_started', 'A partida já começou.');
    }
    if (by != host) {
      throw RoomError('not_host', 'Só quem criou a sala pode mudar isso.');
    }
    _fillBots = value;
    _broadcastRoom();
  }

  /// Ninguém de verdade está conectado (só a máquina, ou ninguém).
  bool get isEmpty =>
      seats.every((s) => s.npc || s.peer == null || s.forfeited);

  /// Entra na sala e recebe a próxima cor livre.
  Seat join(
    String name,
    Peer peer, {
    PlayerColor? avatar,
    int protocol = onlineProtocol,
  }) {
    if (phase != RoomPhase.lobby) {
      throw RoomError('already_started', 'A partida desta sala já começou.');
    }
    final taken = {for (final s in seats) s.color};
    final color = colors.where((c) => !taken.contains(c)).firstOrNull;
    if (color == null) throw RoomError('room_full', 'A sala está cheia.');
    final seat = Seat(
      color,
      _cleanName(name, color),
      _newToken(),
      avatar: avatar,
      protocol: protocol,
    )..peer = peer;
    seats.add(seat);
    _broadcastRoom();
    return seat;
  }

  /// Completa um lugar vazio com um jogador da máquina.
  Seat addBot(String name) {
    final avatar = PlayerColor.values[_random.nextInt(4)];
    final seat = join(name, _NoPeer.instance, avatar: avatar)
      ..peer = null
      ..npc = true;
    return seat;
  }

  /// Volta ao lugar depois de cair a conexão.
  Seat resume(String token, Peer peer) {
    final seat = seats.where((s) => !s.npc && s.token == token).firstOrNull;
    if (seat == null) {
      throw RoomError('bad_token', 'Lugar não encontrado nesta sala.');
    }
    final dropped = seat.droppedAt;
    if (kind == RoomKind.quick &&
        state?.winner != seat.color && // quem já ganhou não perde mais
        dropped != null &&
        clock.now().difference(dropped) > timings.reconnectGrace) {
      seat.forfeited = true; // demorou demais para voltar
    }
    if (seat.forfeited) {
      throw RoomError(
        'forfeited',
        'Você saiu da partida rápida e ela contou como derrota.',
      );
    }
    seat.peer = peer;
    seat.droppedAt = null;
    seat.ready = true;
    seat._expiry?.cancel();
    // Voltou: o lugar é dela de novo, mesmo que a máquina já jogasse direto
    // (a conexão pode ter morrido bem antes de o servidor perceber).
    seat.away = false;
    seat.timeouts = 0;
    _broadcastRoom();
    // Só rearma o relógio se a vez for dela ou se a partida estava parada,
    // para não dar tempo extra a quem está jogando agora.
    if (_isCurrent(seat) || _timer == null) _schedule();
    return seat;
  }

  /// Pede revanche na sala com amigos. O primeiro pedido reabre a sala de
  /// espera, com os mesmos lugares; os outros entram ao pedir também. Quem
  /// já saiu perde o lugar. Sem lugar guardado, entra como alguém novo.
  Seat rematch(
    String token,
    String name,
    Peer peer, {
    PlayerColor? avatar,
    int protocol = onlineProtocol,
  }) {
    if (phase == RoomPhase.playing) {
      throw RoomError('already_started', 'A revanche já começou.');
    }
    final seat = seats.where((s) => !s.npc && s.token == token).firstOrNull;
    if (kind == RoomKind.quick) {
      throw RoomError('no_room', 'Sala não encontrada.');
    }
    if (phase == RoomPhase.finished) {
      if (seat == null) {
        throw RoomError('bad_token', 'Lugar não encontrado nesta sala.');
      }
      phase = RoomPhase.lobby;
      state = null;
      seats.removeWhere((s) => s != seat && s.peer == null);
      for (final s in seats) {
        s
          ..ready = false
          ..away = false
          ..timeouts = 0
          ..droppedAt = null;
      }
    }
    if (seat == null) {
      return join(name, peer, avatar: avatar, protocol: protocol);
    }
    seat
      ..peer = peer
      ..ready = true
      ..droppedAt = null;
    seat._expiry?.cancel();
    _broadcastRoom();
    return seat;
  }

  /// A pessoa pede o controle de volta (botão "Retomar o controle"), a
  /// qualquer momento, sem precisar acertar a própria vez.
  void takeBack(Seat seat) {
    if (phase != RoomPhase.playing) return;
    if (seat.forfeited) {
      throw RoomError('forfeited', 'Você já saiu desta partida.');
    }
    seat.timeouts = 0;
    if (!seat.away) return;
    seat.away = false;
    if (_isCurrent(seat)) _schedule(); // tempo inteiro para jogar
    _broadcastRoom();
    _broadcast(_gameMessage(const [])); // leva o contador novo
  }

  /// A conexão de um lugar caiu. Na espera, o lugar fica guardado por
  /// [RoomTimings.lobbyGrace]; durante a partida, a máquina assume depois de
  /// [RoomTimings.reconnectGrace].
  void disconnect(Peer peer) {
    final seat = seats.where((s) => s.peer == peer).firstOrNull;
    if (seat == null) return;
    seat.peer = null;
    if (phase == RoomPhase.lobby && !seat.ready) {
      _free(seat); // fechou o placar sem pedir a revanche
      return;
    }
    if (phase == RoomPhase.lobby) {
      seat.droppedAt = clock.now();
      seat._expiry = Timer(timings.lobbyGrace, () => _free(seat));
    } else if (phase == RoomPhase.playing) {
      seat.droppedAt = clock.now();
    }
    _broadcastRoom();
    if (_isCurrent(seat) || isEmpty) _schedule();
  }

  /// Libera na sala de espera o lugar de quem saiu ou não voltou a tempo.
  void _free(Seat seat) {
    seat._expiry?.cancel();
    if (phase != RoomPhase.lobby || !seats.remove(seat)) return;
    _broadcastRoom();
  }

  /// A pessoa saiu de propósito (tocou em Sair). Na espera, o lugar é
  /// liberado. Na partida rápida conta como derrota na hora; na privada, a
  /// máquina assume até ela voltar. Depois do 1º lugar, quem sai fica com a
  /// colocação daquele momento e não volta.
  void leave(Peer peer) {
    final seat = seats.where((s) => s.peer == peer).firstOrNull;
    if (seat != null && phase == RoomPhase.lobby) {
      seat.peer = null;
      _free(seat);
      return;
    }
    final playing = phase == RoomPhase.playing;
    if (seat != null &&
        playing &&
        (kind == RoomKind.quick || state?.winner != null)) {
      seat.forfeited = true;
    }
    disconnect(peer);
    if (playing) _endIfOnlyBots();
  }

  /// Começa a partida. Só quem criou a sala pode começar antes de lotar.
  /// Os jogadores da máquina com os nomes em [bots] ocupam os lugares que
  /// sobrarem.
  void start(Seat by, {Iterable<String> bots = const []}) {
    if (phase != RoomPhase.lobby) {
      throw RoomError('already_started', 'A partida já começou.');
    }
    if (by != host) {
      throw RoomError('not_host', 'Só quem criou a sala pode começar.');
    }
    if (seats.where((s) => s.ready).length < 2) {
      throw RoomError('not_enough_players', 'São precisos 2 jogadores.');
    }
    // Quem não confirmou a revanche fica de fora.
    final out = [
      for (final s in seats)
        if (!s.ready) s,
    ];
    seats.removeWhere(out.contains);
    _people = seats.length;
    bots.take(capacity - seats.length).forEach(addBot);
    // Ordem dos turnos no sentido horário, começando por alguém sorteado.
    final order = [
      for (final c in PlayerColor.values)
        if (seats.any((s) => s.color == c)) c,
    ];
    final first = _random.nextInt(order.length);
    final players = [...order.skip(first), ...order.take(first)];
    phase = RoomPhase.playing;
    for (final seat in seats) {
      seat._expiry?.cancel();
    }
    // Um app antigo se perderia depois do 1º lugar: a partida acaba nele.
    final updated = seats.every(
      (s) => s.npc || s.protocol >= secondPlaceProtocol,
    );
    _rules = updated ? engine : const GameEngine(RuleSet(playForSecond: false));
    state = _rules.newGame(players);
    _schedule();
    _broadcastRoom();
    for (final seat in out) {
      seat._expiry?.cancel();
      seat.peer?.send({'type': 'room', 'room': toJson()});
    }
    _broadcast(_gameMessage(const []));
  }

  /// O jogador da vez pede para rolar: o dado é sorteado aqui.
  void roll(Seat by) {
    final current = _requireTurn(by);
    if (current.phase != TurnPhase.awaitingRoll) {
      throw RoomError('not_roll_time', 'Agora é hora de mover uma peça.');
    }
    _apply(_rules.roll(current, _random.nextInt(6) + 1));
  }

  /// O jogador da vez escolhe qual peça mover com o dado já rolado.
  void move(Seat by, int pieceIndex) {
    final current = _requireTurn(by);
    final chosen = _rules
        .legalMoves(current)
        .where((m) => m.pieceIndex == pieceIndex)
        .firstOrNull;
    if (chosen == null) {
      throw RoomError('illegal_move', 'Essa peça não pode andar agora.');
    }
    _apply(_rules.applyMove(current, chosen));
  }

  /// Para os relógios da sala (ao apagar a sala ou desligar o servidor).
  void dispose() {
    _timer?.cancel();
    _timer = null;
    for (final seat in seats) {
      seat._expiry?.cancel();
    }
  }

  Map<String, Object?> toJson() => {
    'code': code,
    'kind': kind.name,
    'capacity': capacity,
    'phase': phase.name,
    // Este servidor aceita pedidos de revanche.
    'rematch': kind == RoomKind.private,
    // Os lugares vazios serão da máquina. Presente, mostra que este servidor
    // conhece o pedido `fillBots`.
    if (kind == RoomKind.private) 'fillBots': fillBots,
    // Este servidor tem a página do convite, neste endereço (vazio: no do
    // próprio servidor).
    if (kind == RoomKind.private) 'inviteUrl': inviteUrl,
    'host': host?.color.name,
    'seats': [for (final s in seats) s.toJson()],
  };

  /// Estado atual da partida, sem eventos, para quem acabou de chegar.
  Map<String, Object?>? snapshot() =>
      state == null ? null : _gameMessage(const []);

  bool _isCurrent(Seat seat) =>
      phase == RoomPhase.playing && state?.currentPlayer == seat.color;

  Seat _seatOf(PlayerColor color) => seats.firstWhere((s) => s.color == color);

  GameState _requireTurn(Seat by) {
    final current = state;
    if (phase != RoomPhase.playing || current == null) {
      throw RoomError('not_playing', 'A partida não está em andamento.');
    }
    if (by.forfeited) {
      throw RoomError('forfeited', 'Você já saiu desta partida.');
    }
    if (current.currentPlayer != by.color) {
      throw RoomError('not_your_turn', 'Não é a sua vez.');
    }
    by.timeouts = 0;
    if (by.away) {
      by.away = false; // voltou a jogar
      _broadcastRoom();
    }
    return current;
  }

  void _apply(StepResult result) {
    state = result.state;
    if (result.events.any((e) => e is GameWon)) {
      // Quem ganhou só assiste: não está mais ausente.
      _seatOf(state!.winner!)
        ..away = false
        ..timeouts = 0;
      if (_onlyBotsLeft) state = state!.ended();
    }
    if (state!.isFinished) phase = RoomPhase.finished;
    _schedule(); // antes de avisar, para o contador ir junto
    _broadcast(_gameMessage(result.events));
    if (phase == RoomPhase.finished) {
      _broadcastRoom();
      onFinished?.call(this);
    }
  }

  /// Já saiu o 1º lugar e só a máquina disputa o 2º: não vale a pena manter
  /// a partida no servidor. Quem caiu e ainda pode voltar conta como pessoa.
  bool get _onlyBotsLeft =>
      state?.winner != null &&
      seats.every((s) => s.color == state!.winner || s.npc || s.forfeited);

  bool _endIfOnlyBots() {
    if (phase != RoomPhase.playing || !_onlyBotsLeft) return false;
    _apply(StepResult(state!.ended(), const []));
    return true;
  }

  /// Arma o relógio da vez: a máquina joga por quem caiu ou desistiu e,
  /// se alguém conectado demorar demais, faz a jogada por ele.
  void _schedule() {
    _timer?.cancel();
    _timer = null;
    _deadline = null;
    final current = state;
    if (phase != RoomPhase.playing || current == null) return;
    // Sem ninguém de verdade na sala, a partida fica parada esperando.
    if (isEmpty) return;
    final seat = _seatOf(current.currentPlayer);
    Duration wait;
    if (seat.npc) {
      // Um pouco de variação, para não parecer um relógio.
      wait = timings.botDelay * (1 + _random.nextDouble());
    } else if (seat.forfeited || seat.away) {
      wait = timings.botDelay;
    } else if (seat.peer == null) {
      final dropped = seat.droppedAt ?? clock.now();
      final graceLeft =
          timings.reconnectGrace - clock.now().difference(dropped);
      wait = graceLeft > timings.botDelay ? graceLeft : timings.botDelay;
    } else {
      wait = timings.turnTimeout;
      _deadline = clock.now().add(wait);
    }
    _timer = Timer(wait, () => _botStep(seat));
  }

  void _botStep(Seat seat) {
    _timer = null;
    final current = state;
    if (phase != RoomPhase.playing || current == null) return;
    if (current.currentPlayer != seat.color) return;
    // Tempo esgotado com a pessoa conectada.
    if (!seat.byBot) {
      seat.timeouts++;
      if (seat.timeouts >= timings.awayAfter) {
        seat.away = true;
        if (kind == RoomKind.quick) {
          seat.forfeited = true;
          seat.peer?.send({'type': 'forfeited', 'reason': 'away'});
        }
        _broadcastRoom();
      }
    }
    // Na partida rápida, quem não voltou a tempo perde.
    if (kind == RoomKind.quick &&
        !seat.npc &&
        seat.peer == null &&
        !seat.forfeited) {
      seat.forfeited = true;
      _broadcastRoom();
    }
    if (_endIfOnlyBots()) return;
    if (current.phase == TurnPhase.awaitingRoll) {
      _apply(_rules.roll(current, _random.nextInt(6) + 1));
    } else {
      final moves = _rules.legalMoves(current);
      _apply(_rules.applyMove(current, _bot.choose(current, moves)));
    }
  }

  Map<String, Object?> _gameMessage(List<GameEvent> events) {
    final current = state!;
    return {
      'type': 'game',
      'state': current.toJson(),
      'events': [for (final e in events) eventToJson(e)],
      // Peças que o jogador da vez pode mover, para a interface destacar.
      'legal': [for (final m in _rules.legalMoves(current)) m.pieceIndex],
      // Quanto falta para a máquina jogar por quem está na vez (só quando
      // é uma pessoa conectada), para o app mostrar o contador.
      'timeLeftMs': _deadline?.difference(clock.now()).inMilliseconds,
    };
  }

  void _broadcastRoom() => _broadcast({'type': 'room', 'room': toJson()});

  void _broadcast(Map<String, Object?> message) {
    for (final seat in seats) {
      if (!seat.forfeited) seat.peer?.send(message);
    }
  }

  String _cleanName(String name, PlayerColor color) {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return color.name;
    return clean.length > 16 ? clean.substring(0, 16) : clean;
  }

  String _newToken() {
    final secure = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        secure.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}

class _NoPeer implements Peer {
  static final instance = _NoPeer();

  @override
  void send(Map<String, Object?> message) {}
}
