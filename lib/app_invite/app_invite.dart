/// Para onde o convite leva.
enum AppInviteKind {
  /// Até o lançamento: os passos para entrar no teste fechado.
  closedTest,

  /// Depois do lançamento: a página do app na loja.
  store,

  /// No iPhone e no iPad: os passos para salvar na tela de início.
  homeScreen,
}

/// Convite para baixar o app, feito a quem joga no navegador do Android, ou
/// para salvar o jogo na tela de início, no iPhone e no iPad.
///
/// Quem decide se ele aparece é a página (`web/convite/convite.js`).
abstract interface class AppInvite {
  /// O convite a mostrar no fim da partida (null: nenhum, ou já recusado).
  AppInviteKind? get card;

  /// A pessoa quer o app.
  void accept();

  /// "Agora não": o cartão não volta.
  void dismiss();
}
