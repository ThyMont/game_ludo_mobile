/// Regras configuráveis da partida.
///
/// O padrão segue o ludo clássico, com saída da base também no 1. Cada opção
/// pode ser trocada para testar variações sem mexer no motor.
///
/// Ao mudar uma regra do padrão, veja `online_protocol.dart`: um app antigo
/// se perderia nas partidas online.
class RuleSet {
  const RuleSet({
    this.exitRolls = const {1, 6},
    this.extraTurnOnSix = true,
    this.maxConsecutiveSixes = 3,
    this.extraTurnOnCapture = true,
    this.extraTurnOnFinish = true,
    this.startSquaresAreSafe = true,
    this.starSquaresAreSafe = true,
    this.pairsAreSafe = true,
    this.playForSecond = true,
  });

  /// Valores do dado que tiram uma peça da base.
  ///
  /// O 1 só tira a peça: a jogada extra continua sendo do 6.
  final Set<int> exitRolls;

  /// Tirar 6 dá direito a jogar de novo.
  final bool extraTurnOnSix;

  /// Ao tirar 6 esta quantidade de vezes seguidas, o jogador perde a vez
  /// (sem mover na última rolagem). Use 0 para desligar.
  final int maxConsecutiveSixes;

  /// Capturar uma peça dá direito a jogar de novo.
  final bool extraTurnOnCapture;

  /// Levar uma peça ao centro dá direito a jogar de novo.
  final bool extraTurnOnFinish;

  /// As casas de saída de todas as cores são seguras (sem captura).
  final bool startSquaresAreSafe;

  /// As casas estrela são seguras (sem captura).
  final bool starSquaresAreSafe;

  /// Duas ou mais peças da mesma cor na mesma casa ficam protegidas: quem
  /// cai ali não captura nenhuma delas.
  final bool pairsAreSafe;

  /// Depois do 1º lugar, os outros seguem jogando até sair o 2º. Desligado,
  /// a partida acaba no 1º.
  final bool playForSecond;

  static const classic = RuleSet();
}
