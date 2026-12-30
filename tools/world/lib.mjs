// Outils communs du générateur de monde : bruit, maths, PNG, parallélisme.
import zlib from 'node:zlib';
import fs from 'node:fs';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';
import os from 'node:os';

export const WORLD = 12288, HALF = 6144;

// ---------- maths
export const clamp = (x, a, b) => x < a ? a : x > b ? b : x;
export const lerp = (a, b, t) => a + (b - a) * t;
export const sstep = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };
export const gauss = x => Math.exp(-x * x);
export const smin = (a, b, k) => { const h = clamp(0.5 + 0.5 * (b - a) / k, 0, 1); return lerp(b, a, h) - k * h * (1 - h); };
export const smax = (a, b, k) => -smin(-a, -b, k);
export function rng(seed) { let s = seed >>> 0; return () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }

// ---------- bruit de gradient 2D
function h2(ix, iy, seed) { let h = Math.imul(ix, 374761393) ^ Math.imul(iy, 668265263) ^ Math.imul(seed, 1274126177); h = Math.imul(h ^ (h >>> 13), 1274126177); return (h ^ (h >>> 16)) >>> 0; }
export const hash01 = (ix, iy, seed) => h2(ix | 0, iy | 0, seed | 0) / 4294967296;
const GX = new Float64Array(256), GY = new Float64Array(256);
for (let i = 0; i < 256; i++) { const a = i / 256 * Math.PI * 2; GX[i] = Math.cos(a); GY[i] = Math.sin(a); }
export function noise(x, y, seed = 0) {
  const ix = Math.floor(x), iy = Math.floor(y), fx = x - ix, fy = y - iy;
  const u = fx * fx * fx * (fx * (fx * 6 - 15) + 10), v = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
  const a = h2(ix, iy, seed) & 255, b = h2(ix + 1, iy, seed) & 255, c = h2(ix, iy + 1, seed) & 255, d = h2(ix + 1, iy + 1, seed) & 255;
  const n00 = GX[a] * fx + GY[a] * fy, n10 = GX[b] * (fx - 1) + GY[b] * fy, n01 = GX[c] * fx + GY[c] * (fy - 1), n11 = GX[d] * (fx - 1) + GY[d] * (fy - 1);
  const x0 = n00 + (n10 - n00) * u, x1 = n01 + (n11 - n01) * u;
  return (x0 + (x1 - x0) * v) * 1.5;
}
export function fbm(x, y, oct, seed = 0, gain = 0.5, lac = 2.03) { let s = 0, a = 1, n = 0; for (let i = 0; i < oct; i++) { s += a * noise(x, y, seed + i * 17); n += a; a *= gain; const nx = x * lac + 13.7, ny = y * lac - 7.3; x = nx * 0.8 - ny * 0.6; y = nx * 0.6 + ny * 0.8; } return s / n; }
export function ridged(x, y, oct, seed = 0, gain = 0.5, lac = 2.07) { let s = 0, a = 1, n = 0, p = 1; for (let i = 0; i < oct; i++) { let v = 1 - Math.abs(noise(x, y, seed + i * 31)); v *= v; s += a * v * p; n += a; p = clamp(v * 1.4, 0, 1); a *= gain; const nx = x * lac + 5.1, ny = y * lac + 9.2; x = nx * 0.8 - ny * 0.6; y = nx * 0.6 + ny * 0.8; } return s / n; }
export function worley(x, y, seed = 0) { const ix = Math.floor(x), iy = Math.floor(y); let f1 = 9, f2 = 9, id = 0; for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) { const h = h2(ix + i, iy + j, seed), px = ix + i + (h & 65535) / 65536, py = iy + j + (h >>> 16) / 65536, d = Math.hypot(px - x, py - y); if (d < f1) { f2 = f1; f1 = d; id = h; } else if (d < f2) f2 = d; } return [f1, f2, id]; }

