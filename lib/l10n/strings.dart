import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../players.dart';
import '../ui/style/board_style.dart';
import 'strings_en.dart';
import 'strings_es.dart';
import 'strings_fr.dart';
import 'strings_pt.dart';
import '../ui/app_settings.dart' show ScreenRotation, TextSize;

/// Idioma escolhido nas Configurações. [system] segue o celular e, se o
/// idioma dele não estiver entre os nossos, usa o inglês.
enum AppLanguage {
  system(null),
  pt('Português (Brasil)'),
  en('English'),
  es('Español'),
  fr('Français');

  const AppLanguage(this.nativeName);

  /// Nome no próprio idioma, para quem não lê o atual achar o seu.
  final String? nativeName;

  /// Idioma usado quando o do celular não é um dos nossos.
  static const fallback = AppLanguage.en;

  /// O idioma nosso que atende [locales], na ordem de preferência do celular.
  static AppLanguage fromLocales(List<Locale> locales) {
    for (final locale in locales) {
      final match = values.asNameMap()[locale.languageCode];
      if (match != null && match != system) return match;
    }
    return fallback;
  }

  Strings get strings => switch (this) {
    AppLanguage.system => fromLocales(_deviceLocales).strings,
    AppLanguage.pt => const StringsPt(),
    AppLanguage.en => const StringsEn(),
    AppLanguage.es => const StringsEs(),
    AppLanguage.fr => const StringsFr(),
  };

  static List<Locale> get _deviceLocales =>
      WidgetsBinding.instance.platformDispatcher.locales;
}

/// Todos os textos do jogo. Cada idioma é uma subclasse.
abstract class Strings {
  const Strings();

  /// Idioma destes textos (para datas, plural e afins).
  AppLanguage get language;

  // Geral
  String get tagline;
  String get back;
  String get close;
  String get backToMenu;

  // Convite para o app, no fim da partida (só no navegador do Android)
  String get testInvite;
  String get testInviteYes;
  String get storeInvite;
  String get storeInviteYes;
  // O mesmo lugar, no navegador do iPhone e do iPad
  String get homeScreenInvite;
  String get homeScreenInviteYes;

  // Cabeçalho, no navegador do computador
  String get headerTest;
  String get headerTestTitle;
  String get headerTestText;
  String get headerStoreTitle;
  String get headerStoreText;
  String get headerScan;
  String get copyLink;
  String get linkCopied;

  String get notNow;

  String get settings;
  String get loading;
  String get you;
  String colorName(PlayerColor color);

  /// Nome mostrado para [player]: "Você" para a pessoa, a cor para as
  /// máquinas.
  String playerName(Player player) =>
      player.nickname ?? (player.isLocalHuman ? you : colorName(player.color));

  /// "A, B e C".
  String joinNames(List<String> names);

  // Abertura
  String get tapToContinue;

  // Tela inicial
  String get continueGame;
  String get localGame;
  String get onlineSoon;
  String levelSummary(String level, int stars, int maxStars, int xp);
  String get seeProgress;

  // Níveis
  String levelName(int index);

  // Configurações
  String themeLabel(ThemeMode mode);
  String get rotationTitle;
  String rotationLabel(ScreenRotation rotation);
  String get textSizeTitle;
  String textSizeLabel(TextSize size);
  String styleLabel(BoardStyleId id);
  String get theme;
  String get sound;
  String get music;
  String get soundEffects;
  String get vibration;
  String get vibrationInfo;

  // Enviar opinião
  String get feedback;
  String get feedbackInfo;
  String feedbackSubject(String app);

  /// Convite para escrever, no começo do e-mail.
  String get feedbackBody;
  String get noMailApp;
  String get copyEmail;
  String get languageTitle;
  String get languageAuto;
  String get about;
  String aboutApp(String name);
  String versionLabel(String version);
  String get rulesCredits;
  String get inUse;
  String get comingSoon;

  // Personalizar
  String get customize;
  String themeNamed(String name);
  String styleAbout(BoardStyleId id);
  String get useTheme;
  String get freeTheme;
  String get specialTheme;
  String get specialThemes;
  String get specialThemesBeta;
  String get specialThemesTester;
  String get specialThemesLocked;

