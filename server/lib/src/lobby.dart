import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:vludo_engine/vludo_engine.dart';

import 'room.dart';

/// A versão mais antiga do app aceita, lida de `VLUDO_MIN_PROTOCOL` (veja
/// fly.toml). Nunca passa da versão deste servidor, para um engano na
/// configuração não deixar todo mundo de fora.
int minProtocolFrom(Map<String, String> env) {
  final value = int.tryParse(env['VLUDO_MIN_PROTOCOL']?.trim() ?? '');
  return (value ?? minOnlineProtocol).clamp(minOnlineProtocol, onlineProtocol);
}

/// O menor número de build do app aceito, lido de `VLUDO_MIN_BUILD` (veja
/// fly.toml). Sem ele, 0: aceita todos.
int minBuildFrom(Map<String, String> env) =>
    int.tryParse(env['VLUDO_MIN_BUILD']?.trim() ?? '') ?? 0;

/// Guarda as salas abertas e a fila da partida rápida, e traduz as
/// mensagens dos jogadores em ações.
///
/// Mensagens que o app envia (JSON):
///
/// * `{"type":"hello","protocol":2,"build":4}`: a versão do app, logo ao
///   conectar. Se for antiga demais, tudo o que ela pedir vira
///   `update_required`, e o app inteiro exige a atualização;
/// * `{"type":"create","name":"Ana","players":4}`: cria sala privada e entra;
/// * `{"type":"join","code":"K7QX","name":"Bia"}`: entra pelo código;
/// * `{"type":"quick","name":"Ana"}`: entra na fila da partida rápida, de
///   4 jogadores. Se não lotar em [Lobby.queueFill], a máquina completa;
/// * `{"type":"resume","code":"K7QX","token":"..."}`: volta depois de cair;
/// * `{"type":"start"}`: quem criou a sala privada começa sem esperar lotar;
/// * `{"type":"fillBots","value":true}`: quem criou a sala privada escolhe se
///   a máquina ocupa os lugares vazios quando a partida começar;
/// * `{"type":"roll"}` e `{"type":"move","piece":2}`: jogadas;
/// * `{"type":"back"}`: retoma o controle quando a máquina joga no lugar;
/// * `{"type":"rematch","code":"K7QX","token":"...","name":"Ana"}`: depois
///   do fim, joga de novo com a mesma sala de amigos;
/// * `{"type":"ping"}`: confere se a conexão está viva (resposta: `pong`);
/// * `{"type":"leave"}`: sai da sala ou da fila.
///
/// Respostas: `queued` (na fila), `joined` (só para quem entrou), `room`
/// (lugares), `game` (estado, eventos e peças que podem andar) e `error`.
class Lobby {
  Lobby({
    Random? random,
    this.emptyRoomTimeout = const Duration(minutes: 10),
    this.timings = const RoomTimings(),
    this.queueFill = const Duration(seconds: 15),
    this.botNames = defaultBotNames,
    this.minProtocol = minOnlineProtocol,
    this.minBuild = 0,
    this.inviteUrl = '',
  }) : _random = random ?? Random.secure();

  /// Endereço público dos convites (veja InviteConfig.publicUrl).
  final String inviteUrl;

  /// Jogadores por partida rápida.
  static const quickPlayers = 4;

  /// Apelidos dos jogadores da máquina que completam a partida rápida.
  static const defaultBotNames = [
    'Lulu',
    'Tatá',
    'Biel',
    'Mari',
    'Duda',
    'Rafa',
    'Gabi',
    'Leo',
    'Nina',
    'Caio',
    'Juju',
    'Teo',
    'Lia',
    'Davi',
    'Malu',
    'Pipo',
    'Zeca',
    'Nanda',
    'Guto',
    'Babi',
    'Nico',
    'Lara',
    'Tito',
    'Mel',
  ];

  /// Quanto a fila espera gente de verdade antes de a máquina completar.
  final Duration queueFill;

  final List<String> botNames;

  /// A versão mais antiga do app que pode jogar aqui.
  final int minProtocol;

  /// O número de build mais antigo do app que ainda pode ser usado.
  final int minBuild;

  final Random _random;

  /// Quanto tempo uma sala sem ninguém conectado espera antes de sumir.
  final Duration emptyRoomTimeout;

  final RoomTimings timings;

  final Map<String, Room> rooms = {};
  final Map<String, Timer> _cleanup = {};

  /// Fila da partida rápida.
  final List<Session> queue = [];
  Timer? _queueTimer;

  /// Letras e números sem os parecidos (0/O, 1/I/L).
  static const _codeChars = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  Session connect(Peer peer) => Session._(this, peer);

  void dispose() {
    for (final timer in _cleanup.values) {
      timer.cancel();
    }
    _cleanup.clear();
    _queueTimer?.cancel();
    for (final room in rooms.values) {
      room.dispose();
    }
  }

