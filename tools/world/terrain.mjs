// Étape 1 : relief macro 2048² (4 m), biomes, érosion. Sortie : build/world/{h2048.f32,bw2048.u8,coast.f32}
import fs from 'node:fs';
import { Pool, shared, serveKernels, isMainThread, HALF, WORLD, clamp, lerp, sstep, gauss, smin, noise, fbm, ridged, worley, rng, streamPower } from './lib.mjs';

export const N = 2048, C = WORLD / N;
export const BI = { PLAINS: 0, CITY: 1, DESERT: 2, SNOW: 3, LAKE: 4, GOLD: 5, BEACH: 6, JUNGLE: 7, VOLC: 8 };
// centre, rayons, rotation, biais de taille
const REG = [[120, 420, 1180, 980, 0.3, 0], [230, 2380, 1000, 720, 0.1, 0.02], [2750, -150, 1300, 1450, 0.25, 0.02], [-1750, -2650, 1900, 980, -0.42, 0.05], [-2720, -330, 980, 1120, 0.2, 0.02], [720, -1800, 1280, 930, 0.22, 0.03], [2480, 2230, 1250, 800, -0.25, 0], [-2050, 1950, 1330, 1020, -0.3, 0.02], [3000, -2780, 1050, 1050, 0, 0.12]];
export const LAKE_Y = 26, PLATEAU_Y = 400, CITY_Y = 6;
export const VOLC = [2980, -2800], GARAGE = [100, 380], SPIRE = [-2760, -260], TREE = [760, -2080], AIRPORT = { x: 1330, z: 1500, hw: 720, hh: 140, rot: -0.35, y: 38 };
export const KARST = [[2350, 2960, 85, 120], [2620, 3180, 70, 165], [2880, 2900, 105, 95], [3080, 3190, 60, 140], [3300, 2860, 75, 110], [2090, 3230, 60, 90], [2520, 3480, 90, 130], [3420, 3260, 65, 80], [1850, 3420, 50, 70], [2950, 3520, 55, 105]];
export const canyonZ = x => -760 + 190 * Math.sin(x / 350 + 0.6) + 85 * Math.sin(x / 141 + 1.3) + 0.10 * (x - 2600);

function regions(x, z, out) { // marge signée (>0 à l'intérieur) pour chaque biome
  const wx = x + 430 * fbm(x / 1500, z / 1500, 3, 11) + 170 * fbm(x / 430, z / 430, 4, 12), wz = z + 430 * fbm(x / 1500, z / 1500, 3, 23) + 170 * fbm(x / 430, z / 430, 4, 24);
  let m1 = 9, m2 = 9, k = 0; const d = out;
  for (let i = 0; i < 9; i++) { const r = REG[i]; const ca = Math.cos(r[4]), sa = Math.sin(r[4]), px = wx - r[0], pz = wz - r[1]; d[i] = Math.hypot((px * ca + pz * sa) / r[2], (-px * sa + pz * ca) / r[3]) - r[5]; if (d[i] < m1) { m2 = m1; m1 = d[i]; k = i; } else if (d[i] < m2) m2 = d[i]; }
  for (let i = 0; i < 9; i++) d[i] = (i === k ? m2 : m1) - d[i];
  return k;
}
export function coastDist(x, z) {
  const p = 2.55, r = Math.pow(Math.pow(Math.abs(x + 60), p) + Math.pow(Math.abs(z - 40), p), 1 / p), n1 = fbm(x / 1500, z / 1500, 3, 41), n2 = fbm(x / 420, z / 420, 4, 43), n3 = fbm(x / 130, z / 130, 3, 45);
  let L = 3610 - r + 520 * n1 + 150 * n2 + 34 * n3;
  const bay = (cx, cz, rx, rz) => (Math.hypot((x - cx) / rx, (z - cz) / rz) - 1) * Math.min(rx, rz) + 95 * n2 + 24 * n3;
  L = smin(L, bay(20, 3640, 900, 720), 90);            // baie de Port-Solane
  L = smin(L, bay(2650, 3230, 1200, 640), 120);        // lagon
  L = smin(L, bay(-3900, 1050, 620, 330), 90);         // golfe ouest
  L = smin(L, bay(3180, -3050, 1720, 1560), 80);       // détroit de Cendre
  L = smin(L, bay(-3350, -3250, 700, 420), 80);        // fjord nord-ouest
  L = smin(L, bay(4050, -640, 620, 230), 60);          // embouchure du canyon
  const v = 1010 - Math.hypot(x - VOLC[0], (z - VOLC[1]) * 1.06) + 170 * n1 + 110 * n2 + 24 * n3; if (v > L) L = v; // île du volcan
  const isl = (cx, cz, q) => { const d = q - Math.hypot(x - cx, z - cz) + 60 * n2 + 20 * n3; if (d > L) L = d; };
  isl(-3560, 2980, 260); isl(-900, 3700, 190); isl(3680, 1350, 170); isl(1180, -3820, 150); isl(-3820, -1500, 160);
  return L;
}
const terrace = (h, s, k) => { const q = h / s, f = Math.floor(q), t = q - f; return (f + (t < k ? 0.12 * t / k : 0.12 + 0.88 * sstep(k, 1, t))) * s; };

