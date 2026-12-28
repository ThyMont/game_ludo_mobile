import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../style/pawn_painter.dart';
import 'figures.dart';
import 'piece_art.dart';

/// Tempos da captura de cada personagem.
///
/// As cenas são desenhadas num relógio próprio, em segundos. A partida só
/// mostra o trecho entre [from] e [to], esticado ou encolhido para caber em
/// [duration].
enum CaptureTiming {
  pin(1.55, 2.15, 3.1, 1400),
  frog(1.2, 1.5, 3.72, 2300),
  dragon(1.6, 2, 3.75, 2100),
  wizard(1.6, 2.5, 3.85, 2000),
  astronaut(1.6, 2, 3.6, 2100),
  ninja(1.6, 1.75, 3.45, 1900),
  alien(1, 1.65, 5.2, 2700),
  robot(1.6, 2.05, 4, 2300),
  octopus(1.6, 2.45, 3.55, 2000);

  const CaptureTiming(this.from, this.hit, this.to, this._ms);

  factory CaptureTiming.of(PieceCharacter character) =>
      values.byName(character.name);

  final double from;

  /// Quando a peça é atingida (som e vibração).
  final double hit;
  final double to;
  final int _ms;

  Duration get duration => Duration(milliseconds: _ms);

  /// O instante da cena em [progress] (0 a 1).
  double at(double progress) => from + (to - from) * progress;

  /// Em que ponto (0 a 1) a peça é atingida.
  double get hitProgress => (hit - from) / (to - from);

  /// Quantas casas antes do alvo a cena começa. O sapo ataca de longe.
  int get reach => this == frog ? 2 : 1;
}

/// Quem foi capturado: como é desenhado e o lugar dele na base.
typedef CaptureVictim = ({PieceArt art, Offset home});

/// A cena de uma captura no tabuleiro, do ataque até a peça capturada chegar
/// à base e quem capturou ocupar a casa. Posições em casas, já com o giro.
class CaptureScene extends CustomPainter {
  CaptureScene({
    required this.character,
    required this.attacker,
    required this.accent,
    required this.victims,
    required this.approach,
    required this.time,
    required this.ground,
    required this.cell,
    required this.flat,
    required this.homeScale,
    required this.ratio,
  });

  final PieceCharacter character;
  final PieceArt attacker;

