# Página pública do V-Ludo

HTML, CSS e JavaScript puros, sem etapa de build. Para ver no computador:

    python3 -m http.server 8080 -d landing

- `js/pagina.js`: rolagem e cenas da página. Cada trecho `data-pin` recebe um progresso de 0 a 1.
- `js/textos.js`: textos em inglês, espanhol e francês. O português fica no `index.html`; cada elemento
  traduzido tem um `data-t` com a chave. Texto novo precisa entrar nos quatro idiomas.
- `js/cena.js`: tabuleiro, peões e dado em 3D.
- `js/three-vludo.min.js`: three.js 0.170 (licença MIT) reduzido ao que a cena usa.
- `img/tabuleiro-*.webp` e `img/topo-classic.webp` vêm dos temas desenhados pelo próprio app.
- `img/tela-*.webp`: telas do app em português; `-en`, `-es` e `-fr` são as mesmas telas nos outros idiomas.

A página abre no idioma do navegador (inglês se não for nenhum dos quatro) e guarda a escolha feita
nas bandeiras. `?lang=pt`, `en`, `es` ou `fr` no endereço força um idioma.

O servidor (`server/`) entrega esta pasta na página inicial do endereço.
No lançamento, troque os dois passos do teste (seção `#teste`) pelo botão da loja.

Com "reduzir movimento" ligado no aparelho, a página fica estática. Sem WebGL, uma imagem substitui a cena 3D.
