import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_info.dart';

import '../l10n/strings.dart';

import '../engine.dart';
import 'brand/logo.dart';
import 'brand/mascot.dart';
import 'colors.dart';
import 'style/style_backdrop.dart';
import 'style/style_colors.dart';
import 'fonts.dart';

/// Abertura: o mascote cai no lugar, pega o dado, pisca e o nome do jogo
/// aparece letra a letra. No fim (ou com um toque) vai para [next].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.next});

  /// A tela que vem depois da abertura.
  final Widget next;

  /// Duração da animação inteira, antes de seguir.
  static const duration = Duration(milliseconds: 2600);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: SplashScreen.duration)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _go();
        });
  bool _left = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_anim.isAnimating || _anim.isCompleted) return;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      // Sem animação: mostra o logo pronto por um instante e segue.
      _anim.value = 0.999;
      Future.delayed(const Duration(milliseconds: 900), _go);
    } else {
      _anim.forward();
    }
  }

  void _go() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Trecho [a, b] da animação, de 0 a 1, com [curve].
  double _part(double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((_anim.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: StyleBackdrop(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _go,
          child: Semantics(
            excludeSemantics: true,
            label: AppInfo.name,
            hint: context.s.tapToContinue,
            child: Center(
              child: AnimatedBuilder(
                animation: _anim,
                builder: (context, _) {
                  // Queda com quique: desce até 0.32, amassa e volta.
                  final fall = _part(0, 0.32, Curves.easeIn);
                  final land = _part(0.32, 0.5);
                  final squash = math.sin(land * math.pi) * (1 - land * 0.4);
                  final drop = -150 * (1 - fall);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 190,
                        child: CustomPaint(
                          painter: MascotPainter(
                            color: context.playerColor(PlayerColor.red),
                            diceColors: [
                              for (final c in PlayerColor.values)
                                context.playerColor(c),
                            ],
                            disc: mascotDisc(context),
                            drop: drop,
                            squash: squash,
                            dice: _part(0.42, 0.62, Curves.elasticOut),
                            wink: _part(0.62, 0.72),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < GameWordmark.text.length; i++)
                            Transform.scale(
                              scale: _part(
                                0.55 + i * 0.05,
                                0.75 + i * 0.05,
                                Curves.elasticOut,
                              ),
                              child: OutlinedText(
                                outline: TextSpan(
                                  text: GameWordmark.text[i],
                                  style: GameWordmark.outlineFor(
                                    context,
                                    size: 56,
                                  ),
                                ),
                                child: Text(
                                  GameWordmark.text[i],
                                  style: GameWordmark.styleFor(
                                    context,
                                    i,
                                    size: 56,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Opacity(
                        opacity: _part(0.85, 1),
                        child: Text(
                          context.s.tagline.toUpperCase(),
                          style: TextStyle(
                            fontFamily: AppFonts.title,
                            fontVariations: const [FontVariation('wght', 600)],
                            fontSize: 14,
                            letterSpacing: 4,
                            color: palette.mutedInk,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
