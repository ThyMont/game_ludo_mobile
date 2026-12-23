/// Fase de publicação do app.
enum ReleasePhase {
  /// Teste fechado: todos os temas livres, e o aparelho fica marcado como
  /// de testador.
  beta,

  /// Lançamento: os temas especiais têm cadeado, menos para quem testou.
  launch,
}

/// Dados do app mostrados na tela "Sobre".
///
/// A versão não fica aqui: vem do pacote instalado (app_version.dart).
abstract final class AppInfo {
  static const name = 'V-Ludo';

  /// Fase atual. No lançamento, trocar para [ReleasePhase.launch].
  static const phase = ReleasePhase.beta;

  /// Página do app na Play Store. O pacote é o da versão dos jogadores.
  static const storeUrl =
      'https://play.google.com/store/apps/details?id=com.thymont.ludo';

  static const author = 'Thyago Monteiro';
  static const year = 2026;

  /// E-mail de contato da política de privacidade (obrigatório na Play
  /// Store). Vazio esconde a linha.
  static const contactEmail = 'contato.thymont@gmail.com';
}
