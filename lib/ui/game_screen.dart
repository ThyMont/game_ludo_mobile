import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../game/game_controller.dart';
import '../players.dart';
import '../game/game_setup.dart';
import 'board_view.dart';
import 'colors.dart';
import 'dice_view.dart';
import 'local_setup_sheet.dart' show seatIcon;

/// Monta o controlador de uma partida local a partir da configuração.
GameController createLocalGame(
  LocalGameSetup setup, {
  Dice? dice,
  Duration botThinkTime = const Duration(milliseconds: 600),
}) {
  return GameController(
    dice: dice,
    players: setup.buildPlayers(botThinkTime: botThinkTime),
  );
}

/// Tela da partida. Só observa o [GameController]; não conhece as regras.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    this.setup = LocalGameSetup.standard,
    this.createController,
  });

  final LocalGameSetup setup;

  /// Para testes: monta o controlador no lugar de [createLocalGame].
  final GameController Function()? createController;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameController _controller;

  GameController _create() =>
      widget.createController?.call() ?? createLocalGame(widget.setup);

  @override
  void initState() {
    super.initState();
    _controller = _create()..start();
  }

  void _restart() {
    setState(() {
      _controller.dispose();
      _controller = _create()..start();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: screenBackground,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                child: Column(
                  children: [
                    _TopBar(title: 'Jogo local', onRestart: _restart),
                    const SizedBox(height: 8),
                    _PlayersRow(controller: _controller),
                    const SizedBox(height: 10),
                    _StatusLine(controller: _controller),
                    const SizedBox(height: 10),
                    Expanded(
                      child: Center(
                        child: BoardView(
                          state: _controller.state,
                          selectableMoves: _controller.selectableMoves,
                          onPick: _controller.pick,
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
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onRestart});

  final String title;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Voltar ao menu',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
        ),
        IconButton(
          tooltip: 'Reiniciar partida',
          onPressed: onRestart,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }
}

class _PlayersRow extends StatelessWidget {
  const _PlayersRow({required this.controller});

  final GameController controller;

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
    // Até 4 jogadores: duas colunas, uma ou duas linhas.
    return Column(
      children: [
        for (var i = 0; i < chips.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: chips[i]),
              const SizedBox(width: 10),
              Expanded(
                child: i + 1 < chips.length ? chips[i + 1] : const SizedBox(),
              ),
            ],
          ),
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
    final info = active
        ? (player.name == 'Você' ? 'Sua vez' : 'Jogando')
        : '$finished no centro';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? player.color.color : Colors.transparent,
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: player.color.color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [
                BoxShadow(color: Color(0x4D000000), spreadRadius: 1),
              ],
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
                    style: const TextStyle(fontSize: 12, color: mutedInkColor),
                  ),
              ],
            ),
          ),
          Icon(
            seatIcon(player.isLocalHuman ? SeatType.human : SeatType.bot),
            size: 18,
            color: mutedInkColor,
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

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final GameController controller;

  String get _text {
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ÚLTIMAS JOGADAS',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: mutedInkColor,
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
                            color: entries[i].color.color,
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
  const _DiceRow({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final canRoll = controller.canRoll;
    final finished = controller.state.isFinished;
    final turn = controller.state.currentPlayer;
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
    return Row(
      children: [
        DiceView(value: controller.lastRoll, color: controller.lastRollBy),
        const SizedBox(width: 16),
        Expanded(
          child: SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: canRoll ? controller.roll : null,
              // O botão leva a cor de quem joga; esperando (vez da máquina ou
              // escolha de peça) fica com o tom claro da mesma cor.
              style: FilledButton.styleFrom(
                backgroundColor: turn.color,
                foregroundColor: turn.onColor,
                disabledBackgroundColor: finished
                    ? const Color(0xFFDADDE4)
                    : turn.tint,
                disabledForegroundColor: const Color(0xFF4A5063),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: Text(label),
            ),
          ),
        ),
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
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0x8C141828),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              decoration: BoxDecoration(
                color: Colors.white,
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
                    style: const TextStyle(fontSize: 15, color: mutedInkColor),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: onPlayAgain,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor,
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
