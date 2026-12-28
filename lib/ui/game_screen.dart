import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../engine.dart';
import '../game/game_controller.dart';
import '../players.dart';
import '../game/game_setup.dart';
import '../progress/progress.dart';
import '../game/saved_game.dart';
import '../game/start_roll.dart';
import '../online/online_match.dart';
import '../online/online_strings.dart';
import '../online/pending_result.dart';
import 'app_scope.dart';
import 'board_geometry.dart';
import 'board_view.dart';
import 'colors.dart';
import 'crown.dart';
import 'dice_view.dart';
import 'end_screen.dart';
import 'haptics.dart';
import 'keep_awake.dart';
import 'local_setup_sheet.dart' show seatIcon;
import 'settings_sheet.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';
import 'fonts.dart';
import 'winner_notice.dart';
import 'profile_widgets.dart' show ProfileAvatar, playerLabel;

/// Monta o controlador de uma partida local a partir da configuração.
GameController createLocalGame(
  LocalGameSetup setup, {
  Dice? dice,
  Duration botThinkTime = const Duration(milliseconds: 600),
  Duration Function(Move move)? moveAnimation,
  Duration rollAnimation = Duration.zero,
  PlayerColor? starter,
  Future<bool> Function()? askContinue,
}) {
  final colors = setup.activeColors;
  return GameController(
    dice: dice,
    moveAnimation: moveAnimation,
    rollAnimation: rollAnimation,
    askContinue: askContinue,
    players: setup.buildPlayers(botThinkTime: botThinkTime),
    initialState: starter == null
        ? null
        : GameState.initial(colors)
              .copyWith(currentPlayerIndex: colors.indexOf(starter)),
  );
}

/// Monta o controlador que continua uma partida salva.
GameController resumeLocalGame(
  SavedGame saved, {
  Dice? dice,
  Duration botThinkTime = const Duration(milliseconds: 600),
  Duration Function(Move move)? moveAnimation,
  Duration rollAnimation = Duration.zero,
  Future<bool> Function()? askContinue,
}) {
  return GameController(
    dice: dice,
    moveAnimation: moveAnimation,
    rollAnimation: rollAnimation,
    askContinue: askContinue,
    players: saved.setup.buildPlayers(botThinkTime: botThinkTime),
    initialState: saved.state,
    history: saved.history,
    lastRoll: saved.lastRoll,
    lastRollBy: saved.lastRollBy,
  );
}