  /// Cor de quem captura.
  final Color accent;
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
  final double ratio;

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
    final release = switch (character) {
      PieceCharacter.pin => _pin(t),
      PieceCharacter.frog => _frog(t),
      PieceCharacter.dragon => _dragon(t),
      PieceCharacter.wizard => _wizard(t),
      PieceCharacter.astronaut => _astronaut(t),
      PieceCharacter.ninja => _ninja(t),
      PieceCharacter.alien => _alien(t),
      PieceCharacter.robot => _robot(t),
      PieceCharacter.octopus => _octopus(t),
    };
    // Duas cores na mesma casa: a primeira faz a cena, as outras são
    // jogadas para a base junto com ela.
    for (var i = 1; i < victims.length; i++) {
      if (t < release) {
        if (character != PieceCharacter.frog || t < 1.62) {
          _victim(_target, i: i, dx: 0.3 * i);
        }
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
    PieceArt art,
    Offset place, {
    double z = 0,
    double scale = 1,
    double sx = 1,
    double sy = 1,
    double turn = 0,
    double alpha = 1,
    double toast = 0,
    double dx = 0,
    Figure? pose,
  }) {
    if (scale <= 0.01 || alpha <= 0.01) return;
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
    final layer = alpha < 1 || toast > 0;
    if (layer) {
      final paint = Paint()..color = Color.fromRGBO(0, 0, 0, alpha);
      if (toast > 0) paint.colorFilter = _toasted(toast);
      canvas.saveLayer(const Rect.fromLTRB(-1.4, -2.4, 1.4, 0.7), paint);
    }
    art.paint(
      canvas,
      cell: 1,
      flat: flat,
      ratio: cell * ratio,
      pose: pose,
      lifted: z > 0.05,
    );
    if (layer) canvas.restore();
    canvas.restore();
  }

  /// Escurece e tira a cor, como se tivesse passado pelo fogo.
  static ColorFilter _toasted(double k) {
    final light = 1 - 0.66 * k;
    final s = 1 - 0.55 * k;
    double m(double weight, bool own) =>
        light * (weight * (1 - s) + (own ? s : 0));
    const r = 0.213, g = 0.715, b = 0.072;
    return ColorFilter.matrix([
      m(r, true), m(g, false), m(b, false), 0, 0, //
      m(r, false), m(g, true), m(b, false), 0, 0, //
      m(r, false), m(g, false), m(b, true), 0, 0, //
      0, 0, 0, 1, 0,
    ]);
  }

  void _me(
    Offset place, {
    double z = 0,
    double scale = 1,
    double sx = 1,
    double sy = 1,
    double turn = 0,
    double dx = 0,
    double alpha = 1,
    Figure? pose,
  }) => _piece(
    attacker,
    place,
    z: z,
    scale: scale,
    sx: sx * _side,
    sy: sy,
    turn: turn * _side,
    dx: dx * _side,
    alpha: alpha,
    pose: pose,
  );

  void _victim(
    Offset place, {
    int i = 0,
    double z = 0,
    double scale = 1,
    double sx = 1,
    double turn = 0,
    double dx = 0,
    double alpha = 1,
    double toast = 0,
  }) {
    final breath = math.sin((time + 1) * 5);
    _piece(
      victims[i].art,
      place,
      z: z,
      scale: scale,
      sx: sx * (1 - 0.015 * breath),
      sy: 1 + 0.025 * breath,
      turn: turn,
      dx: dx,
      alpha: alpha,
      toast: toast,
    );
  }

  /// A vítima na casa dela, tremendo entre [from] e [to].
  void _shaking(double t, double from, [double to = 9, double toast = 0]) =>
      _victim(
        _target,
        turn: t > from && t < to ? math.sin(t * 45) * 0.05 : 0,
        toast: toast,
      );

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

  /// Quem captura pula até a casa do alvo, a partir de [start].
  void _arrive(double t, double start, [double step = 0.38]) {
    final p = (t - start) / step;
    final last = approach.length - 1;
    if (p >= last) {
      final after = t - (start + step * last);
      final squash = after < 0.18 ? math.sin(after / 0.18 * math.pi) * 0.12 : 0;
      _me(_target, sy: 1.0 - squash, sx: 1.0 + squash);
      return;
    }
    final i = p.floor().clamp(0, last - 1);
    final k = (p - i).clamp(0.0, 1.0);
    final hop = math.sin(k * math.pi);
    _me(
      Offset.lerp(approach[i], approach[i + 1], _ease(k))!,
      z: hop * 0.6,
      sy: 1 + 0.08 * hop,
    );
  }

  /// A vítima tonta na base, desde o instante [since].
  void _atHome(double t, double since, {double toast = 0}) {
    final l = t - since;
    _victim(
      _home,
      scale: homeScale,
      turn: math.sin(l * 7) * 0.12 * math.exp(-l * 0.6),
      toast: toast,
    );
    _dizzy(_canvas, _pt(_home) - Offset(0, _head * homeScale), l);
  }

  /// A vítima voa girando até a base, entre [from] e [to].
  void _toss(
    double t,
    double from,
    double to, {
    int i = 0,
    double height = 2,
    double z = 0,
    double small = 1,
    double dx = 0,
  }) {
    final home = victims[i].home;
    final p = _p(t, from, to);
    if (p >= 1) {
      _victim(home, i: i, scale: homeScale);
      return;
    }
    _victim(
      Offset.lerp(_target, home, p)!,
      i: i,
      z: z * (1 - p) + math.sin(p * math.pi) * height,
      scale: _mix(small, 1, _p(p, 0, 0.45)) * _mix(1, homeScale, p),
      turn: _homeSide * p * math.pi * 4,
      dx: dx * (1 - p),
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

  void _smoke(double t, Offset at, int count, double alpha) {
    for (var i = 0; i < count; i++) {
      final q = (t * 1.4 + i / count) % 1;
      _dot(
        at +
            Offset(
              (_random(i) - 0.5) * 0.5 + math.sin(q * 5 + i) * 0.12,
              -q * 0.9,
            ),
        0.1 + 0.17 * q,
        const Color(0xFF6B6577),
        (1 - q) * 0.55 * alpha,
      );
    }
  }

  static const _dust = [Color(0xFFFFFFFF), Color(0xFFDDE6FF)];

  // ---------------------------------------------------------------------
  // Cenas. Cada uma devolve quando solta a vítima.

  /// Peão: pula em cima e empurra.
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

  /// Sapo: puxa com a língua, engole e cospe na base.
  double _frog(double t) {
    const spit = 2.64;
    const land = 3.4;
    final go = _ease(_p(t, 1.36, 1.5));
    final back = _ease(_p(t, 1.62, 1.82));
    final reach = go * (1 - back);
    final mouth = _pt(_from) + Offset(0.05 * _side, -0.66);

    void frog() {
      if (t >= 2.95) {
        _arrive(t, 2.95, approach.length > 2 ? 0.36 : 0.45);
        return;
      }
      final p = math.sin(_p(t, 1.2, 1.36) * math.pi);
      if (t < 1.84) {
        _me(_from, pose: Figure.frogOpen, sy: 1 - 0.16 * p, sx: 1.02 + 0.1 * p);
      } else if (t < 2.62) {
        final q = math.sin((t - 1.84) * 17);
        _me(
          _from,
          pose: Figure.frogPuffed,
          scale: 1.1,
          sy: 1 + 0.08 * q,
          sx: 1.05 - 0.07 * q,
        );
      } else {
        final s = math.sin(_p(t, 2.62, 2.9) * math.pi);
        _me(
          _from,
          pose: Figure.frogOpen,
          // Vira para o lado da base antes de cuspir.
          sx: _side * _homeSide * (1 + 0.1 * s),
          sy: 1 - 0.12 * s,
        );
      }
    }

    void victim() {
      if (t < 1.62) {
        _victim(
          _target,
          turn: t > 1.5 ? math.sin(t * 60) * 0.09 : 0,
          sx: t > 1.5 ? 1.08 : 1,
        );
      } else if (t < 1.82) {
        _victim(
          Offset.lerp(_target, _from, back)!,
          z: 0.45 * back,
          scale: 1 - 0.8 * back,
          turn: -_side * back * 1.2,
        );
      }
    }

    _inOrder(frog, victim);
    if (reach > 0) {
      final target = _pt(_target) - const Offset(0, 0.55);
      final tip =
          Offset.lerp(mouth, target, reach)! -
          Offset(0, math.sin(reach * math.pi) * 0.12);
      final path = Path()
        ..moveTo(mouth.dx, mouth.dy)
        ..quadraticBezierTo(
          (mouth.dx + tip.dx) / 2,
          (mouth.dy + tip.dy) / 2 + 0.12 * (1 - reach),
          tip.dx,
          tip.dy,
        );
      const edge = Color(0xFFD94A66);
      const tongue = Color(0xFFFF6F86);
      for (final (w, c) in const [(0.24, edge), (0.17, tongue)]) {
        _canvas.drawPath(
          path,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w,
        );
      }
      _dot(tip, 0.22, edge);
      _dot(tip, 0.185, tongue);
    }
    if (t > 1.9 && t < 2.6) {
      for (var i = 0; i < 3; i++) {
        final p = ((t - 1.9) * 1.7 + i / 3) % 1;
        _star(
          _canvas,
          _pt(_from) + Offset((i - 1) * 0.7, -_head - p * 0.5),
          0.12,
          const Color(0xFFFFD23F),
          p * 3,
          1 - p,
        );
      }
    }
    if (t >= spit && t < land) {
      final p = _p(t, spit, land);
      final place = Offset.lerp(_from, _home, p)!;
      final z = 0.5 * (1 - p) + math.sin(p * math.pi) * 1.9;
      _victim(
        place,
        z: z,
        turn: _homeSide * p * math.pi * 4,
        scale: _mix(0.3, 1, _p(p, 0, 0.42)) * _mix(1, homeScale, p),
      );
      for (var i = 0; i < 5; i++) {
        _dot(
          _pt(place, z) +
              Offset(
                -_homeSide * (_random(i) - 0.2) * 0.8,
                -0.6 + (_random(i + 4) - 0.5) * 0.7,
              ),
          0.075,
          const Color(0xFFBDEBFF),
          (1 - p) * 0.75,
        );
      }
    }
    if (t >= land) {
      _atHome(t, land);
      _poof(_home, _p(t, land, land + 0.4), _dust, 0.8);
    }
    return spit;
  }

  /// Dragãozinho: sopra fogo; a peça corre tostada para a base.
  double _dragon(double t) {
    const run = 2.95;
    const land = 3.7;
    final toast = _p(t, 2.05, 2.6);
    _inOrder(
      () {
        if (t >= 3) return _arrive(t, 3);
        final inhale =
            math.sin(_p(t, 1.6, 2.1) * math.pi / 2) * (1 - _p(t, 1.9, 2.05));
        final blow = _p(t, 1.9, 2) * (1 - _p(t, 2.55, 2.7));
        _me(
          _from,
          pose: blow > 0 ? Figure.dragonFire : null,
          scale: 1 + 0.14 * inhale,
          turn:
              -0.12 * inhale +
              0.14 * blow +
              (blow > 0 ? math.sin(t * 50) * 0.015 : 0),
        );
      },
      () {
        if (t < run) _shaking(t, 1.9, run, toast);
      },
    );
    if (t > 1.9 && t < 2.8) {
      final mouth = _pt(_from) + Offset(0.12 * _side, -0.75);
      final end = _pt(_target) + Offset(0.25 * _side, -0.6);
      for (var i = 0; i < 34; i++) {
        final q = (t * 3.2 + i / 34) % 1;
        final born = t - q / 3.2;
        if (born < 1.9 || born > 2.5) continue;
        final heat = math.min(3, (q * 3 + _random(i) * 1.2).floor());
        _dot(
          Offset.lerp(mouth, end, q)! +
              Offset(
                (_random(i) - 0.5) * 0.3 * q,
                (_random(i + 3) - 0.5) * 1.1 * q,
              ),
          0.08 + 0.27 * q,
          const [
            Color(0xFFFFF2A0),
            Color(0xFFFFC83D),
            Color(0xFFFF8A2B),
            Color(0xFFF2502B),
          ][heat],
          (1 - q * q) * 0.92,
        );
      }
    }
    if (t > 2.5 && t < run) {
      _smoke(t, _pt(_target) - const Offset(0, 1), 7, 1);
    }
    if (t >= run && t < land) {
      final p = _p(t, run, land);
      final place = Offset.lerp(_target, _home, p)!;
      final z = math.sin(p * math.pi * 2).abs() * (1.5 - p * 0.7);
      _victim(
        place,
        z: z,
        turn: math.sin(p * math.pi * 4) * 0.2,
        scale: _mix(1, homeScale, p),
        toast: toast,
      );
      _smoke(t, _pt(place, z) - const Offset(0, 0.9), 8, 1);
    }
    if (t >= land) {
      _atHome(t, land, toast: toast);
      _smoke(t, _pt(_home) - const Offset(0, 1.1), 6, 1);
    }
    return run;
  }

  /// Maguinho: um feitiço faz a peça sumir e reaparecer na base.
  double _wizard(double t) {
    const vanish = 2.55;
    const magic = [
      Color(0xFFC9A7FF),
      Color(0xFFA67BF0),
      Color(0xFFE9DBFF),
      Color(0xFF8DE8FF),
    ];
    final scale = flat ? 1.0 : 0.9;
    final tip =
        _pt(_from) + Offset(0.47 * _side * scale, (flat ? -1.3 : -1.3) * scale);
    _inOrder(
      () {
        if (t >= 3.4) return _arrive(t, 3.4);
        final p = math.sin(_p(t, 1.7, 2.7) * math.pi);
        _me(
          _from,
          z: p * 0.12,
          turn:
              -0.13 * math.sin(_p(t, 1.65, 2.1) * math.pi) +
              0.17 * math.sin(_p(t, 2.1, 2.6) * math.pi),
          sy: 1 + p * 0.05,
        );
      },
      () {
        if (t < vanish) _shaking(t, 1.7);
      },
    );
    final glow = _p(t, 1.7, 2.1) * (1 - _p(t, 2.4, 2.7));
    if (glow > 0) {
      final radius = 0.75 * glow;
      _canvas.drawCircle(
        tip,
        radius,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xF2FFFFFF), Color(0xBF6EE8FF), Color(0x006EE8FF)],
            stops: [0, 0.35, 1],
          ).createShader(Rect.fromCircle(center: tip, radius: radius)),
      );
    }
    if (t > 2.1 && t < 2.6) {
      final end = _pt(_target) - const Offset(0, _middle);
      for (var i = 0; i < 7; i++) {
        final p = _p(t - i * 0.025, 2.1, 2.45);
        if (p <= 0 || p >= 1) continue;
        _star(
          _canvas,
          Offset.lerp(tip, end, p)! - Offset(0, math.sin(p * math.pi) * 0.7),
          0.2 - 0.02 * i,
          i.isOdd ? const Color(0xFFFFD23F) : const Color(0xFF6EE8FF),
          t * 9 + i,
        );
      }
    }
    _poof(_target, _p(t, 2.45, 3.45), magic);
    if (t > 3.4) _atHome(t, 3.4);
    _poof(_home, _p(t, 3.3, 4.1), magic);
    return vanish;
  }

