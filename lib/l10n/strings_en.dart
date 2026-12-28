import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../ui/style/board_style.dart';
import 'strings.dart';
import '../ui/app_settings.dart' show ScreenRotation, TextSize;

/// English. Also used when the phone's language isn't one of ours.
class StringsEn extends Strings {
  const StringsEn();

  @override
  AppLanguage get language => AppLanguage.en;

  @override
  String get tagline => 'Ludo with friends';
  @override
  String get back => 'Back';
  @override
  String get close => 'Close';
  @override
  String get backToMenu => 'Back to menu';
  @override
  String get settings => 'Settings';
  @override
  String get loading => 'Loading';
  @override
  String get you => 'You';
  @override
  String colorName(PlayerColor color) => switch (color) {
    PlayerColor.red => 'Red',
    PlayerColor.green => 'Green',
    PlayerColor.yellow => 'Yellow',
    PlayerColor.blue => 'Blue',
  };
  @override
  String joinNames(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

  @override
  String get tapToContinue => 'Tap to continue';

  @override
  String get continueGame => 'Continue game';
  @override
  String get localGame => 'Play offline';
  @override
  String get onlineSoon => 'Online (coming soon)';
  @override
  String levelSummary(String level, int stars, int maxStars, int xp) =>
      'Level $level, $stars of $maxStars stars, $xp XP.';
  @override
  String get seeProgress => 'See progress';

  @override
  String levelName(int index) =>
      const ['Beginner', 'Apprentice', 'Strategist', 'Master', 'Legend'][index];

  @override
  String get rotationTitle => 'Screen rotation';
  @override
  String rotationLabel(ScreenRotation rotation) => switch (rotation) {
    ScreenRotation.auto => 'Auto',
    ScreenRotation.landscape => 'Landscape',
    ScreenRotation.portrait => 'Portrait',
  };
  @override
  String get textSizeTitle => 'Text size';
  @override
  String textSizeLabel(TextSize size) => switch (size) {
    TextSize.small => 'Small',
    TextSize.medium => 'Medium',
    TextSize.large => 'Large',
  };
  @override
  String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'System',
    ThemeMode.light => 'Light',
    ThemeMode.dark => 'Dark',
  };
  @override
  String styleLabel(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'Classic',
    BoardStyleId.wood => 'Wood',
    BoardStyleId.neon => 'Neon',
    BoardStyleId.candy => 'Candy',
    BoardStyleId.dogs => 'Dogs',
    BoardStyleId.elements => 'Elements',
  };
  @override
  String get theme => 'Light or dark';
  @override
  String get sound => 'Sound';
  @override
  String get music => 'Music';
  @override
  String get soundEffects => 'Sound effects';
  @override
  String get vibration => 'Vibration';
  @override
  String get vibrationInfo => 'On your turn, your roll and captures';
  @override
  String get feedback => 'Send feedback';
  @override
  String get feedbackInfo => 'Ideas or problems, by email';
  @override
  String feedbackSubject(String app) => 'Feedback about $app';
  @override
  String get feedbackBody => 'Tell us what you think or what went wrong:';
  @override
  String get noMailApp =>
      'We couldn’t find an email app on this device. Write to:';
  @override
  String get copyEmail => 'Copy email';
  @override
  String get languageTitle => 'Language';
  @override
  String get languageAuto => 'Automatic';
  @override
  String get about => 'About';
  @override
  String aboutApp(String name) => 'About $name';
  @override
  String versionLabel(String version) => 'Version $version';
  @override
  String get rulesCredits => 'Rules and credits';
  @override
  String get inUse => 'In use';
  @override
  String get comingSoon => 'Coming soon';
  @override
  String get customize => 'Customize';
  @override
  String themeNamed(String name) => '$name theme';
  @override
  String styleAbout(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'The ludo you know, with depth',
    BoardStyleId.wood => 'A carved board and footprints along the way',
    BoardStyleId.neon => 'Lights that leave a trail in the dark',
    BoardStyleId.candy => 'Sprinkles wherever the piece goes',
    BoardStyleId.dogs => 'Every color is a dog',
    BoardStyleId.elements => 'Fire, earth, air and water',
  };
  @override
  String get characters => 'Characters';
  @override
  String characterName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Pawn',
    PieceCharacter.frog => 'Frog',
    PieceCharacter.dragon => 'Little dragon',
    PieceCharacter.wizard => 'Wizard',
    PieceCharacter.astronaut => 'Astronaut',
    PieceCharacter.ninja => 'Ninja cat',
    PieceCharacter.alien => 'Alien',
    PieceCharacter.robot => 'Robot',
    PieceCharacter.octopus => 'Pirate octopus',
  };
  @override
  String captureName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Shove',
    PieceCharacter.frog => 'Tongue snap',
    PieceCharacter.dragon => 'Fire breath',
    PieceCharacter.wizard => 'Spell',
    PieceCharacter.astronaut => 'Rocket',
    PieceCharacter.ninja => 'Lightning strike',
    PieceCharacter.alien => 'Abduction',
    PieceCharacter.robot => 'Claw',
    PieceCharacter.octopus => 'Cannon',
  };
  @override
  String captureAbout(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Jumps on the piece and shoves it back to base.',
    PieceCharacter.frog =>
      'Pulls the piece in, swallows it and spits it back to base.',
    PieceCharacter.dragon => 'The piece gets toasted and runs back to base.',
    PieceCharacter.wizard =>
      'The piece vanishes in smoke and reappears dizzy at base.',
    PieceCharacter.astronaut =>
      'A rocket picks up the piece and takes it to base.',
    PieceCharacter.ninja => 'Vanishes, strikes and sends the piece spinning.',
    PieceCharacter.alien => 'The saucer beam carries the piece back to base.',
    PieceCharacter.robot => 'Grabs the piece and drops it at its base.',
    PieceCharacter.octopus =>
      'Loads the piece in a cannon and fires it to base.',
  };
  @override
  String get useTheme => 'Use';
  @override
  String get freeTheme => 'Free';
  @override
  String get specialTheme => 'Special';
  @override
  String get specialThemes => 'Special themes';
  @override
  String get specialThemesBeta =>
      'A gift for our testers: they stay yours, even after launch.';
  @override
  String get specialThemesTester => 'A gift for testing the game. Thank you!';
  @override
  String get specialThemesLocked => 'Almost here. Tap to take a peek.';
  @override
  String get muted => 'muted';
  @override
  String volumeOf(int value, int max) => '$value of $max';
  @override
  String decrease(String what) => 'Lower ${what.toLowerCase()}';
  @override
  String increase(String what) => 'Raise ${what.toLowerCase()}';

  @override
  List<String> get rules => const [
    'Each player has 4 pieces. The first to bring all of them to the center '
        'wins.',
    'With 3 or 4 players, the game goes on until 2nd place is decided. Ties '
        'are broken by pieces in the center, captures and pieces lost.',
    'A piece only leaves its base with a 1 or a 6.',
    'Rolling a 6 gives you another turn. Three 6s in a row lose the turn.',
    'Landing on an opponent sends that piece back to its base and gives you '
        'another turn.',
    'Starting squares and stars are safe: nobody can be captured there.',
    'Two or more pieces of the same color on one square are protected.',
    'You need the exact number to enter the center. Getting there also gives '
        'you another turn.',
  ];
  @override
  String get aboutBlurb =>
      'The classic board game for 2 to 4 players. Play against 1 to 3 '
      'computer opponents or online with your friends.';
  @override
  String get howToPlay => 'How to play';
  @override
  String get credits => 'Credits';
  @override
  String creditsText(String author) =>
      'Developed by $author.\nMade with Flutter.';

  @override
  String get newGame => 'New game';
  @override
  String get yourColor => 'Your color';
  @override
  String get bots => 'Opponents';
  @override
  String botCount(int n) => n == 1 ? '1 opponent' : '$n opponents';
  @override
  String setupSummary(String yourColor, List<String> rivals) =>
      'You ($yourColor) against ${joinNames(rivals)}.';
  @override
  String get everyoneRolls => 'Everyone rolls: the highest roll starts.';
  @override
  String get startGame => 'Start game';

  @override
  String get resignQuestion => 'Give up this game?';
  @override
  String get resignBody =>
      'The game will end and can’t be resumed. '
      'To just pause, use the back arrow.';
  @override
  String get keepPlaying => 'Keep playing';
  @override
  String get resign => 'Give up';
  @override
  String get resignTooltip => 'Give up this game';
  @override
  String get yourTurn => 'Your turn';
  @override
  String get playing => 'Playing';
  @override
  String inCenter(int n) => '$n in the center';
  @override
  String get human => 'Person';
  @override
  String get bot => 'Computer';
  @override
  String get gameOver => 'Game over';
  @override
  String turnOf(String name) => '$name’s turn…';
  @override
  String rolled(String who, int value, {required bool isYou}) =>
      '$who rolled $value! Tap a highlighted piece.';
  @override
  String get yourTurnRoll => 'Your turn: roll the die.';
  @override
  String turnOfRoll(String name) => '$name’s turn: roll the die.';
  @override
  String get choosePiece => 'Choose a piece';
  @override
  String get rollDice => 'Roll';
  @override
  String get wait => 'Wait';
  @override
  String starts(String name, {required bool isYou}) =>
      isYou ? 'You start!' : '$name starts!';
  @override
  String tie(List<String> names) => 'Tie! ${joinNames(names)} roll again.';
  @override
  String get whoStarts => 'Who starts?';
  @override
  String get timeUntilStart => 'Time until the game starts';
  @override
  String get dice => 'Die';
  @override
  String diceShowing(int value) => 'Die showing $value';
  @override
  String movePiece(int number, String color) =>
      'Move piece $number (${color.toLowerCase()})';

  @override
  String get youWon => 'You won!';
  @override
  String playerWon(String name) => '$name won';
  @override
  String get allPiecesHome => 'All 4 of your pieces reached the center.';
  @override
  String get notThisTime => 'Not this time. How about a rematch?';
  @override
  String get playAgain => 'Play again';
  @override
  String get rematch => 'Rematch';
  @override
  String place(int n) => switch (n) {
    1 => '1st',
    2 => '2nd',
    3 => '3rd',
    _ => '${n}th',
  };
  @override
  String homeCount(int n) => '$n/4 in the center';
  @override
  String tally(int captures, int losses) =>
      '${captures == 1 ? '1 capture' : '$captures captures'} · $losses lost';
  @override
  String get secondPlace => 'You finished in 2nd place.';
  @override
  String get keepGoingQuestion => 'Keep playing for 2nd place?';
  @override
  String get keepGoing => 'Keep playing';
  @override
  String get seeResults => 'See results';
  @override
  String get endNowQuestion => 'End the game?';
  @override
  String get endNowBody => 'Your current placement will count.';
  @override
  String get endNow => 'End game';

  @override
  String get progressTitle => 'Your progress';
  @override
  String get games => 'Games';
  @override
  String get wins => 'Wins';
  @override
  String get winRate => 'Win rate';
  @override
  String get currentStreak => 'Current streak';
  @override
  String get bestStreak => 'Best streak';
  @override
  String get captures => 'Captures';
  @override
  String get piecesHome => 'Pieces home';
  @override
  String get resigns => 'Given up';
  @override
  String get perMode => 'By game type';
  @override
  String vsBots(int n) =>
      n == 1 ? 'Against 1 opponent' : 'Against $n opponents';
  @override
  String get howToEarnXp => 'How to earn XP';
  @override
  String get rulePlacement =>
      '1st place: 100 · 2nd: 50 · 3rd: 25 (last place scores nothing)';
  @override
  String ruleDuel(int xp) => 'Win against 1 opponent: $xp';
  @override
  String rulePerPiece(int capture, int home) =>
      'Each capture: +$capture · each piece home: +$home';
  @override
  String get ruleStreak => 'Winning streak: +10% per win, up to +50%';
  @override
  String get ruleResign => 'Giving up counts as a loss';
  @override
  String get levels => 'Levels';
  @override
  String get noneYet => 'none yet';
  @override
  String winsOf(int wins, int games, int percent) =>
      '$wins of $games  ·  $percent%';
  @override
  String get maxLevel => 'Top level';
  @override
  String xpToLevel(int xp, String level) => '$xp XP to $level';
  @override
  String xpToStar(int xp) => '$xp XP to the next star';
  @override
  String placementXp(int xp) => 'Placement +$xp';
  @override
  String capturesXp(int xp) => 'Captures +$xp';
  @override
  String piecesHomeXp(int xp) => 'Pieces home +$xp';
  @override
  String streakXp(int streak, int xp) => 'Streak of $streak +$xp';
  @override
  String newLevel(String level) => 'New level: $level!';
  @override
  String newStar(String level) => 'New star in $level!';

  // Perfil
  @override
  String get profileTitle => 'Profile';
  @override
  String get editProfile => 'Edit profile';
  @override
  String get nickname => 'Nickname';
  @override
  String get nicknameHint => 'What should we call you';
  @override
  String get preferredColor => 'Favorite color';
  @override
  String get preferredColorInfo =>
      'You always play with it, online too. Everyone sees their own color on their phone.';
  @override
  String playsAs(PlayerColor color) =>
      'Plays as ${colorName(color).toLowerCase()}';
  @override
  String get preferredSelected => 'Your favorite color is already selected.';
  @override
  String get onlyThisGame =>
      'Just for this game. Your favorite stays the same.';
  @override
  String get firstColorTitle => 'What color is your pawn?';
  @override
  String get firstColorInfo =>
      'You always play with it. Change it anytime: tap your name on the home screen.';
  @override
  String get firstColorDone => 'Start';
  @override
  String get preferred => 'Favorite';
  @override
  String get save => 'Save';
  @override
  String get cancel => 'Cancel';
  @override
  String get defaultPlayer => 'Player';
  @override
  String get backupTitle => 'Cloud backup';
  @override
  String get backupBody =>
      'So you never lose your progress when you change phones, your profile will be linkable to an account.';

  // Política de privacidade
  @override
  String get privacyPolicy => 'Privacy policy';
  @override
  String get privacySubtitle => 'How V-Ludo handles your data';
  @override
  String get privacyUpdated => 'Last updated December 26, 2026';
  @override
  List<(String, String)> privacySections({
    required String app,
    required String author,
    required String email,
  }) => [
    (
      'Summary',
      '$app does not sell personal data and has no ads. Against the computer, everything stays on your device. In online mode, the game sends our server only what is needed for the match to happen.',
    ),
    (
      'What is saved on your device',
      'Your preferences (theme, board style, language, volume and text size), the game in progress, your progress (XP, level, statistics and the history of your last 200 games), your profile (nickname, favorite color and a random code created on the device itself) and, if it applies, a mark showing that you took part in testing the game. If you play online, the device also keeps the room code and a key to rejoin the match if your connection drops. In the browser version, all of this stays only in your browser. If Android backup is on, Google may keep a copy of this data in your account, to restore it when you reinstall the app.',
    ),
    (
      'Online mode',
      'When you play online, the app sends the server your nickname, your favorite color and your moves. Your nickname is shown to the other players in the same room. The server keeps the room only in memory while the match is on, and deletes it within 10 minutes after everyone leaves. We do not ask you to sign up and we do not keep a history of online matches.',
    ),
    (
      'Where the server is',
      'The server is hosted by Fly.io in the United States. Like any internet service, it receives your device’s IP address so it can reply, and Fly.io may keep technical logs for a limited time for security and operation. We do not use your IP address to identify you.',
    ),
    (
      'Ads and third parties',
      'There are no ads and no analytics or tracking tools. Apart from the server hosting, we share no data with other companies.',
    ),
    (
      'Permissions',
      '$app only uses internet access, for online mode. It does not ask for access to your contacts, location, camera, microphone, photos or files.',
    ),
    (
      'Children',
      'V-Ludo is meant for people aged 13 and over. We do not ask for age or sign-up, and online mode shows only the chosen nickname. We recommend not using your real name as a nickname.',
    ),
    (
      'How to delete your data',
      'To delete everything from your device, uninstall the app or clear its data in your phone settings. In the browser, clear the site data. Online match data disappears from the server on its own when the room ends.',
    ),
    (
      'Your rights',
      'Since we keep no personal data after a match ends, we hold no data about you to access, correct or delete. If you have questions or want to exercise your rights, contact us below.',
    ),
    (
      'Changes to this policy',
      'When the game gets accounts, cloud backup, rankings or ads, this policy will be updated first. It will explain which data is used and why, and you will be able to choose whether to use those features.',
    ),
    (
      'Contact',
      'Responsible: $author.${email.isEmpty ? '' : ' Email: $email. If you send feedback from the app, the message goes out from your own email and already includes the app version and your device’s model and system. You can see and delete all of it before sending.'}',
    ),
  ];
}
