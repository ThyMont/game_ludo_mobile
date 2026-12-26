/* Troca de tema: muda o tabuleiro, as cores da faixa e a frase. */
{
  const TEMAS = [
    ['classic', 'Clássico', 'O ludo de sempre, com relevo.', 1, '#d9e3f0', '#1a2130'],
    ['wood', 'Madeira', 'Tabuleiro entalhado e pegadas pelo caminho.', 1, '#7a4d2a', '#fff6e6'],
    ['candy', 'Doce', 'Confeitos por onde a peça passa.', 1, '#ffb7c8', '#4a0f26'],
    ['neon', 'Neon', 'Luzes que deixam rastro no escuro.', 0, '#160d38', '#ffffff'],
    ['dogs', 'Cães', 'Cada cor é um cachorro.', 0, '#1f7044', '#ffffff'],
    ['elements', 'Elementos', 'Fogo, terra, ar e água.', 0, '#b83d1a', '#ffffff'],
  ];
  const secao = document.getElementById('temas'), opcoes = document.getElementById('opcoes');
  const img = document.getElementById('tabuleiro'), frase = document.getElementById('frase');
  const botoes = TEMAS.map(([id, nome, texto, gratis, bg, fg], n) => {
    const b = document.createElement('button');
    b.type = 'button'; b.textContent = nome; b.setAttribute('aria-pressed', n === 0);
    b.addEventListener('click', () => {
      botoes.forEach((o) => o.setAttribute('aria-pressed', o === b));
      secao.style.setProperty('--bg', bg); secao.style.setProperty('--fg', fg);
      img.src = `img/tabuleiro-${id}.webp`; img.alt = `Tabuleiro do tema ${nome}`;
      const forte = document.createElement('b');
      forte.textContent = gratis ? 'Grátis para sempre.' : 'Especial, liberado no teste.';
      frase.replaceChildren(forte, ` ${texto}`);
    });
    opcoes.append(b);
    return b;
  });
}
