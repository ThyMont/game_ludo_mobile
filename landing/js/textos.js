/* Textos da página. O português fica no index.html; aqui estão as traduções e
   o que o JavaScript cria. Os termos são os do app (lib/l10n). *Assim* fica em
   destaque. */
const TEXTOS = {
  pt: {
    fitas: [['Capturou!', 'Casa segura', 'Tirou 6, jogue de novo', 'Peça no centro'], ['Sua vez', 'Rolou o dado', 'De volta para a base', 'Quase no centro']],
    gratis: 'Grátis para sempre', especial: 'Especial, liberado no teste', altTema: 'Tabuleiro do tema {n}',
    t_classic: 'Clássico', t_classicP: 'O ludo de sempre, com relevo', t_wood: 'Madeira', t_woodP: 'Tabuleiro entalhado e pegadas pelo caminho',
    t_candy: 'Doce', t_candyP: 'Confeitos por onde a peça passa', t_neon: 'Neon', t_neonP: 'Luzes que deixam rastro no escuro',
    t_dogs: 'Cães', t_dogsP: 'Cada cor é um cachorro', t_elements: 'Elementos', t_elementsP: 'Fogo, terra, ar e água',
    rg1: 'Saia com 1 ou 6', rg1p: 'Cada jogador tem quatro peças. Elas só deixam a base com 1 ou 6, e o 6 ainda dá outra jogada.',
    rg2: 'Capture e jogue de novo', rg2p: 'Parou na casa do rival? A peça dele volta para a base e a vez continua sua.',
    rg3: 'Fique junto', rg3p: 'Duas peças da mesma cor na mesma casa ficam protegidas. As estrelas e as casas de saída também.',
    rg4: 'Chegue na conta certa', rg4p: 'Para entrar no centro é preciso tirar o número exato. Vence quem levar as quatro primeiro.',
    niveis: ['Iniciante', 'Aprendiz', 'Estrategista'],
    rolando: 'Rolando…', saiu: 'Saiu {n}!', saiu6: 'Saiu 6! Jogue de novo.', andou1: 'Saiu 1! O peão vermelho andou 1 casa.', andou: 'Saiu {n}! O peão vermelho andou {n} casas.',
  },
  en: {
    titulo: 'V-Ludo: free ludo for Android', descricao: 'Free ludo for Android: against the computer or online with friends.',
    pular: 'Skip the intro', testarCurto: 'Join the test', testar: 'Test the game', rolar: 'Roll the die', idioma: 'Language', som: 'Page sounds', partes: 'Page sections',
    navInicio: 'Start', navModos: 'Ways to play', navTemas: 'Themes', navRegras: 'Rules', navProgresso: 'Progress', navTeste: 'Test', navPerguntas: 'Questions',
    h1a: 'The ludo you know,', h1b: 'now with *everyone*', sub: 'Free for Android. Play against the computer or invite up to three friends to an online room.',
    legenda: 'You know this board.', final: 'The whole table fits *on your phone*',
    suaVez: 'Your turn', deNovo: 'Roll again', capturou: 'Captured!', g1: 'solo', g2: 'together', g3: 'now',
    m1: 'Against the computer', m1p: 'One to three opponents, whenever you like, no internet needed. Had to stop? Your game is saved.',
    m2: 'Room with friends', m2p: 'Create a room for 2, 3 or 4 and share the code. If someone drops, the computer plays for them until they return.',
    m3: 'Quick match', m3p: 'An online table of four in one tap, with nothing to arrange.',
    temas: 'Six boards, each with *its own world*', temasP: 'Pieces, background, music, sounds and the trail each piece leaves. The theme changes everything.',
    regras: 'Learn *as you go*', regrasP: 'Four rules to the center. The in-game tutorial teaches the rest.',
    conta: 'Every game *counts*', xp: 'Climb to Legend', xpP: 'Wins, captures and pieces home earn XP. There are five levels, from Beginner to Legend.',
    fala: 'Speaks four languages', falaP: 'Portuguese, English, Spanish and French. The game follows your phone’s language.',
    cor: 'Always your color', corP: 'Pick your favorite color. The board turns so your base sits right in front of you.',
    teste: 'You rolled a 6. Time to leave base.', testeP: 'V-Ludo is in closed testing on the Play Store. Join in two steps, with the Google account you use on your phone.',
    passo1: 'Join the testers’ group on Google.', passo2: 'Accept the invite and install from the Play Store.', grupo: 'Join the group', convite: 'Accept the invite',
    brinde: 'Testers keep the Neon, Dogs and Elements themes, even after launch.',
    perguntas: 'Frequently asked *questions*', q1: 'Is it free?', r1: 'Yes. The game is free, and the test version has no ads or purchases.',
    q2: 'Do I need an account to play?', r2: 'No. Choose a nickname and a color and you can play right away, online too. Pick a nickname that isn’t your real name.',
    q3: 'Does it work offline?', r3: 'Yes, against the computer. You only need internet to play with other people.', q4: 'Is there an iPhone version?', r4: 'Yes, in your browser: open vludo.com.br/play in Safari. The app is coming to Android first.',
    chama: 'The board, in your pocket.', privacidade: 'Privacy policy', feito: 'Developed by Thyago Monteiro, 2026',
    vermelho: 'Red', verde: 'Green', amarelo: 'Yellow', azul: 'Blue',
    altDeitada: 'V-Ludo game on a phone held sideways, Classic theme', altLocal: 'Game against three computer opponents', altOnline: 'Online screen, with Quick match and Room with friends', altNeon: 'Game in the Neon theme', altMascote: 'V-Ludo mascot, a red pawn winking with a die in its hand',
    fitas: [['Captured!', 'Safe square', 'You rolled a 6, go again', 'Piece home'], ['Your turn', 'The die is rolling', 'Back to base', 'Almost home']],
    gratis: 'Free forever', especial: 'Special, unlocked in the test', altTema: 'Board in the {n} theme',
    t_classic: 'Classic', t_classicP: 'The ludo you know, with depth', t_wood: 'Wood', t_woodP: 'A carved board and footprints along the way',
    t_candy: 'Candy', t_candyP: 'Sprinkles wherever the piece goes', t_neon: 'Neon', t_neonP: 'Lights that leave a trail in the dark',
    t_dogs: 'Dogs', t_dogsP: 'Every color is a dog', t_elements: 'Elements', t_elementsP: 'Fire, earth, air and water',
    rg1: 'Leave with a 1 or a 6', rg1p: 'Each player has four pieces. They only leave the base with a 1 or a 6, and a 6 also gives you another turn.',
    rg2: 'Capture and go again', rg2p: 'Landed on an opponent? That piece goes back to its base and you get another turn.',
    rg3: 'Stick together', rg3p: 'Two pieces of the same color on one square are protected. So are the stars and the starting squares.',
    rg4: 'Roll the exact number', rg4p: 'You need the exact number to enter the center. The first to bring all four home wins.',
    niveis: ['Beginner', 'Apprentice', 'Strategist'],
    rolando: 'Rolling…', saiu: 'You rolled a {n}!', saiu6: 'You rolled a 6! Go again.', andou1: 'You rolled a 1! The red pawn moved 1 square.', andou: 'You rolled a {n}! The red pawn moved {n} squares.',
  },
  es: {
    titulo: 'V-Ludo: ludo gratis para Android', descricao: 'Ludo gratis para Android: contra la máquina o en línea con amigos.',
    pular: 'Saltar la introducción', testarCurto: 'Quiero probar', testar: 'Quiero probar el juego', rolar: 'Tirar el dado', idioma: 'Idioma', som: 'Sonidos de la página', partes: 'Partes de la página',
    navInicio: 'Inicio', navModos: 'Formas de jugar', navTemas: 'Temas', navRegras: 'Reglas', navProgresso: 'Progreso', navTeste: 'Prueba', navPerguntas: 'Preguntas',
    h1a: 'El ludo de siempre,', h1b: 'ahora con *todo el mundo*', sub: 'Gratis para Android. Juega contra la máquina o invita hasta a tres amigos a una sala en línea.',
    legenda: 'Ya conoces este tablero.', final: 'Toda la mesa cabe *en el móvil*',
    suaVez: 'Tu turno', deNovo: 'Tira otra vez', capturou: '¡Capturada!', g1: 'a solas', g2: 'juntos', g3: 'ahora',
    m1: 'Contra la máquina', m1p: 'De una a tres rivales, cuando quieras y sin internet. ¿Lo dejaste a medias? La partida queda guardada.',
    m2: 'Sala con amigos', m2p: 'Crea una sala para 2, 3 o 4 y comparte el código. Si alguien se desconecta, la máquina juega en su lugar hasta que vuelva.',
    m3: 'Partida rápida', m3p: 'Una mesa en línea de cuatro con un toque, sin quedar con nadie.',
    temas: 'Seis tableros, cada uno con *su mundo*', temasP: 'Fichas, fondo, música, sonidos y el rastro que deja cada ficha. Todo cambia con el tema.',
    regras: 'Aprende *andando*', regrasP: 'Cuatro reglas hasta el centro. El tutorial del juego enseña el resto.',
    conta: 'Cada partida *cuenta*', xp: 'Sube hasta Leyenda', xpP: 'Las victorias, las capturas y las fichas en el centro dan XP. Son cinco niveles, de Principiante a Leyenda.',
    fala: 'Habla cuatro idiomas', falaP: 'Portugués, inglés, español y francés. El juego sigue el idioma del móvil.',
    cor: 'Siempre con tu color', corP: 'Elige tu color preferido. El tablero gira para que tu casa quede frente a ti.',
    teste: 'Sacaste un 6. Ya puedes salir de casa.', testeP: 'V-Ludo está en prueba cerrada en Play Store. Entra en dos pasos, con la cuenta de Google que usas en el móvil.',
    passo1: 'Únete al grupo de probadores en Google.', passo2: 'Acepta la invitación e instala desde Play Store.', grupo: 'Unirme al grupo', convite: 'Aceptar',
    brinde: 'Quien prueba el juego conserva los temas Neón, Perros y Elementos, incluso después del lanzamiento.',
    perguntas: 'Preguntas *frecuentes*', q1: '¿Es gratis?', r1: 'Sí. El juego es gratuito y la versión de prueba no tiene anuncios ni compras.',
    q2: '¿Necesito una cuenta para jugar?', r2: 'No. Eliges un apodo y un color y ya puedes jugar, también en línea. Mejor un apodo que no sea tu nombre real.',
    q3: '¿Funciona sin internet?', r3: 'Sí, contra la máquina. Solo hace falta internet para jugar con otras personas.', q4: '¿Hay versión para iPhone?', r4: 'Sí, en el navegador: abre vludo.com.br/play en Safari. La app llega primero a Android.',
    chama: 'Lleva el tablero en el bolsillo.', privacidade: 'Política de privacidad', feito: 'Desarrollado por Thyago Monteiro, 2026',
    vermelho: 'Rojo', verde: 'Verde', amarelo: 'Amarillo', azul: 'Azul',
    altDeitada: 'Partida de V-Ludo con el móvil en horizontal, tema Clásico', altLocal: 'Partida contra tres rivales de la máquina', altOnline: 'Pantalla En línea, con Partida rápida y Sala con amigos', altNeon: 'Partida en el tema Neón', altMascote: 'Mascota de V-Ludo, un peón rojo que guiña un ojo con un dado en la mano',
    fitas: [['¡Capturada!', 'Casilla segura', 'Sacaste 6, tira otra vez', 'Ficha en el centro'], ['Tu turno', 'El dado está rodando', 'De vuelta a casa', 'Casi en el centro']],
    gratis: 'Gratis para siempre', especial: 'Especial, incluido en la prueba', altTema: 'Tablero del tema {n}',
    t_classic: 'Clásico', t_classicP: 'El ludo de siempre, con relieve', t_wood: 'Madera', t_woodP: 'Tablero tallado y huellas en el camino',
    t_candy: 'Dulce', t_candyP: 'Confites por donde pasa la ficha', t_neon: 'Neón', t_neonP: 'Luces que dejan rastro en la oscuridad',
    t_dogs: 'Perros', t_dogsP: 'Cada color es un perro', t_elements: 'Elementos', t_elementsP: 'Fuego, tierra, aire y agua',
    rg1: 'Sal con un 1 o un 6', rg1p: 'Cada jugador tiene cuatro fichas. Solo salen de casa con un 1 o un 6, y el 6 además da otra tirada.',
    rg2: 'Captura y tira otra vez', rg2p: '¿Caíste en la casilla de un rival? Su ficha vuelve a casa y tú tiras otra vez.',
    rg3: 'Mejor juntas', rg3p: 'Dos fichas del mismo color en la misma casilla quedan protegidas. Las estrellas y las casillas de salida también son seguras.',
    rg4: 'Saca el número exacto', rg4p: 'Para entrar al centro hay que sacar el número exacto. Gana quien lleve las cuatro primero.',
    niveis: ['Principiante', 'Aprendiz', 'Estratega'],
    rolando: 'Rodando…', saiu: '¡Salió un {n}!', saiu6: '¡Salió un 6! Tira otra vez.', andou1: '¡Salió un 1! El peón rojo avanzó 1 casilla.', andou: '¡Salió un {n}! El peón rojo avanzó {n} casillas.',
  },
  fr: {
    titulo: 'V-Ludo : ludo gratuit pour Android', descricao: 'Ludo gratuit pour Android : contre l’ordinateur ou en ligne entre amis.',
    pular: 'Passer l’introduction', testarCurto: 'Tester le jeu', testar: 'Je veux tester le jeu', rolar: 'Lancer le dé', idioma: 'Langue', som: 'Sons de la page', partes: 'Parties de la page',
    navInicio: 'Accueil', navModos: 'Façons de jouer', navTemas: 'Thèmes', navRegras: 'Règles', navProgresso: 'Progression', navTeste: 'Test', navPerguntas: 'Questions',
    h1a: 'Le ludo de toujours,', h1b: 'maintenant avec *tous*', sub: 'Gratuit pour Android. Jouez contre l’ordinateur ou invitez jusqu’à trois amis dans une salle en ligne.',
    legenda: 'Vous connaissez ce plateau.', final: 'Tout tient *dans le téléphone*',
    suaVez: 'À vous', deNovo: 'Rejouez', capturou: 'Capturé !', g1: 'en solo', g2: 'ensemble', g3: 'maintenant',
    m1: 'Contre l’ordinateur', m1p: 'D’un à trois adversaires, quand vous voulez et sans internet. Une pause ? La partie est sauvegardée.',
    m2: 'Salle entre amis', m2p: 'Créez une salle pour 2, 3 ou 4 et partagez le code. Si quelqu’un se déconnecte, la machine joue pour lui jusqu’à son retour.',
    m3: 'Partie rapide', m3p: 'Une table de quatre en ligne, en une touche et sans rien organiser.',
    temas: 'Six plateaux, chacun avec *son univers*', temasP: 'Pions, fond, musique, sons et traînée laissée par chaque pion. Tout change avec le thème.',
    regras: 'Apprenez *en avançant*', regrasP: 'Quatre règles jusqu’au centre. Le tutoriel du jeu enseigne le reste.',
    conta: 'Chaque partie *compte*', xp: 'Montez jusqu’à Légende', xpP: 'Victoires, captures et pions au centre donnent de l’XP. Il y a cinq niveaux, de Débutant à Légende.',
    fala: 'Parle quatre langues', falaP: 'Portugais, anglais, espagnol et français. Le jeu suit la langue du téléphone.',
    cor: 'Toujours votre couleur', corP: 'Choisissez votre couleur préférée. Le plateau tourne pour placer votre base devant vous.',
    teste: 'Vous avez fait 6. Sortez de la base.', testeP: 'V-Ludo est en test fermé sur le Play Store. Rejoignez-le en deux étapes, avec le compte Google de votre téléphone.',
    passo1: 'Rejoignez le groupe de testeurs sur Google.', passo2: 'Acceptez l’invitation et installez depuis le Play Store.', grupo: 'Rejoindre', convite: 'Accepter',
    brinde: 'Les testeurs gardent les thèmes Néon, Chiens et Éléments, même après le lancement.',
    perguntas: 'Questions *fréquentes*', q1: 'C’est gratuit ?', r1: 'Oui. Le jeu est gratuit, et la version de test n’a ni publicité ni achats.',
    q2: 'Faut-il un compte pour jouer ?', r2: 'Non. Choisissez un pseudo et une couleur et vous pouvez jouer, même en ligne. Évitez d’utiliser votre vrai nom comme pseudo.',
    q3: 'Ça marche sans internet ?', r3: 'Oui, contre l’ordinateur. Internet n’est nécessaire que pour jouer avec d’autres personnes.', q4: 'Existe-t-il sur iPhone ?', r4: 'Oui, dans le navigateur : ouvrez vludo.com.br/play dans Safari. L’application arrive d’abord sur Android.',
    chama: 'Le plateau dans votre poche.', privacidade: 'Politique de confidentialité', feito: 'Développé par Thyago Monteiro, 2026',
    vermelho: 'Rouge', verde: 'Vert', amarelo: 'Jaune', azul: 'Bleu',
    altDeitada: 'Partie de V-Ludo sur un téléphone à l’horizontale, thème Classique', altLocal: 'Partie contre trois adversaires de l’ordinateur', altOnline: 'Écran En ligne, avec Partie rapide et Salle entre amis', altNeon: 'Partie dans le thème Néon', altMascote: 'Mascotte de V-Ludo, un pion rouge qui fait un clin d’œil avec un dé dans la main',
    fitas: [['Capturé !', 'Case sûre', 'Un 6, rejouez', 'Pion au centre'], ['À vous', 'Le dé roule', 'Retour à la base', 'Presque au centre']],
    gratis: 'Gratuit pour toujours', especial: 'Spécial, inclus dans le test', altTema: 'Plateau du thème {n}',
    t_classic: 'Classique', t_classicP: 'Le ludo de toujours, en relief', t_wood: 'Bois', t_woodP: 'Plateau sculpté et empreintes en chemin',
    t_candy: 'Bonbon', t_candyP: 'Des bonbons au passage du pion', t_neon: 'Néon', t_neonP: 'Des lumières qui laissent une traînée',
    t_dogs: 'Chiens', t_dogsP: 'Chaque couleur est un chien', t_elements: 'Éléments', t_elementsP: 'Feu, terre, air et eau',
    rg1: 'Sortez avec un 1 ou un 6', rg1p: 'Chaque joueur a quatre pions. Ils ne sortent de la base qu’avec un 1 ou un 6, et le 6 permet aussi de rejouer.',
    rg2: 'Capturez et rejouez', rg2p: 'Vous tombez sur un adversaire ? Son pion retourne à sa base et vous rejouez.',
    rg3: 'Restez groupés', rg3p: 'Deux pions de la même couleur sur une case sont protégés. Les étoiles et les cases de départ aussi sont sûres.',
    rg4: 'Faites le nombre exact', rg4p: 'Il faut le nombre exact pour entrer au centre. Le premier à y amener ses quatre pions gagne.',
    niveis: ['Débutant', 'Apprenti', 'Stratège'],
    rolando: 'Le dé roule…', saiu: 'Vous avez fait {n} !', saiu6: 'Vous avez fait 6 ! Rejouez.', andou1: 'Vous avez fait 1 ! Le pion rouge avance d’une case.', andou: 'Vous avez fait {n} ! Le pion rouge avance de {n} cases.',
  },
};
/* Rótulos em português que não aparecem como texto no index.html. */
Object.assign(TEXTOS.pt, { titulo: document.title, descricao: document.querySelector('meta[name=description]').content, idioma: 'Idioma' });
for (const el of document.querySelectorAll('[data-t]')) TEXTOS.pt[el.dataset.t] ??= el.innerHTML.replace(/<\/?em>/g, '*');
for (const el of document.querySelectorAll('[data-alt]')) TEXTOS.pt[el.dataset.alt] ??= el.alt;
for (const el of document.querySelectorAll('[data-aria]')) TEXTOS.pt[el.dataset.aria] ??= el.getAttribute('aria-label');

