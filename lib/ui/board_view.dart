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
import 'characters/capture_scene.dart';
import 'characters/piece_art.dart';
import 'colors.dart';
import 'fonts.dart';
import 'iso_board.dart';
import 'still_paint.dart';
import 'style/style_colors.dart';
import 'style/board_style.dart';
import 'style/classic_style.dart';
import 'style/trail.dart';
import 'haptics.dart';

/// Tempos da animação das peças.
abstract final class PieceMotion {
  /// Um passo de casa em casa.
  static const step = Duration(milliseconds: 150);

  /// Saída da base até a casa de saída.
  static const leaveBase = Duration(milliseconds: 260);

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

  /// Depois da captura: a peça ainda tonta na base. A partida não espera.
  static const dizzy = Duration(milliseconds: 900);

  /// As últimas casas do caminho, que fazem parte da cena da captura.
  static int captureSteps(Move move, PieceCharacter character) => move.isCapture
      ? math.min(CaptureTiming.of(character).reach, path(move).length - 1)
      : 0;

  /// Tempo andando, casa por casa, até o destino ou até o ataque.
  static Duration walk(
    Move move, [
    PieceCharacter character = PieceCharacter.pin,
  ]) => segment(move) * (path(move).length - 1 - captureSteps(move, character));

  /// Tempo depois de andar: a cena da captura, o brilho final ou o pouso.
  static Duration after(
    Move move, [
    PieceCharacter character = PieceCharacter.pin,
  ]) => move.isCapture
      ? CaptureTiming.of(character).duration
      : move.finishes
      ? finishGlow
      : settle;

  /// Tempo total da animação do movimento, com a peça de quem joga sendo
  /// [character].
  static Duration of(
    Move move, [
    PieceCharacter character = PieceCharacter.pin,
  ]) => walk(move, character) + after(move, character);
}

