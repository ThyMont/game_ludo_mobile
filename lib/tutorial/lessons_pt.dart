import '../engine.dart';
import 'tutorial_lesson.dart';

/// As lições em português. (Protótipo: os outros idiomas entram depois que
/// os textos forem aprovados.)
final List<TutorialLesson> lessonsPt = [
  TutorialLesson(
    title: 'Leve as 4 peças ao centro',
    start: (s) => s.board(yours: [0]),
    showRoute: true,
    steps: const [
      WalkRoute(
        'Cada peça dá uma volta no tabuleiro e entra na reta da sua cor.',
      ),
      LessonDone('Quem levar as 4 ao centro primeiro vence.'),
    ],
  ),
  TutorialLesson(
    title: 'Tire 1 ou 6 para sair da base',
    start: (s) => s.board(rivalAt: [30]),
    steps: const [
      YourRoll('Suas peças começam na base. Toque no dado.', 1),
      LessonDone(
        'Saiu! Quando só existe uma jogada possível, a peça anda sozinha.',
      ),
    ],
  ),
  TutorialLesson(
    title: 'Com 6 você joga de novo',
    start: (s) => s.board(yours: [3], rivalAt: [30]),
    steps: const [
      YourRoll(
        'Role o dado.',
        6,
        choose: 'Saiu 6! Escolha: andar 6 casas ou tirar outra peça da base.',
      ),
      YourRoll(
        'Foi um 6, então a vez ainda é sua. Role de novo.',
        2,
        choose: 'Agora escolha qual peça anda 2 casas.',
      ),
      LessonDone('Mas cuidado: com três 6 seguidos, você perde a vez.'),
    ],
  ),
  TutorialLesson(
    title: 'Capture e jogue de novo',
    start: (s) => s.board(yours: [6, 22], rivalAt: [10]),
    steps: [
      YourRoll(
        'Tem um rival 4 casas à frente de uma peça sua. Role o dado.',
        4,
        choose: 'Saiu 4! Toque na peça que alcança o rival.',
        want: (m) => m.isCapture,
        retry: 'Essa jogada vale, mas não captura. Tente com a outra peça.',
      ),
      const LessonDone(
        'O rival voltou para a base, e a captura dá mais uma jogada.',
      ),
    ],
  ),
  TutorialLesson(
    title: 'Estrelas e saídas são seguras',
    start: (s) => s.board(yours: [5, 28], rivalAt: [8]),
    showSafeSquares: true,
    steps: [
      YourRoll(
        'Nas casas marcadas ninguém é capturado. Role o dado.',
        3,
        choose: 'Leve uma peça até a estrela onde está o rival.',
        want: (m) => m.to == 8,
        retry: 'Essa não parou na estrela. Tente com a outra peça.',
      ),
      const LessonDone(
        'Vocês dividem a casa. É um bom lugar para parar com um rival por perto.',
      ),
    ],
  ),
  TutorialLesson(
    title: 'Duas peças juntas se protegem',
    start: (s) => s.board(yours: [15, 18], rivalAt: [14]),
    steps: [
      YourRoll(
        'Um rival vem logo atrás. Role o dado.',
        3,
        choose: 'Junte suas duas peças na mesma casa.',
        want: (m) => m.to == 18,
        retry: 'Assim elas ficam separadas. Mova a peça de trás.',
      ),
      const RivalRoll('Agora é a vez do rival.', 4),
      const LessonDone(
        'Ele caiu na mesma casa e não capturou ninguém. A dupla protege, mas '
        'não fecha o caminho.',
      ),
    ],
  ),
  TutorialLesson(
    title: 'Chegue com o número exato',
    start: (s) => s.board(
      yours: [finishedProgress, finishedProgress, finishedProgress - 3],
      rivalAt: [30],
    ),
    steps: const [
      YourRoll('Faltam 3 casas para o centro. Role o dado.', 5),
      YourRoll(
        'Saiu 5, passou do número: a peça espera. Na próxima vez, role de novo.',
        3,
      ),
      LessonDone('Chegou! Levar uma peça ao centro também dá outra jogada.'),
    ],
  ),
];
