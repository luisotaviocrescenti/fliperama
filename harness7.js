// Testa a lógica dos três joguinhos de um toque (Torre Bamba, Pulo do Sapo e Bolinha Gulosa) no Node, sem navegador.
// Uso: node harness7.js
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
    document: { getElementById: id => (els[id] ||= el(id)) },
    matchMedia: () => ({ matches: false, addEventListener() {} }),
    localStorage: { getItem: k => (k in ls ? ls[k] : null), setItem: (k, v) => { ls[k] = String(v); } },
    performance: { now: () => T.now }, requestAnimationFrame: cb => { T.raf = cb; }, ResizeObserver: class { observe() {} },
    addEventListener: on('win'), Math, JSON, Object, Array, Set, String, Number, Infinity, console,
    claude: { hot: { snapshot: fn => { T.snap = fn; } } }
  };
  G.window = G;
  vm.createContext(G); vm.runInContext(code, G);
  const fire = (k, e) => (listeners[k] || []).forEach(fn => fn(e));
  return {
    ls, st: () => T.snap().st,
    tap: (x = 180, y = 320) => { const e = { clientX: x, clientY: y, pointerId: 1, pointerType: 'mouse', buttons: 1, preventDefault() {} }; fire('stage:pointerdown', e); fire('stage:pointerup', e); },
    key: (code, up) => fire(up ? 'win:keyup' : 'win:keydown', { code, repeat: false, target: { closest: () => null }, preventDefault() {} }),
    run: ms => { for (let t = 0; t < ms; t += 16) { T.now += 16; T.raf(T.now); } }
  };
}

// ---------- Torre Bamba ----------
{
  const A = makeEnv('torre-bamba.html');
  A.run(30000);
  ok(A.st().mode === 'menu', 'Torre: menu joga sozinho 30 s sem erro (' + A.st().n + ' andares na demonstração)');
  A.tap(); A.run(100);
  let s = A.st();
  ok(s.mode === 'play' && !s.auto, 'Torre: um toque no menu começa a partida');
  ok(s.score === 0 && !s.dead, 'Torre: o toque que começa a partida não solta bloco');
  // solta em cheio: o bloco fica alinhado com o de baixo
  const perfect = () => { s = A.st(); s.ph = 0; s.cur[s.axis] = s.blocks[s.blocks.length - 1][s.axis]; A.tap(); };
  perfect(); perfect(); perfect();
  s = A.st();
  ok(s.score === 3 && s.combo === 3 && s.cur.w === 150 && s.cur.d === 150, 'Torre: três acertos em cheio dão 3 andares e combo 3 sem cortar nada');
  // solta torto: corta o pedaço de fora
  s.ph = Math.asin(40 / 215 * Math.PI / 2) ; A.run(16); s = A.st();
  const before = s.cur[s.axis === 'x' ? 'w' : 'd'];
  A.tap(); s = A.st();
  const top = s.blocks[s.blocks.length - 1], L = s.axis === 'x' ? 'd' : 'w';
  ok(s.score === 4 && top[s.axis === 'x' ? 'd' : 'w'] < before && s.debris.length > 0, 'Torre: soltar torto corta o bloco e o pedaço cai');
  // solta totalmente fora: fim de jogo e recorde salvo
  s = A.st(); s.ph = Math.PI / 2; A.run(16); A.tap(); s = A.st();
  ok(s.dead && s.msg === 'Caiu tudo!', 'Torre: soltar longe da torre termina a partida');
  ok(A.ls['torre.best'] === '4', 'Torre: recorde salvo em torre.best (' + A.ls['torre.best'] + ')');
  A.run(1000); A.tap(); A.run(50);
  ok(!A.st().dead && A.st().score === 0, 'Torre: tocar depois do fim recomeça');
}

