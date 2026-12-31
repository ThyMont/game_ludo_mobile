import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'colors.dart';
import 'style/board_style.dart';

/// Tempos da captura. A cena é desenhada num relógio próprio, em segundos, e
/// aparece entre [from] e [to], encolhida para caber em [duration].
abstract final class CaptureTiming {
  static const from = 1.55;

  /// Quando a peça é atingida (som e vibração).
  static const hit = 2.15;
  static const to = 3.1;
  static const duration = Duration(milliseconds: 1400);

  /// O instante da cena em [progress] (0 a 1).
  static double at(double progress) => from + (to - from) * progress;

  /// Em que ponto (0 a 1) a peça é atingida.
  static const double hitProgress = (hit - from) / (to - from);
}

/// O peão do tema desenhado na cena. O pé fica na origem do canvas e a medida é
/// a casa do tabuleiro.
class PawnArt {
  const PawnArt(this.style, this.color, this.palette);

  final BoardStyle style;
  final PlayerColor color;
  final LudoPalette palette;

  /// Largura do peão, em casas.
  static const width = 0.98;

  void paint(Canvas canvas, {required double cell, bool lifted = false}) {
    // Sempre desenhado no mesmo tamanho e ampliado, porque alguns temas usam
    // traços de espessura fixa.
    const w = 26.0;
    final pawn = style.pawn(
      color: color,
      width: w,
      palette: palette,
      lifted: lifted,
      selectable: false,
    ) as CustomPaint;
    const size = Size(w, w * BoardStyle.pawnAspect);
    canvas
      ..save()
      ..scale(width * cell / w)
      ..translate(-w / 2, -size.height * (BoardStyle.pawnFoot - 0.04));
    for (final painter in [pawn.painter, pawn.foregroundPainter]) {
      if (painter == null) continue;
      canvas.save();
      painter.paint(canvas, size);
      canvas.restore();
    }
    canvas.restore();
  }
}

/// Quem foi capturado: como é desenhado e o lugar dele na base.
typedef CaptureVictim = ({PawnArt art, Offset home});

/// A cena de uma captura no tabuleiro, do ataque até a peça capturada chegar
/// à base e quem capturou ocupar a casa. Posições em casas, já com o giro.
class CaptureScene extends CustomPainter {
  CaptureScene({
    required this.attacker,
    required this.victims,
    required this.approach,
    required this.time,
    required this.ground,
    required this.cell,
    required this.flat,
    required this.homeScale,
  });

  final PawnArt attacker;

  final List<CaptureVictim> victims;

  /// Casas de quem captura, da que ele ataca até a do alvo.
  final List<Offset> approach;

  /// Instante da cena (ver [CaptureTiming]).
  final double time;

  /// O pé de uma peça na tela, em pixels.
  final Offset Function(Offset place) ground;
  final double cell;

  /// Tabuleiro visto de cima.
  final bool flat;

  /// Tamanho das peças na base.
  final double homeScale;

  late Canvas _canvas;

  Offset get _from => approach.first;
  Offset get _target => approach.last;
  Offset get _home => victims.first.home;

  /// Altura da cabeça e do meio do corpo, em casas.
  double get _head => flat ? 1.6 : 1.45;
  static const _middle = 0.6;

  /// Para que lado da tela é o ataque (1: direita).
  late final double _side = _pt(_target).dx < _pt(_from).dx - 0.05 ? -1 : 1;

  /// Para que lado da tela fica a base da vítima.
  late final double _homeSide = _pt(_home).dx > _pt(_target).dx ? 1 : -1;

  /// Ponto na tela, em casas; [z] é a altura.
  Offset _pt(Offset place, [double z = 0]) =>
      ground(place) / cell - Offset(0, flat ? z : z * 0.9);

  /// Um ponto no caminho do ataque (0: de onde sai; 1: o alvo).
  Offset _along(double k) => Offset.lerp(_from, _target, k)!;

