// 별의 도서관: 별하늘 위에 뜬 서고. 끝없는 서가, 별자리를 새긴 바닥, 천구의, 계단과 촛대, 떠 있는 책
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H), SEA = -170;
const WD = ["1a1226", "281b34", "3a2842", "50384e", "684c5a", "826466"];
const G = {
  sky: m.material({ ramp: ramp(["080a20", "0e1130", "161a42", "222656", "32366c", "8088b8"]), dither: 0.05, emit: (u, v) => { const n = tileFbm(u / 90, v / 91.4, 0, 21, 4), r = rand(u >> 1, v >> 1, 7); return r > 0.9965 ? 0.95 : r > 0.993 ? 0.7 : clamp((n - 0.36) * 1.5) * 0.72; } }),
  floor: m.material({ ramp: ramp(["14142e", "1e1e40", "2a2a52", "3a3a66", "4e4e7a", "66668e"]), dither: 0.04, tex: (u, v, x, y) => { const a = Math.floor(x / 30), b = Math.floor(y / 30); return ((a + b) % 2 ? 0.07 : -0.03) - 0.14 - (x % 30 < 1 || y % 30 < 1 ? 0.12 : 0) + (rand(a, b, 3) - 0.5) * 0.08; } }),
  rug: m.material({ ramp: ramp(["22122e", "341c40", "482a50", "5e3e62", "786078"]), dither: 0.04, tex: (u, v, x, y) => { const d = Math.abs(x - 270); return d > 27 ? 0.3 : d > 24 ? -0.12 : ((d + Math.abs((y % 60) - 30)) % 30 < 2.5 ? 0.18 : 0) - 0.06; } }),
  wall: m.material({ ramp: ramp(["10102a", "1a1a3a", "28284e", "383862", "4c4c78"]), tex: (u, v) => (v % 18 < 1.4 || (u + (Math.floor(v / 18) % 2) * 14) % 28 < 1.4 ? -0.14 : 0) }),
  wood: m.material({ ramp: ramp(WD), tex: (u, v, x, y) => (y % 8 < 1 ? -0.09 : 0) }),
  books: m.material({ ramp: ramp(["140e20", "4a2436", "2c3a62", "5c4630", "2a4a48", "4e3460", "7c6a5a", "8a7038"]), emit: (u, v) => { const r = v % 19, c = u % 40; if (c < 2.4) return 0.02; if (r < 3) return 0.02; const b = Math.floor(u / 4 + Math.floor(v / 19) * 7), h = 4 + 5 * rand(b, 3); if (r < h - 1 || u % 4 < 0.8) return 0.02; return 0.13 + Math.floor(rand(b, Math.floor(v / 19), 5) * 6.6) / 8; } }),
  gold: m.material({ ramp: ramp(["2e2438", "5a4644", "8a7048", "b89c5c", "dcc88c"]) }),
  flame: m.material({ ramp: ramp(["a86830", "e0a850", "f8dc90", "fff4cc"]), emit: () => 0.7 }),
  orb: m.material({ ramp: ramp(["1c2660", "304690", "5070b4", "88a4d4", "c8d8f0"]), tex: (u, v, x, y, z) => (tileFbm(x / 12, (y - z) / 12, 0, 160, 5) > 0.54 ? 0.2 : 0) }),
  paper: m.material({ ramp: ramp(["3c3448", "6a5c66", "988880", "c0b098"]), tex: (u, v) => (v % 4 < 1 ? -0.14 : 0) }),
};
const slabs = [[34, 30, 472, 560], [56, 700, 428, 480], [30, 1290, 480, 520]];
const inS = (x, y) => slabs.some(([a, b, w, h]) => x >= a && x < a + w && y >= b && y < b + h);
m.ground((x, y) => [G.sky, SEA]);
function strip(y0, y1) { for (let y = y0; y < y1; y++) m.box(236, y, 68, 1, -14, 0, G.floor, G.wall, { float: true }); for (const s of [234, 302]) { m.box(s, y0, 4, y1 - y0, 13, 16, G.gold, G.gold, { float: true }); for (let y = y0; y < y1; y += 18) m.box(s, y, 4, 4, 0, 13, G.gold); } }
function star(x, y, r, s) { for (let a = 0; a < TAU; a += 0.6 / r) for (const q of [r, r - 9]) { m.plot(x + Math.cos(a) * q, y + Math.sin(a) * q * 0.94, 1.4, G.gold, 0, 0, 1, 0, 0, 0.05); m.plot(x + Math.cos(a) * (q - 1), y + Math.sin(a) * (q - 1) * 0.94, 1.4, G.gold, 0, 0, 1, 0, 0, -0.12); } const P = []; for (let i = 0; i < 7; i++) { const a = i / 7 * TAU + rand(s, i), q = r * (0.3 + 0.5 * rand(s, i, 2)); P.push([x + Math.cos(a) * q, y + Math.sin(a) * q * 0.9]); } P.forEach(([a, b], i) => { const [c, d] = P[(i + 1) % 7]; if (i < 6) for (let t = 0; t < 1; t += 0.01) m.plot(a + (c - a) * t, b + (d - b) * t, 1.4, G.orb, 0, 0, 1); m.cyl(a, b, 3.4, 0, 2, G.gold); }); }
function shelf(x, y, w, h, s) { m.box(x, y, w, 20, 0, h, G.wood, G.books); m.box(x - 3, y - 2, w + 6, 24, h, h + 5, G.wood, G.gold); for (const a of [x - 3, x + w - 1]) m.box(a, y - 1, 5, 23, 0, h, G.wood); for (let i = 0; i < 3; i++) if (rand(s, i) < 0.7) m.box(x + 8 + rand(s, i, 2) * (w - 30), y + 3, 16, 11, h + 5, h + 8 + (4 * rand(s, i, 4) | 0), G.paper, G.books); if (rand(s, 9) < 0.35) for (let q = 0; q < h; q++) { const a = x + w * 0.6; for (const b of [0, 11]) m.box(a + b, y + 34 - q * 0.16, 2, 2, q, q + 1, G.gold, G.gold, { float: true }); if (q % 9 < 2) m.box(a, y + 34 - q * 0.16, 12, 2, q, q + 1, G.gold, G.gold, { float: true }); } }
function candle(x, y, h = 34) { m.cyl(x, y, 6, 0, 4, G.gold); m.cyl(x, y, 1.8, 4, h, G.gold); m.box(x - 10, y - 1, 21, 3, h, h + 3, G.gold, G.gold, { float: true }); for (const a of [-9, 0, 9]) { m.box(x + a - 1, y - 1, 3, 3, h + 3, h + 10, G.paper, G.paper, { float: true }); m.blob(x + a, y, h + 13, 2.4, G.flame, { sz: 1.6 }); } m.light(x, y + 8, h, 66, "e8b068", 0.65, 20); }
function globe(x, y, r) { m.cyl(x, y, r * 0.7, 0, 8, G.gold); m.cyl(x, y, 4, 8, 24, G.gold); m.blob(x, y, 26 + r, r, G.orb, { sy: 0.72, sz: 0.72 }); for (let a = 0; a < TAU; a += 0.012) { const R = r + 7; m.blob(x + Math.cos(a) * R, y + Math.sin(a) * R * 0.55, 26 + r + Math.cos(a) * R * 0.5, 1.5, G.gold); m.blob(x + Math.cos(a) * R * 0.8, y + Math.cos(a) * 4, 26 + r + Math.sin(a) * R, 1.5, G.gold); } m.light(x, y + 12, 30, r * 4, "80a0e8", 0.5, 24); }
function pile(x, y, s) { let z = 0; for (let i = 0; i < 3 + 4 * rand(s); i++) { const w = 17 + 6 * rand(s, i), d = 12; m.box(x - w / 2 + 4 * (rand(s, i, 1) - 0.5), y - d / 2, w, d, z, z + 5, i % 2 ? G.wood : G.rug, G.paper); z += 5; } }
function desk(x, y, s) { m.box(x - 30, y - 14, 60, 28, 16, 21, G.wood, G.wood, { float: true }); for (const [a, b] of [[-29, -13], [25, -13], [-29, 9], [25, 9]]) m.box(x + a, y + b, 4, 4, 0, 16, G.wood); m.box(x - 16, y - 6, 30, 14, 21, 23, G.paper); pile(x + 40, y + 6, s); m.blob(x + 21, y - 3, 27, 2.6, G.flame, { sz: 1.6 }); m.light(x + 21, y + 4, 24, 46, "e8b068", 0.6, 12); }
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
for (const [x, y, w, h] of slabs) { m.box(x, y, w, h, -34, 0, G.floor, G.wall, { float: true }); m.box(x + 10, y + 10, w - 20, h - 30, -60, -34, G.wall, G.wall, { float: true }); for (const [a, b, c, d] of [[0, 0, w, 7], [0, h - 7, w, 7], [0, 0, 7, h], [w - 7, 0, 7, h]]) if (c > d) { m.box(x + a, y + b, 270 - 46 - x, d, 0, 11, G.gold, G.wall); m.box(316, y + b, x + w - 316, d, 0, 11, G.gold, G.wall); } else m.box(x + a, y + b, c, d, 0, 11, G.gold, G.wall); }
strip(586, 704); strip(1176, 1294); strip(1806, 1952);
for (let y = 0; y < H; y++) for (let x = 238; x < 302; x++) if (true) m.plot(x, y, 1, G.rug, 0, 0, 1, x, y);
star(270, 310, 78, 1); star(270, 940, 84, 2); star(270, 1550, 80, 3);
let s = 0; for (const [x, y, w, h] of slabs) { for (let b = y + 26; b < y + h - 40; b += 66) { for (const [a, c] of [[x + 14, 166 - x], [366, x + w - 14 - 366]]) { s++; if (c < 40) continue; if (rand(s, 1) < 0.17) { desk(a + c / 2, b + 22, s); continue; } shelf(a, b, c, 52 + 30 * rand(s, 2), s); } } for (const q of [-1, 1]) for (let b = y + 60; b < y + h - 40; b += 130) candle(270 + q * 60, b); }
globe(270, 310, 24); globe(270, 940, 28); globe(270, 1550, 25);
for (let i = 0; i < 9; i++) pile(270 + (i % 2 ? 1 : -1) * (74 + 12 * rand(i)), 120 + i * 200, i + 3);
// 떠 있는 책과 책장 조각
for (let i = 0; i < 16; i++) { const y = [640, 1240, 1870][i % 3] + (rand(i, 1) - 0.5) * 70, x = i % 2 ? 20 + 170 * rand(i, 2) : 350 + 170 * rand(i, 2), z = -60 + 50 * rand(i, 3), t = rand(i, 4) - 0.5; for (let q = -13; q <= 13; q++) m.box(x + q, y + q * t, 1, 17, z + 5 - Math.abs(Math.abs(q) - 7) * 0.8, z + 7 - Math.abs(Math.abs(q) - 7) * 0.8, Math.abs(q) < 1 ? G.gold : G.paper, G.rug, { float: true }); }
}
export const kit = { G, SEA, strip, star, shelf, candle, globe, pile, desk };
export { m, H };
export const stages = {
  a: { amb: 0.4, sun: 0.42, lamp: 0.75, post: fog(H, "#3a3a70", 0.35, 60), grade: (c) => gray(c, 0.74, [1, 0.97, 1]) },
  b: { amb: 0.32, sun: 0.32, lamp: 1.2, post: fog(H, "#3c2a6c", 0.6, 80), grade: (c) => gray(c, 0.72, [0.96, 0.88, 1.16]) },
};
