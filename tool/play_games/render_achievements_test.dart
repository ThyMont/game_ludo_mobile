// Gera o que o Play Console pede para as conquistas: os 16 ícones, os textos
// nos idiomas da loja (num zip para importar de uma vez) e a capa do
// progresso na nuvem.
// Rodar com: flutter test tool/play_games/render_achievements_test.dart
// Depois: cd build/play_games && zip -j conquistas.zip importar/*
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ludo/achievements/achievements.dart';
import 'package:ludo/engine.dart';
import 'package:ludo/ui/brand/mascot.dart';
import 'package:ludo/ui/colors.dart';
import 'package:ludo/ui/style/pawn_painter.dart';
import 'package:material_ui/material_ui.dart';

import 'texts.dart';

const _s = 512.0;
const _c = Offset(256, 256);
const _gold = Color(0xFFFFC93C);
const _goldDark = Color(0xFFE09A10);
const _ink = Color(0xFF1B1F2A);
final _red = PlayerColor.red.color;
final _green = PlayerColor.green.color;
final _yellow = PlayerColor.yellow.color;
final _blue = PlayerColor.blue.color;

Paint _fill(Color c) => Paint()..color = c;
Paint _line(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Medalha redonda: o Google recorta os cantos, então fora dela é vazio.
void _medal(Canvas canvas, Color color) {
  final hsl = HSLColor.fromColor(color);
  Color shade(double a) =>
      hsl.withLightness((hsl.lightness + a).clamp(0.0, 1.0)).toColor();
  canvas
    ..drawCircle(_c, 250, _fill(shade(-0.16)))
    ..drawCircle(
      _c,
      226,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.5),
          colors: [shade(0.16), color],
        ).createShader(Rect.fromCircle(center: _c, radius: 226)),
    );
}

/// Peão com os pés em [foot] e [height] de altura.
void _pawn(
  Canvas canvas,
  Offset foot,
  double height,
  Color color, {
  double angle = 0,
}) {
  final size = Size(height * 26 / 34, height * 40 / 34);
  canvas
    ..save()
    ..translate(foot.dx, foot.dy)
    ..rotate(angle)
    ..translate(-size.width / 2, -size.height * 36 / 40);
  PawnPainter(color, lifted: false, outline: Colors.white).paint(canvas, size);
  canvas.restore();
}

void _star(Canvas canvas, Offset at, double r, Color color) {
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final p = at + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * 0.48);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  path.close();
  canvas
    ..drawPath(path, _line(Colors.white, r * 0.28))
    ..drawPath(path, _fill(color));
}

void _crown(Canvas canvas, Offset at, double w) {
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(w / 200);
  final path = Path()
    ..moveTo(-90, 60)
    ..lineTo(-104, -46)
    ..lineTo(-48, 0)
    ..lineTo(0, -78)
    ..lineTo(48, 0)
    ..lineTo(104, -46)
    ..lineTo(90, 60)
    ..close();
  canvas
    ..drawPath(path, _line(Colors.white, 18))
    ..drawPath(path, _fill(_gold))
    ..drawRect(const Rect.fromLTRB(-90, 40, 90, 60), _fill(_goldDark));
  for (final (x, y, c) in [
    (-104.0, -50.0, _blue),
    (0.0, -84.0, _red),
    (104.0, -50.0, _green),
  ]) {
    canvas
      ..drawCircle(Offset(x, y), 18, _fill(Colors.white))
      ..drawCircle(Offset(x, y), 12, _fill(c));
  }
  canvas.restore();
}

void _trophy(Canvas canvas, Offset at, double scale) {
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(scale);
  final handles = Path()
    ..addOval(const Rect.fromLTWH(-118, -92, 90, 96))
    ..addOval(const Rect.fromLTWH(28, -92, 90, 96));
  final cup = Path()
    ..moveTo(-80, -110)
    ..lineTo(80, -110)
    ..quadraticBezierTo(80, 26, 14, 40)
    ..lineTo(14, 76)
    ..lineTo(56, 92)
    ..lineTo(56, 116)
    ..lineTo(-56, 116)
    ..lineTo(-56, 92)
    ..lineTo(-14, 76)
    ..lineTo(-14, 40)
    ..quadraticBezierTo(-80, 26, -80, -110)
    ..close();
  canvas
    ..drawPath(handles, _line(Colors.white, 36))
    ..drawPath(cup, _line(Colors.white, 18))
    ..drawPath(handles, _line(_goldDark, 18))
    ..drawPath(cup, _fill(_gold))
    ..drawRect(const Rect.fromLTWH(-56, 92, 112, 24), _fill(_goldDark))
    ..restore();
  _star(canvas, at + Offset(0, -42 * scale), 34 * scale, _red);
}