  @override
  void paint(Canvas canvas, Size size) {
    _canvas = canvas;
    canvas.save();
    canvas.scale(cell);
    final t = time;
    final release = _pin(t);
    // Duas cores na mesma casa: a primeira faz a cena, as outras são
    // jogadas para a base junto com ela.
    for (var i = 1; i < victims.length; i++) {
      if (t < release) {
        _victim(_target, i: i, dx: 0.3 * i);
      } else {
        _toss(t, release, release + 0.7, i: i);
      }
    }
    canvas.restore();
  }

  // ---------------------------------------------------------------------
  // Peças

  /// Desenha uma peça com o pé em [place], na altura [z].
  void _piece(
    PawnArt art,
    Offset place, {
    double z = 0,
    double scale = 1,
    double sx = 1,
    double sy = 1,
    double turn = 0,
    double dx = 0,
  }) {
    final at = _pt(place, z) + Offset(dx, 0);
    final canvas = _canvas
      ..save()
      ..translate(at.dx, at.dy);
    if (turn != 0) {
      // Gira em volta do meio do corpo.
      final middle = 0.75 * scale;
      canvas
        ..translate(0, -middle)
        ..rotate(turn)
        ..translate(0, middle);
    }
    canvas.scale(scale * sx, scale * sy);
    art.paint(canvas, cell: 1, lifted: z > 0.05);
    canvas.restore();
  }

  void _me(
    Offset place, {
    double z = 0,
    double sx = 1,
    double sy = 1,
    double turn = 0,
  }) =>
      _piece(attacker, place, z: z, sx: sx * _side, sy: sy, turn: turn * _side);

  void _victim(
    Offset place, {
    int i = 0,
    double z = 0,
    double scale = 1,
    double turn = 0,
    double dx = 0,
  }) {
    final breath = math.sin((time + 1) * 5);
    _piece(
      victims[i].art,
      place,
      z: z,
      scale: scale,
      sx: 1 - 0.015 * breath,
      sy: 1 + 0.025 * breath,
      turn: turn,
      dx: dx,
    );
  }

  /// A vítima na casa dela, tremendo a partir de [from].
  void _shaking(double t, double from) =>
      _victim(_target, turn: t > from ? math.sin(t * 45) * 0.05 : 0);

  /// Quem está mais embaixo na tela é desenhado por cima.
  void _inOrder(VoidCallback me, VoidCallback victim) {
    if (_pt(_from).dy > _pt(_target).dy - 0.05) {
      victim();
      me();
    } else {
      me();
      victim();
    }
  }

  /// A vítima tonta na base, desde o instante [since].
  void _atHome(double t, double since) {
    final l = t - since;
    _victim(
      _home,
      scale: homeScale,
      turn: math.sin(l * 7) * 0.12 * math.exp(-l * 0.6),
    );
    _dizzy(_canvas, _pt(_home) - Offset(0, _head * homeScale), l);
  }

  /// A vítima voa girando até a base, entre [from] e [to].
  void _toss(double t, double from, double to, {int i = 0}) {
    final home = victims[i].home;
    final p = _p(t, from, to);
    if (p >= 1) {
      _victim(home, i: i, scale: homeScale);
      return;
    }
    _victim(
      Offset.lerp(_target, home, p)!,
      i: i,
      z: math.sin(p * math.pi) * 2,
      scale: _mix(1, homeScale, p),
      turn: _homeSide * p * math.pi * 4,
    );
  }

  // ---------------------------------------------------------------------
  // Efeitos

  void _dot(Offset at, double radius, Color color, [double alpha = 1]) =>
      _canvas.drawCircle(
        at,
        math.max(0, radius),
        Paint()..color = color.withValues(alpha: alpha.clamp(0.0, 1.0)),
      );

