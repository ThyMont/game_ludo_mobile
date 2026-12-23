import 'dart:async';

import 'package:flutter/foundation.dart';

import '../engine.dart';
import '../ui/board_view.dart' show PieceMotion;
import '../ui/dice_view.dart';
import 'tutorial_lesson.dart';

/// Conduz as lições: espera o toque, aplica no motor de regras e segue para
/// o próximo passo.
class TutorialController extends ChangeNotifier {
  TutorialController({
    required this.lessons,
    required PlayerColor you,
    int lesson = 0,
    this.engine = const GameEngine(),
  }) : seats = TutorialSeats(you) {
    open(lesson);
  }

  final List<TutorialLesson> lessons;
  final TutorialSeats seats;
  final GameEngine engine;

  /// Pausa para dar tempo de ler antes de algo andar sozinho.
  static const pause = Duration(milliseconds: 900);

  int _index = 0;
  int get index => _index;
  TutorialLesson get lesson => lessons[_index];
  bool get isLast => _index == lessons.length - 1;

  int _step = 0;
  TutorialStep get step => lesson.steps[_step];

  late GameState _state;
  GameState get state => _state;

  late String _text;
  String get text => _text;

  List<Move> _moves = const [];
  List<Move> get selectableMoves => _moves;

  int? _dice;
  int? get dice => _dice;
  PlayerColor? _diceColor;
  PlayerColor? get diceColor => _diceColor;
  int _rolls = 0;
  int get rollId => _rolls;

  bool _canRoll = false;
  bool get canRoll => _canRoll;
  bool get isDone => step is LessonDone;

  /// Muda quando a lição troca: o que estava esperando deixa de valer.
  int _run = 0;
  int get run => _run;
  bool _disposed = false;

  void open(int lesson) {
    _run++;
    _index = lesson;
    _state = this.lesson.start(seats);
    _dice = null;
    _diceColor = null;
    _enter(0);
  }

  void _enter(int step) {
    _step = step;
    _text = this.step.text;
    _moves = const [];
    _canRoll = false;
    switch (this.step) {
      case YourRoll():
        // Entre um passo e outro a vez pode ter passado; aqui volta a ser
        // da pessoa, como na rodada seguinte.
        if (_state.currentPlayer != seats.you) _giveTurn(0);
        _canRoll = true;
      case RivalRoll(:final value):
        unawaited(_rivalPlays(value));
      case WalkRoute():
        unawaited(_walk());
      case LessonDone():
        break;
    }
    notifyListeners();
  }

  void _giveTurn(int player) => _state = _state.copyWith(
    currentPlayerIndex: player,
    phase: TurnPhase.awaitingRoll,
    lastRoll: () => null,
    consecutiveSixes: 0,
  );

  /// Espera [d]; devolve false se a lição mudou enquanto isso.
  Future<bool> _wait(Duration d) async {
    final run = _run;
    await Future<void>.delayed(d);
    return !_disposed && run == _run;
  }

  /// Gira o dado e entrega o valor ao motor.
  Future<bool> _rollDice(int value, PlayerColor color) async {
    _dice = value;
    _diceColor = color;
    _rolls++;
    notifyListeners();
    if (!await _wait(DiceView.rollDuration)) return false;
    _state = engine.roll(_state, value).state;
    notifyListeners();
    return true;
  }

  Future<void> roll() async {
    final step = this.step;
    if (!_canRoll || step is! YourRoll) return;
    _canRoll = false;
    if (!await _rollDice(step.value, seats.you)) return;
    final moves = engine.legalMoves(_state);
    if (moves.isEmpty) return _next();
    // Igual à partida: sem escolha de verdade, o peão anda sozinho.
    final same = moves.every(
      (m) => m.from == moves.first.from && m.to == moves.first.to,
    );
    if (same) return _apply(moves.first);
    _moves = moves;
    if (step.choose.isNotEmpty) _text = step.choose;
    notifyListeners();
  }

  Future<void> pick(Move move) async {
    final step = this.step;
    if (!_moves.contains(move) || step is! YourRoll) return;
    _moves = const [];
    final want = step.want;
    if (want == null || want(move)) return _apply(move);
    // Jogada válida, mas não a da lição: mostra, explica e volta.
    final before = _state;
    _state = engine.applyMove(_state, move).state;
    _text = step.retry;
    notifyListeners();
    if (!await _wait(PieceMotion.of(move) + pause * 1.6)) return;
    _state = before;
    _moves = engine.legalMoves(before);
    notifyListeners();
  }

  Future<void> _apply(Move move) async {
    _state = engine.applyMove(_state, move).state;
    notifyListeners();
    if (!await _wait(PieceMotion.of(move))) return;
    _next();
  }

  void _next() => _enter(_step + 1);

  Future<void> _rivalPlays(int value) async {
    if (!await _wait(pause)) return;
    if (_state.currentPlayer != seats.rival) _giveTurn(1);
    if (!await _rollDice(value, seats.rival)) return;
    if (!await _wait(pause ~/ 2)) return;
    final moves = engine.legalMoves(_state);
    if (moves.isEmpty) return _next();
    await _apply(moves.first);
  }

  Future<void> _walk() async {
    if (!await _wait(pause)) return;
    final you = seats.you;
    final from = _state.pieces[you]!.first;
    final walk = Move(
      color: you,
      pieceIndex: 0,
      from: from,
      to: finishedProgress,
    );
    _state = _state.copyWith(
      pieces: {
        ..._state.pieces,
        you: [finishedProgress, ..._state.pieces[you]!.skip(1)],
      },
    );
    notifyListeners();
    if (!await _wait(PieceMotion.of(walk))) return;
    _next();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