/// Tela da partida. Só observa o [GameController]; não conhece as regras.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.setup = LocalGameSetup.standard,
    this.resume,
    this.saves,
    this.createController,
    this.online,
  });

  final LocalGameSetup setup;

  /// Partida online: o servidor sorteia o dado e confirma cada jogada.
  final OnlineMatch? online;

  /// Partida salva para continuar. "Jogar de novo" começa uma nova com o
  /// mesmo setup.
  final SavedGame? resume;

  /// Onde salvar a partida a cada jogada. Sem ele, nada é salvo.
  final GameSaves? saves;

  /// Para testes: monta o controlador no lugar de [createLocalGame].
  final GameController Function()? createController;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameController _controller;
  late LocalGameSetup _setup = widget.resume?.setup ?? widget.setup;
  GameState? _savedState;

  /// Giro do tabuleiro: a base da pessoa fica embaixo à direita.
  late final int _turns = BoardGeometry.quarterTurnsFor(_you);

  /// A cor de quem joga neste aparelho.
  late final PlayerColor? _you = widget.online?.me ?? _setup.you;

  /// Já avisou que não dá para seguir nesta partida online (contou como
  /// derrota ou a sala não existe mais).
  bool _endNoticeShown = false;

  /// Disputa de quem começa, mostrada antes de uma partida nova.
  StartRoll? _startRoll;

  /// Pontos da partida, depois que ela termina (ou null, sem pontuação).
  MatchOutcome? _outcome;
  bool _recorded = false;

  /// Soma a partida ao progresso uma vez só, quando ela acaba (ou quando a
  /// pessoa desiste). Só conta partida de uma pessoa contra a máquina.
  void _recordMatch({bool resigned = false}) {
    if (_recorded) return;
    final progress = AppScope.maybeOf(context)?.progress;
    final you = _you;
    if (progress == null || you == null) return;
    final state = _controller.state;
    // Quem ganhou online já tem o resultado, mesmo assistindo ao resto.
    if (!resigned && !state.isFinished && state.winner != you) return;
    _recorded = true;
    if (widget.online case final online?) {
      PendingResult.clear(online.client.store);
    }
    if (resigned && (widget.online?.quick ?? false)) {
      // Partida rápida abandonada: derrota sem pontos.
      _outcome = progress.record(
        MatchResult(
          players: state.players.length,
          placement: state.players.length,
          captures: 0,
          piecesHome: 0,
          resigned: true,
        ),
      );
      return;
    }
    _outcome = progress.record(MatchResult.of(state, you, resigned: resigned));
  }

  /// Rolagem e vez que o celular já fez sentir.
  int _feltRoll = 0;
  GameState? _feltState;
  PlayerColor? _feltTurn;

  /// Vibra quando o dado de quem joga aqui para e quando chega a vez dela.
  /// (A captura vibra no tabuleiro, quando a peça pousa.)
  void _feel() {
    final settings = AppScope.peek(context)?.settings;
    final state = _controller.state;
    // O estado só muda depois que o dado terminou de girar.
    if (_controller.rollCount != _feltRoll && !identical(state, _feltState)) {
      _feltRoll = _controller.rollCount;
      if (_controller.lastRollBy == _you) {
        Haptics.play(settings, Haptic.diceStopped);
      }
    }
    _feltState = state;
    if (state.currentPlayer != _you) {
      _feltTurn = state.currentPlayer;
    } else if (_controller.canRoll && _feltTurn != _you) {
      _feltTurn = _you;
      Haptics.play(settings, Haptic.yourTurn);
    }
  }

  /// Tocar em qualquer lugar da tela também rola o dado, mas só um instante
  /// depois de a vez chegar: quem ainda está tocando para mover a peça não
  /// rola sem querer.
  static const _screenRollDelay = Duration(milliseconds: 400);
  Timer? _screenRollTimer;
  bool _screenRollReady = false;

  /// O toque começou quando já dava para rolar.
  bool _screenRollPressed = false;

  void _resetScreenRoll() {
    _screenRollTimer?.cancel();
    _screenRollTimer = null;
    _screenRollReady = false;
    _screenRollPressed = false;
  }

  void _updateScreenRoll() {
    if (!_controller.canRoll) return _resetScreenRoll();
    _screenRollTimer ??= Timer(_screenRollDelay, () => _screenRollReady = true);
  }

  void _rollFromScreen() {
    // Com a máquina no lugar da pessoa, a ação é retomar o controle.
    if (!_screenRollPressed || (widget.online?.canTakeBack ?? false)) return;
    _resetScreenRoll();
    _controller.roll();
  }

  void _onChange() {
    _autosave();
    _updateScreenRoll();
    _feel();
    if (_opened) _checkResult();
  }

  void _checkResult() {
    final state = _controller.state;
    if (state.isFinished || state.winner == _you) {
      _recordMatch();
    } else if (widget.online?.client case final client?
        when state.winner != null && !_recorded) {
      // Se o app fechar agora, a colocação deste momento não se perde.
      final room = client.room?.code;
      if (room != null) {
        PendingResult.save(client.store, room, MatchResult.of(state, _you!));
      }
    }
    _announceWinner();
  }

  /// O aviso de quem ganhou, enquanto os outros disputam o 2º lugar.
  bool _winnerAnnounced = false;

  /// A tela já apareceu. Uma partida retomada pode andar antes disso, quando
  /// ainda não dá para contar o resultado nem avisar nada.
  bool _opened = false;
  bool _showWinner = false;
  Timer? _winnerTimer;

  /// Partida local esperando a pessoa dizer se quer continuar.
  Completer<bool>? _continue;

  /// Partida online: avisa quem ganhou, depois que a peça chega ao centro.
  /// A partida não para; quem não responde continua nela.
  void _announceWinner() {
    final online = widget.online;
    if (online == null || online.over || _winnerAnnounced) return;
    if (!_controller.playingForSecond || !_controller.settled) return;
    _winnerAnnounced = true;
    setState(() => _showWinner = true);
    if (_controller.state.winner != _you) {
      _winnerTimer = Timer(const Duration(seconds: 10), _hideWinner);
    }
  }

  void _hideWinner() {
    _winnerTimer?.cancel();
    if (mounted) setState(() => _showWinner = false);
  }

  Future<bool> _askContinue() {
    final answer = _continue = Completer<bool>();
    setState(() {});
    return answer.future;
  }

  void _answerContinue(bool go) {
    final answer = _continue;
    setState(() => _continue = null);
    answer?.complete(go);
  }

  /// Sai da partida online depois do 1º lugar: vale a colocação de agora, e
  /// o placar aparece.
  void _leaveAfterWinner() {
    _hideWinner();
    _controller.finish();
    widget.online!.leaveForGood();
  }

  PieceCharacter _characterOf(PlayerColor color) =>
      widget.online?.characterOf(color) ??
      _setup.characters[color] ??
      PieceCharacter.pin;

  /// O personagem de cada cor, para o tabuleiro.
  Map<PlayerColor, PieceCharacter> get _characters => {
    for (final color in _controller.state.players) color: _characterOf(color),
  };

  /// O tempo do movimento depende da cena de captura do personagem.
  Duration _moveTime(Move move) =>
      PieceMotion.of(move, _characterOf(move.color));

  GameController _create({bool resume = false}) {
    _startRoll = null;
    if (widget.createController != null) return widget.createController!();
    final online = widget.online;
    if (online != null) {
      return online.createController(
        moveAnimation: _moveTime,
        rollAnimation: DiceView.rollDuration,
      );
    }
    final saved = widget.resume;
    final mine =
        AppScope.peek(context)?.profile?.profile.character ??
        PieceCharacter.pin;
    if (resume && saved != null) {
      _setup = saved.setup.withCharacter(mine);
      return resumeLocalGame(
        saved,
        askContinue: _askContinue,
        moveAnimation: _moveTime,
        rollAnimation: DiceView.rollDuration,
      );
    }
    _setup = _setup.drawCharacters(mine);
    final roll = _startRoll = StartRoll.roll(_setup.activeColors);
    return createLocalGame(
      _setup,
      askContinue: _askContinue,
      moveAnimation: _moveTime,
      rollAnimation: DiceView.rollDuration,
      starter: roll.winner,
    );
  }

  /// [same]: a mesma partida, montada de novo. O resultado dela já pode ter
  /// sido contado.
  void _attach(GameController controller, {bool same = false}) {
    if (!same) {
      // Voltou a uma partida online que já tinha ganhado: já foi contada.
      _recorded = widget.online != null && controller.state.winner == _you;
      _outcome = null;
    }
    _feltRoll = controller.rollCount;
    _feltState = controller.state;
    _resetScreenRoll();
    _controller = controller..addListener(_onChange);
    _autosave();
    // Partida nova começa depois da disputa de quem começa.
    if (_startRoll == null) controller.start();
  }

  /// Salva sempre que o estado da partida muda (o estado é imutável, então
  /// basta comparar a referência). Partida terminada apaga o salvamento.
  void _autosave() {
    final saves = widget.saves;
    if (saves == null || identical(_controller.state, _savedState)) return;
    _savedState = _controller.state;
    saves.save(SavedGame.of(_setup, _controller));
  }

  @override
  void initState() {
    super.initState();
    _attach(_create(resume: true));
    final online = widget.online;
    if (online != null) {
      online.onResync = _resync;
      online.client.addListener(_onClient);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _opened = true;
      _checkResult();
    });
  }

  /// O estado daqui se perdeu do servidor: monta tudo de novo a partir dele.
  void _resync() {
    if (!mounted) return;
    setState(() {
      _controller
        ..removeListener(_onChange)
        ..dispose();
      _attach(_create(), same: true);
    });
  }

  void _onClient() {
    final client = widget.online!.client;
    if (!mounted) return;
    // No placar, mostra quem já pediu a revanche.
    if (_controller.winner != null) setState(() {});
    if (_endNoticeShown) return;
    final o = context.s.online;
    if ((client.forfeited || client.matchLost) &&
        _controller.playingForSecond) {
      // Caiu ou ficou ausente depois do 1º lugar: não conta como desistência.
      _endNoticeShown = true;
      _leaveAfterWinner();
    } else if (client.forfeited) {
      _endNoticeShown = true;
      _controller.removeListener(_onChange);
      _recordMatch(resigned: true);
      unawaited(_showEndNotice(o.forfeitTitle, o.forfeitBody));
    } else if (client.matchLost && !_controller.state.isFinished) {
      _endNoticeShown = true;
      unawaited(_showEndNotice(o.matchLostTitle, o.matchLostBody));
    }
  }

  Future<void> _showEndNotice(String title, String body) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.s.backToMenu),
          ),
        ],
      ),
    );
    if (mounted) Navigator.of(context).pop();
  }

  /// Sair da partida online. Na partida rápida conta como derrota; na sala
  /// com amigos a máquina joga até a pessoa voltar.
  Future<void> _leaveOnline() async {
    final online = widget.online!;
    if (_controller.state.isFinished) {
      Navigator.of(context).pop();
      return;
    }
    final o = context.s.online;
    final winner = _controller.state.winner;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(o.leaveQuestion),
        content: Text(
          winner != null
              ? (winner == _you ? o.leaveWonBody : o.leaveNowBody)
              : online.quick
              ? o.leaveQuickBody
              : o.leavePrivateBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.s.keepPlaying),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(o.leave),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    if (_controller.state.isFinished) return; // acabou enquanto decidia
    if (_controller.playingForSecond) return _leaveAfterWinner();
    if (online.quick) {
      _controller.removeListener(_onChange);
      _recordMatch(resigned: true);
      online.client.leave();
    }
    // Na sala com amigos o lugar fica guardado: dá para voltar depois.
    Navigator.of(context).pop(OnlineExit.leave);
  }

  /// Desistir: pergunta antes; confirmando, encerra a partida, apaga o
  /// salvamento e volta ao menu.
  Future<void> _resign() async {
    if (widget.online != null) return _leaveOnline();
    // Depois do 1º lugar, parar não é desistir: vale a colocação de agora.
    final second = _controller.playingForSecond;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          second ? context.s.endNowQuestion : context.s.resignQuestion,
        ),
        content: Text(second ? context.s.endNowBody : context.s.resignBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.s.keepPlaying),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(second ? context.s.endNow : context.s.resign),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    if (_controller.playingForSecond) {
      _controller.finish();
      return;
    }
    if (_controller.state.isFinished) return; // acabou enquanto decidia
    _controller.removeListener(_onChange);
    _recordMatch(resigned: true);
    await widget.saves?.clear();
    if (mounted) Navigator.of(context).maybePop();
  }

  void _restart() {
    if (widget.online case final online?) {
      Navigator.of(context)
          .pop(online.canRematch ? OnlineExit.rematch : OnlineExit.again);
      return;
    }
    // Versão obrigatória: em vez de outra partida, o aviso na tela inicial.
    if (AppScope.peek(context)?.server?.updateRequired ?? false) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _controller
        ..removeListener(_onChange)
        ..dispose();
      _attach(_create());
    });
  }

  @override
  void dispose() {
    _winnerTimer?.cancel();
    _screenRollTimer?.cancel();
    final online = widget.online;
    if (online != null) {
      online.client.removeListener(_onClient);
      online.onResync = null;
    }
    _controller
      ..removeListener(_onChange)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Online, voltar pelo botão do sistema pergunta antes de sair.
    return PopScope<Object?>(
      canPop: widget.online == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_resign());
      },
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) =>
            KeepAwake(enabled: !_controller.state.isFinished, child: child!),
        child: _scaffold(context),
      ),
    );
  }

  /// Nomes nas bases do tabuleiro, iguais aos dos cartões.
  Map<PlayerColor, String> _boardNames(BuildContext context) => {
    for (final p in _controller.players) p.color: playerLabel(context, p),
  };

  List<Widget> _winnerNotice(BuildContext context) {
    final winner = _controller.winner;
    if (winner == null || _controller.state.isFinished) return const [];
    final s = context.s;
    if (_continue != null) {
      return [
        WinnerCard(
          winner: winner.color,
          title: s.playerWon(s.playerName(winner)),
          body: s.keepGoingQuestion,
          stay: s.keepGoing,
          leave: s.seeResults,
          onStay: () => _answerContinue(true),
          onLeave: () => _answerContinue(false),
        ),
      ];
    }
    if (!_showWinner) return const [];
    final color = winner.avatar ?? winner.color;
    return [
      if (winner.color == _you)
        WinnerCard(
          winner: color,
          title: s.youWon,
          body: s.online.wonBody,
          stay: s.online.watch,
          leave: s.online.leave,
          onStay: _hideWinner,
          onLeave: _leaveAfterWinner,
        )
      else
        WinnerBanner(
          winner: color,
          text: s.online.playingForSecond(s.playerName(winner)),
          leave: s.online.leave,
          onLeave: _leaveOnline,
          onClose: _hideWinner,
          closeTooltip: s.close,
        ),
    ];
  }

  Widget _scaffold(BuildContext context) {
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            // O estilo pode mudar pelas configurações no meio da partida.
            listenable: Listenable.merge([
              _controller,
              if (AppScope.maybeOf(context) case final scope?) scope.settings,
              if (widget.online case final online?) online.client,
            ]),
            builder: (context, _) => Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // Os leitores de tela já têm o dado e o botão.
                  excludeFromSemantics: true,
                  onTapDown: (_) => _screenRollPressed = _screenRollReady,
                  onTap: _rollFromScreen,
                  child:
                      MediaQuery.orientationOf(context) == Orientation.landscape
                      ? _LandscapeLayout(
                          controller: _controller,
                          onResign: _resign,
                          onBack: widget.online == null ? null : _resign,
                          quarterTurns: _turns,
                          characters: _characters,
                          online: widget.online,
                        )
                      : Padding(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                          child: Column(
                            children: [
                              _TopBar(
                                title: widget.online == null
                                    ? context.s.localGame
                                    : context.s.online.title,
                                onResign: _resign,
                                onBack: widget.online == null ? null : _resign,
                              ),
                              const SizedBox(height: 8),
                              _PlayersRow(
                                controller: _controller,
                                quarterTurns: _turns,
                                online: widget.online,
                              ),
                              const SizedBox(height: 10),
                              _StatusLine(
                                controller: _controller,
                                online: widget.online,
                              ),
                              const SizedBox(height: 10),
                              Expanded(
                                child: Center(
                                  child: BoardView(
                                    state: _controller.state,
                                    selectableMoves:
                                        _controller.selectableMoves,
                                    onPick: _controller.pick,
                                    quarterTurns: _turns,
                                    names: _boardNames(context),
                                    characters: _characters,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              _DiceRow(
                                controller: _controller,
                                onLeave: _resign,
                                online: widget.online,
                              ),
                            ],
                          ),
                        ),
                ),
                if (_startRoll != null)
                  _StartRollOverlay(
                    key: ObjectKey(_startRoll),
                    roll: _startRoll!,
                    players: _controller.players,
                    onDone: () => setState(() {
                      _startRoll = null;
                      _controller.start();
                    }),
                  ),
                ..._winnerNotice(context),
                if (_controller.state.isFinished &&
                    _controller.settled &&
                    _controller.winner != null)
                  EndOverlay(
                    players: _controller.players,
                    state: _controller.state,
                    winner: _controller.winner!,
                    outcome: _outcome,
                    onPlayAgain: _restart,
                    rematch: widget.online?.canRematch ?? false,
                    waitingRematch: widget.online?.waitingRematch ?? const [],
                    onMenu: widget.online == null
                        ? () => Navigator.of(context).maybePop()
                        : () => Navigator.of(context).pop(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Faixa de botões: um toque que erra o botão por pouco não rola o dado.
class _NoRoll extends StatelessWidget {
  const _NoRoll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: () {},
    child: child,
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onResign, this.onBack});

  final String title;
  final VoidCallback onResign;

  /// No lugar de só voltar (partida online pergunta antes).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    // Título centralizado na tela, independente de quantos botões há de
    // cada lado.
    return _NoRoll(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppFonts.title,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            children: [
              IconButton(
                tooltip: context.s.backToMenu,
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.chevron_left),
              ),
              const Spacer(),
              IconButton(
                tooltip: context.s.resignTooltip,
                onPressed: onResign,
                icon: const Icon(Icons.flag_outlined),
              ),
              const SettingsButton(),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayersRow extends StatelessWidget {
  const _PlayersRow({
    required this.controller,
    this.quarterTurns = 0,
    this.online,
  });

  final GameController controller;
  final OnlineMatch? online;

  /// Giro do tabuleiro: cada cartão fica do mesmo lado da sua base.
  final int quarterTurns;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final chips = [
      for (final player in controller.players)
        _PlayerChip(
          player: player,
          botPlaying: _botPlaying(online, player),
          active: !state.isFinished && state.currentPlayer == player.color,
          leading: controller.leader == player.color,
          finished: state.pieces[player.color]!
              .where((p) => p == finishedProgress)
              .length,
        ),
    ];
    // Cada cartão no mesmo canto da sua base no tabuleiro (em cima à
    // esquerda, em cima à direita, embaixo à esquerda, embaixo à direita).
    final byCorner = <int, Widget>{
      for (final (i, player) in controller.players.indexed)
        BoardGeometry.cornerOf(player.color, quarterTurns): chips[i],
    };
    Widget slot(int corner) =>
        Expanded(child: byCorner[corner] ?? const SizedBox());
    final rows = [
      for (final (left, right) in [(0, 1), (3, 2)])
        if (byCorner.containsKey(left) || byCorner.containsKey(right))
          Row(children: [slot(left), const SizedBox(width: 10), slot(right)]),
    ];
    return Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const SizedBox(height: 8),
          row,
        ],
      ],
    );
  }
}

class _PlayerChip extends StatelessWidget {
  const _PlayerChip({
    required this.player,
    required this.active,
    required this.finished,
    required this.leading,
    this.botPlaying = false,
  });

  /// Em 1º lugar agora: usa a coroa.
  final bool leading;

  final Player player;
  final bool active;
  final int finished;

  /// Partida online: a máquina joga no lugar dele agora.
  final bool botPlaying;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    final info = botPlaying
        ? s.online.botPlaying
        : active
        ? (player.isLocalHuman ? s.yourTurn : s.playing)
        : s.inCenter(finished);
    final avatar = player.avatar;
    final human = _looksHuman(player, botPlaying);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active
              ? context.playerColor(player.color)
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Crowned(
            show: leading,
            child: avatar != null
                ? Container(
                    width: 30,
                    height: 30,
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: context.playerColor(player.color),
                        width: 2.5,
                      ),
                    ),
                    child: ProfileAvatar(color: avatar, size: 24),
                  )
                : Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: context.playerColor(player.color),
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.pieceBorder, width: 3),
                      boxShadow: [
                        BoxShadow(color: palette.shadow, spreadRadius: 1),
                      ],
                    ),
                  ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  playerLabel(context, player),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (MediaQuery.sizeOf(context).height >= 760)
                  Text(
                    info,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: palette.mutedInk),
                  ),
              ],
            ),
          ),
          Icon(
            seatIcon(human ? SeatType.human : SeatType.bot),
            size: 18,
            color: palette.mutedInk,
            semanticLabel: human ? s.human : s.bot,
          ),
        ],
      ),
    );
  }
}

