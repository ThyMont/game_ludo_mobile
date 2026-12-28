import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'colors.dart';
import 'fonts.dart';

/// Título no meio e o botão de voltar.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppFonts.title,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: context.s.back,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.chevron_left),
            ),
          ),
        ],
      ),
    );
  }
}

/// Moldura da prévia, com a faixa de nome embaixo.
class PreviewFrame extends StatelessWidget {
  const PreviewFrame({
    super.key,
    required this.scene,
    required this.title,
    required this.subtitle,
    required this.status,
  });

  final Widget scene;
  final String title;
  final String subtitle;
  final Widget status;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.gridLine),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: scene),
            Container(
              color: palette.surface,
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
              child: LayoutBuilder(
                builder: (context, c) => Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: AppFonts.title,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              height: 1.15,
                            ),
                          ),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Com letra grande, a situação encolhe em vez de espremer
                    // o nome.
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: c.maxWidth * 0.42),
                      child: FittedBox(fit: BoxFit.scaleDown, child: status),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Etiqueta com ícone ("Em uso", "Em breve").
class StatusPill extends StatelessWidget {
  const StatusPill(this.icon, this.text, {super.key});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fg = palette.ink;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color: palette.baseSlot,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
