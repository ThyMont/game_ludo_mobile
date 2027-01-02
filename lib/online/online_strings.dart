import '../l10n/strings.dart';

/// Textos do modo online, nos quatro idiomas do jogo.
abstract class OnlineStrings {
  const OnlineStrings();

  String get title;
  String get askName;
  String get askNameInfo;
  String get done;
  String get serverDown;
  String get backToMatch;
  String get connecting;
  String get quickMatch;
  String get quickMatchInfo;
  String get searching;
  String inQueue(int waiting, int total);
  String get botsFillSoon;
  String get cancel;
  String get privateRoom;
  String get privateRoomInfo;
  String get createRoom;
  String get roomCode;
  String get copyCode;
  String get join;
  String get shareCode;
  String waitingPlayers(int n, int capacity);
  String get startNow;
  String get fillWithBots;
  String get fillWithBotsInfo;
  String startWithBots(int n);
  String get needOneFriend;
  String get onlyHostStarts;
  String get leaveRoom;
  String get playingAs;
  String get reconnecting;
  String get botPlaying;
  String get youAreAway;
  String get takeBack;
  String get leaveQuestion;
  String get leaveQuickBody;
  String get leavePrivateBody;

  /// Saiu da partida com amigos: voltar ou desistir.
  String get pausedTitle;
  String get pausedBody;
  String get returnToMatch;
  String get giveUpAndNew;
  String get returning;
  String get leave;

  /// Depois do 1º lugar, enquanto os outros disputam o 2º.
  String get wonBody;
  String get watch;
  String get watching;
  String playingForSecond(String winner);
  String get leaveNowBody;
  String get leaveWonBody;
  String get forfeitTitle;
  String get forfeitBody;
  String get matchLostTitle;
  String get matchLostBody;
  String get newMatch;
  String get updateTitle;
  String get updateBody;

  /// No navegador não há o que instalar: basta abrir de novo.
  String get updateBodyWeb;
  String get openStore;
  String get seatAway;

  /// Ainda não respondeu à revanche.
  String get seatDeciding;
  String waitingRematch(List<String> names);
  String get preparingRematch;
  String get inviteWhatsApp;

  /// Convite com o link que abre a sala. Sem emoji: o wa.me estraga os
  /// emojis no caminho até o WhatsApp do computador.
  String inviteLink(String code, String link);

  /// Convite sem link, para servidores que ainda não têm a página dele.
  String inviteText(String code);

  /// Chegou um convite, mas a pessoa já está em outra sala.
  String get inviteBusy;
  String get inviteCopied;
  String errorText(String code);
}

extension OnlineStringsOf on Strings {
  OnlineStrings get online => switch (language) {
    AppLanguage.pt => const _Pt(),
    AppLanguage.es => const _Es(),
    AppLanguage.fr => const _Fr(),
    _ => const _En(),
  };
}

