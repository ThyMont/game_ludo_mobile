// Convite para o app, no navegador do Android, e início do jogo.
// No iPhone e no iPad, que não têm o app, ensina a salvar o jogo na tela de
// início, pelos cartões do jogo.
//
// Até o lançamento (sem VLUDO_STORE_URL no servidor) chama para o teste
// fechado; depois, para a loja. A tela aparece ao abrir o link, até a pessoa
// escolher o navegador; os cartões da tela inicial e do fim da partida são do
// jogo (lib/app_invite), que pergunta aqui se deve mostrá-los.
(function () {
  var GRUPO = 'https://groups.google.com/g/testadores-v-ludo';
  var TESTE = 'https://play.google.com/apps/testing/com.thymont.ludo';

  var TEXTOS = {
    pt: {
      teste: 'Teste o app antes de todos', premio: 'Quem testa fica com estes temas, mesmo depois do lançamento:',
      temas: ['Neon', 'Cães', 'Elementos'], passo1: 'Entre no grupo de testadores', entrar: 'Entrar',
      passo2: 'Aceite o convite e instale pela Play Store', instalar: 'Instalar',
      dica: 'Use a mesma conta Google do celular. Se o passo 2 não abrir, espere alguns minutos.',
      loja: 'O ludo que você conhece, agora com todo mundo', motivos: ['Jogue até sem internet', 'Convite de amigo abre direto na sala', 'O celular vibra nas jogadas'],
      baixar: 'Baixar o app grátis', navegador: 'Jogar no navegador', voltar: 'Voltar ao jogo', tenho: 'Já tenho o app',
      falhou: 'Não deu para abrir o app. Instale ou atualize e tente de novo.',
    },
    en: {
      teste: 'Try the app before everyone else', premio: 'Testers keep these themes, even after launch:',
      temas: ['Neon', 'Dogs', 'Elements'], passo1: 'Join the testers’ group', entrar: 'Join',
      passo2: 'Accept the invite and install from the Play Store', instalar: 'Install',
      dica: 'Use the same Google account as on your phone. If step 2 doesn’t open, wait a few minutes.',
      loja: 'The ludo you know, now with everyone', motivos: ['Play even offline', 'Friends’ invites open right in the room', 'Your phone vibrates as you play'],
      baixar: 'Get the free app', navegador: 'Play in the browser', voltar: 'Back to the game', tenho: 'I have the app',
      falhou: 'The app couldn’t be opened. Install or update it and try again.',
    },
    es: {
      teste: 'Prueba la app antes que nadie', premio: 'Quien la prueba conserva estos temas, incluso después del lanzamiento:',
      temas: ['Neón', 'Perros', 'Elementos'], passo1: 'Únete al grupo de probadores', entrar: 'Unirme',
      passo2: 'Acepta la invitación e instala desde Play Store', instalar: 'Instalar',
      dica: 'Usa la misma cuenta de Google del móvil. Si el paso 2 no se abre, espera unos minutos.',
      loja: 'El ludo que conoces, ahora con todos', motivos: ['Juega incluso sin internet', 'Las invitaciones abren directo en la sala', 'El móvil vibra en las jugadas'],
      baixar: 'Descargar gratis', navegador: 'Jugar en el navegador', voltar: 'Volver al juego', tenho: 'Ya tengo la app',
      falhou: 'No se pudo abrir la app. Instálala o actualízala e inténtalo de nuevo.',
    },
    fr: {
      teste: 'Testez l’appli avant tout le monde', premio: 'Les testeurs gardent ces thèmes, même après le lancement :',
      temas: ['Néon', 'Chiens', 'Éléments'], passo1: 'Rejoignez le groupe de testeurs', entrar: 'Rejoindre',
      passo2: 'Acceptez l’invitation et installez depuis le Play Store', instalar: 'Installer',
      dica: 'Utilisez le même compte Google que sur le téléphone. Si l’étape 2 ne s’ouvre pas, patientez quelques minutes.',
      loja: 'Le ludo que vous connaissez, avec tout le monde', motivos: ['Jouez même sans internet', 'Les invitations ouvrent directement la salle', 'Le téléphone vibre pendant la partie'],
      baixar: 'Installer l’appli', navegador: 'Jouer dans le navigateur', voltar: 'Retour au jeu', tenho: 'J’ai déjà l’appli',
      falhou: 'Impossible d’ouvrir l’appli. Installez-la ou mettez-la à jour, puis réessayez.',
    },
  };

  // iPhone e iPad: como deixar o jogo na tela de início.
  var INICIO = {
    pt: {
      titulo: 'Jogue direto da tela de início',
      porque: 'Abre em tela cheia, sem procurar o link.',
      p1: 'Toque em Compartilhar',
      d1: 'Não achou? Toque antes em •••',
      p2: 'Escolha “Adicionar à Tela de Início”',
      d2: 'Role a lista se for preciso',
      p3: 'Toque em “Adicionar”',
      d3: 'Depois, jogue sempre pelo ícone',
      fora: 'Abra no Safari para salvar o jogo',
      foraPorque: 'O navegador de dentro de outro app não consegue criar o ícone.',
      f1: 'Toque em ••• no alto da tela',
      f2: 'Escolha abrir no navegador',
      copiar: 'Copiar o link',
      copiado: 'Copiado!',
      foraDica: 'Ou copie o link e cole no Safari.',
    },
    en: {
      titulo: 'Play right from your Home Screen',
      porque: 'It opens full screen, no need to find the link.',
      p1: 'Tap Share',
      d1: 'Can’t find it? Tap ••• first',
      p2: 'Choose “Add to Home Screen”',
      d2: 'Scroll the list if needed',
      p3: 'Tap “Add”',
      d3: 'From then on, always play from the icon',
      fora: 'Open in Safari to save the game',
      foraPorque: 'The browser inside another app can’t create the icon.',
      f1: 'Tap ••• at the top of the screen',
      f2: 'Choose to open in your browser',
      copiar: 'Copy the link',
      copiado: 'Copied!',
      foraDica: 'Or copy the link and paste it in Safari.',
    },
    es: {
      titulo: 'Juega desde la pantalla de inicio',
      porque: 'Se abre a pantalla completa, sin buscar el enlace.',
      p1: 'Toca Compartir',
      d1: '¿No lo ves? Toca antes •••',
      p2: 'Elige “Agregar a Inicio” o “Añadir a pantalla de inicio”',
      d2: 'Desplaza la lista si hace falta',
      p3: 'Toca “Agregar” o “Añadir”',
      d3: 'Después, juega siempre desde el icono',
      fora: 'Ábrelo en Safari para guardar el juego',
      foraPorque: 'El navegador de dentro de otra app no puede crear el icono.',
      f1: 'Toca ••• en la parte superior',
      f2: 'Elige abrir en el navegador',
      copiar: 'Copiar el enlace',
      copiado: '¡Copiado!',
      foraDica: 'O copia el enlace y pégalo en Safari.',
    },
    fr: {
      titulo: 'Jouez depuis l’écran d’accueil',
      porque: 'Le jeu s’ouvre en plein écran, sans chercher le lien.',
      p1: 'Touchez Partager',
      d1: 'Introuvable ? Touchez d’abord •••',
      p2: 'Choisissez « Sur l’écran d’accueil »',
      d2: 'Faites défiler la liste si besoin',
      p3: 'Touchez « Ajouter »',
      d3: 'Ensuite, jouez toujours depuis l’icône',
      fora: 'Ouvrez dans Safari pour garder le jeu',
      foraPorque: 'Le navigateur intégré à une autre appli ne peut pas créer l’icône.',
      f1: 'Touchez ••• en haut de l’écran',
      f2: 'Choisissez d’ouvrir dans le navigateur',
      copiar: 'Copier le lien',
      copiado: 'Copié !',
      foraDica: 'Ou copiez le lien et collez-le dans Safari.',
    },
  };

  var ICONES = [
    '<path d="M3 3l18 18M5 12.5a10 10 0 014-2.3M19 12.5a10 10 0 00-3-2M8.5 16a5 5 0 017 0M12 20h0M2 8.8a15 15 0 014-2.5M22 8.8A15 15 0 0011 5"/>',
    '<path d="M10 14a4 4 0 006 0l3-3a4 4 0 00-6-6l-1 1M14 10a4 4 0 00-6 0l-3 3a4 4 0 006 6l1-1"/>',
    '<rect x="8" y="4" width="8" height="16" rx="2"/><path d="M4 9v6M20 9v6"/>',
  ];

  var dados = document.querySelector('meta[name="vludo-app"]');
  var loja = dados ? dados.dataset.loja : '';
  // O que já foi visto ou recusado vale só para este tipo: quem dispensou o
  // teste ainda vê, uma vez, o convite da loja.
  var tipo = loja ? 'loja' : 'teste';
  var android = /android/i.test(navigator.userAgent);
  // O iPad se apresenta como Mac, mas tem tela de toque.
  var ios = /iphone|ipad|ipod/i.test(navigator.userAgent) ||
    (/macintosh/i.test(navigator.userAgent) && navigator.maxTouchPoints > 1);
  // Com mouse: um notebook com tela de toque também conta.
  var computador = !android && !ios && matchMedia('(any-pointer: fine)').matches;
  // O navegador de dentro de outro app não salva na tela de início.
  var dentroDeApp = ios && (!/safari\//i.test(navigator.userAgent) ||
    /FBAN|FBAV|Instagram|WhatsApp|Line\/|GSA\//i.test(navigator.userAgent));
  var icone = navigator.standalone === true ||
    matchMedia('(display-mode: standalone)').matches;
  var busca = new URLSearchParams(location.search);
  var semApp = busca.get('app') === 'nao';

  function ler(chave) {
    try { return localStorage.getItem('vludo.convite.' + chave); } catch (e) { return null; }
  }
  function guardar(chave, valor) {
    try { localStorage.setItem('vludo.convite.' + chave, valor); } catch (e) {}
  }

  function textos() {
    var idiomas = [];
    try { idiomas.push(JSON.parse(localStorage.getItem('flutter.ludo.language'))); } catch (e) {}
    idiomas = idiomas.concat(navigator.languages || [navigator.language]);
    for (var i = 0; i < idiomas.length; i++) {
      var id = String(idiomas[i]).slice(0, 2).toLowerCase();
      if (idiomas[i] !== 'system' && TEXTOS[id]) return [id, TEXTOS[id]];
    }
    return ['en', TEXTOS.en];
  }

  // Abre [html] por cima de tudo. O único <button> sem classe fecha.
  function abrir(idioma, classe, html, aoFechar) {
    // O jogo põe o seu viewport quando começa; antes dele, falta um.
    var medida = null;
    if (!document.querySelector('meta[name="viewport"]')) {
      medida = document.createElement('meta');
      medida.name = 'viewport';
      medida.content = 'width=device-width, initial-scale=1';
      document.head.appendChild(medida);
    }
    var estilo = document.createElement('link');
    estilo.rel = 'stylesheet';
    estilo.href = 'convite/convite.css';
    document.head.appendChild(estilo);

    var tela = document.createElement('div');
    tela.id = 'convite';
    tela.className = classe;
    tela.lang = idioma;
    tela.setAttribute('role', 'dialog');
    tela.setAttribute('aria-modal', 'true');
    tela.setAttribute('aria-labelledby', 'convite-titulo');
    tela.innerHTML = html;
    tela.querySelector('button:not([class])').addEventListener('click', function () {
      tela.remove();
      estilo.remove();
      if (medida) medida.remove();
      aoFechar();
    });
    // Só aparece com o visual pronto.
    function por() { if (!tela.isConnected) document.body.appendChild(tela); }
    estilo.onload = por;
    estilo.onerror = por;
    return tela;
  }

  function mostrar(aoFechar, rotuloFechar) {
    var par = textos(), t = par[1];
    var fotos = ['neon', 'caes', 'elementos'];
    var marca = '<img class="mascote" src="convite/mascote.webp" alt=""><img class="nome" src="convite/nome.webp" alt="V-Ludo"><h1 id="convite-titulo">' + t[tipo] + '</h1>';
    var topo = tipo === 'loja' ? marca : marca +
      '<p class="premio">' + t.premio + '</p><div class="temas">' +
      fotos.map(function (f, i) { return '<div><img src="convite/' + f + '.webp" alt="">' + t.temas[i] + '</div>'; }).join('') + '</div>';
    var acoes = tipo === 'loja' ?
      '<ul>' + t.motivos.map(function (m, i) { return '<li><svg width="26" height="26" viewBox="0 0 24 24" aria-hidden="true">' + ICONES[i] + '</svg>' + m + '</li>'; }).join('') + '</ul>' +
      '<a class="baixar" target="_blank" rel="noopener"><svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true"><path d="M12 4v11M7 11l5 5 5-5M5 20h14"/></svg>' + t.baixar + '</a>' :
      '<div class="passo"><b>1</b><span>' + t.passo1 + '</span><a target="_blank" rel="noopener" href="' + GRUPO + '">' + t.entrar + '</a></div>' +
      '<div class="passo"><b>2</b><span>' + t.passo2 + '</span><a target="_blank" rel="noopener" href="' + TESTE + '">' + t.instalar + '</a></div>' +
      '<p class="dica">' + t.dica + '</p>';
    acoes += (semApp ? '<p class="dica" role="status">' + t.falhou + '</p>' : '') +
      '<div class="outras"><button type="button">' + rotuloFechar(t) + '</button>' +
      (semApp ? '' : '<a class="tenho">' + t.tenho + '</a>') + '</div>';
    var tela = abrir(par[0], tipo, '<div class="meio"><div class="topo">' + topo + '</div><div class="acoes">' + acoes + '</div></div>', aoFechar);

    var passos = tela.querySelectorAll('.passo');
    function marcarPasso() {
      var atual = ler('passo') === '2' ? 1 : 0;
      passos.forEach(function (p, i) { p.classList.toggle('agora', i === atual); });
    }
    if (passos.length) {
      marcarPasso();
      passos[0].querySelector('a').addEventListener('click', function () {
        guardar('passo', '2');
        marcarPasso();
      });
      passos[1].querySelector('a').addEventListener('click', function () { guardar('cartao', tipo); });
    } else {
      var baixar = tela.querySelector('.baixar');
      baixar.href = loja;
      baixar.addEventListener('click', function () { guardar('cartao', tipo); });
    }
    var tenho = tela.querySelector('.tenho');
    if (tenho) {
      tenho.href = 'intent://' + location.host + '/play#Intent;scheme=https;package=' + dados.dataset.pacote +
        ';S.browser_fallback_url=' + encodeURIComponent(location.origin + '/play/?app=nao') + ';end';
    }
  }

  // Os passos para salvar na tela de início do iPhone ou do iPad.
  function mostrarInicio() {
    var par = textos(), i = INICIO[par[0]];
    function passo(n, texto, dica, desenho) {
      return '<div class="passo"><b>' + n + '</b><span>' + texto + (dica ? '<small>' + dica + '</small>' : '') + '</span>' +
        (desenho ? '<i><svg width="26" height="26" viewBox="0 0 24 24" aria-hidden="true">' + desenho + '</svg></i>' : '') + '</div>';
    }
    function tela(topo, acoes, aoFechar) {
      return abrir(par[0], 'inicio', '<div class="meio"><div class="topo">' + topo + '</div><div class="acoes">' + acoes +
        '<div class="outras"><button type="button">' + par[1].voltar + '</button></div></div></div>', aoFechar);
    }
    if (dentroDeApp) {
      var fora = tela(
        '<img class="mascote" src="convite/mascote.webp" alt=""><img class="nome" src="convite/nome.webp" alt="V-Ludo"><h1 id="convite-titulo">' + i.fora + '</h1><p class="premio">' + i.foraPorque + '</p>',
        passo(1, i.f1) + passo(2, i.f2) + '<button type="button" class="baixar">' + i.copiar + '</button><p class="dica">' + i.foraDica + '</p>',
        function () {});
      fora.querySelector('.baixar').addEventListener('click', function (e) {
        copiar(new URL('.', document.baseURI).href, function () { e.target.textContent = i.copiado; });
      });
      return;
    }
    guardar('cartao', 'inicio');
    var voltar = window.vludoIcone ? window.vludoIcone.preparar() : function () {};
    tela(
      '<div class="icone"><img src="icons/Icon-192.png" alt="">V-Ludo</div><h1 id="convite-titulo">' + i.titulo + '</h1><p class="premio">' + i.porque + '</p>',
      passo(1, i.p1, i.d1, '<path d="M12 15V3M8 6.5L12 3l4 3.5M8 10H6v11h12V10h-2"/>') +
      passo(2, i.p2, i.d2, '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M12 8.5v7M8.5 12h7"/>') +
      passo(3, i.p3, i.d3),
      voltar);
  }

  function copiar(texto, pronto) {
    function antigo() {
      var campo = document.createElement('textarea');
      campo.value = texto;
      campo.readOnly = true;
      campo.style.cssText = 'position:fixed;top:0;opacity:0';
      document.body.appendChild(campo);
      campo.select();
      campo.setSelectionRange(0, texto.length);
      try { if (document.execCommand('copy')) pronto(); } catch (e) {}
      campo.remove();
    }
    if (navigator.clipboard) navigator.clipboard.writeText(texto).then(pronto, antigo);
    else antigo();
  }

  function iniciar() {
    var jogo = document.createElement('script');
    jogo.src = 'flutter_bootstrap.js';
    document.body.appendChild(jogo);
  }

  window.vludoConvite = {
    // O convite do fim da partida: '', 'teste', 'loja' ou 'inicio'.
    cartao: function () {
      if (ios) return !icone && ler('cartao') !== 'inicio' ? 'inicio' : '';
      return dados && android && ler('cartao') !== tipo ? tipo : '';
    },
    // O da tela inicial. Fica até ser dispensado, para quem só olhou os passos.
    cartaoInicial: function () {
      var qual = ios ? (icone ? '' : 'inicio') : window.vludoConvite.cartao();
      return ler('inicial') !== qual ? qual : '';
    },
    // O botão do cabeçalho, no computador: não dá para dispensar.
    cabecalho: function () { return dados && computador ? tipo : ''; },
    aceitar: function () {
      if (ios) {
        if (!document.getElementById('convite')) mostrarInicio();
      } else if (tipo === 'loja') {
        guardar('cartao', tipo);
        window.open(loja, '_blank', 'noopener');
      } else if (!document.getElementById('convite')) {
        mostrar(function () {}, function (t) { return t.voltar; });
      }
    },
    recusar: function () {
      guardar('cartao', ios ? 'inicio' : tipo);
      guardar('inicial', ios ? 'inicio' : tipo);
    },
    recusarInicial: function () { guardar('inicial', ios ? 'inicio' : tipo); },
  };

  // Quem chega por convite de sala, ou já escolheu o navegador, vai direto;
  // quem leu o QR code do computador (?convite) sempre vê o convite.
  var direto = busca.has('sala') || busca.has('navegador') ||
    icone ||
    (ler('tela') === tipo && !semApp && !busca.has('convite'));
  if (!dados || !android || direto) {
    iniciar();
    return;
  }
  // Adianta o download do jogo enquanto a pessoa escolhe.
  var adiantar = document.createElement('link');
  adiantar.rel = 'prefetch';
  adiantar.href = 'main.dart.js';
  document.head.appendChild(adiantar);
  mostrar(function () {
    guardar('tela', tipo);
    iniciar();
  }, function (t) { return t.navegador; });
})();
