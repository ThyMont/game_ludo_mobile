import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// O rastro que a peça deixa ao andar, em cada estilo.
enum TrailKind {
  /// Sem rastro (Clássico).
  none,

  /// Faixa de luz que acompanha a peça e apaga logo atrás (Neon).
  light,

  /// Pegadas alternadas, esquerda e direita, em cada casa (Madeira).
  footprints,

  /// Folhas de outono caindo em cada casa (Madeira, opção).
  leaves,

  /// Confeitos espalhados em cada casa, que vão sumindo (Doce).
  sprinkles;

  /// Quanto tempo uma marca fica na tela.
  Duration get lifetime => switch (this) {
    none => Duration.zero,
    light => const Duration(milliseconds: 600),
    footprints => const Duration(milliseconds: 1500),
    leaves => const Duration(milliseconds: 1500),
    sprinkles => const Duration(milliseconds: 1200),
  };

  /// A marca nasce a cada quadro (faixa contínua) e não só no pouso.
  bool get continuous => this == light;
}

/// Uma marca do rastro. Posições em casas, no plano do tabuleiro.
class TrailMark {
  TrailMark({
    required this.at,
    required this.color,
    required this.born,
    this.heading = Offset.zero,
    this.seed = 0,
    this.chain = 0,
  });

  final Offset at;
  final Color color;

  /// Momento em que nasceu, no relógio do rastro.
  final Duration born;

  /// Direção do movimento (vetor unitário), para virar as pegadas.
  final Offset heading;

  /// Número da marca no movimento: alterna o pé e varia as folhas e os
  /// confeitos.
  final int seed;

  /// Marcas da faixa de luz com o mesmo [chain] são ligadas entre si.
  final int chain;

  /// Idade de 0 (nasceu agora) a 1 (vai sumir).
  double age(Duration now, TrailKind kind) =>
      ((now - born).inMicroseconds / kind.lifetime.inMicroseconds).clamp(
        0.0,
        1.0,
      );
}

/// Desenha as marcas vivas. [cell] é o lado de uma casa em pixels; [down] é
/// a direção "para baixo" da tela no plano do tabuleiro (as folhas caem
/// para lá, mesmo com o tabuleiro girado).
void paintTrail(
  Canvas canvas,
  double cell,
  TrailKind kind,
  List<TrailMark> marks,
  Duration now, {
  Offset down = const Offset(0, 1),
}) {
  switch (kind) {
    case TrailKind.none:
      return;
    case TrailKind.light:
      _paintLight(canvas, cell, marks, now);
    case TrailKind.footprints:
      for (final m in marks) {
        _paintFootprint(canvas, cell, m, m.age(now, kind));
      }
    case TrailKind.leaves:
      for (final m in marks) {
        _paintLeaves(canvas, cell, m, m.age(now, kind), down);
      }
    case TrailKind.sprinkles:
      for (final m in marks) {
        _paintSprinkles(canvas, cell, m, m.age(now, kind));
      }
  }
}

void _paintLight(
  Canvas canvas,
  double cell,
  List<TrailMark> marks,
  Duration now,
) {
  for (var i = 1; i < marks.length; i++) {
    final a = marks[i - 1];
    final b = marks[i];
    if (a.chain != b.chain) continue;
    final fade = 1 - b.age(now, TrailKind.light);
    if (fade <= 0) continue;
    final p1 = a.at * cell;
    final p2 = b.at * cell;
    // Brilho largo e borrado por baixo, miolo claro por cima.
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = b.color.withValues(alpha: 0.7 * fade)
        ..strokeWidth = cell * 0.6 * fade
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.14),
    );
    canvas.drawLine(
      p1,
      p2,
      Paint()
        ..color = Color.lerp(
          b.color,
          Colors.white,
          0.55,
        )!.withValues(alpha: 0.9 * fade)
        ..strokeWidth = cell * 0.2 * fade
        ..strokeCap = StrokeCap.round,
    );
  }
}

/// Some no fim da vida: inteiro até [hold], depois apaga.
double _fadeOut(double age, [double hold = 0.55]) =>
    age < hold ? 1 : 1 - (age - hold) / (1 - hold);

