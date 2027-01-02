import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../engine.dart';
import '../online/online_strings.dart';
import '../players.dart';
import 'app_scope.dart';
import 'colors.dart';
import 'crown.dart';
import 'fit_page.dart';
import '../app_invite/app_invite.dart';
import '../progress/progress.dart';
import 'profile_widgets.dart' show playerLabel;
import 'progress_widgets.dart';
import 'style/board_style.dart';
import 'style/dogs_style.dart';
import 'style/elements_style.dart';
import 'style/style_colors.dart';
import 'fonts.dart';

/// Fim de partida: vitória ou derrota, no visual do estilo escolhido, com
/// um efeito que lembra o estilo (confete, lascas de madeira, fogos de
/// neon, chuva de doces) e a classificação de todos.
class EndOverlay extends StatefulWidget {
  const EndOverlay({
    super.key,
    required this.winner,
    required this.players,
    required this.state,
    required this.onPlayAgain,
    required this.onMenu,
    this.outcome,
    this.rematch = false,
    this.waitingRematch = const [],
  });

  /// Jogar de novo é com os mesmos amigos (sala online).
  final bool rematch;

  /// Quem já está esperando a revanche.
  final List<String> waitingRematch;

  /// Pontos ganhos e nível (null quando a partida não conta pontos).
  final MatchOutcome? outcome;

  final Player winner;
  final List<Player> players;
  final GameState state;
  final VoidCallback onPlayAgain;
  final VoidCallback onMenu;

  @override
  State<EndOverlay> createState() => _EndOverlayState();
}

