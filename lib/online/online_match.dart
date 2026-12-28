import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../engine.dart';
import '../game/game_controller.dart';
import '../players.dart';
import 'online_client.dart';

/// Jogadas que o servidor confirmou (dado rolado e peça movida), na ordem.
/// O controlador da partida consome uma por vez, no ritmo das animações.
/// Como a pessoa saiu da tela da partida online.
enum OnlineExit {
  /// Saiu da partida (na sala com amigos, o lugar fica guardado).
  leave,

  /// Quer jogar outra.
  again,

  /// Quer jogar outra com a mesma sala de amigos.
  rematch,
}

/// Fila das jogadas confirmadas pelo servidor, na ordem em que chegaram.
class ServerActions extends ChangeNotifier {
  final _items = Queue<GameEvent>();
  Completer<GameEvent>? _waiter;

  bool get isEmpty => _items.isEmpty;

  /// O controlador está parado esperando o servidor.
  bool get hasWaiter => _waiter != null;

  GameEvent? get peek => _items.isEmpty ? null : _items.first;

  void add(GameEvent event) {
    final waiter = _waiter;
    if (waiter != null) {
      _waiter = null;
      waiter.complete(event);
    } else {
      _items.add(event);
    }
    notifyListeners();
  }

  Future<GameEvent> next() {
    if (_items.isNotEmpty) return Future.value(_items.removeFirst());
    return (_waiter = Completer<GameEvent>()).future;
  }

  /// Descarta tudo e solta quem estava esperando (partida ressincronizada
  /// ou tela fechada).
  void reset() {
    _items.clear();
    final waiter = _waiter;
    _waiter = null;
    waiter?.completeError(const PlayerCancelled());
  }
}

/// Uma partida online em andamento, ligando o servidor ao [GameController]
/// de sempre: o controlador continua aplicando as regras e animando, mas o
/// valor do dado e as jogadas dos outros vêm do servidor.
class OnlineMatch {
  OnlineMatch(this.client) {
    _sub = client.updates.listen(_onUpdate);
    final game = client.game;
    if (game != null) _serverState = game.state;
  }

  final OnlineClient client;
  final actions = ServerActions();
  late final StreamSubscription<OnlineGameUpdate> _sub;
  GameState? _serverState;
  GameController? _controller;
  Timer? _check;

  /// Chamado quando o estado daqui se perdeu do servidor (ex.: depois de
  /// cair a conexão): a tela monta um controlador novo a partir dele.
  VoidCallback? onResync;

  PlayerColor get me => client.me!;

  bool get quick => client.room?.quick ?? false;

  /// Dá para jogar outra com os mesmos amigos, sem criar sala.
  bool get canRematch => client.room?.canRematch ?? false;

  /// Amigos que já pediram a revanche, enquanto a pessoa vê o placar.
  List<String> get waitingRematch => switch (client.room) {
    final room? when room.waiting => [
      for (final seat in room.readySeats)
        if (seat.color != client.me) seat.name,
    ],
    _ => const [],
  };

  /// A máquina está jogando por quem usa este aparelho, e dá para retomar.
  bool get canTakeBack {
    final color = client.me;
    if (color == null || client.channelDown || client.forfeited) return false;
    if (_serverState?.winner == color) return false; // só assiste
    return seatOf(color)?.away ?? false;
  }

  /// O servidor já encerrou a partida (a tela pode ainda estar mostrando as
  /// últimas jogadas).
  bool get over => _serverState?.isFinished ?? false;

  bool _closed = false;

  /// A partida acabou para esta pessoa, que saiu depois do 1º lugar: o que o
  /// servidor mandar daqui em diante não interessa mais.
  void leaveForGood() {
    _closed = true;
    _check?.cancel();
    client.leave();
  }

  OnlineSeat? seatOf(PlayerColor color) => client.room?.seatOf(color);

  PieceCharacter characterOf(PlayerColor color) =>
      seatOf(color)?.character ?? PieceCharacter.pin;

  /// Monta o controlador a partir do último estado do servidor.
  GameController createController({
    Duration Function(Move move)? moveAnimation,
    Duration rollAnimation = Duration.zero,
  }) {
    _controller?.removeListener(_scheduleCheck);
    actions.reset();
    final state = _serverState ?? client.game!.state;
    final players = [
      for (final color in state.players)
        if (color == me)
          OnlineHumanPlayer(
            name: seatOf(color)?.name ?? '',
            color: color,
            avatar: seatOf(color)?.avatar ?? color,
            match: this,
          )
        else
          RemotePlayer(
            name: seatOf(color)?.name ?? '',
            color: color,
            avatar: seatOf(color)?.avatar ?? color,
            match: this,
          ),
    ];
    final controller = GameController(
      players: players,
      initialState: state,
      autoPlaySingleMove: false,
      moveAnimation: moveAnimation,
      rollAnimation: rollAnimation,
      rollSource: _rollFor,
      lastRoll: client.game?.state.lastRoll,
      lastRollBy: client.game?.state.lastRoll == null
          ? null
          : state.currentPlayer,
    );
    _controller = controller..addListener(_scheduleCheck);
    return controller;
  }

  /// Valor do dado para [player]: pede ao servidor (se for a vez daqui) e
  /// espera o resultado que ele sorteou.
  Future<int> _rollFor(Player player) async {
    if (player is OnlineHumanPlayer && !player.consumeServerFirst()) {
      client.roll();
    }
    final event = await actions.next();
    if (event is DiceRolled && event.color == player.color) return event.value;
    _desync();
    throw const PlayerCancelled();
  }

