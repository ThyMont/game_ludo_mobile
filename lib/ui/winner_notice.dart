import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import 'colors.dart';
import 'crown.dart';
import 'fonts.dart';
import 'profile_widgets.dart' show ProfileAvatar;
import 'style/style_colors.dart';

/// Saiu o 1º lugar e a partida ainda pode seguir pelo 2º: conta quem ganhou
/// e pergunta o que a pessoa quer fazer.
class WinnerCard extends StatelessWidget {
  const WinnerCard({
    super.key,
    required this.winner,
    required this.title,
    required this.body,
    required this.stay,
    required this.leave,
    required this.onStay,
    required this.onLeave,
  });

  final PlayerColor winner;
  final String title;
  final String body;
  final String stay;
  final String leave;
  final VoidCallback onStay;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Positioned.fill(
      child: ColoredBox(
        color: palette.overlay,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 380),
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: context.playerColor(winner),
                  width: 3,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Crowned(
                      show: true,
                      child: ProfileAvatar(color: winner, size: 72),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppFonts.title,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: palette.mutedInk),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: OutlinedButton(
                            onPressed: onLeave,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.ink,
                              side: BorderSide(color: palette.gridLine),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            child: _fit(leave),
                          ),
                        ),
                      ),
                      Expanded(
                        child: SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: onStay,
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            child: _fit(stay),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static Widget _fit(String text) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));
}

/// Aviso por cima da partida online: alguém ganhou e o jogo não parou. Some
/// sozinho; quem não toca em nada continua jogando.
class WinnerBanner extends StatelessWidget {
  const WinnerBanner({
    super.key,
    required this.winner,
    required this.text,
    required this.leave,
    required this.onLeave,
    required this.onClose,
    required this.closeTooltip,
  });

  final PlayerColor winner;
  final String text;
  final String leave;
  final VoidCallback onLeave;
  final VoidCallback onClose;
  final String closeTooltip;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Align(
      alignment: Alignment.topCenter,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        margin: const EdgeInsets.all(8),
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.playerColor(winner), width: 2.5),
          boxShadow: [BoxShadow(color: palette.shadow, blurRadius: 12)],
        ),
        child: Row(
          children: [
            Crowned(show: true, child: ProfileAvatar(color: winner, size: 34)),
            const SizedBox(width: 10),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            TextButton(onPressed: onLeave, child: Text(leave)),
            IconButton(
              tooltip: closeTooltip,
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