class _EndOverlayState extends State<EndOverlay>
    with SingleTickerProviderStateMixin {
  /// Relógio do efeito: 12 s que se repetem (as partículas dão a volta).
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _invite = AppScope.maybeOf(context)?.appInvite?.card;
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (calm) {
      _clock
        ..stop()
        ..value = 0.25; // um quadro parado, com o efeito já espalhado
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  /// Convite para baixar o app (null: não mostra).
  AppInviteKind? _invite;

  void _acceptInvite() {
    AppScope.peek(context)?.appInvite?.accept();
    // Os passos abrem por cima do jogo; o cartão segue aqui.
    if (_invite == AppInviteKind.store) setState(() => _invite = null);
  }

  void _dismissInvite() {
    AppScope.peek(context)?.appInvite?.dismiss();
    setState(() => _invite = null);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final style = context.boardStyle;
    final you = widget.players.where((p) => p.isLocalHuman).firstOrNull;
    final won = you == null || you.color == widget.winner.color;
    final look = _EndLook.of(style.id, palette, context);
    final winnerColor = context.playerColor(widget.winner.color);
    final buttonColor = context.playerColor(you?.color ?? widget.winner.color);

    final wide = isLandscape(context);
    final result = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          won ? Icons.emoji_events : Icons.flag,
          size: 56,
          color: won ? winnerColor : look.muted,
        ),
        const SizedBox(height: 6),
        Text(
          won
              ? context.s.youWon
              : context.s.playerWon(context.s.playerName(widget.winner)),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppFonts.title,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: won ? winnerColor : look.ink,
            shadows: look.titleGlow(winnerColor),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          won
              ? context.s.allPiecesHome
              : widget.state.runnerUp == you.color
              ? context.s.secondPlace
              : context.s.notThisTime,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: look.muted),
        ),
        if (widget.outcome case final outcome?) ...[
          const SizedBox(height: 16),
          MatchXpPanel(
            outcome: outcome,
            color: buttonColor,
            ink: look.ink,
            muted: look.muted,
            track: look.line.withValues(alpha: 0.35),
          ),
        ],
      ],
    );
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Standings(players: widget.players, state: widget.state, look: look),
        const SizedBox(height: 20),
        if (widget.waitingRematch.isNotEmpty) ...[
          Text(
            context.s.online.waitingRematch(widget.waitingRematch),
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, color: look.ink),
          ),
          const SizedBox(height: 10),
        ],
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed: widget.onPlayAgain,
            style: FilledButton.styleFrom(
              backgroundColor: buttonColor,
              foregroundColor: context.onPlayerColor(
                you?.color ?? widget.winner.color,
              ),
            ),
            child: Text(
              won && !widget.rematch ? context.s.playAgain : context.s.rematch,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 52,
          child: OutlinedButton(
            onPressed: widget.onMenu,
            style: OutlinedButton.styleFrom(
              foregroundColor: look.ink,
              side: BorderSide(color: look.line),
            ),
            child: Text(context.s.backToMenu),
          ),
        ),
        if (_invite case final kind?) ...[
          const SizedBox(height: 16),
          _InviteCard(
            kind: kind,
            color: buttonColor,
            look: look,
            onAccept: _acceptInvite,
            onDismiss: _dismissInvite,
          ),
        ],
      ],
    );

    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: look.overlay),
          IgnorePointer(
            // Numa camada própria: só o efeito é refeito a cada quadro.
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _clock,
                builder: (context, _) => CustomPaint(
                  painter: EndEffectPainter(
                    style: style.id,
                    won: won,
                    time: _clock.value * 12,
                    colors: [
                      for (final c in PlayerColor.values) style.pieceColor(c),
                    ],
                    winnerColor: winnerColor,
                  ),
                ),
              ),
            ),
          ),
          if (wide)
            FitPage(
              minWidth: 720,
              maxWidth: 780,
              padding: const EdgeInsets.all(12),
              child: Container(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 20),
                decoration: look.card(winnerColor),
                child: SideBySide([
                  result,
                  actions,
                ], align: CrossAxisAlignment.center),
              ),
            )
          else
            // Cabe inteiro, com os dois botões à vista.
            SafeArea(
              child: FitPage(
                maxWidth: 420,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 22),
                  decoration: look.card(winnerColor),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [result, const SizedBox(height: 18), actions],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Convite para o app ou para a tela de início, para quem acabou de jogar no
/// navegador do celular.
class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.kind,
    required this.color,
    required this.look,
    required this.onAccept,
    required this.onDismiss,
  });

  final AppInviteKind kind;
  final Color color;
  final _EndLook look;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final (text, yes, icon, yesIcon) = switch (kind) {
      AppInviteKind.closedTest => (
        s.testInvite,
        s.testInviteYes,
        Icons.card_giftcard_rounded,
        Icons.arrow_forward_rounded,
      ),
      AppInviteKind.store => (
        s.storeInvite,
        s.storeInviteYes,
        Icons.wifi_off_rounded,
        Icons.download_rounded,
      ),
      AppInviteKind.homeScreen => (
        s.homeScreenInvite,
        s.homeScreenInviteYes,
        Icons.add_to_home_screen_rounded,
        Icons.arrow_forward_rounded,
      ),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: color.withValues(alpha: 0.14),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: look.ink, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: look.ink,
                  ),
                ),
              ),
            ],
          ),
          // Lado a lado ou, com texto grande, um embaixo do outro.
          SizedBox(
            width: double.infinity,
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                TextButton(
                  onPressed: onDismiss,
                  style: TextButton.styleFrom(foregroundColor: look.muted),
                  child: Text(s.notNow),
                ),
                TextButton.icon(
                  onPressed: onAccept,
                  style: TextButton.styleFrom(foregroundColor: look.ink),
                  icon: Icon(yesIcon),
                  label: Text(
                    yes,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Classificação, com os números que desempatam. Empatados dividem a mesma
/// colocação, e o 1º leva a coroa.
class _Standings extends StatelessWidget {
  const _Standings({
    required this.players,
    required this.state,
    required this.look,
  });

  final List<Player> players;
  final GameState state;
  final _EndLook look;

  @override
  Widget build(BuildContext context) {
    int home(Player p) =>
        state.pieces[p.color]!.where((x) => x == finishedProgress).length;
    final ranked = [
      for (final c in standingsOf(state))
        players.firstWhere((p) => p.color == c),
    ];
    return Column(
      children: [
        for (var i = 0; i < ranked.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    context.s.place(placementOf(state, ranked[i].color)),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: look.muted,
                    ),
                  ),
                ),
                Crowned(
                  show: ranked[i].color == state.winner,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.playerColor(ranked[i].color),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              playerLabel(context, ranked[i]),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: i == 0
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: look.ink,
                              ),
                            ),
                          ),
                          Text(
                            context.s.homeCount(home(ranked[i])),
                            style: TextStyle(fontSize: 13, color: look.muted),
                          ),
                        ],
                      ),
                      Text(
                        context.s.tally(
                          state.captures[ranked[i].color]!,
                          state.losses[ranked[i].color]!,
                        ),
                        style: TextStyle(fontSize: 11.5, color: look.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Cores e moldura do cartão em cada estilo.
class _EndLook {
  const _EndLook({
    required this.ink,
    required this.muted,
    required this.line,
    required this.card,
    required this.overlay,
    this.titleGlow = _noGlow,
  });

  /// Véu sobre o jogo, atrás do cartão e do efeito.
  final Color overlay;

  final Color ink;
  final Color muted;
  final Color line;
  final BoxDecoration Function(Color winner) card;
  final List<Shadow>? Function(Color winner) titleGlow;

  static List<Shadow>? _noGlow(Color _) => null;

  static _EndLook of(
    BoardStyleId id,
    LudoPalette palette,
    BuildContext c,
  ) => switch (id) {
    BoardStyleId.wood => _EndLook(
      overlay: const Color(0xFF2A1A0E).withValues(alpha: 0.72),
      ink: const Color(0xFF3B2414),
      muted: const Color(0xFF7A5634),
      line: const Color(0xFF9C7448),
      card: (_) => BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6E6C6), Color(0xFFE9C997)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF9C7448), width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3C230F).withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
    ),
    BoardStyleId.neon => _EndLook(
      overlay: const Color(0xFF050414).withValues(alpha: 0.86),
      ink: const Color(0xFFF2F0FF),
      muted: const Color(0xFFA9A4E0),
      line: const Color(0xFF6C63D9),
      card: (winner) => BoxDecoration(
        color: const Color(0xFF0C0B20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: winner, width: 2),
        boxShadow: [
          BoxShadow(color: winner.withValues(alpha: 0.6), blurRadius: 26),
        ],
      ),
      titleGlow: (winner) => [Shadow(color: winner, blurRadius: 16)],
    ),
    BoardStyleId.candy => _EndLook(
      overlay:
          (palette.isDark ? const Color(0xFF2B1D24) : const Color(0xFFFFE3EC))
              .withValues(alpha: 0.82),
      ink: const Color(0xFF6B3F2A),
      muted: const Color(0xFFA07A68),
      line: const Color(0xFFF0BFCD),
      card: (_) => BoxDecoration(
        color: const Color(0xFFFFF4EA),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE77FA0).withValues(alpha: 0.45),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
    ),
    BoardStyleId.dogs => _EndLook(
      overlay:
          (palette.isDark ? const Color(0xFF221B18) : const Color(0xFFF5ECDD))
              .withValues(alpha: 0.84),
      ink: const Color(0xFF4B3526),
      muted: const Color(0xFF8C6E56),
      line: const Color(0xFFE6D6BC),
      card: (winner) => BoxDecoration(
        color: const Color(0xFFFFFCF6),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: winner, width: 4),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5A3A1E).withValues(alpha: 0.32),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
    ),
    BoardStyleId.elements => _EndLook(
      overlay:
          (palette.isDark ? const Color(0xFF1F1A1E) : const Color(0xFFF2E8D8))
              .withValues(alpha: 0.84),
      ink: const Color(0xFF4A3424),
      muted: const Color(0xFF8A6E54),
      line: const Color(0xFFD8C6A6),
      card: (winner) => BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFBF3), Color(0xFFF3E7D2)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: winner, width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5A3A1E).withValues(alpha: 0.35),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
    ),
    BoardStyleId.classic => _EndLook(
      overlay: palette.overlay,
      ink: palette.ink,
      muted: palette.mutedInk,
      line: palette.gridLine,
      card: (_) => BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
      ),
    ),
  };
}