class _Pt extends OnlineStrings {
  const _Pt();
  @override
  String get askName => 'Como quer ser chamado?';
  @override
  String get askNameInfo =>
      'É assim que os outros jogadores vão ver você. Dá para trocar depois no Perfil.';
  @override
  String get done => 'Pronto';
  @override
  String get serverDown => 'Servidor indisponível no momento';
  @override
  String get copyCode => 'Copiar código';
  @override
  String get backToMatch => 'Voltar à partida online';
  @override
  String get title => 'Online';
  @override
  String get connecting => 'Conectando ao servidor…';
  @override
  String get quickMatch => 'Partida rápida';
  @override
  String get quickMatchInfo =>
      '4 jogadores. Sair no meio conta como derrota e não dá pontos.';
  @override
  String get searching => 'Procurando jogadores…';
  @override
  String inQueue(int waiting, int total) => '$waiting de $total na fila';
  @override
  String get botsFillSoon => 'Em instantes a partida começa.';
  @override
  String get cancel => 'Cancelar';
  @override
  String get privateRoom => 'Sala com amigos';
  @override
  String get privateRoomInfo =>
      'Crie uma sala para até 4 jogadores e passe o código. Se alguém cair, a máquina joga por ele até ele voltar.';
  @override
  String get createRoom => 'Criar sala';
  @override
  String get roomCode => 'Código da sala';
  @override
  String get join => 'Entrar';
  @override
  String get shareCode => 'Passe este código para os amigos';
  @override
  String waitingPlayers(int n, int capacity) =>
      'Esperando jogadores: $n de $capacity';
  @override
  String get startNow => 'Começar agora';
  @override
  String get fillWithBots => 'Completar com bots';
  @override
  String get fillWithBotsInfo => 'Os lugares vazios ficam com a máquina';
  @override
  String startWithBots(int n) =>
      n == 1 ? 'Começar com 1 bot' : 'Começar com $n bots';
  @override
  String get needOneFriend =>
      'Falta pelo menos 1 amigo entrar para a partida começar.';
  @override
  String get onlyHostStarts =>
      'A partida começa quando lotar ou quando quem criou a sala tocar em Começar.';
  @override
  String get leaveRoom => 'Sair da sala';
  @override
  String get playingAs => 'Jogando como';
  @override
  String get reconnecting => 'Conexão perdida. Reconectando…';
  @override
  String get botPlaying => 'Máquina jogando';
  @override
  String get youAreAway => 'A máquina está jogando por você.';
  @override
  String get takeBack => 'Retomar o controle';
  @override
  String get matchLostTitle => 'A partida foi encerrada';
  @override
  String get matchLostBody =>
      'Esta partida não existe mais no servidor, então não dá para voltar a ela. Ela não conta como derrota.';
  @override
  String get leaveQuestion => 'Sair da partida?';
  @override
  String get leaveQuickBody =>
      'Na partida rápida, sair conta como derrota e você não ganha pontos.';
  @override
  String get leavePrivateBody =>
      'A máquina joga no seu lugar. Na próxima tela você escolhe entre voltar à partida ou desistir.';
  @override
  String get pausedTitle => 'Você saiu da partida';
  @override
  String get pausedBody => 'A máquina está jogando por você. Se desistir, conta como derrota e não dá para voltar.';
  @override
  String get returnToMatch => 'Voltar à partida';
  @override
  String get giveUpAndNew => 'Desistir e iniciar uma nova';
  @override
  String get returning => 'Voltando à partida…';
  @override
  String get leave => 'Sair';
  @override
  String get wonBody =>
      'Assista à disputa pelo 2º lugar ou saia: a sua vitória já está garantida.';
  @override
  String get watch => 'Assistir';
  @override
  String get watching => 'Você venceu! Assistindo ao final.';
  @override
  String playingForSecond(String winner) =>
      '$winner venceu! A partida segue pelo 2º lugar.';
  @override
  String get leaveNowBody =>
      'Vale a sua colocação de agora, e não dá para voltar.';
  @override
  String get leaveWonBody =>
      'A sua vitória já está garantida, mas não dá para voltar.';
  @override
  String get forfeitTitle => 'Você perdeu a partida';
  @override
  String get forfeitBody =>
      'Você ficou sem jogar ou saiu da partida rápida, e ela contou como derrota.';
  @override
  String get newMatch => 'Nova partida';
  @override
  String get updateTitle => 'Atualize o V-Ludo para continuar';
  @override
  String get updateBody =>
      'Esta versão do app não funciona mais. Instale a nova para seguir jogando. Seu progresso e a partida salva continuam guardados.';
  @override
  String get updateBodyWeb =>
      'Esta versão do jogo não funciona mais. Feche a página e abra de novo para carregar a nova. Seu progresso e a partida salva continuam guardados.';
  @override
  String get openStore => 'Abrir a Play Store';
  @override
  String get seatAway => 'Fora do app';
  @override
  String get seatDeciding => 'Ainda vendo o placar';
  @override
  String waitingRematch(List<String> names) => names.length == 1
      ? '${names.join(', ')} já quer a revanche'
      : '${names.join(', ')} já querem a revanche';
  @override
  String get preparingRematch => 'Preparando a revanche…';
  @override
  String get inviteWhatsApp => 'Convidar no WhatsApp';
  @override
  String inviteLink(String code, String link) =>
      'Vamos jogar V-Ludo? Toque no link para entrar na sala *$code*:\n$link';
  @override
  String get inviteBusy =>
      'Você já está em uma sala. Saia dela para usar o convite.';
  @override
  String inviteText(String code) =>
      'Vamos jogar V-Ludo? Toque em Online, vá em Sala com amigos e entre com o código *$code*.';
  @override
  String get inviteCopied => 'Convite copiado. É só colar na conversa.';
  @override
  String errorText(String code) => switch (code) {
    'seat_lost' => 'Seu lugar foi liberado porque você ficou muito tempo fora. Entre de novo com o código.',
    'no_room' => 'Sala não encontrada. Confira o código.',
    'room_gone' => 'Essa sala já foi encerrada. Crie outra para continuar.',
    'room_full' => 'Essa sala já está cheia.',
    'already_started' => 'A partida dessa sala já começou.',
    'forfeited' => 'Essa partida rápida já contou como derrota para você.',
    'not_enough_players' => 'São precisos pelo menos 2 jogadores.',
    _ => 'Algo deu errado. Tente de novo.',
  };
}

