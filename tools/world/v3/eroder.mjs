// V3 : érosion d'un morceau de montagne (appelé par sommets.py). L'eau creuse des vallons qui se rejoignent, les parois trop raides s'éboulent en cônes, les bancs de roche dure résistent et font des ressauts.
// node eroder.mjs entrée.f32 sortie.f32 largeur hauteur pas tours   (entrée : altitudes, puis dureté 0..1, puis droit de creuser 0..1)
import fs from 'node:fs';
const [, , fi, fo, W_, H_, P_, T_] = process.argv, W = +W_, Hh = +H_, dx = +P_, T = +T_, n = W * Hh, b = fs.readFileSync(fi), A = new Float32Array(b.buffer, b.byteOffset, n * 3), h = Float64Array.from(A.subarray(0, n)), dur = A.subarray(n, 2 * n), lib = A.subarray(2 * n, 3 * n);
const D = [-1, 1, -W, W, -W - 1, -W + 1, W - 1, W + 1], L = [1, 1, 1, 1, Math.SQRT2, Math.SQRT2, Math.SQRT2, Math.SQRT2].map(v => v * dx), rec = new Int32Array(n), len = new Float32Array(n), nd = new Int32Array(n + 1), don = new Int32Array(n), pile = new Int32Array(n), aire = new Float64Array(n), lap = new Float64Array(n);
let gr = 12345; const al = Float32Array.from({ length: 65536 }, () => (gr = gr * 16807 % 2147483647) / 2147483647); // un peu de hasard : sans lui, l'eau descend en lignes parallèles
const bord = i => { const x = i % W; return x === 0 || x === W - 1 || i < W || i >= n - W; };
for (let t = 0; t < T; t++) {
  for (let i = 0; i < n; i++) { rec[i] = i; len[i] = 1; if (bord(i) || h[i] < 1) continue; let g = 0; for (let k = 0; k < 8; k++) { const s = (h[i] - h[i + D[k]]) / L[k] * (1 + .5 * al[(i * 8 + k * 977 + t * 7919) & 65535]); if (s > g) { g = s; rec[i] = i + D[k]; len[i] = L[k]; } } }
  nd.fill(0); for (let i = 0; i < n; i++) if (rec[i] !== i) nd[rec[i] + 1]++; for (let i = 0; i < n; i++) nd[i + 1] += nd[i]; { const c = nd.slice(); for (let i = 0; i < n; i++) if (rec[i] !== i) don[c[rec[i]]++] = i; }
  let q = 0; for (let i = 0; i < n; i++) if (rec[i] === i) { let d = q; pile[q++] = i; while (d < q) { const e = pile[d++]; for (let k = nd[e]; k < nd[e + 1]; k++) pile[q++] = don[k]; } }
  aire.fill(dx * dx); for (let k = q - 1; k >= 0; k--) { const i = pile[k]; if (rec[i] !== i) aire[rec[i]] += aire[i]; }
  for (let k = 0; k < q; k++) { const i = pile[k], r = rec[i]; if (r === i) continue; const F = .0125 * Math.sqrt(Math.min(Math.max(0, aire[i] - 1100), 12e4)) / len[i] * dx * (1.25 - dur[i]) * lib[i]; h[i] = Math.max((h[i] + F * h[r]) / (1 + F), h[r]); }
  for (let i = W + 1; i < n - W - 1; i++) lap[i] = lib[i] < .02 || bord(i) ? 0 : (h[i - 1] + h[i + 1] + h[i - W] + h[i + W] - 4 * h[i]) * .03 * lib[i] * (1.3 - dur[i]); for (let i = W + 1; i < n - W - 1; i++) h[i] += lap[i]; // les croupes s'arrondissent
  for (let p = 0; p < 2; p++) for (let i = W + 1; i < n - W - 1; i++) { if (lib[i] < .02 || bord(i)) continue; /* sans bord(i), la fin d'une ligne s'écoulait dans le début de la suivante, au niveau de la mer */ let g = 0, j = -1, l = 1; for (let k = 0; k < 8; k++) { const s = (h[i] - h[i + D[k]]) / L[k]; if (s > g) { g = s; j = i + D[k]; l = L[k]; } } const m = .95 + 1.5 * dur[i]; if (g > m) { const v = (g - m) * l * .22 * lib[i]; h[i] -= v; h[j] += v * lib[j]; } } // éboulement
}
fs.writeFileSync(fo, Buffer.from(Float32Array.from(h).buffer));
