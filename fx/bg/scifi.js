import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray } from "./lib.js";
const H = 1920, m = new Map3(H), R0 = 196, R1 = 344; // 큰길의 왼쪽·오른쪽 끝
const crack = (x, y, s, seed) => Math.abs(tileNoise(x / s, y / s, 60, Math.round(H / s), seed) - 0.5);
const win = (seed, cw, ch, lit) => (u, v) => { const a = Math.floor(u / cw), b = Math.floor(v / ch), q = u - a * cw, w = v - b * ch; if (q < 2 || w < 3 || q > cw - 2 || b < 0) return null; const r = rand(a, b, seed); return r < lit ? 2 : r > 0.86 ? 0 : 1; };
const facade = (seed, cw, ch, lit, cols) => m.material({ ramp: ramp(cols), fac: win(seed, cw, ch, lit), cw: (u) => Math.floor(u / cw), ch: (v) => Math.floor(v / ch), dither: 0.04, tex: (u, v, x, y, z) => { const k = win(seed, cw, ch, lit)(u, v); return (k === null ? 0.12 : k === 1 ? -0.14 : k === 0 ? -0.26 : 0) - (tileFbm(x / 26, (y + z) / 26, 20, 72, seed) > 0.58 ? 0.1 : 0) - clamp(1 - z / 60) * 0.1; } });
const C1 = ["080f14", "0e191e", "15262b", "1e3438", "294448", "38585a", "4b6e6e"], C2 = ["0b1016", "121b22", "1b2830", "26363f", "33464e", "435a60", "587074"], C3 = ["10100f", "1a1c1b", "272b29", "363c38", "474e48", "5a6259", "71796c"];
const G = {
  road: m.material({ ramp: ramp(["0b1519", "101e22", "16282c", "1d3336", "263f41"]), dither: 0.1, tex: (u, v, x, y) => { let L = (tileFbm(x / 40, y / 40, 14, 48, 3) - 0.5) * 0.3 - 0.04; const c = crack(x, y, 34, 6); if (c < 0.016) L -= 0.3; else if (c < 0.03) L += 0.06;
    const lane = Math.abs(x - 270); if (lane > 1 && lane < 4) L += 0.13; if (lane > 34 && lane < 37 && y % 64 < 34 && tileNoise(x / 5, y / 5, 108, 384, 4) < 0.68) L += 0.22; return L; } }),
  walk: m.material({ ramp: ramp(["0f1b1f", "17282b", "203538", "2c4546", "3a5756"]), dither: 0.05, tex: (u, v, x, y) => ((x % 16 < 1 || y % 16 < 1) ? -0.16 : 0) + (rand(x >> 4, Math.floor(y / 16), 2) - 0.5) * 0.14 }),
  dirt: m.material({ ramp: ramp(["0b1416", "111f1e", "192c28", "223a32", "2e4a3c"]), dither: 0.12, soft: 1, tex: (u, v, x, y) => tuft(x, y, 8, 3, H) * 0.12 + (tileFbm(x / 40, y / 40, 14, 48, 9) - 0.5) * 0.3 }),
  roof: m.material({ ramp: ramp(C1), dither: 0.05, tex: (u, v, x, y) => (tileFbm(x / 30, y / 30, 18, 64, 5) - 0.5) * 0.24 - (crack(x, y, 24, 8) < 0.02 ? 0.2 : 0) - 0.08 }),
  roof2: m.material({ ramp: ramp(C2), tex: (u, v) => (u % 20 < 1.2 || v % 20 < 1.2 ? -0.14 : 0) - 0.06 }),
  f1: facade(21, 12, 14, 0.05, C1), f2: facade(22, 16, 12, 0.045, C2), f3: facade(23, 10, 18, 0.03, C3), f4: facade(24, 26, 10, 0.05, C1),
  in: m.material({ ramp: ramp(["060a0e", "0a1216", "0f1b1f", "16272a"]) }),
  metal: m.material({ ramp: ramp(["0e161b", "182429", "24353a", "354a4e", "4a6266", "668082"]), tex: (u, v) => (rand((u / 5) | 0, (v / 4) | 0, 3) > 0.85 ? -0.12 : 0) }),
  rust: m.material({ ramp: ramp(["1a1210", "2b1d18", "402b20", "573c2a", "705038"]), tex: (u, v) => (rand((u / 3) | 0, (v / 3) | 0, 5) > 0.8 ? -0.1 : 0) }),
  vine: m.material({ ramp: ramp(["0b1a16", "12291f", "1b3b2a", "275036", "376844", "4b8054"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 6, 9, H) * 0.16 }),
  eye: m.material({ ramp: ramp(["6a1420", "d03040", "ff7a78"]), emit: () => 0.7 }),
  cyan: m.material({ ramp: ramp(["0f4a44", "1a6e60", "3aa890", "7adcc0"]), emit: (u, v) => (v % 7 < 1.5 ? 0.2 : 0.45 + 0.3 * rand((u / 6) | 0, (v / 7) | 0, 7)) }),
  water: m.material({ ramp: ramp(["0a181e", "0f242a", "163339", "22494d", "3a6f6e"]), dither: 0.05, tex: (u, v, x, y) => (Math.sin(y / 3 + tileNoise(x / 12, y / 12, 45, 160, 2) * 9) > 0.93 ? 0.3 : 0) - 0.06 }),
};
for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const i = y * W + x, on = x > R0 && x < R1, wk = x > R0 - 20 && x < R1 + 20, pud = on && tileFbm(x / 34, y / 24, 16, 80, 31) > 0.66; m.z[i] = on ? 0 : wk ? 3 : 0; m.nz[i] = 1; m.mat[i] = pud ? G.water : on ? G.road : wk ? G.walk : G.dirt; m.u[i] = x; m.v[i] = y; if (!on && wk && (x === R0 || x === R1)) m.add[i] = 0.1; }
for (let y = 0; y < H; y += 30) for (const x of [R0 - 1, R1 - 1]) m.box(x, y, 2, 29, 0, 3, G.walk, G.walk, { add: 0.08 });
function vines(x, y, z, w, n, s) { for (let i = 0; i < n; i++) { const a = x + rand(s, i) * w, l = 18 + 60 * rand(s, i, 2); for (let q = 0; q < l; q += 4) m.blob(a + Math.sin(q / 9 + i) * 3, y + 1, z - q, 5.5 - q / l * 3, G.vine, { sz: 0.8 }); } for (let i = 0; i < n * 1.5; i++) m.blob(x + rand(s, i, 5) * w, y - 5 * rand(s, i, 6), z + 1, 5 + 3 * rand(s, i, 7), G.vine, { sz: 0.45 }); }
function tower(x, y, w, d, h, mf, s, o = {}) {
  const bite = o.broken; // 무너진 꼭대기
  if (bite) { const tz = (a, b) => { const aa = Math.floor(a / 9 + 0.6 * rand(Math.floor(b / 11), s)) * 9, bb = Math.floor(b / 11) * 11; return h - Math.max(0, Math.round((bite * 66 * (rand(aa, bb, s) * 0.42 + (o.side > 0 ? (aa - x) / w : 1 - (aa - x) / w)) - 24) / 7) * 7); };
    for (let a = 0; a < w; a++) for (let b = 0; b < d; b++) { const edge = a < 4 || b < 4 || a >= w - 4 || b >= d - 4, z = Math.floor(tz(x + a, y + b)), fl = Math.floor(z / 28) * 28 - 2, zz = edge ? z : Math.max(0, fl); m.plot(x + a, y + b, zz, edge ? G.roof2 : (Math.floor(a / 18) + Math.floor(b / 18)) % 4 ? G.in : G.roof, 0, 0, 1, a, b, edge ? 0.12 : 0); m.solid(x + a, y + b, 0, zz); if (edge && b < 4) for (let q = fl; q < z; q++) m.plot(x + a, y + 3, q, G.in, 0, 1, 0, a, h - q, 0.15); }
    for (let a = 0; a < w; a++) for (let z = 0; z < Math.floor(tz(x + a, y + d - 1)); z++) m.plot(x + a, y + d - 0.01, z, mf, 0, 1, 0, a, h - z);
    for (let i = 0; i < 5; i++) { const a = x + 6 + rand(s, i) * (w - 12), z = tz(a, y + d - 2); for (let q = 0; q < 14 + 12 * rand(s, i, 2); q++) m.plot(a + q * 0.25 * (i % 2 ? 1 : -1), y + d - 2, z + q, G.rust, 0, 1, 0, 0, 0, 0.1); }
  } else {
    m.box(x, y, w, d, 0, h, o.r || G.roof, mf); for (const [a, b, c, e] of [[0, 0, w, 3], [0, d - 3, w, 3], [0, 0, 3, d], [w - 3, 0, 3, d]]) m.box(x + a, y + b, c, e, h, h + 5, G.roof2, G.roof2, { add: 0.08 });
    for (let i = 0; i < 3; i++) { const a = x + 10 + rand(s, i, 1) * (w - 40), b = y + 10 + rand(s, i, 2) * Math.max(2, d - 34); m.box(a, b, 14 + 8 * rand(s, i), 12, h, h + 9 + 6 * rand(s, i, 3), G.metal); m.cyl(a + 7, b + 5, 4, h + 10, h + 12, G.in); }
    if (o.ant) { const a = x + w * 0.3, b = y + d * 0.4; m.cyl(a, b, 1.6, h, h + 46, G.metal); m.box(a - 8, b, 16, 1, h + 26, h + 28, G.metal, G.metal, { float: true }); m.blob(a, b, h + 47, 2.4, G.eye); m.light(a, b, h + 47, 30, "ff3040", 0.7, 14); }
    if (o.tank) { const a = x + w * 0.7, b = y + d * 0.45; for (const q of [-7, 7]) m.cyl(a + q, b + 5, 1.5, h, h + 14, G.rust); m.cyl(a, b, 12, h + 12, h + 34, G.rust); }
  }
  if (o.sign) { m.box(x + 6, y + d, 10, 4, h * 0.35, h * 0.85, G.metal, G.cyan, { float: true }); m.light(x + 11, y + d + 6, h * 0.5, 60, "40e0b0", 0.6, 22); }
  if (o.vine) vines(x, y + d, h, w, o.vine, s);
}
function rubble(x, y, r, s) { for (let i = 0; i < r * 0.9; i++) { const a = rand(s, i) * 6.28, d = Math.sqrt(rand(s, i, 1)) * r, b = 2 + 5 * rand(s, i, 2) * (1 - d / r / 1.6), px = x + Math.cos(a) * d, py = y + Math.sin(a) * d * 0.7, an = rand(s, i, 4) * 3, z = (1 - d / r) * r * 0.45 + b; m.prism([0, 1, 2, 3].map((k) => [px + Math.cos(an + k * 1.57) * b * 1.5, py + Math.sin(an + k * 1.57) * b * 1.2]), 0, z, i % 4 ? G.roof : G.rust, i % 4 ? G.roof2 : G.rust); } }
function car(x, y, an, col, s) { const c = Math.cos(an), n = Math.sin(an), P = (l, w) => [[-l, -w], [l, -w], [l, w], [-l, w]].map(([a, b]) => [x + a * c - b * n, y + a * n + b * c]); m.prism(P(24, 11), 2, 11, col, col); m.prism(P(13, 9.5), 11, 18, col, G.in); if (rand(s) < 0.5) vines(x - 14, y + 4, 13, 26, 2, s); }
function lamp(x, y, dir, on) { m.cyl(x, y, 1.8, 0, 74, G.metal); m.box(dir > 0 ? x : x - 22, y - 1, 22, 3, 73, 76, G.metal, G.metal, { float: true }); if (on) { m.box(x + dir * 18 - 4, y - 2, 8, 5, 70, 73, G.cyan, G.cyan, { float: true }); m.light(x + dir * 18, y + 6, 40, 78, "50e8c0", 0.7, 20); } }
const L = [[-30, 40, 110, 70, 190, "f1", { ant: 1, vine: 3 }], [96, 96, 74, 64, 96, "f4", { tank: 1 }], [-20, 330, 150, 80, 150, "f2", { broken: 1.3, side: 1, vine: 4 }], [10, 560, 90, 90, 230, "f3", { ant: 1, sign: 1 }], [112, 600, 60, 70, 110, "f1", { vine: 3 }], [-30, 850, 170, 84, 120, "f4", { broken: 1, side: -1, vine: 5 }], [-20, 1130, 100, 80, 210, "f2", { tank: 1 }], [92, 1180, 80, 60, 130, "f1", { broken: 1.2, side: 1, vine: 2 }], [-10, 1440, 130, 90, 170, "f3", { sign: 1, vine: 4 }], [30, 1700, 142, 86, 100, "f4", { tank: 1, ant: 1, vine: 4 }]];
const Rr = [[372, 120, 90, 80, 210, "f2", { sign: 1, tank: 1 }], [470, 60, 100, 70, 130, "f1", { broken: 1.1, side: 1, vine: 3 }], [368, 400, 150, 80, 110, "f4", { vine: 5, ant: 1 }], [380, 660, 80, 80, 180, "f1", { broken: 1.4, side: -1 }], [468, 640, 100, 90, 230, "f3", { ant: 1 }], [370, 930, 120, 76, 140, "f2", { vine: 4, tank: 1 }], [440, 1180, 130, 90, 220, "f1", { ant: 1, sign: 1 }], [368, 1250, 64, 60, 90, "f4", { vine: 3 }], [372, 1500, 100, 80, 190, "f3", { broken: 1.2, side: 1, vine: 3 }], [480, 1560, 90, 80, 140, "f2", {}], [368, 1760, 160, 76, 120, "f4", { broken: 0.9, side: -1, vine: 4 }]];
const wl = (col) => (c, x, sy, gy, z, M, me, i) => { if (M.fac && me.nz[i] < 0.5 && M.fac(me.u[i], me.v[i]) === 2) return mix(c, col[(rand(M.cw(me.u[i]), M.ch(me.v[i]), 4) * col.length) | 0], 0.72); };
const fog = (col, amt, z1) => (c, x, sy, gy, z) => { const n = tileFbm(x / 110, sy / 70, 5, Math.round(H / 70), 77), t = clamp((n - 0.3) * 2) * clamp(1 - z / z1) * amt; return t > 0.03 ? mix(c, col, Math.floor(t * 8 + 0.5) / 8) : c; };
const both = (a, b) => (...q) => a(...q) ?? b(...q);
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
[...L, ...Rr].forEach((a, i) => tower(a[0], a[1], a[2], a[3], a[4], G[a[5]], i + 40, a[6]));
// 무너진 고가도로: 큰길을 가로지르다 끊겼다
for (const [x0, x1] of [[120, 236], [312, 430]]) for (let x = x0; x < x1; x++) { const cut = x0 < 200 ? x1 - x : x - x0, j = (cut < 14 ? tileNoise(x / 3, 1, 0, 0, 3) * 14 : 0), y = 1010 + (x - 270) * 0.12; if (cut < j) continue; m.box(x, y, 1, 58, 62, 74, G.road, G.roof2, { float: true, add: 0.06 }); m.box(x, y, 1, 3, 74, 81, G.walk, G.roof2, { float: true }); m.box(x, y + 55, 1, 3, 74, 81, G.walk, G.roof2, { float: true }); }
for (const [x, y] of [[208, 1030], [332, 1046]]) m.box(x - 8, y - 6, 16, 20, 0, 64, G.roof2);
rubble(270, 1098, 40, 5); rubble(214, 420, 26, 6); rubble(338, 760, 30, 7); rubble(204, 1290, 24, 8); rubble(330, 1600, 28, 9); rubble(190, 1640, 20, 10);
for (const [x, y, a, c] of [[234, 210, 1.35, "metal"], [312, 330, 1.75, "rust"], [250, 560, 0.5, "rust"], [316, 880, 1.5, "metal"], [228, 1200, 1.62, "rust"], [300, 1420, 2.5, "metal"], [236, 1760, 1.4, "rust"], [310, 1830, 1.66, "metal"]]) car(x, y, a, G[c], x + y);
for (let i = 0; i < 9; i++) lamp(i % 2 ? R0 - 10 : R1 + 10, 90 + i * 212, i % 2 ? 1 : -1, i % 3 !== 1);
for (let i = 0; i < 70; i++) { const s = i % 2 ? R0 - 24 - 20 * rand(i, 1) : R1 + 22 + 20 * rand(i, 1); m.blob(s, rand(i, 2) * H, 0, 5 + 7 * rand(i, 3), G.vine, { sz: 0.7 }); }
}
export const kit = { G, R0, R1, vines, tower, rubble, car, lamp };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.44, lamp: 0.8, post: both(wl([hex("#4cb89c"), hex("#2f8a78"), hex("#3aa08c")]), fog(hex("#2a5652"), 0.6, 110)), grade: (c) => gray(c, 0.8, [1, 0.98, 1]) },
  b: { amb: 0.32, sun: 0.3, lamp: 1, post: both(wl([hex("#c83c48"), hex("#8a2838"), hex("#a83040")]), fog(hex("#4a2436"), 0.8, 120)), grade: (c) => gray(c, 0.78, [1.2, 0.8, 0.98]) },
};