/// Partida online: a máquina está jogando no lugar de [player] (caiu,
/// ficou sem jogar ou saiu).
bool _botPlaying(OnlineMatch? online, Player player) {
  if (online == null) return false;
  if (player is RemotePlayer) return player.replacedByBot;
  final seat = online.seatOf(player.color);
  return seat != null && (seat.away || seat.forfeited);
}

/// Mostra o ícone de pessoa? Online, todo mundo é pessoa, menos quem está
/// com a máquina jogando no lugar.
bool _looksHuman(Player player, bool botPlaying) =>
    player.isLocalHuman || (player is RemotePlayer && !botPlaying);

/// Com uma só pessoa no aparelho os textos falam com "você"; com várias,
/// usam o nome da cor de quem está jogando.
bool _singleHuman(GameController c) =>
    c.players.where((p) => p.isLocalHuman).length == 1;

/// O que dizer agora: de quem é a vez e o que fazer.
String statusText(Strings s, GameController controller) {
  final state = controller.state;

  if (state.isFinished) return s.gameOver;
  final player = controller.currentPlayer;
  final name = s.playerName(player);
  if (!player.isLocalHuman) {
    return player.nickname == null ? s.turnOf(name) : s.turnOfNickname(name);
  }
  final single = _singleHuman(controller);
  if (controller.selectableMoves.isNotEmpty) {
    return s.rolled(
      single ? s.you : name,
      controller.lastRoll ?? 0,
      isYou: single,
    );
  }
  if (controller.canRoll) {
    return single ? s.yourTurnRoll : s.turnOfRoll(name);
  }
  return '';
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller, this.online});

  final GameController controller;
  final OnlineMatch? online;

  @override
  Widget build(BuildContext context) {
    final text = onlineStatus(context.s, controller, this.online);
    final online = this.online;
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          if (online != null) const SizedBox(width: 34),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ),
          if (online != null)
            SizedBox(
              width: 34,
              child: TurnCountdown(
                deadline: online.client.turnDeadline,
                color: controller.state.isFinished
                    ? null
                    : controller.state.currentPlayer,
              ),
            ),
        ],
      ),
    );
  }
}