const kernels = {
  macro(b, a, e) {
    const H = new Float32Array(b.H), U = new Float32Array(b.U), BW = new Uint8Array(b.BW), CO = new Float32Array(b.CO), m = new Float64Array(9), w = new Float64Array(9);
    for (let j = a; j < e; j++) for (let i = 0; i < N; i++) {
      const o = j * N + i, x = -HALF + i * C, z = -HALF + j * C; regions(x, z, m); const L = coastDist(x, z); CO[o] = L;
      let s = 0; for (let k = 0; k < 9; k++) { w[k] = sstep(-0.12, 0.12, m[k]); s += w[k]; } for (let k = 0; k < 9; k++) BW[o * 9 + k] = Math.round(255 * w[k] / s);
      s = 0; for (let k = 0; k < 9; k++) { w[k] = sstep(-0.34, 0.34, m[k]); s += w[k]; } for (let k = 0; k < 9; k++) w[k] /= s;
      // hauteurs propres à chaque biome
      const hp = 62 + 46 * fbm(x / 980, z / 980, 4, 101) + 9 * fbm(x / 230, z / 230, 3, 103);
      const hd = 92 + 26 * fbm(x / 900, z / 900, 3, 105);
      const jr = ridged(x / 760, z / 760, 5, 107), hj = 62 + 175 * Math.pow(jr, 1.7) + 14 * fbm(x / 160, z / 160, 3, 109);
      const hv = 95 + 30 * fbm(x / 700, z / 700, 4, 111);
      let h = w[0] * hp + w[1] * CITY_Y + w[2] * hd + w[3] * 230 + w[4] * 165 + w[5] * 300 + w[6] * 7 + w[7] * hj + w[8] * hv;
      // crête qui cache le lac côté plaines et jungle : c'est elle qui rend la révélation possible
      h += 178 * gauss((m[4] + 0.15) / 0.17) * sstep(-3200, -2300, x + z * 0.35) * (0.75 + 0.5 * fbm(x / 340, z / 340, 3, 113)) * sstep(-1500, -900, z);
      // désert : mesas stratifiées, dunes, canyon
      const wd = sstep(-0.05, 0.25, m[2]);
      if (wd > 0) {
        const nmask = sstep(250, -420, z + 260 * fbm(x / 500, z / 500, 3, 121)), f = fbm(x / 430, z / 430, 4, 123);
        const mesa = sstep(0.10, 0.17, f) * (95 + 60 * sstep(0.2, 0.45, f)) + 30 * sstep(-0.05, 0.1, f);
        const u = (x * 0.86 + z * 0.5) / 190 + 1.3 * fbm(x / 420, z / 420, 3, 125), v = (-x * 0.5 + z * 0.86) / 620;
        const dn = 1 - Math.abs(noise(u, v, 127)) * 1.35, dune = 44 * Math.pow(clamp(dn, 0, 1), 2.6) + 9 * fbm(x / 90, z / 90, 2, 129);
        h += wd * (nmask * terrace(mesa, 27, 0.62) + (1 - nmask) * dune * sstep(-0.02, 0.3, m[2]));
      }
      const wall = gauss((m[2] - 0.01) / 0.085) * sstep(-1500, -1000, z) * sstep(1300, 900, z) * sstep(2400, 1800, x); // muraille rouge plaines/désert
      h += wall * terrace(105 + 50 * fbm(x / 260, z / 260, 3, 131), 24, 0.6);
      if (x > 1350) { const dz = Math.abs(z - canyonZ(x)) + 22 * fbm(x / 110, z / 110, 3, 133), open = sstep(1380, 1850, x); const fl = 4 + 5 * fbm(x / 80, z / 80, 2, 135) - 7 * sstep(3300, 3800, x), rim = Math.max(h, 0), t = clamp((dz - 48) / 118, 0, 1); if (t < 1) h = lerp(h, Math.min(h, fl + terrace((rim - fl) * Math.pow(t, 0.8), 24, 0.5) * (t > 0.97 ? 1 : 1)), open * (1 - sstep(0.93, 1, t))); }
      // plateau doré : escarpement net, rampe large au sud-est pour la route
      const ramp = sstep(330, 640, x) * sstep(1420, 1180, x) * sstep(-1650, -1250, z), nz = 0.05 * fbm(x / 190, z / 190, 4, 137);
      const tp = sstep(lerp(-0.05, -1.35, ramp), lerp(0.10, 0.10, ramp), m[5] + nz * (1 - ramp));
      const dt = Math.hypot(x - TREE[0], (z - TREE[1]) * 1.1), out = sstep(0.24, 0.34, fbm(x / 170, z / 170, 4, 138)); h = lerp(h, PLATEAU_Y - 14 + 34 * fbm(x / 640, z / 640, 4, 139) + 30 * sstep(-0.05, 0.4, m[5]) + 22 * out + 58 * sstep(560, 330, dt + 50 * fbm(x / 150, z / 150, 3, 140)), tp);
      // bassin du lac : falaises, fond plat, îlots
      const isl = fbm(x / 210, z / 210, 4, 143), fl = LAKE_Y - 3.2 + 15 * sstep(0.18, 0.5, isl) - 4 * sstep(0.0, -0.4, isl);
      const tl = sstep(0.01, 0.15, m[4] + 0.055 * fbm(x / 170, z / 170, 4, 145)) * sstep(130, 420, L);
      h = lerp(h, fl, tl);
      const ds = Math.hypot(x - SPIRE[0], z - SPIRE[1]) + 16 * fbm(x / 60, z / 60, 3, 147); h = Math.max(h, lerp(104, 16, Math.pow(sstep(105, 205, ds), 0.55)) * (ds < 230 ? 1 : 0)); // piton de l'Académie
      // volcan
      const rv = Math.hypot(x - VOLC[0], z - VOLC[1]), an = Math.atan2(z - VOLC[1], x - VOLC[0]);
      if (rv < 1300) { const g = 1 + 0.10 * noise(an * 5.2 + 40, rv / 900, 149) * sstep(120, 600, rv), q = clamp(1 - rv / (1120 * g), 0, 1), cone = 860 * Math.pow(q, 1.7); h = Math.max(h * (1 - 0.6 * q), 0) + cone; if (rv < 172) h = lerp(560, h, sstep(96, 172, rv + 9 * noise(an * 3, 2, 151))); }
      // aplats : colline du garage, ville, aéroport
      const dg = Math.hypot(x - GARAGE[0], z - GARAGE[1]); h = lerp(h, 112, sstep(640, 70, dg));
      h = lerp(h, CITY_Y, sstep(-0.02, 0.16, m[1]) * sstep(-20, 60, L));
      const ca = Math.cos(AIRPORT.rot), sa = Math.sin(AIRPORT.rot), ax = (x - AIRPORT.x) * ca - (z - AIRPORT.z) * sa, az = (x - AIRPORT.x) * sa + (z - AIRPORT.z) * ca;
      h = lerp(h, AIRPORT.y, sstep(150, 10, Math.hypot(Math.max(0, Math.abs(ax) - AIRPORT.hw), Math.max(0, Math.abs(az) - AIRPORT.hh))));
      // littoral
      const soft = clamp(sstep(-0.1, 0.12, m[6]) + sstep(-0.1, 0.1, m[1]), 0, 1); // plage / quais : pente douce ; ailleurs : falaise
      if (L > 0) { const gentle = Math.min(h, 0.6 + 0.052 * L), cliff = h * (0.10 + 0.90 * Math.pow(sstep(-12, 95 + 40 * fbm(x / 120, z / 120, 2, 153), L), 0.7)); h = lerp(cliff, gentle, soft * sstep(420, 120, L)); }
      else { const lag = sstep(-0.25, 0.1, m[6]), D = -L; const shallow = 0.7 + 0.013 * D + 5 * sstep(420, 900, D) + 2.2 * Math.max(0, fbm(x / 130, z / 130, 3, 155)), deep = 1.5 + 0.075 * D + 30 * sstep(200, 700, D); h = -Math.min(lerp(deep, shallow, lag), 95) ; }
      for (const k of KARST) { const dk = Math.hypot(x - k[0], z - k[1]) + 17 * fbm(x / 48, z / 48, 3, 157), t = sstep(k[2] * 1.12, k[2] * 0.62, dk); if (t > 0) h = lerp(h, k[3] * (0.86 + 0.2 * fbm(x / 40, z / 40, 3, 159)), Math.pow(t, 0.75)); }
      H[o] = h; U[o] = sstep(-0.20, 0.42, m[3] + 0.05 * fbm(x / 300, z / 300, 3, 161)) * sstep(20, 420, L) * (1 - tl) * (0.72 + 0.55 * (0.5 + 0.5 * fbm(x / 640, z / 640, 3, 163)));
    }
  },
  droplets(b, a, e, { seed, count, rows }) { // érosion hydraulique par gouttes (écritures concurrentes sans conséquence visible)
    const H = new Float32Array(b.H), MK = new Float32Array(b.MK), R = rng(seed + a * 7919), nD = Math.round(count * (e - a) / rows), inertia = 0.06, capK = 5, dep = 0.28, ero = 0.32, evap = 0.018, grav = 5;
    for (let q = 0; q < nD; q++) {
      let x = R() * (N - 3) + 1, z = a + R() * (e - a); z = clamp(z, 1, N - 3); let dx = 0, dz = 0, v = 1, w = 1, s = 0; if (R() > MK[(z | 0) * N + (x | 0)]) continue;
      for (let k = 0; k < 70; k++) {
        const ix = x | 0, iz = z | 0, fx = x - ix, fz = z - iz, o = iz * N + ix, h00 = H[o], h10 = H[o + 1], h01 = H[o + N], h11 = H[o + N + 1];
        const gx = (h10 - h00) * (1 - fz) + (h11 - h01) * fz, gz = (h01 - h00) * (1 - fx) + (h11 - h10) * fx, h = h00 * (1 - fx) * (1 - fz) + h10 * fx * (1 - fz) + h01 * (1 - fx) * fz + h11 * fx * fz;
        dx = dx * inertia - gx * (1 - inertia); dz = dz * inertia - gz * (1 - inertia); const l = Math.hypot(dx, dz); if (l < 1e-5) break; dx /= l; dz /= l; x += dx; z += dz;
        if (x < 1 || z < 1 || x >= N - 2 || z >= N - 2) break; const nx = x | 0, nz = z | 0, gx2 = x - nx, gz2 = z - nz, p = nz * N + nx, hn = H[p] * (1 - gx2) * (1 - gz2) + H[p + 1] * gx2 * (1 - gz2) + H[p + N] * (1 - gx2) * gz2 + H[p + N + 1] * gx2 * gz2, dh = hn - h;
        if (hn < 1) break; const cap = Math.max(-dh / C, 0.012) * v * w * capK, mk = MK[o];
        if (s > cap || dh > 0) { const d = dh > 0 ? Math.min(dh, s) : (s - cap) * dep; s -= d; H[o] += d * (1 - fx) * (1 - fz); H[o + 1] += d * fx * (1 - fz); H[o + N] += d * (1 - fx) * fz; H[o + N + 1] += d * fx * fz; }
        else { const d = Math.min((cap - s) * ero, -dh * 0.9) * mk; s += d; const c = d * 0.36, t = d * 0.08; H[o] -= c * (1 - fx) * (1 - fz) + t; H[o + 1] -= c * fx * (1 - fz) + t; H[o + N] -= c * (1 - fx) * fz + t; H[o + N + 1] -= c * fx * fz + t; H[o - 1] -= t; H[o - N] -= t; H[o + 2] -= t; H[o + 2 * N] -= t; }
        v = Math.sqrt(Math.max(0.01, v * v - dh * grav / C)); v = Math.min(v, 7); w *= 1 - evap;
      }
    }
  },
  smoothMask(b, a, e) { // force d'érosion par biome + lissage léger des zones calmes
    const BW = new Uint8Array(b.BW), MK = new Float32Array(b.MK), CO = new Float32Array(b.CO), K = [0.35, 0, 0.16, 1, 0.55, 0.7, 0.03, 0.8, 0.85];
    for (let o = a * N; o < e * N; o++) { let s = 0; for (let k = 0; k < 9; k++) s += K[k] * BW[o * 9 + k] / 255; const x = -HALF + (o % N) * C, z = -HALF + ((o / N) | 0) * C; MK[o] = s * sstep(0, 60, CO[o]) * (1 - sstep(330, 120, Math.hypot(x - GARAGE[0], z - GARAGE[1]))) * (Math.hypot(x - VOLC[0], z - VOLC[1]) < 200 ? 0 : 1) * (1 - sstep(950, 800, Math.hypot(x - AIRPORT.x, (z - AIRPORT.z) * 3))); }
  }
};
serveKernels(kernels);

