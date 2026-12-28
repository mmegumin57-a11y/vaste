// V3, étape 4 : construit toutes les nouvelles structures → v3.vpak et build/v3/v3.json (arbres, lampes, lueurs, passants, sols, repères). Lancer avec MONDE=build/v3/w ; ZONES=capitale,ski pour n'en faire qu'une partie.
import fs from 'node:fs';
import * as M_ from './outils.mjs';
import { G, J, trees, glow, keep, out, J3, gens, sols } from './outils.mjs';
const Z = process.env.ZONES ? process.env.ZONES.split(',') : ['capitale', 'chateau', 'desert', 'ski', 'ile', 'nature'];
G.m.clear(); G.lamps.length = 0; G.tris = 0; trees.length = glow.length = keep.length = 0;
const CO = JSON.parse(fs.readFileSync(new URL('courses.json', out))); for (const [n, c] of Object.entries(CO)) if (c.g !== 'route' || n === 'schuss') for (let i = 0; i < c.p.length; i += 12) M_.reserver(c.p[i] / 100, c.p[i + 2] / 100, n === 'schuss' ? 24 : 20);
let n2 = false; // deux paquets, les grandes zones puis la nature : GitHub refuse les fichiers de plus de 100 Mo
for (const z of Z) {
  if (z === 'nature') { console.log('v3 : ' + G.save(new URL('v3.vpak', out))); G.m.clear(); n2 = true; }
  const f = new URL(z + '.mjs', import.meta.url); if (!fs.existsSync(f)) continue; const t = Date.now(), n = G.tris, M = await import(f); M[z](); console.log(`${z} : ${Math.round((G.tris - n) / 1000)} k triangles, ${Date.now() - t} ms`); }
console.log((n2 ? 'v3n : ' : 'v3 : ') + G.save(new URL(n2 ? 'v3n.vpak' : 'v3.vpak', out)));
fs.writeFileSync(new URL('../../../build/v3/scenes.json', import.meta.url), JSON.stringify(M_.scenes)); fs.writeFileSync(new URL('../../../build/v3/v3.json', import.meta.url), JSON.stringify({ arbres: trees, lampes: G.lamps, lueurs: glow, zones: keep, sols, gens, J: J3 })); if (M_.rates.length) console.log('sans place : ' + M_.rates.map(r => r.join(' ')).join(' ; ')); console.log(`${trees.length} arbres, ${G.lamps.length} lampes, ${gens.length} groupes de passants`);