/// Texto da vez, com os avisos do online (conexão caiu, máquina jogando
/// por você).
String onlineStatus(Strings s, GameController controller, OnlineMatch? online) {
  if (online != null && !controller.state.isFinished) {
    if (online.client.room == null || online.client.channelDown) {
      return s.online.reconnecting;
    }
    if (controller.state.winner == online.me) return s.online.watching;
    final me = online.seatOf(online.me);
    if (me != null && me.away) return s.online.youAreAway;
  }
  return statusText(s, controller);
}

/// Contador dos últimos 10 segundos da jogada, na cor de quem joga. Nos
/// primeiros 5 dos 15 segundos não aparece nada.
class TurnCountdown extends StatefulWidget {
  const TurnCountdown({super.key, required this.deadline, this.color});

  final DateTime? deadline;
  final PlayerColor? color;

  /// A partir de quantos segundos o contador aparece.
  static const visibleFrom = 10;

  @override
  State<TurnCountdown> createState() => _TurnCountdownState();
}

class _TurnCountdownState extends State<TurnCountdown> {
  Timer? _tick;

  int? get _seconds {
    final deadline = widget.deadline;
    if (deadline == null || widget.color == null) return null;
    final ms = deadline.difference(DateTime.now()).inMilliseconds;
    if (ms <= 0) return null;
    final seconds = (ms / 1000).ceil();
    return seconds > TurnCountdown.visibleFrom ? null : seconds;
  }

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = _seconds;
    final color = widget.color;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 150),
      child: seconds == null || color == null
          ? const SizedBox(key: ValueKey(0))
          : Container(
              key: ValueKey(seconds),
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.playerColor(color),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$seconds',
                style: TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: context.onPlayerColor(color),
                ),
              ),
            ),
    );
  }
}

