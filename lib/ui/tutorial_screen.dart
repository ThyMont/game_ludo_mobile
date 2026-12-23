import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/strings.dart';
import '../tutorial/lessons.dart';
import '../tutorial/tutorial_controller.dart';
import '../tutorial/tutorial_lesson.dart';
import '../tutorial/tutorial_strings.dart';
import 'app_scope.dart';
import 'board_geometry.dart';
import 'board_view.dart';
import 'brand/logo.dart';
import 'colors.dart';
import 'dice_view.dart';
import 'fonts.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';

/// Chave que marca que o convite do tutorial já apareceu neste aparelho.
const tutorialSeenKey = 'ludo.tutorialSeen';

/// Na primeira vez que a pessoa vai jogar, oferece o tutorial. Quem já tem
/// partidas no aparelho não é incomodado. Devolve quando ela decidiu.
Future<void> offerTutorial(BuildContext context) async {
  final scope = AppScope.of(context);
  final store = scope.store;
  if (store == null || store.read(tutorialSeenKey) == 'true') return;
  unawaited(Future.sync(() => store.write(tutorialSeenKey, 'true')));
  final played = (scope.progress?.progress.games ?? 0) > 0;
  if (played || scope.saves.load() != null) return;
  final learn = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _InviteSheet(),
  );
  if (learn != true || !context.mounted) return;
  await Navigator.of(context)
      .push(MaterialPageRoute<bool>(builder: (_) => const TutorialScreen()));
}