  /// Movimento que o servidor confirmou para [color], entre os [moves].
  Future<Move> serverMove(PlayerColor color, List<Move> moves) async {
    final event = await actions.next();
    if (event is PieceMoved && event.move.color == color) {
      final match = moves
          .where((m) => m.pieceIndex == event.move.pieceIndex)
          .firstOrNull;
      if (match != null) return match;
    }
    _desync();
    throw const PlayerCancelled();
  }

  void _onUpdate(OnlineGameUpdate update) {
    if (_closed) return;
    _serverState = update.state;
    final hadController = _controller != null;
    for (final event in update.events) {
      if (event is DiceRolled || event is PieceMoved) actions.add(event);
    }
    // Atualização sem eventos com a partida já andando (ex.: depois de
    // reconectar): confere se o estado daqui bate.
    if (!hadController) return;
    if (update.rejoined) {
      // Voltou depois de cair: um toque dado sem conexão nunca chegou ao
      // servidor, e a tela ficaria esperando a resposta dele.
      _desync();
    } else {
      _scheduleCheck();
    }
  }

  /// Confere, quando tudo estiver parado, se o estado daqui é o mesmo do
  /// servidor. Se não for, monta tudo de novo a partir do servidor.
  void _scheduleCheck() {
    _check?.cancel();
    if (_closed) return;
    _check = Timer(const Duration(milliseconds: 600), () {
      final controller = _controller;
      final server = _serverState;
      if (controller == null || server == null) return;
      if (!actions.isEmpty) return; // ainda há jogadas para mostrar
      final me = controller.players.whereType<OnlineHumanPlayer>().firstOrNull;
      final idle =
          actions.hasWaiter ||
          (me != null && (me.isWaitingForRoll || me.isWaitingForMove)) ||
          controller.state.isFinished;
      if (!idle) return;
      if (server.isFinished && !controller.state.isFinished) {
        // Acabou antes do 2º lugar (só a máquina ainda jogava, ou o servidor
        // é antigo e para no 1º).
        controller.finish(server);
        actions.reset();
      } else if (_position(controller.state) != _position(server)) {
        _desync();
      }
    });
  }

  /// O que precisa bater com o servidor. As contagens ficam de fora: um
  /// servidor antigo não as manda.
  static String _position(GameState state) => jsonEncode(
    state.toJson()
      ..remove('captures')
      ..remove('losses')
      ..remove('runnerUp'),
  );

  void _desync() {
    if (_closed) return;
    scheduleMicrotask(() => onResync?.call());
  }

  void dispose() {
    _check?.cancel();
    _controller?.removeListener(_scheduleCheck);
    _sub.cancel();
    actions.reset();
  }
}

/// Quem joga neste aparelho numa partida online. Toca no dado e nas peças
/// como sempre; a jogada vai para o servidor, que confirma. Se o tempo
/// acabar, o servidor joga por ela e o lance chega por aqui do mesmo jeito.
class OnlineHumanPlayer extends HumanPlayer {
  OnlineHumanPlayer({
    required super.name,
    required super.color,
    required this.avatar,
    required this.match,
  });

  @override
  final PlayerColor avatar;
  final OnlineMatch match;

  @override
  String? get nickname => null; // "Você"

  bool _serverFirst = false;

  /// O servidor rolou por ela (tempo esgotado); não precisa pedir.
  bool consumeServerFirst() {
    final value = _serverFirst;
    _serverFirst = false;
    return value;
  }

  void _watchServer() {
    final next = match.actions.peek;
    if (next is DiceRolled && next.color == color && isWaitingForRoll) {
      _serverFirst = true;
      roll();
    }
  }

  @override
  Future<void> waitForRoll(GameState state) {
    final request = super.waitForRoll(state);
    match.actions.addListener(_watchServer);
    _watchServer();
    return request.whenComplete(
      () => match.actions.removeListener(_watchServer),
    );
  }

  @override
  Future<Move> chooseMove(GameState state, List<Move> moves) async {
    final local = super.chooseMove(state, moves);
    final allEquivalent = moves.every(
      (m) => m.from == moves.first.from && m.to == moves.first.to,
    );
    if (allEquivalent) {
      // Não há o que escolher: manda direto.
      abandon();
      match.client.move(moves.first.pieceIndex);
    } else {
      unawaited(
        local.then(
          (m) => match.client.move(m.pieceIndex),
          onError: (Object _) {},
        ),
      );
    }
    try {
      return await match.serverMove(color, moves);
    } finally {
      abandon();
    }
  }

  @override
  void cancel() {
    match.actions.removeListener(_watchServer);
    super.cancel();
  }
}

/// Outro jogador da partida online (pessoa ou máquina). As jogadas dele
/// chegam pelo servidor.
class RemotePlayer extends Player {
  RemotePlayer({
    required super.name,
    required super.color,
    required this.avatar,
    required this.match,
  });

  @override
  final PlayerColor avatar;
  final OnlineMatch match;

  @override
  String? get nickname => name;

  /// A máquina está jogando por ele (caiu, ficou ausente ou saiu).
  bool get replacedByBot => match.seatOf(color)?.replacedByBot ?? false;

  @override
  Future<void> waitForRoll(GameState state) => Future.value();

  @override
  Future<Move> chooseMove(GameState state, List<Move> moves) =>
      match.serverMove(color, moves);
}
