import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../ui/style/board_style.dart';
import 'strings.dart';
import '../ui/app_settings.dart' show ScreenRotation, TextSize;

/// Español.
class StringsEs extends Strings {
  const StringsEs();

  @override
  AppLanguage get language => AppLanguage.es;

  @override
  String get tagline => 'Ludo con amigos';
  @override
  String get back => 'Volver';
  @override
  String get close => 'Cerrar';
  @override
  String get backToMenu => 'Volver al menú';
  @override
  String get settings => 'Ajustes';
  @override
  String get loading => 'Cargando';
  @override
  String get you => 'Tú';
  @override
  String colorName(PlayerColor color) => switch (color) {
    PlayerColor.red => 'Rojo',
    PlayerColor.green => 'Verde',
    PlayerColor.yellow => 'Amarillo',
    PlayerColor.blue => 'Azul',
  };
  @override
  String joinNames(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} y ${names.last}';

  @override
  String get tapToContinue => 'Toca para continuar';

  @override
  String get continueGame => 'Continuar partida';
  @override
  String get localGame => 'Jugar sin conexión';
  @override
  String get onlineSoon => 'En línea (próximamente)';
  @override
  String levelSummary(String level, int stars, int maxStars, int xp) =>
      'Nivel $level, $stars de $maxStars estrellas, $xp XP.';
  @override
  String get seeProgress => 'Ver progreso';

  @override
  String levelName(int index) => const [
    'Principiante',
    'Aprendiz',
    'Estratega',
    'Maestro',
    'Leyenda',
  ][index];