class _DiceRow extends StatelessWidget {
  const _DiceRow({
    required this.controller,
    required this.onLeave,
    this.online,
    this.vertical = false,
  });

  /// Sair, no lugar do dado, para quem ganhou e está assistindo.
  final VoidCallback onLeave;

  final GameController controller;
  final OnlineMatch? online;

  static const diceSize = 66.0;
  static const diceGap = 26.0;
  static const buttonHeight = 48.0;

  /// Dado em cima do botão (paisagem), em vez de lado a lado.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final canRoll = controller.canRoll;
    final finished = controller.state.isFinished;
    final watching =
        online != null &&
        controller.playingForSecond &&
        controller.winner!.isLocalHuman;
    final turn = controller.state.currentPlayer;
    final palette = context.palette;
    // Entre o toque e a próxima ação possível (dado rolando, peça andando,
    // vez da máquina) o botão mostra um círculo girando, para ficar claro
    // que o jogo está trabalhando.
    final busy = !finished && !canRoll && controller.selectableMoves.isEmpty;
    final String label;
    final s = context.s;
    if (controller.state.isFinished) {
      label = s.gameOver;
    } else if (controller.selectableMoves.isNotEmpty) {
      label = s.choosePiece;
    } else if (canRoll) {
      label = s.rollDice;
    } else {
      label = s.wait;
    }
    final dice = DiceView(
      value: controller.lastRoll,
      color: controller.diceColor,
      waiting: controller.awaitingYourRoll,
      rollId: controller.rollCount,
      size: vertical ? diceSize : 72,
      onTap: canRoll ? controller.roll : null,
    );
    final waiting = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: palette.disabledText,
            semanticsLabel: context.s.loading,
          ),
        ),
        const SizedBox(width: 12),
        if (vertical)
          Text(label, maxLines: 1)
        else
          Flexible(
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
    );
    final button = SizedBox(
      height: vertical ? buttonHeight : 56,
      child: FilledButton(
        onPressed: canRoll ? controller.roll : null,
        // O botão leva a cor de quem joga; esperando (vez da máquina ou
        // escolha de peça) fica com o tom claro da mesma cor.
        style: FilledButton.styleFrom(
          padding: vertical ? const EdgeInsets.symmetric(horizontal: 10) : null,
          backgroundColor: context.playerColor(turn),
          foregroundColor: context.onPlayerColor(turn),
          disabledBackgroundColor: finished
              ? palette.disabledButton
              : palette.tintOf(turn),
          disabledForegroundColor: palette.disabledText,
          textStyle: const TextStyle(
            fontFamily: AppFonts.title,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
        child: busy
            ? vertical
                  ? FittedBox(fit: BoxFit.scaleDown, child: waiting)
                  : waiting
            : vertical
            // Coluna estreita: o texto encolhe em vez de quebrar a linha.
            ? FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1))
            : Text(label),
      ),
    );
    final action = !finished && (online?.canTakeBack ?? false)
        ? _TakeBackButton(match: online!, height: vertical ? buttonHeight : 56)
        : watching
        ? SizedBox(
            height: vertical ? buttonHeight : 56,
            child: OutlinedButton(
              onPressed: onLeave,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.ink,
                backgroundColor: palette.surface,
              ),
              child: Text(s.online.leave),
            ),
          )
        : button;
    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          dice,
          const SizedBox(height: diceGap),
          action,
        ],
      );
    }
    return Row(
      children: [
        dice,
        const SizedBox(width: 16),
        Expanded(child: action),
      ],
    );
  }
}

