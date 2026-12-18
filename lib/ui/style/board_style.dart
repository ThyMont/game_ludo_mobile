import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../colors.dart';
import 'candy_style.dart';
import 'trail.dart';
import 'classic_style.dart';
import 'neon_style.dart';
import 'wood_style.dart';

export 'trail.dart' show TrailKind;

/// Estilos de tabuleiro que a pessoa pode escolher nas configurações.
enum BoardStyleId {
  classic('Clássico', available: true),
  wood('Madeira', available: true),
  neon('Neon', available: true),
  candy('Doce', available: true);

  const BoardStyleId(this.label, {this.available = false});

  final String label;

  /// Já pode ser escolhido (os outros aparecem como "em breve").
  final bool available;

  /// Quatro cores (vermelho, verde, amarelo, azul) para a miniatura do
  /// seletor e o fundo dela.
  (List<Color>, Color) get preview => switch (this) {
    classic => (
      const [
        Color(0xFFD64545),
        Color(0xFF2E9E5B),
        Color(0xFFE8B931),
        Color(0xFF2F6FD6),
      ],
      const Color(0xFFFFFFFF),
    ),
    wood => (
      const [
        Color(0xFF8E2C2C),
        Color(0xFF4F6B3A),
        Color(0xFFC9962E),
        Color(0xFF2D5D6E),
      ],
      const Color(0xFFE8C99B),
    ),
    neon => (
      const [
        Color(0xFFFF3D8B),
        Color(0xFF39FF88),
        Color(0xFFFFE14D),
        Color(0xFF29D3FF),
      ],
      const Color(0xFF0B0D17),
    ),
    candy => (
      const [
        Color(0xFFFF6F91),
        Color(0xFF4CC98A),
        Color(0xFFFFC44D),
        Color(0xFF5AA8FF),
      ],
      const Color(0xFFFFF4EA),
    ),
  };
}

/// O visual do tabuleiro: casas, peças e efeitos. As regras e as animações
/// de movimento são as mesmas em todos os estilos; cada um só decide como
/// as coisas são desenhadas.
abstract class BoardStyle {
  const BoardStyle();

  BoardStyleId get id;

  /// Raio dos cantos do tabuleiro.
  double get boardRadius;

  /// Sombra em volta do tabuleiro.
  List<BoxShadow> boardShadow(LudoPalette palette);

  /// Desenha o tabuleiro vazio. [turn] é a cor da vez (a base dela brilha).
  void paintBoard(
    Canvas canvas,
    Size size,
    LudoPalette palette, {
    PlayerColor? turn,
  });

  /// Uma peça de diâmetro [diameter]. [lifted]: no ar, durante o pulo.
  /// [selectable]: pode andar agora (ganha um contorno na cor dela).
  Widget piece({
    required PlayerColor color,
    required double diameter,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  });

  /// Peão em pé, para o tabuleiro inclinado. Largura [width]; a altura é
  /// [pawnAspect] vezes a largura, com o pé em [pawnFoot] (fração da altura).
  Widget pawn({
    required PlayerColor color,
    required double width,
    required LudoPalette palette,
    required bool lifted,
    required bool selectable,
  });

  /// Altura do peão dividida pela largura.
  static const pawnAspect = 40 / 26;

  /// Onde fica o pé do peão, em fração da altura (a partir do topo).
  static const pawnFoot = 37 / 40;

  /// Cor da lateral do tabuleiro (a espessura, quando inclinado).
  Color edgeColor(LudoPalette palette) => palette.gridLine;

  /// A cor de cada jogador neste estilo (peças, bases e dado).
  Color pieceColor(PlayerColor color) => color.color;

  /// Cor dos pontos do dado de cada jogador neste estilo.
  Color pipColor(PlayerColor color) => color.onColor;

  /// Cor dos efeitos de uma cor de jogador (anel pulsando, estouro da
  /// captura, brilho no centro).
  Color effectColor(PlayerColor color, LudoPalette palette);

  /// O rastro que a peça deixa ao andar.
  TrailKind get trail => TrailKind.none;

  /// Fundo da tela para este estilo (claro ou escuro), ou null para usar
  /// só a cor do tema.
  CustomPainter? background(Brightness brightness) => null;
}

/// O estilo com esse nome. Os ainda não feitos usam o Clássico.
BoardStyle boardStyleFor(BoardStyleId id) => switch (id) {
  BoardStyleId.wood => const WoodStyle(),
  BoardStyleId.neon => const NeonStyle(),
  BoardStyleId.candy => const CandyStyle(),
  _ => const ClassicStyle(),
};
