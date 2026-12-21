/// Geometria lógica do tabuleiro de ludo (sem nada de desenho).
///
/// Cada peça guarda só o seu **progresso**, contado a partir da casa de saída
/// da sua cor:
///
/// * [inBase] (-1): na base, ainda não entrou no jogo;
/// * 0 a [lastTrackProgress] (50): no percurso comum de [trackLength] casas;
/// * [firstHomeProgress] (51) a 55: na reta final da própria cor, onde
///   ninguém mais entra;
/// * [finishedProgress] (56): chegou ao centro.
library;

/// Cores dos jogadores, em sentido horário. A ordem define a casa de saída
/// de cada cor no percurso comum.
enum PlayerColor {
  red,
  green,
  yellow,
  blue;

  /// Índice absoluto, no percurso comum, da casa de saída desta cor.
  int get startSquare => index * squaresPerSide;
}

/// Casas do percurso comum (o "anel" em volta do tabuleiro).
const int trackLength = 52;

/// Distância entre as casas de saída de duas cores vizinhas.
const int squaresPerSide = trackLength ~/ 4;

/// Peças por jogador.
const int piecesPerPlayer = 4;

const int inBase = -1;
const int lastTrackProgress = trackLength - 2; // 50
const int firstHomeProgress = lastTrackProgress + 1; // 51
const int finishedProgress = firstHomeProgress + 5; // 56

/// Casas "estrela": 8 casas depois de cada saída.
const List<int> starSquares = [8, 21, 34, 47];

/// Casa absoluta do percurso comum onde está uma peça com esse progresso,
/// ou `null` se ela estiver na base, na reta final ou no centro.
int? absoluteSquare(PlayerColor color, int progress) {
  if (progress < 0 || progress > lastTrackProgress) return null;
  return (color.startSquare + progress) % trackLength;
}
