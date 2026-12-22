import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../engine.dart';
import '../audio/sound_effects.dart';
import 'app_scope.dart';
import 'board_geometry.dart';
import 'board_painter.dart';
import 'colors.dart';
import 'fonts.dart';
import 'style/style_colors.dart';
import 'style/board_style.dart';
import 'style/classic_style.dart';
import 'style/trail.dart';

/// Tempos da animação das peças.
abstract final class PieceMotion {
  /// Um passo de casa em casa.
  static const step = Duration(milliseconds: 150);

  /// Saída da base até a casa de saída.
  static const leaveBase = Duration(milliseconds: 260);

  /// Peça capturada voltando para a base.
  static const capturedReturn = Duration(milliseconds: 380);

  /// Casas por onde a peça passa, em ordem, incluindo a de partida.
  static List<int> path(Move move) => move.leavesBase
      ? [inBase, move.to]
      : [for (var p = move.from; p <= move.to; p++) p];

  /// Tempo do trecho entre path[i] e path[i + 1].
  static Duration segment(Move move) => move.leavesBase ? leaveBase : step;

  /// Depois de pousar: a peça afunda e volta.
  static const settle = Duration(milliseconds: 140);

  /// Brilho no triângulo do centro quando a peça chega.
  static const finishGlow = Duration(milliseconds: 460);

  /// Tempo andando, casa por casa.
  static Duration walk(Move move) => segment(move) * (path(move).length - 1);

  /// Tempo depois de chegar: pouso, volta das capturadas ou brilho final.
  static Duration after(Move move) => [
    settle,
    if (move.isCapture) capturedReturn,
    if (move.finishes) finishGlow,
  ].reduce((a, b) => a > b ? a : b);

  /// Tempo total da animação do movimento.
  static Duration of(Move move) => walk(move) + after(move);
}

/// Tabuleiro com as peças. Peças com movimento possível ficam destacadas
/// e chamam [onPick] ao serem tocadas.
///
/// Quando o estado muda por um movimento, a peça anda casa por casa, com um
/// pulinho em cada uma; se capturou alguém, a peça capturada volta para a
/// base depois que a outra chega.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.state,
    required this.selectableMoves,
    required this.onPick,
    this.tilt = 0,
    this.quarterTurns = 0,
    this.names = const {},
  });

  /// Apelido mostrado na borda de cada base.
  final Map<PlayerColor, String> names;

  /// Quartos de volta (sentido horário) do tabuleiro, para a base de quem
  /// joga no aparelho ficar embaixo à direita. As peças não giram, só mudam
  /// de lugar.
  final int quarterTurns;

  /// Inclinação do tabuleiro em radianos (0 = reto, visto de cima). Com
  /// inclinação, o tabuleiro aparece em perspectiva, com espessura, e as
  /// peças viram peões em pé.
  final double tilt;

  final GameState state;
  final List<Move> selectableMoves;
  final ValueChanged<Move> onPick;

  @override
  State<BoardView> createState() => _BoardViewState();
}

/// Ajustes para prévias e testes.
abstract final class BoardViewDebug {
  /// Troca o rastro do estilo (para comparar opções).
  static TrailKind? trail;
}

/// Movimento em andamento na tela.
class _Motion {
  _Motion(this.move, this.captured);

  final Move move;

  /// Peças capturadas e onde estavam (em casas) antes de voltar para a base.
  final Map<(PlayerColor, int), Offset> captured;

  late final List<int> path = PieceMotion.path(move);
  late final Duration total = PieceMotion.of(move);
  late final double walkEnd =
      PieceMotion.walk(move).inMicroseconds / total.inMicroseconds;

  /// Fim do "afundar e voltar" depois do pouso.
  late final double settleEnd =
      walkEnd + PieceMotion.settle.inMicroseconds / total.inMicroseconds;
}

