// Testa a Fábrica de Robôs no Node, sem navegador.
// Uso: node harness8.js
const fs = require('fs'), vm = require('vm');
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FALHOU ') + msg); if (!cond) fails++; };

function makeEnv(preset) {
  const code = fs.readFileSync('fabrica-de-robos.html', 'utf8').split('<script>')[1].split('</script>')[0];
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
  const ev = (x, y) => ({ clientX: x, clientY: y, pointerId: 1, buttons: 1, preventDefault() {} });
  const env = {
    ls, st: () => T.snap().st, api: () => T.snap().api,
    tap: (x = 180, y = 320) => { fire('stage:pointerdown', ev(x, y)); fire('stage:pointerup', ev(x, y)); },
    cell: (c, r) => env.tap(c * 45 + 22, 100 + r * 45 + 22),
    drag: cells => { const p = ([c, r]) => [c * 45 + 22, 100 + r * 45 + 22]; fire('stage:pointerdown', ev(...p(cells[0]))); cells.slice(1).forEach(q => fire('stage:pointermove', ev(...p(q)))); fire('stage:pointerup', ev(0, 0)); },
    tool: i => { const bw = (360 - 16 - 24) / 5; env.tap(8 + (i % 5) * (bw + 6) + bw / 2, 552 + 8 + Math.floor(i / 5) * 42 + 19); },
    run: ms => { for (let t = 0; t < ms; t += 16) { T.now += 16; T.raf(T.now); } }
  };
  return env;
}
const T = { esteira: 0, sep: 1, solda: 2, pintura: 3, motor: 4, chip: 5, gerador: 6, resfriador: 7, remover: 8, vel: 9 };