export async function buildTerrain(log) {
  const n = N * N, H = shared(Float32Array, n), U = shared(Float32Array, n), BW = shared(Uint8Array, n * 9), CO = shared(Float32Array, n), MK = shared(Float32Array, n);
  const pool = new Pool(new URL(import.meta.url), { H: H.buffer, U: U.buffer, BW: BW.buffer, CO: CO.buffer, MK: MK.buffer });
  await pool.run('macro', N, {}, 128); log('relief macro');
  // montagnes : soulèvement + incision fluviale, d'abord à 8 m puis affinées à 4 m
  const W = 1280, half = W / 2, off = 0, sub = (src, st, M) => { const r = new Float32Array(M * M); for (let j = 0; j < M; j++) for (let i = 0; i < M; i++) r[j * M + i] = src[(j * st + off) * N + i * st + off]; return r; };
  let u = sub(U, 2, half), m = new Float32Array(half * half), fx = new Uint8Array(half * half); for (let i = 0; i < u.length; i++) { fx[i] = u[i] < 0.004 ? 1 : 0; m[i] = 6 * u[i] * (1 + noise(i % half * 0.21, (i / half | 0) * 0.21, 7)); u[i] *= 118; }
  const tal = (M, st, t) => { const r = new Float32Array(M * M); for (let j = 0; j < M; j++) for (let i = 0; i < M; i++) { const x = -HALF + i * st * C, z = -HALF + j * st * C; r[j * M + i] = lerp(t, 0.50, sstep(-2750, -2350, x) * sstep(-950, -1250, x) * sstep(-1980, -1650, z)); } return r; };
  streamPower(m, u, half, 8, { iters: 70, dt: 0.8, K: 1, m: 0.45, tmap: tal(half, 2, 1.42), fixed: fx }); log('montagnes : incision à 8 m');
  let M2 = new Float32Array(W * W), u2 = sub(U, 1, W), f2 = new Uint8Array(W * W); for (let j = 0; j < W; j++) for (let i = 0; i < W; i++) { const a = Math.min(i >> 1, half - 2), c = Math.min(j >> 1, half - 2), tx = i / 2 - a, tz = j / 2 - c, o = c * half + a; M2[j * W + i] = (m[o] * (1 - tx) + m[o + 1] * tx) * (1 - tz) + (m[o + half] * (1 - tx) + m[o + half + 1] * tx) * tz + 5 * u2[j * W + i] * noise(i * 0.31, j * 0.31, 9); f2[j * W + i] = u2[j * W + i] < 0.004 ? 1 : 0; u2[j * W + i] *= 118; }
  streamPower(M2, u2, W, 4, { iters: 9, dt: 0.45, K: 1, m: 0.45, tmap: tal(W, 1, 1.5), fixed: f2 });
  let mx = 0; for (const v of M2) if (v > mx) mx = v; for (let j = 0; j < W; j++) for (let i = 0; i < W; i++) H[j * N + i] += M2[j * W + i]; log(`montagnes : affinage à 4 m, sommet ${(mx + 230).toFixed(0)} m`);
  for (const [x0, z0, r, y] of [[-744, -1984, 34, 588]]) for (let j = Math.round((z0 - 110 + HALF) / C); j < (z0 + 110 + HALF) / C; j++) for (let i = Math.round((x0 - 110 + HALF) / C); i < (x0 + 110 + HALF) / C; i++) { const d = Math.hypot(-HALF + i * C - x0, -HALF + j * C - z0); H[j * N + i] = lerp(H[j * N + i], y, sstep(r + 62, r, d)); }
  await pool.run('smoothMask', N); await pool.run('droplets', N, { seed: 5, count: 900000, rows: N }, 64); await pool.run('droplets', N, { seed: 77, count: 900000, rows: N }, 64); log('érosion hydraulique');
  pool.close(); return { H, BW, CO };
}

if (isMainThread && process.argv[1] && import.meta.url.endsWith(process.argv[1].split(/[\\/]/).pop())) {
  const t0 = Date.now(), log = s => console.log(((Date.now() - t0) / 1000).toFixed(1) + 's ' + s), out = new URL('../../build/world/', import.meta.url); fs.mkdirSync(out, { recursive: true });
  const { H, BW, CO } = await buildTerrain(log); const w = (f, a) => fs.writeFileSync(new URL(f, out), Buffer.from(a.buffer)); w('h2048.f32', H); w('bw2048.u8', BW); w('coast2048.f32', CO); log('écrit');
}
