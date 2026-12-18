import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../game/game_controller.dart';
import '../players.dart';
import '../game/game_setup.dart';
import '../game/saved_game.dart';
import '../game/start_roll.dart';
import 'app_scope.dart';
import 'board_geometry.dart';
import 'board_view.dart';
import 'colors.dart';
import 'dice_view.dart';
import 'local_setup_sheet.dart' show seatIcon;
import 'settings_sheet.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';

/// Monta o controlador de uma partida local a partir da configuração.
GameController createLocalGame(
  LocalGameSetup setup, {
  Dice? dice,
  Duration botThinkTime = const Duration(milliseconds: 600),
  Duration Function(Move move)? moveAnimation,
  Duration rollAnimation = Duration.zero,
  PlayerColor? starter,
}) {
  final colors = setup.activeColors;
  return GameController(
    dice: dice,
    moveAnimation: moveAnimation,
    rollAnimation: rollAnimation,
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
}) {
  return GameController(
    dice: dice,
    moveAnimation: moveAnimation,
    rollAnimation: rollAnimation,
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
  });

  final LocalGameSetup setup;

  /// Partida salva para continuar. Reiniciar começa uma nova com o mesmo
  /// setup.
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
  late final LocalGameSetup _setup = widget.resume?.setup ?? widget.setup;
  GameState? _savedState;

  /// Giro do tabuleiro: a base da pessoa fica embaixo à direita.
  late final int _turns = BoardGeometry.quarterTurnsFor(_setup.you);

  /// Disputa de quem começa, mostrada antes de uma partida nova.
  StartRoll? _startRoll;

  GameController _create({bool resume = false}) {
    _startRoll = null;
    if (widget.createController != null) return widget.createController!();
    final saved = widget.resume;
    if (resume && saved != null) {
      return resumeLocalGame(
        saved,
        moveAnimation: PieceMotion.of,
        rollAnimation: DiceView.rollDuration,
      );
    }
    final roll = _startRoll = StartRoll.roll(_setup.activeColors);
    return createLocalGame(
      _setup,
      moveAnimation: PieceMotion.of,
      rollAnimation: DiceView.rollDuration,
      starter: roll.winner,
    );
  }

  void _attach(GameController controller) {
    _controller = controller..addListener(_autosave);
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
  }

  void _restart() {
    setState(() {
      _controller
        ..removeListener(_autosave)
        ..dispose();
      _attach(_create());
    });
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_autosave)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            // O estilo pode mudar pelas configurações no meio da partida.
            listenable: Listenable.merge([
              _controller,
              if (AppScope.maybeOf(context) case final scope?) scope.settings,
            ]),
            builder: (context, _) => Stack(
              children: [
                if (MediaQuery.orientationOf(context) == Orientation.landscape)
                  _LandscapeLayout(
                    controller: _controller,
                    onRestart: _restart,
                    quarterTurns: _turns,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                    child: Column(
                      children: [
                        _TopBar(title: 'Jogo local', onRestart: _restart),
                        const SizedBox(height: 8),
                        _PlayersRow(
                          controller: _controller,
                          quarterTurns: _turns,
                        ),
                        const SizedBox(height: 10),
                        _StatusLine(controller: _controller),
                        const SizedBox(height: 10),
                        Expanded(
                          child: Center(
                            child: BoardView(
                              state: _controller.state,
                              selectableMoves: _controller.selectableMoves,
                              onPick: _controller.pick,
                              quarterTurns: _turns,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _History(controller: _controller),
                        const SizedBox(height: 12),
                        _DiceRow(controller: _controller),
                      ],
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
                if (_controller.winner != null)
                  _WinOverlay(
                    winner: _controller.winner!,
                    onPlayAgain: _restart,
                    onMenu: () => Navigator.of(context).maybePop(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onRestart});

  final String title;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    // Título centralizado na tela, independente de quantos botões há de
    // cada lado.
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Voltar ao menu',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.chevron_left),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Reiniciar partida',
              onPressed: onRestart,
              icon: const Icon(Icons.refresh),
            ),
            const SettingsButton(),
          ],
        ),
      ],
    );
  }
}

class _PlayersRow extends StatelessWidget {
  const _PlayersRow({required this.controller, this.quarterTurns = 0});

  final GameController controller;

  /// Giro do tabuleiro: cada cartão fica do mesmo lado da sua base.
  final int quarterTurns;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final chips = [
      for (final player in controller.players)
        _PlayerChip(
          player: player,
          active: !state.isFinished && state.currentPlayer == player.color,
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
  });