  /// Astronauta: chama um foguete, que leva a peça.
  double _astronaut(double t) {
    const launch = 2.35;
    const land = 3.2;
    final figures = attacker;

    void flame(Offset place, double z, double turn, double size) {
      final at = _pt(place, z);
      _canvas
        ..save()
        ..translate(at.dx, at.dy - 0.75)
        ..rotate(turn)
        ..translate(0, 0.75);
      for (var i = 0; i < 14; i++) {
        final q = (t * 4 + i / 14) % 1;
        _dot(
          Offset((_random(i) - 0.5) * 0.35, -0.3 + q * 0.95 * size),
          0.17 * (1 - q * 0.6),
          const [Color(0xFFFFF2A0), Color(0xFFFFC83D), Color(0xFFFF8A2B)][i %
              3],
          1 - q,
        );
      }
      _canvas.restore();
    }

    void rocket(
      Offset place, {
      double z = 0,
      double sy = 1,
      double turn = 0,
      double scale = 1,
      double dx = 0,
      double alpha = 1,
    }) => _piece(
      figures,
      place,
      pose: Figure.rocket,
      z: z,
      sy: sy,
      turn: turn,
      scale: 1.12 * scale,
      dx: dx,
      alpha: alpha,
    );

    _inOrder(
      () {
        if (t >= 2.75) return _arrive(t, 2.75);
        _me(_from, z: math.sin(_p(t, 1.6, 2) * math.pi * 2).abs() * 0.22);
      },
      () {
        if (t < 2) _victim(_target);
        if (t >= launch) return;
        final p = _p(t, 1.6, 2);
        final z = (1 - p) * (1 - p) * 5;
        if (p < 1) flame(_target, z, 0, 0.7);
        final q = _p(t, 2.02, launch);
        if (q > 0) flame(_target, 0, 0, q * 0.5);
        rocket(
          _target,
          z: z,
          dx: math.sin(t * 70) * 0.03 * q,
          sy: p < 1 ? 1 : 1 - 0.1 * math.sin(_p(t, 2, 2.15) * math.pi),
        );
      },
    );
    if (t >= launch && t < land) {
      final p = _ease(_p(t, launch, land));
      final place = Offset.lerp(_target, _home, p)!;
      final z = math.sin(p * math.pi) * 3.1;
      final turn =
          _homeSide * math.sin(p * math.pi * 2) * 0.8 * (p < 0.5 ? 1 : 0.35);
      flame(place, z, turn, 1.3);
      rocket(place, z: z, turn: turn);
    }
    const smoke = [Color(0xFFFFFFFF), Color(0xFFE3E7F0), Color(0xFFFFD98A)];
    _poof(_target, _p(t, launch, 2.85), smoke, 0.7);
    if (t >= land) {
      final gone = _p(t, 3.3, 3.45);
      if (gone < 1) rocket(_home, scale: 1 - gone * 0.5, alpha: 1 - gone);
      if (t >= 3.35) _atHome(t, 3.35);
      _poof(_home, _p(t, 3.25, 3.75), smoke, 0.85);
    }
    return launch;
  }

