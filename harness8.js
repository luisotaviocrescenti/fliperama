// Testa os três jogos de montar e cuidar (Jardim Maluco, Fábrica de Doces e Caçador de Vagalumes) no Node, sem navegador.
// Uso: node harness8.js
const fs = require('fs'), vm = require('vm');
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FALHOU ') + msg); if (!cond) fails++; };

function makeEnv(file, preset) {
  const code = fs.readFileSync(file, 'utf8').split('<script>')[1].split('</script>')[0];
  const listeners = {};
  const on = key => (type, fn) => { (listeners[key + ':' + type] ||= []).push(fn); };
  const grad = { addColorStop() {} };
  const ctx = new Proxy({ createLinearGradient: () => grad, createRadialGradient: () => grad }, { get: (t, k) => k in t ? t[k] : () => {}, set: (t, k, v) => { t[k] = v; return true; } });
  const els = {};
  const el = id => ({ id, style: {}, width: 720, height: 1280, getContext: () => ctx, addEventListener: on(id), focus() {}, setPointerCapture() {},
    getBoundingClientRect: () => ({ left: 0, top: 0, width: 360, height: 640 }) });
  const T = { now: 0 }, ls = Object.assign({}, preset);
  const G = {
    document: { getElementById: id => (els[id] ||= el(id)), createElement: () => el('off') },
    matchMedia: () => ({ matches: false, addEventListener() {} }),
    localStorage: { getItem: k => (k in ls ? ls[k] : null), setItem: (k, v) => { ls[k] = String(v); } },
    performance: { now: () => T.now }, requestAnimationFrame: cb => { T.raf = cb; }, ResizeObserver: class { observe() {} },
    addEventListener: on('win'), Math, JSON, Object, Array, Set, String, Number, Infinity, console,
    claude: { hot: { snapshot: fn => { T.snap = fn; } } }
  };
  G.window = G;
  vm.createContext(G); vm.runInContext(code, G);
  const fire = (k, e) => (listeners[k] || []).forEach(fn => fn(e));
  const env = {
    ls, st: () => T.snap().st, G: () => T.snap().G,
    tap: (x = 180, y = 320) => fire('stage:pointerdown', { clientX: x, clientY: y, pointerId: 1, preventDefault() {} }),
    key: code => fire('win:keydown', { code, repeat: false, target: { closest: () => null }, preventDefault() {} }),
    run: ms => { for (let t = 0; t < ms; t += 16) { T.now += 16; T.raf(T.now); } },
    cell: (c, r) => env.tap(c * 45 + 22, 78 + r * 45 + 22),
    card: i => { const n = env.G().T.length, cw = (360 - 16 - 72 - 6 * n) / n; env.tap(8 + i * (cw + 6) + cw / 2, 584); },
    wave: () => env.tap(316, 584),
    // casas livres encostadas no caminho
    spots: () => { const s = env.st(), out = []; for (let c = 0; c < 8; c++) for (let r = 0; r < 10; r++) if (s.grid[c + r * 8] === null) { let n = 0; for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) if (c + a >= 0 && c + a < 8 && s.grid[c + a + (r + b) * 8] === 'path') n++; if (n) out.push([c, r, n]); } return out.sort((a, b) => b[2] - a[2]); }
  };
  return env;
}

// partida jogada por um robô simples: compra perto do caminho e melhora o que já tem
function autoplay(file, maxWave) {
  const A = makeEnv(file); A.run(100); A.tap(); A.run(50);
  let k = 0;
  while (!A.st().dead && A.st().wave < maxWave && k++ < 20000) {
    const s = A.st(), G = A.G(), sp = A.spots();
    const i = s.towers.length % G.T.length;
    if (sp.length && s.coins >= G.T[i].cost) { const o = sp[0]; A.cell(o[0], o[1]); A.card(i); }
    else if (s.towers.length >= 6 && s.coins > 120) { const tw = s.towers.find(t => t.lv < 3); if (tw) { A.cell(tw.c, tw.r); A.tap(180, 584); A.cell(tw.c, tw.r); } }
    if (!s.waveOn) A.wave();
    A.run(500);
  }
  return A.st();
}

