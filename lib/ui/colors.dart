import 'package:material_ui/material_ui.dart';

import '../engine.dart';

/// Cores neutras da interface, nas versões clara e escura.
///
/// Fica no tema como extensão; os widgets pegam com `context.palette`.
@immutable
class LudoPalette extends ThemeExtension<LudoPalette> {
  const LudoPalette({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.ink,
    required this.mutedInk,
    required this.gridLine,
    required this.boardBase,
    required this.baseSlot,
    required this.star,
    required this.starFill,
    required this.pieceBorder,
    required this.emptySeat,
    required this.emptyDot,
    required this.disabledButton,
    required this.disabledText,
    required this.error,
    required this.overlay,
    required this.accent,
    required this.shadow,
  });

  static const light = LudoPalette(
    brightness: Brightness.light,
    background: Color(0xFFF4F5F7),
    surface: Colors.white,
    ink: Color(0xFF1B1F2A),
    mutedInk: Color(0xFF5A6072),
    gridLine: Color(0xFFC9CDD6),
    boardBase: Colors.white,
    baseSlot: Color(0xFFEEF0F3),
    star: Color(0xFF7A8094),
    starFill: Color(0xFFE6E8EE),
    pieceBorder: Colors.white,
    emptySeat: Color(0xFFF1F2F4),
    emptyDot: Color(0xFFBFC3CC),
    disabledButton: Color(0xFFDADDE4),
    disabledText: Color(0xFF4A5063),
    error: Color(0xFFB3261E),
    overlay: Color(0x8C141828),
    accent: Color(0xFF3B4CCA),
    shadow: Color(0x4D000000),
  );

  static const dark = LudoPalette(
    brightness: Brightness.dark,
    background: Color(0xFF111318),
    surface: Color(0xFF1D2028),
    ink: Color(0xFFE7E9EF),
    mutedInk: Color(0xFF9EA4B5),
    gridLine: Color(0xFF3A3F4C),
    boardBase: Color(0xFF262A34),
    baseSlot: Color(0xFF333845),
    star: Color(0xFF8D93A6),
    starFill: Color(0xFF353A47),
    pieceBorder: Color(0xFFF4F5F7),
    emptySeat: Color(0xFF242832),
    emptyDot: Color(0xFF4A505F),
    disabledButton: Color(0xFF2C303B),
    disabledText: Color(0xFFC4C8D4),
    error: Color(0xFFF2B8B5),
    overlay: Color(0xB3000000),
    accent: Color(0xFF5468E8),
    shadow: Color(0x80000000),
  );

  final Brightness brightness;
  final Color background;

  /// Cartões, placar, histórico, janelas.
  final Color surface;
  final Color ink;
  final Color mutedInk;
  final Color gridLine;

  /// Fundo do tabuleiro e do miolo das bases.
  final Color boardBase;
  final Color baseSlot;
  final Color star;
  final Color starFill;
  final Color pieceBorder;
  final Color emptySeat;
  final Color emptyDot;
  final Color disabledButton;
  final Color disabledText;
  final Color error;
  final Color overlay;
  final Color accent;
  final Color shadow;

  bool get isDark => brightness == Brightness.dark;

  /// Tom suave da cor do jogador (retas finais, botão em espera, seletores).
  Color tintOf(PlayerColor color) => isDark
      ? Color.lerp(surface, color.color, 0.38)!
      : switch (color) {
          PlayerColor.red => const Color(0xFFF6D3D3),
          PlayerColor.green => const Color(0xFFCDEBD9),
          PlayerColor.yellow => const Color(0xFFF8EAC0),
          PlayerColor.blue => const Color(0xFFCFDDF6),
        };

  @override
  LudoPalette copyWith() => this;

  @override
  LudoPalette lerp(LudoPalette? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension LudoPaletteContext on BuildContext {
  LudoPalette get palette =>
      Theme.of(this).extension<LudoPalette>() ?? LudoPalette.light;
}

/// Cor escura fixa, usada como texto sobre o amarelo nos dois temas.
const Color _darkInk = Color(0xFF1B1F2A);

extension PlayerColorUi on PlayerColor {
  Color get color => switch (this) {
    PlayerColor.red => const Color(0xFFD64545),
    PlayerColor.green => const Color(0xFF2E9E5B),
    PlayerColor.yellow => const Color(0xFFE8B931),
    PlayerColor.blue => const Color(0xFF2F6FD6),
  };

  /// Cor de texto e ícones por cima de [color], com contraste suficiente.
  Color get onColor => this == PlayerColor.yellow ? _darkInk : Colors.white;

  /// Nome com maiúscula, usado para as máquinas ("Verde").
  String get displayName => label[0].toUpperCase() + label.substring(1);

  String get label => switch (this) {
    PlayerColor.red => 'vermelho',
    PlayerColor.green => 'verde',
    PlayerColor.yellow => 'amarelo',
    PlayerColor.blue => 'azul',
  };
}
