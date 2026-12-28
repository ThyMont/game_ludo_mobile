import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine.dart';
import '../players.dart';

/// Uma linha do histórico de jogadas mostrado na tela.
class HistoryEntry {
  const HistoryEntry(this.color, this.text);
  final PlayerColor color;
  final String text;
}

/// Conduz a partida: pede ao jogador da vez para rolar e escolher, aplica no
/// motor e avisa a tela. Não sabe se o jogador é humano, bot ou remoto.
class GameController extends ChangeNotifier {
  GameController({
    required List<Player> players,
    this.engine = const GameEngine(),
    Dice? dice,
    this.autoPlaySingleMove = true,
    this.moveAnimation,
    this.rollAnimation = Duration.zero,
    this.rollSource,
    this.askContinue,
    GameState? initialState,
    List<HistoryEntry> history = const [],
    this._lastRoll,
    this._lastRollBy,
  }) : players = List.unmodifiable(players),
       _dice = dice ?? Dice(),
       _state =
           initialState ?? engine.newGame([for (final p in players) p.color]) {
    _history.addAll(history);
    _leader = leaderOf(_state);
  }

  final List<Player> players;
  final GameEngine engine;

  /// Joga sozinho quando só existe uma opção de verdade.
  final bool autoPlaySingleMove;

  /// Quanto tempo a tela leva para animar um movimento. A partida espera
  /// esse tempo antes de seguir, para a próxima jogada não atropelar a peça
  /// que ainda está andando. Sem ele (ex.: testes do motor), não espera.
  final Duration Function(Move move)? moveAnimation;

  /// Quanto tempo o dado gira na tela. O resultado só é aplicado (e
  /// anunciado no histórico) depois disso.
  final Duration rollAnimation;

  /// De onde vem o valor do dado. Sem ele, o dado deste aparelho; no modo
  /// online, o servidor é quem sorteia.
  final Future<int> Function(Player player)? rollSource;

  /// Partida local: a máquina ganhou. Pergunta se a pessoa quer continuar
  /// pelo 2º lugar; sem ele, continua direto.
  final Future<bool> Function()? askContinue;
  final Dice _dice;

  GameState _state;
  GameState get state => _state;

  int? _lastRoll;
  PlayerColor? _lastRollBy;

  /// Último valor do dado (continua visível depois do movimento).
  int? get lastRoll => _lastRoll;

  /// Cor de quem fez a última rolagem (o dado é pintado com ela).
  PlayerColor? get lastRollBy => _lastRollBy;

  bool _awaitingRoll = false;

  /// A pessoa deste aparelho está na vez e o dado dela ainda não saiu (no
  /// online, também enquanto o servidor sorteia).
  bool get awaitingYourRoll =>
      _awaitingRoll && !_state.isFinished && currentPlayer.isLocalHuman;

  /// Cor do dado: a de quem rolou por último, até chegar a vez da pessoa
  /// deste aparelho. Aí já é a dela, como o botão.
  PlayerColor get diceColor => awaitingYourRoll
      ? _state.currentPlayer
      : _lastRollBy ?? _state.currentPlayer;

  int _rollCount = 0;

  /// Conta as rolagens; muda a cada uma, mesmo que o valor se repita (a
  /// tela usa para saber quando girar o dado).
  int get rollCount => _rollCount;

  final List<HistoryEntry> _history = [];

  /// Jogadas mais recentes primeiro.
  List<HistoryEntry> get history => List.unmodifiable(_history.reversed);

  List<Move> _pendingMoves = const [];

  /// Movimentos que o humano local pode escolher agora (peças destacadas).
  List<Move> get selectableMoves => _pendingMoves;

  bool _settled = true;

  /// Nenhuma peça está andando na tela. O resultado só aparece quando a
  /// última peça termina de chegar ao centro.
  bool get settled => _settled;

  late PlayerColor? _leader;

  /// Quem está na frente, com a coroa (null com empate). Só muda depois que
  /// a peça termina de andar.
  PlayerColor? get leader => _leader;

  /// Alguém já ganhou e os outros ainda disputam o 2º lugar.
  bool get playingForSecond => _state.winner != null && !_state.isFinished;

  bool _running = false;
  bool _disposed = false;

  Player get currentPlayer =>
      players.firstWhere((p) => p.color == _state.currentPlayer);

  Player playerOf(PlayerColor color) =>
      players.firstWhere((p) => p.color == color);

  Player? get winner => _state.winner == null ? null : playerOf(_state.winner!);

  /// O botão "Rolar dado" está liberado?
  bool get canRoll {
    final player = currentPlayer;
    return player is HumanPlayer && player.isWaitingForRoll;
  }

  /// Começa (ou recomeça) o laço de turnos.
  void start() {
    if (_running) return;
    _running = true;
    unawaited(_loop());
  }

  void roll() {
    final player = currentPlayer;
    if (player is HumanPlayer) player.roll();
  }

  void pick(Move move) {
    final player = currentPlayer;
    if (player is HumanPlayer && _pendingMoves.contains(move)) {
      _pendingMoves = const [];
      player.pick(move);
    }
  }

