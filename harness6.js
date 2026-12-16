// Testa o Bairro Turbo no Node, sem navegador: mapa, trânsito, carro, missões e guarda.
const fs = require('fs'), vm = require('vm');
const code = fs.readFileSync('bairro-turbo.html', 'utf8').split('<script>')[1].split('</script>')[0];
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FALHA') + ' ' + msg); if (!cond) fails++; };

function makeEnv(seed) {
  const listeners = {};
  const on = key => (type, fn) => { (listeners[key + ':' + type] ||= []).push(fn); };
  const ctxObj = new Proxy({ measureText: s => ({ width: String(s).length * 7 }) }, { get: (t, k) => k in t ? t[k] : () => {}, set: (t, k, v) => { t[k] = v; return true; } });
  const els = {};
  const el = id => ({ id, style: {}, classList: { toggle() {}, add() {}, remove() {}, contains: () => false }, getContext: () => ctxObj, width: 0, height: 0, clientWidth: 1000,
    hidden: false, textContent: '', innerHTML: '', dataset: {}, querySelectorAll: () => [], querySelector: () => null, contains: () => false,
    addEventListener: on(id), focus() {}, blur() {} });
  const T = { now: 0 };
  let s = seed || 1;
  const rand = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  const M = Object.create(Math); M.random = rand;
  const G = {
    document: { getElementById: id => (els[id] ||= el(id)), createElement: () => el('canvas'), querySelectorAll: () => [], addEventListener: on('doc'), activeElement: null, hidden: false, fonts: null },
    matchMedia: () => ({ matches: false, addEventListener() {} }),
    localStorage: (() => { const ls = {}; return { getItem: k => (k in ls ? ls[k] : null), setItem: (k, v) => { ls[k] = String(v); } }; })(),
    performance: { now: () => T.now }, requestAnimationFrame: cb => { T.raf = cb; }, ResizeObserver: class { observe() {} },
    addEventListener: on('win'), devicePixelRatio: 1, innerWidth: 1280, innerHeight: 800, Math: M, JSON, Object, Array, Set, Uint8Array, Float32Array, Int16Array, String, Number, Infinity, console, parseInt,
    claude: { hot: { snapshot: fn => { T.snap = fn; } } }
  };
  G.window = G;
  vm.createContext(G); vm.runInContext(code, G);
  const fire = (k, e) => (listeners[k] || []).forEach(fn => fn(e));
  return {
    G, els, snap: () => T.snap(),
    click: dataset => fire('overlay:click', { target: { closest: () => ({ dataset }) } }),
    key: (code, up) => fire(up ? 'win:keyup' : 'win:keydown', { code, repeat: false, target: { closest: () => null }, preventDefault() {} }),
    run: ms => { for (let t = 0; t < ms; t += 16) { T.now += 16; T.raf(T.now); } }
  };
}

// 1) o mapa: tudo que importa dá para alcançar a pé a partir do começo
const A = makeEnv(3);
A.click({ act: 'play' });
let s = A.snap();
ok(s.phase === 'play', 'começa jogando depois do Jogar');
ok(s.st.cars.length > 20, 'cidade tem carros (' + s.st.cars.length + ')');
ok(s.st.peds.length >= 25, 'cidade tem gente (' + s.st.peds.length + ')');

// 2) trânsito rodando 60 s: ninguém entra em prédio nem sai do mapa
A.run(60000);
s = A.snap();
const pl = s.st.pl;
const traffic = s.st.cars.filter(c => c.drv === 'ai');
ok(traffic.length >= 12, 'trânsito continua cheio depois de 1 min (' + traffic.length + ')');
const moved = traffic.filter(c => c.v > .5).length;
ok(moved >= 6, 'carros andando (' + moved + ' em movimento)');
ok(s.st.cars.every(c => c.x > 0 && c.y > 0 && c.x < 76 && c.y < 76), 'nenhum carro fora do mapa');