/// No lugar do botão do dado enquanto a máquina joga por quem está aqui:
/// um toque, em qualquer vez, devolve o controle.
class _TakeBackButton extends StatelessWidget {
  const _TakeBackButton({required this.match, required this.height});

  final OnlineMatch match;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: FilledButton(
      onPressed: match.client.takeBack,
      style: FilledButton.styleFrom(
        backgroundColor: context.playerColor(match.me),
        foregroundColor: context.onPlayerColor(match.me),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: const TextStyle(
          fontFamily: AppFonts.title,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(context.s.online.takeBack),
      ),
    ),
  );
}

/// Paisagem: tabuleiro isométrico no centro, cada jogador no canto mais
/// perto da sua base, o aviso da vez à esquerda e o dado com o botão à direita.
class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({
    required this.controller,
    required this.onResign,
    this.onBack,
    this.quarterTurns = 0,
    this.online,
    this.characters = const {},
  });

  final Map<PlayerColor, PieceCharacter> characters;
  final GameController controller;
  final VoidCallback onResign;
  final VoidCallback? onBack;
  final int quarterTurns;
  final OnlineMatch? online;

  /// Largura do aviso e do botão do dado.
  static const _textWidth = 136.0;
  static const _buttonWidth = 120.0;

  /// Espaço que as pontas do tabuleiro deixam de cada lado: só o do dado. O
  /// resto da lateral fica acima ou abaixo delas, onde o losango estreita.
  /// A base não chega até a ponta, daí a folga negativa.
  static const _tip = _DiceRow.diceSize - 6;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final palette = context.palette;
    const alignments = [
      Alignment.topLeft,
      Alignment.topRight,
      Alignment.bottomRight,
      Alignment.bottomLeft,
    ];
    final buttons = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundButton(
          child: IconButton(
            tooltip: context.s.backToMenu,
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.chevron_left),
          ),
        ),
        const SizedBox(width: 8),
        _RoundButton(
          child: IconButton(
            tooltip: context.s.resignTooltip,
            onPressed: onResign,
            icon: const Icon(Icons.flag_outlined),
          ),
        ),
        const SizedBox(width: 8),
        const _RoundButton(child: SettingsButton()),
      ],
    );
    Widget? topLeft;
    Widget? corner(PlayerColor color) {
      final alignment = alignments[BoardGeometry.cornerOf(color, quarterTurns)];
      final player = controller.players
          .where((p) => p.color == color)
          .firstOrNull;
      if (player == null) return null;
      final chip = _CornerChip(
        player: player,
        botPlaying: _botPlaying(this.online, player),
        active: !state.isFinished && state.currentPlayer == color,
        leading: controller.leader == color,
        finished: state.pieces[color]!
            .where((p) => p == finishedProgress)
            .length,
        right: alignment.x > 0,
      );
      if (alignment == Alignment.topLeft) {
        topLeft = chip;
        return null;
      }
      return Align(alignment: alignment, child: chip);
    }

    final corners = [for (final c in PlayerColor.values) corner(c)].nonNulls
        .toList();

    final text = onlineStatus(context.s, controller, this.online);
    final online = this.online;
    // No tablet o tabuleiro é mais grosso e chegaria até o botão do dado.
    final tip = MediaQuery.sizeOf(context).height > 600 ? _tip + 50 : _tip;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // A altura toda: as pontas de cima e de baixo do losango são
          // vazias e podem passar um pouco da borda.
          Positioned.fill(
            left: tip,
            top: -18,
            right: tip,
            bottom: -16,
            child: BoardView(
              state: state,
              selectableMoves: controller.selectableMoves,
              onPick: controller.pick,
              isometric: true,
              quarterTurns: quarterTurns,
              characters: characters,
            ),
          ),
          ...corners,
          // Os botões ficam embaixo do jogador de cima à esquerda, antes da
          // base de trás.
          Align(
            alignment: Alignment.topLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                ?topLeft,
                _NoRoll(child: buttons),
              ],
            ),
          ),
          if (online != null)
            Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                height: 30,
                child: TurnCountdown(
                  deadline: online.client.turnDeadline,
                  color: state.isFinished ? null : state.currentPlayer,
                ),
              ),
            ),
          // O aviso fica logo acima do jogador de baixo à esquerda.
          Positioned(
            left: 0,
            bottom: 60,
            width: _textWidth,
            child: Semantics(
              liveRegion: true,
              child: AnimatedOpacity(
                opacity: text.isEmpty ? 0 : 1,
                duration: const Duration(milliseconds: 150),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      text.isEmpty ? ' ' : text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // O dado fica na altura da ponta do tabuleiro, e o botão embaixo.
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(
                top: _DiceRow.diceGap + _DiceRow.buttonHeight,
              ),
              child: SizedBox(
                width: _buttonWidth,
                child: _DiceRow(
                  controller: controller,
                  onLeave: onResign,
                  online: online,
                  vertical: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fundo redondo e claro para os botões pequenos do topo, em paisagem.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.85),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: palette.shadow, blurRadius: 6)],
      ),
      child: child,
    );
  }
}