  /// Encerra a partida como está, ou com o [result] que o servidor mandou.
  void finish([GameState? result]) {
    if (_state.isFinished || _disposed) return;
    _state = result ?? _state.ended();
    _pendingMoves = const [];
    if (_settled) _leader = leaderOf(_state);
    for (final p in players) {
      p.cancel();
    }
    _notify();
  }

  bool get _stopped => _disposed || _state.isFinished;

  Future<void> _loop() async {
    try {
      while (!_stopped) {
        final player = currentPlayer;
        final int value;
        if (_state.phase == TurnPhase.awaitingMove) {
          // Partida retomada depois de rolar e antes de mover.
          value = _state.lastRoll!;
        } else {
          // Pede a rolagem antes de avisar a tela, para o botão já
          // aparecer liberado nesse mesmo quadro.
          final rollRequest = player.waitForRoll(_state);
          _awaitingRoll = true;
          _notify();
          await rollRequest;
          if (_stopped) return;

          final source = rollSource;
          value = source == null ? _dice.roll() : await source(player);
          if (_stopped) return;
          _awaitingRoll = false;
          _lastRoll = value;
          _lastRollBy = player.color;
          _rollCount++;
          if (rollAnimation > Duration.zero) {
            _notify();
            await Future<void>.delayed(rollAnimation);
            if (_stopped) return;
          }
          final rolled = engine.roll(_state, value);
          _state = rolled.state;
          _record(rolled.events);
          _recoveries = 0; // a partida andou: erros antigos não contam mais

          if (_state.phase != TurnPhase.awaitingMove) continue;
        }

        final moves = engine.legalMoves(_state);
        final Move move;
        // Se todas as opções dão no mesmo (ex.: 6 com todas na base), não
        // há o que escolher.
        final allEquivalent = moves.every(
          (m) => m.from == moves.first.from && m.to == moves.first.to,
        );
        if (allEquivalent && autoPlaySingleMove) {
          move = moves.first;
        } else {
          if (player.isLocalHuman) _pendingMoves = moves;
          final choice = player.chooseMove(_state, moves);
          _notify();
          move = await choice;
          _pendingMoves = const [];
          if (_stopped) return;
        }

        final moved = engine.applyMove(_state, move);
        final won = moved.events.any((e) => e is GameWon);
        // No jogo local, a vitória da pessoa encerra a partida.
        _state = won && rollSource == null && player.isLocalHuman
            ? moved.state.ended()
            : moved.state;
        final wait = moveAnimation?.call(move) ?? Duration.zero;
        _settled = wait == Duration.zero;
        if (_settled) _leader = leaderOf(_state);
        _record(moved.events, roll: value);
        _recoveries = 0; // a partida andou: erros antigos não contam mais

        if (!_settled) {
          await Future<void>.delayed(wait);
          if (_disposed) return;
          _settled = true;
          _leader = leaderOf(_state);
          _notify();
        }
        if (won && !_stopped) {
          final ask = askContinue;
          if (ask != null && !await ask()) finish();
        }
      }
      _notify();
    } on PlayerCancelled {
      // Tela fechada ou partida reiniciada.
    } on Object catch (error, stack) {
      // Um erro inesperado não pode deixar a partida parada para sempre:
      // registra e retoma o laço do ponto onde o estado está (o estado é
      // imutável e só muda depois de cada passo completo).
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'ludo',
          context: ErrorDescription('no laço da partida'),
        ),
      );
      if (!_disposed && _recoveries++ < 3) {
        _running = false;
        scheduleMicrotask(start);
      }
    } finally {
      _running = false;
    }
  }

  /// Erros inesperados desde a última vez que a partida andou.
  int _recoveries = 0;

  void _record(List<GameEvent> events, {int? roll}) {
    for (final event in events) {
      final text = switch (event) {
        PieceMoved(:final move) when move.leavesBase =>
          'tirou $roll e saiu da base.',
        PieceMoved(:final move) when move.finishes =>
          'tirou $roll e chegou ao centro.',
        PieceMoved() => 'tirou $roll e andou $roll casas.',
        PieceCaptured(:final capture) =>
          'capturou uma peça de ${playerOf(capture.color).name}.',
        NoLegalMoves(:final value) => 'tirou $value e não pôde mover.',
        TooManySixes() => 'tirou três 6 seguidos e perdeu a vez.',
        GameWon() => 'venceu a partida!',
        SecondPlace() => 'ficou em 2º lugar.',
        _ => null,
      };
      if (text == null) continue;
      final color = switch (event) {
        PieceMoved(:final move) => move.color,
        PieceCaptured(:final by) => by,
        NoLegalMoves(:final color) => color,
        TooManySixes(:final color) => color,
        GameWon(:final color) => color,
        SecondPlace(:final color) => color,
        _ => _state.currentPlayer,
      };
      _history.add(HistoryEntry(color, '${playerOf(color).name} $text'));
    }
    if (_history.length > 30) _history.removeRange(0, _history.length - 30);
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final p in players) {
      p.cancel();
    }
    super.dispose();
  }
}
