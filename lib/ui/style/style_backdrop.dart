import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import 'board_style.dart';

/// Pinta o fundo do estilo de tabuleiro escolhido atrás de [child].
/// Sem fundo próprio (Clássico), mostra só o [child].
class StyleBackdrop extends StatelessWidget {
  const StyleBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = AppScope.maybeOf(context)?.settings;
    if (settings == null) return child;
    return ListenableBuilder(
      listenable: settings,
      child: child,
      builder: (context, child) {
        final style = boardStyleFor(settings.boardStyle);
        final painter = style.background(Theme.of(context).brightness);
        if (painter == null) return child!;
        // O fundo fica numa camada própria para não ser redesenhado a cada
        // quadro das animações do jogo.
        return CustomPaint(
          painter: painter,
          isComplex: true,
          child: RepaintBoundary(child: child),
        );
      },
    );
  }
}
