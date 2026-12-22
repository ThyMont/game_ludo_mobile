import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../colors.dart';
import 'candy_style.dart';
import 'dogs_style.dart';
import 'elements_style.dart';
import 'trail.dart';
import 'classic_style.dart';
import 'neon_style.dart';
import 'wood_style.dart';

export 'trail.dart' show TrailKind;

/// Fase de publicação do app: no beta fechado todos os temas ficam liberados;
/// no lançamento, os especiais aparecem com cadeado.
enum ReleasePhase { beta, launch }

/// Só no protótipo dá para trocar com o app aberto.
final releasePhase = ValueNotifier(ReleasePhase.beta);

/// Estilos de tabuleiro que a pessoa pode escolher nas configurações.
enum BoardStyleId {
  classic('Clássico', ready: true),
  wood('Madeira', ready: true),
  neon('Neon', ready: true),
  candy('Doce', ready: true),
  dogs('Cães', ready: true, special: true),

  /// Tema especial: some das configurações quando
  /// [specialStylesEnabled] estiver desligado.
  elements('Elementos', ready: true, special: true);

  const BoardStyleId(this.label, {this.ready = false, this.special = false});

  final String label;

  /// Já está pronto (os não prontos aparecem como "em breve").
  final bool ready;

  /// Tema especial (fica fora da lista quando desligado).
  final bool special;

  /// Liga e desliga os temas especiais (por ora, só os Elementos). Desligado,
  /// eles somem das configurações e quem estava com um volta ao Clássico.
  static const specialStylesEnabled = true;

  /// Aparece no seletor das configurações.
  bool get listed => !special || specialStylesEnabled;

  /// Pode ser escolhido agora.
  bool get available => ready && listed && !locked;

  /// Tema especial fechado com cadeado.
  bool get locked => special && releasePhase.value == ReleasePhase.launch;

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
    dogs => (
      const [
        Color(0xFFE2584B),
        Color(0xFF45A86E),
        Color(0xFFF1B533),
        Color(0xFF3F80D8),
      ],
      const Color(0xFFFBF3E4),
    ),
    elements => (
      const [
        Color(0xFFD23F2C),
        Color(0xFF4A8B3F),
        Color(0xFFE9AE33),
        Color(0xFF2E72C3),
      ],
      const Color(0xFFF6EEDF),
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
  /// [quarterTurns] é quanto o tabuleiro está girado na tela (em quartos de
  /// volta), para o estilo manter de pé o que tem lado certo (símbolos).
  void paintBoard(
    Canvas canvas,
    Size size,
    LudoPalette palette, {
    PlayerColor? turn,
    int quarterTurns = 0,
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
  BoardStyleId.dogs => const DogsStyle(),
  BoardStyleId.elements => const ElementsStyle(),
  _ => const ClassicStyle(),
};