/// Jogador no canto da tela, ao lado da sua base: ícone num círculo com a
/// cor dele (brilhando na vez), nome e situação.
class _CornerChip extends StatelessWidget {
  const _CornerChip({
    required this.player,
    required this.active,
    required this.finished,
    required this.right,
    required this.leading,
    this.botPlaying = false,
  });

  /// Em 1º lugar agora: usa a coroa.
  final bool leading;

  final Player player;
  final bool botPlaying;
  final bool active;
  final int finished;

  /// No canto direito: o círculo fica à direita do texto.
  final bool right;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = context.playerColor(player.color);
    final human = _looksHuman(player, botPlaying);
    final s = context.s;
    final info = botPlaying
        ? s.online.botPlaying
        : active
        ? (player.isLocalHuman ? s.yourTurn : s.playing)
        : s.inCenter(finished);
    final mascot = player.avatar;
    final avatar = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: palette.surface,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 3),
        boxShadow: [
          if (active)
            BoxShadow(
              color: color.withValues(alpha: 0.6),
              blurRadius: 14,
              spreadRadius: 2,
            ),
        ],
      ),
      child: mascot != null && !botPlaying
          ? Padding(
              padding: const EdgeInsets.all(2),
              child: ProfileAvatar(color: mascot, size: 32),
            )
          : Icon(
              seatIcon(human ? SeatType.human : SeatType.bot),
              size: 20,
              color: palette.ink,
              semanticLabel: human ? s.human : s.bot,
            ),
    );
    final crowned = Crowned(show: leading, child: avatar);
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          playerLabel(context, player),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        Text(
          info,
          style: TextStyle(
            fontSize: 12,
            color: active ? color : palette.mutedInk,
            fontWeight: active ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    );
    return Container(
      padding: EdgeInsets.fromLTRB(right ? 14 : 5, 5, right ? 5 : 14, 5),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: palette.shadow, blurRadius: 8)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: right
            ? [texts, const SizedBox(width: 10), crowned]
            : [crowned, const SizedBox(width: 10), texts],
      ),
    );
  }
}