class _BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  /// Pulso do anel das peças que podem andar (só roda enquanto há escolha).
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  /// Movimento mostrado enquanto a pessoa segura o dedo numa peça.
  Move? _preview;

  /// Movimento que está sendo mostrado ao segurar a peça (para testes).
  @visibleForTesting
  Move? get previewMove => _preview;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _syncPulse() {
    final pulsing = widget.selectableMoves.isNotEmpty && !_reduceMotion;
    if (pulsing && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!pulsing && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  late final AnimationController _anim = AnimationController(vsync: this)
    ..addListener(() {
      _playSounds();
      _recordTrail();
      setState(() {});
    })
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) setState(() => _motion = null);
    });

  _Motion? _motion;

  /// Rastro do estilo atual, guardado a cada construção.
  TrailKind _trailKind = TrailKind.none;

  /// Marcas do rastro ainda na tela e o relógio delas.
  final List<TrailMark> _trail = [];
  Duration _trailNow = Duration.zero;
  late final Ticker _trailTicker = createTicker((elapsed) {
    _trailNow = elapsed;
    _tickTrail();
  });
  int _markedSteps = 0;
  int _trailChain = 0;

  /// Marcas atuais do rastro (para testes).
  @visibleForTesting
  List<TrailMark> get trailMarks => List.unmodifiable(_trail);

  void _tickTrail() {
    final now = _trailNow;
    _trail.removeWhere((m) => now - m.born >= _trailKind.lifetime);
    if (_trail.isEmpty && _motion == null) _trailTicker.stop();
    setState(() {});
  }

  void _addMark(TrailMark mark) => _trail.add(mark);

  /// Liga o relógio do rastro (que recomeça do zero quando estava parado).
  Duration _trailTime() {
    if (!_trailTicker.isActive) {
      _trail.clear();
      _trailNow = Duration.zero;
      _trailTicker.start();
    }
    return _trailNow;
  }

  /// Deixa o rastro do estilo: a cada quadro (luz) ou a cada casa em que a
  /// peça pousa (pegadas, folhas, confeitos).
  void _recordTrail() {
    final motion = _motion;
    final kind = _trailKind;
    if (motion == null || kind == TrailKind.none || _reduceMotion) return;
    final move = motion.move;
    final color = boardStyleFor(
      AppScope.maybeOf(context)?.settings.boardStyle ?? BoardStyleId.classic,
    ).effectColor(move.color, context.palette);
    final now = _trailTime();
    final segments = motion.path.length - 1;
    final walk = (_anim.value / motion.walkEnd).clamp(0.0, 1.0);
    Offset cellAt(int step) => BoardGeometry.pieceCenter(
      move.color,
      move.pieceIndex,
      motion.path[step],
    );
    if (kind.continuous) {
      // 0: nada ainda; 1: andando; 2: já chegou.
      if (_markedSteps == 2) return;
      if (_markedSteps == 0) {
        _addMark(
          TrailMark(
            at: cellAt(0),
            color: color,
            born: now,
            chain: _trailChain,
            owner: move.color,
          ),
        );
        _markedSteps = 1;
      }
      final piece = _PieceLayout(
        color: move.color,
        index: move.pieceIndex,
        center: cellAt(segments),
      );
      _animate(piece);
      _addMark(
        TrailMark(
          at: piece.center,
          color: color,
          born: now,
          chain: _trailChain,
          owner: move.color,
        ),
      );
      if (walk >= 1) _markedSteps = 2;
      return;
    }
    // Uma marca por casa, a começar pela casa de onde a peça sai.
    final landed = (walk * segments + 1e-6).floor().clamp(0, segments);
    while (_markedSteps <= landed) {
      final step = _markedSteps++;
      final at = cellAt(step);
      final d = step == 0 ? cellAt(1) - at : at - cellAt(step - 1);
      _addMark(
        TrailMark(
          at: at,
          color: color,
          born: now,
          heading: d.distance == 0 ? Offset.zero : d / d.distance,
          seed: step,
          owner: move.color,
        ),
      );
    }
  }

  /// "Para baixo" da tela no plano do tabuleiro girado.
  Offset get _screenDown {
    var d = const Offset(0, 1);
    for (var i = 0; i < widget.quarterTurns % 4; i++) {
      d = Offset(d.dy, -d.dx);
    }
    return d;
  }

  /// Quantos passos da animação atual já tocaram som.
  int _soundedSteps = 0;
  bool _soundedCapture = false;

  /// Toca um som a cada casa em que a peça pousa e, no fim, o da captura
  /// ou da chegada ao centro.
  void _playSounds() {
    final motion = _motion;
    final sounds = AppScope.maybeOf(context)?.sounds;
    if (motion == null || sounds == null) return;
    final move = motion.move;
    final segments = motion.path.length - 1;
    final walk = (_anim.value / motion.walkEnd).clamp(0.0, 1.0);
    final landed = (walk * segments + 1e-6).floor().clamp(0, segments);
    while (_soundedSteps < landed) {
      _soundedSteps++;
      final last = _soundedSteps == segments;
      sounds.play(
        move.leavesBase
            ? SoundEffect.leave
            : last && move.finishes
            ? SoundEffect.finish
            : SoundEffect.step,
      );
    }
    if (walk >= 1 && move.isCapture && !_soundedCapture) {
      _soundedCapture = true;
      sounds.play(SoundEffect.capture);
    }
  }

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    if (widget.selectableMoves.isEmpty) _preview = null;
    _syncPulse();
    final motion = _detectMove(old.state, widget.state);
    if (motion != null) {
      _motion = motion;
      _soundedSteps = 0;
      _soundedCapture = false;
      _markedSteps = 0;
      _trailChain++;
      _anim
        ..duration = motion.total
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _anim.dispose();
    _trailTicker.dispose();
    super.dispose();
  }

  /// Descobre qual peça andou comparando os dois estados. Só reconhece um
  /// movimento de verdade (uma peça avançou); um reinício ou uma partida
  /// carregada não animam.
  _Motion? _detectMove(GameState before, GameState after) {
    if (!listEquals(before.players, after.players)) return null;
    Move? move;
    final captured = <(PlayerColor, int), Offset>{};
    for (final color in after.players) {
      final was = before.pieces[color]!;
      final now = after.pieces[color]!;
      for (var i = 0; i < now.length; i++) {
        if (was[i] == now[i]) continue;
        if (now[i] > was[i]) {
          if (move != null) return null; // mais de uma andou: não é jogada
          move = Move(color: color, pieceIndex: i, from: was[i], to: now[i]);
        } else if (now[i] == inBase) {
          captured[(color, i)] = BoardGeometry.pieceCenter(color, i, was[i]);
        } else {
          return null;
        }
      }
    }
    if (move == null) return null;
    final withCaptures = Move(
      color: move.color,
      pieceIndex: move.pieceIndex,
      from: move.from,
      to: move.to,
      captures: [for (final (c, i) in captured.keys) Capture(c, i)],
    );
    return _Motion(withCaptures, captured);
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.maybeOf(context)?.settings;
    if (settings == null) return _board(context, const ClassicStyle());
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) =>
          _board(context, boardStyleFor(settings.boardStyle)),
    );
  }

  Widget _board(BuildContext context, BoardStyle style) {
    _trailKind = BoardViewDebug.trail ?? style.trail;
    final tilt = widget.tilt;
    if (tilt == 0) {
      return AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, c) => _plane(context, style, c.maxWidth),
        ),
      );
    }
    // Inclinado: calcula onde os cantos do quadrado caem depois da
    // perspectiva, para o tabuleiro caber inteiro e ficar centralizado.
    // A perspectiva é proporcional ao lado, então a forma não muda com o
    // tamanho.
    const depth = 0.5;
    final sinT = math.sin(tilt), cosT = math.cos(tilt);
    final topW = 1 + 0.5 * depth * sinT; // borda de trás: mais longe
    final bottomW = 1 - 0.5 * depth * sinT; // borda da frente: mais perto
    final top = -0.5 * cosT / topW;
    final bottom = 0.5 * cosT / bottomW;
    final front = 1 / bottomW; // largura da borda da frente
    return LayoutBuilder(
      builder: (context, c) {
        // Folga em cima para os peões da fileira de trás e embaixo para a
        // espessura do tabuleiro.
        final side = math.min(
          c.maxHeight / (bottom - top + 0.1),
          c.maxWidth / (front + 0.04),
        );
        final shift = -(top + bottom) / 2 * side + 0.02 * side;
        final transform =
            Matrix4.translationValues(0, shift, 0) *
            (Matrix4.identity()
              ..setEntry(3, 2, depth / side)
              ..rotateX(-tilt));
        return SizedBox(
          width: c.maxWidth,
          height: c.maxHeight,
          child: OverflowBox(
            minWidth: 0,
            minHeight: 0,
            maxWidth: side,
            maxHeight: side,
            child: Transform(
              alignment: Alignment.center,
              transform: transform,
              child: SizedBox.square(
                dimension: side,
                child: _plane(context, style, side),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Apelido na borda de fora da base, sempre de pé. Os leitores de tela já
  /// leem o nome no cartão do jogador.
  Widget _nameTag(
    BuildContext context,
    PlayerColor color,
    String name,
    double cell,
  ) {
    final corner = BoardGeometry.cornerOf(color, widget.quarterTurns);
    final left = corner == 0 || corner == 3;
    final top = corner < 2;
    final fill = context.playerColor(color);
    return Positioned(
      left: (left ? 0.25 : 9.25) * cell,
      top: (top ? 0.06 : 14.06) * cell,
      width: 5.5 * cell,
      height: 0.88 * cell,
      child: Center(
        child: ExcludeSemantics(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: cell * 0.4),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(cell),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: AppFonts.title,
                  fontSize: cell * 0.62,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: context.onPlayerColor(color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// O tabuleiro visto de cima, com [side] de lado.
  Widget _plane(BuildContext context, BoardStyle style, double side) {
    final palette = context.palette;
    final state = widget.state;
    final tilted = widget.tilt != 0;
    final cell = side / BoardGeometry.gridSize;
    final pieces = _layoutPieces();
    // Inclinado, as peças de trás são desenhadas primeiro.
    if (tilted) {
      pieces.sort((a, b) => _place(a).dy.compareTo(_place(b).dy));
    }
    final radius = BorderRadius.circular(style.boardRadius);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (tilted)
          // Espessura: uma cópia mais escura do contorno, um pouco abaixo,
          // aparece como a lateral da frente do tabuleiro.
          Positioned.fill(
            top: cell * 0.35,
            bottom: -cell * 0.35,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    style.edgeColor(palette),
                    Color.lerp(style.edgeColor(palette), Colors.black, 0.3)!,
                  ],
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: style.boardShadow(palette),
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: RotatedBox(
                quarterTurns: widget.quarterTurns,
                child: CustomPaint(
                  painter: BoardPainter(
                    style,
                    palette,
                    turn: state.isFinished ? null : state.currentPlayer,
                    quarterTurns: widget.quarterTurns,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RotatedBox(
              quarterTurns: widget.quarterTurns,
              child: CustomPaint(
                painter: _EffectsPainter(
                  pulse: _reduceMotion ? null : _pulse,
                  rings: [
                    for (final p in pieces)
                      if (p.move != null && !p.animating)
                        (
                          p.center + p.shift,
                          style.effectColor(p.color, palette),
                          0.41 * p.scale,
                        ),
                  ],
                  preview: _previewMark(style, palette),
                  burst: _burst(style, palette),
                  glow: _glow(style, palette),
                  trail: (_trailKind, List.of(_trail), _trailNow, _screenDown),
                ),
              ),
            ),
          ),
        ),
        for (final e in widget.names.entries)
          _nameTag(context, e.key, e.value, cell),
        for (final piece in pieces) _positioned(piece, cell, style),
      ],
    );
  }

  /// Onde a peça aparece (em casas), já com o giro do tabuleiro. O pulo é
  /// sempre para cima na tela: no plano quando o tabuleiro é reto e, no
  /// inclinado, feito pelo próprio peão.
  Offset _place(_PieceLayout piece) {
    final spread = piece.shift + Offset(0, piece.hop);
    final at = BoardGeometry.rotate(piece.center + spread, widget.quarterTurns);
    return widget.tilt != 0 ? at : at - Offset(0, piece.hop);
  }

  /// Casa de destino da peça que a pessoa está segurando.
  (Offset, Color)? _previewMark(BoardStyle style, LudoPalette palette) {
    final move = _preview;
    if (move == null) return null;
    return (
      BoardGeometry.pieceCenter(move.color, move.pieceIndex, move.to),
      style.effectColor(move.color, palette),
    );
  }

  /// Progresso (0 a 1) da fase depois do pouso, ou null fora dela.
  double? get _afterProgress {
    final motion = _motion;
    if (motion == null || motion.walkEnd >= 1) return null;
    final t = _anim.value;
    if (t < motion.walkEnd) return null;
    return (t - motion.walkEnd) / (1 - motion.walkEnd);
  }

  /// Estouro de partículas na casa da captura.
  (Offset, Color, double)? _burst(BoardStyle style, LudoPalette palette) {
    final motion = _motion;
    final p = _afterProgress;
    if (motion == null || p == null || !motion.move.isCapture) return null;
    final move = motion.move;
    return (
      BoardGeometry.pieceCenter(move.color, move.pieceIndex, move.to),
      style.effectColor(move.color, palette),
      p,
    );
  }

  /// Brilho no triângulo do centro quando a peça chega.
  (Offset, Color, double)? _glow(BoardStyle style, LudoPalette palette) {
    final motion = _motion;
    final p = _afterProgress;
    if (motion == null || p == null || !motion.move.finishes) return null;
    final (a, b) = centerTriangle(motion.move.color);
    const c = Offset(7.5, 7.5);
    return ((a + b + c) / 3, style.effectColor(motion.move.color, palette), p);
  }

  /// Aplica a animação em andamento à peça, se ela fizer parte dela.
  void _animate(_PieceLayout piece) {
    final motion = _motion;
    if (motion == null) return;
    final t = _anim.value;
    final key = (piece.color, piece.index);
    final move = motion.move;

    if (piece.color == move.color && piece.index == move.pieceIndex) {
      piece.animating = true;
      final walk = (t / motion.walkEnd).clamp(0.0, 1.0);
      final segments = motion.path.length - 1;
      final pos = walk * segments;
      final i = math.min(pos.floor(), segments - 1);
      final local = pos - i;
      Offset at(int progress) =>
          BoardGeometry.pieceCenter(piece.color, piece.index, progress);
      final from = at(motion.path[i]);
      final to = at(motion.path[i + 1]);
      // Cada passo acelera e freia, e a peça dá um pulinho no meio.
      final eased = Curves.easeInOut.transform(local);
      final hop = math.sin(math.pi * local);
      piece.center = Offset.lerp(from, to, eased)!;
      piece.shift = Offset(0, -0.28 * hop);
      piece.hop = 0.28 * hop;
      piece.scale = 1 + 0.14 * hop;
      piece.lifted = walk < 1;
      // Pousou: afunda um pouco e volta.
      if (walk >= 1 && t < motion.settleEnd) {
        final k = (t - motion.walkEnd) / (motion.settleEnd - motion.walkEnd);
        piece.scale = 1 - 0.14 * math.sin(math.pi * k.clamp(0.0, 1.0));
      }
      return;
    }

    final start = motion.captured[key];
    if (start != null) {
      piece.animating = true;
      final back = motion.walkEnd >= 1
          ? 1.0
          : ((t - motion.walkEnd) / (1 - motion.walkEnd)).clamp(0.0, 1.0);
      final eased = Curves.easeInOutCubic.transform(back);
      final hop = math.sin(math.pi * back);
      piece.center = Offset.lerp(start, piece.center, eased)!;
      piece.shift = Offset(0, -0.6 * hop);
      piece.hop = 0.6 * hop;
      piece.scale = 1 + 0.2 * hop;
      piece.lifted = back > 0 && back < 1;
    }
  }

  Widget _positioned(_PieceLayout piece, double cell, BoardStyle style) {
    // Peça selecionável ganha uma área de toque de pelo menos 44 px.
    final box = piece.move != null ? math.max(44.0, cell) : cell;
    final center = _place(piece) * cell;
    return AnimatedPositioned(
      key: ValueKey('piece-${piece.color.name}-${piece.index}'),
      // Durante a animação a posição é calculada a cada quadro; fora dela,
      // só ajustes pequenos (peças se espalhando numa casa) são suavizados.
      duration: piece.animating
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      left: center.dx - box / 2,
      top: center.dy - box / 2,
      width: box,
      height: box,
      child: _PieceWidget(
        style: style,
        color: piece.color,
        index: piece.index,
        diameter: cell * 0.82 * piece.scale,
        tilt: widget.tilt,
        lift: piece.hop * cell * 2.2,
        lifted: piece.lifted,
        move: piece.move,
        onPick: widget.onPick,
        onPreview: (move) => setState(() => _preview = move),
      ),
    );
  }

  List<_PieceLayout> _layoutPieces() {
    final state = widget.state;
    final selectableMoves = widget.selectableMoves;
    final layouts = <_PieceLayout>[];
    final byCell = <Offset, List<_PieceLayout>>{};
    for (final color in state.players) {
      final progresses = state.pieces[color]!;
      for (var i = 0; i < progresses.length; i++) {
        final move = selectableMoves
            .where((m) => m.color == color && m.pieceIndex == i)
            .firstOrNull;
        final layout = _PieceLayout(
          color: color,
          index: i,
          center: BoardGeometry.pieceCenter(color, i, progresses[i]),
          move: move,
        );
        layouts.add(layout);
        if (progresses[i] != inBase) {
          byCell.putIfAbsent(layout.center, () => []).add(layout);
        }
      }
    }
    // Várias peças na mesma casa: diminui e espalha um pouco.
    const offsets = [
      Offset(-0.18, -0.18),
      Offset(0.18, 0.18),
      Offset(0.18, -0.18),
      Offset(-0.18, 0.18),
    ];
    for (final group in byCell.values) {
      if (group.length < 2) continue;
      for (var i = 0; i < group.length; i++) {
        group[i].shift = offsets[i % offsets.length];
        group[i].scale = 0.72;
      }
    }
    for (final layout in layouts) {
      _animate(layout);
    }
    // Peças selecionáveis e em movimento por cima das outras.
    int rank(_PieceLayout p) => p.animating ? 2 : (p.move != null ? 1 : 0);
    layouts.sort((a, b) => rank(a) - rank(b));
    return layouts;
  }
}

class _PieceLayout {
  _PieceLayout({
    required this.color,
    required this.index,
    required this.center,
    this.move,
  });

  final PlayerColor color;
  final int index;
  Offset center;
  final Move? move;
  Offset shift = Offset.zero;
  double scale = 1;
  bool animating = false;

  /// No ar (ganha sombra maior).
  bool lifted = false;

  /// Altura do pulo em casas (já somada em [shift] para o tabuleiro reto).
  double hop = 0;
}

class _PieceWidget extends StatelessWidget {
  const _PieceWidget({
    required this.style,
    required this.color,
    required this.index,
    required this.diameter,
    required this.move,
    required this.onPick,
    required this.onPreview,
    this.lifted = false,
    this.tilt = 0,
    this.lift = 0,
  });

  /// Inclinação do tabuleiro: com ela, a peça é um peão em pé.
  final double tilt;

  /// Quanto o peão está no ar (px, na vertical), durante o pulo.
  final double lift;

  final BoardStyle style;
  final bool lifted;
  final PlayerColor color;
  final int index;
  final double diameter;
  final Move? move;
  final ValueChanged<Move> onPick;

  /// Mostra (ou esconde, com null) a casa de destino ao segurar a peça.
  final ValueChanged<Move?> onPreview;

  @override
  Widget build(BuildContext context) {
    final selectable = move != null;
    final Widget disc;
    if (tilt == 0) {
      disc = Center(
        child: SizedBox.square(
          dimension: diameter,
          child: style.piece(
            color: color,
            diameter: diameter,
            palette: context.palette,
            lifted: lifted,
            selectable: selectable,
          ),
        ),
      );
    } else {
      // Peão em pé: o pé fica no centro da casa e o corpo é girado de volta
      // para ficar de frente para a tela, apesar da inclinação.
      final width = diameter * 1.15;
      final height = width * BoardStyle.pawnAspect;
      const foot = BoardStyle.pawnFoot;
      disc = OverflowBox(
        minWidth: 0,
        minHeight: 0,
        maxWidth: width,
        maxHeight: height,
        child: Transform.translate(
          offset: Offset(0, -(foot - 0.5) * height),
          child: Transform(
            alignment: const Alignment(0, foot * 2 - 1),
            transform: Matrix4.rotationX(tilt),
            child: Transform.translate(
              offset: Offset(0, -lift),
              child: style.pawn(
                color: color,
                width: width,
                palette: context.palette,
                lifted: lifted,
                selectable: selectable,
              ),
            ),
          ),
        ),
      );
    }
    if (!selectable) return IgnorePointer(child: disc);
    return Semantics(
      button: true,
      label: context.s.movePiece(index + 1, context.s.colorName(color)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onPick(move!),
        onLongPressStart: (_) => onPreview(move),
        onLongPressEnd: (_) => onPreview(null),
        onLongPressCancel: () => onPreview(null),
        child: disc,
      ),
    );
  }
}

/// Efeitos desenhados entre o tabuleiro e as peças: anel pulsando nas
/// peças que podem andar, casa de destino, estouro da captura e brilho da
/// chegada ao centro. Posições em casas.
class _EffectsPainter extends CustomPainter {
  _EffectsPainter({
    required this.pulse,
    required this.rings,
    this.preview,
    this.burst,
    this.glow,
    this.trail,
  }) : super(repaint: pulse);

  /// Rastro do estilo: tipo, marcas, relógio e "para baixo" da tela.
  final (TrailKind, List<TrailMark>, Duration, Offset)? trail;

  /// Animação do pulso; null com "reduzir movimento" (anel parado).
  final Animation<double>? pulse;
  final List<(Offset, Color, double)> rings;
  final (Offset, Color)? preview;
  final (Offset, Color, double)? burst;
  final (Offset, Color, double)? glow;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / BoardGeometry.gridSize;

    final tr = trail;
    if (tr != null && tr.$2.isNotEmpty) {
      paintTrail(canvas, cell, tr.$1, tr.$2, tr.$3, down: tr.$4);
    }

    final g = glow;
    if (g != null) {
      final (at, color, p) = g;
      final center = at * cell;
      final radius = cell * (1.2 + 1.2 * p);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.9 * (1 - p)),
              Colors.white.withValues(alpha: 0.5 * (1 - p)),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.35, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final t = pulse?.value;
    for (final (at, color, r) in rings) {
      final center = at * cell;
      if (t == null) {
        canvas.drawCircle(
          center,
          cell * r * 1.32,
          Paint()
            ..color = color.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell * 0.08,
        );
        continue;
      }
      // Dois anéis defasados, crescendo e sumindo.
      for (final phase in [t, (t + 0.5) % 1]) {
        canvas.drawCircle(
          center,
          cell * r * (1.05 + 0.75 * phase),
          Paint()
            ..color = color.withValues(alpha: 0.6 * (1 - phase))
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell * (0.12 - 0.07 * phase),
        );
      }
    }

    final pv = preview;
    if (pv != null) {
      final (at, color) = pv;
      final center = at * cell;
      canvas.drawCircle(
        center,
        cell * 0.42,
        Paint()..color = color.withValues(alpha: 0.35),
      );
      canvas.drawCircle(
        center,
        cell * 0.42,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.09,
      );
    }

    final b = burst;
    if (b != null) {
      final (at, color, p) = b;
      final center = at * cell;
      final eased = Curves.easeOutCubic.transform(p);
      final paint = Paint()..color = color.withValues(alpha: 1 - p);
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6 + (i.isEven ? 0 : 0.2);
        final dist = cell * (0.25 + (i.isEven ? 1.1 : 0.8) * eased);
        canvas.drawCircle(
          center + Offset(math.cos(angle), math.sin(angle)) * dist,
          cell * 0.11 * (1 - p),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_EffectsPainter old) => true;
}
