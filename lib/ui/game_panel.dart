import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../l10n/strings.dart';
import 'app_settings.dart';
import 'colors.dart';
import 'fit_page.dart';
import 'fonts.dart';
import 'home_art.dart';
import 'style/style_colors.dart';

/// Sombra por cima do que fica atrás de um painel.
const panelVeil = Color(0x9E0C1032);

/// Contorno dos botões e das miniaturas de um painel.
Color panelRim(BuildContext context) =>
    context.palette.isDark ? context.palette.gridLine : Colors.white;

/// Fundo suave dos botões secundários, e a cor do que vai por cima.
Color panelTint(BuildContext context) {
  final palette = context.palette;
  return Color.lerp(
    palette.surface,
    palette.accent,
    palette.isDark ? 0.3 : 0.13,
  )!;
}

Color panelOnTint(BuildContext context) =>
    context.palette.isDark ? context.palette.ink : context.palette.accent;

/// Abre um [GamePanel] por cima da tela atual. Tocar fora fecha.
Future<T?> showGamePanel<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: context.s.close,
    barrierColor: panelVeil,
    transitionDuration: calm
        ? Duration.zero
        : const Duration(milliseconds: 180),
    pageBuilder: (context, _, _) => builder(context),
    transitionBuilder: (context, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(
          begin: 0.94,
          end: 1.0,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    ),
  );
}

enum PanelCorner { close, back }

/// Painel arredondado no meio da tela, com o título numa placa na borda de
/// cima.
///
/// Encolhe até caber. Em pé e com letra grande ele rola, para a letra que a
/// pessoa escolheu não diminuir.
class GamePanel extends StatelessWidget {
  const GamePanel({
    super.key,
    required this.title,
    required this.corner,
    required this.child,
  });

  final String title;
  final PanelCorner corner;
  final Widget child;

  static const _tall = 356.0;
  static const _wide = 720.0;

  /// Quanto a placa do título passa da borda do painel.
  static const _lift = 12.0;

  @override
  Widget build(BuildContext context) {
    final wide = isLandscape(context);
    final width = wide ? _wide : _tall;
    final screen = MediaQuery.sizeOf(context);
    // Numa tela grande, o painel cresce um pouco.
    final grow = (screen.shortestSide / 412).clamp(1.0, wide ? 1.15 : 1.25);
    final panel = Material(
      type: MaterialType.transparency,
      child: SizedBox(width: width, child: _panel(context)),
    );
    // Sem contar o que a letra já cresce pelo tamanho da tela.
    final bigText =
        MediaQuery.textScalerOf(context).scale(1) >
        TextSize.medium.scale(screen: screen) * 1.1;
    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Center(
        child: !wide && bigText
            ? SingleChildScrollView(
                child: SizedBox(
                  width: math.min(width * grow, screen.width - 24),
                  child: FittedBox(fit: BoxFit.fitWidth, child: panel),
                ),
              )
            : SizedBox(
                width: width * grow,
                child: FittedBox(child: panel),
              ),
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final palette = context.palette;
    final s = context.s;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: _lift),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x730A0E32),
                    blurRadius: 30,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Material(
                color: palette.surface,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                  side: palette.isDark
                      ? BorderSide(color: palette.gridLine, width: 2)
                      : BorderSide.none,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 18),
                  child: child,
                ),
              ),
            ),
          ),
          Positioned(top: 0, left: 60, right: 60, child: _plate(context)),
          Positioned(
            top: _lift + 6,
            left: corner == PanelCorner.back ? 6 : null,
            right: corner == PanelCorner.close ? 6 : null,
            child: Material(
              type: MaterialType.transparency,
              child: IconButton(
                tooltip: corner == PanelCorner.back ? s.back : s.close,
                color: palette.mutedInk,
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  corner == PanelCorner.back
                      ? Icons.chevron_left_rounded
                      : Icons.close_rounded,
                  size: 28,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _plate(BuildContext context) => Center(
    child: Container(
      height: 54,
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 236),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 5),
      decoration: homeButtonBox(
        context.playerColor(PlayerColor.red),
        radius: 18,
        rim: panelRim(context),
      ),
      child: Center(
        widthFactor: 1,
        child: PanelLabel(
          title,
          size: 22,
          title: true,
          color: context.onPlayerColor(PlayerColor.red),
        ),
      ),
    ),
  );
}

/// Uma linha de texto que encolhe em vez de cortar.
class PanelLabel extends StatelessWidget {
  const PanelLabel(
    this.text, {
    super.key,
    required this.size,
    this.weight = FontWeight.w600,
    this.color,
    this.title = false,
    this.alignment = Alignment.center,
  });

  final String text;
  final double size;
  final FontWeight weight;
  final Color? color;

  /// Na letra dos títulos.
  final bool title;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontFamily: title ? AppFonts.title : null,
        fontSize: size,
        height: 1.25,
        fontWeight: weight,
        color: color ?? context.palette.ink,
      ),
    ),
  );
}

class PanelDivider extends StatelessWidget {
  const PanelDivider({super.key, this.space = 14});

  final double space;

  @override
  Widget build(BuildContext context) => Divider(
    height: space * 2 + 1,
    thickness: 1,
    color: context.palette.gridLine.withValues(alpha: 0.6),
  );
}

/// Itens em colunas iguais; os que sobram ficam no meio da última linha.
class PanelGrid extends StatelessWidget {
  const PanelGrid(this.children, {super.key, this.columns = 3});

  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => Wrap(
      alignment: WrapAlignment.center,
      runSpacing: 12,
      children: [
        for (final child in children)
          SizedBox(
            // Menos um fio, para o arredondamento não quebrar a linha.
            width: c.maxWidth / columns - 0.01,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Center(heightFactor: 1, child: child),
            ),
          ),
      ],
    ),
  );
}

/// Botão redondo de um painel: menos, mais e setas.
class PanelRoundButton extends StatelessWidget {
  const PanelRoundButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onTap,
    style: IconButton.styleFrom(
      backgroundColor: panelTint(context),
      foregroundColor: panelOnTint(context),
      disabledBackgroundColor: context.palette.baseSlot,
      disabledForegroundColor: context.palette.emptyDot,
      fixedSize: const Size.square(44),
      minimumSize: const Size.square(44),
      padding: EdgeInsets.zero,
    ),
    icon: Icon(icon, size: 24),
  );
}

/// Botão secundário de um painel, com ícone e texto.
class PanelButton extends StatelessWidget {
  const PanelButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final String? semanticLabel;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = panelOnTint(context);
    return HomeTap(
      label: semanticLabel ?? label,
      radius: 15,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: panelTint(context),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 7,
          children: [
            Icon(icon, size: 21, color: ink),
            Flexible(
              child: PanelLabel(
                label,
                size: 15,
                weight: FontWeight.w800,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