class _En extends OnlineStrings {
  const _En();
  @override
  String get askName => 'What should we call you?';
  @override
  String get askNameInfo =>
      'This is how other players will see you. You can change it later in Profile.';
  @override
  String get done => 'Done';
  @override
  String get serverDown => 'Server unavailable right now';
  @override
  String get copyCode => 'Copy code';
  @override
  String get backToMatch => 'Back to online match';
  @override
  String get title => 'Online';
  @override
  String get connecting => 'Connecting to the server…';
  @override
  String get quickMatch => 'Quick match';
  @override
  String get quickMatchInfo =>
      '4 players. Leaving midway counts as a loss and earns no points.';
  @override
  String get searching => 'Looking for players…';
  @override
  String inQueue(int waiting, int total) => '$waiting of $total in line';
  @override
  String get botsFillSoon => 'The match starts in a moment.';
  @override
  String get cancel => 'Cancel';
  @override
  String get privateRoom => 'Room with friends';
  @override
  String get privateRoomInfo =>
      'Create a room for up to 4 players and share the code. If someone drops, the computer plays for them until they return.';
  @override
  String get createRoom => 'Create room';
  @override
  String get roomCode => 'Room code';
  @override
  String get join => 'Join';
  @override
  String get shareCode => 'Share this code with your friends';
  @override
  String waitingPlayers(int n, int capacity) =>
      'Waiting for players: $n of $capacity';
  @override
  String get startNow => 'Start now';
  @override
  String get fillWithBots => 'Fill with bots';
  @override
  String get fillWithBotsInfo => 'The computer takes the empty seats';
  @override
  String startWithBots(int n) =>
      n == 1 ? 'Start with 1 bot' : 'Start with $n bots';
  @override
  String get needOneFriend =>
      'At least 1 friend needs to join before the match can start.';
  @override
  String get onlyHostStarts =>
      'The match starts when the room is full or when the host taps Start.';
  @override
  String get leaveRoom => 'Leave room';
  @override
  String get playingAs => 'Playing as';
  @override
  String get reconnecting => 'Connection lost. Reconnecting…';
  @override
  String get botPlaying => 'Computer playing';
  @override
  String get youAreAway => 'The computer is playing for you.';
  @override
  String get takeBack => 'Take back control';
  @override
  String get matchLostTitle => 'The match has ended';
  @override
  String get matchLostBody =>
      'This match no longer exists on the server, so you can\'t return to it. It doesn\'t count as a loss.';
  @override
  String get leaveQuestion => 'Leave the match?';
  @override
  String get leaveQuickBody =>
      'In a quick match, leaving counts as a loss and you earn no points.';
  @override
  String get leavePrivateBody =>
      'The computer plays in your place. On the next screen you can return to the match or give up.';
  @override
  String get pausedTitle => 'You left the match';
  @override
  String get pausedBody => 'The computer is playing for you. Giving up counts as a loss and you can’t come back.';
  @override
  String get returnToMatch => 'Return to match';
  @override
  String get giveUpAndNew => 'Give up and start a new one';
  @override
  String get returning => 'Returning to the match…';
  @override
  String get leave => 'Leave';
  @override
  String get wonBody =>
      'Watch the race for 2nd place or leave: your win is already safe.';
  @override
  String get watch => 'Watch';
  @override
  String get watching => 'You won! Watching the rest.';
  @override
  String playingForSecond(String winner) =>
      '$winner won! The match goes on for 2nd place.';
  @override
  String get leaveNowBody =>
      'Your current placement will count, and you can’t come back.';
  @override
  String get leaveWonBody =>
      'Your win is already safe, but you can’t come back.';
  @override
  String get forfeitTitle => 'You lost the match';
  @override
  String get forfeitBody =>
      'You stopped playing or left the quick match, so it counted as a loss.';
  @override
  String get newMatch => 'New match';
  @override
  String get updateTitle => 'Update V-Ludo to continue';
  @override
  String get updateBody =>
      'This version of the app no longer works. Install the new one to keep playing. Your progress and saved game are kept.';
  @override
  String get updateBodyWeb =>
      'This version of the game no longer works. Close the page and open it again to load the new one. Your progress and saved game are kept.';
  @override
  String get openStore => 'Open Play Store';
  @override
  String get seatAway => 'Away from the app';
  @override
  String get seatDeciding => 'Still looking at the results';
  @override
  String waitingRematch(List<String> names) => names.length == 1
      ? '${names.join(', ')} wants a rematch'
      : '${names.join(', ')} want a rematch';
  @override
  String get preparingRematch => 'Setting up the rematch…';
  @override
  String get inviteWhatsApp => 'Invite on WhatsApp';
  @override
  String inviteLink(String code, String link) =>
      'Up for a game of V-Ludo? Tap the link to join room *$code*:\n$link';
  @override
  String get inviteBusy =>
      'You’re already in a room. Leave it to use the invite.';
  @override
  String inviteText(String code) =>
      'Up for a game of V-Ludo? Tap Online, go to Room with friends and join with the code *$code*.';
  @override
  String get inviteCopied => 'Invite copied. Just paste it in the chat.';
  @override
  String errorText(String code) => switch (code) {
    'seat_lost' => 'Your seat was released because you were away too long. Join again with the code.',
    'no_room' => 'Room not found. Check the code.',
    'room_gone' => 'That room is closed. Create another one to keep playing.',
    'room_full' => 'That room is already full.',
    'already_started' => 'That room has already started.',
    'forfeited' => 'That quick match already counted as a loss for you.',
    'not_enough_players' => 'You need at least 2 players.',
    _ => 'Something went wrong. Please try again.',
  };
}

