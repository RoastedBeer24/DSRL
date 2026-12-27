// 균열의 근원: 텅 빈 하늘에 지나온 구역들의 조각이 떠다닌다 (도리이, 무너진 빌딩, 신전 기둥, 톱니, 서가, 성탑, 나무, 배). 한가운데를 큰 틈이 가른다
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H), SEA = -200;
const rc = (y) => 270 + 70 * Math.sin(y / H * TAU + 0.8) + 24 * Math.sin(y / H * TAU * 3);
const G = {
  void: m.material({ ramp: ramp(["07040e", "0f081c", "1a0e2e", "281642", "3a2258", "5a3a80"]), dither: 0.05, emit: (x, y) => { const n = tileFbm(x / 100 + tileFbm(x / 60, y / 60, 0, 32, 3), y / 101.05, 0, 19, 4), w = 13 + 30 * tileFbm(3, y / 60, 0, 32, 8), d = Math.abs(x + (tileNoise(x / 22, y / 22.07, 0, 87, 5) - 0.5) * 34 - rc(y)), r = rand(x >> 1, y >> 1, 7); if (d < w) return 0; if (d < w + 3) return 0.98; if (d < w + 10) return 0.78; if (d < w + 26) return 0.6 + clamp((n - 0.5)) * 0.5; if (r > 0.997) return 0.95; return clamp((n - 0.3) * 1.5) * 0.7; } }),
  dirt: m.material({ ramp: ramp(["140c20", "20142e", "30203e", "44304e", "5a4460"]), tex: (u, v, x, y, z) => (tileNoise(x / 6, z / 10, 0, 0, 8) - 0.5) * 0.4 }),
  moss: m.material({ ramp: ramp(["161228", "221c36", "302a46", "423c56", "565268"]), soft: 1, dither: 0.06, tex: (u, v, x, y) => tuft(x, y, 7, 3, H) * 0.12 - 0.04 }),
  pave: m.material({ ramp: ramp(["1c1630", "2a2242", "3c3254", "524868", "6c627e"]), tex: (u, v, x, y) => { const b = Math.floor(y / 15), o = (b % 2) * 12; return -0.14 - (y % 15 < 1.2 || (x + o) % 24 < 1.2 ? 0.13 : 0) + (rand(Math.floor((x + o) / 24), b) - 0.5) * 0.14; } }),
  stone: m.material({ ramp: ramp(["1e1a34", "2e2848", "443c5e", "5e5676", "7c748e", "9a94a4"]), tex: (u, v, x, y, z) => (tileNoise(x / 6, (y + z) / 6, 0, 320, 8) - 0.5) * 0.16 - 0.04 }),
  red: m.material({ ramp: ramp(["2c1026", "481a34", "6a2840", "884048"]) }),
  black: m.material({ ramp: ramp(["120c1c", "1e162a", "2e2438", "42364a"]) }),
  brass: m.material({ ramp: ramp(["2a1c28", "463034", "685040", "8c7050", "aa9068"]) }),
  wood: m.material({ ramp: ramp(["1c1226", "2e1e34", "463042", "5e4650"]) }),
  books: m.material({ ramp: ramp(["140e20", "4a2a40", "303662", "544250", "2e4654", "6a5a60"]), emit: (u, v) => { const r = v % 17; if (r < 3 || u % 4 < 0.8) return 0.02; return 0.18 + Math.floor(rand(Math.floor(u / 4), Math.floor(v / 17), 5) * 4.9) / 6; } }),
  slate: m.material({ ramp: ramp(["1a1848", "28265e", "3a3874", "52508c"]), tex: (u, v, x, y, z) => (z % 7 < 1.4 ? -0.14 : 0) }),
  conc: m.material({ ramp: ramp(["141424", "202236", "30344a", "444a5e", "5c6274"]), tex: (u, v) => (u % 12 > 2 && v % 14 > 4 ? -0.2 : 0) }),
  leaf: m.material({ ramp: ramp(["1a1634", "282446", "3a3658", "4e4c6a", "646480"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 7, 21, H) * 0.16 }),
  pink: m.material({ ramp: ramp(["30163c", "4c2450", "6c3a66", "8a5880"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 7, 31, H) * 0.16 }),
  ice: m.material({ ramp: ramp(["2a3468", "40508a", "6074a8", "8ca0c4"]), tex: () => 0.08 }),
  glow: m.material({ ramp: ramp(["6a3ca0", "9864d0", "c8a0f0"]), emit: () => 0.7 }),
};
m.ground((x, y) => [G.void, SEA]);
function isle(cx, cy, rx, ry, z, mt = G.moss) { const e = (x, y) => Math.hypot((x - cx) / rx, (y - cy) / ry) + (tileNoise(x / 15, y / 15, 0, 0, cx) - 0.5) * 0.4; for (let x = Math.floor(cx - rx * 1.3); x < cx + rx * 1.3; x++) { let last = null; for (let y = Math.floor(cy - ry * 1.3); y < cy + ry * 1.4; y++) { if (e(x, y) < 1) { m.plot(x, y, z, mt, 0, 0, 1, x, y, e(x, y) > 0.93 ? 0.1 : 0); m.solid(x, y, z - 20, z, true); last = y; } else if (last !== null) { const w = clamp(1 - Math.abs(x - cx) / rx), d = 12 + 60 * w * (0.6 + 0.7 * tileNoise(x / 9, 0, 0, 0, cx)); for (let q = 0; q < d; q++) m.plot(x, last + 0.9, z - q, G.dirt, (x - cx) / rx * 0.4, 0.8, 0, x, q, -q / d * 0.2); last = null; } } } }
const B = (x, y, w, d, z0, z1, a, b = a) => m.box(x, y, w, d, z0, z1, a, b, { float: true }), C = (x, y, r, z0, z1, a, o = {}) => m.cyl(x, y, r, z0, z1, a, { float: true, ...o });
function torii(x, y, z) { for (const d of [-1, 1]) C(x + d * 36, y, 4.6, z, z + 76, G.red); B(x - 44, y - 2, 88, 5, z + 52, z + 58, G.red); for (let a = -54; a <= 54; a++) { const k = (a / 54) ** 2 * 7; B(x + a, y - 5, 1, 11, z + 72 + k, z + 82 + k, G.black); } }
function ruin(x, y, z) { for (let a = 0; a < 62; a++) { const h = 96 - Math.floor((a + 8 * rand(Math.floor(a / 8), 3)) / 8) * 8 - 16 * rand(Math.floor(a / 8), 5); B(x - 31 + a, y - 20, 1, 40, z, z + h, G.stone, G.conc); } }
function column(x, y, z, h, cap) { C(x, y, 11, z, z + 5, G.stone); C(x, y, 8, z + 5, z + h, G.stone, cap ? {} : { cut: (d) => 4 * Math.round(3 * rand((d + 20) >> 2, x)) }); if (cap) B(x - 12, y - 10, 24, 20, z + h, z + h + 7, G.stone); }
function gear(cx, cy, r, z, n) { for (let x = Math.floor(cx - r * 1.2 - 4); x <= cx + r * 1.2 + 4; x++) { let last = null; for (let y = Math.floor(cy - r * 1.2 - 4); y <= cy + r * 1.2 + 5; y++) { const d = Math.hypot(x - cx, y - cy), t = Math.atan2(y - cy, x - cx), a = (t / TAU * n + n * 2) % 1, s = (t / TAU * 6 + 12) % 1, inn = d < r + (a > 0.28 && a < 0.72 ? r * 0.12 + 3 : 0) && !(d > r * 0.3 && d < r * 0.72 && s > 0.16 && s < 0.84); if (inn) { m.plot(x, y, z, G.brass, 0, 0, 1, x, y, Math.abs(d - r * 0.86) < 1.4 ? -0.16 : 0); m.solid(x, y, z - 10, z, true); last = y; } else if (last !== null) { for (let q = 1; q < 11; q++) m.plot(x, last + 0.9, z - q, G.brass, 0, 1, 0, x, q); last = null; } } } }
function shelf(x, y, z, w) { B(x, y, w, 16, z, z + 56, G.wood, G.books); B(x - 3, y - 2, w + 6, 20, z + 56, z + 61, G.wood); }
function tower(x, y, z) { C(x, y, 15, z, z + 82, G.stone); m.field(x - 22, y - 22, x + 23, y + 23, (a, b) => { const d = Math.hypot(a - x, b - y) / 21; return d > 1 ? null : z + 82 + 42 * (1 - d); }, G.slate, { float: true, z0: z + 82 }); }
function tree(x, y, z, mt, s = 1) { C(x, y, 4 * s, z, z + 30 * s, G.wood); for (let i = 0; i < 7; i++) { const a = i / 7 * TAU; m.blob(x + (i ? Math.cos(a) * 16 * s : 0), y + (i ? Math.sin(a) * 11 * s : 0), z + (42 + 8 * rand(i, x)) * s, (13 + 4 * rand(i, y)) * s, mt, { sz: 0.8 }); } }
function bits(x, y, z, n, s) { for (let i = 0; i < n; i++) { const a = rand(s, i) * TAU, d = 50 + 60 * rand(s, i, 1), b = 3 + 6 * rand(s, i, 2); m.blob(x + Math.cos(a) * d, y + Math.sin(a) * d * 0.8, z - 20 + 60 * rand(s, i, 3), b, i % 3 ? G.dirt : G.stone, { sz: 0.8, sy: 0.8 }); } }
const S = [[100, 170, 84, 62, 0], [448, 330, 76, 66, -30], [92, 560, 74, 64, -50], [452, 720, 80, 66, 0], [88, 950, 82, 62, -20], [456, 1110, 74, 64, -46], [96, 1330, 78, 64, 0], [440, 1500, 84, 64, -26], [100, 1720, 78, 62, -40], [440, 1850, 74, 56, -10]];
S.forEach(([x, y, a, b, z], i) => { isle(x, y, a, b, z, [G.pave, G.pave, G.pave, G.moss, G.pave, G.pave, G.moss, G.pave, G.moss, G.moss][i]); bits(x, y, z, 9, i); });
torii(100, 170, 0); tree(152, 190, 0, G.pink, 0.8); ruin(448, 330, -30); column(60, 550, -50, 70, 1); column(104, 580, -50, 34, 0); column(136, 545, -50, 56, 1);
tower(434, 716, 0); tree(492, 740, 0, G.leaf, 0.8); gear(88, 950, 42, 22, 13); gear(136, 984, 20, 14, 8); shelf(414, 1096, -46, 78); shelf(424, 1140, -46, 60);
tree(80, 1320, 0, G.leaf, 1.5); tree(136, 1350, 0, G.leaf, 0.7); for (const [a, b, h] of [[0, 0, 60], [-20, 10, 30], [18, 14, 36], [-34, -10, 20], [36, -8, 24]]) m.field(440 + a - 8, 1500 + b - 8, 440 + a + 9, 1500 + b + 9, (c, d) => { const q = Math.max(Math.abs(c - 440 - a), Math.abs(d - 1500 - b)) / 8; return q > 1 ? null : -26 + h * (1 - q * q * 0.4); }, G.ice, { float: true, z0: -26 });
{ const x = 100, y = 1720, z = -40; for (const d of [-1, 1]) { C(x + d * 30, y + 6, 2, z, z + 50, G.red); m.blob(x + d * 30, y + 8, z + 40, 6, G.glow); } B(x - 34, y - 26, 68, 34, z, z + 30, G.wood); m.roof(x, y - 9, 44, 30, z + 30, 26, G.slate, { up: 7, ridge: G.black }); }
torii(430, 1846, -10); tree(486, 1868, -10, G.pink, 0.7);
for (let i = 0; i < 40; i++) { const y = rand(i, 1) * H, x = rc(y) + (rand(i, 2) - 0.5) * 190; m.blob(x, y, -150 + 100 * rand(i, 3), 2 + 6 * rand(i, 4), i % 4 ? G.dirt : G.stone, { sz: 0.8, sy: 0.8 }); }
for (let y = 0; y < H; y += 90) m.light(rc(y), y, SEA + 150, 150, "7a40b8", 0.4, 0);
export { m, H };
export const stages = { a: { amb: 0.4, sun: 0.44, lamp: 0.9, post: fog(H, "#3a2060", 0.4, 200, { z0: SEA }), grade: (c) => gray(c, 0.86, [1, 0.94, 1.02]) } };