// ---------- Pulo do Sapo ----------
{
  const A = makeEnv('pulo-do-sapo.html');
  A.run(30000);
  ok(A.st().mode === 'menu', 'Sapo: menu joga sozinho 30 s sem erro (fileira ' + A.st().fl.row + ' na demonstração)');
  A.tap(180, 600); A.run(16);
  let s = A.st();
  ok(s.mode === 'play' && s.fl.j > 0, 'Sapo: um toque no menu começa e já pula');
  // põe uma folha com moeda bem embaixo do sapo na fileira 1
  s.rows[1].pads[0].x = s.fl.x; s.rows[1].pads[0].coin = 1; s.rows[1].spd = 0;
  A.run(400); s = A.st();
  ok(s.score === 1 && s.fl.pad === s.rows[1].pads[0], 'Sapo: cair numa folha soma 1 fileira');
  ok(A.ls['sapo.moedas'] === '1', 'Sapo: pegar moeda guarda em sapo.moedas');
  // ficar parado: a folha afunda
  A.run(4000); s = A.st();
  ok(s.dead && s.msg === 'Afundou!', 'Sapo: ficar parado na folha faz afundar');
  ok(A.ls['sapo.best'] === '1', 'Sapo: recorde salvo em sapo.best');
  A.run(1000); A.tap(); A.run(16); s = A.st();
  ok(!s.dead && s.fl.j === 0, 'Sapo: tocar depois do fim recomeça parado na folha grande');
  // tira as folhas da fileira 1: pular é cair na água
  s.rows[1].pads.forEach(p => { p.x = s.fl.x + 200; }); s.rows[1].spd = 0;
  A.tap(); A.run(16); s = A.st();
  ok(s.fl.j > 0, 'Sapo: toque pula');
  A.run(400); s = A.st();
  ok(s.dead && s.msg === 'Splash!', 'Sapo: pular sem folha embaixo é splash');
}
{
  const B = makeEnv('pulo-do-sapo.html'); B.run(100);
  B.tap(180, 372); B.run(16);
  ok(B.st().mode === 'menu' && B.ls['sapo.skin'] == null, 'Sapo: sapo rosa fica trancado sem moedas');
  const C = makeEnv('pulo-do-sapo.html', { 'sapo.moedas': '30' }); C.run(100);
  C.tap(180, 372); C.run(16);
  ok(C.st().mode === 'menu' && C.ls['sapo.skin'] === '1', 'Sapo: com 30 moedas, tocar no sapo rosa escolhe ele');
}

// ---------- Bolinha Gulosa ----------
{
  const A = makeEnv('bolinha-gulosa.html');
  A.run(30000);
  ok(A.st().mode === 'menu', 'Gulosa: menu joga sozinho 30 s sem erro');
  A.tap(); A.run(16);
  let s = A.st();
  ok(s.mode === 'play' && !s.auto, 'Gulosa: um toque no menu começa a partida');
  // afasta todo mundo para testar com calma
  s.b.forEach(b => { b.x = 800; b.y = 800; b.r = 5; });
  const x0 = s.p.x;
  A.key('ArrowRight'); A.run(1000); A.key('ArrowRight', true); s = A.st();
  ok(s.p.x > x0 + 100, 'Gulosa: a seta para a direita leva a bolinha para a direita');
  // uma bolinha menor encostada é comida
  const r0 = s.p.r, sc0 = s.score; const small = s.b[0]; Object.assign(small, { x: s.p.x, y: s.p.y, r: r0 * .5, born: 1 });
  A.run(32); s = A.st();
  ok(s.p.r > r0 && s.score > sc0 && !s.dead, 'Gulosa: comer uma menor faz crescer (' + sc0 + ' → ' + s.score + ')');
  // uma maior em cima é fim de jogo
  ok(s.t < 2, 'Gulosa: começo da partida');
  { const big0 = s.b[2]; Object.assign(big0, { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 }); s.t = 0.5; A.run(32); ok(!A.st().dead, 'Gulosa: nos 2 primeiros segundos ninguém te engole'); big0.x = 800; big0.y = 800; big0.r = 5; }
  s = A.st(); s.t = 3;
  const big = s.b[1]; Object.assign(big, { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 });
  A.run(32); s = A.st();
  ok(s.dead && s.msg === 'Engolido!', 'Gulosa: encostar numa maior é ser engolido');
  ok(+A.ls['gulosa.best'] === s.score, 'Gulosa: recorde salvo em gulosa.best (' + A.ls['gulosa.best'] + ')');
}

// ---------- Bolinha Gulosa: dificuldade ----------
{
  const A = makeEnv('bolinha-gulosa.html'); A.run(100);
  A.tap(70, 486); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.nivel'] === '1', 'Gulosa: tocar em Fácil escolhe Fácil sem começar a partida');
  A.key('ArrowRight'); A.key('ArrowRight'); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.nivel'] === '3', 'Gulosa: as setas no menu trocam a dificuldade');
  A.tap(); A.run(16); let s = A.st();
  s.b.forEach(b => { b.x = 800; b.y = 800; b.r = 5; });
  Object.assign(s.b[1], { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 }); A.run(32); s = A.st();
  ok(s.dead && +A.ls['gulosa.best.dificil'] > 0 && !(+A.ls['gulosa.best']), 'Gulosa: no Difícil não tem proteção e o recorde vai para gulosa.best.dificil');
}

console.log(fails ? fails + ' teste(s) falharam' : 'tudo certo');
process.exitCode = fails ? 1 : 0;
