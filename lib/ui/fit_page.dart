import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'colors.dart';
import 'fonts.dart';

/// A tela está deitada (o normal no celular; na web pode estar em pé).
bool isLandscape(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.landscape;

/// Mostra [child] inteiro, sem rolar: se passar da altura disponível (tela
/// baixa, letra grande), ele encolhe até caber.
///
/// Com o teclado aberto não sobra altura para encolher; aí o conteúdo fica
/// do tamanho de antes e rola até o campo.
class FitPage extends StatefulWidget {
  const FitPage({
    super.key,
    required this.child,
    this.minWidth = 0,
    this.maxWidth = double.infinity,
    this.padding = EdgeInsets.zero,
    this.fill = true,
    this.maxScale = 1,
  });

  final Widget child;

  /// Largura mínima do conteúdo: numa tela mais estreita ele é montado com
  /// ela e encolhe inteiro, em vez de espremer as colunas.
  final double minWidth;

  /// Largura máxima do conteúdo, antes de encolher.
  final double maxWidth;
  final EdgeInsets padding;

  /// Ocupa a altura toda, com o conteúdo no meio. Numa janela que sobe de
  /// baixo, false deixa ela só do tamanho do conteúdo.
  final bool fill;

  /// Quanto o conteúdo pode crescer numa tela com espaço sobrando (tablet).
  final double maxScale;

  @override
  State<FitPage> createState() => _FitPageState();
}

class _FitPageState extends State<FitPage> {
  /// Altura disponível da última vez sem teclado.
  double? _height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final typing = View.of(context).viewInsets.bottom > 0;
        if (!typing || _height == null) _height = c.maxHeight;
        final height = math.max(0.0, _height! - widget.padding.vertical);
        final width = (c.maxWidth - widget.padding.horizontal).clamp(
          widget.minWidth,
          widget.maxWidth,
        );
        return SingleChildScrollView(
          padding: widget.padding,
          physics: typing ? null : const NeverScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: widget.fill ? height : 0,
              maxHeight: height,
            ),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: widget.maxScale > 1
                      ? math.min(
                          c.maxWidth - widget.padding.horizontal,
                          width * widget.maxScale,
                        )
                      : 0,
                ),
                child: FittedBox(
                  fit: widget.maxScale > 1 ? BoxFit.contain : BoxFit.scaleDown,
                  child: SizedBox(width: width, child: widget.child),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Colunas lado a lado, com o mesmo espaço entre elas.
class SideBySide extends StatelessWidget {
  const SideBySide(
    this.children, {
    super.key,
    this.gap = 28,
    this.flex,
    this.align = CrossAxisAlignment.start,
  });

  final List<Widget> children;
  final double gap;

  /// Peso da largura de cada coluna; sem ele, todas iguais.
  final List<int>? flex;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: align,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(flex: flex?[i] ?? 1, child: child),
      ],
    ],
  );
}

/// Abre uma janela que sobe de baixo. Deitada, ela é mais larga (para o
/// conteúdo ir em duas colunas) e troca a alça por um botão de fechar, que
/// ocupa menos altura. O celular pode girar com ela aberta.
Future<T?> showFitSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  constraints: const BoxConstraints(maxWidth: 860),
  builder: (context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (!isLandscape(context)) const _DragHandle(),
      Flexible(key: const ValueKey('sheet'), child: builder(context)),
    ],
  ),
);

/// A alça das janelas em pé; tocar nela também fecha.
class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: context.s.close,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).maybePop(),
      child: SizedBox(
        height: 48,
        width: 96,
        child: Center(
          child: Container(
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: context.palette.mutedInk.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Conteúdo de uma janela aberta com [showFitSheet]: título e colunas, lado
/// a lado com a tela deitada e uma embaixo da outra com ela em pé.
class FitSheet extends StatelessWidget {
  const FitSheet({
    super.key,
    required this.title,
    required this.columns,
    this.gap = 16,
    this.portraitWidth = double.infinity,
  });

  final String title;
  final List<Widget> columns;

  /// Espaço entre as colunas quando ficam uma embaixo da outra.
  final double gap;
  final double portraitWidth;

  @override
  Widget build(BuildContext context) => Padding(
    // Acima do teclado, quando ele abre.
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: _content(context),
  );

  Widget _content(BuildContext context) {
    final wide = isLandscape(context);
    final heading = Text(
      title,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontFamily: AppFonts.title,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    );
    if (wide) {
      return SafeArea(
        child: FitPage(
          fill: false,
          minWidth: 720,
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  heading,
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: context.s.close,
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SideBySide(columns, gap: 32),
            ],
          ),
        ),
      );
    }
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: portraitWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                const SizedBox(height: 20),
                for (final (i, column) in columns.indexed) ...[
                  if (i > 0) SizedBox(height: gap),
                  column,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