  @override
  String get rotationTitle => 'Rotación de pantalla';
  @override
  String rotationLabel(ScreenRotation rotation) => switch (rotation) {
    ScreenRotation.auto => 'Auto',
    ScreenRotation.landscape => 'Horizontal',
    ScreenRotation.portrait => 'Vertical',
  };
  @override
  String get textSizeTitle => 'Tamaño del texto';
  @override
  String textSizeLabel(TextSize size) => switch (size) {
    TextSize.small => 'Pequeño',
    TextSize.medium => 'Mediano',
    TextSize.large => 'Grande',
  };
  @override
  String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Sistema',
    ThemeMode.light => 'Claro',
    ThemeMode.dark => 'Oscuro',
  };
  @override
  String styleLabel(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'Clásico',
    BoardStyleId.wood => 'Madera',
    BoardStyleId.neon => 'Neón',
    BoardStyleId.candy => 'Dulce',
    BoardStyleId.dogs => 'Perros',
    BoardStyleId.elements => 'Elementos',
  };
  @override
  String get theme => 'Claro u oscuro';
  @override
  String get sound => 'Sonido';
  @override
  String get music => 'Música';
  @override
  String get soundEffects => 'Efectos de sonido';
  @override
  String get vibration => 'Vibración';
  @override
  String get vibrationInfo => 'En tu turno, tu dado y las capturas';
  @override
  String get feedback => 'Enviar opinión';
  @override
  String get feedbackInfo => 'Sugerencias o problemas, por correo';
  @override
  String feedbackSubject(String app) => 'Opinión sobre $app';
  @override
  String get feedbackBody => 'Cuéntanos qué te pareció o qué salió mal:';
  @override
  String get noMailApp =>
      'No encontramos una app de correo en este dispositivo. Escribe a:';
  @override
  String get copyEmail => 'Copiar correo';
  @override
  String get languageTitle => 'Idioma';
  @override
  String get languageAuto => 'Automático';
  @override
  String get about => 'Acerca de';
  @override
  String aboutApp(String name) => 'Acerca de $name';
  @override
  String versionLabel(String version) => 'Versión $version';
  @override
  String get rulesCredits => 'Reglas y créditos';
  @override
  String get inUse => 'En uso';
  @override
  String get comingSoon => 'Próximamente';
  @override
  String get customize => 'Personalizar';
  @override
  String themeNamed(String name) => 'Tema $name';
  @override
  String styleAbout(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'El ludo de siempre, con relieve',
    BoardStyleId.wood => 'Tablero tallado y huellas en el camino',
    BoardStyleId.neon => 'Luces que dejan rastro en la oscuridad',
    BoardStyleId.candy => 'Confites por donde pasa la ficha',
    BoardStyleId.dogs => 'Cada color es un perro',
    BoardStyleId.elements => 'Fuego, tierra, aire y agua',
  };
  @override
  String get characters => 'Personajes';
  @override
  String characterName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Peón',
    PieceCharacter.frog => 'Rana',
    PieceCharacter.dragon => 'Dragoncito',
    PieceCharacter.wizard => 'Maguito',
    PieceCharacter.astronaut => 'Astronauta',
    PieceCharacter.ninja => 'Gato ninja',
    PieceCharacter.alien => 'Alien',
    PieceCharacter.robot => 'Robot',
    PieceCharacter.octopus => 'Pulpo pirata',
  };
  @override
  String captureName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Empujón',
    PieceCharacter.frog => 'Lengüetazo',
    PieceCharacter.dragon => 'Aliento de fuego',
    PieceCharacter.wizard => 'Hechizo',
    PieceCharacter.astronaut => 'Cohete',
    PieceCharacter.ninja => 'Golpe relámpago',
    PieceCharacter.alien => 'Abducción',
    PieceCharacter.robot => 'Garra',
    PieceCharacter.octopus => 'Cañón',
  };
  @override
  String captureAbout(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Salta sobre la ficha y la empuja hasta su casa.',
    PieceCharacter.frog =>
      'Atrapa la ficha con la lengua, la traga y la escupe en su casa.',
    PieceCharacter.dragon => 'La ficha queda tostada y corre a su casa.',
    PieceCharacter.wizard =>
      'La ficha se esfuma y reaparece mareada en su casa.',
    PieceCharacter.astronaut =>
      'Un cohete recoge la ficha y la lleva a su casa.',
    PieceCharacter.ninja => 'Desaparece, ataca y la ficha sale girando.',
    PieceCharacter.alien => 'El rayo del platillo lleva la ficha a su casa.',
    PieceCharacter.robot => 'Agarra la ficha y la suelta en su casa.',
    PieceCharacter.octopus =>
      'Mete la ficha en el cañón y la dispara a su casa.',
  };
  @override
  String get useTheme => 'Usar';
  @override
  String get freeTheme => 'Gratis';
  @override
  String get specialTheme => 'Especial';
  @override
  String get specialThemes => 'Temas especiales';
  @override
  String get specialThemesBeta =>
      'Un regalo para quienes prueban el juego: son tuyos, incluso después del lanzamiento.';
  @override
  String get specialThemesTester =>
      'Un regalo por haber probado el juego. ¡Gracias!';
  @override
  String get specialThemesLocked =>
      'Ya casi llegan. Toca para echar un vistazo.';
  @override
  String get muted => 'sin sonido';
  @override
  String volumeOf(int value, int max) => '$value de $max';
  @override
  String decrease(String what) => 'Bajar ${what.toLowerCase()}';
  @override
  String increase(String what) => 'Subir ${what.toLowerCase()}';

  @override
  List<String> get rules => const [
    'Cada jugador tiene 4 fichas. Gana quien lleve todas al centro primero.',
    'Con 3 o 4 jugadores, la partida sigue hasta definir el 2º lugar. '
        'Desempatan las fichas en el centro, las capturas y las perdidas.',
    'Una ficha solo sale de casa con un 1 o un 6.',
    'Sacar un 6 da derecho a tirar otra vez. Tres 6 seguidos hacen perder el '
        'turno.',
    'Caer en una casilla con una ficha rival la manda de vuelta a su casa y '
        'da otra tirada.',
    'Las casillas de salida y las estrellas son seguras: nadie puede ser '
        'capturado en ellas.',
    'Dos o más fichas del mismo color en la misma casilla quedan protegidas.',
    'Para entrar al centro hay que sacar el número exacto. Llegar también da '
        'otra tirada.',
  ];
  @override
  String get aboutBlurb =>
      'El clásico juego de mesa para 2 a 4 jugadores. Juega contra 1 a 3 '
      'rivales de la máquina o en línea con tus amigos.';
  @override
  String get howToPlay => 'Cómo jugar';
  @override
  String get credits => 'Créditos';
  @override
  String creditsText(String author) =>
      'Desarrollado por $author.\nHecho con Flutter.';

  @override
  String get newGame => 'Nueva partida';
  @override
  String get yourColor => 'Tu color';
  @override
  String get bots => 'Rivales';
  @override
  String botCount(int n) => n == 1 ? '1 rival' : '$n rivales';
  @override
  String setupSummary(String yourColor, List<String> rivals) =>
      'Tú ($yourColor) contra ${joinNames(rivals)}.';
  @override
  String get everyoneRolls => 'Todos tiran el dado: empieza quien saque más.';
  @override
  String get startGame => 'Empezar partida';

  @override
  String get resignQuestion => '¿Abandonar la partida?';
  @override
  String get resignBody =>
      'La partida terminará y no se podrá continuar. '
      'Para solo pausar, usa la flecha de volver.';
  @override
  String get keepPlaying => 'Seguir jugando';
  @override
  String get resign => 'Abandonar';
  @override
  String get resignTooltip => 'Abandonar la partida';
  @override
  String get yourTurn => 'Tu turno';
  @override
  String get playing => 'Jugando';
  @override
  String inCenter(int n) => '$n en el centro';
  @override
  String get human => 'Persona';
  @override
  String get bot => 'Máquina';
  @override
  String get gameOver => 'Fin del juego';
  @override
  String turnOf(String name) => 'Turno de $name…';
  @override
  String rolled(String who, int value, {required bool isYou}) => isYou
      ? '¡Sacaste $value! Toca una ficha resaltada.'
      : '¡$who sacó $value! Toca una ficha resaltada.';
  @override
  String get yourTurnRoll => 'Tu turno: tira el dado.';
  @override
  String turnOfRoll(String name) => 'Turno de $name: tira el dado.';
  @override
  String get choosePiece => 'Elige una ficha';
  @override
  String get rollDice => 'Tirar dado';
  @override
  String get wait => 'Espera';
  @override
  String starts(String name, {required bool isYou}) =>
      isYou ? '¡Empiezas tú!' : '¡Empieza $name!';
  @override
  String tie(List<String> names) =>
      '¡Empate! ${joinNames(names)} tiran de nuevo.';
  @override
  String get whoStarts => '¿Quién empieza?';
  @override
  String get timeUntilStart => 'Tiempo hasta que empiece la partida';
  @override
  String get dice => 'Dado';
  @override
  String diceShowing(int value) => 'Dado con $value';
  @override
  String movePiece(int number, String color) =>
      'Mover ficha $number (${color.toLowerCase()})';

  @override
  String get youWon => '¡Ganaste!';
  @override
  String playerWon(String name) => 'Ganó $name';
  @override
  String get allPiecesHome => 'Tus 4 fichas llegaron al centro.';
  @override
  String get notThisTime => 'Esta vez no. ¿Qué tal la revancha?';
  @override
  String get playAgain => 'Jugar otra vez';
  @override
  String get rematch => 'Revancha';
  @override
  String place(int n) => '$nº';
  @override
  String homeCount(int n) => '$n/4 en el centro';
  @override
  String tally(int captures, int losses) =>
      '${captures == 1 ? '1 captura' : '$captures capturas'} · '
      '${losses == 1 ? '1 perdida' : '$losses perdidas'}';
  @override
  String get secondPlace => 'Quedaste en 2º lugar.';
  @override
  String get keepGoingQuestion => '¿Quieres seguir por el 2º lugar?';
  @override
  String get keepGoing => 'Seguir';
  @override
  String get seeResults => 'Ver resultados';
  @override
  String get endNowQuestion => '¿Terminar la partida?';
  @override
  String get endNowBody => 'Cuenta tu posición actual.';
  @override
  String get endNow => 'Terminar';

  @override
  String get progressTitle => 'Tu progreso';
  @override
  String get games => 'Partidas';
  @override
  String get wins => 'Victorias';
  @override
  String get winRate => 'Porcentaje';
  @override
  String get currentStreak => 'Racha actual';
  @override
  String get bestStreak => 'Mejor racha';
  @override
  String get captures => 'Capturas';
  @override
  String get piecesHome => 'Fichas al centro';
  @override
  String get resigns => 'Abandonos';
  @override
  String get perMode => 'Por tipo de partida';
  @override
  String vsBots(int n) => n == 1 ? 'Contra 1 rival' : 'Contra $n rivales';
  @override
  String get howToEarnXp => 'Cómo ganar XP';
  @override
  String get rulePlacement =>
      '1.er lugar: 100 · 2.º: 50 · 3.º: 25 (el último no suma)';
  @override
  String ruleDuel(int xp) => 'Victoria contra 1 rival: $xp';
  @override
  String rulePerPiece(int capture, int home) =>
      'Cada captura: +$capture · cada ficha al centro: +$home';
  @override
  String get ruleStreak => 'Victorias seguidas: +10% cada una, hasta +50%';
  @override
  String get ruleResign => 'Abandonar cuenta como derrota';
  @override
  String get levels => 'Niveles';
  @override
  String get noneYet => 'ninguna aún';
  @override
  String winsOf(int wins, int games, int percent) =>
      '$wins de $games  ·  $percent%';
  @override
  String get maxLevel => 'Nivel máximo';
  @override
  String xpToLevel(int xp, String level) => 'Faltan $xp XP para $level';
  @override
  String xpToStar(int xp) => 'Faltan $xp XP para la próxima estrella';
  @override
  String placementXp(int xp) => 'Posición +$xp';
  @override
  String capturesXp(int xp) => 'Capturas +$xp';
  @override
  String piecesHomeXp(int xp) => 'Fichas al centro +$xp';
  @override
  String streakXp(int streak, int xp) => 'Racha de $streak +$xp';
  @override
  String newLevel(String level) => '¡Nuevo nivel: $level!';
  @override
  String newStar(String level) => '¡Nueva estrella en $level!';

  // Perfil
  @override
  String get profileTitle => 'Perfil';
  @override
  String get editProfile => 'Editar perfil';
  @override
  String get nickname => 'Apodo';
  @override
  String get nicknameHint => 'Cómo quieres que te llamen';
  @override
  String get preferredColor => 'Color preferido';
  @override
  String get preferredColorInfo =>
      'Siempre juegas con él, también en línea. Cada persona ve su propio color en su móvil.';
  @override
  String playsAs(PlayerColor color) =>
      'Juega con ${colorName(color).toLowerCase()}';
  @override
  String get preferredSelected => 'Tu color preferido ya viene elegido.';
  @override
  String get onlyThisGame => 'Solo en esta partida. Tu preferido sigue igual.';
  @override
  String get firstColorTitle => '¿De qué color es tu peón?';
  @override
  String get firstColorInfo =>
      'Siempre juegas con él. Puedes cambiarlo cuando quieras: toca tu nombre en la pantalla de inicio.';
  @override
  String get firstColorDone => 'Empezar';
  @override
  String get preferred => 'Preferido';
  @override
  String get save => 'Guardar';
  @override
  String get cancel => 'Cancelar';
  @override
  String get defaultPlayer => 'Jugador';
  @override
  String get backupTitle => 'Copia en la nube';
  @override
  String get backupBody =>
      'Para no perder tu progreso al cambiar de móvil, podrás vincular el perfil a una cuenta.';

  // Política de privacidade
  @override
  String get privacyPolicy => 'Política de privacidad';
  @override
  String get privacySubtitle => 'Cómo V-Ludo cuida tus datos';
  @override
  String get privacyUpdated => 'Actualizada el 26 de diciembre de 2026';
  @override
  List<(String, String)> privacySections({
    required String app,
    required String author,
    required String email,
  }) => [
    (
      'Resumen',
      '$app no vende datos personales y no tiene anuncios. Contra la máquina, todo se queda solo en tu dispositivo. En el modo en línea, el juego envía a nuestro servidor solo lo necesario para que la partida funcione.',
    ),
    (
      'Qué se guarda en el dispositivo',
      'Tus preferencias (tema, estilo del tablero, idioma, volúmenes y tamaño del texto), la partida en curso, tu progreso (XP, nivel, estadísticas y el historial de las últimas 200 partidas), tu perfil (apodo, color preferido y un código aleatorio creado en el propio dispositivo) y, si corresponde, la marca de que participaste en las pruebas del juego. Si juegas en línea, el dispositivo también guarda el código de la sala y una clave para volver a la partida si se cae la conexión. En la versión para navegador, todo esto se guarda solo en el navegador. Si la copia de seguridad de Android está activada, Google puede guardar una copia de estos datos en tu cuenta, para restaurarlos cuando reinstales la app.',
    ),
    (
      'Modo en línea',
      'Cuando juegas en línea, la app envía al servidor tu apodo, tu color preferido y tus jugadas. El apodo se muestra a los demás jugadores de la misma sala. El servidor guarda la sala solo en memoria mientras dura la partida y la borra hasta 10 minutos después de que todos salen. No pedimos registro y no guardamos el historial de las partidas en línea.',
    ),
    (
      'Dónde está el servidor',
      'El servidor está alojado en Fly.io, en Estados Unidos. Como cualquier servicio de internet, recibe la dirección IP de tu dispositivo para poder responder, y Fly.io puede guardar registros técnicos durante un tiempo limitado, por seguridad y funcionamiento. No usamos la dirección IP para identificarte.',
    ),
    (
      'Anuncios y terceros',
      'No hay anuncios ni herramientas de análisis o rastreo. Aparte del alojamiento del servidor, no compartimos datos con otras empresas.',
    ),
    (
      'Permisos',
      '$app usa solo el acceso a internet, para el modo en línea. No pide acceso a contactos, ubicación, cámara, micrófono, fotos ni archivos.',
    ),
    (
      'Niños',
      'V-Ludo es para personas de 13 años o más. No pedimos edad ni registro, y el modo en línea muestra solo el apodo elegido. Recomendamos no usar el nombre real como apodo.',
    ),
    (
      'Cómo borrar tus datos',
      'Para borrarlo todo del dispositivo, desinstala la app o borra sus datos en los ajustes del móvil. En el navegador, borra los datos del sitio. Los datos de una partida en línea desaparecen del servidor solos cuando termina la sala.',
    ),
    (
      'Tus derechos',
      'Como no guardamos datos personales después de que termina la partida, no tenemos datos tuyos para consultar, corregir o eliminar. Si tienes dudas o quieres ejercer tus derechos, escríbenos al contacto de abajo.',
    ),
    (
      'Cambios en esta política',
      'Cuando el juego tenga cuenta, copia en la nube, ranking o anuncios, esta política se actualizará antes. Explicará qué datos se usan y por qué, y podrás elegir si quieres usar esas funciones.',
    ),
    (
      'Contacto',
      'Responsable: $author.${email.isEmpty ? '' : ' Correo: $email. Si envías tu opinión desde la app, el mensaje sale de tu propio correo y ya incluye la versión de la app, el modelo y el sistema del dispositivo. Puedes verlo todo y borrarlo antes de enviar.'}',
    ),
  ];
}
