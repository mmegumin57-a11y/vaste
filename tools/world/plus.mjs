// Voies ajoutées au réseau : rampe de l'Académie, avenue du Soleil, circuit, jetée, phare, paddock.
import fs from 'node:fs';
import { clamp, sstep, lerp } from './lib.mjs';
const V3 = JSON.parse(fs.readFileSync(new URL('v3/routes.json', import.meta.url))); // routes de la V3 (tools/world/v3/relief.py) ; elles remplacent celles du même nom
const spline = (C, closed, step = 4) => { const n = C.length, g = i => closed ? C[(i + n) % n] : C[clamp(i, 0, n - 1)], o = []; for (let i = 0; i < (closed ? n : n - 1); i++) { const [a, b, c, d] = [g(i - 1), g(i), g(i + 1), g(i + 2)], k = Math.max(1, Math.round(Math.hypot(c[0] - b[0], c[1] - b[1]) / step)); for (let j = 0; j < k; j++) { const t = j / k, t2 = t * t, t3 = t2 * t; o.push([0, 1, 2].map(q => b[q] === undefined ? undefined : 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t2 + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t3))); } } o.push(closed ? o[0].slice() : C[n - 1].slice()); return o; };
export const CIRCUIT = [[2450, 2105], [2560, 2114], [2690, 2110], [2795, 2078], [2856, 2010], [2905, 1930], [2982, 1862], [3000, 1782], [2940, 1727], [2860, 1747], [2802, 1812], [2728, 1838], [2668, 1792], [2690, 1712], [2640, 1656], [2550, 1660], [2500, 1722], [2522, 1800], [2590, 1868], [2580, 1942], [2500, 1966], [2422, 1992], [2394, 2050]];
export const ACAD = [-2760, -260];
export function extraRoads(H) {
  const o = [], add = (id, name, t, w, P) => o.push({ id, name, t, w, p: P.map(p => [p[0], p[1], p[2], p[3] || '']) });
  { // rampe hélicoïdale autour du piton
    const [cx, cz] = ACAD, a0 = Math.atan2(-335 - cz, -2590 - cx), N = 230, turn = 1.13, R = [], Yv = []; for (let i = 0; i <= N; i++) { const t = i / N, a = a0 + t * turn * 2 * Math.PI, y = 31.5 + 72.5 * sstep(-0.02, 1, t * 1.02) * 0.35 + 72.5 * 0.65 * clamp(t * 1.03, 0, 1); let r = 200; while (r > 84 && H(cx + r * Math.cos(a), cz + r * Math.sin(a)) < y) r -= 1; R.push(r); Yv.push(Math.min(y, 104)); }
    const S = R.map((_, i) => { let s = 0, w = 0; for (let j = Math.max(0, i - 14); j <= Math.min(N, i + 14); j++) { s += R[j]; w++; } return s / w; }), P = []; for (let i = 0; i <= N; i++) { const t = i / N, a = a0 + t * turn * 2 * Math.PI, r = lerp(lerp(186, S[i] + 1.5, sstep(0, 0.13, t)), 62, sstep(0.93, 1, t)), x = cx + r * Math.cos(a), z = cz + r * Math.sin(a); P.push([x, Yv[i], z, Yv[i] - H(x, z) > 5 && t < 0.9 ? 'bridge' : '']); } P[0] = [-2590, 31.5, -335, 'bridge']; add('academie', 'Rampe de l’Académie', 'road', 8, P); }
  add('avenue', 'Avenue du Soleil', 'pave', 12, spline([[760, -1640, 460.46], [760, -1700, 464.8], [760, -1770, 470], [760, -1832, 474], [760, -1866, 474.4], [760, -1930, 480.6], [760, -1985, 486], [760, -2010, 486]]).map(p => [p[0], p[2], p[1]]));
  add('circuit', 'Circuit de la Cala', 'track', 13, spline(CIRCUIT, true).map(p => [p[0], 7.25, p[1]]));
  add('paddock', 'Accès circuit', 'road', 8, spline([[2600, 2263], [2597, 2215], [2590, 2160]]).map(p => [p[0], 7.2, p[1]]));
  add('jetee', 'Jetée des Lanternes', 'pave', 9, spline([[2470, 2300, 7.05], [2468, 2360, 7.05], [2462, 2440, 6.6], [2455, 2520, 6.2], [2450, 2575, 6.2]]).map(p => [p[0], p[2], p[1]]));
  { const C = [[1012, 3284], [1015, 3330], [1002, 3400], [978, 3470], [955, 3540]], P = spline(C); add('phare', 'Pointe du Phare', 'road', 7, P.map((p, i) => { const t = i / (P.length - 1); return [p[0], lerp(6.12, Math.max(4.6, 5.2), sstep(0, 1, t)), p[1]]; })); }
  return o.filter(r => !V3.some(q => q.id === r.id)).concat(V3);
}