let idioma = window.IDIOMA;
const T = (chave, n) => { const t = TEXTOS[idioma][chave]; return n === undefined ? t : t.replaceAll('{n}', n); };
const arquivoTela = (nome) => `img/${nome}${idioma === 'pt' ? '' : `-${idioma}`}.webp`;

/* Escreve os textos do idioma atual em tudo o que tem data-t dentro de `raiz`. */
function traduzir(raiz = document) {
  for (const el of raiz.querySelectorAll('[data-t]')) {
    // Em francês, o sinal não pode cair sozinho na linha de baixo.
    el.replaceChildren(...T(el.dataset.t).replace(/ ([?!:;])/g, '\u00a0$1').split('*').map((parte, i) => {
      if (i % 2 === 0) return document.createTextNode(parte);
      const em = document.createElement('em'); em.textContent = parte; return em;
    }));
  }
  for (const el of raiz.querySelectorAll('[data-alt]')) el.alt = el.dataset.tema ? T('altTema', T(el.dataset.tema)) : T(el.dataset.alt);
  for (const el of raiz.querySelectorAll('[data-aria]')) el.setAttribute('aria-label', T(el.dataset.aria));
  for (const el of raiz.querySelectorAll('[data-tela]')) { const src = arquivoTela(el.dataset.tela); if (el.getAttribute('src') !== src) el.src = src; }
  document.documentElement.lang = idioma === 'pt' ? 'pt-BR' : idioma;
  document.title = T('titulo');
  document.querySelector('meta[name=description]').content = T('descricao');
  document.querySelector('h1').setAttribute('aria-label', `${T('h1a')} ${T('h1b').replaceAll('*', '')}`);
}
traduzir();
document.documentElement.classList.remove('traduzindo');
