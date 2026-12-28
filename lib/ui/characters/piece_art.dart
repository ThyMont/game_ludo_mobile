import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../colors.dart';
import '../style/board_style.dart';
import '../style/pawn_painter.dart';
import 'figure_painter.dart';
import 'figures.dart';

/// Como uma peça em pé é desenhada: o peão do tema ou um personagem. O pé
/// fica na origem do canvas e a medida é a casa do tabuleiro.
sealed class PieceArt {
  const PieceArt();

  factory PieceArt.of(
    PieceCharacter character, {
    required PlayerColor color,
    required BoardStyle style,
    required LudoPalette palette,
  }) {
    final figure = figureOf(character);
    return figure == null
        ? PawnArt(style, color, palette)
        : CharacterArt(figure, style.pieceColor(color));
  }

  /// Desenha a peça com uma casa medindo [cell]. [pose] troca a figura do
  /// personagem (o peão não tem poses). [ratio]: pixels da tela por unidade
  /// do canvas.
  void paint(
    Canvas canvas, {
    required double cell,
    required bool flat,
    required double ratio,
    Figure? pose,
    bool lifted = false,
  });
}

/// A figura parada de cada personagem; null para o peão, que é do tema.
Figure? figureOf(PieceCharacter character) => switch (character) {
  PieceCharacter.pin => null,
  PieceCharacter.frog => Figure.frog,
  PieceCharacter.dragon => Figure.dragon,
  PieceCharacter.wizard => Figure.wizard,
  PieceCharacter.astronaut => Figure.astronaut,
  PieceCharacter.ninja => Figure.ninja,
  PieceCharacter.alien => Figure.alien,
  PieceCharacter.robot => Figure.robot,
  PieceCharacter.octopus => Figure.octopus,
};

class PawnArt extends PieceArt {
  const PawnArt(this.style, this.color, this.palette);

  final BoardStyle style;
  final PlayerColor color;
  final LudoPalette palette;

  /// Largura do peão, em casas.
  static const width = 0.98;

  @override
  void paint(
    Canvas canvas, {
    required double cell,
    required bool flat,
    required double ratio,
    Figure? pose,
    bool lifted = false,
  }) {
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

class CharacterArt extends PieceArt {
  const CharacterArt(this.figure, this.color);

  final Figure figure;
  final Color color;

  /// Uma unidade do desenho, em casas. Visto de cima há mais espaço em volta
  /// da peça.
  static double unit({required bool flat}) => flat ? 0.0128 : 0.0115;

  @override
  void paint(
    Canvas canvas, {
    required double cell,
    required bool flat,
    required double ratio,
    Figure? pose,
    bool lifted = false,
  }) {
    if (!(pose ?? figure).floats) {
      paintSoftOval(
        canvas,
        Rect.fromCenter(
          center: Offset(cell * 0.03, cell * 0.04),
          width: cell * 0.96,
          height: cell * 0.3,
        ),
        Colors.black.withValues(alpha: lifted ? 0.12 : 0.28),
        cell * 0.045,
      );
    }
    FigureCache.instance.draw(
      canvas,
      pose ?? figure,
      color,
      unit: unit(flat: flat) * cell,
      ratio: ratio,
    );
  }
}

/// Uma peça em pé na caixa do peão ([BoardStyle.pawnAspect]); os personagens
/// passam um pouco dela.
class StandingPiece extends StatelessWidget {
  const StandingPiece({
    super.key,
    required this.character,
    required this.color,
    required this.style,
    required this.width,
    this.flat = false,
    this.lifted = false,
    this.selectable = false,
  });

  final PieceCharacter character;
  final PlayerColor color;
  final BoardStyle style;
  final double width;
  final bool flat;
  final bool lifted;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final figure = figureOf(character);
    if (figure == null) {
      return style.pawn(
        color: color,
        width: width,
        palette: context.palette,
        lifted: lifted,
        selectable: selectable,
      );
    }
    return _FigureBox(
      art: CharacterArt(figure, style.pieceColor(color)),
      width: width,
      flat: flat,
      lifted: lifted,
    );
  }
}

/// Refaz o desenho quando o app volta do segundo plano, porque o sistema pode
/// ter descartado as imagens.
class _FigureBox extends StatefulWidget {
  const _FigureBox({
    required this.art,
    required this.width,
    required this.flat,
    required this.lifted,
  });

  final CharacterArt art;
  final double width;
  final bool flat;
  final bool lifted;

  @override
  State<_FigureBox> createState() => _FigureBoxState();
}

class _FigureBoxState extends State<_FigureBox> with WidgetsBindingObserver {
  int _resumes = 0;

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() => _resumes++);
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(widget.width, widget.width * BoardStyle.pawnAspect),
    painter: _StandingPainter(
      widget.art,
      flat: widget.flat,
      lifted: widget.lifted,
      ratio: MediaQuery.devicePixelRatioOf(context),
      version: _resumes,
    ),
  );
}

class _StandingPainter extends CustomPainter {
  const _StandingPainter(
    this.art, {
    required this.flat,
    required this.lifted,
    required this.ratio,
    required this.version,
  });

  final CharacterArt art;
  final bool flat;
  final bool lifted;
  final double ratio;
  final int version;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(
      size.width / 2,
      size.height * (BoardStyle.pawnFoot - 0.04),
    );
    art.paint(
      canvas,
      cell: size.width / PawnArt.width,
      flat: flat,
      ratio: ratio,
      lifted: lifted,
    );
  }

  @override
  bool shouldRepaint(_StandingPainter old) =>
      art.figure != old.art.figure ||
      art.color != old.art.color ||
      flat != old.flat ||
      lifted != old.lifted ||
      ratio != old.ratio ||
      version != old.version;
}
