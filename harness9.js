// Testa a lógica do Tiro-Bala no Node, sem navegador (o 3D fica desligado).
// Uso: node harness9.js (ou 'regras', 'normal', 'facil', 'dificil' para rodar só uma parte)
const fs = require('fs'), vm = require('vm');
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FALHOU ') + msg); if (!cond) fails++; };
const code = fs.readFileSync('tiro-bala.html', 'utf8').split('<script>')[1].split('</script>')[0];
function makeEnv(preset, seed) {
  const listeners = {}, on = key => (type, fn) => { (listeners[key + ':' + type] ||= []).push(fn); };
  const ctx = new Proxy({ measureText: s => ({ width: String(s).length * 7 }), createRadialGradient: () => ({ addColorStop() {} }), createImageData: (w, h) => ({ data: new Uint8Array(w * h * 4) }) }, { get: (t, k) => k in t ? t[k] : () => {}, set: (t, k, v) => { t[k] = v; return true; } });
  const els = {}, el = id => ({ width: 0, height: 0, clientWidth: 1000, clientHeight: 562, style: {}, hidden: false, className: '', innerHTML: '', getContext: t => t === '2d' ? ctx : null, addEventListener: on(id), focus() {}, contains: () => false, querySelector: () => null, querySelectorAll: () => [], getBoundingClientRect: () => ({ left: 0, top: 0, width: 1000, height: 562 }) });
  const T = { now: 0 }, ls = Object.assign({}, preset);
  let r = seed || 1; const M = Object.create(Math); M.random = () => { r = (r * 16807) % 2147483647; return r / 2147483647; };
  const G = {
    document: { getElementById: id => (els[id] ||= el(id)), createElement: () => el('x'), addEventListener: on('doc'), hidden: false },
    matchMedia: () => ({ matches: false, addEventListener() {} }), innerWidth: 1280, innerHeight: 800, devicePixelRatio: 1,
    localStorage: { getItem: k => (k in ls ? ls[k] : null), setItem: (k, v) => { ls[k] = String(v); } },
    performance: { now: () => T.now }, requestAnimationFrame: cb => { T.raf = cb; }, ResizeObserver: class { observe() {} },
    addEventListener: on('win'), Math: M, console, claude: { hot: { snapshot: fn => { T.snap = fn; } } }
  };
  G.window = G; vm.createContext(G); vm.runInContext(code, G);
  const fire = (k, e) => (listeners[k] || []).forEach(fn => fn(e));
  return {
    ls, els, g: () => T.snap(), click: d => fire('overlay:click', { target: { closest: () => ({ dataset: d }) } }),
    key: (c, up) => fire(up ? 'win:keyup' : 'win:keydown', { code: c, repeat: false, target: { closest: () => null }, preventDefault() {} }),
    mouse: (t, b) => fire(t === 'down' ? 'stage:pointerdown' : 'win:pointerup', { pointerType: 'mouse', button: b || 0, preventDefault() {} }),
    run: ms => { for (let t = 0; t < ms; t += 32) { T.now += 32; T.raf(T.now); } }
  };
}
// põe a pessoa no chão num lugar aberto, sozinha com quem o teste quiser
function arena(A) {
  A.click({ act: 'jogar' }); A.run(100); const g = A.g(), S = g.S, P = S.P; S.zona.t = 1e6; S.itens.length = 0;
  for (const b of S.all) if (!b.eu) { b.st = 'baleia'; b.jt = 1e9; }
  let x = 0, z = 0; for (let k = 0; k < 4000; k++) { x = -200 + (k * 37) % 400; z = -200 + (k * 91) % 400; const h = g.api.terr(x, z); let livre = h > 3; for (let a = -12; a <= 12 && livre; a += 2) for (let b = -4; b <= 16; b += 2) if (Math.abs(g.api.terr(x + a, z + b) - h) > .8 || g.api.TREES.some(t => Math.hypot(t.x - x - a, t.z - z - b) < 2.5) || g.api.HOUSES.some(q => Math.hypot(q.x - x - a, q.z - z - b) < 9)) { livre = false; break; } if (livre) break; }
  Object.assign(P, { x, z, y: g.api.terr(x, z), st: 'chao', ground: true, vx: 0, vz: 0, vy: 0, pousou: -99 }); g.cam.yaw = 0; g.cam.pitch = 0; P.x = x = Math.floor(x / 4) * 4 + 1.6; return { g, S, P, x, z };
}

