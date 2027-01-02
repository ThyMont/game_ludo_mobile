/// Para onde o convite leva.
enum AppInviteKind {
  /// Até o lançamento: os passos para entrar no teste fechado.
  closedTest,

  /// Depois do lançamento: a página do app na loja.
  store,

  /// No iPhone e no iPad: os passos para salvar na tela de início.
  homeScreen,
}

/// O convite do cabeçalho, no computador: [kind] e o endereço que o celular
/// abre ([link]), que mostra os passos do teste ou o botão da loja.
typedef HeaderInvite = ({AppInviteKind kind, Uri link});

/// Convite para baixar o app, feito a quem joga no navegador do Android, ou
/// para salvar o jogo na tela de início, no iPhone e no iPad.
///
/// Quem decide se ele aparece é a página (`web/convite/convite.js`).
abstract interface class AppInvite {
  /// O convite a mostrar no fim da partida (null: nenhum, ou já recusado).
  AppInviteKind? get card;

  /// O convite a mostrar na tela inicial (null: nenhum, ou já dispensado).
  AppInviteKind? get homeCard;

  /// O convite do cabeçalho (null: não é um computador).
  HeaderInvite? get header;

  /// A pessoa quer o app.
  void accept();

  /// "Agora não" no fim da partida: o convite não volta, nem na tela inicial.
  void dismiss();

  /// Dispensado na tela inicial: ainda aparece no fim da próxima partida.
  void dismissHome();
}
