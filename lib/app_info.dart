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
/// Manter a versão igual à do pubspec.yaml.
abstract final class AppInfo {
  static const name = 'V-Ludo';

  /// Fase atual. No lançamento, trocar para [ReleasePhase.launch].
  static const phase = ReleasePhase.beta;

  static const version = '0.1.0';
  static const author = 'Thyago Monteiro';
  static const year = 2026;

  /// E-mail de contato da política de privacidade (obrigatório na Play
  /// Store). Vazio esconde a linha.
  static const contactEmail = 'contato.thymont@gmail.com';
}
