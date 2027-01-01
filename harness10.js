// Testa a lógica do Fuja da Fofuxa no Node, sem navegador (o 3D fica desligado).
// Uso: node harness10.js (ou 'regras', 'facil', 'normal', 'dificil' para rodar só uma parte)
const fs = require('fs'), vm = require('vm');
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FALHOU ') + msg); if (!cond) fails++; };
const code = fs.readFileSync('fuja-da-fofuxa.html', 'utf8').split('<script>')[1].split('</script>')[0];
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
const NV = n => ({ 'fofuxa.cap': '5', 'fofuxa.nivel': JSON.stringify(n || 'normal') });
const CAP = (A, c) => { A.click({ act: 'menu' }); A.click({ act: 'cap', val: String(c) }); A.click({ act: 'jogar' }); A.run(64); return A.g().S; };
const olha = (g, e) => { const d = Math.hypot(e.x - g.cam.x, e.z - g.cam.z); g.cam.yaw = Math.atan2(e.x - g.cam.x, e.z - g.cam.z); g.cam.pitch = Math.atan2((e.y || 1.4) - g.cam.y, d); };
// anda até um ponto pelo caminho mais curto, como uma pessoa andaria (sem atravessar nada)
function vaiAte(A, x, z, corre) {
  const g = A.g(), a = g.api, P = g.S.P, p = a.caminho(P.x, P.z, x, z, (i, j) => a.alt(i, j) < .6); let t = [x, z]; if (p && p.length) { t = p[0]; if (Math.hypot(t[0] - P.x, t[1] - P.z) < .5 && p[1]) t = p[1]; }
  g.cam.yaw = Math.atan2(t[0] - P.x, t[1] - P.z); g.inp.f = 1; g.inp.run = !!corre; const i = a.ic(P.x + Math.sin(g.cam.yaw) * 1.1), j = a.ic(P.z + Math.cos(g.cam.yaw) * 1.1); if (a.alt(i, j) > .3 && a.alt(i, j) < .6) g.inp.jump = true;
  return !!p;
}
// joga um capítulo inteiro; devolve quantas vezes foi abraçado e o tempo de jogo
function joga(A, c, maxS) {
  CAP(A, c); let mortes = 0, t = 0, esconde = 0;
  while (t < maxS * 1000) {
    const g = A.g(), S = g.S, P = S.P, M = S.M, a = g.api; if (g.phase === 'win') return { ok: true, mortes, t: Math.round(S.tempo) };
    if (g.phase === 'dead') { mortes++; if (mortes > 12) break; A.run(100); A.click({ act: 'denovo' }); A.run(32); t += 132; continue; }
    Object.assign(g.inp, { f: 0, run: false }); if (!S.io && !S.peg) {
      const d = Math.hypot(M.x - P.x, M.z - P.z), cacado = M.on && (M.st === 'caca' || (M.st === 'procura' && d < 9));
      if (P.hid) { esconde -= 32; if (esconde <= 0 && !cacado && d > 7) a.usar(); }
      else if ((c === 1 || c === 2) && cacado && d > 3) { const arm = S.ents.filter(e => e.tipo === 'armario').map(e => ({ e, p: a.caminho(P.x, P.z, e.fx, e.fz) })).filter(q => q.p).sort((x, y) => x.p.length - y.p.length)[0].e; if (Math.hypot(arm.fx - P.x, arm.fz - P.z) < 1.3) { olha(g, arm); if (a.mira() === arm && !a.vePonto(M.x, M.z, P.x, P.z)) { a.usar(); esconde = 3000; } else vaiAte(A, arm.x + (arm.fx - arm.x) * 3, arm.z + (arm.fz - arm.z) * 3, true); } else vaiAte(A, arm.fx, arm.fz, true); }
      else if (c === 3 && !S.sai) { if (d < 6 && M.fr <= 0) olha(g, { x: M.x, z: M.z, y: 1.4 }); else if (S.vez === 'joga') { olha(g, S.pads[S.seq[S.pos]]); A.run(190); t += 190; if (A.g().api.mira() === S.pads[S.seq[S.pos]]) a.usar(); } else olha(g, S.pads[1]); }
      else if (c === 4 && S.fase < 2) { const k = S.prog || 0, al = S.alvos.find(e => e.on); let n = a.TRILHA[Math.min(k + 2, a.TRILHA.length - 1)]; vaiAte(A, a.cc(n[0]) + (n[2] ? 0 : .8), a.cc(n[1]) + (n[2] ? .8 : 0), true); if (al && Math.hypot(al.x - P.x, al.z - P.z) < 9) { const y = g.cam.yaw; olha(g, al); if (a.mira() === al) a.usar(); g.cam.yaw = y; } }
      else if (c === 4 && S.fase === 2) { olha(g, S.bot); if (a.mira() === S.bot) a.usar(); else vaiAte(A, a.cc(34), a.cc(4), true); }
      else if (S.alvo) { const e = S.alvo; olha(g, e); if (a.mira() === e) a.usar(); else if (!vaiAte(A, e.x, e.z, false)) vaiAte(A, a.cc(a.ic(e.x)) - Math.sin(e.yaw || 0) * 0, e.z + 2, false); }
    }
    A.run(32); t += 32;
  }
  const S = A.g().S; return { ok: false, mortes, t: Math.round(S.tempo), onde: S.obj + ' ' + S.P.x.toFixed(1) + ',' + S.P.z.toFixed(1) };
}