void _die(Canvas canvas, Offset at, double size, int value, double angle) {
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(angle);
  final box = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset.zero, width: size, height: size),
    Radius.circular(size * 0.2),
  );
  canvas
    ..drawRRect(box.shift(Offset(0, size * 0.06)), _fill(Colors.black26))
    ..drawRRect(box, _fill(Colors.white));
  final d = size * 0.26;
  final spots = [
    if (value.isOdd) Offset.zero,
    if (value > 1) ...[Offset(-d, -d), Offset(d, d)],
    if (value > 3) ...[Offset(d, -d), Offset(-d, d)],
    if (value == 6) ...[Offset(-d, 0), Offset(d, 0)],
  ];
  for (final p in spots) {
    canvas.drawCircle(p, size * 0.09, _fill(_ink));
  }
  canvas.restore();
}

void _stars(Canvas canvas, int n, double y) {
  for (var i = 0; i < n; i++) {
    final x = 256 + (i - (n - 1) / 2) * 62;
    _star(canvas, Offset(x, y - (x - 256).abs() * 0.18), 24, _gold);
  }
}

void _paint(Achievement a, Canvas canvas) {
  switch (a) {
    case Achievement.tutorial:
      _medal(canvas, const Color(0xFF3E8E5A));
      Path page(double side) => Path()
        ..moveTo(256, 300)
        ..quadraticBezierTo(256 + side * 70, 250, 256 + side * 150, 282)
        ..lineTo(256 + side * 150, 408)
        ..quadraticBezierTo(256 + side * 70, 376, 256, 426)
        ..close();
      for (final side in [-1.0, 1.0]) {
        canvas
          ..drawPath(page(side), _fill(Colors.white))
          ..drawPath(page(side), _line(const Color(0xFFB9C2D0), 6));
        for (var i = 0; i < 2; i++) {
          canvas.drawLine(
            Offset(256 + side * 66, 322 + i * 34),
            Offset(256 + side * 120, 324 + i * 34),
            _line(const Color(0xFFB9C2D0), 8),
          );
        }
      }
      _pawn(canvas, const Offset(256, 330), 220, _red);
    case Achievement.firstHome:
      _medal(canvas, const Color(0xFF3F7DE0));
      final house = Path()
        ..moveTo(256, 88)
        ..lineTo(412, 226)
        ..lineTo(376, 226)
        ..lineTo(376, 402)
        ..lineTo(136, 402)
        ..lineTo(136, 226)
        ..lineTo(100, 226)
        ..close();
      canvas
        ..drawPath(house, _line(Colors.white, 22))
        ..drawPath(house, _fill(Colors.white));
      canvas.drawPath(
        Path()
          ..moveTo(256, 88)
          ..lineTo(412, 226)
          ..lineTo(100, 226)
          ..close(),
        _fill(_red),
      );
      _pawn(canvas, const Offset(256, 392), 150, _green);
    case Achievement.firstMatch:
      _medal(canvas, const Color(0xFF7A5AC8));
      canvas.drawLine(
        const Offset(166, 112),
        const Offset(166, 414),
        _line(Colors.white, 20),
      );
      for (var row = 0; row < 4; row++) {
        for (var col = 0; col < 5; col++) {
          double wave(int c) => math.sin(c * 1.1) * 14;
          final x = 176 + col * 44.0;
          final y = 118 + row * 44.0;
          canvas.drawPath(
            Path()
              ..moveTo(x, y + wave(col))
              ..lineTo(x + 45, y + wave(col + 1))
              ..lineTo(x + 45, y + 45 + wave(col + 1))
              ..lineTo(x, y + 45 + wave(col))
              ..close(),
            _fill((row + col).isEven ? _ink : Colors.white),
          );
        }
      }
      _pawn(canvas, const Offset(302, 420), 130, _yellow);
    case Achievement.firstCapture:
      _medal(canvas, const Color(0xFFF08A24));
      _pawn(canvas, const Offset(284, 372), 156, _blue, angle: 1.35);
      _pawn(canvas, const Offset(188, 392), 230, _red);
    case Achievement.firstWin:
      _medal(canvas, const Color(0xFF3E9E6A));
      _trophy(canvas, const Offset(256, 256), 1.25);
    case Achievement.firstOnline:
      _medal(canvas, const Color(0xFF1F9FB8));
      const r = 146.0;
      canvas.drawCircle(_c, r, _fill(const Color(0xFFDDF4FA)));
      final grid = _line(const Color(0xFF1F7F98), 10);
      canvas
        ..drawCircle(_c, r, grid)
        ..drawOval(Rect.fromCenter(center: _c, width: 130, height: r * 2), grid)
        ..drawLine(const Offset(110, 256), const Offset(402, 256), grid)
        ..drawLine(const Offset(130, 184), const Offset(382, 184), grid)
        ..drawLine(const Offset(130, 328), const Offset(382, 328), grid);
      _pawn(canvas, const Offset(166, 402), 170, _red);
      _pawn(canvas, const Offset(346, 402), 170, _blue);
    case Achievement.fullTableWin:
      _medal(canvas, const Color(0xFF4A5AA8));
      _pawn(canvas, const Offset(256, 240), 130, _green);
      _pawn(canvas, const Offset(140, 336), 150, _yellow);
      _pawn(canvas, const Offset(372, 336), 150, _blue);
      _pawn(canvas, const Offset(256, 440), 160, _red);
      _crown(canvas, const Offset(256, 262), 82);
    case Achievement.hunter:
      _medal(canvas, const Color(0xFF2F3A56));
      for (final (r, c) in [
        (170.0, Colors.white),
        (134.0, _red),
        (98.0, Colors.white),
        (62.0, _red),
      ]) {
        canvas.drawCircle(_c, r, _fill(c));
      }
      _pawn(canvas, const Offset(256, 350), 190, _blue);
    case Achievement.peacefulWin:
      _medal(canvas, const Color(0xFF6CB8E8));
      final heart = Path()
        ..moveTo(256, 410)
        ..cubicTo(60, 280, 90, 120, 190, 120)
        ..cubicTo(230, 120, 250, 146, 256, 166)
        ..cubicTo(262, 146, 282, 120, 322, 120)
        ..cubicTo(422, 120, 452, 280, 256, 410)
        ..close();
      canvas
        ..drawPath(heart, _line(Colors.white, 24))
        ..drawPath(heart, _fill(const Color(0xFFF2557A)));
      _pawn(canvas, const Offset(214, 340), 150, _yellow);
      _pawn(canvas, const Offset(300, 340), 150, _green);
    case Achievement.streak3:
      _medal(canvas, const Color(0xFF39466B));
      Path flame(double k) => Path()
        ..moveTo(256, 336 - 240 * k)
        ..cubicTo(
          256 + 20 * k,
          336 - 160 * k,
          256 + 110 * k,
          336 - 130 * k,
          256 + 100 * k,
          336 - 40 * k,
        )
        ..cubicTo(
          256 + 92 * k,
          336 + 40 * k,
          256 - 92 * k,
          336 + 40 * k,
          256 - 100 * k,
          336 - 40 * k,
        )
        ..cubicTo(
          256 - 106 * k,
          336 - 90 * k,
          256 - 70 * k,
          336 - 110 * k,
          256 - 56 * k,
          336 - 150 * k,
        )
        ..cubicTo(
          256 - 30 * k,
          336 - 120 * k,
          256 - 10 * k,
          336 - 160 * k,
          256,
          336 - 240 * k,
        )
        ..close();
      canvas
        ..drawPath(flame(1.05), _line(Colors.white, 18))
        ..drawPath(flame(1.05), _fill(const Color(0xFFF0582A)))
        ..drawPath(flame(0.68), _fill(_gold))
        ..drawPath(flame(0.34), _fill(const Color(0xFFFFF3C4)));
      _stars(canvas, 3, 414);
    case Achievement.streak5:
      _medal(canvas, const Color(0xFFB03A8C));
      final bolt = Path()
        ..moveTo(290, 82)
        ..lineTo(160, 250)
        ..lineTo(244, 250)
        ..lineTo(212, 376)
        ..lineTo(352, 200)
        ..lineTo(266, 200)
        ..close();
      canvas
        ..drawPath(bolt, _line(Colors.white, 24))
        ..drawPath(bolt, _fill(_gold));
      _stars(canvas, 5, 432);
    case Achievement.matches25:
      _medal(canvas, const Color(0xFFD8453E));
      _die(canvas, const Offset(196, 214), 164, 5, -0.25);
      _die(canvas, const Offset(318, 314), 164, 6, 0.3);
    case Achievement.captures100:
      _medal(canvas, const Color(0xFF3B2E57));
      _pawn(canvas, const Offset(188, 414), 112, _green, angle: -1.35);
      _pawn(canvas, const Offset(324, 414), 112, _blue, angle: 1.35);
      _pawn(canvas, const Offset(222, 376), 106, _yellow, angle: -1.2);
      _pawn(canvas, const Offset(290, 376), 106, _blue, angle: 1.2);
      _pawn(canvas, const Offset(256, 348), 200, _red);
      _crown(canvas, const Offset(256, 130), 104);
    case Achievement.wins50:
      _medal(canvas, const Color(0xFF2F62C8));
      _trophy(canvas, const Offset(256, 276), 1.05);
      _star(canvas, const Offset(256, 100), 34, _gold);
      _star(canvas, const Offset(158, 122), 27, _gold);
      _star(canvas, const Offset(354, 122), 27, _gold);
    case Achievement.strategist:
      _medal(canvas, const Color(0xFF8A5A34));
      final board = RRect.fromRectAndRadius(
        Rect.fromCenter(center: _c, width: 290, height: 290),
        const Radius.circular(26),
      );
      canvas.drawRRect(board, _fill(Colors.white));
      for (final (x, y, c) in [
        (125.0, 125.0, _red),
        (279.0, 125.0, _green),
        (125.0, 279.0, _blue),
        (279.0, 279.0, _yellow),
      ]) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 108, 108),
            const Radius.circular(18),
          ),
          _fill(c),
        );
      }
      final route = Path()
        ..moveTo(256, 380)
        ..lineTo(256, 256)
        ..lineTo(350, 256);
      final head = Path()
        ..moveTo(332, 222)
        ..lineTo(384, 256)
        ..lineTo(332, 290)
        ..close();
      canvas
        ..drawPath(route, _line(_ink, 18))
        ..drawPath(head, _fill(_ink));
      _pawn(canvas, const Offset(256, 410), 130, _red);
    case Achievement.legend:
      _medal(canvas, const Color(0xFF5A2FA8));
      for (var i = 0; i < 16; i++) {
        final t = i * math.pi / 8;
        canvas.drawPath(
          Path()
            ..moveTo(256, 256)
            ..lineTo(256 + 214 * math.cos(t), 256 + 214 * math.sin(t))
            ..lineTo(
              256 + 214 * math.cos(t + 0.2),
              256 + 214 * math.sin(t + 0.2),
            )
            ..close(),
          _fill(Colors.white.withValues(alpha: 0.16)),
        );
      }
      _crown(canvas, const Offset(256, 268), 290);
  }
}