  String get muted;
  String volumeOf(int value, int max);
  String decrease(String what);
  String increase(String what);

  // Sobre
  List<String> get rules;
  String get aboutBlurb;
  String get howToPlay;
  String get credits;
  String creditsText(String author);

  // Nova partida
  String get newGame;
  String get yourColor;
  String get bots;
  String botCount(int n);
  String setupSummary(String yourColor, List<String> rivals);
  String get everyoneRolls;
  String get startGame;

  // Partida
  String get resignBody;
  String get keepPlaying;
  String get resign;
  String get leaveGame;
  String get saveAndLeave;
  String get yourTurn;
  String get playing;
  String inCenter(int n);
  String get human;
  String get bot;
  String get gameOver;
  String turnOf(String name);

  /// Como [turnOf], para um apelido (sem supor o gênero da pessoa).
  String turnOfNickname(String nickname) => turnOf(nickname);
  String rolled(String who, int value, {required bool isYou});
  String get yourTurnRoll;
  String turnOfRoll(String name);
  String get choosePiece;
  String get rollDice;
  String get wait;
  String starts(String name, {required bool isYou});
  String tie(List<String> names);
  String get whoStarts;
  String get timeUntilStart;
  String get dice;
  String diceShowing(int value);
  String movePiece(int number, String color);

  // Fim de partida
  String get youWon;
  String playerWon(String name);
  String get allPiecesHome;
  String get notThisTime;
  String get playAgain;
  String get rematch;
  String place(int n);
  String homeCount(int n);

  /// Capturas e peças perdidas, os critérios de desempate.
  String tally(int captures, int losses);
  String get secondPlace;

  /// A máquina ganhou: continuar pelo 2º lugar?
  String get keepGoingQuestion;
  String get keepGoing;
  String get seeResults;
  String get endNowBody;
  String get endNow;

  // Progresso
  String get progressTitle;
  String get games;
  String get wins;
  String get winRate;
  String get currentStreak;
  String get bestStreak;
  String get captures;
  String get piecesHome;
  String get resigns;
  String get perMode;
  String vsBots(int n);
  String get howToEarnXp;
  String get rulePlacement;
  String ruleDuel(int xp);
  String rulePerPiece(int capture, int home);
  String get ruleStreak;
  String get ruleResign;
  String get levels;
  String get noneYet;
  String winsOf(int wins, int games, int percent);
  String get maxLevel;
  String xpToLevel(int xp, String level);
  String xpToStar(int xp);
  String placementXp(int xp);
  String capturesXp(int xp);
  String piecesHomeXp(int xp);
  String streakXp(int streak, int xp);
  String newLevel(String level);
  String newStar(String level);

  // Perfil
  String get profileTitle;
  String get editProfile;
  String get nickname;
  String get nicknameHint;
  String get preferredColor;
  String get preferredColorInfo;
  String playsAs(PlayerColor color);
  String get preferredSelected;
  String get onlyThisGame;

  // Primeira abertura: a cor do peão
  String get firstColorTitle;
  String get firstColorInfo;
  String get firstColorDone;

  /// Marca da cor preferida, para leitores de tela.
  String get preferred;
  String get save;
  String get cancel;
  String get defaultPlayer;
  String get backupTitle;
  String get backupBody;

  // Política de privacidade
  String get privacyPolicy;
  String get privacySubtitle;
  String get privacyUpdated;

  /// Seções (título, texto). [email] vazio esconde a linha do e-mail.
  List<(String, String)> privacySections({
    required String app,
    required String author,
    required String email,
  });
}

/// Os textos no idioma escolhido, para as telas.
extension StringsContext on BuildContext {
  /// Quem lê por aqui é reconstruído quando o idioma muda.
  Strings get s =>
      dependOnInheritedWidgetOfExactType<StringsScope>()?.strings ??
      AppLanguage.system.strings;
}

/// Entrega os textos do idioma escolhido para as telas abaixo.
class StringsScope extends InheritedWidget {
  const StringsScope({super.key, required this.strings, required super.child});

  final Strings strings;

  @override
  bool updateShouldNotify(StringsScope oldWidget) =>
      strings.language != oldWidget.strings.language;
}