/// Antes da partida: cada um rola o dado e quem tirar mais começa. Empate no
/// maior valor faz só os empatados rolarem de novo.
class _StartRollOverlay extends StatefulWidget {
  const _StartRollOverlay({
    super.key,
    required this.roll,
    required this.players,
    required this.onDone,
  });

  final StartRoll roll;
  final List<Player> players;
  final VoidCallback onDone;

  @override
  State<_StartRollOverlay> createState() => _StartRollOverlayState();
}

class _StartRollOverlayState extends State<_StartRollOverlay>
    with SingleTickerProviderStateMixin {
  static const _round = 1100; // ms por rodada
  static const _end = 2000; // ms mostrando quem começa
  static const _delay = 120; // ms antes de cada rodada rolar

  late final int _totalMs = widget.roll.rounds.length * _round + _end;

  late final AnimationController _clock =
      AnimationController(
          vsync: this,
          duration: Duration(milliseconds: _totalMs),
          // Mesmo com "remover animações" a disputa precisa durar o
          // suficiente para ler quem começa.
          animationBehavior: AnimationBehavior.preserve,
        )
        ..addListener(() => setState(() {}))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) widget.onDone();
        });

  @override
  void initState() {
    super.initState();
    _clock.forward();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Player _player(PlayerColor c) =>
      widget.players.firstWhere((p) => p.color == c);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rounds = widget.roll.rounds;
    final ms = _clock.value * _totalMs;
    final current = (ms ~/ _round).clamp(0, rounds.length - 1);
    final finished = ms >= rounds.length * _round;
    final winner = widget.roll.winner;

    // Última rodada já rolada por cada jogador (null antes da primeira).
    int? shownRound(PlayerColor color) {
      int? shown;
      for (var r = 0; r < rounds.length; r++) {
        if (ms < r * _round + _delay) break;
        if (rounds[r].containsKey(color)) shown = r;
      }
      return shown;
    }

    final settled = ms - current * _round > _delay + 650;
    final tied = widget.roll.tiedIn(current);
    final s = context.s;
    final String message;
    if (finished) {
      final player = _player(winner);
      message = s.starts(s.playerName(player), isYou: player.isLocalHuman);
    } else if (settled && tied.isNotEmpty) {
      message = s.tie([for (final c in tied) s.playerName(_player(c))]);
    } else {
      message = s.everyoneRolls;
    }

    Widget die(Player player) {
      final r = shownRound(player.color);
      final out =
          r != null &&
          (finished
              ? player.color != winner
              : !rounds[current].containsKey(player.color));
      final win = finished && player.color == winner;
      return AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: out ? 0.35 : 1,
        child: Column(
          children: [
            AnimatedScale(
              duration: const Duration(milliseconds: 250),
              scale: win ? 1.15 : 1,
              child: DiceView(
                value: r == null ? null : rounds[r][player.color],
                color: player.color,
                rollId: r == null ? 0 : r + 1,
                size: 54,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                playerLabel(context, player),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: win ? FontWeight.w700 : FontWeight.w500,
                  color: win ? context.playerColor(player.color) : null,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Positioned.fill(
      child: ColoredBox(
        color: palette.overlay,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.whoStarts,
                          style: const TextStyle(
                            fontFamily: AppFonts.title,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (final p in widget.players)
                              Expanded(child: die(p)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: finished ? 18 : 14,
                              fontWeight: finished
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: finished
                                  ? context.playerColor(winner)
                                  : palette.mutedInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Barra na borda de baixo: quanto falta para a partida
                  // começar. Ganha a cor de quem começa quando o resultado
                  // sai.
                  TweenAnimationBuilder<Color?>(
                    tween: ColorTween(
                      end: finished
                          ? context.playerColor(winner)
                          : palette.mutedInk,
                    ),
                    duration: const Duration(milliseconds: 250),
                    builder: (context, color, _) => LinearProgressIndicator(
                      value: _clock.value,
                      minHeight: 6,
                      color: color,
                      backgroundColor: palette.gridLine.withValues(alpha: 0.5),
                      semanticsLabel: s.timeUntilStart,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