  static void _star(
    Canvas canvas,
    Offset at,
    double radius,
    Color color, [
    double turn = 0,
    double alpha = 1,
  ]) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isOdd ? radius * 0.45 : radius;
      final a = turn - math.pi / 2 + i * math.pi / 5;
      final p = at + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path..close(),
      Paint()..color = color.withValues(alpha: alpha.clamp(0.0, 1.0)),
    );
  }

  /// Estrelinhas girando em volta da cabeça ([at], em casas).
  static void _dizzy(Canvas canvas, Offset at, double t, [double alpha = 1]) {
    for (var i = 0; i < 3; i++) {
      final a = t * 5 + i * 2.1;
      _star(
        canvas,
        at + Offset(math.cos(a) * 0.5, math.sin(a) * 0.15),
        0.12,
        const Color(0xFFFFC21F),
        a,
        alpha,
      );
    }
  }

  /// Nuvem com estrelas em volta de uma peça.
  void _poof(Offset place, double p, List<Color> colors, [double size = 1]) {
    if (p <= 0 || p >= 1) return;
    final center = _pt(place) - const Offset(0, _middle);
    final out = _out(p);
    for (var i = 0; i < 16; i++) {
      final a = i * 2.4;
      final d = out * (0.5 + _random(i) * 0.75) * size;
      _dot(
        center + Offset(math.cos(a) * d, math.sin(a) * d * 0.8 - p * 0.35),
        (0.2 + 0.24 * _random(i + 9)) * (1 - p * 0.45) * size,
        colors[i % colors.length],
        (1 - p) * 0.95,
      );
    }
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + 0.3;
      final d = out * 1.5 * size;
      _star(
        _canvas,
        center + Offset(math.cos(a), math.sin(a)) * d,
        0.15,
        const Color(0xFFFFD23F),
        p * 4,
        1 - p,
      );
    }
  }

  static const _dust = [Color(0xFFFFFFFF), Color(0xFFDDE6FF)];

  // ---------------------------------------------------------------------
  // A cena

  /// O peão pula em cima da peça e a empurra. Devolve quando ela sai voando.
  double _pin(double t) {
    const hit = 2.15;
    const land = 2.95;
    _inOrder(
      () {
        if (t < hit) {
          final crouch = math.sin(_p(t, 1.55, 1.8) * math.pi);
          final p = _p(t, 1.8, hit);
          _me(
            _along(0.6 * _ease(p) - 0.12 * crouch),
            z: math.sin(p * math.pi * 0.8) * 1.1,
            sy: 1 - crouch * 0.28,
            sx: 1 + crouch * 0.2,
            turn: p * 0.45,
          );
        } else {
          final p = _p(t, hit, hit + 0.3);
          final l = math.sin(_p(t, hit + 0.3, hit + 0.5) * math.pi);
          _me(
            _along(0.6 + 0.4 * p),
            z: (1 - p) * 0.65,
            turn: 0.45 * (1 - p),
            sy: 1 - l * 0.2,
            sx: 1 + l * 0.15,
          );
        }
      },
      () {
        if (t < hit) _shaking(t, 1.6);
      },
    );
    if (t >= hit && t < land) _toss(t, hit, land);
    _poof(_target, _p(t, hit, hit + 0.45), const [
      Color(0xFFFFFFFF),
      Color(0xFFFFE79A),
    ], 0.6);
    if (t >= land) {
      _atHome(t, land);
      _poof(_home, _p(t, land, land + 0.4), _dust, 0.8);
    }
    return hit;
  }

  @override
  bool shouldRepaint(CaptureScene old) => true;
}

/// As estrelinhas em volta das peças que acabaram de voltar para a base.
class DizzyPainter extends CustomPainter {
  const DizzyPainter({
    required this.heads,
    required this.cell,
    required this.time,
    required this.alpha,
  });

  /// Onde ficam as cabeças, em pixels.
  final List<Offset> heads;
  final double cell;

  /// Em segundos.
  final double time;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(cell);
    for (final head in heads) {
      CaptureScene._dizzy(canvas, head / cell, time, alpha);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DizzyPainter old) => true;
}

/// Quanto de [t] passou entre [a] e [b], de 0 a 1.
double _p(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);
double _mix(double a, double b, double p) => a + (b - a) * p;
double _ease(double p) => p * p * (3 - 2 * p);
double _out(double p) => 1 - (1 - p) * (1 - p) * (1 - p);

/// Números espalhados, sempre os mesmos para cada [i].
double _random(int i) {
  final x = math.sin(i * 127.1 + 3.7) * 43758.5;
  return x - x.floorToDouble();
}