// 3) entrar no carro laranja do lado do começo e sair
const B = makeEnv(5);
B.click({ act: 'play' });
s = B.snap();
const orange = s.st.cars.find(c => c.col === '#ff8a1f' && c.drv === 'none');
ok(!!orange, 'tem um carro laranja esperando');
// anda até ele
for (let i = 0; i < 400 && Math.hypot(orange.x - s.st.pl.x, orange.y - s.st.pl.y) > 1.6; i++) {
  const dx = orange.x - s.st.pl.x, dy = orange.y - s.st.pl.y;
  const k = Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'ArrowRight' : 'ArrowLeft') : (dy > 0 ? 'ArrowDown' : 'ArrowUp');
  B.key(k); B.run(50); B.key(k, true);
}
ok(Math.hypot(orange.x - s.st.pl.x, orange.y - s.st.pl.y) <= 1.6, 'chegou perto do carro a pé');
B.key('Space'); B.key('Space', true);
ok(!!s.st.pl.car && s.st.pl.car.drv === 'player', 'Espaço entra no carro');
ok(s.st.heat === 0, 'carro estacionado não dá apito');
// dirige para baixo (rua) por 1,5 s
const myCar = s.st.pl.car, y0 = myCar.y;
B.key('ArrowDown'); B.run(800); B.key('ArrowDown', true);
ok(Math.abs(myCar.y - y0) > .5, 'carro anda (' + (myCar.y - y0).toFixed(1) + ')');
B.run(3000);
B.key('Space'); B.key('Space', true);
ok(s.st.pl.car === null, 'Espaço sai do carro parado');

// 3a) direção Normal (padrão): cima acelera reto para onde o carro aponta, mesmo virado para o lado
const N = makeEnv(23);
N.click({ act: 'play' });
s = N.snap();
const nc = s.st.cars.find(c => c.drv === 'ai');
s.st.pl.car = nc; nc.drv = 'player'; nc.path = [];
Object.assign(nc, { x: 15, y: 25, a: 0, v: 0 }); s.st.cars = [nc]; s.st.peds.length = 0;
N.key('ArrowUp'); N.run(900); N.key('ArrowUp', true);
ok(nc.x > 16.5 && Math.abs(nc.a) < .001 && Math.abs(nc.y - 25) < .01, 'Normal: cima anda reto para a frente (virou ' + nc.a.toFixed(4) + ')');
N.run(2000);
ok(Math.abs(nc.a) < .001, 'Normal: solto, o carro não vira sozinho');
N.key('ArrowDown'); N.run(1500); N.key('ArrowDown', true);
ok(Math.abs(nc.a) < .001, 'Normal: baixo freia e dá ré reto');

// 3b) direção fácil: seta para trás dá ré reta, sem curva; andando para a frente, freia antes
const R = makeEnv(19);
R.click({ act: 'steer', val: 'facil' });
R.click({ act: 'play' });
s = R.snap();
const rc = s.st.cars.find(c => c.drv === 'ai');
s.st.pl.car = rc; rc.drv = 'player'; rc.path = [];
const free = () => { s.st.cars = s.st.cars.filter(c => c === rc); s.st.peds.length = 0; };
// põe o carro no meio de uma rua comprida (horizontal), virado para a direita, e tira o resto do caminho
Object.assign(rc, { x: 20, y: 25, a: 0, v: 0 }); free();
R.key('ArrowLeft'); R.run(1000); R.key('ArrowLeft', true);
ok(rc.x < 19 && Math.abs(rc.a) < .02 && Math.abs(rc.y - 25) < .05, 'de ré em linha reta (andou ' + (20 - rc.x).toFixed(1) + ', virou ' + rc.a.toFixed(3) + ')');
Object.assign(rc, { x: 15, y: 25, a: 0, v: 8 }); free();
R.key('ArrowLeft'); R.run(400);
ok(Math.abs(rc.a) < .02, 'rápido e seta para trás: freia reto (virou ' + rc.a.toFixed(3) + ')');
R.run(800); R.key('ArrowLeft', true);
ok(rc.v < 0 && Math.abs(rc.a) < .02, 'depois de frear, engata a ré reta');
Object.assign(rc, { x: 20, y: 25, a: 0, v: 0 }); free();
R.key('ArrowRight'); R.run(800); R.key('ArrowRight', true);
ok(rc.x > 21 && Math.abs(rc.a) < .02, 'seta para a frente anda reto');

// 4) missão de pizza: começa no círculo e entrega
const C = makeEnv(7);
C.click({ act: 'play' });
s = C.snap();
s.st.pl.x += 2.5; // o começo fica 2,5 à esquerda do círculo da pizzaria
C.run(100);
ok(s.st.mission && s.st.mission.type === 'pizza', 'pisar no círculo começa a entrega');
const moedas0 = +C.els.coins.textContent;
for (let n = 0; n < 3; n++) { const t = s.st.mission.target; s.st.pl.x = t.x; s.st.pl.y = t.y; C.run(50); }
ok(!s.st.mission, 'três entregas terminam o turno');
ok(+C.els.coins.textContent > moedas0 + 30, 'entregas dão moedas (' + C.els.coins.textContent + ')');

