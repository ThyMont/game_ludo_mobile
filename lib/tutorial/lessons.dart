import '../engine.dart';
import 'tutorial_lesson.dart';
import 'tutorial_strings.dart';

/// As lições, na ordem do tutorial, com os textos de [t].
List<TutorialLesson> tutorialLessons(TutorialStrings t) => [
  TutorialLesson(
    title: t.goalTitle,
    start: (s) => s.board(yours: [0]),
    showRoute: true,
    steps: [WalkRoute(t.goalWalk), LessonDone(t.goalDone)],
  ),
  TutorialLesson(
    title: t.exitTitle,
    start: (s) => s.board(rivalAt: [30]),
    steps: [YourRoll(t.exitRoll, 1), LessonDone(t.exitDone)],
  ),
  TutorialLesson(
    title: t.sixTitle,
    start: (s) => s.board(yours: [3], rivalAt: [30]),
    steps: [
      YourRoll(t.sixRoll, 6, choose: t.sixChoose),
      YourRoll(t.sixAgain, 2, choose: t.sixChooseAgain),
      LessonDone(t.sixDone),
    ],
  ),
  TutorialLesson(
    title: t.captureTitle,
    start: (s) => s.board(yours: [6, 22], rivalAt: [10]),
    steps: [
      YourRoll(
        t.captureRoll,
        4,
        choose: t.captureChoose,
        want: (m) => m.isCapture,
        retry: t.captureRetry,
      ),
      LessonDone(t.captureDone),
    ],
  ),
  TutorialLesson(
    title: t.safeTitle,
    start: (s) => s.board(yours: [5, 28], rivalAt: [8]),
    showSafeSquares: true,
    steps: [
      YourRoll(
        t.safeRoll,
        3,
        choose: t.safeChoose,
        want: (m) => m.to == 8,
        retry: t.safeRetry,
      ),
      LessonDone(t.safeDone),
    ],
  ),
  TutorialLesson(
    title: t.pairTitle,
    start: (s) => s.board(yours: [15, 18], rivalAt: [14]),
    steps: [
      YourRoll(
        t.pairRoll,
        3,
        choose: t.pairChoose,
        want: (m) => m.to == 18,
        retry: t.pairRetry,
      ),
      RivalRoll(t.pairRival, 4),
      LessonDone(t.pairDone),
    ],
  ),
  TutorialLesson(
    title: t.exactTitle,
    start: (s) => s.board(
      yours: [finishedProgress, finishedProgress, finishedProgress - 3],
      rivalAt: [30],
    ),
    steps: [
      YourRoll(t.exactRoll, 5),
      YourRoll(t.exactAgain, 3),
      LessonDone(t.exactDone),
    ],
  ),
];
