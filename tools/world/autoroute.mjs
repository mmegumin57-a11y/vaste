// Autoroute à deux chaussées (route « dc » de voies.py) : enrobé et marquages, glissière centrale en béton, tunnels à deux tubes, viaduc à haubans. Appelé par infra.mjs.
import { S, V } from './geo.mjs';
const NEUF = [46, 255, 255], W3 = [255, 255, 255], BL = [236, 236, 230], clamp = (v, a, b) => Math.max(a, Math.min(b, v)), lerp = (a, b, t) => a + (b - a) * t;
// percement du relief à l'entrée d'un tunnel : x, z, axe, altitude, pente, demi-largeur, hauteur, courbure, longueur (jusqu'à ce que la montagne passe au-dessus de la voûte)
export function percer(H, pos, L, d, g, t, demi, haut) {
  let lg = 12; for (let q = 0; q < L / 2 + 6 && q < 130; q += 2) { const f = pos(d > 0 ? q : L - q); if ([-1, -.5, 0, .5, 1].some(u => H(f.c[0] + f.r[0] * u * demi, f.c[2] + f.r[2] * u * demi) - f.c[1] < haut + 1.2)) lg = Math.max(lg, q); } lg = Math.min(lg + 4, L); const f0 = pos(d > 0 ? 0 : L), f = pos(d > 0 ? lg : L - lg), e = [f.c[0] - g[0], f.c[2] - g[2]];
  return [g[0], g[2], t[0], t[2], f0.c[1], (f.c[1] - f0.c[1]) / lg, demi, haut, (-e[0] * t[2] + e[1] * t[0]) / (lg * lg), lg];
}
// état de l'enrobé, de 0 (neuf) à 250 (très usé), par route ; 255 : au hasard, comme les anciennes routes
export const ETAT = { etoiles: 40, littoral: 34, levant: 70, levant_sud: 120, aerodrome_sud: 90, erables: 175, moulins: 200, sylve: 235, rp_arkaine: 60, rp_etoiles: 40 }, etat = r => r.br ? 62 : ETAT[r.id] ?? 255;
export const VOIES = { bord: 1.05, ligne: 4.85, rive: 8.45 }; // distances à l'axe (m) : bord gauche, entre les deux voies, bande d'arrêt d'urgence
export function chaussee(G, { a, b, at, strip, lerpF, hw, tun, ferme, cote }) { // un tronçon : a et b, deux repères de la route ; ferme(u) : rien d'autre au bord ; cote : chaussées à dessiner
  const y = u => .03 * (1 - Math.abs(u) / hw);
  for (const s of cote) {
    const du = () => s * 1.25; s > 0 ? strip('road', a, b, 0, hw, .03, 0, S.ASPHALT, NEUF, { seed: 2, p1: 72, p2: tun ? 2 : 0, du }) : strip('road', a, b, -hw, 0, 0, .03, S.ASPHALT, NEUF, { seed: 2, p1: 72, p2: tun ? 2 : 0, du });
    const plein = (u, w) => strip('road', a, b, s * u - w / 2, s * u + w / 2, y(u) + .014, y(u) + .014, S.PAINT, BL), tirets = (u, w, on, per, L = 'road') => { for (let q = Math.floor(a.s / per) * per; q < b.s; q += per) { const x0 = Math.max(q, a.s), x1 = Math.min(q + on, b.s); if (x1 - x0 < .05) continue; const l = b.s - a.s; strip(L, lerpF(a, b, (x0 - a.s) / l), lerpF(a, b, (x1 - a.s) / l), s * u - w / 2, s * u + w / 2, y(u) + .02, y(u) + .02, S.PAINT, BL); } };
    plein(VOIES.bord, .22); tirets(VOIES.ligne, .16, 3, 13); if (ferme(s * (hw + .5))) tirets(VOIES.rive, .24, 39, 52); else tirets(VOIES.rive, .42, 3, 7);
  }
  G.coll(at(a, hw, 0), at(b, hw, 0), at(b, -hw, 0), at(a, -hw, 0));
  if (tun) return; const P = [[-.31, 0], [-.31, .09], [-.13, .34], [-.09, .86], [.09, .86], [.13, .34], [.31, .09], [.31, 0]]; // séparateur en béton
  for (let q = 0; q < 7; q++) { const [u0, y0] = P[q], [u1, y1] = P[q + 1]; G.quad('road', at(b, u0, y0), at(a, u0, y0), at(a, u1, y1), at(b, u1, y1), S.CONCRETE, [214, 212, 206], [[b.s, u0 + y0], [a.s, u0 + y0], [a.s, u1 + y1], [b.s, u1 + y1]]); }
  for (const s of [-1, 1]) { const A = at(a, s * .32, 0), B = at(b, s * .32, 0), C = at(b, s * .12, 1.1), D = at(a, s * .12, 1.1); s > 0 ? G.coll(A, D, C, B) : G.coll(A, B, C, D); }
}
export function tunnel(G, { A, at, hw, H, holes, pos, L }) { // deux tubes séparés par un mur, carrelage clair en bas, voûte sombre, deux rampes de lumière
  const N = 8, x1 = hw + .95, xm = (.55 + x1) / 2, rx = (x1 - .55) / 2, hp = 4.1, hv = 3.3, tube = (f, s) => { const o = [[x1, -.1], [x1, hp]]; for (let j = 1; j < N; j++) { const t = Math.PI * j / N; o.push([xm + rx * Math.cos(t), hp + hv * Math.sin(t)]); } o.push([.55, hp], [.55, -.1]); return (s > 0 ? o : o.slice().reverse().map(([u, y]) => [-u, y])).map(([u, y]) => at(f, u, y)); };
  for (let j = 0; j < A.length - 1; j++) for (const s of [1, -1]) {
    const a = tube(A[j], s), b = tube(A[j + 1], s), n = a.length; for (let k = 0; k < n - 1; k++) { const mur = k === 0 || k === n - 2, v0 = mur ? 0 : 4 + k * 1.6, v1 = mur ? 4.2 : 5.6 + k * 1.6; G.quad('road', b[k], a[k], a[k + 1], b[k + 1], mur ? S.PAINTED : S.CONCRETE, mur ? [212, 214, 210] : [128, 128, 126], [[A[j + 1].s, v0], [A[j].s, v0], [A[j].s, v1], [A[j + 1].s, v1]], { ao: 60, seed: mur ? 110 : 7 }); if (mur || k % 3 === 1) G.coll(a[k], b[k], b[Math.min(n - 1, mur ? k + 1 : k + 3)], a[Math.min(n - 1, mur ? k + 1 : k + 3)]); }
    const f = A[j], g = A[j + 1], i0 = s * hw, i1 = s * x1; if (s > 0) { G.quad('road', at(g, i0, -.05), at(f, i0, -.05), at(f, i0, .18), at(g, i0, .18), S.CONCRETE, [190, 188, 180]); G.quad('road', at(g, i0, .18), at(f, i0, .18), at(f, i1, .18), at(g, i1, .18), S.CONCRETE, [170, 168, 162], null, { n: [0, 1, 0], ao: 170 }); G.coll(at(f, i1, .18), at(g, i1, .18), at(g, i0, .18), at(f, i0, .18)); } else { G.quad('road', at(f, i0, -.05), at(g, i0, -.05), at(g, i0, .18), at(f, i0, .18), S.CONCRETE, [190, 188, 180]); G.quad('road', at(f, i0, .18), at(g, i0, .18), at(g, i1, .18), at(f, i1, .18), S.CONCRETE, [170, 168, 162], null, { n: [0, 1, 0], ao: 170 }); G.coll(at(f, i0, .18), at(g, i0, .18), at(g, i1, .18), at(f, i1, .18)); }
  }
  for (let q = 4; q < L; q += 7) { const f = pos(q); for (const s of [1, -1]) { for (const u of [3.2, 8.6]) G.box('road', at(f, s * u, 6.55), f.r, f.t, .34, .14, 2.8, S.TUNNELLAMP, [255, 236, 206], { bottom: true }); if (Math.round(q / 7) % 6 === 3) G.box('road', at(f, s * (x1 - .12), 1.0), f.r, f.t, .16, 1.5, 1.1, S.PANEL && S.PAINTED, [186, 24, 26], { seed: 90 }); } }
  for (const [f, d] of [[A[0], 1], [A[A.length - 1], -1]]) { // têtes : mur de béton clair, deux ouvertures, galerie jusqu'à la montagne
    const t = V.mul(f.t, d), g = V.add(f.c, t, -.6), n_ = holes.push(percer(H, pos, L, d, g, t, hw + 1.7, 8.1));
    const w = hw + 2.2, h = 8.6, CL = [198, 194, 184]; for (let q = 0; q < 24; q += 4) { let a = pos(d > 0 ? q : L - q), b = pos(d > 0 ? q + 4 : L - q - 4); if (d < 0) [a, b] = [b, a]; const T = [at(a, w, h), at(b, w, h), at(b, -w, h), at(a, -w, h)], R = [at(a, w, -1.5), at(b, w, -1.5), at(b, w, h), at(a, w, h)], Q = [at(b, -w, -1.5), at(a, -w, -1.5), at(a, -w, h), at(b, -w, h)]; G.quad('base', ...T, S.CONCRETE, CL); G.quad('base', ...R, S.CONCRETE, CL); G.quad('base', ...Q, S.CONCRETE, CL); G.coll(...T); G.coll(...R); G.coll(...Q); }
    const o = { c: V.add(f.c, t, -1.2), r: f.r, T: f.T, t: f.t, s: f.s }, W2 = hw + 9, Ht = 12.4, pen = u => Ht - Math.max(0, Math.abs(u) - hw + 1) * .55, back = V.mul(t, 3.4), bj = V.mul(t, 1.25), F = (p, q, r, s) => d > 0 ? G.quad('base', s, r, q, p, S.CONCRETE, [206, 203, 194]) : G.quad('base', p, q, r, s, S.CONCRETE, [206, 203, 194]);
    for (const s of [1, -1]) { const ip = tube(o, s), n = ip.length, op = ip.map((p, k) => { const e = k / (n - 1), u = s > 0 ? lerp(W2, 0, e) : lerp(0, -W2, e), bas = k === 0 || k === n - 1; return at(o, s > 0 ? (k < 2 ? W2 : k > n - 3 ? 0 : u) : (k < 2 ? 0 : k > n - 3 ? -W2 : u), bas ? -1.5 : pen(u) * ((s > 0 ? k === 1 : k === n - 2) ? .55 : 1)); }); for (let k = 0; k < n - 1; k++) { F(ip[k], ip[k + 1], op[k + 1], op[k]); const I = [ip[k + 1], ip[k], V.add(ip[k], bj), V.add(ip[k + 1], bj)]; d < 0 ? G.quad('base', ...I, S.CONCRETE, [176, 172, 164], null, { ao: 130 }) : G.quad('base', I[3], I[2], I[1], I[0], S.CONCRETE, [176, 172, 164], null, { ao: 130 }); if (k > 0 && k < n - 2) { const T = [op[k], op[k + 1], V.add(op[k + 1], back), V.add(op[k], back)]; d < 0 ? G.quad('base', ...T, S.CONCRETE, [190, 187, 178]) : G.quad('base', T[3], T[2], T[1], T[0], S.CONCRETE, [190, 187, 178]); } } }
    for (const s of [-1, 1]) { const E = [at(o, s * W2, -4), V.add(at(o, s * W2, -4), back), V.add(at(o, s * W2, pen(W2)), back), at(o, s * W2, pen(W2))]; (s > 0) === (d > 0) ? G.quad('base', ...E, S.CONCRETE, [190, 187, 178]) : G.quad('base', E[1], E[0], E[3], E[2], S.CONCRETE, [190, 187, 178]); }
  }
}
export function haubans(G, { at, H, hw, pos, L, s0 }) { // grand viaduc : fines piles, pylônes en A au-dessus du tablier, nappes de câbles au milieu et sur les bords
  const n = Math.max(2, Math.round(L / 200)), l = L / n, hT = 74, C = [226, 226, 222], col = [214, 213, 208], lampes = [];
  for (let i = 0; i < n; i++) { const q0 = (i + .5) * l, f = pos(q0), g = H(f.c[0], f.c[2]), h = f.c[1] - 2.9 - g; if (h < 6) continue;
    for (const s of [-1, 1]) { const u = s * (hw * .5); G.box('base', at(f, u, g - f.c[1] - 4), f.r, f.t, 6.2, h * .62 + 4, 8.5, S.CONCRETE, col, { taper: .78, coll: true, top: false }); G.box('base', at(f, u, g - f.c[1] + h * .62), f.r, f.t, 4.83, h * .38, 6.6, S.CONCRETE, col, { taper: .86, top: false }); }
    G.box('base', at(f, 0, -4.6), f.r, f.t, hw * 2 + 5.6, 1.9, 6.4, S.CONCRETE, col, { bottom: true });
    const J = [[hw + 2.7, -4.4, 3.2], [hw + 2.2, 7, 2.7], [hw * .55, 36, 2.3], [.9, 58, 1.9]]; for (const s of [-1, 1]) for (let k = 0; k < 3; k++) { const [u0, y0, w0] = J[k], [u1, y1, w1] = J[k + 1], R = (u, y, w) => [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([x, z]) => V.add(at(f, s * u + x * w * .38, y), f.t, z * w * .8)), A = R(u0, y0, w0), B = R(u1, y1, w1); for (let m = 0; m < 4; m++) { const j = (m + 1) % 4; G.quad('base', A[j], A[m], B[m], B[j], S.CONCRETE, C, null, { at: f.c }); if (k < 2) { G.coll(A[j], A[m], B[m], B[j]); } } }
    G.box('base', at(f, 0, 57), f.r, f.t, 3.4, hT - 57, 3.2, S.CONCRETE, C, { taper: .5 }); lampes.push(at(f, 0, hT + .6));
    for (let k = 1; k <= 8; k++) for (const e of [-1, 1]) { const d = pos(clamp(q0 + e * l * .47 * k / 8, 0, L)); for (const s of [-1, 1]) G.tube('base', [at(f, s * .5, 56 + k * 1.9), at(d, s * (hw + .55), .4)], .13, 4, S.PAINTED, [240, 240, 238], { at: V.mix(f.c, d.c, .5), seed: 90 }); }
  }
  for (const p of lampes) G.lamp(p, 3);
}
