import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray } from "./lib.js";
const H = 1920, TAU = Math.PI * 2, m = new Map3(H);
const MB = ["1b2f48", "28425e", "385872", "4c7086", "648a9a", "82a4ae", "a4c0c4"];
const G = {
  bed: m.material({ ramp: ramp(["0c2438", "113048", "173e58", "1e4c66", "295d74"]), dither: 0.12, soft: 1, tex: (u, v, x, y) => (tileFbm(x / 40, y / 40, 14, 48, 3) - 0.5) * 0.5 }),
  marble: m.material({ ramp: ramp(MB), dither: 0.05, tex: (u, v, x, y, z, nx, ny, nz) => { const n = tileNoise(x / 28, (y + z) / 28, 0, 0, 6); let L = Math.abs(n - 0.5) < 0.03 ? -0.1 : 0; if (nz < 0.7) L += v < 2 ? 0.1 : v % 12 < 1 ? -0.12 : 0; return L - (tileFbm(x / 30, y / 30, 18, 64, 12) > 0.6 ? 0.08 : 0) - 0.08; } }),
  floor: m.material({ ramp: ramp(MB), dither: 0, tex: (u, v, x, y) => { const a = Math.floor(x / 26), b = Math.floor(y / 24), q = x - a * 26, w = y - b * 24; let L = (rand(a, b, 3) - 0.5) * 0.16 - 0.22; if (q < 1.3 || w < 1.3) L -= 0.16; if (Math.abs(tileNoise(x / 24, y / 24, 0, 80, 9) - 0.5) < 0.016) L -= 0.2; const e = Math.abs(x - 270); if (e > 56 && e < 60) L -= 0.13; if (e > 60 && e < 68) L += ((Math.floor(y / 6) + (e > 64 ? 1 : 0)) % 2 ? 0.1 : -0.06); return L; } }),
  mosaic: m.material({ ramp: ramp(["14304c", "1d4562", "2c6076", "48808a", "7a9c94", "948e6c", "b4a878"]), tex: (u, v, x, y, z) => { const r = Math.hypot(u, v), a = Math.atan2(v, u); let L = -0.05; if (r > 92 || (r > 66 && r < 70) || (r > 30 && r < 33)) L += 0.32; else if (r > 70) L += Math.sin(a * 24 + (r - 70) * 0.18) > 0 ? 0.08 : -0.12; else if (r > 33) L += Math.abs(((a * 8 / TAU + 8.5) % 1) - 0.5) * 2 < 1 - (r - 33) / 34 ? 0.34 : -0.08; else L += Math.sin(a * 6) * r / 33 > 0.2 ? 0.26 : -0.1; if ((x % 5 < 1 || y % 5 < 1)) L -= 0.07; if (tileFbm(x / 24, y / 24, 0, 80, 5) > 0.6) L -= 0.16; return L; } }),
  gold: m.material({ ramp: ramp(["3a3438", "5c5044", "86704c", "b09458", "d4bc78"]) }),
  hull: m.material({ ramp: ramp(["141a26", "20262f", "303438", "444440", "5a564a"]), tex: (u, v, x, y, z) => (((x + y * 0.4) % 9) < 1.4 ? -0.16 : 0) + (rand(x >> 3, y >> 4, 4) > 0.86 ? -0.16 : 0) }),
  cloth: m.material({ ramp: ramp(["1c2536", "2c3a4c", "415364", "5a6e7a"]), soft: 1, tex: (u, v, x, y) => (tileNoise(x / 8, y / 8, 0, 240, 7) - 0.5) * 0.3 }),
  coral: m.material({ ramp: ramp(["3a2440", "5c3450", "84485c", "a8645e", "c8886c"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 5, 5, H) * 0.16 }),
  weed: m.material({ ramp: ramp(["0e2c34", "164440", "20604c", "347c56", "549a64"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 6, 8, H) * 0.16 }),
  fire: m.material({ ramp: ramp(["6a4038", "a86a48", "d89a60", "ecc48c"]), emit: (u, v) => 0.6 }),
};
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const i = y * W + x, d = -46 - 26 * tileFbm(x / 70, y / 70, 0, Math.round(H / 70), 2); m.z[i] = d; m.nz[i] = 1; m.mat[i] = G.bed; m.u[i] = x; m.v[i] = y; m.top[i] = -60; }
const edge = (x, y, s) => (tileNoise(x / 10, y / 10, 0, 192, s) - 0.5) * 16 + (rand(x >> 3, Math.floor(y / 9), s) - 0.5) * 7;
// 물 위로 남은 길. 군데군데 가라앉고 끊겼다
const lvl = (y) => { const q = ((y % H) + H) % H; for (const [a, b, z] of [[0, 330, 12], [330, 520, -16], [520, 560, -60], [560, 700, 12], [1010, 1150, -14], [1150, 1500, 12], [1500, 1570, -60], [1570, 1760, -18], [1760, H, 12]]) if (q >= a && q < b) return z; return null; };
m.field(196, 0, 344, H, (x, y) => { const z = lvl(y + edge(x, y, 5) * 0.8), e = Math.abs(x - 270) + edge(x, y, 6) * 0.45; return z === null || z < -50 || e > 72 ? null : z; }, G.floor, { z0: -60 });
for (let y = 0; y < H; y++) for (const s of [-1, 1]) for (let x = 0; x < 1; x++); // (옆면은 field 의 단차가 그린다)
function plaza(cy, z) { m.field(160, cy - 112, 380, cy + 112, (x, y) => { const r = Math.hypot(x - 270, y - cy) + edge(x, y, 8) * 0.4; return r < 108 ? z : r < 122 ? z - 9 : null; }, (x, y) => (Math.hypot(x - 270, y - cy) < 98 ? G.mosaic : G.marble), { z0: -60 }); for (let y = 0; y < H; y++) for (let x = 160; x < 380; x++) { const i = y * W + x; if (m.mat[i] === G.mosaic) { m.u[i] = x - 270; m.v[i] = y + m.z[i] - cy; } } }
const flute = (dx) => 0;
function column(x, y, h, o = {}) { const z = o.z ?? 0; m.box(x - 15, y - 13, 30, 26, z - 60, z + 7, G.marble); m.cyl(x, y, 12, z + 7, z + 12, G.marble); const cut = o.cap ? null : (dx) => 3 * Math.round(3 * rand((dx + 22) >> 3, x, y));
  m.cyl(x, y, 9.5, z + 12, z + h, G.marble, { cut }); for (let q = z + 12; q < z + h; q++) for (const d of [-7, -3, 2, 6]) { const hh = Math.sqrt(90 - d * d); m.plot(x + d, y + hh + 0.02, q + 0.1, G.marble, d / 9.5, 0.8, 0, d, 5, -0.13); }
  if (o.cap) { m.cyl(x, y, 12, z + h, z + h + 5, G.marble); m.box(x - 15, y - 13, 30, 26, z + h + 5, z + h + 12, G.marble, G.marble, { add: 0.05 }); }
  if (o.weed) for (let q = 0; q < 26; q += 4) m.blob(x - 7 + 5 * Math.sin(q), y + 9, z + 8 + q, 5, G.weed, { sz: 0.7 }); }
function fallen(x, y, an, l, z = 6) { const c = Math.cos(an), n = Math.sin(an), r = 9.5; for (let g = 0; g < l; g += 34) { const e = Math.min(l, g + 31), at = (a, b) => (a - x) * c + (b - y) * n;
  for (let q = g; q < e; q++) m.blob(x + c * q, y + n * q, z, r, G.marble, { clip: (a, b) => { const t = at(a, b); return t >= g && t < e; }, add: q - g < 2 || e - q < 3 ? 0.07 : 0 });
  const f = n > 0 ? e : g; for (let a = -r; a <= r; a += 0.5) for (let b = -r; b <= r; b += 0.5) { const d = Math.hypot(a, b); if (d < r) m.plot(x + c * f - n * a, y + n * f + c * a + 0.6, z + b, G.marble, 0, 0.6, 0.6, 0, 5, d > r - 1.6 ? 0.1 : -0.12); } } }
function arch(y) { for (const s of [-1, 1]) column(270 + s * 88, y, 118, { cap: 1, weed: s > 0 }); m.box(164, y - 12, 212, 24, 130, 146, G.marble, G.marble, { float: true }); m.box(158, y - 15, 224, 30, 146, 151, G.marble, G.marble, { float: true, add: 0.08 });
  for (let a = -100; a <= 100; a++) { const t = 34 * (1 - Math.abs(a) / 100); if (a > 42 && a < 100 && rand(a >> 3, 3) < 0.8) continue; m.box(270 + a, y - 11, 1, 22, 151, 152 + t, G.marble, G.marble, { float: true }); } m.cyl(270, y + 12, 10, 156, 170, G.gold, { float: true }); for (let a = 172; a < 370; a += 14) m.box(a, y + 12, 7, 2, 133, 142, G.gold, G.gold, { float: true, add: -0.1 }); }
function brazier(x, y, z = 12) { m.cyl(x, y, 6, z, z + 5, G.marble); m.cyl(x, y, 3, z + 5, z + 26, G.gold); m.cyl(x, y, 9, z + 26, z + 32, G.gold, { top: G.fire }); for (let i = 0; i < 3; i++) m.blob(x + i * 2 - 2, y, z + 35 + i * 4, 5 - i * 1.3, G.fire); m.light(x, y + 6, z + 30, 80, "e08850", 0.6, 22); }
const caus = (x, y) => { const a = tileNoise(x / 22, y / 18, 0, Math.round(H / 18), 41), b = tileNoise(x / 15 + 7, y / 13, 0, Math.round(H / 13), 42), v = Math.abs(a - 0.5) + Math.abs(b - 0.5) * 0.7; return v; };
const water = (deep, lit, foam) => (c, x, sy, gy, z, M, me, i) => {
  if (z < 0) { let t = clamp(0.4 - z / 78, 0, 0.93); t = Math.floor(t * 10 + 0.5) / 10; let q = mix(c, deep, t); const k = caus(x, sy); if (k < 0.06) q = mix(q, lit, z < -40 ? 0.3 : 0.5); else if (k < 0.1) q = mix(q, lit, 0.14);
    // 물 밖으로 나온 것 둘레의 거품
    for (const [a, b] of [[0, -3], [-3, 0], [3, 0], [0, 2], [-5, -2], [5, -2], [0, -6]]) { const X = x + a; if (X < 0 || X >= W) continue; const zz = me.z[(((sy + b) % H + H) % H) * W + X]; if (zz >= 0 && zz < 9) return mix(q, foam, Math.abs(a) + Math.abs(b) > 4 ? 0.3 : 0.75); }
    const w = Math.sin(sy / 4.5 + tileNoise(x / 26, sy / 26, 0, 0, 15) * 5); if (w > 0.97 && tileNoise(x / 9, sy / 20, 0, 96, 16) > 0.6) q = mix(q, foam, 0.45); return q; }
};
const mist = (col, amt) => (c, x, sy) => { const t = clamp((tileFbm(x / 120, sy / 60, 0, 32, 77) - 0.42) * 2.4) * amt; return t > 0.04 ? mix(c, col, Math.floor(t * 8 + 0.5) / 8) : c; };
const seq = (a, b) => (c, ...r) => { const q = a(c, ...r) ?? c; return b(q, ...r) ?? q; };
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
plaza(854, 14);
arch(250); arch(1240);
for (const [x, y, h, c] of [[178, 90, 96, 1], [362, 90, 52, 0], [178, 400, 40, 0], [362, 380, 100, 1], [178, 620, 100, 1], [362, 640, 70, 0], [178, 1090, 60, 0], [362, 1080, 104, 1], [178, 1400, 100, 1], [362, 1400, 100, 1], [178, 1660, 34, 0], [362, 1640, 84, 0], [178, 1840, 60, 0], [362, 1850, 100, 1]]) column(x, y, h, { cap: c, weed: rand(x, y) > 0.5, z: y > 330 && y < 520 || y > 1560 && y < 1760 ? -14 : 0 });
for (const [x, y] of [[224, 700], [316, 700], [224, 1010], [316, 1010], [222, 1180], [318, 1460], [222, 30]]) brazier(x, y, 12);
fallen(386, 520, 0.35, 96, 2); fallen(60, 330, -0.5, 80, -4); fallen(228, 1600, 0.25, 92, -8); fallen(420, 1300, 1.0, 70, 0); fallen(210, 440, 0.9, 60, -6);
for (const [x, y, h] of [[60, 120, 44], [470, 200, 70], [100, 520, 26], [480, 700, 30], [60, 800, 80], [470, 960, 46], [90, 1240, 36], [470, 1480, 88], [60, 1560, 60], [110, 1800, 24], [450, 1780, 40]]) column(x, y, h, { cap: h > 65, weed: 1, z: -18 });
// 난파선 (왼쪽), 기운 돛대
{ const cx = 78, cy = 1010, an = 1.25, c = Math.cos(an), s = Math.sin(an); m.field(-40, 860, 200, 1160, (x, y) => { const a = (x - cx) * c + (y - cy) * s, b = -(x - cx) * s + (y - cy) * c, l = a / 128, w = 40 * Math.sqrt(Math.max(0, 1 - l * l)) * (l > 0 ? 1 : 0.92); if (Math.abs(l) >= 1 || Math.abs(b) > w) return null; const rim = Math.abs(b) > w - 4, t = -10 + b * 0.25 - a * 0.16; if (!rim && rand((a / 14) | 0, (b / 9) | 0, 6) > 0.84) return t - 24; return rim ? t + 26 : t + 12; }, G.hull, { z0: -60 });
  for (let q = 0; q < 118; q++) m.blob(cx - 6 + q * 0.42, cy + 6, 6 + q, 3.2 - q * 0.012, G.hull); for (let q = -34; q < 34; q++) m.blob(cx + 30 + q * 0.95, cy + 7, 88 - q * 0.42, 2, G.hull);
  m.field(cx + 4, cy - 2, cx + 60, cy + 6, (x, y) => null, G.cloth); for (let a = -30; a < 26; a++) { const l = 40 + 14 * rand((a + 40) >> 2, 5) - (a > 8 ? 20 : 0); for (let q = 0; q < l; q++) if (rand((a + 40) >> 3, q >> 3, 9) > 0.12) m.plot(cx + 30 + a, cy + 9 + Math.sin(a / 7 + q / 13) * 2, 88 - a * 0.42 - q, G.cloth, 0, 1, 0, a, q, Math.sin(a / 5 + q / 16) * 0.15); } }
for (let i = 0; i < 60; i++) { const x = rand(i, 1) * W, y = rand(i, 2) * H; if (Math.abs(x - 270) < 90) continue; const n = 3 + 4 * rand(i, 3), g = i % 3 ? G.weed : G.coral; for (let q = 0; q < n; q++) m.blob(x + (rand(i, q, 1) - 0.5) * 26, y + (rand(i, q, 2) - 0.5) * 16, -44 + 14 * rand(i, q, 4), 5 + 6 * rand(i, q, 3), g, { sz: 0.8 }); }
for (let i = 0; i < 22; i++) { const x = 200 + 140 * rand(i, 7), y = rand(i, 8) * H; m.prism([0, 1, 2, 3].map((k) => [x + Math.cos(k * 1.57 + i) * (6 + 6 * rand(i, 1)), y + Math.sin(k * 1.57 + i) * (5 + 5 * rand(i, 2))]), -60, (lvl(y) ?? 14) + 4 + 6 * rand(i, 9), G.marble); }
}
export const kit = { G, lvl, plaza, column, fallen, arch, brazier };
export { m, H };
export const stages = {
  a: { amb: 0.4, sun: 0.44, lamp: 0.7, post: seq(water(hex("#0f3a58"), hex("#4aa0b4"), hex("#9cd0d8")), mist(hex("#3a7088"), 0.4)), grade: (c) => gray(c, 0.7, [0.95, 1, 1]) },
  b: { amb: 0.32, sun: 0.34, lamp: 1.3, post: seq(water(hex("#0c2048"), hex("#4668b8"), hex("#8898d8")), mist(hex("#26305e"), 0.6)), grade: (c) => gray(c, 0.68, [0.86, 0.86, 1.22]) },
};
