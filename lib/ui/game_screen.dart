import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../game/game_controller.dart';
import '../players.dart';
import 'board_view.dart';
import 'colors.dart';
import 'dice_view.dart';

/// Monta uma partida: você (vermelho) contra a máquina (amarelo).
GameController createVsBotGame({Dice? dice, Duration? botThinkTime}) {
  return GameController(
    dice: dice,
    players: [
      HumanPlayer(name: 'Você', color: PlayerColor.red),
      BotPlayer(
        name: 'Máquina',
        color: PlayerColor.yellow,
        thinkTime: botThinkTime ?? const Duration(milliseconds: 700),
      ),
    ],
  );
}

/// Tela da partida. Só observa o [GameController]; não conhece as regras.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, this.createController = createVsBotGame});

  final GameController Function() createController;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.createController()..start();
  }

  void _restart() {
    setState(() {
      _controller.dispose();
      _controller = widget.createController()..start();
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
                    _TopBar(onRestart: _restart),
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
  const _TopBar({required this.onRestart});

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
        const Expanded(
          child: Text(
            'Contra a máquina',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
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
    return Row(
      children: [
        for (final player in controller.players) ...[
          if (player != controller.players.first) const SizedBox(width: 10),
          Expanded(
            child: _PlayerChip(
              player: player,
              active: !state.isFinished && state.currentPlayer == player.color,
              finished: state.pieces[player.color]!
                  .where((p) => p == finishedProgress)
                  .length,
            ),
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
        ? (player.isLocalHuman ? 'Sua vez' : 'Jogando')
        : '$finished no centro';
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? accentColor : Colors.transparent,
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
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  info,
                  style: const TextStyle(fontSize: 12, color: mutedInkColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final GameController controller;

  String get _text {
    final state = controller.state;
    if (state.isFinished) return 'Fim de jogo';
    final player = controller.currentPlayer;
    if (!player.isLocalHuman) return 'Vez da ${player.name.toLowerCase()}…';
    if (controller.selectableMoves.isNotEmpty) {
      return 'Você tirou ${controller.lastRoll}! Toque em uma peça destacada.';
    }
    if (controller.canRoll) return 'Sua vez: role o dado.';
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
    final entries = controller.history.take(3).toList();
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
          for (var i = 0; i < 3; i++)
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
        DiceView(value: controller.lastRoll),
        const SizedBox(width: 16),
        Expanded(
          child: SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: canRoll ? controller.roll : null,
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                disabledBackgroundColor: const Color(0xFFDADDE4),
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
    final youWon = winner.isLocalHuman;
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
                    youWon ? 'Você venceu!' : 'A máquina venceu',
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