/// Tabuleiro com as peças. Peças com movimento possível ficam destacadas
/// e chamam [onPick] ao serem tocadas.
///
/// Quando o estado muda por um movimento, a peça anda casa por casa, com um
/// pulinho em cada uma; se vai capturar alguém, para antes e faz a cena do
/// personagem dela (ver [CaptureScene]).
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.state,
    required this.selectableMoves,
    required this.onPick,
    this.isometric = false,
    this.quarterTurns = 0,
    this.names = const {},
    this.marks,
    this.characters = const {},
    this.silent = false,
  });

  /// Sem sons nem vibração (prévias).
  final bool silent;

  /// O personagem de cada cor. Sem ele, o peão do tema.
  final Map<PlayerColor, PieceCharacter> characters;

  /// Marcas do tutorial, desenhadas no chão do tabuleiro, embaixo das peças.
  /// Recebe o quadrado de 15×15 casas, sem o giro.
  final CustomPainter? marks;

  /// Apelido mostrado na borda de cada base.
  final Map<PlayerColor, String> names;

  /// Quartos de volta (sentido horário) do tabuleiro, para a base de quem
  /// joga no aparelho ficar embaixo à direita. As peças não giram, só mudam
  /// de lugar.
  final int quarterTurns;

  /// Tabuleiro em perspectiva isométrica, em blocos com espessura. Sem isso,
  /// é reto, visto de cima. As peças ficam em pé nos dois.
  final bool isometric;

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
  _Motion(this.move, this.captured, this.character);

  final Move move;

  /// O personagem de quem anda.
  final PieceCharacter character;

  /// Peças capturadas e onde estavam (em casas) antes de voltar para a base.
  final Map<(PlayerColor, int), Offset> captured;

  late final int _attack = PieceMotion.captureSteps(move, character);

  /// Casas por onde a peça anda. Na captura, só até a do ataque.
  late final List<int> path = () {
    final all = PieceMotion.path(move);
    return all.sublist(0, all.length - _attack);
  }();

  /// Da casa do ataque até a do alvo.
  late final List<int> approach = () {
    final all = PieceMotion.path(move);
    return all.sublist(all.length - 1 - _attack);
  }();

  late final Duration _walk = PieceMotion.walk(move, character);
  late final Duration _moving = PieceMotion.of(move, character);
  late final Duration total =
      _moving + (move.isCapture ? PieceMotion.dizzy : Duration.zero);

  double _fraction(Duration d) => d.inMicroseconds / total.inMicroseconds;

  late final double walkEnd = _fraction(_walk);

  /// Fim do movimento: daqui em diante a partida já pode seguir.
  late final double moveEnd = _fraction(_moving);

  /// Fim do "afundar e voltar" depois do pouso.
  late final double settleEnd = _fraction(_walk + PieceMotion.settle);

  /// Quanto da caminhada já foi, de 0 a 1.
  double walked(double t) => walkEnd == 0 ? 1 : (t / walkEnd).clamp(0.0, 1.0);

  /// Quanto da cena da captura já foi (0 a 1), ou null fora dela.
  double? scene(double t) => move.isCapture && t >= walkEnd && t < moveEnd
      ? (t - walkEnd) / (moveEnd - walkEnd)
      : null;

  /// A partida já seguiu e só faltam as estrelinhas.
  bool over(double t) => move.isCapture && t >= moveEnd;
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
    // Atacou sem andar antes: não há de onde deixar rastro.
    if (motion.path.length < 2) return;
    final color = boardStyleFor(
      AppScope.maybeOf(context)?.settings.boardStyle ?? BoardStyleId.classic,
    ).effectColor(move.color, context.palette);
    final now = _trailTime();
    final segments = motion.path.length - 1;
    final walk = motion.walked(_anim.value);
    Offset cellAt(int step) =>
        _centerOf(move.color, move.pieceIndex, motion.path[step]);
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

  /// Centro da casa da peça, em casas. No isométrico as bases são um pouco
  /// menores.
  Offset _centerOf(PlayerColor color, int index, int progress) {
    final center = BoardGeometry.pieceCenter(color, index, progress);
    return widget.isometric && progress == inBase
        ? IsoProjection.insetBase(center)
        : center;
  }

  /// Um deslocamento na tela (em casas) no plano do tabuleiro, desfazendo o
  /// giro e a perspectiva.
  Offset _fromScreen(Offset d) {
    if (widget.isometric) d = IsoProjection.unproject(d);
    for (var i = 0; i < widget.quarterTurns % 4; i++) {
      d = Offset(d.dy, -d.dx);
    }
    return d;
  }

  /// "Para baixo" da tela no plano do tabuleiro.
  Offset get _screenDown {
    final d = _fromScreen(const Offset(0, 1));
    return d / d.distance;
  }

  /// Quantos passos da animação atual já tocaram som.
  int _soundedSteps = 0;
  bool _soundedCapture = false;

  /// Toca um som a cada casa em que a peça pousa e, no fim, o da captura
  /// ou da chegada ao centro.
  void _playSounds() {
    final motion = _motion;
    final scope = AppScope.maybeOf(context);
    if (motion == null || scope == null || widget.silent) return;
    final sounds = scope.sounds;
    final move = motion.move;
    final segments = motion.path.length - 1;
    final walk = motion.walked(_anim.value);
    final landed = (walk * segments + 1e-6).floor().clamp(0, segments);
    while (_soundedSteps < landed) {
      _soundedSteps++;
      final last = _soundedSteps == segments && !move.isCapture;
      sounds.play(
        move.leavesBase
            ? SoundEffect.leave
            : last && move.finishes
            ? SoundEffect.finish
            : SoundEffect.step,
      );
    }
    final hit = CaptureTiming.of(motion.character).hitProgress;
    if (move.isCapture &&
        !_soundedCapture &&
        ((motion.scene(_anim.value) ?? 0) >= hit || motion.over(_anim.value))) {
      _soundedCapture = true;
      sounds.play(SoundEffect.capture);
      Haptics.play(scope.settings, Haptic.capture);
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
    return _Motion(withCaptures, captured, _characterOf(move.color));
  }

  PieceCharacter _characterOf(PlayerColor color) =>
      widget.characters[color] ?? PieceCharacter.pin;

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
    if (!widget.isometric) {
      return AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, c) => _plane(context, style, c.maxWidth),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) => _blocks(context, style, c.biggest),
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

  /// Anéis, rastro, estouro e brilho, no plano do tabuleiro.
  Widget _effects(
    BoardStyle style,
    LudoPalette palette,
    List<_PieceLayout> pieces,
  ) => IgnorePointer(
    // Numa camada própria: o pulso dos anéis não redesenha os peões.
    child: RepaintBoundary(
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
            glow: _glow(style, palette),
            trail: (_trailKind, List.of(_trail), _trailNow, _screenDown),
          ),
        ),
      ),
    ),
  );

  Widget _marks(CustomPainter marks) => IgnorePointer(
    child: RepaintBoundary(child: CustomPaint(painter: marks)),
  );

  /// O tabuleiro isométrico, em blocos, com os peões em pé.
  Widget _blocks(BuildContext context, BoardStyle style, Size size) {
    final palette = context.palette;
    final state = widget.state;
    final iso = IsoProjection(size);
    final side = BoardGeometry.gridSize * iso.cell;
    final stage = _Stage(iso.cell, iso.project, flat: false);
    final pieces = _standingOrder(stage);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          // Só redesenha quando a vez ou o estilo mudam, não a cada quadro
          // das peças.
          child: RepaintBoundary(
            child: StillPaint(
              // A sombra no chão passa um pouco da área.
              bleed: iso.cell,
              painter: IsoBoardPainter(
                style,
                palette,
                turn: state.isFinished ? null : state.currentPlayer,
                quarterTurns: widget.quarterTurns,
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          top: 0,
          width: side,
          height: side,
          child: Transform(
            transform: iso.plane,
            child: _effects(style, palette, pieces),
          ),
        ),
        if (widget.marks case final marks?)
          Positioned(
            left: 0,
            top: 0,
            width: side,
            height: side,
            child: Transform(transform: iso.plane, child: _marks(marks)),
          ),
        for (final piece in pieces) _standing(piece, stage, style),
        ..._capture(context, stage, style),
      ],
    );
  }

  /// As peças na ordem do desenho: primeiro as de trás. Aproveita para
  /// anotar onde cada uma pode ser tocada.
  List<_PieceLayout> _standingOrder(_Stage stage) {
    double depth(_PieceLayout p) => stage.ground(_place(p)).dy;
    final pieces = _layoutPieces()
      ..sort((a, b) => depth(a).compareTo(depth(b)));
    _tapTargets = [
      for (final p in pieces)
        if (p.move != null) (_pawnCenter(stage, p), p.move!),
    ];
    return pieces;
  }

  double _pawnWidth(_Stage stage, _PieceLayout piece) =>
      stage.cell * PawnArt.width * piece.scale;

  /// Meio do corpo do peão na tela, com o pé no centro da casa.
  Offset _pawnCenter(_Stage stage, _PieceLayout piece) =>
      stage.ground(_place(piece)) -
      Offset(
        0,
        _pawnWidth(stage, piece) *
            BoardStyle.pawnAspect *
            (BoardStyle.pawnFoot - 0.04 - 0.5),
      );

  /// Peças que podem andar agora e onde está o corpo de cada uma.
  List<(Offset, Move)> _tapTargets = const [];

  /// Em pé, as áreas de toque se sobrepõem: vale a peça mais
  /// próxima do dedo, não a que está na frente.
  Move? _nearestMove(Offset global) {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || _tapTargets.isEmpty) return null;
    final at = box.globalToLocal(global);
    return _tapTargets
        .reduce(
          (a, b) => (a.$1 - at).distanceSquared <= (b.$1 - at).distanceSquared
              ? a
              : b,
        )
        .$2;
  }

  /// Área de toque: a figura inteira, da cabeça ao pé, e o chão da casa em
  /// volta do pé, com pelo menos 48 px.
  Size _touchSize(_Stage stage, _PieceLayout piece) {
    final foot = stage.ground(_place(piece)).dy - _pawnCenter(stage, piece).dy;
    return Size(
      math.max(48.0, stage.cell * 1.2),
      math.max(48.0, (foot + stage.cell * 0.4) * 2),
    );
  }

  Widget _standing(_PieceLayout piece, _Stage stage, BoardStyle style) {
    final width = _pawnWidth(stage, piece);
    final center = _pawnCenter(stage, piece);
    final box = piece.move != null
        ? _touchSize(stage, piece)
        : Size.square(stage.cell);
    return AnimatedPositioned(
      key: ValueKey('piece-${piece.color.name}-${piece.index}'),
      duration: piece.animating
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      left: center.dx - box.width / 2,
      top: center.dy - box.height / 2,
      width: box.width,
      height: box.height,
      child: _PieceWidget(
        style: style,
        color: piece.color,
        index: piece.index,
        character: _characterOf(piece.color),
        width: width,
        flat: stage.flat,
        hidden: piece.hidden,
        lift: piece.hop * stage.cell * 1.6,
        lifted: piece.lifted,
        move: piece.move,
        onPick: widget.onPick,
        onPreview: (move) => setState(() => _preview = move),
        moveAt: _nearestMove,
      ),
    );
  }

  /// A cena da captura, por cima das peças, e depois as estrelinhas de quem
  /// voltou tonto para a base.
  List<Widget> _capture(BuildContext context, _Stage stage, BoardStyle style) {
    final motion = _motion;
    if (motion == null || !motion.move.isCapture) return const [];
    final t = _anim.value;
    final scene = motion.scene(t);
    if (scene == null && !motion.over(t)) return const [];
    final move = motion.move;
    Offset place(PlayerColor color, int index, int progress) =>
        BoardGeometry.rotate(
          _centerOf(color, index, progress),
          widget.quarterTurns,
        );
    final homes = [
      for (final (color, index) in motion.captured.keys)
        (color, place(color, index, inBase)),
    ];
    final homeScale = _scaleAt(inBase);
    PieceArt art(PlayerColor color) => PieceArt.of(
      _characterOf(color),
      color: color,
      style: style,
      palette: context.palette,
    );
    return [
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
            painter: scene == null
                ? DizzyPainter(
                    heads: [
                      for (final (_, home) in homes)
                        stage.ground(home) -
                            Offset(0, stage.cell * 1.5 * homeScale),
                    ],
                    cell: stage.cell,
                    time:
                        (t - motion.moveEnd) *
                        motion.total.inMilliseconds /
                        1000,
                    alpha: ((1 - t) / (1 - motion.moveEnd) * 2).clamp(0.0, 1.0),
                  )
                : CaptureScene(
                    character: motion.character,
                    attacker: art(move.color),
                    accent: style.pieceColor(move.color),
                    victims: [
                      for (final (color, home) in homes)
                        (art: art(color), home: home),
                    ],
                    approach: [
                      for (final progress in motion.approach)
                        place(move.color, move.pieceIndex, progress),
                    ],
                    time: CaptureTiming.of(motion.character).at(scene),
                    ground: stage.ground,
                    cell: stage.cell,
                    flat: stage.flat,
                    homeScale: homeScale,
                    ratio: MediaQuery.devicePixelRatioOf(context),
                  ),
          ),
        ),
      ),
    ];
  }

  /// O tabuleiro visto de cima, com [side] de lado.
  Widget _plane(BuildContext context, BoardStyle style, double side) {
    final palette = context.palette;
    final state = widget.state;
    final cell = side / BoardGeometry.gridSize;
    final stage = _Stage(
      cell,
      // O pé um pouco abaixo do meio, para a figura ficar centrada na casa.
      (place) => (place + const Offset(0, 0.32)) * cell,
      flat: true,
    );
    final pieces = _standingOrder(stage);
    final radius = BorderRadius.circular(style.boardRadius);
    return Stack(
      clipBehavior: Clip.none,
      children: [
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
                child: StillPaint(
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
        Positioned.fill(child: _effects(style, palette, pieces)),
        if (widget.marks case final marks?)
          Positioned.fill(child: _marks(marks)),
        for (final e in widget.names.entries)
          _nameTag(context, e.key, e.value, cell),
        for (final piece in pieces) _standing(piece, stage, style),
        ..._capture(context, stage, style),
      ],
    );
  }

  /// Onde fica o pé da peça (em casas), já com o giro do tabuleiro. O pulo é
  /// feito pela própria peça, sempre para cima na tela.
  Offset _place(_PieceLayout piece) =>
      BoardGeometry.rotate(piece.center + piece.shift, widget.quarterTurns);

  /// Na base vista de cima as peças são um pouco menores, para a de trás não
  /// cobrir o apelido.
  double _scaleAt(int progress) =>
      !widget.isometric && progress == inBase ? 0.86 : 1;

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
    if (motion == null) return null;
    final t = _anim.value;
    if (t < motion.walkEnd) return null;
    return (t - motion.walkEnd) / (1 - motion.walkEnd);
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
    if (motion.over(t)) return;
    final key = (piece.color, piece.index);
    final move = motion.move;
    final inScene = motion.scene(t) != null;

    if (piece.color == move.color && piece.index == move.pieceIndex) {
      piece.animating = true;
      piece.hidden = inScene;
      if (inScene) return;
      if (motion.path.length < 2) {
        piece.center = _centerOf(piece.color, piece.index, motion.path.first);
        return;
      }
      final walk = motion.walked(t);
      final segments = motion.path.length - 1;
      final pos = walk * segments;
      final i = math.min(pos.floor(), segments - 1);
      final local = pos - i;
      Offset at(int progress) => _centerOf(piece.color, piece.index, progress);
      final from = at(motion.path[i]);
      final to = at(motion.path[i + 1]);
      // Cada passo acelera e freia, e a peça dá um pulinho no meio.
      final eased = Curves.easeInOut.transform(local);
      final hop = math.sin(math.pi * local);
      piece.center = Offset.lerp(from, to, eased)!;
      piece.shift = Offset.zero;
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
      piece.hidden = inScene;
      if (!inScene) {
        piece.center = start;
        piece.scale = 1;
      }
    }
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
          center: _centerOf(color, i, progresses[i]),
          move: move,
        )..scale = _scaleAt(progresses[i]);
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
        final offset = offsets[i % offsets.length];
        // No isométrico, espalha na tela: lado a lado, sem um esconder o
        // outro.
        group[i].shift = widget.isometric
            ? _fromScreen(Offset(offset.dx * 1.3, offset.dy * 0.7))
            : offset;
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

  /// Altura do pulo, em casas.
  double hop = 0;

  /// Está na cena da captura, que a desenha no lugar.
  bool hidden = false;
}

