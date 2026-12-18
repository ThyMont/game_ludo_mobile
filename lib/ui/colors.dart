import 'package:material_ui/material_ui.dart';

import '../engine.dart';

const Color inkColor = Color(0xFF1B1F2A);
const Color mutedInkColor = Color(0xFF5A6072);
const Color gridLineColor = Color(0xFFC9CDD6);
const Color screenBackground = Color(0xFFF4F5F7);
const Color accentColor = Color(0xFF3B4CCA);

extension PlayerColorUi on PlayerColor {
  Color get color => switch (this) {
    PlayerColor.red => const Color(0xFFD64545),
    PlayerColor.green => const Color(0xFF2E9E5B),
    PlayerColor.yellow => const Color(0xFFE8B931),
    PlayerColor.blue => const Color(0xFF2F6FD6),
  };

  /// Cor de texto e ícones por cima de [color], com contraste suficiente.
  Color get onColor => this == PlayerColor.yellow ? inkColor : Colors.white;

  Color get tint => switch (this) {
    PlayerColor.red => const Color(0xFFF6D3D3),
    PlayerColor.green => const Color(0xFFCDEBD9),
    PlayerColor.yellow => const Color(0xFFF8EAC0),
    PlayerColor.blue => const Color(0xFFCFDDF6),
  };

  /// Nome com maiúscula, usado para as máquinas ("Verde").
  String get displayName => label[0].toUpperCase() + label.substring(1);

  String get label => switch (this) {
    PlayerColor.red => 'vermelho',
    PlayerColor.green => 'verde',
    PlayerColor.yellow => 'amarelo',
    PlayerColor.blue => 'azul',
  };
}