/// O efeito de cada estilo. [time] em segundos, num ciclo de 12 s.
/// Vitória: festa. Derrota: algo calmo e mais apagado.
class EndEffectPainter extends CustomPainter {
  EndEffectPainter({
    required this.style,
    required this.won,
    required this.time,
    required this.colors,
    required this.winnerColor,
  });

  final BoardStyleId style;
  final bool won;
  final double time;
  final List<Color> colors;
  final Color winnerColor;

  static const _cycle = 12.0;

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case BoardStyleId.classic:
        _fall(canvas, size, count: won ? 130 : 30, draw: _confetti);
      case BoardStyleId.wood:
        _fall(canvas, size, count: won ? 80 : 50, draw: _woodChip, slow: !won);
        if (won) _sparkles(canvas, size);
      case BoardStyleId.neon:
        won ? _fireworks(canvas, size) : _scanlines(canvas, size);
      case BoardStyleId.candy:
        _fall(canvas, size, count: won ? 110 : 24, draw: _candy, slow: !won);
        if (!won) _drips(canvas, size);
      case BoardStyleId.dogs:
        _fall(canvas, size, count: won ? 80 : 26, draw: _dogBit, slow: !won);
      case BoardStyleId.elements:
        if (won) {
          _fall(canvas, size, count: 70, draw: _elementBit);
        } else {
          _rain(canvas, size);
        }
    }
  }

  /// Partículas caindo do topo, cada uma com sua velocidade, balanço e
  /// giro. Ao sair embaixo, voltam ao topo no ciclo seguinte.
  void _fall(
    Canvas canvas,
    Size size, {
    required int count,
    required void Function(Canvas, math.Random, double) draw,
    bool slow = false,
  }) {
    for (var i = 0; i < count; i++) {
      final rng = math.Random(i * 7919 + 17);
      final speed = (slow ? 0.25 : 0.6) + rng.nextDouble() * 0.5;
      final span = size.height + 80;
      // Trajeto: dá voltas inteiras no ciclo para não pular na emenda.
      final laps = math.max(1, (speed * _cycle * 60 / span).round());
      final y = ((rng.nextDouble() + laps * time / _cycle) % 1) * span - 40;
      final sway = math.sin(time * (1 + rng.nextDouble()) + i) * 14;
      final x = rng.nextDouble() * size.width + sway;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(time * (rng.nextDouble() * 4 - 2) + i);
      draw(canvas, rng, won ? 1 : 0.6);
      canvas.restore();
    }
  }

  void _confetti(Canvas canvas, math.Random rng, double alpha) {
    final color = won
        ? colors[rng.nextInt(colors.length)]
        : Color.lerp(colors[rng.nextInt(colors.length)], Colors.grey, 0.7)!;
    final w = 9 + rng.nextDouble() * 8;
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: w, height: w * 0.45),
      Paint()..color = color.withValues(alpha: alpha),
    );
  }

  void _woodChip(Canvas canvas, math.Random rng, double alpha) {
    const tones = [
      Color(0xFFD8AA6C),
      Color(0xFFB8854F),
      Color(0xFFEBCB98),
      Color(0xFF9C7448),
    ];
    final color = tones[rng.nextInt(tones.length)];
    final w = won ? 12 + rng.nextDouble() * 12 : 5 + rng.nextDouble() * 4;
    final chip = Path()
      ..moveTo(-w / 2, 0)
      ..quadraticBezierTo(0, -w * 0.32, w / 2, 0)
      ..quadraticBezierTo(0, w * 0.18, -w / 2, 0)
      ..close();
    canvas.drawPath(chip, Paint()..color = color.withValues(alpha: alpha));
  }

  /// Ossinhos e patinhas (Cães). Na derrota, só patinhas apagadas.
  void _dogBit(Canvas canvas, math.Random rng, double alpha) {
    final base = colors[rng.nextInt(colors.length)];
    final color = won ? base : Color.lerp(base, Colors.grey, 0.7)!;
    final paint = Paint()..color = color.withValues(alpha: alpha);
    if (won && rng.nextDouble() < 0.45) {
      paintBone(
        canvas,
        Offset.zero,
        18 + rng.nextDouble() * 10,
        0,
        Paint()..color = const Color(0xFFF3DDB8).withValues(alpha: alpha),
      );
    } else {
      paintPaw(canvas, Offset.zero, 7 + rng.nextDouble() * 5, paint);
    }
  }

  /// Os quatro símbolos dos elementos, cada um na sua cor.
  void _elementBit(Canvas canvas, math.Random rng, double alpha) {
    final e = LudoElement.values[rng.nextInt(LudoElement.values.length)];
    paintElementSymbol(
      canvas,
      e,
      Offset.zero,
      7 + rng.nextDouble() * 6,
      ElementsStyle.tones(e).$1.withValues(alpha: alpha),
    );
  }

  /// Chuva fina e calma, caindo reto (derrota nos Elementos).
  void _rain(Canvas canvas, Size size) {
    for (var i = 0; i < 70; i++) {
      final rng = math.Random(i * 6007 + 11);
      final span = size.height + 60;
      final speed = 0.9 + rng.nextDouble() * 0.6;
      final laps = math.max(1, (speed * _cycle * 60 / span).round());
      final y = ((rng.nextDouble() + laps * time / _cycle) % 1) * span - 30;
      final x = rng.nextDouble() * size.width;
      final len = 10 + rng.nextDouble() * 10;
      canvas.drawLine(
        Offset(x, y - len / 2),
        Offset(x - len * 0.12, y + len / 2),
        Paint()
          ..color = const Color(0xFF4FA8DC).withValues(alpha: 0.45)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _candy(Canvas canvas, math.Random rng, double alpha) {
    final color = colors[rng.nextInt(colors.length)];
    if (rng.nextDouble() < 0.35) {
      // Jujuba redonda com brilho.
      final r = 6 + rng.nextDouble() * 5;
      canvas.drawCircle(
        Offset.zero,
        r,
        Paint()..color = color.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        Offset(-r * 0.3, -r * 0.35),
        r * 0.3,
        Paint()..color = Colors.white.withValues(alpha: 0.7 * alpha),
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 14, height: 5),
          const Radius.circular(2.5),
        ),
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  /// Brilhos dourados piscando (verniz pegando luz).
  void _sparkles(Canvas canvas, Size size) {
    for (var i = 0; i < 26; i++) {
      final rng = math.Random(i * 104729 + 3);
      final p = Offset(
        rng.nextDouble() * size.width,
        rng.nextDouble() * size.height,
      );
      final phase = rng.nextDouble() * math.pi * 2;
      final glow = math.max(0.0, math.sin(time * 2.2 + phase));
      final r = 3 + 6 * glow;
      final paint = Paint()
        ..color = const Color(0xFFFFE6A3).withValues(alpha: 0.9 * glow)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p - Offset(r, 0), p + Offset(r, 0), paint);
      canvas.drawLine(p - Offset(0, r), p + Offset(0, r), paint);
    }
  }

  /// Fogos de neon: explosões que se abrem em raios de luz e somem.
  void _fireworks(Canvas canvas, Size size) {
    const every = 0.55;
    final now = time / every;
    for (var k = now.floor() - 3; k <= now.floor(); k++) {
      final age = (now - k) * every; // segundos desde a explosão
      if (age < 0 || age > 1.8) continue;
      final rng = math.Random(((k % 1000) + 1000) * 31);
      final center = Offset(
        size.width * (0.15 + rng.nextDouble() * 0.7),
        size.height * (0.12 + rng.nextDouble() * 0.45),
      );
      final color = colors[rng.nextInt(colors.length)];
      final fade = (1 - age / 1.8).clamp(0.0, 1.0);
      final reach = 40 + 90 * Curves.easeOutCubic.transform(math.min(1, age));
      const rays = 18;
      for (var j = 0; j < rays; j++) {
        final a = j * math.pi * 2 / rays + rng.nextDouble() * 0.2;
        final dir = Offset(math.cos(a), math.sin(a));
        final tip = center + dir * reach + Offset(0, age * age * 18);
        final tail = center + dir * reach * 0.55;
        // Halo em faixas, sem borrão: são até 72 raios por quadro.
        for (final (width, alpha) in const [(13.0, 0.06), (8.0, 0.13)]) {
          canvas.drawLine(
            tail,
            tip,
            Paint()
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..color = color.withValues(alpha: alpha * fade),
          );
        }
        canvas.drawLine(
          tail,
          tip,
          Paint()
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round
            ..color = Color.lerp(
              color,
              Colors.white,
              0.3,
            )!.withValues(alpha: fade),
        );
      }
    }
  }

  /// Derrota no neon: linhas de varredura descendo e um leve tremor de luz,
  /// como uma tela de fim de jogo.
  void _scanlines(Canvas canvas, Size size) {
    final flicker = 0.75 + 0.25 * math.sin(time * 23) * math.sin(time * 7);
    final paint = Paint()
      ..strokeWidth = 1
      ..color = winnerColor.withValues(alpha: 0.18 * flicker);
    final offset = (time * 24) % 6;
    for (var y = offset; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    // Uma faixa mais clara passando de cima para baixo.
    final band = (time / 4 % 1) * (size.height + 120) - 60;
    final rect = Rect.fromLTWH(0, band - 60, size.width, 120);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            winnerColor.withValues(alpha: 0),
            winnerColor.withValues(alpha: 0.12 * flicker),
            winnerColor.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
  }

  /// Derrota no doce: cobertura escorrendo devagar do topo.
  void _drips(Canvas canvas, Size size) {
    final grow = Curves.easeOut.transform(math.min(1, time / 6));
    final color = const Color(0xFFFF9EB8).withValues(alpha: 0.55);
    final path = Path()..moveTo(0, 0);
    const n = 9;
    final w = size.width / n;
    path.lineTo(0, 26);
    for (var i = 0; i < n; i++) {
      final rng = math.Random(i * 13 + 5);
      final depth = 26 + (30 + rng.nextDouble() * 90) * grow;
      final x0 = i * w;
      path
        ..quadraticBezierTo(x0 + w * 0.1, 26, x0 + w * 0.3, depth - 10)
        ..quadraticBezierTo(x0 + w * 0.5, depth + 14, x0 + w * 0.7, depth - 10)
        ..quadraticBezierTo(x0 + w * 0.9, 26, x0 + w, 26);
    }
    path
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(EndEffectPainter old) =>
      old.time != time || old.won != won || old.style != style;
}