class _InviteSheet extends StatelessWidget {
  const _InviteSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: GameMascot(size: 104)),
                const SizedBox(height: 12),
                Text(
                  context.s.tutorial.inviteTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  context.s.tutorial.inviteBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: context.palette.mutedInk,
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: Text(context.s.tutorial.learn),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: Text(context.s.tutorial.alreadyKnow),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Como jogar": as regras em lista. Tocar numa abre a lição dela.
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final you = _yourColor(context);
    Future<void> open(int lesson, {bool single = false}) async {
      final navigator = Navigator.of(context);
      final completed = await navigator.push(
        MaterialPageRoute<bool>(
          builder: (_) => TutorialScreen(lesson: lesson, single: single),
        ),
      );
      // Terminou e quer jogar: volta para onde estava antes desta tela (o
      // início ou, pelas configurações, a partida em andamento).
      if (completed == true && context.mounted) navigator.pop();
    }

    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(4),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      context.s.howToPlay,
                      style: const TextStyle(
                        fontFamily: AppFonts.title,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: context.s.back,
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Material(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(18),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (final (i, l) in tutorialLessons(
                                  context.s.tutorial,
                                ).indexed) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      indent: 60,
                                      color: palette.gridLine.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ListTile(
                                    leading: _RuleIcon(_icons[i], you),
                                    title: Text(
                                      l.title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    trailing: Icon(
                                      Icons.play_circle_outline,
                                      color: palette.mutedInk,
                                    ),
                                    onTap: () => open(i, single: true),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.s.everyoneRolls,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: palette.mutedInk),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              onPressed: () => open(0),
                              child: Text(context.s.tutorial.fullTutorial),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _icons = [
    Icons.emoji_events_outlined,
    Icons.logout,
    Icons.casino_outlined,
    Icons.gps_fixed,
    Icons.star_outline,
    Icons.people_outline,
    Icons.flag_outlined,
  ];
}

class _RuleIcon extends StatelessWidget {
  const _RuleIcon(this.icon, this.color);
  final IconData icon;
  final PlayerColor color;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 18,
    backgroundColor: context.playerColor(color),
    foregroundColor: context.onPlayerColor(color),
    child: Icon(icon, size: 20),
  );
}

PlayerColor _yourColor(BuildContext context) =>
    AppScope.maybeOf(context)?.profile?.profile.avatar ?? PlayerColor.red;

/// O tutorial: uma regra por vez, jogada no tabuleiro de verdade.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, this.lesson = 0, this.single = false});

  /// Lição em que começa.
  final int lesson;

  /// Aberta pela lista: mostra só esta lição e volta.
  final bool single;

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  TutorialController? _controller;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= TutorialController(
      lessons: tutorialLessons(context.s.tutorial),
      you: _yourColor(context),
      lesson: widget.lesson,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _leave() => Navigator.of(context).pop();

  void _forward() {
    final c = _controller!;
    if (widget.single) return _leave();
    if (c.isLast) {
      setState(() => _finished = true);
    } else {
      c.open(c.index + 1);
    }
  }

  void _back() {
    final c = _controller!;
    if (_finished) {
      setState(() => _finished = false);
      c.open(c.index);
    } else if (widget.single || c.index == 0) {
      _leave();
    } else {
      c.open(c.index - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    return Scaffold(
      body: StyleBackdrop(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: c,
            builder: (context, _) => Column(
              children: [
                _TopBar(
                  count: widget.single ? 0 : c.lessons.length,
                  done: _finished
                      ? c.lessons.length
                      : c.index + (c.isDone ? 1 : 0),
                  current: _finished ? null : c.index,
                  color: c.seats.you,
                  onBack: _back,
                  onSkip: _finished || widget.single ? null : _leave,
                ),
                Expanded(
                  child: _finished
                      ? _Finish(onPlay: () => Navigator.of(context).pop(true))
                      : _lesson(context, c),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lesson(BuildContext context, TutorialController c) {
    final board = _TutorialBoard(controller: c);
    final controls = _Controls(
      controller: c,
      doneLabel: widget.single
          ? context.s.tutorial.gotIt
          : c.isLast
          ? context.s.tutorial.finish
          : context.s.tutorial.nextRule,
      onDone: _forward,
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth > box.maxHeight * 1.15) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 20, 12),
            child: Row(
              children: [
                AspectRatio(aspectRatio: 1, child: board),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: _Words(controller: c),
                          ),
                        ),
                      ),
                      controls,
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        // O texto tem altura fixa para o tabuleiro não pular quando a frase
        // muda.
        final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
          child: Column(
            children: [
              SizedBox(
                height: 128 * scale,
                child: Center(
                  // Frase longa com letra grande encolhe um pouco em vez de
                  // passar por cima do tabuleiro.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: math.min(box.maxWidth - 36, 460),
                      child: _Words(controller: c),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Align(alignment: const Alignment(0, -0.6), child: board),
              ),
              const SizedBox(height: 16),
              controls,
            ],
          ),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.count,
    required this.done,
    required this.current,
    required this.color,
    required this.onBack,
    required this.onSkip,
  });

  final int count;
  final int done;
  final int? current;
  final PlayerColor color;
  final VoidCallback onBack;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            IconButton(
              tooltip: context.s.back,
              onPressed: onBack,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: count == 0
                  ? const SizedBox()
                  : Semantics(
                      label: current == null
                          ? context.s.tutorial.completed
                          : context.s.tutorial.ruleOf(current! + 1, count),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < count; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: i == current ? 26 : 14,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: i < done
                                    ? context.playerColor(color)
                                    : i == current
                                    ? context
                                          .playerColor(color)
                                          .withValues(alpha: 0.5)
                                    : palette.gridLine,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            SizedBox(
              width: 76,
              child: onSkip == null
                  ? null
                  : TextButton(
                      onPressed: onSkip,
                      child: Text(context.s.tutorial.skip, maxLines: 1),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A regra e o que fazer agora.
class _Words extends StatelessWidget {
  const _Words({required this.controller});
  final TutorialController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  controller.lesson.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 21,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Semantics(
                  key: ValueKey(controller.text),
                  liveRegion: true,
                  child: Text(
                    controller.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.3,
                      color: palette.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TutorialBoard extends StatelessWidget {
  const _TutorialBoard({required this.controller});
  final TutorialController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final turns = BoardGeometry.quarterTurnsFor(c.seats.you);
    final marks = c.lesson.showRoute || c.lesson.showSafeSquares;
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          BoardView(
            // Tabuleiro novo a cada lição, sem animar a troca.
            key: ValueKey(c.run),
            state: c.state,
            selectableMoves: c.selectableMoves,
            onPick: c.pick,
            quarterTurns: turns,
          ),
          if (marks)
            IgnorePointer(
              child: CustomPaint(
                painter: _MarksPainter(
                  you: c.seats.you,
                  color: context.playerColor(c.seats.you),
                  quarterTurns: turns,
                  route: c.lesson.showRoute,
                  safe: c.lesson.showSafeSquares,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// O caminho da pessoa (bolinhas) ou as casas seguras (contornos).
class _MarksPainter extends CustomPainter {
  const _MarksPainter({
    required this.you,
    required this.color,
    required this.quarterTurns,
    required this.route,
    required this.safe,
  });

  final PlayerColor you;
  final Color color;
  final int quarterTurns;
  final bool route;
  final bool safe;

  static const _ink = Color(0xFF1B1F2A);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / BoardGeometry.gridSize;
    Offset at(int progress) =>
        BoardGeometry.rotate(
          BoardGeometry.pieceCenter(you, 0, progress),
          quarterTurns,
        ) *
        cell;
    if (route) {
      for (var p = 1; p < finishedProgress; p++) {
        canvas
          ..drawCircle(at(p), cell * 0.17, Paint()..color = Colors.white)
          ..drawCircle(at(p), cell * 0.12, Paint()..color = color);
      }
    }
    if (safe) {
      const engine = GameEngine();
      for (var p = 0; p <= lastTrackProgress; p++) {
        if (!engine.isSafeSquare(absoluteSquare(you, p)!)) continue;
        final box = RRect.fromRectAndRadius(
          Rect.fromCenter(center: at(p), width: cell, height: cell),
          Radius.circular(cell * 0.2),
        );
        Paint stroke(Color c, double w) => Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * w
          ..color = c;
        canvas
          ..drawRRect(box, stroke(Colors.white, 0.24))
          ..drawRRect(box, stroke(_ink, 0.12));
      }
    }
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      old.color != color ||
      old.quarterTurns != quarterTurns ||
      old.route != route ||
      old.safe != safe;
}

/// O dado e o botão, no mesmo lugar da partida.
class _Controls extends StatelessWidget {
  const _Controls({
    required this.controller,
    required this.doneLabel,
    required this.onDone,
  });

  final TutorialController controller;
  final String doneLabel;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final palette = context.palette;
    final you = c.seats.you;
    final VoidCallback? action = c.isDone
        ? onDone
        : c.canRoll
        ? c.roll
        : null;
    final label = c.isDone
        ? doneLabel
        : c.canRoll
        ? context.s.rollDice
        : c.selectableMoves.isNotEmpty
        ? context.s.choosePiece
        : c.step is WalkRoute
        ? context.s.tutorial.watchRoute
        : context.s.wait;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Row(
        children: [
          _Nudge(
            active: c.canRoll,
            child: DiceView(
              value: c.dice,
              color: c.diceColor,
              rollId: c.rollId,
              onTap: c.canRoll ? c.roll : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: action,
                style: FilledButton.styleFrom(
                  backgroundColor: context.playerColor(you),
                  foregroundColor: context.onPlayerColor(you),
                  disabledBackgroundColor: palette.tintOf(you),
                  disabledForegroundColor: palette.disabledText,
                  textStyle: const TextStyle(
                    fontFamily: AppFonts.title,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Balança de leve o dado enquanto espera o toque.
class _Nudge extends StatefulWidget {
  const _Nudge({required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  State<_Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<_Nudge> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  void _sync() {
    final on =
        widget.active &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (on && !_anim.isAnimating) _anim.repeat();
    if (!on) {
      _anim
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Nudge old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    child: widget.child,
    builder: (context, child) {
      final t = _anim.value;
      final swing = t < 0.5 ? math.sin(t * 2 * math.pi * 3) * (0.5 - t) : 0.0;
      return Transform.rotate(angle: swing * 0.3, child: child);
    },
  );
}

class _Finish extends StatelessWidget {
  const _Finish({required this.onPlay});
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: GameMascot(size: 150)),
              const SizedBox(height: 16),
              Text(
                context.s.tutorial.ready,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.s.tutorial.whoStarts,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, height: 1.35),
              ),
              const SizedBox(height: 10),
              Text(
                context.s.tutorial.reviewHint,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: context.palette.mutedInk),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 56,
                child: FilledButton(
                  onPressed: onPlay,
                  child: Text(context.s.tutorial.letsPlay),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