/// Onde as peças ficam na tela: o pé de cada uma e o tamanho da casa.
class _Stage {
  const _Stage(this.cell, this.ground, {required this.flat});

  final double cell;

  /// De um lugar do tabuleiro (em casas) para a tela (em pixels).
  final Offset Function(Offset place) ground;

  /// Tabuleiro visto de cima.
  final bool flat;
}

class _PieceWidget extends StatelessWidget {
  const _PieceWidget({
    required this.style,
    required this.color,
    required this.index,
    required this.character,
    required this.width,
    required this.flat,
    required this.move,
    required this.onPick,
    required this.onPreview,
    required this.moveAt,
    this.lifted = false,
    this.hidden = false,
    this.lift = 0,
  });

  final PieceCharacter character;

  /// Tabuleiro visto de cima.
  final bool flat;

  /// A cena da captura está desenhando esta peça.
  final bool hidden;

  /// Qual peça foi tocada, pela posição do dedo na tela.
  final Move? Function(Offset global) moveAt;

  /// Quanto o peão está no ar (px, na vertical), durante o pulo.
  final double lift;

  final BoardStyle style;
  final bool lifted;
  final PlayerColor color;
  final int index;

  /// Largura do peão.
  final double width;
  final Move? move;
  final ValueChanged<Move> onPick;

