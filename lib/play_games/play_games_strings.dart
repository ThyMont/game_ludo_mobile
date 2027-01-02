import '../l10n/strings.dart';

/// Textos do Google Play Games no perfil, nos quatro idiomas do jogo.
abstract class PlayGamesStrings {
  const PlayGamesStrings();

  static PlayGamesStrings of(AppLanguage language) => switch (language) {
    AppLanguage.pt => const _Pt(),
    AppLanguage.es => const _Es(),
    AppLanguage.fr => const _Fr(),
    _ => const _En(),
  };

  String get body;
  String get connect;
  String get connectFailed;
  String get achievements;
  String get achievementsFailed;
  String get saveInCloud;
  String get saved;
  String get syncing;
  String get failed;
  String get off;
  String get conflictTitle;
  String get conflictBody;
  String get keepDevice;
  String get keepCloud;

  /// Resumo de um progresso, para a pessoa comparar os dois.
  String summary(String level, int games, int xp);
}

class _Pt extends PlayGamesStrings {
  const _Pt();
  @override
  String get body =>
      'Entre para ganhar conquistas e guardar seu progresso na nuvem, sem perder o nível ao trocar de celular Android.';
  @override
  String get connect => 'Entrar';
  @override
  String get connectFailed =>
      'Não deu para entrar no Google Play Games. O jogo continua normal.';
  @override
  String get achievements => 'Ver conquistas';
  @override
  String get achievementsFailed =>
      'Não deu para abrir as conquistas. Tente de novo.';
  @override
  String get saveInCloud => 'Salvar progresso na nuvem';
  @override
  String get saved => 'Progresso salvo';
  @override
  String get syncing => 'Salvando…';
  @override
  String get failed =>
      'Sem conexão com a nuvem. Tentamos de novo na próxima partida.';
  @override
  String get off => 'Seu progresso fica só neste celular.';
  @override
  String get conflictTitle => 'Qual progresso você quer manter?';
  @override
  String get conflictBody =>
      'O deste celular e o da nuvem têm partidas diferentes. O que você não escolher será substituído.';
  @override
  String get keepDevice => 'Este celular';
  @override
  String get keepCloud => 'Nuvem';
  @override
  String summary(String level, int games, int xp) =>
      '$level · $games partidas · $xp XP';
}

class _En extends PlayGamesStrings {
  const _En();
  @override
  String get body =>
      'Sign in to earn achievements and keep your progress in the cloud, so you don’t lose your level when you change Android phones.';
  @override
  String get connect => 'Sign in';
  @override
  String get connectFailed =>
      'Couldn’t sign in to Google Play Games. The game keeps working as usual.';
  @override
  String get achievements => 'See achievements';
  @override
  String get achievementsFailed => 'Couldn’t open the achievements. Try again.';
  @override
  String get saveInCloud => 'Save progress to the cloud';
  @override
  String get saved => 'Progress saved';
  @override
  String get syncing => 'Saving…';
  @override
  String get failed =>
      'Can’t reach the cloud. We’ll try again after your next game.';
  @override
  String get off => 'Your progress stays only on this phone.';
  @override
  String get conflictTitle => 'Which progress do you want to keep?';
  @override
  String get conflictBody =>
      'This phone and the cloud have different games. The one you don’t choose will be replaced.';
  @override
  String get keepDevice => 'This phone';
  @override
  String get keepCloud => 'Cloud';
  @override
  String summary(String level, int games, int xp) =>
      '$level · $games games · $xp XP';
}

class _Es extends PlayGamesStrings {
  const _Es();
  @override
  String get body =>
      'Entra para ganar logros y guardar tu progreso en la nube, sin perder el nivel al cambiar de móvil Android.';
  @override
  String get connect => 'Entrar';
  @override
  String get connectFailed =>
      'No se pudo entrar en Google Play Juegos. El juego sigue igual.';
  @override
  String get achievements => 'Ver logros';
  @override
  String get achievementsFailed =>
      'No se pudieron abrir los logros. Inténtalo de nuevo.';
  @override
  String get saveInCloud => 'Guardar progreso en la nube';
  @override
  String get saved => 'Progreso guardado';
  @override
  String get syncing => 'Guardando…';
  @override
  String get failed =>
      'Sin conexión con la nube. Lo intentaremos en la próxima partida.';
  @override
  String get off => 'Tu progreso se queda solo en este móvil.';
  @override
  String get conflictTitle => '¿Qué progreso quieres conservar?';
  @override
  String get conflictBody =>
      'Este móvil y la nube tienen partidas distintas. El que no elijas será reemplazado.';
  @override
  String get keepDevice => 'Este móvil';
  @override
  String get keepCloud => 'Nube';
  @override
  String summary(String level, int games, int xp) =>
      '$level · $games partidas · $xp XP';
}

class _Fr extends PlayGamesStrings {
  const _Fr();
  @override
  String get body =>
      'Connecte-toi pour gagner des succès et garder ta progression en ligne, sans perdre ton niveau en changeant de téléphone Android.';
  @override
  String get connect => 'Se connecter';
  @override
  String get connectFailed =>
      'Connexion à Google Play Jeux impossible. Le jeu continue normalement.';
  @override
  String get achievements => 'Voir les succès';
  @override
  String get achievementsFailed => 'Impossible d’ouvrir les succès. Réessaie.';
  @override
  String get saveInCloud => 'Sauvegarder la progression en ligne';
  @override
  String get saved => 'Progression sauvegardée';
  @override
  String get syncing => 'Sauvegarde…';
  @override
  String get failed =>
      'Sauvegarde en ligne injoignable. Nouvel essai après la prochaine partie.';
  @override
  String get off => 'Ta progression reste uniquement sur ce téléphone.';
  @override
  String get conflictTitle => 'Quelle progression veux-tu garder ?';
  @override
  String get conflictBody =>
      'Ce téléphone et la sauvegarde en ligne ont des parties différentes. Celle que tu ne choisis pas sera remplacée.';
  @override
  String get keepDevice => 'Ce téléphone';
  @override
  String get keepCloud => 'En ligne';
  @override
  String summary(String level, int games, int xp) =>
      '$level · $games parties · $xp XP';
}
