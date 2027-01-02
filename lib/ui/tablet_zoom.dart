import 'package:material_ui/material_ui.dart';

/// Num tablet (ou numa janela grande do navegador), mostra o app como num
/// celular grande e amplia tudo junto: texto, botões e espaços crescem na
/// mesma proporção, sem cada tela precisar de um ajuste próprio. No celular
/// não muda nada.
///
/// O [builder] recebe as medidas já reduzidas, para montar o resto com elas.
class TabletZoom extends StatelessWidget {
  const TabletZoom({super.key, required this.builder});

  final Widget Function(BuildContext context, MediaQueryData media) builder;

  /// Menor lado, em pontos, a partir do qual a tela é ampliada.
  static const double phoneWidth = 600;
  static const double maxZoom = 1.7;

  static double zoomFor(Size screen) =>
      (screen.shortestSide / phoneWidth).clamp(1.0, maxZoom);

  @override
  Widget build(BuildContext context) {
    final real = MediaQuery.of(context);
    final zoom = zoomFor(real.size);
    final media = real.copyWith(
      size: real.size / zoom,
      devicePixelRatio: real.devicePixelRatio * zoom,
      padding: real.padding / zoom,
      viewPadding: real.viewPadding / zoom,
      viewInsets: real.viewInsets / zoom,
      systemGestureInsets: real.systemGestureInsets / zoom,
    );
    // A mesma árvore com e sem zoom: a janela pode mudar de tamanho sem
    // recriar as telas abertas.
    return FittedBox(
      child: SizedBox.fromSize(
        size: media.size,
        child: MediaQuery(data: media, child: builder(context, media)),
      ),
    );
  }
}
