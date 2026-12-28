import 'package:material_ui/material_ui.dart';

import '../engine.dart';
import '../ui/style/board_style.dart';
import 'strings.dart';
import '../ui/app_settings.dart' show ScreenRotation, TextSize;

/// Português (Brasil).
class StringsPt extends Strings {
  const StringsPt();

  @override
  AppLanguage get language => AppLanguage.pt;

  @override
  String get tagline => 'Ludo com amigos';
  @override
  String get back => 'Voltar';
  @override
  String get close => 'Fechar';
  @override
  String get backToMenu => 'Voltar ao menu';
  @override
  String get settings => 'Configurações';
  @override
  String get loading => 'Carregando';
  @override
  String get you => 'Você';
  @override
  String colorName(PlayerColor color) => switch (color) {
    PlayerColor.red => 'Vermelho',
    PlayerColor.green => 'Verde',
    PlayerColor.yellow => 'Amarelo',
    PlayerColor.blue => 'Azul',
  };
  @override
  String joinNames(List<String> names) => names.length < 2
      ? names.join()
      : '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';

  @override
  String get tapToContinue => 'Toque para continuar';

  @override
  String get continueGame => 'Continuar partida';
  @override
  String get localGame => 'Jogo local';
  @override
  String get onlineSoon => 'Online (em breve)';
  @override
  String levelSummary(String level, int stars, int maxStars, int xp) =>
      'Nível $level, $stars de $maxStars estrelas, $xp XP.';
  @override
  String get seeProgress => 'Ver progresso';

  @override
  String levelName(int index) =>
      const ['Iniciante', 'Aprendiz', 'Estrategista', 'Mestre', 'Lenda'][index];