  final Player player;
  final bool active;
  final int finished;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final info = active
        ? (player.name == 'Você' ? 'Sua vez' : 'Jogando')
        : '$finished no centro';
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
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: context.playerColor(player.color),
              shape: BoxShape.circle,
              border: Border.all(color: palette.pieceBorder, width: 3),
              boxShadow: [BoxShadow(color: palette.shadow, spreadRadius: 1)],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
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
            seatIcon(player.isLocalHuman ? SeatType.human : SeatType.bot),
            size: 18,
            color: palette.mutedInk,
            semanticLabel: player.isLocalHuman ? 'Pessoa' : 'Máquina',
          ),
        ],
      ),
    );
  }
}

/// Com uma só pessoa no aparelho os textos falam com "você"; com várias,
/// usam o nome da cor de quem está jogando.
bool _singleHuman(GameController c) =>
    c.players.where((p) => p.isLocalHuman).length == 1;

/// O que dizer agora: de quem é a vez e o que fazer.
String statusText(GameController controller) {
  final state = controller.state;

  if (state.isFinished) return 'Fim de jogo';
  final player = controller.currentPlayer;
  if (!player.isLocalHuman) return 'Vez do ${player.name}…';
  final single = _singleHuman(controller);
  if (controller.selectableMoves.isNotEmpty) {
    final who = single ? 'Você' : player.name;
    return '$who tirou ${controller.lastRoll}! Toque em uma peça destacada.';
  }
  if (controller.canRoll) {
    return single
        ? 'Sua vez: role o dado.'
        : 'Vez do ${player.name}: role o dado.';
  }
  return '';
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final GameController controller;

  String get _text => statusText(controller);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: SizedBox(
        height: 22,
        child: Text(
          _text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }
}

class _History extends StatelessWidget {
  const _History({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    // Em telas baixas mostra só a última jogada, para sobrar espaço ao
    // tabuleiro.
    final lines = MediaQuery.sizeOf(context).height < 760 ? 1 : 3;
    final entries = controller.history.take(lines).toList();
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ÚLTIMAS JOGADAS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.mutedInk,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          for (var i = 0; i < lines; i++)
            SizedBox(
              height: 20,
              child: i < entries.length
                  ? Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: context.playerColor(entries[i].color),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entries[i].text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

class _DiceRow extends StatelessWidget {
  const _DiceRow({required this.controller, this.vertical = false});

  final GameController controller;

  /// Dado em cima do botão (paisagem), em vez de lado a lado.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final canRoll = controller.canRoll;
    final finished = controller.state.isFinished;
    final turn = controller.state.currentPlayer;
    final palette = context.palette;
    // Entre o toque e a próxima ação possível (dado rolando, peça andando,
    // vez da máquina) o botão mostra um círculo girando, para ficar claro
    // que o jogo está trabalhando.
    final busy = !finished && !canRoll && controller.selectableMoves.isEmpty;
    final String label;
    if (controller.state.isFinished) {
      label = 'Fim de jogo';
    } else if (controller.selectableMoves.isNotEmpty) {
      label = 'Escolha uma peça';
    } else if (canRoll) {
      label = 'Rolar dado';
    } else {
      label = 'Aguarde';
    }
    final dice = DiceView(
      value: controller.lastRoll,
      color: controller.lastRollBy,
      rollId: controller.rollCount,
      size: vertical ? 66 : 72,
      onTap: canRoll ? controller.roll : null,
    );
    final button = SizedBox(
      height: vertical ? 48 : 56,
      child: FilledButton(
        onPressed: canRoll ? controller.roll : null,
        // O botão leva a cor de quem joga; esperando (vez da máquina ou
        // escolha de peça) fica com o tom claro da mesma cor.
        style: FilledButton.styleFrom(
          backgroundColor: context.playerColor(turn),
          foregroundColor: context.onPlayerColor(turn),
          disabledBackgroundColor: finished
              ? palette.disabledButton
              : palette.tintOf(turn),
          disabledForegroundColor: palette.disabledText,
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        child: busy
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: palette.disabledText,
                      semanticsLabel: 'Carregando',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            : Text(label),
      ),
    );
    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [dice, const SizedBox(height: 14), button],
      );
    }
    return Row(
      children: [
        dice,
        const SizedBox(width: 16),
        Expanded(child: button),
      ],
    );
  }
}

class _WinOverlay extends StatelessWidget {
  const _WinOverlay({
    required this.winner,
    required this.onPlayAgain,
    required this.onMenu,
  });

  final Player winner;
  final VoidCallback onPlayAgain;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final youWon = winner.isLocalHuman && winner.name == 'Você';
    final palette = context.palette;
    return Positioned.fill(
      child: ColoredBox(
        color: palette.overlay,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    youWon ? 'Você venceu!' : '${winner.name} venceu!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    youWon
                        ? 'Suas 4 peças chegaram ao centro.'
                        : winner.isLocalHuman
                        ? 'Parabéns! As 4 peças chegaram ao centro.'
                        : 'Não foi dessa vez. Que tal a revanche?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: palette.mutedInk),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: onPlayAgain,
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.accent,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Jogar de novo'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: onMenu,
                      child: const Text('Voltar ao menu'),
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

/// Paisagem: tabuleiro inclinado no centro, cada jogador no canto da sua
/// base, o aviso da vez à esquerda e o dado com o botão à direita.
class _LandscapeLayout extends StatelessWidget {
  const _LandscapeLayout({
    required this.controller,
    required this.onRestart,
    this.quarterTurns = 0,
  });

  final GameController controller;
  final VoidCallback onRestart;
  final int quarterTurns;

  /// Inclinação do tabuleiro (38°).
  static const tilt = 38 * math.pi / 180;

  static const _side = 172.0;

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
    Widget? corner(PlayerColor color) {
      final alignment = alignments[BoardGeometry.cornerOf(color, quarterTurns)];
      final player = controller.players
          .where((p) => p.color == color)
          .firstOrNull;
      if (player == null) return null;
      return Align(
        alignment: alignment,
        child: _CornerChip(
          player: player,
          active: !state.isFinished && state.currentPlayer == color,
          finished: state.pieces[color]!
              .where((p) => p == finishedProgress)
              .length,
          right: alignment.x > 0,
        ),
      );
    }

    final corners = [for (final c in PlayerColor.values) corner(c)].nonNulls;

    final text = statusText(controller);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Stack(
        children: [
          Positioned.fill(
            left: _side,
            right: _side,
            top: 44,
            child: BoardView(
              state: state,
              selectableMoves: controller.selectableMoves,
              onPick: controller.pick,
              tilt: tilt,
              quarterTurns: quarterTurns,
            ),
          ),
          ...corners,
          Align(
            alignment: Alignment.topCenter,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RoundButton(
                  child: IconButton(
                    tooltip: 'Voltar ao menu',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.chevron_left),
                  ),
                ),
                const SizedBox(width: 8),
                _RoundButton(
                  child: IconButton(
                    tooltip: 'Reiniciar partida',
                    onPressed: onRestart,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
                const SizedBox(width: 8),
                const _RoundButton(child: SettingsButton()),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: _side - 16,
              child: Semantics(
                liveRegion: true,
                child: AnimatedOpacity(
                  opacity: text.isEmpty ? 0 : 1,
                  duration: const Duration(milliseconds: 150),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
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
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: _side - 16,
              child: _DiceRow(controller: controller, vertical: true),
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
  });

  final Player player;
  final bool active;
  final int finished;

  /// No canto direito: o círculo fica à direita do texto.
  final bool right;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = context.playerColor(player.color);
    final human = player.isLocalHuman;
    final info = active
        ? (player.name == 'Você' ? 'Sua vez' : 'Jogando')
        : '$finished no centro';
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
      child: Icon(
        seatIcon(human ? SeatType.human : SeatType.bot),
        size: 20,
        color: palette.ink,
        semanticLabel: human ? 'Pessoa' : 'Máquina',
      ),
    );
    final texts = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          player.name,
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
            ? [texts, const SizedBox(width: 10), avatar]
            : [avatar, const SizedBox(width: 10), texts],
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

  String _name(PlayerColor c) =>
      widget.players.firstWhere((p) => p.color == c).name;

  String _names(List<PlayerColor> colors) {
    final names = [for (final c in colors) _name(c)];
    return names.length == 1
        ? names.single
        : '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';
  }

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
    final String message;
    if (finished) {
      final name = _name(winner);
      message = name == 'Você' ? 'Você começa!' : '$name começa!';
    } else if (settled && tied.isNotEmpty) {
      message = 'Empate! ${_names(tied)} rolam de novo.';
    } else {
      message = 'Todos rolam o dado: quem tirar mais começa.';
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
            Text(
              player.name,
              style: TextStyle(
                fontSize: 13,
                fontWeight: win ? FontWeight.w700 : FontWeight.w500,
                color: win ? context.playerColor(player.color) : null,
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
                        const Text(
                          'Quem começa?',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [for (final p in widget.players) die(p)],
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
                      semanticsLabel: 'Tempo até a partida começar',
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
