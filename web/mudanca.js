// Mudança de endereço: o link antigo do jogo (vludo-server.fly.dev/app/) leva
// para vludo.com.br/play e entrega junto o que o navegador guardou (perfil,
// progresso, partida salva), porque ele guarda tudo separado por endereço.
(function () {
  var NOVOS = {
    'vludo-server.fly.dev': 'https://vludo.com.br',
    'vludo-server-dev.fly.dev': 'https://dev.vludo.com.br',
  };
  var MARCA = '#mudanca=';
  var PREFIXO = 'flutter.ludo.';

  // Ícone na tela de início do iPhone: ele guarda os dados separados do
  // Safari e começaria do zero. Enquanto os passos estão na tela, o endereço
  // da página leva o progresso, e o ícone é criado com ele.
  var MARCA_ICONE = '#icone=';
  // Uma partida em andamento fica onde está.
  var SO_DAQUI = ['savedGame', 'online.session', 'online.pending', 'online.server'];
  // O histórico inteiro deixaria o endereço grande demais.
  var PARTIDAS = 20;

  function xp(progresso) {
    try {
      // O Flutter guarda o texto em JSON, e o progresso já é um JSON.
      return JSON.parse(JSON.parse(progresso)).xp || 0;
    } catch (e) {
      return 0;
    }
  }

  function sair(novo) {
    var dados = {};
    try {
      for (var i = 0; i < localStorage.length; i++) {
        var chave = localStorage.key(i);
        if (chave.indexOf(PREFIXO) === 0) dados[chave] = localStorage.getItem(chave);
      }
    } catch (e) {}
    location.replace(
      novo + '/play/' + location.search + MARCA + encodeURIComponent(JSON.stringify(dados))
    );
  }

  function chegar() {
    var texto = location.hash.slice(MARCA.length);
    history.replaceState(null, '', location.pathname + location.search);
    // Só aceita dados que vieram do endereço antigo, e não de um link montado.
    var origem = '';
    try { origem = new URL(document.referrer).hostname; } catch (e) {}
    if (NOVOS[origem] !== location.origin) return;
    try {
      var dados = JSON.parse(decodeURIComponent(texto));
      var atual = localStorage.getItem(PREFIXO + 'progress');
      var temPerfil = localStorage.getItem(PREFIXO + 'profile') !== null;
      // Quem já joga no endereço novo só troca por um progresso maior.
      if (temPerfil && xp(dados[PREFIXO + 'progress']) <= xp(atual)) return;
      Object.keys(dados).forEach(function (chave) {
        if (chave.indexOf(PREFIXO) === 0) localStorage.setItem(chave, dados[chave]);
      });
    } catch (e) {}
  }

  function levar() {
    var dados = {};
    for (var i = 0; i < localStorage.length; i++) {
      var chave = localStorage.key(i);
      if (chave.indexOf(PREFIXO) === 0 && SO_DAQUI.indexOf(chave.slice(PREFIXO.length)) < 0) {
        dados[chave] = localStorage.getItem(chave);
      }
    }
    try {
      var progresso = JSON.parse(JSON.parse(dados[PREFIXO + 'progress']));
      progresso.history = (progresso.history || []).slice(-PARTIDAS);
      dados[PREFIXO + 'progress'] = JSON.stringify(JSON.stringify(progresso));
    } catch (e) {}
    return encodeURIComponent(JSON.stringify(dados));
  }

  // Sem o manifest, o iPhone salva o endereço atual da página, e não o do
  // manifest. Devolve como desfazer.
  function preparar() {
    var antes = location.href, manifesto = document.querySelector('link[rel="manifest"]');
    try {
      history.replaceState(history.state, '', new URL('.', document.baseURI).pathname + MARCA_ICONE + levar());
    } catch (e) {
      return function () {};
    }
    if (manifesto) manifesto.remove();
    return function () {
      history.replaceState(history.state, '', antes);
      if (manifesto) document.head.appendChild(manifesto);
    };
  }

  function abrirIcone() {
    var texto = location.hash.slice(MARCA_ICONE.length);
    history.replaceState(null, '', location.pathname + location.search);
    // Só na primeira vez do ícone: o endereço dele não muda mais, e o
    // progresso de agora não pode voltar atrás. Fora do ícone, não vale.
    if (!icone) return;
    try {
      if (localStorage.getItem(PREFIXO + 'profile') !== null) return;
      var dados = JSON.parse(decodeURIComponent(texto));
      Object.keys(dados).forEach(function (chave) {
        if (chave.indexOf(PREFIXO) === 0) localStorage.setItem(chave, dados[chave]);
      });
    } catch (e) {}
  }

  window.vludoIcone = { preparar: preparar };

  // O ícone na tela de início do celular fica onde está: a mudança abriria o
  // jogo dentro de uma janela do navegador.
  var icone = navigator.standalone === true ||
    matchMedia('(display-mode: standalone)').matches;
  var novo = NOVOS[location.hostname];
  if (novo && !icone) sair(novo);
  else if (location.hash.indexOf(MARCA) === 0) chegar();
  else if (location.hash.indexOf(MARCA_ICONE) === 0) abrirIcone();
})();
