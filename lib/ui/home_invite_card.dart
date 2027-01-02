import 'package:material_ui/material_ui.dart';

import '../app_invite/app_invite.dart';
import '../l10n/strings.dart';
import 'colors.dart';

/// Textos e ícones de cada convite, iguais na tela inicial e no placar.
({String text, String yes, IconData icon, IconData yesIcon}) inviteLook(
  BuildContext context,
  AppInviteKind kind,
) {
  final s = context.s;
  return switch (kind) {
    AppInviteKind.closedTest => (
      text: s.testInvite,
      yes: s.testInviteYes,
      icon: Icons.card_giftcard_rounded,
      yesIcon: Icons.arrow_forward_rounded,
    ),
    AppInviteKind.store => (
      text: s.storeInvite,
      yes: s.storeInviteYes,
      icon: Icons.wifi_off_rounded,
      yesIcon: Icons.download_rounded,
    ),
    AppInviteKind.homeScreen => (
      text: s.homeScreenInvite,
      yes: s.homeScreenInviteYes,
      icon: Icons.add_to_home_screen_rounded,
      yesIcon: Icons.arrow_forward_rounded,
    ),
  };
}

/// O convite na tela inicial: mais baixo que o do placar, para não disputar
/// espaço com os botões de jogar. O cartão todo aceita; o X dispensa.
class HomeInviteCard extends StatelessWidget {
  const HomeInviteCard({
    super.key,
    required this.kind,
    required this.onAccept,
    required this.onDismiss,
  });

  final AppInviteKind kind;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = Theme.of(context).colorScheme.primary;
    final look = inviteLook(context, kind);
    return Material(
      color: palette.surface.withValues(alpha: 0.9),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onAccept,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 4, 10),
                child: Row(
                  children: [
                    Icon(look.icon, color: accent, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            look.text,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: palette.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            look.yes,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.s.notNow,
            onPressed: onDismiss,
            color: palette.mutedInk,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}
