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

  // O ícone na tela de início do celular fica onde está: a mudança abriria o
  // jogo dentro de uma janela do navegador.
  var icone = navigator.standalone === true ||
    matchMedia('(display-mode: standalone)').matches;
  var novo = NOVOS[location.hostname];
  if (novo && !icone) sair(novo);
  else if (location.hash.indexOf(MARCA) === 0) chegar();
})();
