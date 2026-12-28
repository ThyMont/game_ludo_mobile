import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

import '../audio/sound_effects.dart';
import '../engine.dart';
import 'app_scope.dart';
import 'colors.dart';
import 'style/board_style.dart';

/// Face do dado desenhada com pontos. Antes da primeira rolagem mostra uma
/// face com os pontos apagados: sem ponto nenhum, não parece um dado.
///
/// A cada rolagem nova ([rollId] mudou), o dado gira, quica e passa por
/// algumas faces aleatórias antes de parar em [value].
class DiceView extends StatefulWidget {
  const DiceView({
    super.key,
    required this.value,
    this.color,
    this.rollId = 0,
    this.waiting = false,
    this.size = 72,
    this.onTap,
  });

  /// Tocar no dado rola, como o botão. Null quando não é hora de rolar.
  final VoidCallback? onTap;

  /// Quanto dura o giro. A partida espera esse tempo antes de seguir.
  static const rollDuration = Duration(milliseconds: 520);

  /// O valor que saiu, ou null se ninguém rolou ainda.
  final int? value;

  /// Cor de quem rolou; sem cor, o dado fica com a cor das superfícies.
  final PlayerColor? color;

  /// Muda a cada rolagem, mesmo quando o valor se repete.
  final int rollId;

  /// O [value] é da jogada anterior e o dado espera ser rolado: os pontos
  /// ficam apagados, para o número não parecer de quem está na vez.
  final bool waiting;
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

  /// Clareia (positivo) ou escurece (negativo) a cor.
  static Color _shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  /// Face mostrada, apagada, enquanto ninguém rolou.
  static const _idleFace = 5;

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
    final idle = widget.value == null || widget.waiting;
    final on = _pips[_face ?? _idleFace]!;
    final t = _roll.isAnimating ? _roll.value : 1.0;
    // Giro de uma volta e meia que freia no fim, com um quique no meio.
    final angle = (1 - Curves.easeOutCubic.transform(t)) * math.pi * 3;
    final bounce = math.sin(math.pi * t) * (1 - t);
    final settings = AppScope.maybeOf(context)?.settings;
    final style = boardStyleFor(settings?.boardStyle ?? BoardStyleId.classic);
    final face = color == null ? palette.surface : style.pieceColor(color);
    final ink = color == null ? palette.ink : style.pipColor(color);
    final pip = idle ? Color.lerp(face, ink, 0.6)! : ink;
    // Direção da luz (topo à esquerda) no sistema do dado girado.
    final lightAngle = -3 * math.pi / 4 - angle;
    final light = Alignment(math.cos(lightAngle), math.sin(lightAngle));
    final onTap = widget.onTap;
    return Semantics(
      label: widget.value == null
          ? context.s.dice
          : context.s.diceShowing(widget.value!),
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Transform.translate(
          offset: Offset(0, -size * 0.35 * bounce),
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: size,
              height: size,
              padding: EdgeInsets.all(size * 0.17),
              decoration: BoxDecoration(
                color: face,
                // Relevo: a luz vem sempre de cima à esquerda, mesmo girando.
                gradient: LinearGradient(
                  begin: light,
                  end: Alignment(-light.x, -light.y),
                  colors: [_shade(face, 0.11), face, _shade(face, -0.08)],
                  stops: const [0, 0.5, 1],
                ),
                borderRadius: BorderRadius.circular(size * 0.22),
                border: Border.all(
                  color: _shade(face, -0.18).withValues(alpha: 0.6),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow.withValues(alpha: 0.25),
                    blurRadius: 6 + 10 * bounce,
                    offset: Offset(0, 3 + 10 * bounce),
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
                        decoration: on.contains(i)
                            ? BoxDecoration(
                                shape: BoxShape.circle,
                                // Furinho: mais escuro do lado da luz, como
                                // se estivesse afundado na face.
                                gradient: RadialGradient(
                                  center: Alignment(
                                    -light.x * 0.5,
                                    -light.y * 0.5,
                                  ),
                                  colors: [
                                    pip,
                                    _shade(
                                      pip,
                                      pip.computeLuminance() > 0.5
                                          ? -0.12
                                          : 0.12,
                                    ),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: _shade(
                                      face,
                                      0.3,
                                    ).withValues(alpha: 0.7),
                                    offset:
                                        Offset(-light.x, -light.y) *
                                        size *
                                        0.012,
                                  ),
                                ],
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