  @override
  String get rotationTitle => 'Rotação da tela';
  @override
  String rotationLabel(ScreenRotation rotation) => switch (rotation) {
    ScreenRotation.auto => 'Auto',
    ScreenRotation.landscape => 'Paisagem',
    ScreenRotation.portrait => 'Retrato',
  };
  @override
  String get textSizeTitle => 'Tamanho do texto';
  @override
  String textSizeLabel(TextSize size) => switch (size) {
    TextSize.small => 'Pequeno',
    TextSize.medium => 'Médio',
    TextSize.large => 'Grande',
  };
  @override
  String themeLabel(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Sistema',
    ThemeMode.light => 'Claro',
    ThemeMode.dark => 'Escuro',
  };
  @override
  String styleLabel(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'Clássico',
    BoardStyleId.wood => 'Madeira',
    BoardStyleId.neon => 'Neon',
    BoardStyleId.candy => 'Doce',
    BoardStyleId.dogs => 'Cães',
    BoardStyleId.elements => 'Elementos',
  };
  @override
  String get theme => 'Claro ou escuro';
  @override
  String get sound => 'Som';
  @override
  String get music => 'Música';
  @override
  String get soundEffects => 'Efeitos sonoros';
  @override
  String get vibration => 'Vibração';
  @override
  String get vibrationInfo => 'Na sua vez, no seu dado e nas capturas';
  @override
  String get feedback => 'Enviar opinião';
  @override
  String get feedbackInfo => 'Sugestões ou problemas, por e-mail';
  @override
  String feedbackSubject(String app) => 'Opinião sobre o $app';
  @override
  String get feedbackBody => 'Conte o que achou ou o que deu errado:';
  @override
  String get noMailApp =>
      'Não encontramos um app de e-mail neste aparelho. Escreva para:';
  @override
  String get copyEmail => 'Copiar e-mail';
  @override
  String get languageTitle => 'Idioma';
  @override
  String get languageAuto => 'Automático';
  @override
  String get about => 'Sobre';
  @override
  String aboutApp(String name) => 'Sobre o $name';
  @override
  String versionLabel(String version) => 'Versão $version';
  @override
  String get rulesCredits => 'Regras e créditos';
  @override
  String get inUse => 'Em uso';
  @override
  String get comingSoon => 'Em breve';
  @override
  String get customize => 'Personalizar';
  @override
  String themeNamed(String name) => 'Tema $name';
  @override
  String styleAbout(BoardStyleId id) => switch (id) {
    BoardStyleId.classic => 'O ludo de sempre, com relevo',
    BoardStyleId.wood => 'Tabuleiro entalhado e pegadas pelo caminho',
    BoardStyleId.neon => 'Luzes que deixam rastro no escuro',
    BoardStyleId.candy => 'Confeitos por onde a peça passa',
    BoardStyleId.dogs => 'Cada cor é um cachorro',
    BoardStyleId.elements => 'Fogo, terra, ar e água',
  };
  @override
  String get characters => 'Personagens';
  @override
  String characterName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Peão',
    PieceCharacter.frog => 'Sapo',
    PieceCharacter.dragon => 'Dragãozinho',
    PieceCharacter.wizard => 'Maguinho',
    PieceCharacter.astronaut => 'Astronauta',
    PieceCharacter.ninja => 'Gato ninja',
    PieceCharacter.alien => 'Alien',
    PieceCharacter.robot => 'Robô',
    PieceCharacter.octopus => 'Polvo pirata',
  };
  @override
  String captureName(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Empurrão',
    PieceCharacter.frog => 'Linguada',
    PieceCharacter.dragon => 'Sopro de fogo',
    PieceCharacter.wizard => 'Feitiço',
    PieceCharacter.astronaut => 'Foguete',
    PieceCharacter.ninja => 'Golpe relâmpago',
    PieceCharacter.alien => 'Abdução',
    PieceCharacter.robot => 'Garra',
    PieceCharacter.octopus => 'Canhão',
  };
  @override
  String captureAbout(PieceCharacter character) => switch (character) {
    PieceCharacter.pin => 'Pula em cima da peça e empurra até a base.',
    PieceCharacter.frog => 'Puxa a peça com a língua, engole e cospe na base.',
    PieceCharacter.dragon => 'A peça fica tostada e corre para a base.',
    PieceCharacter.wizard => 'A peça some em fumaça e reaparece tonta na base.',
    PieceCharacter.astronaut => 'Um foguete pega a peça e leva para a base.',
    PieceCharacter.ninja => 'Some, ataca e a peça sai rodopiando.',
    PieceCharacter.alien => 'O raio do disco voador leva a peça para a base.',
    PieceCharacter.robot => 'Agarra a peça e solta na base dela.',
    PieceCharacter.octopus => 'Põe a peça no canhão e dispara para a base.',
  };
  @override
  String get useTheme => 'Usar';
  @override
  String get freeTheme => 'Grátis';
  @override
  String get specialTheme => 'Especial';
  @override
  String get specialThemes => 'Temas especiais';
  @override
  String get specialThemesBeta =>
      'Um presente para quem testa o jogo: são seus, mesmo depois do lançamento.';
  @override
  String get specialThemesTester =>
      'Um presente por ter testado o jogo. Obrigado!';
  @override
  String get specialThemesLocked =>
      'Estão quase chegando. Toque para dar uma espiada.';
  @override
  String get muted => 'sem som';
  @override
  String volumeOf(int value, int max) => '$value de $max';
  @override
  String decrease(String what) => 'Diminuir ${what.toLowerCase()}';
  @override
  String increase(String what) => 'Aumentar ${what.toLowerCase()}';

  @override
  List<String> get rules => const [
    'Cada jogador tem 4 peças. Vence quem levar todas ao centro primeiro.',
    'Com 3 ou 4 jogadores, a partida segue até sair o 2º lugar. No placar, '
        'desempatam as peças no centro, as capturas e as peças perdidas.',
    'Uma peça só sai da base com 1 ou 6.',
    'Tirar 6 dá direito a jogar de novo. Três 6 seguidos fazem perder a vez.',
    'Parar numa casa com peça adversária manda essa peça de volta para a '
        'base e dá outra jogada.',
    'As casas de saída e as estrelas são seguras: ninguém é capturado nelas.',
    'Duas ou mais peças da mesma cor na mesma casa ficam protegidas.',
    'Para entrar no centro é preciso tirar o número exato. Chegar lá também '
        'dá outra jogada.',
  ];
  @override
  String get aboutBlurb =>
      'O clássico jogo de tabuleiro para 2 a 4 jogadores. Jogue contra 1 a 3 '
      'máquinas ou online com seus amigos.';
  @override
  String get howToPlay => 'Como jogar';
  @override
  String get credits => 'Créditos';
  @override
  String creditsText(String author) =>
      'Desenvolvido por $author.\nFeito com Flutter.';

  @override
  String get newGame => 'Nova partida';
  @override
  String get yourColor => 'Sua cor';
  @override
  String get bots => 'Máquinas';
  @override
  String botCount(int n) => n == 1 ? '1 máquina' : '$n máquinas';
  @override
  String setupSummary(String yourColor, List<String> rivals) =>
      'Você ($yourColor) contra ${joinNames(rivals)}.';
  @override
  String get everyoneRolls => 'Todos rolam o dado: quem tirar mais começa.';
  @override
  String get startGame => 'Iniciar partida';

  @override
  String get resignQuestion => 'Desistir da partida?';
  @override
  String get resignBody =>
      'A partida será encerrada e não poderá ser continuada. '
      'Para só pausar, use a seta de voltar.';
  @override
  String get keepPlaying => 'Continuar jogando';
  @override
  String get resign => 'Desistir';
  @override
  String get resignTooltip => 'Desistir da partida';
  @override
  String get yourTurn => 'Sua vez';
  @override
  String get playing => 'Jogando';
  @override
  String inCenter(int n) => '$n no centro';
  @override
  String get human => 'Pessoa';
  @override
  String get bot => 'Máquina';
  @override
  String get gameOver => 'Fim de jogo';
  @override
  String turnOf(String name) => 'Vez do $name…';
  @override
  String turnOfNickname(String nickname) => 'Vez de $nickname…';
  @override
  String rolled(String who, int value, {required bool isYou}) =>
      '$who tirou $value! Toque em uma peça destacada.';
  @override
  String get yourTurnRoll => 'Sua vez: role o dado.';
  @override
  String turnOfRoll(String name) => 'Vez do $name: role o dado.';
  @override
  String get choosePiece => 'Escolha uma peça';
  @override
  String get rollDice => 'Rolar dado';
  @override
  String get wait => 'Aguarde';
  @override
  String starts(String name, {required bool isYou}) =>
      isYou ? 'Você começa!' : '$name começa!';
  @override
  String tie(List<String> names) =>
      'Empate! ${joinNames(names)} rolam de novo.';
  @override
  String get whoStarts => 'Quem começa?';
  @override
  String get timeUntilStart => 'Tempo até a partida começar';
  @override
  String get dice => 'Dado';
  @override
  String diceShowing(int value) => 'Dado mostrando $value';
  @override
  String movePiece(int number, String color) =>
      'Mover peça $number (${color.toLowerCase()})';

  @override
  String get youWon => 'Você venceu!';
  @override
  String playerWon(String name) => '$name venceu';
  @override
  String get allPiecesHome => 'Suas 4 peças chegaram ao centro.';
  @override
  String get notThisTime => 'Não foi dessa vez. Que tal a revanche?';
  @override
  String get playAgain => 'Jogar de novo';
  @override
  String get rematch => 'Revanche';
  @override
  String place(int n) => '$nº';
  @override
  String homeCount(int n) => '$n/4 no centro';
  @override
  String tally(int captures, int losses) =>
      '${captures == 1 ? '1 captura' : '$captures capturas'} · '
      '${losses == 1 ? '1 perdida' : '$losses perdidas'}';
  @override
  String get secondPlace => 'Você ficou em 2º lugar.';
  @override
  String get keepGoingQuestion => 'Quer continuar pelo 2º lugar?';
  @override
  String get keepGoing => 'Continuar';
  @override
  String get seeResults => 'Ver placar';
  @override
  String get endNowQuestion => 'Encerrar a partida?';
  @override
  String get endNowBody => 'Vale a sua colocação de agora.';
  @override
  String get endNow => 'Encerrar';

  @override
  String get progressTitle => 'Seu progresso';
  @override
  String get games => 'Partidas';
  @override
  String get wins => 'Vitórias';
  @override
  String get winRate => 'Aproveitamento';
  @override
  String get currentStreak => 'Sequência atual';
  @override
  String get bestStreak => 'Melhor sequência';
  @override
  String get captures => 'Capturas';
  @override
  String get piecesHome => 'Peças no centro';
  @override
  String get resigns => 'Desistências';
  @override
  String get perMode => 'Por partida';
  @override
  String vsBots(int n) => n == 1 ? 'Contra 1 máquina' : 'Contra $n máquinas';
  @override
  String get howToEarnXp => 'Como ganhar XP';
  @override
  String get rulePlacement =>
      '1º lugar: 100 · 2º: 50 · 3º: 25 (o último não pontua)';
  @override
  String ruleDuel(int xp) => 'Vitória contra 1 máquina: $xp';
  @override
  String rulePerPiece(int capture, int home) =>
      'Cada captura: +$capture · cada peça no centro: +$home';
  @override
  String get ruleStreak => 'Vitórias seguidas: +10% cada, até +50%';
  @override
  String get ruleResign => 'Desistir conta como derrota';
  @override
  String get levels => 'Níveis';
  @override
  String get noneYet => 'nenhuma ainda';
  @override
  String winsOf(int wins, int games, int percent) =>
      '$wins de $games  ·  $percent%';
  @override
  String get maxLevel => 'Nível máximo';
  @override
  String xpToLevel(int xp, String level) => 'Faltam $xp XP para $level';
  @override
  String xpToStar(int xp) => 'Faltam $xp XP para a próxima estrela';
  @override
  String placementXp(int xp) => 'Colocação +$xp';
  @override
  String capturesXp(int xp) => 'Capturas +$xp';
  @override
  String piecesHomeXp(int xp) => 'Peças no centro +$xp';
  @override
  String streakXp(int streak, int xp) => 'Sequência de $streak +$xp';
  @override
  String newLevel(String level) => 'Novo nível: $level!';
  @override
  String newStar(String level) => 'Nova estrela em $level!';

  // Perfil
  @override
  String get profileTitle => 'Perfil';
  @override
  String get editProfile => 'Editar perfil';
  @override
  String get nickname => 'Apelido';
  @override
  String get nicknameHint => 'Como você quer ser chamado';
  @override
  String get preferredColor => 'Cor preferida';
  @override
  String get preferredColorInfo =>
      'Você joga sempre com ela, também no online. Cada pessoa vê a própria cor no celular dela.';
  @override
  String playsAs(PlayerColor color) =>
      'Joga de ${colorName(color).toLowerCase()}';
  @override
  String get preferredSelected => 'Sua cor preferida já vem escolhida.';
  @override
  String get onlyThisGame =>
      'Só nesta partida. Sua preferida continua a mesma.';
  @override
  String get firstColorTitle => 'Qual é a cor do seu peão?';
  @override
  String get firstColorInfo =>
      'Você joga sempre com ela. Dá para mudar quando quiser: toque no seu nome na tela inicial.';
  @override
  String get firstColorDone => 'Começar';
  @override
  String get preferred => 'Preferida';
  @override
  String get save => 'Salvar';
  @override
  String get cancel => 'Cancelar';
  @override
  String get defaultPlayer => 'Jogador';
  @override
  String get backupTitle => 'Backup na nuvem';
  @override
  String get backupBody =>
      'Para não perder o progresso ao trocar de celular, o perfil vai poder ser ligado a uma conta.';

  // Política de privacidade
  @override
  String get privacyPolicy => 'Política de privacidade';
  @override
  String get privacySubtitle => 'Como o V-Ludo cuida dos seus dados';
  @override
  String get privacyUpdated => 'Atualizada em 26 de dezembro de 2026';
  @override
  List<(String, String)> privacySections({
    required String app,
    required String author,
    required String email,
  }) => [
    (
      'Resumo',
      'O $app não vende dados pessoais e não tem anúncios. Contra a máquina, tudo fica só no seu aparelho. No modo online, o jogo envia ao nosso servidor apenas o necessário para a partida acontecer.',
    ),
    (
      'O que fica salvo no aparelho',
      'Suas preferências (tema, estilo do tabuleiro, idioma, volumes e tamanho do texto), a partida em andamento, o seu progresso (XP, nível, estatísticas e o histórico das últimas 200 partidas), o seu perfil (apelido, cor preferida e um código aleatório criado no próprio aparelho) e, se for o caso, a marca de que você participou dos testes do jogo. Se você jogar online, o aparelho também guarda o código da sala e uma chave para voltar à partida se a conexão cair. Na versão para navegador, tudo isso fica guardado só no navegador. Se o backup do Android estiver ligado no seu celular, o Google pode guardar uma cópia desses dados na sua conta, para restaurá-los quando você reinstalar o app.',
    ),
    (
      'Modo online',
      'Quando você joga online, o app envia ao servidor o seu apelido, a sua cor preferida e as suas jogadas. O apelido aparece para os outros jogadores da mesma sala. O servidor guarda a sala só na memória, enquanto a partida acontece, e a apaga até 10 minutos depois que todos saem. Não pedimos cadastro e não guardamos o histórico das partidas online.',
    ),
    (
      'Onde fica o servidor',
      'O servidor está hospedado na Fly.io, nos Estados Unidos. Como em qualquer serviço na internet, ele recebe o endereço IP do seu aparelho para conseguir responder, e a Fly.io pode manter registros técnicos por um tempo limitado, para segurança e funcionamento. Nós não usamos o endereço IP para identificar você.',
    ),
    (
      'Anúncios e terceiros',
      'Não há anúncios nem ferramentas de análise ou rastreamento. Além da hospedagem do servidor, não compartilhamos dados com outras empresas.',
    ),
    (
      'Permissões',
      'O $app usa só o acesso à internet, para o modo online. Ele não pede acesso a contatos, localização, câmera, microfone, fotos ou arquivos.',
    ),
    (
      'Crianças',
      'O V-Ludo é para pessoas com 13 anos ou mais. Não pedimos idade nem cadastro, e o modo online mostra só o apelido escolhido. Recomendamos não usar o nome verdadeiro como apelido.',
    ),
    (
      'Como apagar seus dados',
      'Para apagar tudo do aparelho, desinstale o app ou limpe os dados dele nas configurações do celular. No navegador, basta limpar os dados do site. Os dados de uma partida online somem do servidor sozinhos quando a sala termina.',
    ),
    (
      'Seus direitos (LGPD)',
      'Como não guardamos dados pessoais depois que a partida termina, não temos dados seus para consultar, corrigir ou excluir. Se tiver dúvidas ou quiser exercer seus direitos, fale com a gente pelo contato abaixo.',
    ),
    (
      'Mudanças nesta política',
      'Quando o jogo ganhar conta, backup na nuvem, ranking ou anúncios, esta política será atualizada antes. Ela vai explicar quais dados passam a ser usados e por quê, e você poderá escolher se quer usar esses recursos.',
    ),
    (
      'Contato',
      'Responsável: $author.${email.isEmpty ? '' : ' E-mail: $email. Se você enviar sua opinião pelo app, a mensagem sai do seu próprio e-mail e já traz a versão do app, o modelo e o sistema do aparelho. Você vê tudo e pode apagar antes de enviar.'}',
    ),
  ];
}