class _Es extends OnlineStrings {
  const _Es();
  @override
  String get askName => '¿Cómo quieres que te llamen?';
  @override
  String get askNameInfo =>
      'Así te verán los demás jugadores. Puedes cambiarlo después en Perfil.';
  @override
  String get done => 'Listo';
  @override
  String get serverDown => 'Servidor no disponible en este momento';
  @override
  String get copyCode => 'Copiar código';
  @override
  String get backToMatch => 'Volver a la partida en línea';
  @override
  String get title => 'En línea';
  @override
  String get connecting => 'Conectando con el servidor…';
  @override
  String get quickMatch => 'Partida rápida';
  @override
  String get quickMatchInfo =>
      '4 jugadores. Salir a mitad cuenta como derrota y no da puntos.';
  @override
  String get searching => 'Buscando jugadores…';
  @override
  String inQueue(int waiting, int total) => '$waiting de $total en la fila';
  @override
  String get botsFillSoon => 'La partida empieza en un momento.';
  @override
  String get cancel => 'Cancelar';
  @override
  String get privateRoom => 'Sala con amigos';
  @override
  String get privateRoomInfo =>
      'Crea una sala para hasta 4 jugadores y comparte el código. Si alguien se cae, la máquina juega por él hasta que vuelva.';
  @override
  String get createRoom => 'Crear sala';
  @override
  String get roomCode => 'Código de la sala';
  @override
  String get join => 'Entrar';
  @override
  String get shareCode => 'Comparte este código con tus amigos';
  @override
  String waitingPlayers(int n, int capacity) =>
      'Esperando jugadores: $n de $capacity';
  @override
  String get startNow => 'Empezar ya';
  @override
  String get fillWithBots => 'Completar con bots';
  @override
  String get fillWithBotsInfo => 'La máquina ocupa los lugares vacíos';
  @override
  String startWithBots(int n) =>
      n == 1 ? 'Empezar con 1 bot' : 'Empezar con $n bots';
  @override
  String get needOneFriend =>
      'Falta que entre al menos 1 amigo para empezar la partida.';
  @override
  String get onlyHostStarts =>
      'La partida empieza cuando la sala se llena o cuando quien la creó toca Empezar.';
  @override
  String get leaveRoom => 'Salir de la sala';
  @override
  String get playingAs => 'Jugando como';
  @override
  String get reconnecting => 'Conexión perdida. Reconectando…';
  @override
  String get botPlaying => 'Juega la máquina';
  @override
  String get youAreAway => 'La máquina está jugando por ti.';
  @override
  String get takeBack => 'Retomar el control';
  @override
  String get matchLostTitle => 'La partida se cerró';
  @override
  String get matchLostBody =>
      'Esta partida ya no existe en el servidor y no se puede volver a ella. No cuenta como derrota.';
  @override
  String get leaveQuestion => '¿Salir de la partida?';
  @override
  String get leaveQuickBody =>
      'En la partida rápida, salir cuenta como derrota y no ganas puntos.';
  @override
  String get leavePrivateBody =>
      'La máquina juega en tu lugar. En la siguiente pantalla eliges entre volver a la partida o abandonar.';
  @override
  String get pausedTitle => 'Saliste de la partida';
  @override
  String get pausedBody => 'La máquina está jugando por ti. Si abandonas, cuenta como derrota y no podrás volver.';
  @override
  String get returnToMatch => 'Volver a la partida';
  @override
  String get giveUpAndNew => 'Abandonar y empezar otra';
  @override
  String get returning => 'Volviendo a la partida…';
  @override
  String get leave => 'Salir';
  @override
  String get wonBody =>
      'Mira la lucha por el 2º lugar o sal: tu victoria ya está asegurada.';
  @override
  String get watch => 'Mirar';
  @override
  String get watching => '¡Ganaste! Mirando el final.';
  @override
  String playingForSecond(String winner) =>
      '¡Ganó $winner! La partida sigue por el 2º lugar.';
  @override
  String get leaveNowBody => 'Cuenta tu posición actual y no podrás volver.';
  @override
  String get leaveWonBody =>
      'Tu victoria ya está asegurada, pero no podrás volver.';
  @override
  String get forfeitTitle => 'Perdiste la partida';
  @override
  String get forfeitBody =>
      'Dejaste de jugar o saliste de la partida rápida, y contó como derrota.';
  @override
  String get newMatch => 'Nueva partida';
  @override
  String get updateTitle => 'Actualiza V-Ludo para continuar';
  @override
  String get updateBody =>
      'Esta versión de la app ya no funciona. Instala la nueva para seguir jugando. Tu progreso y la partida guardada se conservan.';
  @override
  String get updateBodyWeb =>
      'Esta versión del juego ya no funciona. Cierra la página y ábrela de nuevo para cargar la nueva. Tu progreso y la partida guardada se conservan.';
  @override
  String get openStore => 'Abrir Play Store';
  @override
  String get seatAway => 'Fuera de la app';
  @override
  String get seatDeciding => 'Todavía mirando el resultado';
  @override
  String waitingRematch(List<String> names) => names.length == 1
      ? '${names.join(', ')} ya quiere la revancha'
      : '${names.join(', ')} ya quieren la revancha';
  @override
  String get preparingRematch => 'Preparando la revancha…';
  @override
  String get inviteWhatsApp => 'Invitar por WhatsApp';
  @override
  String inviteLink(String code, String link) =>
      '¿Jugamos a V-Ludo? Toca el enlace para entrar en la sala *$code*:\n$link';
  @override
  String get inviteBusy =>
      'Ya estás en una sala. Sal de ella para usar la invitación.';
  @override
  String inviteText(String code) =>
      '¿Jugamos a V-Ludo? Toca En línea, ve a Sala con amigos y entra con el código *$code*.';
  @override
  String get inviteCopied => 'Invitación copiada. Solo pégala en el chat.';
  @override
  String errorText(String code) => switch (code) {
    'seat_lost' => 'Tu lugar quedó libre porque estuviste mucho tiempo fuera. Entra de nuevo con el código.',
    'no_room' => 'Sala no encontrada. Revisa el código.',
    'room_gone' => 'Esa sala ya se cerró. Crea otra para seguir jugando.',
    'room_full' => 'Esa sala ya está llena.',
    'already_started' => 'La partida de esa sala ya empezó.',
    'forfeited' => 'Esa partida rápida ya contó como derrota para ti.',
    'not_enough_players' => 'Se necesitan al menos 2 jugadores.',
    _ => 'Algo salió mal. Inténtalo de nuevo.',
  };
}