  /// Gato ninja: some, dá quatro golpes e a peça sai rodopiando.
  double _ninja(double t) {
    const spin = 2.55;
    const land = 3.35;
    const smoke = [Color(0xFF5A5470), Color(0xFF8A84A0), Color(0xFFC9C5D8)];
    _inOrder(
      () {
        if (t >= 2.8) return _arrive(t, 2.8);
        if (t < 1.62) return _me(_from);
        if (t < 2.3) return;
        final p = math.sin(_p(t, 2.3, 2.45) * math.pi);
        _me(_from, sy: 1 - 0.14 * p, sx: 1 + 0.1 * p);
      },
      () {
        if (t < spin) _shaking(t, 1.75, 2.3);
      },
    );
    final center = _pt(_target) - const Offset(0, _middle);
    for (var i = 0; i < 4; i++) {
      final start = 1.74 + i * 0.13;
      final p = _p(t, start, start + 0.24);
      if (p <= 0 || p >= 1) continue;
      const length = 1.6;
      final tip = _mix(-length, length, _ease(_p(p, 0, 0.59)));
      final cut = Path()
        ..moveTo(-length, 0)
        ..quadraticBezierTo(tip * 0.4, -0.36, tip, 0)
        ..quadraticBezierTo(tip * 0.4, 0.05, -length, 0);
      final alpha = 1 - p * p;
      _canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(const [-0.6, 0.65, -0.15, 1.5][i])
        ..drawPath(cut, Paint()..color = Colors.white.withValues(alpha: alpha))
        ..drawPath(
          cut,
          Paint()
            ..color = const Color(0xFF5B4BE0).withValues(alpha: alpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.05,
        )
        ..restore();
      final side = i.isOdd ? -1.0 : 1.0;
      _piece(
        attacker,
        _target,
        z: 0.15,
        dx: side * 0.95,
        sx: -side,
        turn: side * 0.2,
        alpha: 0.85 * (1 - p),
      );
    }
    _poof(_from, _p(t, 1.6, 2.05), smoke, 0.75);
    _poof(_from, _p(t, 2.25, 2.65), smoke, 0.6);
    if (t >= spin && t < land) {
      final p = _p(t, spin, land);
      final place = Offset.lerp(_target, _home, p)!;
      final z = math.sin(p * math.pi) * 1.5 + 0.1;
      final c = math.cos(p * math.pi * 9);
      _victim(
        place,
        z: z,
        scale: _mix(1, homeScale, p),
        sx: (c < 0 ? -1 : 1) * math.max(0.18, c.abs()),
        turn: 0.12 * math.sin(p * 20),
      );
      final at = _pt(place, z);
      for (var i = 0; i < 3; i++) {
        _canvas.drawArc(
          Rect.fromCenter(
            center: at - Offset(0, 0.3 + i * 0.4),
            width: 1.24,
            height: 0.32,
          ),
          t * 22 + i * 2,
          3.6,
          false,
          Paint()
            ..color = const Color(0xB3786EC8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.06,
        );
      }
    }
    if (t >= land) {
      _atHome(t, land);
      _poof(_home, _p(t, land, land + 0.4), _dust, 0.7);
    }
    return spin;
  }

  /// Alien: o raio do disco puxa a peça e a deixa na base.
  double _alien(double t) {
    const high = 1.3;
    final go = _ease(_p(t, 1, 1.4));
    final carry = _ease(_p(t, 2.9, 3.55));
    final back = _ease(_p(t, 4.3, 5.1));
    if (t > 5.1) {
      _atHome(t, 4.3);
      final l = math.sin(_p(t, 5.1, 5.35) * math.pi);
      _me(_target, sy: 1 - l * 0.12, sx: 1 + l * 0.1);
      return 2.9;
    }
    final over = Offset.lerp(_along(go), _home, carry)!;
    final place = Offset.lerp(over, _target, back)!;
    final z =
        _mix(_mix(high * go, high + 0.4, carry), 0, back) +
        math.sin(back * math.pi) * 0.8 -
        math.sin(t * 6) * 0.06 * go * (1 - back);
    final beam = math.max(
      _p(t, 1.45, 1.65) * (1 - _p(t, 2.75, 2.9)),
      _p(t, 3.55, 3.7) * (1 - _p(t, 4.15, 4.3)),
    );
    if (t < 1.7) _victim(_target);
    if (t >= 4.3) _atHome(t, 4.3);
    final ship = _pt(place, z);
    final floor = _pt(place).dy;
    paintSoftOval(
      _canvas,
      Rect.fromCenter(center: _pt(place), width: 0.9, height: 0.3),
      Colors.black.withValues(alpha: 0.2),
      0.05,
    );
    if (beam > 0) {
      final top = ship.dy - 0.55;
      final x = ship.dx;
      final cone = Path()
        ..moveTo(x - 0.3, top)
        ..lineTo(x - 0.72, floor)
        ..quadraticBezierTo(x, floor + 0.28, x + 0.72, floor)
        ..lineTo(x + 0.3, top)
        ..close();
      const light = Color(0xFF8CFFCD);
      _canvas.drawPath(
        cone,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              light.withValues(alpha: 0.85 * beam),
              light.withValues(alpha: 0.25 * beam),
            ],
          ).createShader(Rect.fromLTRB(x - 1, top, x + 1, floor)),
      );
      for (var i = 0; i < 3; i++) {
        var p = (t * 1.5 + i / 3) % 1;
        if (t > 3.2) p = 1 - p;
        final w = _mix(0.66, 0.3, p);
        _canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, _mix(floor, top, p)),
            width: w * 2,
            height: w * 0.44,
          ),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.8 * beam)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.05,
        );
      }
    }
    if (t >= 1.7 && t < 2.75) {
      final p = _ease(_p(t, 1.7, 2.7));
      _victim(_target, z: (z + 0.35) * p, scale: _mix(1, 0.2, p), turn: p * 5);
    } else if (t > 3.65 && t < 4.3) {
      final p = _p(t, 3.65, 4.2);
      _victim(
        _home,
        z: (z + 0.35) * (1 - p * p),
        scale: _mix(0.2, homeScale, p),
        turn: (1 - p) * 5,
      );
    }
    _piece(
      attacker,
      place,
      z: z,
      pose: Figure.saucer,
      turn:
          0.22 *
          (_side * math.sin(go * math.pi) +
              _homeSide * math.sin(carry * math.pi) -
              _homeSide * math.sin(back * math.pi)),
    );
    return 2.9;
  }

  /// Robô: a garra levanta a peça e a solta na base.
  double _robot(double t) {
    const lift = 2.2;
    const drop = 3.32;
    final up = flat ? 1.75 : 1.5;
    final top = flat ? 1.45 : 1.3;
    final out = _ease(_p(t, 1.6, 1.9));
    final down = _ease(_p(t, 1.95, 2.1));
    final raise = _ease(_p(t, lift, 2.45));
    final carry = _ease(_p(t, 2.45, 3.15));
    final retract = _ease(_p(t, 3.35, 3.65));
    final place = Offset.lerp(_along(out), _home, carry)!;
    final z =
        _mix(0.7, top + 0.75, out) -
        0.72 * down +
        raise * up -
        _ease(_p(t, 3.15, 3.3)) * up;
    _inOrder(
      () {
        if (t >= 3.65) return _arrive(t, 3.65, 0.35);
        _me(
          _from,
          turn:
              0.05 * math.sin(_p(t, 1.6, lift) * math.pi) -
              0.1 * carry * (1 - retract),
        );
      },
      () {
        if (t < lift) _victim(_target);
      },
    );
    if (t >= lift && t < drop) {
      _victim(
        place,
        z: math.max(0, z - top - 0.03),
        scale: _mix(1, homeScale, carry),
        turn: math.sin(t * 11) * 0.12 * (carry < 1 ? 1 : 0.3),
      );
    }
    if (t >= drop) {
      _atHome(t, drop);
      _poof(_home, _p(t, drop, 3.65), _dust, 0.6);
    }
    if (t < 3.65) {
      const steel = Color(0xFF4C556B);
      final shoulder = _pt(_from, flat ? 0.8 : 0.7);
      final hand = Offset.lerp(_pt(place, z), shoulder, retract)!;
      final wrist = hand - const Offset(0, 0.12);
      final bend = Offset(
        (shoulder.dx + hand.dx) / 2,
        math.min(shoulder.dy, hand.dy) -
            (0.55 + 0.12 * (hand.dx - shoulder.dx).abs()),
      );
      final arm = Path()
        ..moveTo(shoulder.dx, shoulder.dy)
        ..quadraticBezierTo(bend.dx, bend.dy, wrist.dx, wrist.dy);
      for (final (w, c) in const [(0.24, steel), (0.15, Color(0xFFB4BDCE))]) {
        _canvas.drawPath(
          arm,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = w,
        );
      }
      for (var i = 1; i < 9; i++) {
        final q = i / 9;
        _dot(
          shoulder * ((1 - q) * (1 - q)) +
              bend * (2 * q * (1 - q)) +
              wrist * (q * q),
          0.06,
          steel,
        );
      }
      final open = t < drop ? _mix(0.42, 0.24, down) : 0.42;
      for (final side in const [-1.0, 1.0]) {
        _canvas.drawPath(
          Path()
            ..moveTo(hand.dx, hand.dy - 0.1)
            ..quadraticBezierTo(
              hand.dx + side * (open + 0.12),
              hand.dy - 0.02,
              hand.dx + side * open,
              hand.dy + 0.36,
            ),
          Paint()
            ..color = steel
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 0.13,
        );
      }
      _dot(wrist, 0.195, steel);
      _dot(wrist, 0.15, accent);
    }
    return lift;
  }

  /// Polvo pirata: põe a peça no canhão e dispara para a base.
  double _octopus(double t) {
    const boom = 2.45;
    const land = 3.25;
    // O canhão aponta para o lado da base.
    final aim = _homeSide;
    _inOrder(
      () {
        if (t >= 3) return _arrive(t, 3);
        final jump = math.sin(_p(t, 1.6, 1.85) * math.pi);
        final shock = math.sin(_p(t, boom, boom + 0.25) * math.pi);
        _me(_from, z: jump * 0.25, sx: 1 + 0.1 * shock, sy: 1 - 0.16 * shock);
      },
      () {
        final q = _ease(_p(t, 1.6, 1.85));
        if (t < 1.85) {
          _victim(
            _target,
            z: math.sin(_p(t, 1.6, 1.85) * math.pi / 2) * 1.5,
            turn: aim * 0.6 * q,
            dx: aim * 0.3 * q,
          );
        } else if (t < 2.12) {
          final p = _p(t, 1.85, 2.1);
          _victim(
            _target,
            z: _mix(1.5, 0.95, p),
            turn: aim * 0.6,
            dx: aim * 0.3,
            scale: _mix(1, 0.55, p),
            alpha: 1 - _p(t, 2.04, 2.12),
          );
        }
        if (t < 3) {
          final gone = _p(t, 2.8, 3);
          final kick = math.sin(_p(t, boom, boom + 0.3) * math.pi);
          _piece(
            attacker,
            _target,
            pose: Figure.cannon,
            dx: -aim * (0.1 + kick * 0.14),
            scale: 1.15 * q * (1 - gone * 0.4),
            sx: -aim * (1 + 0.08 * kick),
            sy: 1 - 0.14 * kick,
            alpha: 1 - gone,
          );
        }
      },
    );
    final center = _pt(_target);
    if (t > 2.05 && t < boom) {
      final fuse = center + Offset(-aim * 0.5, -0.55);
      _star(
        _canvas,
        fuse,
        0.14 + 0.07 * math.sin(t * 50),
        const Color(0xFFFFC83D),
        t * 12,
      );
      _star(_canvas, fuse, 0.08, Colors.white, -t * 9);
    }
    final p = _p(t, boom, boom + 0.55);
    if (p > 0 && p < 1) {
      for (var i = 0; i < 16; i++) {
        final a = -math.pi * 0.8 + (_random(i) - 0.5) * 1.5;
        final d = _out(p) * (0.5 + _random(i + 5) * 1.1);
        _dot(
          center +
              Offset(aim * (0.7 - math.cos(a) * d), -1.2 + math.sin(a) * d),
          0.16 + 0.22 * p,
          p < 0.25 && i.isOdd
              ? const Color(0xFFFFC83D)
              : const [
                  Color(0xFFE3E1EA),
                  Color(0xFFB9B3C4),
                  Color(0xFF8A8496),
                ][i % 3],
          (1 - p) * 0.95,
        );
      }
    }
    if (t >= boom && t < land) {
      _toss(t, boom, land, z: 1.2, small: 0.6, height: 2.1, dx: aim * 0.6);
    }
    if (t >= land) {
      _atHome(t, land);
      _poof(_home, _p(t, land, 3.7), _dust, 0.8);
    }
    return boom;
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
