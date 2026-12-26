// Testa a lógica do Suba pelos Trem no Node, sem navegador (o 3D fica desligado).
// Uso: node harness8.js
const fs = require('fs'), vm = require('vm');
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FALHOU ') + msg); if (!cond) fails++; };
const code = fs.readFileSync('suba-pelos-trem.html', 'utf8').split('<script>')[1].split('</script>')[0];

function makeEnv(preset, seed) {
  const listeners = {}, on = key => (type, fn) => { (listeners[key + ':' + type] ||= []).push(fn); };
  const ctx = new Proxy({}, { get: (t, k) => k in t ? t[k] : () => {}, set: (t, k, v) => { t[k] = v; return true; } });
  const els = {}, el = id => ({ width: 720, height: 1280, getContext: t => t === '2d' ? ctx : null, addEventListener: on(id), focus() {}, setPointerCapture() {}, getBoundingClientRect: () => ({ left: 0, top: 0, width: 360, height: 640 }) });
  const T = { now: 0 }, ls = Object.assign({}, preset);
  let r = seed || 1; const M = Object.create(Math); M.random = () => { r = (r * 16807) % 2147483647; return r / 2147483647; };
  const G = {
    document: { getElementById: id => (els[id] ||= el(id)), addEventListener: on('doc'), hidden: false },
    matchMedia: () => ({ matches: false, addEventListener() {} }),
    localStorage: { getItem: k => (k in ls ? ls[k] : null), setItem: (k, v) => { ls[k] = String(v); } },
    performance: { now: () => T.now }, requestAnimationFrame: cb => { T.raf = cb; }, ResizeObserver: class { observe() {} },
    addEventListener: on('win'), Math: M, console, claude: { hot: { snapshot: fn => { T.snap = fn; } } }
  };
  G.window = G; vm.createContext(G); vm.runInContext(code, G);
  const fire = (k, e) => (listeners[k] || []).forEach(fn => fn(e));
  const A = {
    ls, st: () => T.snap().st,
    key: c => fire('win:keydown', { code: c, repeat: false, target: { closest: () => null }, preventDefault() {} }),
    pointer: (t, x, y) => fire('stage:pointer' + t, { clientX: x, clientY: y, pointerId: 1, preventDefault() {} }),
    blur: () => fire('win:blur', {}),
    run: ms => { for (let t = 0; t < ms; t += 16) { T.now += 16; T.raf(T.now); } },
    // joga pelo caminho que o gerador planejou
    pilot(maxD, maxMs) {
      const done = new Set();
      for (let t = 0; t < maxMs && !A.st().dead && A.st().d < maxD; t += 16) {
        const s = A.st();
        for (const p of s.plan) if (!done.has(p) && s.d >= p.z) {
          done.add(p);
          if (p.act === 'j') A.key('ArrowUp'); else if (p.act === 'r') A.key('ArrowDown');
          else for (let k = 0; k < Math.abs(p.lane - s.lane); k++) A.key(p.lane < s.lane ? 'ArrowLeft' : 'ArrowRight');
        }
        A.run(1);
      }
      return A.st();
    }
  };
  return A;
}
const VET = { 'trem.tutor': '1' };
// põe a partida num trecho vazio, só com o que o teste quer
const clean = A => { A.key('Enter'); A.run(16); const s = A.st(); s.trains = []; s.blocks = []; s.coins = []; s.pows = []; s.plan = []; s.g.z = 1e6; s.copIn = 0; return s; };
const trem = (lane, z, cars, o) => Object.assign({ lane, z, cars, len: cars * 10 + (o && o.ramp ? 7 : 0), col: 0, kind: 0 }, o);

