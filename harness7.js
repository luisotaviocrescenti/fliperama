// Testa a lógica dos três joguinhos de um toque (Torre Bamba, Pulo do Sapo e Bolinha Come-Come) no Node, sem navegador.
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
  const el = id => ({ id, style: {}, width: 720, height: 1280, getContext: () => ctx, addEventListener: on(id), focus() {}, setPointerCapture() {}, classList: { add() {}, remove() {}, toggle() {} },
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
    ls, fire, st: () => T.snap().st,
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

// ---------- Bolinha Come-Come ----------
// deixa o campo vazio: todas as bolinhas pequenininhas num canto, sem carrapichos nem esconderijos
const limpa = s => { s.b.forEach(b => { if (b.kind === 'chefe') return; b.x = s.A * .94; b.y = s.A * .94; b.r = 5 * s.sc; b.kind = 'n'; b.sleep = false; }); s.spikes = []; s.moitas = []; };
// coloca uma bolinha de raio r em cima da bolinha do jogador e roda um quadro
// leva a Bolona para o canto oposto, longe da bolinha do jogador
const longe = s => s.b.forEach(b => { if (b.kind === 'chefe') { b.x = -s.A * .94; b.y = -s.A * .94; } });
const poe = (A, r, extra) => { const s = A.st(), b = s.b.find(x => !x.del && x.kind === 'n'); Object.assign(b, { x: s.p.x, y: s.p.y, r, born: 1, gone: 0 }, extra || {}); A.run(16); return b; };
{
  const A = makeEnv('bolinha-gulosa.html');
  A.run(30000);
  ok(A.st().mode === 'menu', 'Come-Come: menu joga sozinho 30 s sem erro');
  A.tap(); A.run(16);
  let s = A.st();
  ok(s.mode === 'play' && !s.auto, 'Come-Come: um toque no menu começa a partida');
  limpa(s);
  const x0 = s.p.x;
  A.key('ArrowRight'); A.run(1000); A.key('ArrowRight', true); s = A.st();
  ok(s.p.x > x0 + 100, 'Come-Come: a seta para a direita leva a bolinha para a direita');
  // uma bolinha menor encostada é comida
  const r0 = s.p.r, sc0 = s.score; const small = s.b[0]; Object.assign(small, { x: s.p.x, y: s.p.y, r: r0 * .5, born: 1 });
  A.run(32); s = A.st();
  ok(s.p.r > r0 && s.score > sc0 && !s.dead, 'Come-Come: comer uma menor faz crescer (' + sc0 + ' → ' + s.score + ')');
  // uma maior em cima é fim de jogo
  ok(s.t < 2, 'Come-Come: começo da partida');
  { const big0 = s.b[2]; Object.assign(big0, { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 }); s.t = 0.5; A.run(32); ok(!A.st().dead, 'Come-Come: nos 2 primeiros segundos ninguém te engole'); big0.x = 800; big0.y = 800; big0.r = 5; }
  s = A.st(); s.t = 3;
  const big = s.b[1]; Object.assign(big, { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 });
  A.run(32); s = A.st();
  ok(s.dead && s.msg === 'Engolido!', 'Come-Come: encostar numa maior é ser engolido');
  ok(+A.ls['gulosa.best'] === s.score, 'Come-Come: recorde salvo em gulosa.best (' + A.ls['gulosa.best'] + ')');
}

// ---------- Bolinha Come-Come: dificuldade, modo, visual e som no menu ----------
{
  const A = makeEnv('bolinha-gulosa.html'); A.run(100);
  A.tap(70, 290); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.nivel'] === '1', 'Come-Come: tocar em Fácil escolhe Fácil sem começar a partida');
  A.key('ArrowRight'); A.key('ArrowRight'); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.nivel'] === '3', 'Come-Come: as setas no menu trocam a dificuldade');
  A.tap(28, 30); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.mudo'] === '1', 'Come-Come: o botão de som desliga o som sem começar a partida');
  A.key('KeyM'); A.run(16);
  ok(A.ls['gulosa.mudo'] === '0', 'Come-Come: a tecla M liga o som de novo');
  A.tap(180, 220); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.modo'] === '1', 'Come-Come: tocar em "2 minutos" escolhe o modo contra o relógio');
  A.tap(70, 220); A.run(16);
  ok(A.ls['gulosa.modo'] === '0', 'Come-Come: tocar em Aventura volta para o modo normal');
  A.tap(38 + 57, 364); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.visual'] !== '1', 'Come-Come: o visual Morango fica trancado sem estrelas');
  A.tap(); A.run(16); let s = A.st();
  limpa(s);
  Object.assign(s.b[1], { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 }); A.run(32); s = A.st();
  ok(s.dead && +A.ls['gulosa.best.dificil'] > 0 && !(+A.ls['gulosa.best']), 'Come-Come: no Difícil não tem proteção e o recorde vai para gulosa.best.dificil');
}
{
  const A = makeEnv('bolinha-gulosa.html', { 'gulosa.estrelas': '6' }); A.run(100);
  A.tap(38 + 2 * 57, 364); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.visual'] === '2', 'Come-Come: com 6 estrelas, tocar no visual Festa escolhe ele');
  A.tap(38 + 3 * 57, 364); A.run(16);
  ok(A.ls['gulosa.visual'] === '2', 'Come-Come: o visual Estilosa (10 estrelas) continua trancado');
  A.key('ArrowDown'); A.key('ArrowLeft'); A.run(16);
  ok(A.ls['gulosa.visual'] === '1', 'Come-Come: no menu, ▼ vai para a linha dos visuais e ◀ troca o visual');
}
{
  const A = makeEnv('bolinha-gulosa.html', { 'gulosa.best': '42266309713', 'gulosa.best.facil': '900' });
  ok(A.ls['gulosa.best'] === '0' && A.ls['gulosa.best.facil'] === '900', 'Come-Come: recorde absurdo da versão antiga (crescimento sem fim) é zerado, os normais ficam');
}

// ---------- Bolinha Come-Come: o crescimento sem fim não volta ----------
{
  const A = makeEnv('bolinha-gulosa.html'); A.run(100); A.tap(); A.run(16);
  let s = A.st(); limpa(s); s.t = 9;
  s.p.r = s.p.dr = 50;
  let fora = 0, longe = 0, maxR = 0;
  for (let i = 0; i < 40; i++) {
    s.p.r = s.p.dr = 50; s.combo = 0; s.comboT = 0;
    const b = poe(A, 12); s = A.st();
    // o que a câmera vai mostrar (alvo do zoom) é a área onde ninguém pode nascer
    const z = 1.15 * Math.pow(22 / (s.p.r / s.sc + 4), .75) / s.sc, hw = 180 / z, hh = 320 / z;
    if (Math.abs(b.x - s.p.x) > hw || Math.abs(b.y - s.p.y) > hh) fora++;
    if (Math.hypot(b.x - s.p.x, b.y - s.p.y) > s.p.r + b.r) longe++;
    maxR = Math.max(maxR, b.r);
    b.x = s.A * .94; b.y = s.A * .94; b.r = 5;
  }
  ok(fora === 40 && longe === 40, 'Come-Come: quem é comida renasce fora da tela e longe da bolinha (' + fora + ' de 40)');
  s = A.st();
  ok(maxR <= s.S * 3.6 + .01, 'Come-Come: o tamanho de quem renasce é do cenário, não do jogador (maior ' + maxR.toFixed(1) + ', limite ' + (s.S * 3.6).toFixed(1) + ')');
  // parada por 20 s no meio de tudo, bem grande: não pode explodir de tamanho
  s.p.r = s.p.dr = s.S * 2.8; s.spikes = [];
  const r1 = s.p.r; let pior = 0;
  for (let t = 0; t < 20000 && !A.st().dead; t += 16) { A.run(16); pior = Math.max(pior, A.st().p.r / A.st().S); }
  ok(pior <= 6.01, 'Come-Come: parada 20 s, a bolinha não cresce sem parar (no máximo ' + pior.toFixed(2) + '× o tamanho base do cenário)');
}
{
  // a demonstração joga 8 minutos seguidos: ninguém pode passar de um tamanho razoável
  const A = makeEnv('bolinha-gulosa.html'); let pior = 0, fase = 0, pontos = 0, nb = 0;
  for (let t = 0; t < 8 * 60000; t += 16) {
    A.run(16); const s = A.st();
    if (!s.dead) pior = Math.max(pior, s.p.r / s.S); fase = Math.max(fase, s.k); pontos = Math.max(pontos, s.score); nb = Math.max(nb, s.b.filter(b => !b.del && !b.gone).length);
  }
  ok(pior <= 6.01 && pontos < 2e6 && nb < 78 + 40, 'Come-Come: 8 minutos de demonstração sem crescimento sem fim (fase máxima ' + (fase + 1) + ', maior ' + pior.toFixed(2) + '× a base, ' + pontos + ' de tamanho, até ' + nb + ' bolinhas)');
}

// ---------- Bolinha Come-Come: cenários, combo, arrancada, carrapichos, esconderijos ----------
{
  const A = makeEnv('bolinha-gulosa.html'); A.run(100); A.tap(); A.run(16);
  let s = A.st(); limpa(s); s.t = 9;
  // combo: três seguidas
  const g = [];
  for (let i = 0; i < 3; i++) { const r0 = s.p.r; poe(A, 8); s = A.st(); g.push(s.p.r * s.p.r - r0 * r0); }
  ok(s.combo === 3 && g[2] > g[0] * 1.2, 'Come-Come: comer três seguidas faz combo x3, e a terceira faz crescer mais (' + g.map(v => v.toFixed(0)).join(', ') + ')');
  A.run(2000); s = A.st();
  ok(s.combo === 0, 'Come-Come: o combo acaba se ficar um tempo sem comer');
  // arrancada no Espaço
  s.p.r = s.p.dr = 30; const r0 = s.p.r;
  A.key('Space'); A.run(16); s = A.st();
  const v = Math.hypot(s.p.vx, s.p.vy);
  ok(s.p.dash > 0 && v > 400 && s.p.r < r0 && s.run.arranc === 1, 'Come-Come: Espaço dá arrancada (velocidade ' + v.toFixed(0) + ') e gasta um pouco do tamanho');
  A.key('Space', true); A.key('Space'); A.run(16);
  ok(A.st().run.arranc === 1, 'Come-Come: não dá para emendar outra arrancada na hora');
  A.key('Space', true); A.run(1000);
  // toque duplo
  A.tap(250, 320); A.run(100); A.tap(250, 320); A.run(16);
  ok(A.st().run.arranc === 2, 'Come-Come: toque duplo também dá arrancada');
  // carrapicho: pequena passa, grande se espeta
  s = A.st(); limpa(s); A.run(16);
  const sp = { x: s.p.x, y: s.p.y, r: s.S * 1.25, ph: 0 }; s.spikes = [sp];
  s.p.r = s.p.dr = sp.r * 1.1; A.run(50); s = A.st();
  ok(Math.abs(s.p.r - sp.r * 1.1) < .01 && s.p.hurt <= 0, 'Come-Come: menor que o carrapicho passa por cima sem se machucar');
  const n0 = s.b.length; s.p.r = s.p.dr = sp.r * 1.6; const rb = s.p.r; A.run(16); s = A.st();
  ok(s.p.r < rb * .9 && s.b.length === n0 + 4 && s.p.hurt > 0, 'Come-Come: grande que encosta no carrapicho perde um pedaço, que vira 4 bolinhas de comida');
  s.spikes = [];
  // uma brava se espeta e conta para a missão
  s = A.st(); limpa(s); A.run(16);
  { const sp2 = { x: s.p.x + 200, y: s.p.y, r: s.S * 1.25, ph: 0 }; s.spikes = [sp2];
    const b = s.b[3]; Object.assign(b, { x: sp2.x, y: sp2.y, r: s.p.r * 2.2, born: 1, hurt: 0 }); A.run(16); s = A.st();
    ok(b.r < s.p.r * 2.2 * .9 && s.run.espetou === 1, 'Come-Come: uma brava que encosta no carrapicho também se espeta (e conta para a missão)'); s.spikes = []; }
  // esconderijo: a brava perde você de vista
  s = A.st(); limpa(s); s.p.r = s.p.dr = s.S;
  s.moitas = [{ x: s.p.x, y: s.p.y, r: s.S * 3, ph: 0 }];
  const brava = s.b[5]; Object.assign(brava, { x: s.p.x + 120, y: s.p.y, r: s.p.r * 2, born: 1, hurt: 0, sleep: false });
  A.run(32); s = A.st();
  ok(s.hidden && !brava.chasing && brava.lost && s.run.escondeu, 'Come-Come: escondida na folha, a brava perto não te persegue (fica com "?")');
  s.moitas = []; A.run(32);
  ok(brava.chasing, 'Come-Come: fora do esconderijo a brava volta a perseguir');
  brava.x = s.A * .94; brava.y = s.A * .94; brava.r = 5;
  // as maiores comem as menores
  s = A.st(); limpa(s);
  { const a = s.b[6], b = s.b[7]; Object.assign(a, { x: -s.A * .8, y: -s.A * .8, r: 40, r0: 40, born: 1 }); Object.assign(b, { x: -s.A * .8, y: -s.A * .8, r: 10, born: 1 });
    A.run(16); s = A.st();
    ok(a.r > 40 && a.r <= 40 * 1.3 + 1e-9 && (b.del || Math.hypot(b.x + s.A * .8, b.y + s.A * .8) > 50), 'Come-Come: uma bolinha maior come uma menor e cresce um pouco (' + a.r.toFixed(1) + ')');
    Object.assign(a, { r: 52, r0: 40 }); Object.assign(b, { x: a.x, y: a.y, r: 20, born: 1 }); A.run(16);
    ok(a.r === 52, 'Come-Come: ela não passa de 30% acima do tamanho com que nasceu'); }
  // próximo cenário
  s = A.st(); limpa(s); const e0 = +A.ls['gulosa.estrelas'] || 0;
  s.p.r = s.p.dr = s.S * 3 - .5; poe(A, 10); s = A.st();
  ok(s.k === 1 && s.A === 850 * 3 && s.S === 18 * 3 && s.banner && s.banner.k === 1, 'Come-Come: com 3 vezes o tamanho, a câmera abre para a Toalha de piquenique (arena ' + s.A + ')');
  ok(s.run.fase === 1 && +A.ls['gulosa.estrelas'] === e0 + 1 && (+A.ls['gulosa.feitas'] & 2), 'Come-Come: a missão "Chegue na Toalha" é cumprida e dá 1 estrela');
  ok(s.b.filter(b => !b.del && !b.gone).length >= 78 && s.moitas.length > 0 && s.spikes.length > 0, 'Come-Come: o cenário novo vem com bolinhas, guardanapos e carrapichos do tamanho dele');
  A.run(4000); s = A.st();
  ok(s.trans === 1 && s.zoom < .5, 'Come-Come: a câmera termina de abrir (zoom ' + s.zoom.toFixed(3) + ')');
}
{
  // missão de comer 15 e a bolinha dourada
  const A = makeEnv('bolinha-gulosa.html'); A.run(100); A.tap(); A.run(16);
  let s = A.st(); limpa(s); s.t = 9;
  for (let i = 0; i < 15; i++) { limpa(A.st()); poe(A, 3); A.run(1500); }
  s = A.st();
  ok(s.run.comeu === 15 && (+A.ls['gulosa.feitas'] & 1) && +A.ls['gulosa.estrelas'] === 1 && s.toasts.length > 0, 'Come-Come: comer 15 numa partida cumpre a primeira missão (+1 estrela, aviso na tela)');
  const ouro = A.st().b.find(b => !b.del); Object.assign(ouro, { kind: 'ouro', life: 18 });
  poe(A, 6, { kind: 'ouro', life: 18 });
  ok(+A.ls['gulosa.estrelas'] === 2 && A.st().run.ouro === 1, 'Come-Come: comer a bolinha dourada vale 1 estrela');
}
{
  // manche e botão Arrancada do celular (o manche falso tem o meio em 180, 320 e raio útil de 130)
  const A = makeEnv('bolinha-gulosa.html'); A.run(100);
  const ev = (x, y, id = 7) => ({ clientX: x, clientY: y, pointerId: id, pointerType: 'touch', buttons: 1, preventDefault() {} });
  A.tap(); A.run(16);
  const s = A.st(); limpa(s); s.t = 9;
  A.fire('joy:pointerdown', ev(180, 320));
  ok(s.mode === 'play' && !s.dead && s.dir.m === 0, 'Come-Come: encostar no meio do manche não mexe a bolinha');
  A.fire('joy:pointermove', ev(180, 160));
  ok(s.dir.m === 1 && Math.abs(s.dir.y + 1) < 1e-9, 'Come-Come: manche todo para cima vai para cima na velocidade máxima');
  const y0 = s.p.y; A.run(500);
  ok(s.p.y < y0 - 10, 'Come-Come: com o manche para cima a bolinha sobe');
  A.fire('joy:pointermove', ev(220, 320));
  ok(s.dir.x === 1 && s.dir.m > .3 && s.dir.m < .6, 'Come-Come: manche pouco para o lado anda devagar (' + s.dir.m.toFixed(2) + ')');
  A.fire('joy:pointermove', ev(185, 322));
  ok(s.dir.m === 0, 'Come-Come: manche no meio para a bolinha');
  A.fire('joy:pointermove', ev(300, 320)); s.p.cd = 0;
  A.fire('stage:pointerdown', ev(100, 100, 8));
  ok(s.p.dash > 0 && s.dir.m === 1 && s.dir.x === 1, 'Come-Come: tocar na tela segurando o manche dá a arrancada sem mudar a direção');
  A.fire('joy:pointerup', ev(300, 320));
  ok(s.dir.m === 0, 'Come-Come: soltar o manche para a bolinha');
  A.run(1000); s.p.dash = 0; s.p.cd = 0;
  A.fire('dash:pointerdown', ev(0, 0, 9));
  ok(s.p.dash > 0, 'Come-Come: o botão Arrancada dá a arrancada');
}
{
  // modo 2 minutos
  const A = makeEnv('bolinha-gulosa.html', { 'gulosa.modo': '1' }); A.run(100); A.tap(); A.run(16);
  let s = A.st(); limpa(s);
  ok(s.tempo && s.timeLeft > 119, 'Come-Come: no modo 2 minutos a partida começa com o relógio em 2:00');
  s.timeLeft = .5; A.run(1000); s = A.st();
  ok(s.dead && s.msg === 'Acabou o tempo!' && s.keep && +A.ls['gulosa.tempo'] === s.score && !(+A.ls['gulosa.best']), 'Come-Come: quando o tempo acaba a partida termina e o recorde vai para gulosa.tempo');
}
{
  // Bolona: o chefão do Parque
  const A = makeEnv('bolinha-gulosa.html'); A.run(100); A.tap(); A.run(16);
  let s = A.st(); limpa(s); s.t = 9;
  // passa pelos cenários com o campo sempre limpo, para ninguém engolir a bolinha no caminho
  for (let k = 0; k < 3; k++) { s = A.st(); limpa(s); s.p.r = s.p.dr = s.S * 3 - .5; poe(A, s.S * .5); for (let t = 0; t < 3000; t += 16) { A.run(16); limpa(A.st()); longe(A.st()); } }
  s = A.st();
  const boss = s.b.find(b => b.kind === 'chefe');
  ok(s.k === 3 && boss && boss.r === s.S * 3.3, 'Come-Come: no Parque aparece a Bolona, a maior de todas');
  limpa(s); boss.kind = 'chefe';
  s.t = 9; s.p.r = s.p.dr = s.S * 5.9; for (let i = 0; i < 6; i++) { longe(A.st()); poe(A, s.S * 1.5); limpa(A.st()); }
  ok(Math.abs(A.st().p.r - s.S * 6) < .01, 'Come-Come: no Parque a bolinha para de crescer em 6 vezes o tamanho do começo');
  const e0 = +A.ls['gulosa.estrelas'] || 0;
  s.p.r = s.p.dr = boss.r / .85; Object.assign(boss, { x: s.p.x, y: s.p.y, born: 1 }); A.run(16); s = A.st();
  ok(s.dead && s.msg === 'Você venceu!' && s.run.venceu && +A.ls['gulosa.estrelas'] >= e0 + 2 && s.confetti.length > 0, 'Come-Come: comer a Bolona é vitória (+2 estrelas e confete)');
  A.run(1000); A.tap(); A.run(16);
  ok(A.st().mode === 'play' && !A.st().dead && A.st().k === 0, 'Come-Come: depois da vitória, tocar começa de novo no Prato');
}

{
  // modo Infinito: nove cenários, 3 vidas, engolir o espaço inteiro e ganhar a bolinha com a listra
  const A = makeEnv('bolinha-gulosa.html'); A.run(100);
  A.tap(38 + 5 * 57, 364); A.run(16);
  ok(A.ls['gulosa.visual'] !== '5', 'Come-Come: a Bolinha Campeã fica trancada até zerar o Infinito');
  A.tap(290, 220); A.run(16);
  ok(A.st().mode === 'menu' && A.ls['gulosa.modo'] === '2', 'Come-Come: tocar em "Infinito" escolhe o modo');
  A.tap(); A.run(16);
  let s = A.st(); limpa(s); s.t = 9;
  ok(s.inf && s.vidas === 3 && s.last === 8, 'Come-Come: o Infinito começa com 3 vidas e nove cenários');
  s.p.r = s.p.dr = s.S * 2; Object.assign(s.b[1], { x: s.p.x, y: s.p.y, r: s.p.r * 2, born: 1 }); A.run(32); s = A.st();
  ok(!s.dead && s.vidas === 2 && s.p.r === s.S && s.livre > s.t, 'Come-Come: no Infinito, ser engolido gasta uma vida e volta protegido no começo do cenário');
  let bolona = false;
  for (let k = 0; k < 8; k++) { s = A.st(); limpa(s); s.p.r = s.p.dr = s.S * 3 - .5; poe(A, s.S * .5); for (let t = 0; t < 3000; t += 16) { A.run(16); bolona ||= A.st().b.some(b => b.kind === 'chefe'); limpa(A.st()); } }
  s = A.st();
  ok(s.vidas === 3, 'Come-Come: chegar num cenário novo devolve uma vida perdida');
  ok(s.k === 8 && !bolona && !s.dead, 'Come-Come: depois do Parque o Infinito continua até o Espaço inteiro, sem Bolona');
  limpa(s); s.p.r = s.p.dr = s.S * 5.95; poe(A, s.S * 1.5); s = A.st();
  ok(s.fim && !s.dead, 'Come-Come: com 100% do espaço, a bolinha começa a engolir tudo');
  A.run(5200); s = A.st();
  ok(s.dead && s.msg === 'VERDADEIRO VENCEDOR!' && s.b.length === 0 && s.p.r > s.A * Math.SQRT2, 'Come-Come: ela engole todas as bolinhas e cobre o espaço inteiro');
  ok(A.ls['gulosa.vencedor'] === '1' && A.ls['gulosa.visual'] === '5' && +A.ls['gulosa.infinito'] === s.score && !(+A.ls['gulosa.best']), 'Come-Come: zerar libera e já coloca a Bolinha Campeã, com recorde separado (' + s.score + ')');
  A.run(3000); A.tap(); A.run(16);
  ok(A.st().mode === 'play' && A.st().k === 0 && A.st().vidas === 3 && !A.st().fim, 'Come-Come: depois de zerar dá para jogar de novo do começo');
}

console.log(fails ? fails + ' teste(s) falharam' : 'tudo certo');
process.exitCode = fails ? 1 : 0;