const so = process.argv[2], parte = p => !so || so === p;
if (parte('regras')) {
  const A = makeEnv(); A.run(3000); const g = A.g();
  ok(g.phase === 'menu' && /Tiro-Bala/.test(A.els.overlay.innerHTML), 'menu abre e roda');
  A.click({ act: 'jogar' }); const S = A.g().S; ok(S.all.length === 100 && S.vivos === 100, 'você e mais 99 na baleia');
  ok(new Set(S.all.map(a => a.nome)).size === 100, 'todo mundo com nome diferente');
  A.run(8000); A.key('Space'); A.run(16); A.key('Space', true); ok(S.P.st === 'queda', 'Espaço pula da baleia');
  A.run(25000); ok(S.P.st === 'chao' && S.P.hp === 100, 'pousa sem se machucar');
}
if (parte('regras')) {
  const A = makeEnv(null, 5), { g, S, P } = arena(A), b = S.all[1];
  const x0 = P.x, z0 = P.z; A.key('KeyW'); A.run(1000); A.key('KeyW', true); ok(P.z - z0 > 4 && Math.abs(P.x - x0) < .5, 'W anda para a frente (' + (P.z - z0).toFixed(1) + ' m)'); P.z = z0; P.x = x0; A.run(400);
  A.key('Space'); A.run(200); ok(P.y > g.api.terr(P.x, P.z) + .5, 'pular'); A.key('Space', true); A.run(1200);
  P.slots[1] = { t: 4, r: 0, m: 30 }; A.key('Digit2'); A.run(300); ok(P.w.t === 4, 'tecla 2 troca de arma');
  const ponto = () => { Object.assign(b, { x: P.x + .62, z: P.z + 12, st: 'chao', w: { t: 0, r: 0, m: 0 }, ground: true, vx: 0, vz: 0, think: 1e9, hp: 100, sh: 0, alvo: null, obras: 0 }); b.y = g.api.terr(b.x, b.z); g.cam.yaw = 0; g.cam.pitch = Math.atan2(b.y + 1 - P.y - 1.62, 15.3); }; ponto();
  A.run(32); A.mouse('down'); A.run(160); A.mouse('up'); ok(b.hp < 100 && P.w.m < 30, 'atirar acerta quem está na mira (vida ' + b.hp + ')');
  ponto(); ok(g.api.construir(P, 'parede', 0), 'levanta parede'); const m0 = P.madeira; ponto(); const n = S.obras.length; P.bloom = 0; A.mouse('down'); A.run(200); A.mouse('up'); ok(m0 === 30 && b.hp === 100 && n === 1 && S.obras[0].hp < 150, 'a parede gasta madeira e segura os tiros');
  while (S.obras.length) { S.obras[0].hp = 1; P.w.m = 30; A.mouse('down'); A.run(200); A.mouse('up'); } A.run(300);
  b.z = P.z + 200; P.x = Math.floor(P.x / 4) * 4 + 2; P.z = Math.floor(P.z / 4) * 4 + 2.5; P.y = g.api.terr(P.x, P.z); const y0 = P.y; g.cam.yaw = 0; ok(g.api.construir(P, 'rampa', 0), 'levanta rampa'); A.key('KeyW'); A.run(650); A.key('KeyW', true); ok(P.y > y0 + 1.4, 'sobe na rampa (' + (P.y - y0).toFixed(1) + ' m)');
  ponto(); const v = S.vivos; b.hp = 1; g.api.ferir(b, 50, P); A.run(50); ok(!b.vivo && S.vivos === v - 1 && S.elim === 1 && S.itens.length > 1, 'eliminar conta e deixa as coisas no chão');
  P.w.m = 3; P.balas = 50; A.key('KeyR'); A.run(2400); ok(P.w.m === 30 && P.balas === 23, 'recarregar'); P.hp = 30; P.kit = 1; A.key('KeyH'); A.run(2500); ok(P.hp >= 90 && P.kit === 0, 'curar');
  A.key('Escape'); const t = S.t; A.run(500); ok(A.g().phase === 'paused' && S.t === t, 'Esc pausa'); A.click({ act: 'voltar' }); ok(A.g().phase === 'play', 'Continuar volta');
  S.zona.i = 2; S.zona.r = 5; S.zona.x = 0; S.zona.z = P.z + 300; const h = P.hp; A.run(2100); ok(P.hp < h, 'a tempestade tira vida');
  for (const q of S.all) if (!q.eu && q.vivo) g.api.eliminar(q, P); A.run(3000); ok(A.g().phase === 'win' && S.lugar === 1 && A.ls['tiro.vitorias'] === '1' && /Vitória/.test(A.els.overlay.innerHTML), 'sobrou só você: vitória guardada');
}
if (parte('regras')) {
  const A = makeEnv(null, 9), g = A.g(); let ruins = 0; for (const h of g.api.HOUSES) { A.click({ act: 'jogar' }); const { S, api } = A.g(), P = S.P; S.itens.length = 0; Object.assign(P, { x: h.out.x, z: h.out.z, y: api.terr(h.out.x, h.out.z), st: 'chao', ground: true, pousou: -99 }); A.g().cam.yaw = Math.atan2(h.inn.x - h.out.x, h.inn.z - h.out.z); for (const b of S.all) if (!b.eu) { b.st = 'baleia'; b.jt = 1e9; } A.key('KeyW'); A.run(700); A.key('KeyW', true); const c = S.baus.find(q => q.h === h); if (Math.hypot(P.x - h.x, P.z - h.z) > 5 || !c) { ruins++; console.log('     porta ruim', h.x, h.z, h.k, P.x.toFixed(1), P.z.toFixed(1), P.y.toFixed(1), h.y.toFixed(1)); } }
  ok(!ruins, 'dá para entrar pela porta das ' + g.api.HOUSES.length + ' casas (ruins: ' + ruins + ')');
}
// partidas inteiras só com os 99: gente cai aos poucos, ninguém trava e sobra no máximo 1
for (const [seed, nivel] of [[11, 'normal'], [23, 'facil'], [47, 'dificil']]) {
  if (!parte(nivel)) continue;
  const A = makeEnv({ 'tiro.nivel': JSON.stringify(nivel) }, seed); A.click({ act: 'jogar' }); const S = A.g().S, P = S.P, curva = []; let nan = false;
  for (let k = 0; k < 56 && A.g().phase !== 'win'; k++) { P.hp = 100; P.st = 'baleia'; for (let i = 0; i < 10; i++) { if (S.t > 22) { P.st = 'x'; } A.run(1000); if (A.g().phase !== 'play' && A.g().phase !== 'win') break; P.hp = 100; } curva.push(S.vivos); if (S.all.some(a => a.vivo && !(a.x + a.y + a.z < 1e6))) nan = true; }
  const arm = S.all.filter(a => a.w && a.w.t).length; console.log('     ' + nivel + ' vivos a cada 10 s: ' + curva.join(' '));
  ok(!nan && S.vivos <= 2 && arm > 70, nivel + ': partida termina (' + Math.round(S.t) + ' s, ' + arm + ' acharam arma)');
}
console.log(fails ? fails + ' falha(s)' : 'tudo certo'); process.exit(fails ? 1 : 0);