for (const [file, name, key] of [['jardim-maluco.html', 'Jardim', 'jardim.best'], ['fabrica-de-doces.html', 'Fábrica', 'fabrica.best'], ['cacador-de-vagalumes.html', 'Vagalumes', 'vaga.best']]) {
  const A = makeEnv(file);
  A.run(60000);
  ok(A.st().mode === 'menu' && A.st().towers.length > 0, name + ': menu joga sozinho 60 s sem erro (' + A.st().towers.length + ' torres, onda ' + A.st().wave + ')');
  A.tap(); A.run(50);
  let s = A.st(); const G = A.G();
  ok(s.mode === 'play' && !s.auto && s.coins === G.coins && s.towers.length === 0, name + ': um toque no menu começa com ' + G.coins + ' moedas');
  const [c, r] = A.spots()[0];
  A.cell(c, r); ok(A.st().spot && A.st().spot.c === c, name + ': tocar na grama marca o lugar');
  A.card(0); s = A.st();
  ok(s.towers.length === 1 && s.coins === G.coins - G.T[0].cost, name + ': escolher o cartão monta ' + G.T[0].name + ' ali');
  A.cell(c, r); ok(A.st().sel === s.towers[0], name + ': tocar na torre seleciona');
  const before = A.st().coins; A.tap(180, 584); s = A.st();
  ok(s.towers[0].lv === 2 && s.coins < before, name + ': Melhorar sobe para o nível 2');
  A.tap(64 + 2 * (93 + 6) - 64 + 46, 584); s = A.st();
  ok(s.towers.length === 0 && s.coins > 0, name + ': Vender devolve moedas');
  // dinheiro curto: não monta
  s.coins = 5; const [c2, r2] = A.spots()[0]; A.cell(c2, r2); A.card(0);
  ok(A.st().towers.length === 0 && A.st().pops.some(p => /Faltam/.test(p.txt)), name + ': sem moedas não monta e avisa');
  s.coins = 500;
  A.spots().slice(0, 6).forEach((o, j) => { A.cell(o[0], o[1]); A.card(j % G.T.length); });
  A.wave(); s = A.st();
  ok(s.waveOn && s.wave === 1, name + ': o botão chama a onda 1');
  A.run(4000);
  ok(A.st().ents.length > 0, name + ': a onda solta ' + A.st().ents.length + ' no caminho');
  A.wave(); ok(A.st().speed === 2, name + ': durante a onda o botão acelera');
  const sc0 = A.st().score; for (let t = 0; t < 120 && A.st().waveOn; t++) A.run(1000); s = A.st();
  ok(s.score > sc0 && !s.waveOn && s.wave === 1, name + ': a onda 1 termina com pontos (' + s.score + ') e ' + s.lives + ' vidas');
  s.lives = 0; A.run(50); s = A.st();
  ok(s.dead && +A.ls[key] === s.score, name + ': sem vidas acaba e salva o recorde em ' + key + ' (' + A.ls[key] + ')');
  A.run(1000); A.tap(); A.run(50);
  ok(!A.st().dead && A.st().wave === 0, name + ': tocar depois do fim recomeça');
  const P = autoplay(file, +process.env.ONDAS || 15);
  ok(P.wave >= 5, name + ': um robô simples chega à onda ' + P.wave + (P.dead ? ' (perdeu)' : '') + ' com ' + P.score + ' pontos');
}

// ---------- regras de cada jogo ----------
{
  const A = makeEnv('fabrica-de-doces.html'); A.run(50); A.tap(); A.run(50);
  const s = A.st(); s.coins = 0; A.wave(); A.run(200);
  const e = s.ents[0]; e.prog = [e.need, e.need, e.need, e.need]; e.d = 10000; A.run(32);
  ok(s.combo === 1 && s.score >= 20, 'Fábrica: doce com as 4 etapas é perfeito e começa o combo');
  A.run(3000); const l0 = s.lives, e2 = s.ents[0]; e2.d = 10000; A.run(32);
  ok(s.lives === l0 - 1 && s.combo === 0, 'Fábrica: caixa vazia tira uma estrela do chefe e zera o combo');
  A.run(1500); const e3 = s.ents[0]; e3.prog = [0, 0, 0, 0];
  const G = A.G(); s.coins = 500;
  const [c, r] = A.spots()[0]; A.cell(c, r); A.card(2); const emb = s.towers[0];
  e3.d = 0; Object.assign(e3, {}); A.run(16); e3.x = emb.x; e3.y = emb.y; e3.prog = [0, 0, 0, 0]; emb.cd = 0;
  G.T[2].act.call(G.T[2], s, emb, .016);
  ok(e3.prog[2] === 0, 'Fábrica: o embrulho só trabalha depois de pintar e rechear');
}
{
  const A = makeEnv('jardim-maluco.html'); A.run(50); A.tap(); A.run(50);
  const s = A.st(); s.coins = 0; A.wave(); A.run(300);
  const e = s.ents[0]; e.d = 100000; A.run(32);
  ok(s.lives === 14, 'Jardim: bichinho que sai triste tira um coração');
}
{
  const A = makeEnv('cacador-de-vagalumes.html'); A.run(50); A.tap(); A.run(50);
  const s = A.st(), G = A.G(); s.coins = 500;
  const [c, r] = A.spots()[0]; A.cell(c, r); A.card(0); const pot = s.towers[0];
  A.wave(); A.run(300); const e = s.ents[0], c0 = s.coins;
  for (let i = 0; i < 200 && !e.gone; i++) { e.d = 0; e.slowT = 1; e.slowK = 0; A.run(16); e.x = pot.x; e.y = pot.y; G.T[0].act.call(G.T[0], s, pot, .05); }
  ok(e.gone && s.coins > c0 && pot.n === 1, 'Vagalumes: o pote pega o vagalume que fica perto');
}

console.log(fails ? fails + ' teste(s) falharam' : 'tudo certo');
process.exitCode = fails ? 1 : 0;