  /// Mostra (ou esconde, com null) a casa de destino ao segurar a peça.
  final ValueChanged<Move?> onPreview;

  @override
  Widget build(BuildContext context) {
    final selectable = move != null;
    final piece = hidden
        ? const SizedBox.shrink()
        : OverflowBox(
            minWidth: 0,
            minHeight: 0,
            maxWidth: width,
            maxHeight: width * BoardStyle.pawnAspect,
            child: Transform.translate(
              offset: Offset(0, -lift),
              child: StandingPiece(
                character: character,
                color: color,
                style: style,
                width: width,
                flat: flat,
                lifted: lifted,
                selectable: selectable,
              ),
            ),
          );
    if (!selectable) return IgnorePointer(child: piece);
    return Semantics(
      button: true,
      onTap: () => onPick(move!),
      label: context.s.movePiece(index + 1, context.s.colorName(color)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => onPick(moveAt(d.globalPosition) ?? move!),
        onLongPressStart: (d) => onPreview(moveAt(d.globalPosition) ?? move),
        onLongPressEnd: (_) => onPreview(null),
        onLongPressCancel: () => onPreview(null),
        child: piece,
      ),
    );
  }
}

/// Efeitos desenhados entre o tabuleiro e as peças: anel pulsando nas
/// peças que podem andar, casa de destino e brilho da chegada ao centro. Posições em casas.
class _EffectsPainter extends CustomPainter {
  _EffectsPainter({
    required this.pulse,
    required this.rings,
    this.preview,
    this.glow,
    this.trail,
  }) : super(repaint: pulse);

  /// Rastro do estilo: tipo, marcas, relógio e "para baixo" da tela.
  final (TrailKind, List<TrailMark>, Duration, Offset)? trail;

  /// Animação do pulso; null com "reduzir movimento" (anel parado).
  final Animation<double>? pulse;
  final List<(Offset, Color, double)> rings;
  final (Offset, Color)? preview;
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
  }

  @override
  bool shouldRepaint(_EffectsPainter old) => true;
}