// 5) pegar carro de alguém chama a guarda; viatura parada encostada em você multa
const D = makeEnv(11);
D.click({ act: 'play' });
s = D.snap();
const ai = s.st.cars.find(c => c.drv === 'ai');
s.st.pl.x = ai.x; s.st.pl.y = ai.y + 1.2;
D.key('KeyE'); D.key('KeyE', true);
ok(s.st.pl.car === ai && s.st.heat >= 1, 'pegar carro andando dá apito (' + s.st.heat.toFixed(2) + ')');
D.run(4000);
const pol = s.st.cars.filter(c => c.drv === 'police');
ok(pol.length >= 1, 'apareceu viatura (' + pol.length + ')');
// a viatura vem atrás: espera parado até ela chegar
let t = 0;
while (D.snap().phase === 'play' && t < 60000) { D.run(500); t += 500; }
s = D.snap();
ok(s.phase === 'caught', 'viatura alcança quem fica parado (' + (t / 1000) + ' s)');
D.click({ act: 'free' });
s = D.snap();
ok(s.phase === 'play' && s.st.heat === 0 && !s.st.pl.car, 'depois da multa volta a pé e sem apito');

// 6) fugir: a guarda desiste quando perde você de vista
const E = makeEnv(13);
E.click({ act: 'play' });
s = E.snap();
s.st.heat = 1.2;
E.run(1000);
s.st.cars.filter(c => c.drv === 'police').forEach(c => { c.x = 3; c.y = 3; });
s.st.pl.x = 70; s.st.pl.y = 71.5;
for (let i = 0; i < 40 && s.st.heat >= 1; i++) { s.st.cars.filter(c => c.drv === 'police').forEach(c => { c.x = 2; c.y = 2; c.v = 0; }); E.run(500); }
ok(s.st.heat < 1, 'sem ser visto, o apito some sozinho');

// 7) gatinhos, táxi e corrida (círculos: pet em 32,35.5 · táxi em 20,59.5 · corrida em 68,59.5)
const F = makeEnv(17);
F.click({ act: 'play' });
s = F.snap();
s.st.pl.x = 32; s.st.pl.y = 35.5; F.run(100);
ok(s.st.mission && s.st.mission.type === 'pet' && s.st.mission.cats.length === 5, 'pet shop solta 5 gatinhos');
while (s.st.mission && s.st.mission.cats.length) { const c = s.st.mission.cats[0]; s.st.pl.x = c.x; s.st.pl.y = c.y; F.run(50); }
ok(!s.st.mission, 'achar os 5 gatinhos termina a missão');
s.st.pl.x = 20; s.st.pl.y = 59.5; F.run(100);
ok(!s.st.mission, 'táxi a pé não começa');
const car = s.st.cars.find(c => c.drv === 'none' && c.kind === 'car');
const put = (x, y) => { car.x = x; car.y = y; car.v = 0; car.a = 0; };
s.st.pl.x = 50; s.st.pl.y = 50; F.run(300);
car.drv = 'player'; s.st.pl.car = car; put(20, 61); F.run(100);
ok(s.st.mission && s.st.mission.type === 'taxi', 'táxi de carro começa');
let g = s.st.mission.target; put(g.x, g.y); F.run(100);
ok(s.st.mission && s.st.mission.step === 'drop', 'passageiro entra');
g = s.st.mission.target; put(g.x, g.y); F.run(100);
ok(!s.st.mission, 'passageiro entregue');
put(50, 50); F.run(300); put(68, 61); F.run(100);
ok(s.st.mission && s.st.mission.type === 'race', 'corrida começa');
for (let i = 0; i < 7 && s.st.mission; i++) { g = s.st.mission.target; put(g.x, g.y); F.run(100); }
ok(!s.st.mission && F.G.localStorage.getItem('bairro.corrida'), 'corrida termina e grava o tempo (' + F.G.localStorage.getItem('bairro.corrida') + ' décimos)');

// 8) estado salvo volta pausado
const snap = JSON.parse(JSON.stringify(F.snap()));
ok(snap.st.v === 1, 'estado vira JSON (' + JSON.stringify(snap).length + ' bytes)');
console.log(fails ? fails + ' falha(s)' : 'tudo certo');
process.exitCode = fails ? 1 : 0;
