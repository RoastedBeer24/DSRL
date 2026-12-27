// 도깨비 달밤 장터: 보름달 아래 늘어선 천막 장사, 초가와 기와집, 장승과 솟대, 달이 비친 연못
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const cx = (y) => 270 + 38 * Math.sin(y / H * TAU + 0.6) + 12 * Math.sin(y / H * TAU * 3);
const G = {
  dirt: m.material({ ramp: ramp(["1a1024", "281930", "38243c", "4a3246", "5e4252", "72545e"]), dither: 0.08, tex: (u, v, x, y) => (tileFbm(x / 30, y / 30, 0, 64, 3) - 0.5) * 0.3 - 0.1 + (rand(x >> 1, y >> 1, 4) > 0.985 ? 0.12 : 0) }),
  grass: m.material({ ramp: ramp(["120e22", "1a162e", "24203a", "302c46", "3e3c52", "4e4e5e"]), dither: 0.08, soft: 1, tex: (u, v, x, y) => tuft(x, y, 7, 5, H) * 0.12 - 0.05 }),
  water: m.material({ ramp: ramp(["100c26", "181438", "241e4a", "34305e", "4c4a78"]), dither: 0.04, tex: (u, v, x, y) => (Math.sin(y / 3.6 + tileNoise(x / 14, y / 14, 0, 137, 3) * 7) > 0.93 ? 0.25 : 0) - 0.06 }),
  moon: m.material({ ramp: ramp(["6a5a6a", "a08c7c", "cdb892", "e8d8ac"]), emit: (u, v) => 0.62 + 0.2 * tileFbm(u / 10, v / 10, 0, 0, 4) }),
  wood: m.material({ ramp: ramp(["1e1220", "2e1c2a", "422a34", "583a3e", "704e48"]), tex: (u, v) => (u % 9 < 1 ? -0.12 : 0) }),
  mud: m.material({ ramp: ramp(["2a1c2c", "3e2c38", "544044", "6a5450", "806a5e"]), tex: (u, v) => (u % 26 < 2 ? -0.24 : 0) }),
  thatch: m.material({ ramp: ramp(["2a1c26", "40302e", "584438", "705a44", "887052"]), soft: 1, tex: (u, v, x, y, z) => (rand(x >> 1, z >> 2, 3) - 0.5) * 0.18 + (z % 9 < 1.4 ? -0.1 : 0) }),
  tile: m.material({ ramp: ramp(["141026", "1e1836", "2c2448", "3c345c", "504870", "686088"]), tex: (u, v, x, y, z) => (x % 7 < 2 ? -0.13 : x % 7 < 4 ? 0.08 : 0) + (z % 8 < 1.3 ? -0.08 : 0) }),
  ridge: m.material({ ramp: ramp(["161028", "28203e", "3e3456", "564a6e"]) }),
  stone: m.material({ ramp: ramp(["1c162c", "2a2440", "3e3654", "544c68", "6c647e"]), tex: (u, v, x, y, z) => (tileNoise(x / 6, (y + z) / 6, 0, 320, 8) - 0.5) * 0.2 }),
  c0: m.material({ ramp: ramp(["34101e", "541a28", "782c34", "984640"]), soft: 1, tex: (u, v, x) => (x % 14 < 7 ? 0.24 : -0.04) }),
  c1: m.material({ ramp: ramp(["10203c", "1c3254", "2e4a6c", "486684"]), soft: 1, tex: (u, v, x) => (x % 14 < 7 ? 0.24 : -0.04) }),
  c2: m.material({ ramp: ramp(["123026", "1e4634", "306044", "4c7c58"]), soft: 1, tex: (u, v, x) => (x % 14 < 7 ? 0.24 : -0.04) }),
  c3: m.material({ ramp: ramp(["3a2414", "5a3a1c", "7e5628", "a0763c"]), soft: 1, tex: (u, v, x) => (x % 14 < 7 ? 0.24 : -0.04) }),
  lamp: m.material({ ramp: ramp(["7a3a20", "c06e30", "e8a850", "f8dc94"]), emit: (u, v) => clamp(0.85 - Math.abs(u) * 0.05) }),
  blue: m.material({ ramp: ramp(["1c5478", "3a8cac", "74c0d0", "c0ecec"]), emit: () => 0.62 }),
  paper: m.material({ ramp: ramp(["3a2430", "a8703c", "d8a050", "ecc87c"]), emit: (u, v) => (u % 7 < 1 || v % 9 < 1 ? 0.05 : 0.5) }),
  goods: m.material({ ramp: ramp(["5a2430", "2c5a50", "8a6a34", "3c4a80", "985048"]), emit: (u, v) => rand(u >> 2, v >> 2, 6) }),
  red: m.material({ ramp: ramp(["2c1020", "4c1a28", "702c30", "904a3c"]) }),
  pine: m.material({ ramp: ramp(["100e24", "181a32", "222a40", "2e3c4c", "3e5058"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 6, 21, H) * 0.16 }),
};
const pond = (x, y) => Math.hypot((x - 92) / 92, (y - 1010) / 76) + (tileNoise(x / 24, y / 24, 0, 0, 3) - 0.5) * 0.2;
m.ground((x, y) => { const d = Math.abs(x - cx(y)) + (tileNoise(x / 10, y / 10, 0, 192, 6) - 0.5) * 14, q = pond(x, y); if (q < 1) return [Math.hypot(x - 104, y - 1016) < 27 ? G.moon : G.water, -8]; return d < 62 ? [G.dirt, 0] : [G.grass, 0, q < 1.1 ? 0.1 : 0]; });
m.light(104, 1016, -6, 70, "e0c890", 0.5, 34);
function lantern(x, y, z, r = 6, k = 0.6) { m.blob(x, y, z, r, G.lamp, { sz: 1.1 }); m.light(x, y + 8, z - 4, 54, "e89850", k, 16); }
function stall(x, y, s) { const C = [G.c0, G.c1, G.c2, G.c3][s % 4]; m.box(x - 28, y - 8, 56, 22, 0, 15, G.goods, G.wood); for (let i = 0; i < 7; i++) m.blob(x - 23 + i * 7.6, y - 1 + 6 * rand(s, i), 17, 3.4, G.goods); for (const [a, b] of [[-30, -16], [28, -16], [-30, 16], [28, 16]]) m.box(x + a, y + b, 3, 3, 0, 42, G.wood); m.field(x - 36, y - 20, x + 37, y + 24, (a, b) => 42 + 16 * (1 - Math.abs((b - y - 2) / 22)) - 2 * Math.abs(Math.sin((a - x) / 9)), C, { float: true, z0: 40 }); lantern(x - 22, y + 24, 30); lantern(x + 22, y + 24, 30); }
function hut(x, y, w, d, s, tile) { const h = 34; m.box(x - w / 2, y - d / 2, w, d, 0, h, G.mud); if (tile) m.roof(x, y, w / 2 + 14, d / 2 + 15, h, 34, G.tile, { ridge: G.ridge, up: 8 }); else m.field(x - w / 2 - 13, y - d / 2 - 12, x + w / 2 + 14, y + d / 2 + 14, (a, b) => { const q = Math.max(Math.abs(a - x) / (w / 2 + 13), 0) ** 3 + (Math.abs(b - y) / (d / 2 + 13)) ** 2; return q > 1 ? null : h - 2 + 36 * Math.sqrt(1 - q) ** 1.2; }, G.thatch, { float: true, z0: h - 4 }); for (let i = 0; i < 2; i++) { const a = x - w * 0.3 + i * w * 0.36; if (rand(s, i) < 0.8) { m.box(a, y + d / 2, 18, 1, 6, 28, G.paper, G.paper, { float: true }); m.light(a + 9, y + d / 2 + 10, 12, 42, "e0a050", 0.55, 0); } } for (let i = 0; i < 3; i++) { m.blob(x + w / 2 + 6 + i * 8, y + d / 2 + 8, 5, 5.5, G.stone, { sz: 1.1 }); } }
function jang(x, y, k) { m.cyl(x, y, 7, 0, 62, k ? G.red : G.wood); m.box(x - 11, y - 6, 22, 13, 62, 67, G.ridge); m.box(x - 6, y - 4, 12, 8, 67, 76, G.ridge); for (const a of [-3.6, 3.6]) m.blob(x + a, y + 6, 50, 2.8, G.lamp); m.blob(x, y + 7, 43, 2.6, k ? G.wood : G.red); for (let a = -4; a <= 4; a++) m.box(x + a, y + 7, 1, 2, 33, 36 + (Math.abs(a) % 2), G.mud, G.mud, { float: true }); }
function sotdae(x, y) { m.cyl(x, y, 1.8, 0, 92, G.wood); m.blob(x, y, 95, 4.6, G.wood, { sz: 0.7 }); m.blob(x + 6, y, 99, 2.6, G.wood); }
function pine(x, y, s) { let a = x; for (let q = 0; q < 46 * s; q++) { a = x + 7 * Math.sin(q / 12 + x); m.cyl(a, y, 3.6 * s, q, q + 1, G.wood); } for (let i = 0; i < 5; i++) m.blob(a + (rand(x, i) - 0.5) * 44 * s, y + (rand(i, y) - 0.5) * 24 * s, (42 + 16 * rand(i, x)) * s, (15 + 6 * rand(x, y, i)) * s, G.pine, { sz: 0.42 }); }
function fire(x, y) { m.blob(x, y, 26, 4.4, G.blue, { sz: 1.5 }); m.light(x, y + 6, 22, 60, "4ea8d8", 0.7, 20); }
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
let s = 0; for (let i = 0; i < 16; i++) { const y = 60 + i * 118; for (const d of [-1, 1]) { s++; if (y > 900 && y < 1100 && d < 0 || rand(s) < 0.16) continue; stall(cx(y) + d * (99 + 5 * rand(s, 2)), y + 26 * rand(s, 3), s * 7 + (rand(s, 4) * 4 | 0)); } }
s = 0; for (const [x, y, t] of [[42, 120, 0], [52, 340, 1], [40, 560, 0], [58, 760, 1], [52, 1220, 0], [40, 1430, 1], [52, 1640, 0], [44, 1840, 0], [500, 70, 1], [494, 300, 0], [500, 500, 1], [500, 720, 0], [490, 930, 1], [506, 1130, 0], [492, 1330, 1], [494, 1560, 0], [500, 1780, 1]]) { if (Math.abs(x - cx(y)) < 170) { hut(x < 270 ? x - 16 : x + 16, y, 62, 44, ++s, t); } else hut(x, y, 72, 46, ++s, t); }
for (let i = 0; i < 6; i++) { const y = 150 + i * 320, c = cx(y); for (const d of [-1, 1]) m.cyl(c + d * 74, y, 2.4, 0, 88, G.wood); m.rope(c - 74, y, 86, c + 74, y, 86, 8, G.ridge, 30, (a, b, z) => lantern(a, b + 1, z - 8, 6, 0.6)); }
for (const y of [470, 1500]) { jang(cx(y) - 58, y, 0); jang(cx(y) + 58, y, 1); } sotdae(196, 1090); sotdae(214, 1104); sotdae(178, 1112);
for (const [x, y] of [[20, 930], [170, 940], [10, 1090], [470, 180], [84, 440], [458, 610], [454, 1240], [92, 1540], [450, 1680]]) pine(x, y, 1); for (const [x, y] of [[60, 960], [160, 1060], [30, 1040], [440, 420], [96, 660], [446, 1450]]) fire(x, y);
}
export const kit = { G, cx, lantern, stall, hut, jang, sotdae, pine, fire };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.44, lamp: 0.8, post: fog(H, "#4a3058", 0.5, 70), grade: (c) => gray(c, 0.86, [1, 0.96, 1]) },
  b: { amb: 0.3, sun: 0.36, lamp: 1.2, post: fog(H, "#2c3466", 0.75, 90), grade: (c) => gray(c, 0.8, [0.88, 0.95, 1.16]) },
};
