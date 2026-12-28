import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../still_paint.dart';
import 'figures.dart';

/// Desenha uma [Figure] na cor de quem joga, numa caixa de 120×160.
///
/// Entende só o pedaço de SVG que os desenhos usam: grupos, caminhos,
/// círculos, elipses e retângulos, com cor lisa ou um dos degradês.
void paintFigure(Canvas canvas, Figure figure, Color color) {
  final painter = _SvgPainter(canvas, color);
  if (figure.pedestal) painter.paint(figurePedestal);
  painter.paint(figure.svg);
}

class _SvgPainter {
  _SvgPainter(this.canvas, this.color);

  final Canvas canvas;
  final Color color;

  static final _tag = RegExp(r'<(/?)(\w+)([^>]*)>');
  static final _attribute = RegExp(r'([\w-]+)="([^"]*)"');
  static final _rotate = RegExp(r'rotate\(([^)]*)\)');

  Color _shade(double amount) {
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  late final Color _light = _shade(0.18);
  late final Color _dark = _shade(-0.2);

  Color _solid(String value) => switch (value) {
    '@c' => color,
    '@l' => _light,
    '@d' => _dark,
    _ => () {
      var hex = value.substring(1);
      if (hex.length == 3) hex = hex.split('').map((c) => '$c$c').join();
      return Color(0xFF000000 | int.parse(hex, radix: 16));
    }(),
  };

  List<Color>? _gradient(String value) => switch (value) {
    '@G' => [_light, color, _dark],
    '@W' => const [Color(0xFFFFFFFF), Color(0xFFEEF1F8), Color(0xFFAAB3CC)],
    '@S' => const [Color(0xFFFFE6CE), Color(0xFFF6C9A0), Color(0xFFD3946A)],
    '@Y' => const [Color(0xFFFFF3B0), Color(0xFFFFC83D), Color(0xFFC98410)],
    '@M' => const [Color(0xFFF2F5FA), Color(0xFFB4BDCE), Color(0xFF6F7A92)],
    _ => null,
  };

  void paint(String svg) {
    final groups = <Map<String, String>>[const {}];
    for (final tag in _tag.allMatches(svg)) {
      if (tag[1] == '/') {
        if (tag[2] == 'g') {
          groups.removeLast();
          canvas.restore();
        }
        continue;
      }
      final own = {
        for (final a in _attribute.allMatches(tag[3]!)) a[1]!: a[2]!,
      };
      if (tag[2] == 'g') {
        canvas.save();
        _transform(own);
        // O giro já está no canvas; o resto passa para os de dentro.
        groups.add({...groups.last, ...own}..remove('transform'));
        continue;
      }
      final a = {...groups.last, ...own};
      double n(String key) => double.parse(a[key] ?? '0');
      final path = switch (tag[2]) {
        'path' => parseSvgPath(a['d']!),
        'circle' =>
          Path()..addOval(
            Rect.fromCircle(center: Offset(n('cx'), n('cy')), radius: n('r')),
          ),
        'ellipse' =>
          Path()..addOval(
            Rect.fromCenter(
              center: Offset(n('cx'), n('cy')),
              width: n('rx') * 2,
              height: n('ry') * 2,
            ),
          ),
        'rect' =>
          Path()..addRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(n('x'), n('y'), n('width'), n('height')),
              Radius.circular(n('rx')),
            ),
          ),
        final other => throw FormatException('SVG: <$other>'),
      };
      canvas.save();
      _transform(own);
      _draw(path, a);
      canvas.restore();
    }
  }

  void _transform(Map<String, String> a) {
    final m = _rotate.firstMatch(a['transform'] ?? '');
    if (m == null) return;
    final v = m[1]!.trim().split(RegExp(r'[ ,]+')).map(double.parse).toList();
    final center = v.length > 2 ? Offset(v[1], v[2]) : Offset.zero;
    canvas
      ..translate(center.dx, center.dy)
      ..rotate(v[0] * math.pi / 180)
      ..translate(-center.dx, -center.dy);
  }

  void _draw(Path path, Map<String, String> a) {
    final opacity = double.parse(a['opacity'] ?? '1');
    Paint paintWith(String value) {
      final paint = Paint()..color = Color.fromRGBO(0, 0, 0, opacity);
      final colors = _gradient(value);
      if (colors == null) {
        paint.color = _solid(value).withValues(alpha: opacity);
      } else {
        paint.shader = RadialGradient(
          center: const Alignment(-0.3, -0.5),
          radius: 0.85,
          colors: colors,
          stops: const [0, 0.5, 1],
        ).createShader(path.getBounds());
      }
      // Só roda uma vez: o desenho pronto fica guardado como imagem.
      if (a['filter'] != null) {
        paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5);
      }
      return paint;
    }

    final fill = a['fill'] ?? '#000';
    if (fill != 'none') canvas.drawPath(path, paintWith(fill));
    final stroke = a['stroke'];
    if (stroke != null && stroke != 'none') {
      canvas.drawPath(
        path,
        paintWith(stroke)
          ..style = PaintingStyle.stroke
          ..strokeWidth = double.parse(a['stroke-width'] ?? '1')
          ..strokeCap = a['stroke-linecap'] == 'round'
              ? StrokeCap.round
              : StrokeCap.butt
          ..strokeJoin = a['stroke-linejoin'] == 'round'
              ? StrokeJoin.round
              : StrokeJoin.miter,
      );
    }
  }
}