{
  const A = makeEnv();
  A.run(90000);
  ok(A.st().mode === 'menu' && A.st().mach.length >= 3, 'menu joga sozinho 90 s sem erro (' + A.st().mach.length + ' máquinas, pedido ' + A.st().n + ', $' + A.st().earned + ' ganhos)');
  ok(A.st().earned > 0, 'na demonstração os robôs são entregues');
  A.tap(180, 552); A.run(50);
  let s = A.st();
  ok(s.mode === 'play' && !s.auto && s.money === 300 && s.rep === 5, 'Começar turno: $300 e reputação 5');
  ok(s.g[1 + 1 * 8].k === 'belt' && s.g[7 + 8 * 8].k === 'out', 'a esteira inicial liga a entrada à saída');
  A.tool(T.solda); A.cell(2, 0); A.tool(T.pintura); A.cell(4, 0); A.tool(T.motor); A.cell(5, 2); s = A.st();
  ok(s.mach.length === 3 && s.money === 300 - 60 - 50 - 70, 'monta Solda, Pintura e Motor ($' + s.money + ' sobrando)');
  s.money = 10; A.tool(T.solda); A.cell(3, 0); s = A.st(); s.money = 120;
  ok(s.mach.length === 3 && s.pops.some(p => /Falta/.test(p.txt)), 'sem dinheiro não monta e avisa');
  A.tap(180, 60); A.run(50); s = A.st();
  ok(s.order && s.order.n === 1, 'tocar no cartão chama o primeiro pedido');
  const L = s.order.lines[0]; s.mach.find(m => m.type === 'pintura').cor = L.cor;
  for (let i = 0; i < 90 && s.order && s.order.n === 1; i++) A.run(1000);
  s = A.st();
  ok(s.n >= 1 && !s.order || (s.order && s.order.n > 1), 'o pedido 1 é entregue (' + s.deliv + ' robôs, $' + s.earned + ' ganhos)');
  ok(s.rep === 5, 'pedido no prazo não tira reputação');
  // robô sem solda é sucata
  const api = A.api(), e0 = s.earned;
  s.order = { n: 9, lines: [{ model: 'A', cor: 'azul', motor: 'turbo', chip: true, need: 2, got: 0 }], time: 60, left: 60, pay: 20, gap: 1 };
  api.deliver(s, { model: 'A', solda: false, cor: 'azul', motor: 'turbo', chip: true });
  ok(s.order.lines[0].got === 0 && s.earned === e0 + 1, 'robô sem solda conta como sucata');
  api.deliver(s, { model: 'A', solda: true, cor: 'azul', motor: 'turbo', chip: true, def: true });
  ok(s.order.lines[0].got === 0, 'robô com defeito não conta');
  api.deliver(s, { model: 'A', solda: true, cor: 'azul', motor: 'normal', chip: true });
  ok(s.order.lines[0].got === 0, 'motor errado não conta');
  api.deliver(s, { model: 'A', solda: true, cor: 'azul', motor: 'turbo', chip: true, q: 2 });
  ok(s.order.lines[0].got === 1 && s.earned === e0 + 3 + 28, 'robô certo conta e a qualidade paga mais');
  // prazo perdido
  s.order.left = .01; A.run(50); s = A.st();
  ok(s.rep === 4 && !s.order, 'prazo perdido tira 1 de reputação');
  // energia
  A.st().money = 1000; A.tool(T.chip); A.cell(7, 5); s = A.st();
  let E = api.energy(s);
  ok(E.use === 10 && E.cap === 8 && E.f < 1, 'com mais máquinas que energia tudo fica mais lento (' + E.use + '/' + E.cap + ')');
  A.tool(T.gerador); A.cell(3, 3); E = api.energy(A.st());
  ok(E.cap === 16 && E.f === 1, 'o gerador dá mais 8 de energia');
  // melhoria em ramos
  const sol = s.mach.find(m => m.type === 'solda'); A.tool(T.remover); A.tool(T.remover); A.st().tool = -1;
  A.cell(2, 0); ok(A.st().sel === sol, 'tocar na máquina abre o painel dela');
  const bw = (360 - 16 - 18) / 4; A.tap(8 + 3 * (bw + 6) + 10, 560 + 10); s = A.st();
  ok(sol.lv === 2 && sol.branch === 'rapida', 'escolher Rápida melhora a Solda para o ramo rápido');
  A.tap(8 + 2 * (bw + 6) + 10, 602 + 10); ok(sol.branch === 'rapida', 'depois de escolher, o outro ramo some');
  // calor trava a máquina
  sol.heat = 99.5; sol.busy = null; s.items.length = 0;
  const it = { c: 2, r: 1, p: .5, ind: 0, out: 0, model: 'A', solda: false, cor: null, motor: null, chip: false, def: false, q: 0, t: 0, id: 1, x: 0, y: 0 };
  s.items.push(it); sol.busy = it; it.hold = sol; sol.prog = .99; A.run(100);
  ok(sol.jam > 0, 'calor em 100 trava a máquina');
  A.run(6000); ok(sol.jam <= 0 && sol.heat < 100, 'depois de uns segundos ela volta');
  // separador manda o modelo escolhido para o lado
  A.st().tool = -1; A.st().sel = null; s.money = 500; A.tool(T.sep); A.cell(3, 1); s = A.st();
  const sp = s.g[3 + 8]; ok(sp && sp.k === 'sep' && sp.dir === 0, 'o separador entra no lugar da esteira mantendo a direção');
  // desenhar esteira arrastando
  A.tool(T.esteira); A.drag([[1, 4], [2, 4], [3, 4], [3, 5]]); s = A.st();
  ok(s.g[1 + 4 * 8].dir === 0 && s.g[2 + 4 * 8].dir === 0 && s.g[3 + 4 * 8].dir === 1 && s.g[3 + 5 * 8].dir === 1, 'arrastar desenha a esteira seguindo o dedo');
  A.cell(3, 5); ok(A.st().g[3 + 5 * 8].dir === 2, 'tocar numa esteira com a ferramenta gira ela');
  // fim do turno e fichas
  s.earned = 600; s.rep = 0; A.run(50); s = A.st();
  ok(s.dead && A.ls['robos.best'] === '600' && A.ls['robos.fichas'] === '10', 'reputação 0 fecha a fábrica, salva o recorde e dá fichas');
}
{
  const A = makeEnv({ 'robos.fichas': '50' }); A.run(100);
  A.tap(259, 359); A.run(16); ok(A.ls['robos.mapa'] === '1', 'com 40 fichas o Galpão Duplo é liberado');
  A.tap(180, 552); A.run(50); const s = A.st();
  ok(s.map === 1 && s.money === 450, 'o Galpão Duplo começa com o bônus de $150');
  const B = makeEnv(); B.run(100); B.tap(259, 359); B.run(16);
  ok(B.ls['robos.mapa'] == null, 'sem fichas o Galpão Duplo fica trancado');
}

// partida de verdade jogada por um robô simples: monta, ajusta cor e motor, e põe gerador e resfriador
function autoplay(maxOrder) {
  const A = makeEnv(); A.run(100); A.tap(180, 552); A.run(50);
  const plan = [['solda', 2, 0], ['pintura', 4, 0], ['motor', 5, 2], ['gerador', 3, 3], ['chip', 7, 5], ['solda', 2, 2], ['pintura', 4, 2], ['motor', 5, 5], ['resfriador', 3, 2], ['resfriador', 7, 3], ['chip', 7, 7]];
  let k = 0;
  while (!A.st().dead && A.st().n < maxOrder && k++ < 6000) {
    const s = A.st(), api = A.api();
    for (const p of plan) if (s.g[p[1] + p[2] * 8] === null) { if (s.money >= api.MQ[p[0]].cost) api.place(s, p[0], p[1], p[2], 1); break; }
    const L = s.order && s.order.lines.find(l => l.got < l.need);
    if (L) for (const m of s.mach) { if (m.type === 'pintura') m.cor = L.cor; if (m.type === 'motor' && L.motor) m.mode = L.motor; }
    if (!s.order) s.brk = Math.min(s.brk, .1);
    A.run(500);
  }
  return A.st();
}
const P = autoplay(+process.env.PEDIDOS || 12);
ok(P.n >= 6, 'um robô simples chega ao pedido ' + P.n + (P.dead ? ' (fechou)' : '') + ' com $' + P.earned + ' ganhos e reputação ' + P.rep);

console.log(fails ? fails + ' teste(s) falharam' : 'tudo certo');
process.exitCode = fails ? 1 : 0;
