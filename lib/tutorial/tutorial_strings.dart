import '../l10n/strings.dart';

/// Textos do tutorial e da tela "Como jogar", nos quatro idiomas do jogo.
class TutorialStrings {
  const TutorialStrings({
    required this.ruleOf,
    required this.inviteTitle,
    required this.inviteBody,
    required this.learn,
    required this.alreadyKnow,
    required this.skip,
    required this.nextRule,
    required this.finish,
    required this.gotIt,
    required this.watchRoute,
    required this.fullTutorial,
    required this.settingsInfo,
    required this.completed,
    required this.ready,
    required this.whoStarts,
    required this.reviewHint,
    required this.letsPlay,
    required this.goalTitle,
    required this.goalWalk,
    required this.goalDone,
    required this.exitTitle,
    required this.exitRoll,
    required this.exitDone,
    required this.sixTitle,
    required this.sixRoll,
    required this.sixChoose,
    required this.sixAgain,
    required this.sixChooseAgain,
    required this.sixDone,
    required this.captureTitle,
    required this.captureRoll,
    required this.captureChoose,
    required this.captureRetry,
    required this.captureDone,
    required this.safeTitle,
    required this.safeRoll,
    required this.safeChoose,
    required this.safeRetry,
    required this.safeDone,
    required this.pairTitle,
    required this.pairRoll,
    required this.pairChoose,
    required this.pairRetry,
    required this.pairRival,
    required this.pairDone,
    required this.exactTitle,
    required this.exactRoll,
    required this.exactAgain,
    required this.exactDone,
  });

  /// "Regra 2 de 7", para os leitores de tela.
  final String Function(int number, int count) ruleOf;
  final String inviteTitle;
  final String inviteBody;
  final String learn;
  final String alreadyKnow;
  final String skip;
  final String nextRule;
  final String finish;
  final String gotIt;
  final String watchRoute;
  final String fullTutorial;
  final String settingsInfo;
  final String completed;
  final String ready;
  final String whoStarts;
  final String reviewHint;
  final String letsPlay;
  final String goalTitle;
  final String goalWalk;
  final String goalDone;
  final String exitTitle;
  final String exitRoll;
  final String exitDone;
  final String sixTitle;
  final String sixRoll;
  final String sixChoose;
  final String sixAgain;
  final String sixChooseAgain;
  final String sixDone;
  final String captureTitle;
  final String captureRoll;
  final String captureChoose;
  final String captureRetry;
  final String captureDone;
  final String safeTitle;
  final String safeRoll;
  final String safeChoose;
  final String safeRetry;
  final String safeDone;
  final String pairTitle;
  final String pairRoll;
  final String pairChoose;
  final String pairRetry;
  final String pairRival;
  final String pairDone;
  final String exactTitle;
  final String exactRoll;
  final String exactAgain;
  final String exactDone;
}

extension TutorialStringsOf on Strings {
  TutorialStrings get tutorial => switch (language) {
    AppLanguage.pt => _pt,
    AppLanguage.es => _es,
    AppLanguage.fr => _fr,
    _ => _en,
  };
}

String _ptRuleOf(int n, int count) => 'Regra $n de $count';