  Room _create(int capacity, RoomKind kind) {
    String code;
    do {
      code = [
        for (var i = 0; i < 4; i++)
          _codeChars[_random.nextInt(_codeChars.length)],
      ].join();
    } while (rooms.containsKey(code));
    final room = Room(
      code,
      capacity,
      kind: kind,
      timings: timings,
      random: _random,
      inviteUrl: inviteUrl,
    );
    rooms[code] = room;
    return room;
  }

  Room _find(Object? code) {
    final room = rooms[(code as String? ?? '').trim().toUpperCase()];
    if (room == null) throw RoomError('no_room', 'Sala não encontrada.');
    return room;
  }

  void _enqueue(Session session) {
    queue.add(session);
    session._queued = true;
    _queueTimer ??= Timer(queueFill, _fillQueue);
    if (queue.length >= quickPlayers) {
      _startQuick(queue.length);
    } else {
      _queueChanged();
    }
  }

  void _dequeue(Session session) {
    if (!session._queued) return;
    queue.remove(session);
    session._queued = false;
    if (queue.isEmpty) {
      _queueTimer?.cancel();
      _queueTimer = null;
    } else {
      _queueChanged();
    }
  }

  void _queueChanged() {
    for (final s in queue) {
      s._peer.send({
        'type': 'queued',
        'players': quickPlayers,
        'waiting': queue.length,
      });
    }
  }

  /// Ninguém mais apareceu a tempo: a máquina completa os lugares.
  void _fillQueue() {
    _queueTimer = null;
    if (queue.isNotEmpty) _startQuick(queue.length);
  }

  void _startQuick(int humans) {
    _queueTimer?.cancel();
    _queueTimer = null;
    final group = queue.sublist(0, min(humans, quickPlayers));
    queue.removeRange(0, group.length);
    final room = _create(quickPlayers, RoomKind.quick);
    // Sorteia a ordem dos lugares, para a máquina não ficar sempre nas
    // mesmas cores.
    final slots = [
      for (final s in group) s,
      for (var i = group.length; i < quickPlayers; i++) null,
    ]..shuffle(_random);
    final names = _botNames({for (final s in group) s._queuedName});
    var nextName = 0;
    for (final s in slots) {
      if (s == null) {
        room.addBot(names[nextName++ % names.length]);
      } else {
        s._queued = false;
        s._enter(
          room,
          room.join(
            s._queuedName,
            s._peer,
            avatar: s._queuedAvatar,
            protocol: s._protocol,
          ),
          autoStart: false,
        );
      }
    }
    room.start(room.host!);
    if (queue.isNotEmpty) {
      _queueTimer = Timer(queueFill, _fillQueue);
      _queueChanged();
    }
  }

  /// Apelidos da máquina em ordem sorteada, sem repetir os das pessoas.
  List<String> _botNames(Iterable<String> people) {
    final taken = {for (final n in people) n.toLowerCase()};
    return [
      for (final n in botNames)
        if (!taken.contains(n.toLowerCase())) n,
    ]..shuffle(_random);
  }

  void _touched(Room room) {
    _cleanup.remove(room.code)?.cancel();
    if (!room.isEmpty) return;
    _cleanup[room.code] = Timer(emptyRoomTimeout, () {
      _cleanup.remove(room.code);
      if (room.isEmpty) {
        room.dispose();
        rooms.remove(room.code);
      }
    });
  }
}

/// Uma conexão de jogador: em qual sala e lugar ela está.
class Session {
  Session._(this._lobby, this._peer);

  final Lobby _lobby;
  final Peer _peer;
  Room? room;
  Seat? seat;
  bool _queued = false;
  String _queuedName = '';
  PlayerColor? _queuedAvatar;

  /// Versão que o app informou; sem informar, é de antes da checagem.
  int _protocol = 0;

  /// 0 nos apps de antes desta checagem, que não o informam.
  int _build = 0;

  static String _name(Map<String, Object?> msg) => msg['name'] as String? ?? '';

  /// Cor do mascote do perfil; inválida ou ausente vira a cor do lugar.
  static PlayerColor? _avatar(Map<String, Object?> msg) =>
      PlayerColor.values.asNameMap()[msg['avatar']];