final _pathToken = RegExp(r'([a-zA-Z])|(-?(?:\d+\.?\d*|\.\d+))');

/// Lê o atributo `d` de um caminho SVG.
@visibleForTesting
Path parseSvgPath(String d) {
  final tokens = [for (final m in _pathToken.allMatches(d)) m[0]!];
  final path = Path();
  var i = 0;
  var command = '';
  var at = Offset.zero;
  var start = Offset.zero;
  // Último ponto de controle, para as curvas que continuam a anterior.
  Offset? cubic;
  Offset? quad;
  double number() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (tokens[i].contains(RegExp('[a-zA-Z]'))) command = tokens[i++];
    final kind = command.toUpperCase();
    final origin = command == kind ? Offset.zero : at;
    Offset point() => origin + Offset(number(), number());
    Offset? nextCubic;
    Offset? nextQuad;
    switch (kind) {
      case 'M':
        start = at = point();
        path.moveTo(at.dx, at.dy);
        // Pares seguintes são linhas.
        command = command == 'M' ? 'L' : 'l';
      case 'L':
        at = point();
        path.lineTo(at.dx, at.dy);
      case 'H':
        at = Offset(origin.dx + number(), at.dy);
        path.lineTo(at.dx, at.dy);
      case 'V':
        at = Offset(at.dx, origin.dy + number());
        path.lineTo(at.dx, at.dy);
      case 'C' || 'S':
        final a = kind == 'C' ? point() : at * 2 - (cubic ?? at);
        final b = point();
        at = point();
        path.cubicTo(a.dx, a.dy, b.dx, b.dy, at.dx, at.dy);
        nextCubic = b;
      case 'Q' || 'T':
        final a = kind == 'Q' ? point() : at * 2 - (quad ?? at);
        at = point();
        path.quadraticBezierTo(a.dx, a.dy, at.dx, at.dy);
        nextQuad = a;
      case 'A':
        final radius = Radius.elliptical(number(), number());
        final turn = number();
        final large = number() != 0;
        final sweep = number() != 0;
        at = point();
        path.arcToPoint(
          at,
          radius: radius,
          rotation: turn,
          largeArc: large,
          clockwise: sweep,
        );
      case 'Z':
        path.close();
        at = start;
      default:
        throw FormatException('SVG: comando $command');
    }
    cubic = nextCubic;
    quad = nextQuad;
  }
  return path;
}

/// As figuras prontas, guardadas como imagem: cada uma tem dezenas de formas
/// com degradê, e as peças são desenhadas a cada quadro.
class FigureCache {
  FigureCache._();

  static final instance = FigureCache._();

  /// Área guardada em volta do pé, em unidades do desenho (algumas partes
  /// passam da caixa de 120×160).
  static const area = Rect.fromLTWH(-90, -171, 180, 220);
  static const _foot = Offset(60, 141);

  /// Limite de memória, em pixels (4 bytes cada): 32 MB.
  static const _maxPixels = 8 * 1024 * 1024;

  /// Das usadas há mais tempo para as mais recentes.
  final _images = <(Figure, Color, int), ui.Image>{};
  int _pixels = 0;
  int _generation = StillCache.instance.generation;

  /// A imagem da figura, com pelo menos [resolution] pixels por unidade do
  /// desenho.
  ui.Image imageOf(Figure figure, Color color, double resolution) {
    // As imagens se perdem junto com as do tabuleiro (app em segundo plano).
    if (_generation != StillCache.instance.generation) {
      _generation = StillCache.instance.generation;
      _clear();
    }
    // Poucos tamanhos, para o pulo da peça não gerar uma imagem por quadro.
    final step = (math.log(resolution.clamp(0.1, 8)) / math.log(1.4)).ceil();
    final key = (figure, color, step);
    final ready = _images.remove(key);
    if (ready != null) return _images[key] = ready;

    final scale = math.pow(1.4, step).toDouble();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(scale)
      ..translate(-area.left - _foot.dx, -area.top - _foot.dy);
    paintFigure(canvas, figure, color);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (area.width * scale).ceil(),
      (area.height * scale).ceil(),
    );
    picture.dispose();
    _images[key] = image;
    _pixels += image.width * image.height;
    while (_pixels > _maxPixels && _images.length > 1) {
      final old = _images.remove(_images.keys.first)!;
      _pixels -= old.width * old.height;
      old.dispose();
    }
    return image;
  }

  void _clear() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _pixels = 0;
  }

  /// Desenha a figura com o pé na origem do [canvas], [unit] por unidade do
  /// desenho. [ratio] é quantos pixels da tela cabem em 1 do canvas.
  void draw(
    Canvas canvas,
    Figure figure,
    Color color, {
    required double unit,
    required double ratio,
  }) {
    final image = imageOf(figure, color, unit * ratio);
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(
        area.left * unit,
        area.top * unit,
        area.width * unit,
        area.height * unit,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }
}
