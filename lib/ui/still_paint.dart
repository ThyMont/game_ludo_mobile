import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Desenho parado e caro (tabuleiro, fundo do tema), guardado como imagem.
///
/// Um [RepaintBoundary] evita refazer a lista de desenhos, mas a placa de
/// vídeo ainda executa todos eles a cada quadro. No Neon são centenas de
/// borrões. Aqui o [painter] é executado uma vez, e os quadros seguintes só
/// copiam a imagem pronta.
class StillPaint extends StatefulWidget {
  const StillPaint({
    super.key,
    required this.painter,
    this.bleed = 0,
    this.child,
  });

  /// O desenho; [CustomPainter.shouldRepaint] diz se a imagem ainda serve.
  final CustomPainter painter;

  /// Quanto o desenho passa da própria área (sombras), em pixels lógicos.
  final double bleed;
  final Widget? child;

  @override
  State<StillPaint> createState() => _StillPaintState();
}

class _StillPaintState extends State<StillPaint> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Em segundo plano o sistema pode descartar o que está na memória de
  /// vídeo: na volta, as imagens são refeitas.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) StillCache.instance.clear();
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void didHaveMemoryPressure() => StillCache.instance.clear();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _StillPainter(
      widget.painter,
      MediaQuery.devicePixelRatioOf(context),
      widget.bleed,
      StillCache.instance.generation,
    ),
    child: widget.child,
  );
}

class _StillPainter extends CustomPainter {
  const _StillPainter(this.painter, this.ratio, this.bleed, this.generation);

  final CustomPainter painter;
  final double ratio;
  final double bleed;
  final int generation;

  @override
  void paint(Canvas canvas, Size size) {
    final image = StillCache.instance.imageOf(painter, size, ratio, bleed);
    if (image == null) {
      painter.paint(canvas, size);
      return;
    }
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Offset(-bleed, -bleed) & Size(image.width / ratio, image.height / ratio),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_StillPainter old) =>
      old.generation != generation ||
      old.ratio != ratio ||
      old.bleed != bleed ||
      !_same(painter, old.painter);
}

/// Tipos iguais e nada a redesenhar entre um e outro.
bool _same(CustomPainter a, CustomPainter b) =>
    a.runtimeType == b.runtimeType && !a.shouldRepaint(b);

/// As imagens dos [StillPaint], das usadas há mais tempo para as mais
/// recentes. Cabem o fundo e o tabuleiro com a vez de cada cor, então depois
/// da primeira rodada nada é refeito.
class StillCache {
  StillCache._();

  static final instance = StillCache._();

  /// Limite de memória, em pixels (4 bytes cada): 96 MB.
  static const _maxPixels = 24 * 1024 * 1024;

  /// Maior lado de uma imagem que qualquer celular aceita.
  static const _maxSide = 4096;

  final _entries = Queue<_Still>();

  /// Muda quando as imagens são jogadas fora.
  int generation = 0;

  @visibleForTesting
  int get length => _entries.length;

  /// A imagem pronta, ou null se for grande demais para guardar.
  ui.Image? imageOf(
    CustomPainter painter,
    Size size,
    double ratio,
    double bleed,
  ) {
    for (final e in _entries) {
      if (e.size == size &&
          e.ratio == ratio &&
          e.bleed == bleed &&
          _same(painter, e.painter)) {
        _entries
          ..remove(e)
          ..addLast(e);
        return e.image;
      }
    }
    final width = ((size.width + bleed * 2) * ratio).ceil();
    final height = ((size.height + bleed * 2) * ratio).ceil();
    if (size.isEmpty || math.max(width, height) > _maxSide) return null;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(ratio)
      ..translate(bleed, bleed);
    painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    _entries.addLast(_Still(painter, size, ratio, bleed, image));
    var pixels = _entries.fold(0, (sum, e) => sum + e.pixels);
    while (pixels > _maxPixels && _entries.length > 1) {
      final old = _entries.removeFirst();
      pixels -= old.pixels;
      old.image.dispose();
    }
    return image;
  }

  void clear() {
    for (final e in _entries) {
      e.image.dispose();
    }
    _entries.clear();
    generation++;
  }
}

class _Still {
  const _Still(this.painter, this.size, this.ratio, this.bleed, this.image);

  final CustomPainter painter;
  final Size size;
  final double ratio;
  final double bleed;
  final ui.Image image;

  int get pixels => image.width * image.height;
}
