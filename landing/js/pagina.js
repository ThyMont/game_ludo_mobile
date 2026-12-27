/* Movimento da página do V-Ludo. A rolagem é a do navegador: cada trecho
   preso ([data-pin]) recebe um progresso de 0 a 1, suavizado, e as cenas são
   funções desse progresso. */
{
  const $ = (s, el = document) => el.querySelector(s);
  const $$ = (s, el = document) => [...el.querySelectorAll(s)];
  const calmo = document.documentElement.classList.contains('calmo');
  const leve = matchMedia('(pointer: coarse)').matches || innerWidth < 820;
  const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
  const faixa = (p, a, b) => clamp((p - a) / (b - a));
  const suave = (t) => t * t * (3 - 2 * t);
  const sai = (t) => 1 - Math.pow(1 - t, 3);
  const mola = (t) => (t <= 0 ? 0 : t >= 1 ? 1 : 1 + Math.pow(2, -9 * t) * Math.sin((t * 9 - 0.75) * 2.094) * -1 * -1);
  const mix = (a, b, t) => a + (b - a) * t;
  const peao = (cor, extra = '') => `<svg aria-hidden="true" style="color:${cor};${extra}"><use href="#peao"/></svg>`;
  const CORES = ['#d64545', '#2f6fd6', '#e8b931', '#2e9e5b'];

  /* ---------- sons, desligados até a pessoa ligar */
  const som = $('#som');
  let ligado = false;
  const sons = {};
  const tocar = (n, v = 0.5) => { if (!ligado) return; const a = (sons[n] ||= new Audio(`sons/${n}.wav`)).cloneNode(); a.volume = v; a.play().catch(() => {}); };
  som.addEventListener('click', () => { ligado = !ligado; som.setAttribute('aria-pressed', ligado); tocar('step', 0.6); });

  /* ---------- títulos separados em palavras */
  function palavras(el) {
    let i = 0;
    const abre = (no) => {
      for (const f of [...no.childNodes]) {
        if (f.nodeType === 3) {
          const partes = f.textContent.split(/([ \n]+)/).map((t) => {
            if (!t.trim()) return document.createTextNode(t);
            const a = document.createElement('span'), b = document.createElement('b');
            a.className = 'pl'; a.style.setProperty('--i', i++); b.textContent = t; a.append(b); return a;
          });
          f.replaceWith(...partes);
        } else abre(f);
      }
    };
    abre(el);
  }
  const titulos = $$('[data-palavras], h1');
  titulos.forEach(palavras);
  const visto = new IntersectionObserver((es) => es.forEach((e) => { if (e.isIntersecting) { e.target.classList.add('vis'); e.target.dispatchEvent(new Event('vis')); visto.unobserve(e.target); } }), { threshold: 0.2 });
  $$('[data-palavras], h1, .rv').forEach((e) => visto.observe(e));

  /* ---------- fitas */
  const fitas = $$('[data-fita]').map((el, n) => {
    const escrever = () => { el.innerHTML = T('fitas')[n].map((f, i) => `<span>${f}${peao(CORES[(i + n * 2) % 4])}</span>`).join('').repeat(8); };
    escrever();
    return { el, escrever, dir: +el.dataset.fita, x: 0, passo: 1 };
  });

  /* ---------- temas */
  const TEMAS = [
    ['classic', 1, '#d9e3f0', '#1a2130', CORES],
    ['wood', 1, '#7a4d2a', '#fff6e6', ['#f0d9b0']],
    ['candy', 1, '#ffb7c8', '#4a0f26', ['#ee2059', '#1274ee', '#ffab00', '#1b9259', '#ffffff']],
    ['neon', 0, '#160d38', '#ffffff', ['#ff3d7f', '#3dff95', '#ffe14d', '#3dd2ff']],
    ['dogs', 0, '#2f8a56', '#ffffff', ['#ffffff']],
    ['elements', 0, '#c4441f', '#ffffff', ['#ffd45c', '#ffb199', '#ffe9b8']],
  ];
  let semente = 7; const sorte = () => (semente = (semente * 16807) % 2147483647) / 2147483647;
  const simbolo = { wood: ['pe'], dogs: ['patinha'], elements: ['chama', 'onda', 'monte'] };
  $('#pilha').innerHTML = TEMAS.map(([id, gratis, bg, fg, pts], n) => {
    const mov = Array.from({ length: id === 'candy' ? 34 : 18 }, (_, i) => {
      const st = `left:${(sorte() * 98).toFixed(1)}%;top:${(sorte() * 94).toFixed(1)}%;--t:${Math.round(26 + sorte() * 44)}px;--pc:${pts[i % pts.length]};--g:${Math.round(sorte() * 180 - 90)}deg;--d:${(5 + sorte() * 6).toFixed(1)}s;--a:-${(sorte() * 9).toFixed(1)}s`;
      return simbolo[id] ? `<svg style="${st}"><use href="#${simbolo[id][i % simbolo[id].length]}"/></svg>` : `<i style="${st}"></i>`;
    }).join('');
    return `<article class="tema ${id}" style="--n:${n};--bg:${bg};--fg:${fg}"><div class="c"><div class="mov" aria-hidden="true">${mov}</div><span class="preco" data-t="${gratis ? 'gratis' : 'especial'}"></span><img class="tab" src="img/tabuleiro-${id}.webp" alt="" data-alt data-tema="t_${id}" width="1528" height="988"${n > 1 ? ' loading="lazy"' : ''}><div class="t"><h3 data-t="t_${id}"></h3><p data-t="t_${id}P"></p></div></div></article>`;
  }).join('');
  const temas = $$('.tema').map((el) => ({ el, tab: $('.tab', el), mov: $('.mov', el) }));

  /* ---------- órbita de peões em volta do celular */
  const orbita = $('#orbita');
  const ORB = [
    [0, -0.52, -0.3, 1, '#e8b931'], [0, 0.5, -0.12, 0.86, '#2e9e5b'], [0, 0.46, 0.34, 1.15, '#d64545'],
    [1, -0.5, -0.32, 0.95, '#d64545'], [1, 0.5, -0.34, 0.9, '#2f6fd6'], [1, -0.45, 0.4, 1, '#e8b931'], [1, 0.52, 0.28, 1.2, '#1f5fcb'],
    [2, -0.44, 0.4, 1, '#d64545'], [2, 0.48, -0.3, 0.9, '#2f6fd6'], [2, 0.54, 0.3, 1.25, '#2e9e5b'],
  ].map(([k, x, y, s, cor], i) => { orbita.insertAdjacentHTML('beforeend', peao(cor)); return { el: orbita.lastElementChild, k, x, y, s, i }; });

  /* ---------- trilha das regras */
  const mundo = $('#mundo');
  const PARADAS = [2, 6, 10, 14];
  const pontos = (n) => { const m = { 1: '4', 6: '035268' }[n]; return `<span class="d2">${Array.from({ length: 9 }, (_, i) => `<i class="${m.includes(i) ? 'x' : ''}"></i>`).join('')}</span>`; };
  const REGRAS = [
    pontos(6) + pontos(1),
    peao('#d64545') + peao('#2f6fd6', 'rotate:68deg;translate:14px 12px'),
    peao('#d64545') + peao('#d64545', 'margin-left:-22px'),
    [0, 1, 2, 3].map(() => peao('#d64545', 'width:40px;height:62px')).join(''),
  ];
  let lado = 130;
  const casasEl = [];
  for (let i = 0; i < 13; i++) {
    const c = document.createElement('div');
    c.className = 'casa' + (i === 0 || i > 10 ? ' cor' : ''); c.style.left = `calc(var(--lado)*${i})`;
    if (i === 4 || i === 8) c.innerHTML = '<svg><use href="#estrela"/></svg>';
    mundo.append(c); casasEl.push(c);
  }
  mundo.insertAdjacentHTML('beforeend', `<div class="centro" style="left:calc(var(--lado)*13.1)"></div>
    <svg class="outro" id="rival" style="left:calc(var(--lado)*6.2);color:#2f6fd6"><use href="#peao"/></svg>
    <svg class="outro" id="amigo" style="left:calc(var(--lado)*10.42);color:#d64545"><use href="#peao"/></svg>
    <div class="escudo" id="escudo" style="left:calc(var(--lado)*9.73)"></div>` +
    Array.from({ length: 26 }, (_, i) => `<i class="confete" style="left:calc(var(--lado)*14.2);background:${[...CORES, '#fff'][i % 5]}"></i>`).join('') +
    REGRAS.map((a, i) => `<article class="regra" style="left:calc(var(--lado)*${PARADAS[i] - 0.15})"><div class="arteR" aria-hidden="true">${a}</div><h3 data-t="rg${i + 1}"></h3><p data-t="rg${i + 1}p"></p></article>`).join(''));
  const regras = $$('.regra'), confetes = $$('.confete'), corredor = $('#corredor'), rival = $('#rival'), amigo = $('#amigo'), escudo = $('#escudo'), tituloR = $('.regras .titulo');
  // O peão demora um pouco em cada parada, para dar tempo de ler.
  const PAUSA = 2.6, total = 14 + PAUSA * 4;
  function casaEm(p) {
    let t = p * total;
    let antes = 0;
    for (const s of PARADAS) { const d = s - antes; if (t <= d) return antes + t; t -= d; if (t <= PAUSA) return s; t -= PAUSA; antes = s; }
    return 14;
  }

  /* ---------- chuva de peões no fim */
  $('#chuva').innerHTML = Array.from({ length: leve ? 9 : 16 }, (_, i) => peao(CORES[i % 4], `left:${(sorte() * 96).toFixed(1)}%;--d:${(7 + sorte() * 7).toFixed(1)}s;--a:-${(sorte() * 14).toFixed(1)}s;--g:${Math.round(sorte() * 900 - 450)}deg;scale:${(0.6 + sorte() * 0.8).toFixed(2)}`)).join('');

  /* ---------- cartões, botões e peças que reagem ao cursor */
  if (matchMedia('(hover: hover) and (pointer: fine)').matches && !calmo) {
    $$('[data-ima]').forEach((b) => {
      b.addEventListener('pointermove', (e) => { const r = b.getBoundingClientRect(); b.style.setProperty('--mx', (e.clientX - r.left - r.width / 2) * 0.22 + 'px'); b.style.setProperty('--my', (e.clientY - r.top - r.height / 2) * 0.3 + 'px'); });
      b.addEventListener('pointerleave', () => { b.style.setProperty('--mx', '0px'); b.style.setProperty('--my', '0px'); });
    });
    $$('[data-tilt]').forEach((c) => {
      c.addEventListener('pointermove', (e) => { const r = c.getBoundingClientRect(); c.style.setProperty('--ry', ((e.clientX - r.left) / r.width - 0.5) * 16 + 'deg'); c.style.setProperty('--rx', -((e.clientY - r.top) / r.height - 0.5) * 12 + 'deg'); });
      c.addEventListener('pointerleave', () => { c.style.setProperty('--ry', '0deg'); c.style.setProperty('--rx', '0deg'); });
    });
  }
  const arteCor = $('.cor .arte');
  $$('.escolha button').forEach((b) => b.addEventListener('click', () => {
    $$('.escolha button').forEach((o) => { o.classList.toggle('on', o === b); o.setAttribute('aria-pressed', o === b); });
    arteCor.style.transition = 'background .5s'; arteCor.style.background = `color-mix(in srgb, ${b.style.color} 38%, #fff)`; tocar('step');
  }));

  /* ---------- XP que conta e sobe de nível */
  let nivelAtual = 0;
  $('.cartao.xp').addEventListener('vis', () => {
    const n = $('[data-conta]'), alvo = +n.dataset.conta, barra = $('.barra i'), nivel = $('#nivel'), est = $$('.stars svg');
    const t0 = performance.now(), dur = calmo ? 1 : 2600;
    const passo = (t) => {
      const k = clamp((t - t0) / dur), s = suave(k);
      n.textContent = Math.round(alvo * s).toLocaleString(document.documentElement.lang);
      const f = s * 2.86, i = Math.min(2, Math.floor(f));
      nivelAtual = i; nivel.textContent = T('niveis')[i];
      barra.style.setProperty('--x', Math.max(0.05, f - i));
      est.forEach((e, j) => e.classList.toggle('on', (f - i) * 3 > j + 0.6 && i < 2));
      if (k < 1) requestAnimationFrame(passo);
    };
    requestAnimationFrame(passo);
  });

  /* ---------- perguntas */
  $$('.lista button').forEach((b) => b.addEventListener('click', () => b.setAttribute('aria-expanded', b.getAttribute('aria-expanded') !== 'true')));

  /* ---------- cena 3D */
  const canvas = $('#cena'), casaHero = $('#cenaHero'), casaTeste = $('#cenaTeste');
  let cena = null;
  try {
    cena = Cena.criar(canvas, { imagem: 'img/topo-classic.webp', calmo, leve });
    cena.aoCarregar = () => { document.documentElement.classList.add('com3d'); sujo = 40; };
    cena.aoPisar = () => tocar('step', 0.35);
  } catch (e) { canvas.remove(); console.warn('Sem 3D neste aparelho:', e.message); }
  let sujo = 40;
  canvas.addEventListener('webglcontextlost', (e) => { e.preventDefault(); cena = null; canvas.style.display = 'none'; document.documentElement.classList.remove('com3d'); });
  addEventListener('pointermove', (e) => cena?.apontar((e.clientX / innerWidth) * 2 - 1, (e.clientY / innerHeight) * 2 - 1), { passive: true });
  const saiu = $('#saiu'), rolar = $('#rolar');
  rolar.addEventListener('click', () => {
    if (!cena) { const n = 1 + Math.floor(Math.random() * 6); saiu.textContent = T('saiu', n); return; }
    if (cena.rolar((n) => { saiu.textContent = n === 6 ? T('saiu6') : n === 1 ? T('andou1') : T('andou', n); })) { saiu.textContent = T('rolando'); tocar('dice', 0.6); sujo = 240; }
  });

  // "Quero testar" leva ao ponto em que o dado já caiu no 6, com os dois passos à vista.
  $$('a[href="#teste"]').forEach((a) => a.addEventListener('click', (e) => {
    const alvo = $('#teste'), r = alvo.getBoundingClientRect();
    e.preventDefault();
    scrollTo({ top: scrollY + r.top + Math.max(0, r.height - innerHeight) * 0.8, behavior: calmo ? 'auto' : 'smooth' });
    alvo.setAttribute('tabindex', '-1'); alvo.focus({ preventScroll: true });
  }));

  /* ---------- medidas */
  const pinos = Object.fromEntries($$('[data-pin]').map((el) => [el.id, { el, alvo: 0, p: 0, perto: false }]));
  const foneHero = $('#foneHero'), telaHero = $('#telaHero'), abertura = $('#abertura'), palcoHero = $('.hero .palco');
  const ln = $$('h1 .ln'), legendas = $$('.legenda').map((el) => ({ el, a: +el.dataset.de, b: +el.dataset.ate }));
  const fone3d = $('#fone3d'), telas = $$('.frente img', fone3d), artigos = $$('.textos article'), gigantes = $$('.gigante span'), passosEl = $$('.passos i'), palcoModos = $('.modos .palco'), palcoTeste = $('.teste .palco');
  const trilho = $('#trilho'), links = $$('a', trilho), alvos = links.map((a) => $(a.getAttribute('href'))), miniPeao = $('#miniPeao'), topo = $('#topo'), barraTopo = $('#barraTopo');
  const letras = $$('.letreiro span'), letreiro = $('.letreiro');
  let L = 0, A = 0, f = null, foneH = 0;
  function medir() {
    L = document.documentElement.clientWidth; A = palcoHero.clientHeight;
    if (calmo) A = Math.min(innerHeight, A);
    lado = clamp(Math.min(L * 0.19, A * 0.175), 66, 150);
    pinos.regras.el.style.setProperty('--lado', lado + 'px');
    const w = foneHero.offsetWidth, h = foneHero.offsetHeight, pad = parseFloat(getComputedStyle(foneHero).paddingLeft);
    const iw = w - pad * 2, ih = h - pad * 2, k = Math.max(iw / 1963, ih / 907);
    f = { cx: foneHero.offsetLeft, cy: foneHero.offsetTop, w: 1963 * k, h: 907 * k, iw, ih, s0: L > A ? Math.max(L / iw, A / ih) * 1.03 : 1.45 };
    foneH = fone3d.offsetHeight;
    fitas.forEach((t) => (t.passo = t.el.scrollWidth / 8));
    sujo = 40;
  }
  addEventListener('resize', medir); addEventListener('load', medir); document.fonts?.ready.then(medir); medir();

  /* ---------- idioma */
  const abre = $('#abreIdioma'), menu = $('#menuIdioma'), opcoes = $$('[data-idioma]');
  const mostrarMenu = (v) => { menu.hidden = !v; abre.setAttribute('aria-expanded', v); };
  function marcarIdioma() {
    opcoes.forEach((b) => b.setAttribute('aria-pressed', b.dataset.idioma === idioma));
    $('#bandeira').setAttribute('href', `#b-${idioma}`);
    abre.setAttribute('aria-label', `${T('idioma')}: ${$(`[data-idioma="${idioma}"]`).textContent}`);
  }
  opcoes.forEach((b) => b.addEventListener('click', () => {
    idioma = b.dataset.idioma;
    try { localStorage.setItem('vludo.idioma', idioma); } catch { /* sem armazenamento, vale só nesta visita */ }
    traduzir();
    titulos.forEach(palavras);
    fitas.forEach((t) => t.escrever());
    $('#nivel').textContent = T('niveis')[nivelAtual];
    saiu.textContent = '';
    marcarIdioma(); medir();
    if (!menu.hidden) { mostrarMenu(false); abre.focus({ preventScroll: true }); }
    tocar('step');
  }));
  abre.addEventListener('click', () => mostrarMenu(menu.hidden));
  addEventListener('click', (e) => { if (!menu.hidden && !$('#idioma').contains(e.target)) mostrarMenu(false); });
  addEventListener('keydown', (e) => { if (e.key === 'Escape' && !menu.hidden) { mostrarMenu(false); abre.focus(); } });
  traduzir($('#pilha')); traduzir(mundo); marcarIdioma();

  /* ---------- cenas, em função do progresso */
  function hero(p) {
    palcoHero.style.setProperty('--p', p);
    const s1 = suave(faixa(p, 0, 0.13));
    abertura.style.opacity = 1 - faixa(p, 0.05, 0.13);
    abertura.style.visibility = p > 0.13 ? 'hidden' : 'visible';
    ln[0].style.transform = `translate(${-s1 * 46}vw,${-s1 * 8}vh) rotate(${-s1 * 9}deg)`;
    ln[1].style.transform = `translate(${s1 * 46}vw,${-s1 * 3}vh) rotate(${s1 * 9}deg)`;
    for (const l of legendas) {
      const t = (p - l.a) / (l.b - l.a), v = Math.min(faixa(t, 0, 0.25), 1 - faixa(t, 0.78, 1));
      l.el.style.opacity = v; l.el.style.transform = `translateY(${(0.5 - t) * 90}px) scale(${mix(0.88, 1.08, clamp(t))})`;
    }
    const enc = suave(faixa(p, 0.755, 0.9));
    const s = mix(f.s0, 1, enc);
    const x0 = L / 2 - f.cx, y0 = (L > A ? A / 2 : A * 0.52) - f.cy;
    const x = mix(x0, 0, enc), y = mix(y0, 0, enc);
    foneHero.style.opacity = faixa(p, 0.67, 0.72);
    foneHero.style.visibility = p < 0.67 ? 'hidden' : 'visible';
    foneHero.style.transform = `translate(${x}px,${y}px) scale(${s}) perspective(1600px) rotateX(${Math.sin(enc * Math.PI) * 14 + (1 - faixa(p, 0.9, 1)) * enc * 5}deg)`;
    if (cena) { const w = f.w * s, h = f.h * s; cena.celular = { x: f.cx + x - w / 2, y: f.cy + y - h / 2, w, h }; }
    palcoHero.style.setProperty('--cena', 1 - faixa(p, 0.71, 0.75));
    palcoHero.style.setProperty('--fundo', faixa(p, 0.7, 0.755));
    palcoHero.style.setProperty('--fim', sai(faixa(p, 0.84, 0.92)));
    $$('.ficha', foneHero).forEach((e, i) => e.style.setProperty('--fi', suave(faixa(p, 0.885 + i * 0.025, 0.93 + i * 0.025))));
  }

  const FUNDOS = [[31, 95, 203], [28, 122, 69], [245, 193, 59]];
  function modos(p) {
    const q = clamp(p * 3, 0, 2.9999), k = Math.floor(q), l = q - k;
    const v1 = suave(faixa(q, 0.78, 1.22)), v2 = suave(faixa(q, 1.78, 2.22));
    const c = FUNDOS[0].map((_, i) => Math.round(mix(mix(FUNDOS[0][i], FUNDOS[1][i], v1), FUNDOS[2][i], v2)));
    palcoModos.style.setProperty('--cor', `rgb(${c})`);
    palcoModos.style.setProperty('--txt', v2 > 0.5 ? '#1a2130' : '#fff');
    const giro = 360 * (v1 + v2) + mix(16, -16, l) + Math.sin(performance.now() / 1400) * 3;
    const salto = Math.sin(v1 * Math.PI) + Math.sin(v2 * Math.PI);
    fone3d.style.transform = `translateY(${-salto * 5 + Math.sin(performance.now() / 1100) * 0.8}%) rotateY(${-giro}deg) rotateX(${6 - l * 8}deg) rotateZ(${mix(-4, 4, l)}deg) scale(${1 - salto * 0.13})`;
    telas.forEach((t, i) => t.classList.toggle('on', i === k));
    artigos.forEach((a, i) => {
      const e = i === 0 ? 1 : sai(faixa(q, i + 0.02, i + 0.26)), s = i === 2 ? 0 : suave(faixa(q, i + 0.76, i + 0.96));
      const o = e * (1 - s);
      a.style.opacity = o; a.style.visibility = o < 0.01 ? 'hidden' : 'visible';
      a.style.transform = `translateY(calc(${L > A ? '-50%' : '0%'} + ${(1 - e) * 110 - s * 110}px)) rotate(${(1 - e) * 5 - s * 4}deg)`;
    });
    gigantes.forEach((g, i) => { const t = q - i; g.style.opacity = 0.13 * clamp(1 - Math.abs(t - 0.5) * 1.7 + 0.35); g.style.transform = `translateX(${mix(38, -58, clamp(t, -0.3, 1.3))}vw)`; });
    passosEl.forEach((e, i) => e.style.setProperty('--f', clamp(q - i + (p > 0.995 ? 0.01 : 0))));
    const largo = Math.min(foneH * 1.05, L * 1.02);
    ORB.forEach((o) => {
      const e = o.k === 0 ? 1 : faixa(q, o.k - 0.02 + (o.i % 4) * 0.04, o.k + 0.3 + (o.i % 4) * 0.04), s = o.k === 2 ? 0 : faixa(q, o.k + 0.7, o.k + 1);
      const pulo = Math.abs(Math.sin(performance.now() / 420 + o.i * 1.3)) * 16;
      const y = o.y * foneH + (1 - sai(e)) * A * 0.9 - s * s * A * 1.1 - pulo - (l - 0.5) * 70 * o.s;
      o.el.style.visibility = e > 0 && s < 1 ? 'visible' : 'hidden';
      o.el.style.transform = `translate(${o.x * largo}px,${y}px) rotate(${(1 - sai(e)) * 200 + s * 160 + Math.sin(performance.now() / 900 + o.i) * 7}deg) scale(${o.s})`;
    });
  }

  let casaAntes = -1;
  function regrasCena(p) {
    const pos = casaEm(p), i = Math.floor(pos), fr = pos - i;
    const s = suave(clamp((fr - 0.12) / 0.76)), x = i + s, alto = Math.sin(clamp((fr - 0.12) / 0.76) * Math.PI);
    const ancora = L * (L > A ? 0.24 : 0.15);
    mundo.style.transform = `translateX(${ancora - x * lado}px)`;
    const enc = fr < 0.12 || fr > 0.88 ? 0.1 : -0.07;
    const entrando = faixa(p, 0.97, 1);
    corredor.style.transform = `translate(${ancora + lado * 0.16}px,${-alto * lado * 0.5 - entrando * lado * 0.2}px) scale(${1 + enc * 0.6},${1 - enc}) rotate(${alto * 9}deg)`;
    if (i !== casaAntes) { casaAntes = i; casasEl.forEach((c, n) => c.classList.toggle('pisou', n === i)); if (perto('regras')) tocar('step', 0.4); }
    const sumir = faixa(p, 0.03, 0.09);
    tituloR.style.opacity = 1 - sumir; tituloR.style.transform = `translateX(${-sumir * 160}px)`;
    regras.forEach((r, n) => r.style.setProperty('--v', suave(clamp(1 - (Math.abs(x - PARADAS[n]) - 0.4) / 1.7))));
    // Captura: o rival voa quando o peão pousa.
    const voo = faixa(p * total, 6 + PAUSA - 0.2, 6 + PAUSA + PAUSA * 0.9);
    rival.style.transform = `translate(${-voo * lado * 5}px,${-Math.sin(voo * Math.PI * 0.72) * A * 0.62}px) rotate(${-voo * 720}deg)`;
    rival.style.opacity = 1 - faixa(voo, 0.8, 1);
    const jun = faixa(p * total, 10 + PAUSA * 2 - 0.4, 10 + PAUSA * 2 + 0.7), solta = faixa(p * total, 10 + PAUSA * 3, 10 + PAUSA * 3 + 0.6);
    escudo.style.setProperty('--e', Math.max(0, mola(jun) * (1 - solta)));
    amigo.style.transform = `translateY(${-Math.sin(jun * Math.PI) * 34}px)`;
    const festa = faixa(p * total, 14 + PAUSA * 3 - 0.1, total);
    confetes.forEach((c, n) => {
      const a = (n / confetes.length) * Math.PI * 2, r = lado * (1.4 + (n % 5) * 0.45) * sai(festa);
      c.style.opacity = festa > 0 ? 1 - faixa(festa, 0.8, 1) * 0.4 : 0;
      c.style.transform = `translate(${Math.cos(a) * r}px,${Math.sin(a) * r * 0.8 - lado * 1.1 * festa + festa * festa * lado}px) rotate(${festa * (300 + n * 40)}deg)`;
    });
  }

  function pilha(p) {
    // Cada cartão sobe e cobre o anterior, com uma pausa para ver o tema.
    const q = p * (temas.length - 1) + 0.12;
    const falta = temas.map((_, i) => (i ? 1 - suave(faixa(q, i - 0.72, i)) : 0));
    temas.forEach((t, i) => {
      let cob = 0;
      for (let j = i + 1; j < temas.length; j++) cob += 1 - falta[j];
      const e = falta[i], c = Math.min(cob, 1);
      t.el.style.visibility = e > 0.995 ? 'hidden' : 'visible';
      t.el.style.transform = `translateY(${e * A}px) scale(${1 - Math.min(cob, 4) * 0.022})`;
      t.tab.style.transform = `translate(${e * 26}%,${c * -5}%) rotate(${e * 14 - c * 4}deg) scale(${1 + e * 0.18 - c * 0.06})`;
      t.mov.style.transform = `translateY(${e * 120 - c * 50}px)`;
    });
  }

  const perto = (id) => pinos[id].perto;

  /* ---------- laço */
  let antes = performance.now(), rolAntes = scrollY, vel = 0;
  function quadro(agora) {
    requestAnimationFrame(quadro);
    const dt = Math.min(0.05, (agora - antes) / 1000); antes = agora;
    if (!L || !dt) return;
    const y = scrollY; vel += ((y - rolAntes) - vel) * 0.12; rolAntes = y;
    for (const id in pinos) {
      const o = pinos[id], r = o.el.getBoundingClientRect();
      const alvo = clamp(-r.top / Math.max(1, r.height - A));
      o.perto = r.top < A * 1.05 && r.bottom > -A * 0.05;
      const longe = Math.abs(alvo - o.p) * (r.height - A) > A * 2.5;
      o.p = longe ? alvo : o.p + (alvo - o.p) * (1 - Math.exp(-dt * 6.5));
      if (Math.abs(alvo - o.p) < 0.0002) o.p = alvo;
    }
    if (!calmo) {
      if (perto('inicio')) hero(pinos.inicio.p);
      if (perto('modos')) modos(pinos.modos.p);
      if (perto('regras')) regrasCena(pinos.regras.p);
      if (perto('teste')) palcoTeste.style.setProperty('--p', pinos.teste.p);
      if (perto('pilhaPin')) pilha(pinos.pilhaPin.p);
      for (const t of fitas) { t.x += t.dir * (dt * 40 + vel * 0.25); t.el.style.transform = `translateX(${-t.passo + (((t.x % t.passo) + t.passo) % t.passo) - t.passo}px) skewX(${clamp(-vel * 0.12, -6, 6)}deg)`; }
      const rl = letreiro.getBoundingClientRect();
      if (rl.top < A * 1.4) letras.forEach((e, i) => e.style.setProperty('--l', sai(faixa(A - rl.top - i * rl.height * 0.1, 0, rl.height * 0.62))));
    }
    // Trilho: o peãozinho fica entre as partes, conforme a rolagem.
    let pos = 0;
    for (let i = 0; i < alvos.length; i++) {
      const a = alvos[i].getBoundingClientRect().top, b = i + 1 < alvos.length ? alvos[i + 1].getBoundingClientRect().top : a + A * 3;
      if (a <= A * 0.4) pos = i + clamp((A * 0.4 - a) / (b - a)) * (i + 1 < alvos.length ? 1 : 0);
    }
    const vao = links[1].offsetTop - links[0].offsetTop, fp = pos % 1;
    miniPeao.style.transform = `translateY(${links[0].offsetTop + links[0].offsetHeight / 2 + pos * vao - 14}px) translateX(${-Math.sin(fp * Math.PI) * 7}px)`;
    links.forEach((a, i) => { a.classList.toggle('foi', pos >= i - 0.02); if (Math.floor(pos + 0.02) === i) a.setAttribute('aria-current', 'true'); else a.removeAttribute('aria-current'); });
    barraTopo.style.setProperty('--r', clamp(y / Math.max(1, document.documentElement.scrollHeight - innerHeight)));
    // Fora dos trechos presos o conteúdo passa por baixo do topo: ele sai ao descer e volta ao subir.
    const solto = !Object.values(pinos).some((o) => { const r = o.el.getBoundingClientRect(); return r.top < 90 && r.bottom > 90; });
    if (!solto || vel < -1.5) topo.classList.remove('some'); else if (vel > 0.5) { topo.classList.add('some'); if (!menu.hidden) mostrarMenu(false); }
    topo.classList.toggle('fora', perto('teste') && pinos.teste.p > 0.02);
    topo.classList.toggle('on', y > A * 0.6 && !perto('teste'));

    if (cena) {
      const noTeste = perto('teste'), noHero = perto('inicio') && (calmo || pinos.inicio.p < 0.76);
      const lar = noTeste ? casaTeste : casaHero;
      if ((noTeste || noHero) && canvas.parentNode !== lar) { lar.append(canvas); sujo = 40; }
      if ((noTeste || noHero) && (!calmo || sujo-- > 0)) {
        cena.modo = noTeste ? 'teste' : 'hero';
        cena.progresso = noTeste ? (calmo ? 1 : pinos.teste.p) : (calmo ? 0 : pinos.inicio.p);
        cena.medir(canvas.clientWidth, canvas.clientHeight);
        cena.quadro(dt);
      }
    }
  }
  requestAnimationFrame(quadro);
}