class _Fr extends OnlineStrings {
  const _Fr();
  @override
  String get askName => 'Comment voulez-vous vous appeler ?';
  @override
  String get askNameInfo =>
      'C’est ainsi que les autres joueurs vous verront. Vous pourrez le changer plus tard dans Profil.';
  @override
  String get done => 'OK';
  @override
  String get serverDown => 'Serveur indisponible pour le moment';
  @override
  String get copyCode => 'Copier le code';
  @override
  String get backToMatch => 'Reprendre la partie en ligne';
  @override
  String get title => 'En ligne';
  @override
  String get connecting => 'Connexion au serveur…';
  @override
  String get quickMatch => 'Partie rapide';
  @override
  String get quickMatchInfo =>
      '4 joueurs. Quitter en cours de partie compte comme une défaite, sans points.';
  @override
  String get searching => 'Recherche de joueurs…';
  @override
  String inQueue(int waiting, int total) => '$waiting sur $total dans la file';
  @override
  String get botsFillSoon => 'La partie commence dans un instant.';
  @override
  String get cancel => 'Annuler';
  @override
  String get privateRoom => 'Salle entre amis';
  @override
  String get privateRoomInfo =>
      'Créez une salle pour 4 joueurs maximum et partagez le code. Si quelqu’un se déconnecte, la machine joue pour lui jusqu’à son retour.';
  @override
  String get createRoom => 'Créer une salle';
  @override
  String get roomCode => 'Code de la salle';
  @override
  String get join => 'Rejoindre';
  @override
  String get shareCode => 'Partagez ce code avec vos amis';
  @override
  String waitingPlayers(int n, int capacity) =>
      'En attente de joueurs : $n sur $capacity';
  @override
  String get startNow => 'Commencer';
  @override
  String get fillWithBots => 'Compléter avec des bots';
  @override
  String get fillWithBotsInfo => 'La machine prend les places libres';
  @override
  String startWithBots(int n) =>
      n == 1 ? 'Commencer avec 1 bot' : 'Commencer avec $n bots';
  @override
  String get needOneFriend =>
      'Il faut au moins 1 ami dans la salle pour commencer.';
  @override
  String get onlyHostStarts =>
      'La partie commence quand la salle est pleine ou quand son créateur appuie sur Commencer.';
  @override
  String get leaveRoom => 'Quitter la salle';
  @override
  String get playingAs => 'Vous jouez en tant que';
  @override
  String get reconnecting => 'Connexion perdue. Reconnexion…';
  @override
  String get botPlaying => 'La machine joue';
  @override
  String get youAreAway => 'La machine joue pour vous.';
  @override
  String get takeBack => 'Reprendre la main';
  @override
  String get matchLostTitle => 'La partie est terminée';
  @override
  String get matchLostBody =>
      'Cette partie n\'existe plus sur le serveur, impossible d\'y revenir. Elle ne compte pas comme une défaite.';
  @override
  String get leaveQuestion => 'Quitter la partie ?';
  @override
  String get leaveQuickBody =>
      'En partie rapide, quitter compte comme une défaite et ne rapporte aucun point.';
  @override
  String get leavePrivateBody =>
      'La machine joue à votre place. Sur l’écran suivant, vous choisissez entre reprendre la partie ou abandonner.';
  @override
  String get pausedTitle => 'Vous avez quitté la partie';
  @override
  String get pausedBody => 'La machine joue pour vous. Abandonner compte comme une défaite et vous ne pourrez pas revenir.';
  @override
  String get returnToMatch => 'Reprendre la partie';
  @override
  String get giveUpAndNew => 'Abandonner et en commencer une autre';
  @override
  String get returning => 'Retour à la partie…';
  @override
  String get leave => 'Quitter';
  @override
  String get wonBody =>
      'Regardez la course à la 2e place ou quittez : votre victoire est acquise.';
  @override
  String get watch => 'Regarder';
  @override
  String get watching => 'Gagné ! Vous regardez la fin.';
  @override
  String playingForSecond(String winner) =>
      '$winner a gagné ! La partie continue pour la 2e place.';
  @override
  String get leaveNowBody =>
      'Votre place actuelle comptera, et vous ne pourrez pas revenir.';
  @override
  String get leaveWonBody =>
      'Votre victoire est acquise, mais vous ne pourrez pas revenir.';
  @override
  String get forfeitTitle => 'Vous avez perdu la partie';
  @override
  String get forfeitBody =>
      'Vous avez cessé de jouer ou quitté la partie rapide : elle compte comme une défaite.';
  @override
  String get newMatch => 'Nouvelle partie';
  @override
  String get updateTitle => 'Mettez V-Ludo à jour pour continuer';
  @override
  String get updateBody =>
      'Cette version de l’application ne fonctionne plus. Installez la nouvelle pour continuer à jouer. Votre progression et la partie enregistrée sont conservées.';
  @override
  String get updateBodyWeb =>
      'Cette version du jeu ne fonctionne plus. Fermez la page et rouvrez-la pour charger la nouvelle. Votre progression et la partie enregistrée sont conservées.';
  @override
  String get openStore => 'Ouvrir le Play Store';
  @override
  String get seatAway => 'Hors de l’application';
  @override
  String get seatDeciding => 'Regarde encore le résultat';
  @override
  String waitingRematch(List<String> names) => names.length == 1
      ? '${names.join(', ')} veut la revanche'
      : '${names.join(', ')} veulent la revanche';
  @override
  String get preparingRematch => 'Préparation de la revanche…';
  @override
  String get inviteWhatsApp => 'Inviter sur WhatsApp';
  @override
  String inviteLink(String code, String link) =>
      'Une partie de V-Ludo ? Touche le lien pour entrer dans la salle *$code* :\n$link';
  @override
  String get inviteBusy =>
      'Tu es déjà dans une salle. Quitte-la pour utiliser l’invitation.';
  @override
  String inviteText(String code) =>
      'Une partie de V-Ludo ? Touche En ligne, va dans Salle entre amis et entre avec le code *$code*.';
  @override
  String get inviteCopied =>
      'Invitation copiée. Il suffit de la coller dans la discussion.';
  @override
  String errorText(String code) => switch (code) {
    'seat_lost' => 'Votre place a été libérée car vous êtes resté absent trop longtemps. Revenez avec le code.',
    'no_room' => 'Salle introuvable. Vérifiez le code.',
    'room_gone' => 'Cette salle est fermée. Crées-en une autre pour continuer.',
    'room_full' => 'Cette salle est déjà pleine.',
    'already_started' => 'La partie de cette salle a déjà commencé.',
    'forfeited' =>
      'Cette partie rapide compte déjà comme une défaite pour vous.',
    'not_enough_players' => 'Il faut au moins 2 joueurs.',
    _ => 'Une erreur est survenue. Réessayez.',
  };
}