const _pt = TutorialStrings(
  ruleOf: _ptRuleOf,
  inviteTitle: 'É a sua primeira partida?',
  inviteBody: 'Aprenda as regras jogando, em uns 2 minutos.',
  learn: 'Aprender a jogar',
  alreadyKnow: 'Já sei jogar',
  skip: 'Pular',
  nextRule: 'Próxima regra',
  finish: 'Concluir',
  gotIt: 'Entendi',
  watchRoute: 'Veja o caminho',
  fullTutorial: 'Fazer o tutorial completo',
  settingsInfo: 'Regras e tutorial',
  completed: 'Tutorial concluído',
  ready: 'Pronto para jogar!',
  whoStarts:
      'No começo da partida, todos rolam o dado: quem tirar mais começa.',
  reviewHint: 'Para rever uma regra, toque no ? da tela inicial.',
  letsPlay: 'Vamos jogar',
  goalTitle: 'Leve as 4 peças ao centro',
  goalWalk: 'Cada peça dá uma volta no tabuleiro e entra na reta da sua cor.',
  goalDone: 'Quem levar as 4 ao centro primeiro vence.',
  exitTitle: 'Tire 1 ou 6 para sair da base',
  exitRoll: 'Suas peças começam na base. Para rolar, toque no dado ou em qualquer lugar do tabuleiro.',
  exitDone: 'Saiu! Quando só existe uma jogada possível, a peça anda sozinha.',
  sixTitle: 'Com 6 você joga de novo',
  sixRoll: 'Role o dado.',
  sixChoose: 'Saiu 6! Escolha: andar 6 casas ou tirar outra peça da base.',
  sixAgain: 'Foi um 6, então a vez ainda é sua. Role de novo.',
  sixChooseAgain: 'Agora escolha qual peça anda 2 casas.',
  sixDone: 'Mas cuidado: com três 6 seguidos, você perde a vez.',
  captureTitle: 'Capture e jogue de novo',
  captureRoll: 'Tem um rival 4 casas à frente de uma peça sua. Role o dado.',
  captureChoose: 'Saiu 4! Toque na peça que alcança o rival.',
  captureRetry: 'Essa jogada vale, mas não captura. Tente com a outra peça.',
  captureDone: 'O rival voltou para a base, e a captura dá mais uma jogada.',
  safeTitle: 'Estrelas e saídas são seguras',
  safeRoll: 'Nas casas marcadas ninguém é capturado. Role o dado.',
  safeChoose: 'Leve uma peça até a estrela onde está o rival.',
  safeRetry: 'Essa não parou na estrela. Tente com a outra peça.',
  safeDone:
      'Vocês dividem a casa. É um bom lugar para parar com um rival por perto.',
  pairTitle: 'Duas peças juntas se protegem',
  pairRoll: 'Um rival vem logo atrás. Role o dado.',
  pairChoose: 'Junte suas duas peças na mesma casa.',
  pairRetry: 'Assim elas ficam separadas. Mova a peça de trás.',
  pairRival: 'Agora é a vez do rival.',
  pairDone: 'Ele caiu na mesma casa e não capturou ninguém. A dupla protege, mas não fecha o caminho.',
  exactTitle: 'Chegue com o número exato',
  exactRoll: 'Faltam 3 casas para o centro. Role o dado.',
  exactAgain:
      'Saiu 5, passou do número: a peça espera. Na próxima vez, role de novo.',
  exactDone: 'Chegou! Levar uma peça ao centro também dá outra jogada.',
);

String _enRuleOf(int n, int count) => 'Rule $n of $count';

const _en = TutorialStrings(
  ruleOf: _enRuleOf,
  inviteTitle: 'Is this your first game?',
  inviteBody: 'Learn the rules by playing, in about 2 minutes.',
  learn: 'Learn to play',
  alreadyKnow: 'I know how to play',
  skip: 'Skip',
  nextRule: 'Next rule',
  finish: 'Finish',
  gotIt: 'Got it',
  watchRoute: 'Watch the path',
  fullTutorial: 'Play the full tutorial',
  settingsInfo: 'Rules and tutorial',
  completed: 'Tutorial complete',
  ready: 'Ready to play!',
  whoStarts:
      'At the start of a game, everyone rolls: the highest roll goes first.',
  reviewHint: 'To review a rule, tap the ? on the home screen.',
  letsPlay: 'Let’s play',
  goalTitle: 'Bring all 4 pieces to the center',
  goalWalk:
      'Each piece goes around the board and turns into the lane of its color.',
  goalDone: 'The first to bring all 4 to the center wins.',
  exitTitle: 'Roll a 1 or a 6 to leave the base',
  exitRoll: 'Your pieces start in the base. To roll, tap the die or anywhere on the board.',
  exitDone:
      'It’s out! When only one move is possible, the piece moves by itself.',
  sixTitle: 'A 6 gives you another turn',
  sixRoll: 'Roll the die.',
  sixChoose: 'You got a 6! Choose: move 6 squares or bring out another piece.',
  sixAgain: 'It was a 6, so it’s still your turn. Roll again.',
  sixChooseAgain: 'Now choose which piece moves 2 squares.',
  sixDone: 'But careful: three 6s in a row and you lose your turn.',
  captureTitle: 'Capture and play again',
  captureRoll:
      'A rival is 4 squares ahead of one of your pieces. Roll the die.',
  captureChoose: 'You got a 4! Tap the piece that reaches the rival.',
  captureRetry:
      'That move is allowed, but captures nobody. Try the other piece.',
  captureDone: 'The rival went back to its base, and the capture gives you another turn.',
  safeTitle: 'Stars and starting squares are safe',
  safeRoll: 'Nobody is captured on the marked squares. Roll the die.',
  safeChoose: 'Move a piece to the star where the rival is.',
  safeRetry: 'That one didn’t stop on the star. Try the other piece.',
  safeDone:
      'You share the square. It’s a good place to stop when a rival is near.',
  pairTitle: 'Two pieces together are protected',
  pairRoll: 'A rival is right behind you. Roll the die.',
  pairChoose: 'Put your two pieces on the same square.',
  pairRetry: 'That keeps them apart. Move the piece behind.',
  pairRival: 'Now it’s the rival’s turn.',
  pairDone: 'It landed on the same square and captured nobody. A pair is safe, but doesn’t block the way.',
  exactTitle: 'Finish with the exact number',
  exactRoll: 'The center is 3 squares away. Roll the die.',
  exactAgain:
      'A 5 is too many, so the piece waits. On your next turn, roll again.',
  exactDone:
      'It made it! Bringing a piece to the center also gives you another turn.',
);

