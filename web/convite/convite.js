// Convite para o app, no navegador do Android, e início do jogo.
//
// Até o lançamento (sem VLUDO_STORE_URL no servidor) chama para o teste
// fechado; depois, para a loja. A tela aparece ao abrir o link, até a pessoa
// escolher o navegador; o cartão do fim da partida é do jogo
// (lib/app_invite), que pergunta aqui se deve mostrá-lo.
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

  function mostrar(aoFechar, rotuloFechar) {
    var par = textos(), t = par[1];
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
    tela.className = tipo;
    tela.lang = par[0];
    tela.setAttribute('role', 'dialog');
    tela.setAttribute('aria-modal', 'true');
    tela.setAttribute('aria-labelledby', 'convite-titulo');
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
    tela.innerHTML = '<div class="meio"><div class="topo">' + topo + '</div><div class="acoes">' + acoes + '</div></div>';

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
    tela.querySelector('button').addEventListener('click', function () {
      tela.remove();
      estilo.remove();
      if (medida) medida.remove();
      aoFechar();
    });
    // Só aparece com o visual pronto.
    function por() { if (!tela.isConnected) document.body.appendChild(tela); }
    estilo.onload = por;
    estilo.onerror = por;
  }

  function iniciar() {
    var jogo = document.createElement('script');
    jogo.src = 'flutter_bootstrap.js';
    document.body.appendChild(jogo);
  }

  window.vludoConvite = {
    // O convite do fim da partida: '', 'teste' ou 'loja'.
    cartao: function () {
      return dados && android && ler('cartao') !== tipo ? tipo : '';
    },
    aceitar: function () {
      if (tipo === 'loja') {
        guardar('cartao', tipo);
        window.open(loja, '_blank', 'noopener');
      } else if (!document.getElementById('convite')) {
        mostrar(function () {}, function (t) { return t.voltar; });
      }
    },
    recusar: function () { guardar('cartao', tipo); },
  };

  // Quem chega por convite de sala, ou já escolheu o navegador, vai direto.
  var direto = busca.has('sala') || busca.has('navegador') ||
    matchMedia('(display-mode: standalone)').matches ||
    (ler('tela') === tipo && !semApp);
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