// ---------- échantillonnage bilinéaire d'une grille N x N couvrant le monde (échantillon i en -HALF + i*cell)
export function samp(A, N, x, z) { const c = WORLD / N; let fx = clamp((x + HALF) / c, 0, N - 1.001), fz = clamp((z + HALF) / c, 0, N - 1.001); const ix = fx | 0, iz = fz | 0; fx -= ix; fz -= iz; const o = iz * N + ix; return (A[o] * (1 - fx) + A[o + 1] * fx) * (1 - fz) + (A[o + N] * (1 - fx) + A[o + N + 1] * fx) * fz; }
export function upsample(A, N, B, M) { const c = WORLD / M; for (let j = 0; j < M; j++) for (let i = 0; i < M; i++) B[j * M + i] = cubic(A, N, -HALF + i * c, -HALF + j * c); }
export function cubic(A, N, x, z) { const c = WORLD / N; const fx = clamp((x + HALF) / c, 0, N - 1.001), fz = clamp((z + HALF) / c, 0, N - 1.001); const ix = fx | 0, iz = fz | 0, tx = fx - ix, tz = fz - iz; const w = t => [(-t * t * t + 2 * t * t - t) / 2, (3 * t * t * t - 5 * t * t + 2) / 2, (-3 * t * t * t + 4 * t * t + t) / 2, (t * t * t - t * t) / 2]; const wx = w(tx), wz = w(tz); let s = 0; for (let j = 0; j < 4; j++) { const zz = clamp(iz + j - 1, 0, N - 1) * N; let r = 0; for (let i = 0; i < 4; i++) r += wx[i] * A[zz + clamp(ix + i - 1, 0, N - 1)]; s += r * wz[j]; } return s; }

// ---------- PNG
const CRC = new Uint32Array(256); for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; CRC[n] = c >>> 0; }
const crc = b => { let c = 0xFFFFFFFF; for (let i = 0; i < b.length; i++) c = CRC[(c ^ b[i]) & 255] ^ (c >>> 8); return (c ^ 0xFFFFFFFF) >>> 0; };
export function writePNG(file, w, h, ch, data) { // ch: 1, 3 ou 4 canaux 8 bits
  const raw = Buffer.alloc((w * ch + 1) * h); for (let y = 0; y < h; y++) { raw[y * (w * ch + 1)] = 0; Buffer.from(data.buffer, data.byteOffset + y * w * ch, w * ch).copy(raw, y * (w * ch + 1) + 1); }
  const chunk = (t, d) => { const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length, 0); b.write(t, 4, 'ascii'); d.copy(b, 8); b.writeUInt32BE(crc(b.subarray(4, 8 + d.length)), 8 + d.length); return b; };
  const ih = Buffer.alloc(13); ih.writeUInt32BE(w, 0); ih.writeUInt32BE(h, 4); ih[8] = 8; ih[9] = ch === 1 ? 0 : ch === 3 ? 2 : 6;
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', zlib.deflateSync(raw, { level: 6 })), chunk('IEND', Buffer.alloc(0))]));
}

// ---------- parallélisme : un pool de workers exécute des noyaux nommés sur des plages de lignes
export const shared = (T, n) => new T(new SharedArrayBuffer(n * T.BYTES_PER_ELEMENT));
export class Pool {
  constructor(url, bufs, n = Math.max(2, Math.min(14, os.cpus().length - 2))) { this.n = n; this.ws = []; for (let i = 0; i < n; i++) this.ws.push(new Worker(url, { workerData: { bufs, id: i } })); }
  run(fn, rows, args = {}, split = this.n * 3) { // répartit [0, rows) en tranches
    return new Promise((res, rej) => { let next = 0, done = 0; const step = Math.ceil(rows / split), total = Math.ceil(rows / step); const feed = w => { if (next >= total) return; const k = next++; w.postMessage({ fn, a: k * step, b: Math.min(rows, (k + 1) * step), args }); }; for (const w of this.ws) { w.removeAllListeners('message'); w.removeAllListeners('error'); w.on('error', rej); w.on('message', () => { if (++done === total) res(); else feed(w); }); } for (const w of this.ws) feed(w); });
  }
  close() { for (const w of this.ws) w.terminate(); }
}
export function serveKernels(kernels) { if (!isMainThread) parentPort.on('message', m => { if (!kernels[m.fn]) return; kernels[m.fn](workerData.bufs, m.a, m.b, m.args); parentPort.postMessage(1); }); }
export { isMainThread };

