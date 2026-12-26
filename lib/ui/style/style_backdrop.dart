import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../still_paint.dart';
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
        // O fundo vira uma imagem, e o resto fica numa camada própria: as
        // animações do jogo não redesenham o fundo.
        return StillPaint(
          painter: painter,
          child: RepaintBoundary(child: child),
        );
      },
    );
  }
}
