import 'package:material_ui/material_ui.dart';

import '../../engine.dart';
import '../app_scope.dart';
import '../app_settings.dart';
import 'board_style.dart';

/// Cores dos jogadores no estilo escolhido, para a interface em volta do
/// tabuleiro (cartões, botão, dado, avisos) combinar com as peças.
extension StyleColors on BuildContext {
  ///
  /// Quem lê o estilo por aqui é reconstruído quando ele muda.
  BoardStyle get boardStyle {
    final settings =
        dependOnInheritedWidgetOfExactType<BoardStyleScope>()?.notifier ??
        AppScope.maybeOf(this)?.settings;
    return boardStyleFor(settings?.boardStyle ?? BoardStyleId.classic);
  }

  /// A cor de [color] no estilo escolhido.
  Color playerColor(PlayerColor color) => boardStyle.pieceColor(color);

  /// Texto e ícones por cima de [playerColor], com contraste suficiente.
  Color onPlayerColor(PlayerColor color) =>
      playerColor(color).computeLuminance() > 0.42
      ? const Color(0xFF1B1F2A)
      : Colors.white;
}

/// Avisa as telas quando as preferências mudam, para que o estilo escolhido
/// (cores, logo, mascote) seja aplicado na hora, sem sair da tela.
class BoardStyleScope extends InheritedNotifier<AppSettings> {
  const BoardStyleScope({
    super.key,
    required AppSettings settings,
    required super.child,
  }) : super(notifier: settings);
}