// ---------- incision fluviale (loi de puissance, schéma implicite) : crée des vallées et des crêtes naturelles
export function streamPower(H, U, N, dx, { iters, dt, K, m = 0.45, talus = 1.1, fixed, tmap }) {
  const n = N * N, F = new Float32Array(n), rcv = new Int32Array(n), rd = new Float32Array(n), ord = new Int32Array(n), A = new Float32Array(n), seen = new Uint8Array(n);
  const heap = new Int32Array(n + 8); let hs = 0;
  const push = c => { let i = hs++; const f = F[c]; while (i > 0) { const p = (i - 1) >> 1; if (F[heap[p]] <= f) break; heap[i] = heap[p]; i = p; } heap[i] = c; };
  const pop = () => { const r = heap[0], l = heap[--hs]; const f = F[l]; let i = 0; for (;;) { let c = 2 * i + 1; if (c >= hs) break; if (c + 1 < hs && F[heap[c + 1]] < F[heap[c]]) c++; if (F[heap[c]] >= f) break; heap[i] = heap[c]; i = c; } heap[i] = l; return r; };
  const ox = [-1, 0, 1, -1, 1, -1, 0, 1], oz = [-1, -1, -1, 0, 0, 1, 1, 1], od = ox.map((v, i) => Math.hypot(v, oz[i]) * dx), oo = ox.map((v, i) => oz[i] * N + v);
  for (let it = 0; it < iters; it++) {
    seen.fill(0); hs = 0; let k = 0;
    for (let i = 0; i < n; i++) { const x = i % N, z = (i / N) | 0; if (x === 0 || z === 0 || x === N - 1 || z === N - 1 || fixed[i]) { F[i] = H[i]; seen[i] = 1; rcv[i] = i; push(i); } }
    while (hs) { const c = pop(); ord[k++] = c; const x = c % N, z = (c / N) | 0; for (let d = 0; d < 8; d++) { const nx = x + ox[d], nz = z + oz[d]; if (nx < 0 || nz < 0 || nx >= N || nz >= N) continue; const q = c + oo[d]; if (seen[q]) continue; seen[q] = 1; F[q] = Math.max(H[q], F[c] + 1e-3); rcv[q] = c; rd[q] = od[d]; push(q); } }
    for (let i = 0; i < n; i++) { if (rcv[i] === i) continue; const x = i % N, z = (i / N) | 0; let bs = 0, br = -1, bd = 0; for (let d = 0; d < 8; d++) { const nx = x + ox[d], nz = z + oz[d]; if (nx < 0 || nz < 0 || nx >= N || nz >= N) continue; const q = i + oo[d], s = (F[i] - F[q]) / od[d]; if (s > bs) { bs = s; br = q; bd = od[d]; } } if (br >= 0) { rcv[i] = br; rd[i] = bd; } }
    A.fill(dx * dx); for (let j = n - 1; j >= 0; j--) { const c = ord[j]; if (rcv[c] !== c) A[rcv[c]] += A[c]; }
    for (let j = 0; j < n; j++) { const c = ord[j], r = rcv[c]; if (r === c) continue; const f = K * dt * Math.pow(A[c], m) / rd[c]; let h = (H[c] + dt * U[c] + f * H[r]) / (1 + f); const mx = H[r] + (tmap ? tmap[c] : talus) * rd[c]; H[c] = h > mx ? mx : h; }
  }
  return A;
}