String _esRuleOf(int n, int count) => 'Regla $n de $count';

const _es = TutorialStrings(
  ruleOf: _esRuleOf,
  inviteTitle: '¿Es tu primera partida?',
  inviteBody: 'Aprende las reglas jugando, en unos 2 minutos.',
  learn: 'Aprender a jugar',
  alreadyKnow: 'Ya sé jugar',
  skip: 'Saltar',
  nextRule: 'Siguiente regla',
  finish: 'Terminar',
  gotIt: 'Entendido',
  watchRoute: 'Mira el camino',
  fullTutorial: 'Hacer el tutorial completo',
  settingsInfo: 'Reglas y tutorial',
  completed: 'Tutorial terminado',
  ready: '¡Todo listo para jugar!',
  whoStarts:
      'Al empezar la partida, todos tiran el dado: empieza quien saque más.',
  reviewHint: 'Para repasar una regla, toca el ? de la pantalla de inicio.',
  letsPlay: 'Vamos a jugar',
  goalTitle: 'Lleva las 4 fichas al centro',
  goalWalk:
      'Cada ficha da una vuelta al tablero y entra en la recta de su color.',
  goalDone: 'Gana quien lleve primero las 4 al centro.',
  exitTitle: 'Saca un 1 o un 6 para salir de casa',
  exitRoll: 'Tus fichas empiezan en casa. Para tirar, toca el dado o cualquier parte del tablero.',
  exitDone:
      '¡Salió! Cuando solo hay una jugada posible, la ficha se mueve sola.',
  sixTitle: 'Con un 6 tiras otra vez',
  sixRoll: 'Tira el dado.',
  sixChoose: '¡Un 6! Elige: avanzar 6 casillas o sacar otra ficha de casa.',
  sixAgain: 'Fue un 6, así que sigue siendo tu turno. Tira otra vez.',
  sixChooseAgain: 'Ahora elige qué ficha avanza 2 casillas.',
  sixDone: 'Pero cuidado: con tres 6 seguidos pierdes el turno.',
  captureTitle: 'Captura y tira otra vez',
  captureRoll:
      'Hay un rival 4 casillas por delante de una ficha tuya. Tira el dado.',
  captureChoose: '¡Un 4! Toca la ficha que alcanza al rival.',
  captureRetry: 'Esa jugada vale, pero no captura. Prueba con la otra ficha.',
  captureDone: 'El rival volvió a su casa, y la captura te da otra tirada.',
  safeTitle: 'Estrellas y salidas son seguras',
  safeRoll: 'En las casillas marcadas nadie es capturado. Tira el dado.',
  safeChoose: 'Lleva una ficha a la estrella donde está el rival.',
  safeRetry: 'Esa no paró en la estrella. Prueba con la otra ficha.',
  safeDone:
      'Comparten la casilla. Es un buen lugar para parar con un rival cerca.',
  pairTitle: 'Dos fichas juntas se protegen',
  pairRoll: 'Un rival viene justo detrás. Tira el dado.',
  pairChoose: 'Junta tus dos fichas en la misma casilla.',
  pairRetry: 'Así quedan separadas. Mueve la ficha de atrás.',
  pairRival: 'Ahora le toca al rival.',
  pairDone: 'Cayó en la misma casilla y no capturó a nadie. La pareja protege, pero no cierra el paso.',
  exactTitle: 'Llega con el número exacto',
  exactRoll: 'Faltan 3 casillas para el centro. Tira el dado.',
  exactAgain: 'Salió un 5, se pasa: la ficha espera. En tu próximo turno, tira otra vez.',
  exactDone: '¡Llegó! Llevar una ficha al centro también da otra tirada.',
);