/// Capa do progresso salvo, que aparece no app do Play Games.
void _cover(Canvas canvas) {
  const rect = Rect.fromLTWH(0, 0, 640, 360);
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF5B8FF0), Color(0xFF2E5FC9)],
      ).createShader(rect),
  );
  _pawn(canvas, const Offset(110, 320), 170, _green);
  _pawn(canvas, const Offset(530, 320), 170, _yellow);
  canvas
    ..save()
    ..translate(170, 34);
  MascotPainter(
    color: _red,
    diceColors: [for (final c in PlayerColor.values) c.color],
    disc: Colors.white,
  ).paint(canvas, const Size.square(300));
  canvas.restore();
}

Future<void> _save(
  String path,
  void Function(Canvas) paint, [
  int width = 512,
  int height = 512,
]) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(width, height);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  const out = 'build/play_games/importar';

  testWidgets('ícones e capa', (tester) async {
    await tester.runAsync(() async {
      for (final a in Achievement.values) {
        await _save('$out/${a.name}.png', (c) => _paint(a, c));
      }
      await _save('assets/play_games/cover.png', _cover, 640, 360);
      await _save(
        'build/play_games/folha.png',
        (canvas) {
          canvas.drawColor(const Color(0xFFF3F4F8), BlendMode.src);
          for (final (i, a) in Achievement.values.indexed) {
            canvas
              ..save()
              ..translate(20 + (i % 4) * 270, 20 + (i ~/ 4) * 270)
              ..scale(250 / _s);
            _paint(a, canvas);
            canvas.restore();
          }
        },
        1100,
        1100,
      );
    });
  });

  test('textos para importar', () {
    final data = StringBuffer();
    final texts = StringBuffer();
    final icons = StringBuffer();
    for (final (i, a) in Achievement.values.indexed) {
      final t = achievementTexts[a]!;
      for (final (name, about) in [t.pt, t.en, t.es, t.fr]) {
        expect('$name$about', isNot(contains(',')), reason: a.name);
      }
      final (key, about) = t.pt;
      data.writeln(
        '$key,$about,${a.incremental ? 'True' : 'False'},'
        '${a.incremental ? a.goal : ''},Revealed,${a.points},${i + 1}',
      );
      for (final (locale, (name, about)) in [
        ('en-US', t.en),
        ('es-419', t.es),
        ('es-ES', t.es),
        ('fr-FR', t.fr),
      ]) {
        texts.writeln('$key,$name,$about,$locale');
      }
      icons.writeln('$key,${a.name}.png');
    }
    Directory(out).createSync(recursive: true);
    File('$out/AchievementsMetadata.csv').writeAsStringSync('$data');
    File('$out/AchievementsLocalizations.csv').writeAsStringSync('$texts');
    File('$out/AchievementsIconsMappings.csv').writeAsStringSync('$icons');
  });
}