void _paintFootprint(Canvas canvas, double cell, TrailMark m, double age) {
  final alpha = _fadeOut(age) * 0.55;
  if (alpha <= 0) return;
  final heading = m.heading == Offset.zero ? const Offset(0, -1) : m.heading;
  final angle = math.atan2(heading.dy, heading.dx) + math.pi / 2;
  final left = m.seed.isEven;
  // Pé esquerdo e direito, um pouco para cada lado da linha da casa.
  final side = Offset(-heading.dy, heading.dx) * (left ? -0.13 : 0.13);
  final ink = Color.lerp(m.color, const Color(0xFF2B1709), 0.55)!;
  final paint = Paint()..color = ink.withValues(alpha: alpha);
  canvas.save();
  canvas.translate((m.at.dx + side.dx) * cell, (m.at.dy + side.dy) * cell);
  canvas.rotate(angle + (left ? -0.12 : 0.12));
  canvas.scale(cell / 72);
  // Sola, calcanhar e três dedinhos.
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(0, -6), width: 17, height: 24),
    paint,
  );
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(0, 16), width: 13, height: 14),
    paint,
  );
  for (final (dx, dy, r) in [
    (-6.5, -22.0, 3.4),
    (0.0, -24.5, 3.8),
    (6.5, -22.0, 3.4),
  ]) {
    canvas.drawCircle(Offset(left ? -dx : dx, dy), r, paint);
  }
  canvas.restore();
}

const _leafColors = [
  Color(0xFFD9822B),
  Color(0xFFB5432A),
  Color(0xFFE3B23C),
  Color(0xFF8A9A3A),
];

void _paintLeaves(
  Canvas canvas,
  double cell,
  TrailMark m,
  double age,
  Offset down,
) {
  final alpha = _fadeOut(age, 0.6);
  if (alpha <= 0) return;
  final rnd = math.Random(m.seed * 7919 + 13);
  final across = Offset(-down.dy, down.dx);
  for (var k = 0; k < 2; k++) {
    final start = across * (rnd.nextDouble() - 0.5) * 0.9;
    final sway = math.sin(age * math.pi * 2.2 + k * 2) * 0.22;
    final fall = -0.55 + 1.25 * Curves.easeIn.transform(age);
    final at = m.at + start + down * fall + across * sway;
    final color = _leafColors[(m.seed + k) % _leafColors.length];
    canvas.save();
    canvas.translate(at.dx * cell, at.dy * cell);
    canvas.rotate(rnd.nextDouble() * math.pi * 2 + sway * 3);
    canvas.scale(cell / 85 * (0.8 + 0.3 * rnd.nextDouble()));
    final leaf = Path()
      ..moveTo(0, -22)
      ..quadraticBezierTo(17, -8, 0, 22)
      ..quadraticBezierTo(-17, -8, 0, -22)
      ..close();
    canvas.drawPath(leaf, Paint()..color = color.withValues(alpha: alpha));
    canvas.drawLine(
      const Offset(0, -16),
      const Offset(0, 26),
      Paint()
        ..color = Color.lerp(
          color,
          Colors.black,
          0.35,
        )!.withValues(alpha: alpha * 0.8)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }
}

const _sprinkleColors = [
  Color(0xFFFF6F91),
  Color(0xFF4CC98A),
  Color(0xFFFFC44D),
  Color(0xFF5AA8FF),
  Color(0xFFFFFFFF),
  Color(0xFFB98CFF),
];

void _paintSprinkles(Canvas canvas, double cell, TrailMark m, double age) {
  // Estouram rápido, ficam um tempo e encolhem até sumir.
  final pop = Curves.easeOutBack.transform((age / 0.18).clamp(0.0, 1.0));
  final shrink = age < 0.45 ? 1.0 : 1 - (age - 0.45) / 0.55;
  final scale = pop * shrink;
  if (scale <= 0) return;
  final rnd = math.Random(m.seed * 104729 + 7);
  for (var k = 0; k < 7; k++) {
    final angle = rnd.nextDouble() * math.pi * 2;
    final dist = 0.28 + 0.22 * rnd.nextDouble();
    final at = m.at + Offset(math.cos(angle), math.sin(angle)) * dist;
    final color = _sprinkleColors[rnd.nextInt(_sprinkleColors.length)];
    canvas.save();
    canvas.translate(at.dx * cell, at.dy * cell);
    canvas.rotate(rnd.nextDouble() * math.pi);
    final len = cell * 0.17 * scale;
    final paint = Paint()
      ..color = color.withValues(alpha: shrink.clamp(0.0, 1.0))
      ..strokeWidth = cell * 0.07 * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-len / 2, 0), Offset(len / 2, 0), paint);
    canvas.restore();
  }
}
