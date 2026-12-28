import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../ui/style/board_style.dart';
import 'strings.dart';
import '../ui/app_settings.dart' show ScreenRotation, TextSize;

/// Français.
class StringsFr extends Strings {
  const StringsFr();

  @override
  AppLanguage get language => AppLanguage.fr;

  @override
  String get tagline => 'Ludo entre amis';
  @override
  String get back => 'Retour';
  @override
  String get close => 'Fermer';
  @override
  String get backToMenu => 'Retour au menu';
  @override
  String get settings => 'Réglages';
  @override
  String get loading => 'Chargement';
  @override
  String get you => 'Vous';
  @override
  String colorName(PlayerColor color) => switch (color) {
    PlayerColor.red => 'Rouge',
    PlayerColor.green => 'Vert',
    PlayerColor.yellow => 'Jaune',
    PlayerColor.blue => 'Bleu',
  };
  @override
  String joinNames(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} et ${names.last}';

  @override
  String get tapToContinue => 'Touchez pour continuer';

  @override
  String get continueGame => 'Reprendre la partie';
  @override
  String get localGame => 'Jouer hors ligne';
  @override
  String get onlineSoon => 'En ligne (bientôt)';
  @override
  String levelSummary(String level, int stars, int maxStars, int xp) =>
      'Niveau $level, $stars étoiles sur $maxStars, $xp XP.';
  @override
  String get seeProgress => 'Voir la progression';

  @override
  String levelName(int index) =>
      const ['Débutant', 'Apprenti', 'Stratège', 'Maître', 'Légende'][index];