{
  const A = makeEnv(); A.run(20000);
  ok(A.st().mode === 'menu', 'menu roda 20 s sem erro');
  A.key('ArrowRight'); ok(A.ls['trem.visual'] !== '1', 'personagem trancado não é escolhido sem moedas');
  A.key('Enter'); const s = A.pilot(400, 60000);
  ok(!s.dead && s.cop === 0 && s.d >= 400, 'primeira partida: dá para passar pelo tutorial (' + Math.floor(s.d) + ' m)');
  ok(A.ls['trem.tutor'] === '1' && s.hops > 0, 'o tutorial acaba com um pulo de trem em trem e não volta');
}
{
  let ruins = [], hops = 0;
  for (let k = 1; k <= 40; k++) { const A = makeEnv(VET, k * 7919); A.key('Enter'); const s = A.pilot(4000, 400000); hops += s.hops; if (s.dead || s.d < 4000) ruins.push(k + ': ' + s.msg + ' em ' + Math.floor(s.d) + ' m'); }
  ok(!ruins.length, '40 pistas sorteadas: sempre existe caminho até 4000 m (' + hops + ' pulos de trem em trem) ' + ruins.slice(0, 8).join('; '));
}
{
  const A = makeEnv(VET); const s = clean(A); s.trains.push(trem(1, 20, 2)); A.run(3600);
  ok(s.dead && s.msg === 'Bateu no trem!', 'bater de frente no trem termina a partida');
  ok(+A.ls['trem.best'] === s.score && s.score > 0, 'recorde salvo em trem.best (' + s.score + ')');
  A.key('Space'); A.run(16); ok(!A.st().dead && A.st().d < 1, 'depois do fim, Espaço começa de novo');
}
{
  const A = makeEnv(VET); const s = clean(A); s.trains.push(trem(1, 30, 2, { ramp: 1 }), trem(1, 60, 2));
  while (s.d < 53.2 && !s.dead) A.run(1);
  ok(s.ground && Math.abs(s.y - 2.9) < .01, 'a rampa leva ao teto do trem');
  A.key('ArrowUp'); A.run(1000); ok(!s.dead && s.y > 2.8 && s.hops === 1 && s.bonus >= 20, 'pular para o próximo trem conta e dá pontos');
}
{
  const A = makeEnv(VET); const s = clean(A); s.trains.push(trem(0, 5, 6)); A.run(1000); A.key('ArrowLeft'); A.run(500);
  ok(!s.dead && s.lane === 1 && s.cop > 0, 'raspar na lateral devolve para o trilho e chama o guarda');
  A.key('ArrowLeft'); A.run(700); ok(s.dead && s.msg === 'O guarda te pegou!', 'bater de novo com o guarda perto: ele pega');
}
{
  const A = makeEnv(VET); const s = clean(A);
  s.blocks.push({ lane: 1, x: 0, z: 20, type: 'low', base: 0, hit: 0 }, { lane: 1, x: 0, z: 50, type: 'high', base: 0, hit: 0 });
  while (s.d < 15.8) A.run(1); A.key('ArrowUp'); while (s.d < 47) A.run(1); A.key('ArrowDown'); while (s.d < 60) A.run(1);
  ok(s.cop === 0, 'pular a barreira baixa e rolar embaixo da alta');
  s.blocks.push({ lane: 1, x: 0, z: 70, type: 'low', base: 0, hit: 0 }); while (s.d < 72) A.run(1);
  ok(s.cop > 0 && !s.dead, 'tropeçar na barreira só chama o guarda'); A.run(8000); ok(s.cop === 0 && !s.dead, 'sem bater de novo, o guarda desiste');
}
{
  const A = makeEnv(VET); const s = clean(A); s.escudo = true; s.trains.push(trem(1, 20, 3)); A.run(2400);
  ok(!s.dead && !s.escudo && s.y > 2.8, 'o escudo salva da batida e joga para o teto');
}
{
  const A = makeEnv(VET); const s = clean(A); s.trains.push(trem(1, 60, 1, { mov: true })); A.run(6500);
  ok(s.dead && Math.abs(s.d - 60) < 2, 'trem que vem de frente chega na hora certa');
}
{
  const A = makeEnv(Object.assign({ 'trem.moedas': '99' }, VET)); const s = clean(A); s.coins.push({ x: 0, y: .7, z: 10 }); A.run(1500);
  ok(s.got === 1 && s.pops.length + 1 > 0, 'moeda pega'); s.trains.push(trem(1, s.d + 5, 1)); A.run(2500);
  ok(A.ls['trem.moedas'] === '100', 'total de moedas guardado'); A.key('ArrowLeft'); A.run(16); A.key('ArrowRight');
  ok(A.st().mode === 'menu' && A.ls['trem.visual'] === '1', 'com 100 moedas dá para escolher a Lia');
}
{
  const A = makeEnv(VET); const s = clean(A); const sw = (x, y) => { A.pointer('down', 180, 320); A.pointer('move', 180 + x, 320 + y); A.pointer('up', 180 + x, 320 + y); A.run(16); };
  sw(-60, 5); const l = s.lane; sw(60, 5); sw(0, 60); const r = s.roll > 0; A.run(800); sw(4, -60); A.run(50);
  ok(l === 0 && s.lane === 1 && r && s.y > 0, 'deslizar o dedo: lados, rolar e pular');
  A.blur(); const d = s.d; A.run(500); ok(s.paused && s.d === d, 'sair da janela pausa'); A.pointer('down', 180, 342); A.run(100); ok(!s.paused && s.d > d, 'Continuar volta ao jogo');
}
console.log(fails ? fails + ' falha(s)' : 'tudo certo');
process.exit(fails ? 1 : 0);
