import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'colors.dart';

/// Face do dado desenhada com pontos. Sem valor, mostra o dado vazio.
class DiceView extends StatelessWidget {
  const DiceView({super.key, required this.value, this.color, this.size = 72});

  final int? value;

  /// Cor de quem rolou; sem cor, o dado fica branco.
  final PlayerColor? color;
  final double size;

  static const _pips = {
    1: [4],
    2: [0, 8],
    3: [0, 4, 8],
    4: [0, 2, 6, 8],
    5: [0, 2, 4, 6, 8],
    6: [0, 2, 3, 5, 6, 8],
  };

  @override
  Widget build(BuildContext context) {
    final on = _pips[value] ?? const <int>[];
    final palette = context.palette;
    return Semantics(
      label: value == null ? 'Dado' : 'Dado mostrando $value',
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Container(
          key: ValueKey((value, color, palette.isDark)),
          width: size,
          height: size,
          padding: EdgeInsets.all(size * 0.17),
          decoration: BoxDecoration(
            color: color?.color ?? palette.surface,
            borderRadius: BorderRadius.circular(size * 0.22),
            boxShadow: [
              BoxShadow(
                color: palette.shadow.withValues(alpha: 0.2),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: GridView.count(
            crossAxisCount: 3,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < 9; i++)
                Center(
                  child: Container(
                    width: size * 0.15,
                    height: size * 0.15,
                    decoration: BoxDecoration(
                      color: on.contains(i)
                          ? (color?.onColor ?? palette.ink)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
