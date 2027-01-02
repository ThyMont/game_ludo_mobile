import 'package:ludo/achievements/achievements.dart';

/// Nome e descrição de uma conquista num idioma. O Play Console não aceita
/// vírgula nestes textos quando eles vêm pelo arquivo de importação.
typedef AchievementText = (String name, String description);

/// Ordem na lista do Play Games e textos: português (o padrão), inglês,
/// espanhol e francês.
const achievementTexts =
    <
      Achievement,
      ({
        AchievementText pt,
        AchievementText en,
        AchievementText es,
        AchievementText fr,
      })
    >{
      Achievement.tutorial: (
        pt: ('Primeiros passos', 'Conclua o tutorial completo'),
        en: ('First Steps', 'Finish the full tutorial'),
        es: ('Primeros pasos', 'Termina el tutorial completo'),
        fr: ('Premiers pas', 'Termine le tutoriel complet'),
      ),
      Achievement.firstHome: (
        pt: ('Lar doce lar', 'Leve uma peça até o centro'),
        en: ('Home Sweet Home', 'Bring a piece to the center'),
        es: ('Hogar dulce hogar', 'Lleva una ficha al centro'),
        fr: ('Bien chez soi', 'Amène un pion au centre'),
      ),
      Achievement.firstMatch: (
        pt: ('Até o fim', 'Termine uma partida'),
        en: ('To the End', 'Finish a game'),
        es: ('Hasta el final', 'Termina una partida'),
        fr: ('Jusqu’au bout', 'Termine une partie'),
      ),
      Achievement.firstCapture: (
        pt: ('Peguei você!', 'Capture uma peça'),
        en: ('Gotcha!', 'Capture a piece'),
        es: ('¡Te atrapé!', 'Captura una ficha'),
        fr: ('Je te tiens !', 'Capture un pion'),
      ),
      Achievement.firstWin: (
        pt: ('Primeira vitória', 'Vença uma partida'),
        en: ('First Win', 'Win a game'),
        es: ('Primera victoria', 'Gana una partida'),
        fr: ('Première victoire', 'Gagne une partie'),
      ),
      Achievement.firstOnline: (
        pt: ('Conectado', 'Termine uma partida online'),
        en: ('Connected', 'Finish an online game'),
        es: ('Conectado', 'Termina una partida en línea'),
        fr: ('Connecté', 'Termine une partie en ligne'),
      ),
      Achievement.fullTableWin: (
        pt: ('Mesa cheia', 'Vença uma partida contra 3 adversários'),
        en: ('Full Table', 'Win a game against 3 opponents'),
        es: ('Mesa llena', 'Gana una partida contra 3 rivales'),
        fr: ('Table pleine', 'Gagne une partie contre 3 adversaires'),
      ),
      Achievement.hunter: (
        pt: ('Caçador', 'Capture 4 peças em uma única partida'),
        en: ('Hunter', 'Capture 4 pieces in a single game'),
        es: ('Cazador', 'Captura 4 fichas en una sola partida'),
        fr: ('Chasseur', 'Capture 4 pions en une seule partie'),
      ),
      Achievement.peacefulWin: (
        pt: ('Paz e amor', 'Vença uma partida sem capturar ninguém'),
        en: ('Peace and Love', 'Win a game without capturing anyone'),
        es: ('Paz y amor', 'Gana una partida sin capturar a nadie'),
        fr: ('Paix et amour', 'Gagne une partie sans capturer personne'),
      ),
      Achievement.streak3: (
        pt: ('Embalado', 'Vença 3 partidas seguidas'),
        en: ('On a Roll', 'Win 3 games in a row'),
        es: ('En racha', 'Gana 3 partidas seguidas'),
        fr: ('Sur la lancée', 'Gagne 3 parties de suite'),
      ),
      Achievement.streak5: (
        pt: ('Imparável', 'Vença 5 partidas seguidas'),
        en: ('Unstoppable', 'Win 5 games in a row'),
        es: ('Imparable', 'Gana 5 partidas seguidas'),
        fr: ('Imbattable', 'Gagne 5 parties de suite'),
      ),
      Achievement.matches25: (
        pt: ('Da casa', 'Termine 25 partidas'),
        en: ('Regular', 'Finish 25 games'),
        es: ('De la casa', 'Termina 25 partidas'),
        fr: ('Habitué', 'Termine 25 parties'),
      ),
      Achievement.captures100: (
        pt: ('Terror do tabuleiro', 'Capture 100 peças'),
        en: ('Terror of the Board', 'Capture 100 pieces'),
        es: ('Terror del tablero', 'Captura 100 fichas'),
        fr: ('Terreur du plateau', 'Capture 100 pions'),
      ),
      Achievement.wins50: (
        pt: ('Colecionador de vitórias', 'Vença 50 partidas'),
        en: ('Win Collector', 'Win 50 games'),
        es: ('Coleccionista de victorias', 'Gana 50 partidas'),
        fr: ('Collectionneur de victoires', 'Gagne 50 parties'),
      ),
      Achievement.strategist: (
        pt: ('Estrategista', 'Chegue ao nível Estrategista'),
        en: ('Strategist', 'Reach the Strategist level'),
        es: ('Estratega', 'Alcanza el nivel Estratega'),
        fr: ('Stratège', 'Atteins le niveau Stratège'),
      ),
      Achievement.legend: (
        pt: ('Lenda', 'Chegue ao nível Lenda'),
        en: ('Legend', 'Reach the Legend level'),
        es: ('Leyenda', 'Alcanza el nivel Leyenda'),
        fr: ('Légende', 'Atteins le niveau Légende'),
      ),
    };