String _frRuleOf(int n, int count) => 'Règle $n sur $count';

const _fr = TutorialStrings(
  ruleOf: _frRuleOf,
  inviteTitle: 'C’est votre première partie ?',
  inviteBody: 'Apprenez les règles en jouant, en 2 minutes environ.',
  learn: 'Apprendre à jouer',
  alreadyKnow: 'Je sais déjà jouer',
  skip: 'Passer',
  nextRule: 'Règle suivante',
  finish: 'Terminer',
  gotIt: 'Compris',
  watchRoute: 'Suivez le chemin',
  fullTutorial: 'Faire le tutoriel complet',
  settingsInfo: 'Règles et tutoriel',
  completed: 'Tutoriel terminé',
  ready: 'Prêt à jouer !',
  whoStarts: 'Au début de la partie, tout le monde lance le dé : le plus haut commence.',
  reviewHint: 'Pour revoir une règle, touchez le ? de l’écran d’accueil.',
  letsPlay: 'C’est parti',
  goalTitle: 'Amenez les 4 pions au centre',
  goalWalk: 'Chaque pion fait le tour du plateau, puis entre dans l’allée de sa couleur.',
  goalDone: 'Le premier à amener les 4 au centre gagne.',
  exitTitle: 'Faites 1 ou 6 pour sortir de la base',
  exitRoll: 'Vos pions commencent dans la base. Pour lancer, touchez le dé ou n’importe où sur le plateau.',
  exitDone: 'Il est sorti ! Quand un seul coup est possible, le pion avance tout seul.',
  sixTitle: 'Avec un 6, vous rejouez',
  sixRoll: 'Lancez le dé.',
  sixChoose: 'Un 6 ! Au choix : avancer de 6 cases ou sortir un autre pion.',
  sixAgain: 'C’était un 6, donc c’est encore à vous. Relancez.',
  sixChooseAgain: 'Choisissez maintenant le pion qui avance de 2 cases.',
  sixDone: 'Mais attention : trois 6 de suite et vous perdez votre tour.',
  captureTitle: 'Capturez et rejouez',
  captureRoll: 'Un rival est 4 cases devant l’un de vos pions. Lancez le dé.',
  captureChoose: 'Un 4 ! Touchez le pion qui atteint le rival.',
  captureRetry:
      'Ce coup est permis, mais ne capture rien. Essayez l’autre pion.',
  captureDone: 'Le rival retourne à sa base, et la capture vous fait rejouer.',
  safeTitle: 'Étoiles et départs sont sûrs',
  safeRoll: 'Personne n’est capturé sur les cases marquées. Lancez le dé.',
  safeChoose: 'Amenez un pion sur l’étoile où se trouve le rival.',
  safeRetry: 'Celui-là n’est pas sur l’étoile. Essayez l’autre pion.',
  safeDone: 'Vous partagez la case. Un bon endroit où s’arrêter quand un rival est proche.',
  pairTitle: 'Deux pions ensemble se protègent',
  pairRoll: 'Un rival arrive juste derrière. Lancez le dé.',
  pairChoose: 'Réunissez vos deux pions sur la même case.',
  pairRetry: 'Ils restent séparés. Avancez le pion de derrière.',
  pairRival: 'C’est maintenant au tour du rival.',
  pairDone: 'Il est tombé sur la même case sans rien capturer. La paire protège, mais ne bloque pas le passage.',
  exactTitle: 'Arrivez avec le nombre exact',
  exactRoll: 'Le centre est à 3 cases. Lancez le dé.',
  exactAgain: 'Un 5, c’est trop : le pion attend. Au tour suivant, relancez.',
  exactDone: 'Il est arrivé ! Amener un pion au centre fait aussi rejouer.',
);