  @override
  String get rotationTitle => 'Rotation de l’écran';
  @override
  String rotationLabel(ScreenRotation rotation) => switch (rotation) {
    ScreenRotation.auto => 'Auto',
    ScreenRotation.landscape => 'Paysage',
    ScreenRotation.portrait => 'Portrait',
  };
  @override
  String get textSizeTitle => 'Taille du texte';
  @override
  String textSizeLabel(TextSize size) => switch (size) {
    TextSize.small => 'Petit',
    TextSize.medium => 'Moyen',
    TextSize.large => 'Grand',
  };
  @override
  String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Système',
    ThemeMode.light => 'Clair',
    ThemeMode.dark => 'Sombre',
  };
  @override
  String styleLabel(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'Classique',
    BoardStyleId.wood => 'Bois',
    BoardStyleId.neon => 'Néon',
    BoardStyleId.candy => 'Bonbon',
    BoardStyleId.dogs => 'Chiens',
    BoardStyleId.elements => 'Éléments',
  };
  @override
  String get theme => 'Clair ou sombre';
  @override
  String get sound => 'Son';
  @override
  String get music => 'Musique';
  @override
  String get soundEffects => 'Effets sonores';
  @override
  String get vibration => 'Vibration';
  @override
  String get vibrationInfo => 'À ton tour, sur ton dé et aux captures';
  @override
  String get feedback => 'Donner ton avis';
  @override
  String get feedbackInfo => 'Idées ou problèmes, par e-mail';
  @override
  String feedbackSubject(String app) => 'Avis sur $app';
  @override
  String get feedbackBody =>
      'Dis-nous ce que tu en penses ou ce qui n’a pas marché :';
  @override
  String get noMailApp =>
      'Aucune application d’e-mail trouvée sur cet appareil. Écris à :';
  @override
  String get copyEmail => 'Copier l’e-mail';
  @override
  String get languageTitle => 'Langue';
  @override
  String get languageAuto => 'Automatique';
  @override
  String get about => 'À propos';
  @override
  String aboutApp(String name) => 'À propos de $name';
  @override
  String versionLabel(String version) => 'Version $version';
  @override
  String get rulesCredits => 'Règles et crédits';
  @override
  String get inUse => 'Utilisé';
  @override
  String get comingSoon => 'Bientôt';
  @override
  String get customize => 'Personnaliser';
  @override
  String themeNamed(String name) => 'Thème $name';
  @override
  String styleAbout(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'Le ludo de toujours, en relief',
    BoardStyleId.wood => 'Plateau sculpté et empreintes en chemin',
    BoardStyleId.neon => 'Des lumières qui laissent une traînée',
    BoardStyleId.candy => 'Des bonbons au passage du pion',
    BoardStyleId.dogs => 'Chaque couleur est un chien',
    BoardStyleId.elements => 'Feu, terre, air et eau',
  };
  @override
  String get characters => 'Personnages';
  @override
  String characterName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Pion',
    PieceCharacter.frog => 'Grenouille',
    PieceCharacter.dragon => 'Petit dragon',
    PieceCharacter.wizard => 'Petit mage',
    PieceCharacter.astronaut => 'Astronaute',
    PieceCharacter.ninja => 'Chat ninja',
    PieceCharacter.alien => 'Alien',
    PieceCharacter.robot => 'Robot',
    PieceCharacter.octopus => 'Poulpe pirate',
  };
  @override
  String captureName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Poussée',
    PieceCharacter.frog => 'Coup de langue',
    PieceCharacter.dragon => 'Souffle de feu',
    PieceCharacter.wizard => 'Sortilège',
    PieceCharacter.astronaut => 'Fusée',
    PieceCharacter.ninja => 'Coup éclair',
    PieceCharacter.alien => 'Enlèvement',
    PieceCharacter.robot => 'Pince',
    PieceCharacter.octopus => 'Canon',
  };
  @override
  String captureAbout(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Saute sur le pion et le repousse à sa base.',
    PieceCharacter.frog => 'Attrape le pion, l’avale et le recrache à sa base.',
    PieceCharacter.dragon => 'Le pion est grillé et court à sa base.',
    PieceCharacter.wizard =>
      'Le pion part en fumée et réapparaît sonné à sa base.',
    PieceCharacter.astronaut => 'Une fusée emporte le pion à sa base.',
    PieceCharacter.ninja => 'Disparaît, frappe et le pion part en vrille.',
    PieceCharacter.alien => 'Le rayon de la soucoupe ramène le pion à sa base.',
    PieceCharacter.robot => 'Attrape le pion et le lâche à sa base.',
    PieceCharacter.octopus =>
      'Charge le pion dans un canon et le tire vers sa base.',
  };
  @override
  String get useTheme => 'Utiliser';
  @override
  String get freeTheme => 'Gratuit';
  @override
  String get specialTheme => 'Spécial';
  @override
  String get specialThemes => 'Thèmes spéciaux';
  @override
  String get specialThemesBeta =>
      'Un cadeau pour nos testeurs : ils restent à vous, même après le lancement.';
  @override
  String get specialThemesTester =>
      'Un cadeau pour avoir testé le jeu. Merci !';
  @override
  String get specialThemesLocked =>
      'Ils arrivent bientôt. Touchez pour y jeter un œil.';
  @override
  String get muted => 'muet';
  @override
  String volumeOf(int value, int max) => '$value sur $max';
  @override
  String decrease(String what) => 'Baisser ${what.toLowerCase()}';
  @override
  String increase(String what) => 'Monter ${what.toLowerCase()}';

  @override
  List<String> get rules => const [
    'Chaque joueur a 4 pions. Le premier à les amener tous au centre gagne.',
    'À 3 ou 4 joueurs, la partie continue jusqu’à la 2e place. Les pions au '
        'centre, les captures et les pions perdus départagent les égalités.',
    'Un pion ne sort de sa base qu’avec un 1 ou un 6.',
    'Faire un 6 permet de rejouer. Trois 6 de suite font perdre le tour.',
    'S’arrêter sur une case avec un pion adverse le renvoie à sa base et '
        'donne un coup de plus.',
    'Les cases de départ et les étoiles sont sûres : personne n’y est '
        'capturé.',
    'Deux pions ou plus de la même couleur sur une case sont protégés.',
    'Il faut le nombre exact pour entrer au centre. Y arriver donne aussi un '
        'coup de plus.',
  ];
  @override
  String get aboutBlurb =>
      'Le jeu de plateau classique pour 2 à 4 joueurs. Jouez contre 1 à 3 '
      'adversaires de l’ordinateur ou en ligne avec vos amis.';
  @override
  String get howToPlay => 'Comment jouer';
  @override
  String get credits => 'Crédits';
  @override
  String creditsText(String author) =>
      'Développé par $author.\nFait avec Flutter.';

  @override
  String get newGame => 'Nouvelle partie';
  @override
  String get yourColor => 'Votre couleur';
  @override
  String get bots => 'Adversaires';
  @override
  String botCount(int n) => n == 1 ? '1 adversaire' : '$n adversaires';
  @override
  String setupSummary(String yourColor, List<String> rivals) =>
      'Vous ($yourColor) contre ${joinNames(rivals)}.';
  @override
  String get everyoneRolls =>
      'Tout le monde lance le dé : le plus haut commence.';
  @override
  String get startGame => 'Commencer';

  @override
  String get resignQuestion => 'Abandonner la partie ?';
  @override
  String get resignBody =>
      'La partie sera terminée et ne pourra pas être reprise. '
      'Pour une simple pause, utilisez la flèche retour.';
  @override
  String get keepPlaying => 'Continuer à jouer';
  @override
  String get resign => 'Abandonner';
  @override
  String get resignTooltip => 'Abandonner la partie';
  @override
  String get yourTurn => 'À vous';
  @override
  String get playing => 'Joue';
  @override
  String inCenter(int n) => '$n au centre';
  @override
  String get human => 'Personne';
  @override
  String get bot => 'Ordinateur';
  @override
  String get gameOver => 'Partie terminée';
  @override
  String turnOf(String name) => 'Au tour de $name…';
  @override
  String rolled(String who, int value, {required bool isYou}) => isYou
      ? 'Vous avez fait $value ! Touchez un pion en surbrillance.'
      : '$who a fait $value ! Touchez un pion en surbrillance.';
  @override
  String get yourTurnRoll => 'À vous : lancez le dé.';
  @override
  String turnOfRoll(String name) => 'Au tour de $name : lancez le dé.';
  @override
  String get choosePiece => 'Choisissez un pion';
  @override
  String get rollDice => 'Lancer le dé';
  @override
  String get wait => 'Patientez';
  @override
  String starts(String name, {required bool isYou}) =>
      isYou ? 'Vous commencez !' : '$name commence !';
  @override
  String tie(List<String> names) => 'Égalité ! ${joinNames(names)} relancent.';
  @override
  String get whoStarts => 'Qui commence ?';
  @override
  String get timeUntilStart => 'Temps avant le début de la partie';
  @override
  String get dice => 'Dé';
  @override
  String diceShowing(int value) => 'Dé sur $value';
  @override
  String movePiece(int number, String color) =>
      'Déplacer le pion $number (${color.toLowerCase()})';

  @override
  String get youWon => 'Vous avez gagné !';
  @override
  String playerWon(String name) => '$name a gagné';
  @override
  String get allPiecesHome => 'Vos 4 pions sont arrivés au centre.';
  @override
  String get notThisTime => 'Pas cette fois. Une revanche ?';
  @override
  String get playAgain => 'Rejouer';
  @override
  String get rematch => 'Revanche';
  @override
  String place(int n) => n == 1 ? '1er' : '${n}e';
  @override
  String homeCount(int n) => '$n/4 au centre';
  @override
  String tally(int captures, int losses) =>
      '${captures < 2 ? '$captures capture' : '$captures captures'} · '
      '${losses < 2 ? '$losses perdu' : '$losses perdus'}';
  @override
  String get secondPlace => 'Vous finissez 2e.';
  @override
  String get keepGoingQuestion => 'Continuer pour la 2e place ?';
  @override
  String get keepGoing => 'Continuer';
  @override
  String get seeResults => 'Voir le classement';
  @override
  String get endNowQuestion => 'Terminer la partie ?';
  @override
  String get endNowBody => 'Votre place actuelle comptera.';
  @override
  String get endNow => 'Terminer';

  @override
  String get progressTitle => 'Votre progression';
  @override
  String get games => 'Parties';
  @override
  String get wins => 'Victoires';
  @override
  String get winRate => 'Taux de victoire';
  @override
  String get currentStreak => 'Série en cours';
  @override
  String get bestStreak => 'Meilleure série';
  @override
  String get captures => 'Captures';
  @override
  String get piecesHome => 'Pions au centre';
  @override
  String get resigns => 'Abandons';
  @override
  String get perMode => 'Par type de partie';
  @override
  String vsBots(int n) =>
      n == 1 ? 'Contre 1 adversaire' : 'Contre $n adversaires';
  @override
  String get howToEarnXp => 'Comment gagner de l’XP';
  @override
  String get rulePlacement =>
      '1re place : 100 · 2e : 50 · 3e : 25 (le dernier ne marque rien)';
  @override
  String ruleDuel(int xp) => 'Victoire contre 1 adversaire : $xp';
  @override
  String rulePerPiece(int capture, int home) =>
      'Chaque capture : +$capture · chaque pion au centre : +$home';
  @override
  String get ruleStreak => 'Victoires d’affilée : +10 % chacune, jusqu’à +50 %';
  @override
  String get ruleResign => 'Abandonner compte comme une défaite';
  @override
  String get levels => 'Niveaux';
  @override
  String get noneYet => 'aucune pour l’instant';
  @override
  String winsOf(int wins, int games, int percent) =>
      '$wins sur $games  ·  $percent %';
  @override
  String get maxLevel => 'Niveau maximum';
  @override
  String xpToLevel(int xp, String level) => 'Encore $xp XP pour $level';
  @override
  String xpToStar(int xp) => 'Encore $xp XP pour la prochaine étoile';
  @override
  String placementXp(int xp) => 'Classement +$xp';
  @override
  String capturesXp(int xp) => 'Captures +$xp';
  @override
  String piecesHomeXp(int xp) => 'Pions au centre +$xp';
  @override
  String streakXp(int streak, int xp) => 'Série de $streak +$xp';
  @override
  String newLevel(String level) => 'Nouveau niveau : $level !';
  @override
  String newStar(String level) => 'Nouvelle étoile en $level !';

  // Perfil
  @override
  String get profileTitle => 'Profil';
  @override
  String get editProfile => 'Modifier le profil';
  @override
  String get nickname => 'Pseudo';
  @override
  String get nicknameHint => 'Comment veux-tu être appelé';
  @override
  String get preferredColor => 'Couleur préférée';
  @override
  String get preferredColorInfo =>
      'Tu joues toujours avec elle, en ligne aussi. Chacun voit sa propre couleur sur son téléphone.';
  @override
  String playsAs(PlayerColor color) =>
      'Joue en ${colorName(color).toLowerCase()}';
  @override
  String get preferredSelected => 'Ta couleur préférée est déjà choisie.';
  @override
  String get onlyThisGame =>
      'Seulement pour cette partie. Ta préférée ne change pas.';
  @override
  String get firstColorTitle => 'De quelle couleur est ton pion ?';
  @override
  String get firstColorInfo =>
      'Tu joues toujours avec elle. Tu peux la changer quand tu veux : touche ton nom sur l’écran d’accueil.';
  @override
  String get firstColorDone => 'Commencer';
  @override
  String get preferred => 'Préférée';
  @override
  String get save => 'Enregistrer';
  @override
  String get cancel => 'Annuler';
  @override
  String get defaultPlayer => 'Joueur';
  @override
  String get backupTitle => 'Sauvegarde en ligne';
  @override
  String get backupBody =>
      'Pour ne jamais perdre ta progression en changeant de téléphone, ton profil pourra être lié à un compte.';

  // Política de privacidade
  @override
  String get privacyPolicy => 'Politique de confidentialité';
  @override
  String get privacySubtitle => 'Comment V-Ludo traite tes données';
  @override
  String get privacyUpdated => 'Mise à jour le 26 décembre 2026';
  @override
  List<(String, String)> privacySections({
    required String app,
    required String author,
    required String email,
  }) => [
    (
      'Résumé',
      '$app ne vend aucune donnée personnelle et n’a pas de publicité. Contre l’ordinateur, tout reste uniquement sur ton appareil. En mode en ligne, le jeu envoie à notre serveur uniquement ce qu’il faut pour que la partie ait lieu.',
    ),
    (
      'Ce qui est enregistré sur l’appareil',
      'Tes préférences (thème, style du plateau, langue, volumes et taille du texte), la partie en cours, ta progression (XP, niveau, statistiques et historique des 200 dernières parties), ton profil (pseudo, couleur préférée et un code aléatoire créé sur l’appareil) et, le cas échéant, la marque de ta participation aux tests du jeu. Si tu joues en ligne, l’appareil garde aussi le code du salon et une clé pour revenir dans la partie si la connexion coupe. Dans la version navigateur, tout cela reste uniquement dans le navigateur. Si la sauvegarde Android est activée, Google peut garder une copie de ces données dans ton compte, pour les restaurer quand tu réinstalles l’application.',
    ),
    (
      'Mode en ligne',
      'Quand tu joues en ligne, l’application envoie au serveur ton pseudo, ta couleur préférée et tes coups. Ton pseudo est visible par les autres joueurs du même salon. Le serveur garde le salon uniquement en mémoire pendant la partie et le supprime au plus tard 10 minutes après le départ de tous. Nous ne demandons pas d’inscription et ne gardons pas l’historique des parties en ligne.',
    ),
    (
      'Où se trouve le serveur',
      'Le serveur est hébergé par Fly.io, aux États-Unis. Comme tout service sur internet, il reçoit l’adresse IP de ton appareil pour pouvoir répondre, et Fly.io peut conserver des journaux techniques pendant une durée limitée, pour la sécurité et le fonctionnement. Nous n’utilisons pas l’adresse IP pour t’identifier.',
    ),
    (
      'Publicité et tiers',
      'Il n’y a ni publicité ni outil d’analyse ou de suivi. À part l’hébergement du serveur, nous ne partageons aucune donnée avec d’autres entreprises.',
    ),
    (
      'Autorisations',
      '$app utilise uniquement l’accès à internet, pour le mode en ligne. Il ne demande pas l’accès aux contacts, à la localisation, à l’appareil photo, au micro, aux photos ni aux fichiers.',
    ),
    (
      'Enfants',
      'V-Ludo s’adresse aux personnes de 13 ans et plus. Nous ne demandons ni âge ni inscription, et le mode en ligne affiche uniquement le pseudo choisi. Nous conseillons de ne pas utiliser son vrai nom comme pseudo.',
    ),
    (
      'Supprimer tes données',
      'Pour tout supprimer de l’appareil, désinstalle l’application ou efface ses données dans les réglages du téléphone. Dans le navigateur, efface les données du site. Les données d’une partie en ligne disparaissent seules du serveur à la fin du salon.',
    ),
    (
      'Tes droits',
      'Comme nous ne gardons aucune donnée personnelle après la fin d’une partie, nous n’avons aucune donnée sur toi à consulter, corriger ou supprimer. Pour toute question ou pour exercer tes droits, écris-nous au contact ci-dessous.',
    ),
    (
      'Modifications de cette politique',
      'Quand le jeu aura un compte, une sauvegarde en ligne, un classement ou de la publicité, cette politique sera mise à jour avant. Elle expliquera quelles données sont utilisées et pourquoi, et tu pourras choisir d’utiliser ou non ces fonctions.',
    ),
    (
      'Contact',
      'Responsable : $author.${email.isEmpty ? '' : ' E-mail : $email. Si tu envoies ton avis depuis l’application, le message part de ta propre adresse e-mail et contient déjà la version de l’application, le modèle et le système de l’appareil. Tu peux tout voir et tout effacer avant l’envoi.'}',
    ),
  ];
}
