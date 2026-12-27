// Aperçu : relief ombré + couleurs de biome. node preview.mjs [fichier.f32] [N] [x0 z0 taille] [sortie.png]
import fs from 'node:fs';
import { writePNG, clamp, HALF, WORLD, sstep, lerp } from './lib.mjs';
const root = new URL('../../build/world/', import.meta.url), a = process.argv.slice(2);
const file = a[0] || 'h2048.f32', N = +(a[1] || 2048), x0 = +(a[2] ?? -4096), z0 = +(a[3] ?? -4096), size = +(a[4] || 8192), out = a[5] || 'preview.png', P = 1000;
const H = new Float32Array(fs.readFileSync(new URL(file, root)).buffer), BW = fs.readFileSync(new URL('bw2048.u8', root));
const PAL = [[128, 158, 84], [176, 170, 160], [222, 160, 88], [232, 240, 250], [120, 150, 150], [214, 172, 66], [238, 222, 176], [44, 112, 70], [62, 56, 60]];
const img = new Uint8Array(P * P * 3), c = WORLD / N, at = (x, z) => { const i = clamp(Math.round((x + HALF) / c), 0, N - 1), j = clamp(Math.round((z + HALF) / c), 0, N - 1); return H[j * N + i]; };
for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) {
  const x = x0 + (i + 0.5) / P * size, z = z0 + (j + 0.5) / P * size, h = at(x, z), e = Math.max(c, size / P), gx = (at(x + e, z) - at(x - e, z)) / (2 * e), gz = (at(x, z + e) - at(x, z - e)) / (2 * e), l = Math.hypot(gx, gz, 1), sh = clamp((-gx * -0.55 + -gz * -0.55 + 0.63) / l, 0, 1) * 1.15 + 0.12, sl = Math.hypot(gx, gz);
  const bo = (clamp(Math.round((z + HALF) / 4), 0, 2047) * 2048 + clamp(Math.round((x + HALF) / 4), 0, 2047)) * 9; let r = 0, g = 0, b = 0; for (let k = 0; k < 9; k++) { const w = BW[bo + k] / 255; r += w * PAL[k][0]; g += w * PAL[k][1]; b += w * PAL[k][2]; }
  const rock = sstep(0.75, 1.2, sl); r = lerp(r, 118, rock * 0.7); g = lerp(g, 108, rock * 0.7); b = lerp(b, 100, rock * 0.7); r *= sh; g *= sh; b *= sh;
  const lake = BW[bo + 4] > 110 && h < 26; if (h < 0 || lake) { const d = lake ? (26 - h) * 3 : -h; r = lerp(70, 14, clamp(d / 45, 0, 1)); g = lerp(190, 62, clamp(d / 45, 0, 1)); b = lerp(195, 118, clamp(d / 45, 0, 1)); if (lake) { r += 50; g += 10; } }
  const o = (j * P + i) * 3; img[o] = clamp(r, 0, 255); img[o + 1] = clamp(g, 0, 255); img[o + 2] = clamp(b, 0, 255);
}
try { const px = (x, z, r, c) => { const i0 = (x - x0) / size * P, j0 = (z - z0) / size * P; for (let j = Math.round(j0 - r); j <= j0 + r; j++) for (let i = Math.round(i0 - r); i <= i0 + r; i++) if (i >= 0 && j >= 0 && i < P && j < P && Math.hypot(i - i0, j - j0) <= r) { const o = (j * P + i) * 3; img[o] = c[0]; img[o + 1] = c[1]; img[o + 2] = c[2]; } };
  const RV = JSON.parse(fs.readFileSync(new URL('river.json', root))); for (const p of RV.p) px(p[0], p[2], Math.max(0.8, p[3] / size * P), [60, 150, 190]);
  const COL = { hwy: [250, 250, 250], road: [40, 40, 44], dirt: [120, 78, 40] }, K = { tunnel: [230, 40, 40], bridge: [255, 120, 0], suspension: [255, 0, 200], great: [255, 0, 200], causeway: [255, 200, 0], arch: [255, 0, 200], slot: [200, 0, 60], ramp: [255, 120, 0] }; for (const r of JSON.parse(fs.readFileSync(new URL('roads.json', root)))) for (const p of r.p) px(p[0], p[2], Math.max(1.1, r.w / 2 / size * P), p[3] ? K[p[3]] : COL[r.t]); } catch (e) { console.log(e.message); }
let mn = 1e9, mx = -1e9; for (let i = 0; i < H.length; i += 7) { if (H[i] < mn) mn = H[i]; if (H[i] > mx) mx = H[i]; } writePNG(new URL(out, root), P, P, 3, img); console.log('min', mn.toFixed(1), 'max', mx.toFixed(1), '->', out);
