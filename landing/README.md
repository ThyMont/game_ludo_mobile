# Página pública do V-Ludo

HTML, CSS e JavaScript puros, sem etapa de build. Para ver no computador:

    python3 -m http.server 8080 -d landing

- `js/pagina.js`: rolagem e cenas da página. Cada trecho `data-pin` recebe um progresso de 0 a 1.
- `js/cena.js`: tabuleiro, peões e dado em 3D.
- `js/three-vludo.min.js`: three.js 0.170 (licença MIT) reduzido ao que a cena usa.
- `img/tabuleiro-*.webp` e `img/topo-classic.webp` vêm dos temas desenhados pelo próprio app.

Com "reduzir movimento" ligado no aparelho, a página fica estática. Sem WebGL, uma imagem substitui a cena 3D.
