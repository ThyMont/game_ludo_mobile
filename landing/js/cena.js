/* Cena 3D do V-Ludo: o tabuleiro do jogo, com as mesmas medidas do app
   (grade 15x15), peões e dado. A página só chama:
     Cena.criar(canvas) → { modo, progresso, rolar(), quadro(dt) }           */
window.Cena = (() => {
  const T = window.THREE;
  const COR = { red: 0xd64545, green: 0x2e9e5b, yellow: 0xe8b931, blue: 0x2f6fd6 };
  const BASE = { red: [0, 0], green: [9, 0], yellow: [9, 9], blue: [0, 9] };
  const INICIO = { red: 0, green: 13, yellow: 26, blue: 39 };
  const FIM = 56;

  // Percurso comum, igual ao BoardGeometry do app: [coluna, linha].
  const trilha = [];
  const linha = (r, c, dr, dc, n) => { for (let i = 0; i < n; i++) trilha.push([c + dc * i, r + dr * i]); };
  linha(6, 1, 0, 1, 5); linha(5, 6, -1, 0, 6); linha(0, 7, 0, 1, 2); linha(1, 8, 1, 0, 5);
  linha(6, 9, 0, 1, 6); linha(7, 14, 1, 0, 2); linha(8, 13, 0, -1, 5); linha(9, 8, 1, 0, 6);
  linha(14, 7, 0, -1, 2); linha(13, 6, -1, 0, 5); linha(8, 5, 0, -1, 6); linha(7, 0, -1, 0, 2);

  // Centro de uma peça na grade (x, z), com a origem no meio do tabuleiro.
  function lugar(cor, i, passo) {
    let x, z;
    if (passo < 0) {
      x = BASE[cor][0] + (i % 2 ? 4 : 2); z = BASE[cor][1] + (i < 2 ? 2 : 4);
    } else if (passo >= FIM) {
      [x, z] = { red: [6.5, 7.5], green: [7.5, 6.5], yellow: [8.5, 7.5], blue: [7.5, 8.5] }[cor];
    } else if (passo > 50) {
      const s = passo - 51;
      const [r, c] = { red: [7, 1 + s], green: [1 + s, 7], yellow: [7, 13 - s], blue: [13 - s, 7] }[cor];
      x = c + 0.5; z = r + 0.5;
    } else {
      const [c, r] = trilha[(INICIO[cor] + passo) % 52];
      x = c + 0.5; z = r + 0.5;
    }
    return [x - 7.5, z - 7.5];
  }

  const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
  const faixa = (p, a, b) => clamp((p - a) / (b - a));
  const suave = (t) => t * t * (3 - 2 * t);
  const mix = (a, b, t) => a + (b - a) * t;
  // Queda com quiques.
  function quique(t) {
    if (t < 1 / 2.75) return 7.5625 * t * t;
    if (t < 2 / 2.75) return 7.5625 * (t -= 1.5 / 2.75) * t + 0.75;
    if (t < 2.5 / 2.75) return 7.5625 * (t -= 2.25 / 2.75) * t + 0.9375;
    return 7.5625 * (t -= 2.625 / 2.75) * t + 0.984375;
  }

  function criar(canvas, { imagem, calmo = false, leve = false }) {
    const gl = new T.WebGLRenderer({ canvas, alpha: true, antialias: true, powerPreference: 'high-performance' });
    gl.outputColorSpace = T.SRGBColorSpace;
    gl.shadowMap.enabled = true;
    gl.shadowMap.type = T.PCFSoftShadowMap;
    const cena = new T.Scene();
    const cam = new T.PerspectiveCamera(30, 1, 0.5, 900);

    // Reflexos: uma "sala" clara com painéis, só para dar brilho às peças.
    const sala = new T.Scene();
    sala.add(new T.Mesh(new T.SphereGeometry(20, 24, 16), new T.MeshBasicMaterial({ color: 0x9fb4c8, side: T.BackSide })));
    for (const [x, y, z, s, k] of [[-6, 9, 4, 6, 7], [8, 7, -3, 4, 4], [0, -9, 0, 12, 0.7], [3, 4, 10, 3, 5]]) {
      const m = new T.Mesh(new T.SphereGeometry(s / 3, 16, 12), new T.MeshBasicMaterial({ color: new T.Color(k, k, k) }));
      m.position.set(x, y, z); sala.add(m);
    }
    const pm = new T.PMREMGenerator(gl);
    cena.environment = pm.fromScene(sala, 0.04).texture;
    cena.environmentIntensity = 0.38;

    cena.add(new T.HemisphereLight(0xffffff, 0xaab8cc, 0.95));
    const sol = new T.DirectionalLight(0xffffff, 1.75);
    sol.position.set(9, 22, -7);
    sol.castShadow = true;
    sol.shadow.mapSize.setScalar(leve ? 1024 : 2048);
    Object.assign(sol.shadow.camera, { left: -15, right: 15, top: 15, bottom: -15, near: 1, far: 60 });
    sol.shadow.radius = 5; sol.shadow.bias = -0.0006; sol.shadow.normalBias = 0.03;
    cena.add(sol);

    // ---- tabuleiro
    const mesa = new T.Group();
    mesa.rotation.y = Math.PI; // base vermelha na frente, como no app
    cena.add(mesa);
    const tex = new T.TextureLoader().load(imagem, () => { api.pronto = true; api.aoCarregar?.(); });
    tex.colorSpace = T.SRGBColorSpace;
    tex.anisotropy = Math.min(8, gl.capabilities.getMaxAnisotropy());
    const topo = new T.MeshStandardMaterial({ map: tex, roughness: 0.62, envMapIntensity: 0.5 });
    function bloco(x, z, w, h, raio, cor) {
      const s = new T.Shape();
      const a = x, b = z, c = x + w, d = z + h;
      s.moveTo(a + raio, b); s.lineTo(c - raio, b); s.quadraticCurveTo(c, b, c, b + raio);
      s.lineTo(c, d - raio); s.quadraticCurveTo(c, d, c - raio, d);
      s.lineTo(a + raio, d); s.quadraticCurveTo(a, d, a, d - raio);
      s.lineTo(a, b + raio); s.quadraticCurveTo(a, b, a + raio, b);
      const g = new T.ExtrudeGeometry(s, { depth: 0.94, bevelEnabled: true, bevelThickness: 0.06, bevelSize: 0.05, bevelOffset: -0.05, bevelSegments: 2, curveSegments: 8 });
      const p = g.attributes.position, uv = g.attributes.uv;
      for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / 15, 1 - p.getY(i) / 15);
      g.rotateX(Math.PI / 2); // o topo fica em y = 0
      g.translate(-7.5, -0.06, -7.5);
      const m = new T.Mesh(g, [topo, new T.MeshStandardMaterial({ color: cor, roughness: 0.45 })]);
      m.castShadow = m.receiveShadow = true;
      mesa.add(m);
      return m;
    }
    const partes = [];
    for (const c in BASE) partes.push(bloco(BASE[c][0] + 0.24, BASE[c][1] + 0.24, 5.52, 5.52, 0.7, COR[c]));
    partes.push(bloco(0, 6, 15, 3, 0.3, 0xc9cdd6));
    partes.push(bloco(6, 0, 3, 6.02, 0.3, 0xc9cdd6), bloco(6, 8.98, 3, 6.02, 0.3, 0xc9cdd6));
    // Chão invisível que só recebe a sombra.
    const chao = new T.Mesh(new T.PlaneGeometry(80, 80), new T.ShadowMaterial({ opacity: 0.2 }));
    chao.rotation.x = -Math.PI / 2; chao.position.y = -1.02; chao.receiveShadow = true;
    cena.add(chao);

    // ---- peões
    const perfil = [[0, 0], [0.4, 0], [0.43, 0.05], [0.43, 0.14], [0.37, 0.22], [0.27, 0.3], [0.21, 0.45], [0.165, 0.68], [0.14, 0.88], [0.2, 0.92], [0.215, 0.97], [0.19, 1.02], [0.1, 1.06], [0, 1.08]].map(([x, y]) => new T.Vector2(x, y));
    const corpo = new T.LatheGeometry(perfil, leve ? 24 : 40);
    const cabeca = new T.SphereGeometry(0.27, 28, 20);
    const material = {};
    for (const c in COR) material[c] = new T.MeshPhysicalMaterial({ color: COR[c], roughness: 0.32, clearcoat: 1, clearcoatRoughness: 0.12 });
    function peao(cor) {
      const g = new T.Group();
      const a = new T.Mesh(corpo, material[cor]), b = new T.Mesh(cabeca, material[cor]);
      b.position.y = 1.27; a.castShadow = b.castShadow = true;
      g.add(a, b);
      return g;
    }
    // Estado final igual ao da tela do app usada no celular da página.
    const estado = { red: [30, 3, FIM, -1], green: [14, 14, 52, -1], yellow: [-1, FIM, 9, 22], blue: [53, 37, -1, -1] };
    const pecas = [];
    for (const cor in estado) estado[cor].forEach((passo, i) => {
      const g = peao(cor);
      const [x, z] = lugar(cor, i, passo);
      const dupla = cor === 'green' && i < 2 ? (i ? 0.24 : -0.24) : 0;
      const p = { cor, i, passo, g, x: x + dupla, z: z + dupla, y: 0, esc: dupla ? 0.78 : 1, atraso: pecas.length * 0.07 };
      mesa.add(g); pecas.push(p);
    });
    const heroi = pecas.find((p) => p.cor === 'red' && p.i === 1);
    const jogador = pecas.find((p) => p.cor === 'red' && p.i === 0);
    const vitima = pecas.find((p) => p.cor === 'blue' && p.i === 2);
    jogador.passo = 22;

    // ---- dado branco com pontos nas quatro cores, como o do mascote
    const PONTOS = { 1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, -1], [-1, 1], [1, 1]], 5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]], 6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]] };
    const TINTAS = ['#d64545', '#2f6fd6', '#2e9e5b', '#e0a800'];
    function face(n) {
      const c = document.createElement('canvas'); c.width = c.height = 256;
      const k = c.getContext('2d'); k.fillStyle = '#ffffff'; k.fillRect(0, 0, 256, 256);
      PONTOS[n].forEach(([x, y], i) => {
        const cx = 128 + x * 58, cy = 128 + y * 58;
        k.fillStyle = TINTAS[(i + n) % 4]; k.beginPath(); k.arc(cx, cy, 25, 0, 7); k.fill();
        const g = k.createRadialGradient(cx, cy + 8, 8, cx, cy, 26); g.addColorStop(0, 'rgba(0,0,0,0)'); g.addColorStop(1, 'rgba(0,0,0,.28)');
        k.fillStyle = g; k.fill();
      });
      const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; t.anisotropy = 4;
      return new T.MeshPhysicalMaterial({ map: t, roughness: 0.3, clearcoat: 1, clearcoatRoughness: 0.1 });
    }
    // Ordem das faces: +x, -x, +y, -y, +z, -z (opostas somam 7).
    const dado = new T.Mesh(new T.RoundedBoxGeometry(1.7, 1.7, 1.7, 5, 0.3), [3, 4, 6, 1, 2, 5].map(face));
    dado.castShadow = true;
    cena.add(dado);
    const eixo = (x, y, z, a) => new T.Quaternion().setFromAxisAngle(new T.Vector3(x, y, z), a);
    const Q = Math.PI / 2;
    const paraCima = { 6: eixo(1, 0, 0, 0), 1: eixo(1, 0, 0, Math.PI), 3: eixo(0, 0, 1, Q), 4: eixo(0, 0, 1, -Q), 2: eixo(1, 0, 0, -Q), 5: eixo(1, 0, 0, Q) };
    const deLado = eixo(0, 1, 0, 0.5);
    let lance = null; // { t, n, eixo, giros, fim }
    let valor = 6;
    const eixoLivre = new T.Vector3(0.6, 0.25, 0.75).normalize();

    // ---- câmera: posição do tabuleiro na tela, em vez de coordenadas soltas
    const v = new T.Vector3(), alvo = new T.Vector3();
    let L = 1, A = 1;
    function enquadrar({ az, el, fov, ppu, x = 0, y = 0, z = 0, cx, cy }) {
      const d = A / (2 * Math.tan((fov * Math.PI) / 360) * ppu);
      const a = (az + 45) * Math.PI / 180, e = el * Math.PI / 180;
      alvo.set(x, y, z);
      v.set(Math.sin(a) * Math.cos(e), Math.sin(e), Math.cos(a) * Math.cos(e)).multiplyScalar(d).add(alvo);
      cam.position.copy(v); cam.fov = fov; cam.aspect = L / A;
      cam.near = Math.max(0.3, d - 60); cam.far = d + 70;
      cam.lookAt(alvo);
      cam.setViewOffset(L, A, L / 2 - cx, A / 2 - cy, L, A);
    }

    const ponteiro = { x: 0, y: 0, sx: 0, sy: 0 };
    let tempo = 0, entrada = calmo ? 9 : 0;

    // Um peão anda de casa em casa, pulando. "t" conta casas (0 = saiu da base).
    function andar(p, t, de = 0) {
      const i = Math.floor(t), f = t - i;
      const a = lugar(p.cor, p.i, i + de), b = lugar(p.cor, p.i, i + de + 1);
      const s = suave(clamp(f * 1.35));
      return [mix(a[0], b[0], s), mix(a[1], b[1], s), Math.sin(Math.min(1, f * 1.35) * Math.PI) * 0.95];
    }

    function hero(p, dt) {
      const retrato = L < A;
      const f = api.celular; // retângulo atual da tela do celular na página
      const base = Math.min(L * (retrato ? 1.16 : 0.62), A * (retrato ? 1 : 1.12)) / 21.2;
      const bal = calmo ? 0 : 1;
      const chaves = [
        { p: 0, az: -16, el: 31, fov: 30, ppu: base, x: 0, z: 0, cx: L / 2, cy: A * (retrato ? 0.74 : 0.765) },
        { p: 0.12, az: -8, el: 27, fov: 34, ppu: base * 1.25, x: 0, z: 0, cx: L / 2, cy: A * 0.66 },
        { p: 0.3, az: 38, el: 15, fov: 44, ppu: Math.min(L, A) * 0.17, x: 5, z: 1.8, cx: L / 2, cy: A * 0.66 },
        { p: 0.44, az: 66, el: 24, fov: 40, ppu: Math.min(L, A) * 0.135, x: 3.6, z: 1.4, cx: L / 2, cy: A * 0.62 },
        { p: 0.56, az: 34, el: 48, fov: 30, ppu: base * 1.05, x: 0, z: 0, cx: L / 2, cy: A * 0.55 },
        { p: 0.68, az: 0, el: 36.87, fov: 5, ppu: f.w * 0.0335, x: 0, z: 0, cx: f.x + f.w * 0.4998, cy: f.y + f.h * 0.4818 },
        { p: 1, az: 0, el: 36.87, fov: 5, ppu: f.w * 0.0335, x: 0, z: 0, cx: f.x + f.w * 0.4998, cy: f.y + f.h * 0.4818 },
      ];
      let i = 0; while (i < chaves.length - 2 && p > chaves[i + 1].p) i++;
      const a = chaves[i], b = chaves[i + 1], t = suave(faixa(p, a.p, b.p));
      const k = {}; for (const n in a) k[n] = mix(a[n], b[n], t);
      const vivo = 1 - faixa(p, 0.5, 0.64);
      k.az += (Math.sin(tempo * 0.35) * 5 + ponteiro.sx * 9) * bal * vivo;
      k.el += (Math.sin(tempo * 0.5) * 1.5 - ponteiro.sy * 5) * bal * vivo;
      enquadrar(k);

      // O peão herói sai da base e captura o azul.
      const anda = faixa(p, 0.18, 0.44) * 4; // base → casa 0 → 1 → 2 → 3
      if (anda < 1) {
        const o = lugar('red', 1, -1), d = lugar('red', 1, 0), s = suave(anda);
        heroi.x = mix(o[0], d[0], s); heroi.z = mix(o[1], d[1], s); heroi.y = Math.sin(s * Math.PI) * 2.1;
      } else {
        [heroi.x, heroi.z, heroi.y] = andar(heroi, Math.min(anda - 1, 2.999));
        if (anda >= 4) [heroi.x, heroi.z] = lugar('red', 1, 3), heroi.y = 0;
      }
      const cai = faixa(p, 0.405, 0.53);
      const casa = lugar('red', 1, 3), lar = lugar('blue', 2, -1), c = suave(cai);
      vitima.x = mix(casa[0], lar[0], c); vitima.z = mix(casa[1], lar[1], c);
      vitima.y = Math.sin(Math.pow(cai, 0.6) * Math.PI) * 5; vitima.gira = cai > 0 && cai < 1 ? cai * Math.PI * 4 : 0;

      // Dado: parado ao lado do tabuleiro, some antes do corte para o celular.
      const some = 1 - faixa(p, 0.46, 0.54);
      dado.visible = some > 0.01;
      const lado = retrato ? [10.2, 2.4] : [11, -5.4];
      lancar(dt, lado[0], lado[1], -1.02 + 0.85 * 1, some * (retrato ? 1.05 : 1.25));
      if (p > 0.5 && jogador.passo !== 30 && !jogador.fila) mover(jogador, 30 - jogador.passo);
    }

    function lancar(dt, x, z, chaoY, esc) {
      dado.scale.setScalar(esc);
      let y = 0, q = paraCima[valor];
      dado.quaternion.copy(deLado).multiply(q);
      if (lance) {
        lance.t += dt / 1.15;
        const t = Math.min(1, lance.t);
        y = (1 - quique(t)) * 4.6 + Math.sin(Math.min(1, t * 2.2) * Math.PI) * 1.2;
        const g = new T.Quaternion().setFromAxisAngle(lance.eixo, (1 - t) * (1 - t) * lance.giros);
        dado.quaternion.copy(g.multiply(deLado.clone().multiply(paraCima[lance.n])));
        dado.scale.setScalar(esc * (1 + Math.sin(Math.PI * Math.min(1, t * 1.25)) * 0.6)); // cresce no ar
        x -= (1 - t) * (1 - t) * 3.4; z += (1 - t) * (1 - t) * 1.5;
        if (t >= 1) { const l = lance; lance = null; l.fim?.(l.n); }
      } else if (!calmo) {
        y = Math.abs(Math.sin(tempo * 1.1)) * 0.12;
      }
      dado.position.set(x, chaoY * 1 + (esc - 1) * 0.85 + y, z);
    }

    function mover(p, casas) { p.fila = { t: 0, de: p.passo, casas }; }

    // Cena do teste: só o dado, enorme, caindo no 6 conforme a rolagem.
    const roda = ['red', 'yellow', 'green', 'blue'].map((c) => { const g = peao(c); cena.add(g); return g; });
    function teste(p) {
      const retrato = L < A;
      const ppu = Math.min(L * (retrato ? 0.15 : 0.085), A * (retrato ? 0.1 : 0.13));
      enquadrar({ az: -45 + ponteiro.sx * 10 + p * 26, el: 24 - ponteiro.sy * 5, fov: 34, ppu, x: 0, y: 0.9, z: 0, cx: retrato ? L / 2 : L * 0.73, cy: A * (retrato ? 0.235 : 0.55) });
      const t = calmo ? 1 : faixa(p, 0, 0.5);
      const y = (1 - quique(t)) * 7;
      const s = 1.75;
      dado.visible = true; dado.scale.setScalar(s);
      const g = new T.Quaternion().setFromAxisAngle(eixoLivre, (1 - t) * (1 - t) * 17);
      dado.quaternion.copy(g.multiply(eixo(0, 1, 0, 0.45)));
      dado.position.set(0, -1.02 + 0.85 * s + y, 0);
      const salto = faixa(p, 0.3, 0.72);
      roda.forEach((r, i) => {
        r.visible = true;
        const a = i * Q + 0.8 + p * 1.5, d = retrato ? 2.55 : 3.1;
        const h = Math.max(0, Math.sin((salto * 2.6 - i * 0.2) * Math.PI)) * (salto > 0 && salto < 1 ? 1.1 : 0);
        const e = suave(faixa(p, 0.04 + i * 0.05, 0.24 + i * 0.05));
        r.scale.setScalar(calmo ? 1.35 : 1.35 * e);
        r.position.set(Math.sin(a) * d, -1.02 + h + (calmo ? 0 : Math.abs(Math.sin(tempo * 2.4 + i)) * 0.12), Math.cos(a) * d);
      });
    }

    // Se o aparelho não acompanha, a cena perde nitidez em vez de travar.
    let nitidez = 1, media = 0.016;
    const api = {
      modo: 'hero', progresso: 0, celular: { x: 0, y: 0, w: 1, h: 1 }, pronto: false,
      medir(w, h) {
        if (w === L && h === A) return;
        L = w; A = h;
        gl.setPixelRatio(Math.min(window.devicePixelRatio || 1, leve ? 1.6 : 1.8) * nitidez);
        gl.setSize(w, h, false);
      },
      apontar(x, y) { ponteiro.x = x; ponteiro.y = y; },
      rolar(fim) {
        if (lance || jogador.fila) return false;
        const n = 1 + Math.floor(Math.random() * 6);
        const e = new T.Vector3(Math.random() - 0.5, 0.2, Math.random() - 0.5).normalize();
        lance = { t: 0, n, eixo: e, giros: calmo ? 0 : 15 + Math.random() * 6, fim: (k) => { valor = k; if (jogador.passo + k > 44) jogador.passo = 14; mover(jogador, k); fim?.(k); } };
        if (calmo) lance.t = 1;
        return true;
      },
      aoPisar: null,
      quadro(dt) {
        tempo += dt; if (api.pronto) entrada += dt;
        media += (dt - media) * 0.03;
        if (entrada > 2 && media > 0.027 && nitidez > 0.55) { nitidez *= 0.8; media = 0.016; const w = L, h = A; L = 0; api.medir(w, h); }
        const e = 1 - Math.exp(-dt * 4);
        ponteiro.sx += (ponteiro.x - ponteiro.sx) * e; ponteiro.sy += (ponteiro.y - ponteiro.sy) * e;
        const noHero = api.modo === 'hero';
        mesa.visible = noHero;
        if (noHero) { roda.forEach((r) => (r.visible = false)); hero(api.progresso, dt); } else teste(api.progresso);
        if (noHero) for (const p of pecas) {
          if (p.fila) {
            const f = p.fila, antes = Math.floor(f.t);
            f.t += dt * 4.2;
            if (f.t >= f.casas) { p.passo = f.de + f.casas; p.fila = null; }
            else [p.x, p.z, p.y] = andar(p, f.t, f.de);
            if (Math.floor(f.t) !== antes) api.aoPisar?.();
          }
          if (p === jogador && !p.fila) { [p.x, p.z] = lugar('red', 0, p.passo); p.y = 0; }
          const t = clamp((entrada - 0.25 - p.atraso) / 0.85);
          const cai = calmo ? 0 : (1 - quique(t)) * 9;
          p.g.visible = t > 0;
          p.g.position.set(p.x, p.y + cai, p.z);
          p.g.scale.setScalar(p.esc);
          p.g.rotation.set(p.gira || 0, 0, (p.gira || 0) * 0.6);
        }
        gl.render(cena, cam);
      },
    };
    return api;
  }
  return { criar };
})();