const so = process.argv[2], parte = p => !so || so === p;
if (parte('regras')) {
  const A = makeEnv(); A.run(3000); let g = A.g();
  ok(g.phase === 'menu' && /Fuja da Fofuxa/.test(A.els.overlay.innerHTML), 'menu abre e roda');
  ok((A.els.overlay.innerHTML.match(/disabled/g) || []).length === 4, 'no começo só o capítulo 1 está aberto');
  A.click({ act: 'cap', val: '3' }); A.click({ act: 'jogar' }); A.run(64); ok(A.g().S.cap === 0, 'capítulo trancado não abre');
  const B = makeEnv(NV()); B.run(100); const a = B.g().api;
  for (let c = 0; c < 5; c++) {
    const S = CAP(B, c), P = S.P, pode = (i, j) => { const q = a.cel(i, j); return (q >= '1' && q <= '9') || a.alt(i, j) < .6; }; let ruins = [];
    for (const e of S.ents) { const x = e.fx || e.x, z = e.fz || e.z; if (a.caminho(P.x, P.z, x, z, pode)) continue; if (!a.CAPS[c].mapa.some((l, j) => [...l].some((q, i) => q !== '#' && a.caminho(P.x, P.z, a.cc(i), a.cc(j), pode) && Math.hypot(a.cc(i) - x, a.cc(j) - z) < 9 && a.vePonto(a.cc(i), a.cc(j), x, z)))) ruins.push(e.tipo); }
    ok(!ruins.length && a.todos('E').every(e => a.caminho(P.x, P.z, e.x, e.z, pode)), 'capítulo ' + (c + 1) + ': dá para alcançar tudo e a saída ' + ruins);
    const q = a.montar(); ok(q.m.v.length > 1e5 && q.m.v.every(Number.isFinite) && q.L.length > 3, 'capítulo ' + (c + 1) + ': cenário montado (' + Math.round(q.m.v.length / 30) + ' triângulos, ' + q.L.length + ' lâmpadas)');
  }
  // armário: escondido ela não pega; entrar na cara dela não adianta
  let S = CAP(B, 1); S.feitos.add('q0'); Object.assign(S.M, { on: true, fixa: false, st: 'procura', perdeu: 2, x: 7, z: 17 }); const arm = S.ents.find(e => e.tipo === 'armario' && e.x === 3 && e.z === 17); Object.assign(S.P, { hid: arm, x: arm.x, z: arm.z }); S.M.alvo = [arm.fx, arm.fz]; B.run(6000); ok(!S.peg && B.g().phase === 'play', 'escondido no armário, ela passa reto');
  S = CAP(B, 1); const ar2 = S.ents.find(e => e.tipo === 'armario' && e.x === 3 && e.z === 17); Object.assign(S.P, { x: 5, z: 17 }); Object.assign(S.M, { on: true, st: 'caca', anim: 'corre', x: 9, z: 17, perdeu: 3, alvo: [5, 17] }); B.run(32); olha(B.g(), ar2); B.g().api.usar(); B.run(3500); ok(B.g().phase === 'dead', 'entrar no armário na frente dela não adianta');
  S = CAP(B, 1); S.feitos.add('q0'); S.feitos.add('r0'); Object.assign(S.M, { on: true, st: 'caca', x: S.P.x, z: S.P.z - 3, alvo: [S.P.x, S.P.z] }); B.run(4500); ok(B.g().phase === 'dead', 'ela alcança quem fica parado'); B.click({ act: 'denovo' }); B.run(64); ok(B.g().S.feitos.size === 2 && B.g().S.pecas.filter(e => e.on).length === 1, 'tentar de novo mantém as peças já achadas');
  // estátua: olhando ela não anda; de costas ela vem
  S = CAP(B, 3); B.run(4600); g = B.g(); g.cam.yaw = Math.atan2(S.M.x - S.P.x, S.M.z - S.P.z); const z0 = S.M.z; B.run(200); const z1 = S.M.z; B.run(2000); ok(S.M.on && Math.abs(S.M.z - z1) < .01, 'sala de música: olhando para ela, ela congela'); g.cam.yaw += Math.PI; B.run(2500); ok(S.M.z < z1 - 1.5, 'de costas, ela se aproxima');
  // teclado: anda, pausa e volta
  S = CAP(B, 0); const pz = S.P.z; B.key('KeyW'); B.run(800); B.key('KeyW', true); ok(S.P.z < pz - 1.5, 'W anda para a frente'); B.key('Escape'); const t0 = S.t; B.run(500); ok(B.g().phase === 'paused' && S.t === t0, 'Esc pausa'); B.key('Enter'); ok(B.g().phase === 'play', 'Enter continua');
  S = CAP(B, 4); for (let k = 0; k < 200 && S.fase === 0; k++) { vaiAte(B, S.P.x, S.P.z - 4, true); B.run(32); } B.g().inp.f = 0; B.run(7000); ok(B.g().phase === 'dead', 'na fuga, quem para é pego');
  const C = makeEnv(); C.run(100); const r = joga(C, 0, 200); ok(r.ok && C.ls['fofuxa.cap'] === '1', 'vencer o capítulo 1 abre o 2'); C.run(1000); C.click({ act: 'proximo' }); C.run(64); ok(C.g().S.cap === 1, 'botão do próximo capítulo');
}
for (const n of ['facil', 'normal', 'dificil']) if (parte(n)) for (let c = 0; c < 5; c++) {
  const rs = [1, 2, 3].map(k => joga(makeEnv(NV(n), k * 7919), c, 700)); ok(rs.every(r => r.ok), n + ', capítulo ' + (c + 1) + ': dá para vencer (' + rs.map(r => r.t + ' s, ' + r.mortes + ' abraços' + (r.ok ? '' : ' PAROU em ' + r.onde)).join('; ') + ')');
}
console.log(fails ? fails + ' falha(s)' : 'tudo certo'); process.exit(fails ? 1 : 0);
