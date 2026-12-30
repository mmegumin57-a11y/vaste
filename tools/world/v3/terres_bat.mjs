// Bâtiments d'une terre nouvelle → <nom>.vpak et build/v4/t_<nom>.json (même contenu que v3.json, fusionné par assembler.py).  MONDE=build/v4/w node tools/world/v3/terres_bat.mjs val   (une terre = un processus : elles se construisent en même temps)
import fs from 'node:fs';
import * as M from './outils.mjs';
import { ancrer, tenus } from './rues.mjs';
const { G, trees, glow, keep, out, J3, gens, sols } = M, nom = process.argv[2], t = Date.now(); G.m.clear(); G.lamps.length = 0; G.tris = 0; trees.length = glow.length = keep.length = 0;
await (await import('./' + (process.argv[3] || nom) + '.mjs'))[nom](); ancrer(); console.log(nom + ' : ' + G.save(new URL(nom + '.vpak', out)));
fs.writeFileSync(new URL('../../../build/v4/t_' + nom + '.json', import.meta.url), JSON.stringify({ arbres: trees, lampes: G.lamps, lueurs: glow, zones: keep, sols, gens, J: J3, fils: tenus, scenes: M.scenes }));
console.log(`${trees.length} arbres, ${G.lamps.length} lampes, ${gens.length} groupes de passants, ${Math.round(G.tris / 1000)} k triangles, ${Date.now() - t} ms`); if (M.rates.length) console.log('sans place : ' + M.rates.map(r => r.join(' ')).join(' ; '));