  /// Recebe uma mensagem de texto do app.
  void onText(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is! Map) throw const FormatException();
      _handle(decoded.cast<String, Object?>());
    } on RoomError catch (e) {
      _peer.send({'type': 'error', 'code': e.code, 'message': e.message});
    } on FormatException {
      _badMessage();
    } on TypeError {
      _badMessage();
    }
  }

  /// A conexão caiu ou foi fechada.
  void onClose() {
    _lobby._dequeue(this);
    final room = this.room;
    if (room == null) return;
    room.disconnect(_peer);
    _forget(room);
  }

  void _badMessage() => _peer.send({
    'type': 'error',
    'code': 'bad_message',
    'message': 'Mensagem inválida.',
  });

  void _handle(Map<String, Object?> msg) {
    switch (msg['type']) {
      case 'hello':
        _protocol = msg['protocol'] as int;
        _build = msg['build'] as int? ?? 0;
        _requireUpdated();
      case 'create':
        _requireFree();
        final room = _lobby._create(
          msg['players'] as int? ?? 4,
          RoomKind.private,
        );
        _join(room, msg);
      case 'join':
        _requireFree();
        final room = _lobby._find(msg['code']);
        if (room.kind == RoomKind.quick) {
          throw RoomError('no_room', 'Sala não encontrada.');
        }
        _join(room, msg);
      case 'quick':
        _requireFree();
        _queuedName = _name(msg);
        _queuedAvatar = _avatar(msg);
        _lobby._enqueue(this);
      case 'resume':
        _requireFree();
        final room = _lobby._find(msg['code']);
        _enter(room, room.resume(msg['token'] as String? ?? '', _peer));
      case 'rematch':
        final room = _lobby._find(msg['code']);
        if (this.room != room) _requireFree();
        _enter(
          room,
          room.rematch(
            msg['token'] as String? ?? '',
            _name(msg),
            _peer,
            avatar: _avatar(msg),
            protocol: _protocol,
          ),
        );
      case 'start':
        final (room, seat) = _requireRoom();
        _start(room, seat);
      case 'fillBots':
        final (room, seat) = _requireRoom();
        room.setFillBots(seat, msg['value'] as bool);
      case 'roll':
        final (room, seat) = _requireRoom();
        room.roll(seat);
      case 'move':
        final (room, seat) = _requireRoom();
        room.move(seat, msg['piece'] as int);
      case 'back':
        final (room, seat) = _requireRoom();
        room.takeBack(seat);
      case 'ping':
        _peer.send({'type': 'pong'});
      case 'leave':
        _lobby._dequeue(this);
        final room = this.room;
        if (room != null) {
          room.leave(_peer);
          _forget(room);
        }
        _peer.send({'type': 'left'});
      default:
        throw RoomError('bad_message', 'Tipo de mensagem desconhecido.');
    }
  }

  void _join(Room room, Map<String, Object?> msg) => _enter(
    room,
    room.join(_name(msg), _peer, avatar: _avatar(msg), protocol: _protocol),
  );

  void _enter(Room room, Seat seat, {bool autoStart = true}) {
    this.room = room;
    this.seat = seat;
    _lobby._touched(room);
    _peer.send({
      'type': 'joined',
      'code': room.code,
      'kind': room.kind.name,
      'color': seat.color.name,
      'token': seat.token,
    });
    // `join` já avisou a sala antes de este jogador saber a própria cor;
    // manda de novo para ele ter a lista atualizada logo após o `joined`.
    _peer.send({'type': 'room', 'room': room.toJson()});
    final snapshot = room.snapshot();
    if (snapshot != null) {
      _peer.send(snapshot);
    } else if (autoStart && room.isReady) {
      // Lotou ou todos voltaram para a revanche: começa sozinha.
      _start(room, room.host!);
    }
  }

  /// Entre amigos, o nome já diz quem é a máquina.
  void _start(Room room, Seat by) => room.start(
    by,
    bots: [
      if (room.fillBots)
        for (final n in _lobby._botNames(const [])) 'Bot $n',
    ],
  );

  void _forget(Room room) {
    this.room = null;
    seat = null;
    _lobby._touched(room);
  }

  void _requireUpdated() {
    if (_protocol >= _lobby.minProtocol && _build >= _lobby.minBuild) return;
    throw RoomError('update_required', 'Atualize o app para continuar.');
  }

  /// A sala começou a revanche sem esta pessoa: ela não está mais lá.
  void _checkSeat() {
    final room = this.room;
    if (room != null && !room.seats.contains(seat)) _forget(room);
  }

  void _requireFree() {
    _requireUpdated();
    _checkSeat();
    // Já perdeu a partida rápida por ausência: não está mais preso a ela.
    if (seat?.forfeited ?? false) {
      final old = room!;
      old.leave(_peer);
      _forget(old);
    }
    if (room != null) throw RoomError('in_room', 'Você já está numa sala.');
    if (_queued) {
      throw RoomError('in_queue', 'Você já está na fila da partida rápida.');
    }
  }

  (Room, Seat) _requireRoom() {
    _checkSeat();
    final room = this.room, seat = this.seat;
    if (room == null || seat == null) {
      throw RoomError('no_room', 'Entre numa sala primeiro.');
    }
    return (room, seat);
  }
}
