/// Partes do app que já têm lugar na tela inicial, mas ainda não existem.
///
/// Desligada, a função não aparece e a tela se arruma sem ela. Para ligar,
/// trocar para true aqui e abrir a tela nova em home_screen.dart (os
/// botões hoje não levam a lugar nenhum).
class AppFeatures {
  const AppFeatures({this.characters = false, this.shop = false});

  /// Escolha de personagens no lugar dos peões.
  final bool characters;

  /// Loja.
  final bool shop;

  /// O que está ligado no app.
  static const current = AppFeatures();
}
