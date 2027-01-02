/// Para onde o convite leva.
enum AppInviteKind {
  /// Até o lançamento: os passos para entrar no teste fechado.
  closedTest,

  /// Depois do lançamento: a página do app na loja.
  store,
}

/// Convite para baixar o app, feito a quem joga no navegador do Android.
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
