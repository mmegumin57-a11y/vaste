// V3, étape 4 : construit toutes les nouvelles structures → v3.vpak et build/v3/v3.json (arbres, lampes, lueurs, passants, sols, repères). Lancer avec MONDE=build/v3/w ; ZONES=capitale,ski pour n'en faire qu'une partie.
import fs from 'node:fs';
import * as M_ from './outils.mjs';
import { G, J, trees, glow, keep, out, J3, gens, sols } from './outils.mjs';
import { ancrer, garder, tenus } from './rues.mjs';
const Z = process.env.ZONES ? process.env.ZONES.split(',') : ['equipement', 'capitale', 'chateau', 'desert', 'ski', 'ile', 'ocean', 'nature', 'vie', 'vie2', 'vie3', 'vie4'], ESSAI = Z.length === 1 && Z[0] === 'ocean'; // ZONES=ocean : ne refait que la mer profonde
G.m.clear(); G.lamps.length = 0; G.tris = 0; trees.length = glow.length = keep.length = 0;
const CO = JSON.parse(fs.readFileSync(new URL('courses.json', out))); for (const [n, c] of Object.entries(CO)) if (c.g !== 'route' || n === 'schuss') for (let i = 0; i < c.p.length; i += 12) M_.reserver(c.p[i] / 100, c.p[i + 2] / 100, n === 'schuss' ? 24 : 20);
let paq = 'v3'; const suivant = n => { if (!(ESSAI && paq === 'v3')) console.log(paq + ' : ' + G.save(new URL(paq + '.vpak', out))); garder(); G.m.clear(); paq = n; }; // trois paquets : les grandes zones, la mer profonde (affichée seulement de près), la nature. GitHub refuse les fichiers de plus de 100 Mo
for (const z of Z) {
  if (z === 'nature') suivant('v3n'); if (z.startsWith('vie')) suivant(z); if (z === 'ocean') { (await import('./ocean.mjs')).surface(); suivant('v3o'); }
  const f = new URL(z + '.mjs', import.meta.url); if (!fs.existsSync(f)) continue; const t = Date.now(), n = G.tris, M = await import(f); M[z](); ancrer(); console.log(`${z} : ${Math.round((G.tris - n) / 1000)} k triangles, ${Date.now() - t} ms`); }
suivant(''); if (ESSAI) process.exit(0);
{ // ni arbre ni rocher dans une salle fermée (salle du trône, bibliothèque, cavernes) : le sol naturel passe parfois dessous
  const dans = t => (J3.salles || []).some(([ax, az, bx, bz, y, h, r]) => { const dx = bx - ax, dz = bz - az, L = dx * dx + dz * dz, k = L ? Math.max(0, Math.min(1, ((t[0] - ax) * dx + (t[1] - az) * dz) / L)) : 0; return Math.hypot(t[0] - ax - dx * k, t[1] - az - dz * k) < r + 5 && t[2] > y - 14 && t[2] < y + h - 1; }); let n = 0; for (let i = trees.length - 1; i >= 0; i--) if (dans(trees[i])) { trees.splice(i, 1); n++; } console.log(n, 'arbres et rochers retirés des salles'); }
fs.writeFileSync(new URL('../../../build/v3/fils.json', import.meta.url), JSON.stringify(tenus)); fs.writeFileSync(new URL('../../../build/v3/scenes.json', import.meta.url), JSON.stringify(M_.scenes)); fs.writeFileSync(new URL('../../../build/v3/v3.json', import.meta.url), JSON.stringify({ arbres: trees, lampes: G.lamps, lueurs: glow, zones: keep, sols, gens, J: J3 })); if (M_.rates.length) console.log('sans place : ' + M_.rates.map(r => r.join(' ')).join(' ; ')); console.log(`${trees.length} arbres, ${G.lamps.length} lampes, ${gens.length} groupes de passants`);
