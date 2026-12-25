// node rodar.mjs mapa   -> grava mapa/Mapa.model.json
// node rodar.mjs partida [semente] -> um robô joga os 5 dias num Roblox de mentira
// node rodar.mjs regras            -> confere as regras uma por uma
import fs from 'node:fs';
import path from 'node:path';
import { Lua } from '@luau-rs/luau';
import { unpack } from 'msgpackr';

const aqui = import.meta.dirname;
const base = path.join(aqui, '..');

// A base oficial de classes vem com o Rojo (cargo install rojo).
function baseRoblox() {
  if (process.env.RBX_DB) return process.env.RBX_DB;
  const reg = path.join(process.env.HOME, '.cargo/registry/src');
  for (const r of fs.readdirSync(reg)) for (const d of fs.readdirSync(path.join(reg, r)))
    if (d.startsWith('rbx_reflection_database')) return path.join(reg, r, d, 'database.msgpack');
  throw new Error('instale o Rojo: cargo install rojo');
}
const db = unpack(fs.readFileSync(baseRoblox()));
if (process.argv[2] === 'db') { console.log(JSON.stringify(Object.entries(db[2]).slice(0, 1)).slice(0, 600)); process.exit(); }

const q = s => JSON.stringify(s);
// classe = [nome, marcas, pai, propriedades], propriedade = [nome, acesso, { tipo }]
const classes = Object.entries(db[1]).map(([n, c]) => {
  const props = Object.entries(c[3]).map(([p, d]) => {
    const [k, v] = Object.entries(d[2])[0];
    return `[${q(p)}]={${k === 'Enum' ? 'enum' : 'tipo'}=${q(v)}}`;
  });
  return `[${q(n)}]={pai=${c[2] ? q(c[2]) : 'nil'},props={${props}}}`;
});
const enums = Object.entries(db[2]).map(([n, e]) => `[${q(n)}]={${Object.entries(e[1]).map(([k, v]) => `[${q(k)}]=${v}`)}}`);

const modulos = [];
for (const p of ['compartilhado', 'servidor', 'cliente']) for (const f of fs.readdirSync(path.join(base, 'src', p)))
  modulos.push([`${p}/${f}`, fs.readFileSync(path.join(base, 'src', p, f), 'utf8')]);

const lua = await Lua.create();
lua.globals.set('print', lua.createFunction((...a) => console.log(...a.map(String)), { args: [String] }));
lua.execute(`CLASSES={${classes.join(',\n')}}\nENUMS={${enums.join(',\n')}}\nMODULOS={}\nSEMENTE=${Number(process.argv[3] ?? 8)}\nMODO=${q(process.argv[2])}`);
for (const [n, src] of modulos) lua.execute(`MODULOS[${q(n)}]=function(script)\n${src}\nend`.replace('function(script)\n', 'function(script) '), { name: n });
const cola = f => fs.readFileSync(path.join(aqui, f), 'utf8');

if (process.argv[2] === 'mapa') {
  const json = lua.execute(cola('roblox.luau') + '\n' + `
    SIM.remotos()
    SIM.montar("compartilhado", game:GetService("ReplicatedStorage"), "Compartilhado")
    local s = SIM.montar("servidor", game:GetService("ServerScriptService"), "Setor30")
    local mapa = require(s.Construtor).tudo(workspace)
    print("peças no mapa: " .. #mapa:GetDescendants())
    return SIM.exportar(mapa)`)[0];
  fs.mkdirSync(path.join(base, 'mapa'), { recursive: true });
  fs.writeFileSync(path.join(base, 'mapa/Mapa.model.json'), json + '\n');
} else {
  const [ok] = lua.execute(cola('roblox.luau') + '\n' + cola('teste.luau'));
  process.exit(ok ? 0 : 1);
}
