/// O que a pessoa usa como peça. Só muda o visual, nunca as regras.
///
/// Os nomes vão para o aparelho e para o servidor online: não renomear.
enum PieceCharacter {
  /// O peão de sempre.
  pin,
  frog,
  dragon,
  wizard,
  astronaut,
  ninja,
  alien,
  robot,
  octopus;

  /// O personagem com esse nome; ausente ou desconhecido (de uma versão mais
  /// nova do app) vira o peão.
  static PieceCharacter parse(Object? name) => values.asNameMap()[name] ?? pin;
}
