import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../app_scope.dart';
import 'board_style.dart';

/// Cores dos jogadores no estilo escolhido, para a interface em volta do
/// tabuleiro (cartões, botão, dado, avisos) combinar com as peças.
extension StyleColors on BuildContext {
  BoardStyle get boardStyle => boardStyleFor(
    AppScope.maybeOf(this)?.settings.boardStyle ?? BoardStyleId.classic,
  );

  /// A cor de [color] no estilo escolhido.
  Color playerColor(PlayerColor color) => boardStyle.pieceColor(color);

  /// Texto e ícones por cima de [playerColor], com contraste suficiente.
  Color onPlayerColor(PlayerColor color) =>
      playerColor(color).computeLuminance() > 0.42
      ? const Color(0xFF1B1F2A)
      : Colors.white;
}
