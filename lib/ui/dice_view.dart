import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../audio/sound_effects.dart';
import '../engine.dart';
import 'app_scope.dart';
import 'colors.dart';

/// Face do dado desenhada com pontos. Sem valor, mostra o dado vazio.
///
/// A cada rolagem nova ([rollId] mudou), o dado gira, quica e passa por
/// algumas faces aleatórias antes de parar em [value].
class DiceView extends StatefulWidget {
  const DiceView({
    super.key,
    required this.value,
    this.color,
    this.rollId = 0,
    this.size = 72,
  });

  /// Quanto dura o giro. A partida espera esse tempo antes de seguir.
  static const rollDuration = Duration(milliseconds: 520);

  final int? value;

  /// Cor de quem rolou; sem cor, o dado fica com a cor das superfícies.
  final PlayerColor? color;

  /// Muda a cada rolagem, mesmo quando o valor se repete.
  final int rollId;
  final double size;

  @override
  State<DiceView> createState() => _DiceViewState();
}

class _DiceViewState extends State<DiceView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _roll = AnimationController(
    vsync: this,
    duration: DiceView.rollDuration,
  )..addListener(() => setState(() {}));

  @override
  void didUpdateWidget(DiceView old) {
    super.didUpdateWidget(old);
    if (widget.rollId != old.rollId && widget.value != null) {
      _roll.forward(from: 0);
      AppScope.maybeOf(context)?.sounds.play(SoundEffect.dice);
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  /// Face mostrada agora: aleatória enquanto gira, o valor no fim.
  int? get _face {
    final value = widget.value;
    if (value == null || !_roll.isAnimating) return value;
    // Troca de face a cada ~1/7 da animação, desacelerando como um dado
    // real; a última parte já mostra o resultado.
    final t = _roll.value;
    if (t > 0.78) return value;
    final tick = (Curves.easeOut.transform(t / 0.78) * 6).floor();
    final face = math.Random(widget.rollId * 31 + tick).nextInt(5) + 1;
    // Nunca repete a face de destino antes da hora.
    return face >= value ? face + 1 : face;
  }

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
    final palette = context.palette;
    final size = widget.size;
    final color = widget.color;
    final on = _pips[_face] ?? const <int>[];
    final t = _roll.isAnimating ? _roll.value : 1.0;
    // Giro de uma volta e meia que freia no fim, com um quique no meio.
    final angle = (1 - Curves.easeOutCubic.transform(t)) * math.pi * 3;
    final bounce = math.sin(math.pi * t) * (1 - t);
    return Semantics(
      label: widget.value == null ? 'Dado' : 'Dado mostrando ${widget.value}',
      excludeSemantics: true,
      child: Transform.translate(
        offset: Offset(0, -size * 0.35 * bounce),
        child: Transform.rotate(
          angle: angle,
          child: Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(size * 0.17),
            decoration: BoxDecoration(
              color: color?.color ?? palette.surface,
              borderRadius: BorderRadius.circular(size * 0.22),
              boxShadow: [
                BoxShadow(
                  color: palette.shadow.withValues(alpha: 0.2),
                  blurRadius: 6 + 10 * bounce,
                  offset: Offset(0, 2 + 10 * bounce),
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
      ),
    );
  }
}
