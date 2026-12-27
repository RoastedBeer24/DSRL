// 꽃이 지지 않는 뜰: 달밤의 물의 정원. 만개한 벚나무, 갈퀴 자국 난 흰 모래, 연못과 붉은 다리, 툇마루, 디딤돌
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const cx = (y) => 270 + 60 * Math.sin(y / H * TAU * 2);
const G = {
  moss: m.material({ ramp: ramp(["10122a", "181c38", "222a48", "303a58", "424e66"]), soft: 1, dither: 0.08, tex: (u, v, x, y) => tuft(x, y, 7, 3, H) * 0.12 - 0.04 }),
  sand: m.material({ ramp: ramp(["2c2c54", "3c3c68", "50527c", "686c90", "8488a4"]), soft: 1, tex: (u, v, x, y) => { let d = 999; for (const [a, b, r] of ROCKS) { const q = Math.hypot(x - a, (y - b) * 1.15) - r; if (q < d) d = q; } return (d < 34 ? (((d % 7) + 7) % 7 < 2.4 ? -0.14 : 0.04) : (x + 3 * Math.sin(y / 30)) % 7 < 2.4 ? -0.12 : 0.02) - 0.12; } }),
  water: m.material({ ramp: ramp(["0a0e2a", "10183c", "182450", "263666", "465a88"]), dither: 0.04, tex: (u, v, x, y) => (Math.sin(y / 3.6 + tileNoise(x / 14, y / 14, 0, 137, 3) * 7) > 0.92 ? 0.26 : 0) - 0.04 }),
  stone: m.material({ ramp: ramp(["1c1e3c", "2a2e50", "3e4466", "585e7c", "747a92"]), tex: (u, v, x, y, z) => (tileNoise(x / 6, (y + z) / 6, 0, 320, 8) - 0.5) * 0.2 }),
  bark: m.material({ ramp: ramp(["161228", "241c36", "362a46", "4a3c54"]) }),
  sakura: m.material({ ramp: ramp(["32204e", "4c3064", "6c487c", "8c6694", "ac8aac", "c8aec4"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 7, 31, H) * 0.16 }),
  red: m.material({ ramp: ramp(["2a1030", "46183c", "68284a", "884454"]) }),
  wood: m.material({ ramp: ramp(["1c1830", "2c2640", "403a54", "585068"]), tex: (u, v, x, y) => (x % 12 < 1 ? -0.12 : 0) }),
  tile: m.material({ ramp: ramp(["12122e", "1c1e40", "2a2e56", "3c426e", "545c86"]), tex: (u, v, x, y, z) => (x % 7 < 2 ? -0.13 : x % 7 < 4 ? 0.08 : 0) + (z % 8 < 1.3 ? -0.08 : 0) }),
  gold: m.material({ ramp: ramp(["3a2c3c", "6a5444", "98804c", "c4ac68"]) }),
  paper: m.material({ ramp: ramp(["3a3048", "a08054", "d0ac68", "ecd498"]), emit: (u, v) => (u % 8 < 1 || v % 10 < 1 ? 0.05 : 0.5) }),
  lamp: m.material({ ramp: ramp(["8a6038", "d0a050", "ecd088", "f8f0c0"]), emit: () => 0.65 }),
  moon: m.material({ ramp: ramp(["7a7a98", "a8a8bc", "ccccd0", "e8e6dc"]), emit: (u, v) => 0.6 + 0.2 * tileFbm(u / 10, v / 10, 0, 0, 4) }),
};
const ROCKS = [[96, 250, 20], [150, 330, 14], [430, 980, 22], [470, 1060, 13], [110, 1500, 20], [70, 1590, 13], [396, 900, 12]];
const pond = (x, y) => Math.min(Math.hypot((x - 420) / 150, (y - 440) / 150), Math.hypot((x - 110) / 150, (y - 960) / 170), Math.hypot((x - 420) / 150, (y - 1560) / 170)) + (tileNoise(x / 30, y / 30, 0, 64, 3) - 0.5) * 0.24;
const sand = (x, y) => Math.min(Math.hypot((x - 110) / 124, (y - 290) / 130), Math.hypot((x - 436) / 120, (y - 990) / 140), Math.hypot((x - 96) / 120, (y - 1540) / 130)) + (tileNoise(x / 34, y / 34.3, 0, 56, 6) - 0.5) * 0.16;
m.ground((x, y) => { const q = pond(x, y), s = sand(x, y); if (q < 1) return [Math.hypot(x - 408, y - 420) < 30 ? G.moon : G.water, -7]; if (s < 1) return [G.sand, 0]; return [G.moss, 0, q < 1.05 || s < 1.03 ? 0.12 : 0]; });
m.light(408, 420, -6, 80, "c0c4e8", 0.5, 34);
for (let i = 0; i < 260; i++) { const t = i / 260 * TAU; for (const [a, b, c, d] of [[420, 440, 156, 156], [110, 960, 156, 176], [420, 1560, 156, 176]]) { const x = a + Math.cos(t) * c, y = b + Math.sin(t) * d; if (x > 0 && x < W && Math.abs(pond(x, y) - 1.04) < 0.09 && i % 5 === 0) m.blob(x, y, 0, 5 + 5 * rand(i, a), G.stone, { sz: 0.7, sy: 0.8 }); } }
for (let y = 6; y < H; y += 27) { const x = cx(y) + 7 * (rand(y) - 0.5); if (pond(x, y) < 1.06) continue; m.cyl(x, y, 12 + 3 * rand(y, 2), 0, 3, G.stone); }
for (const [x, y, r] of ROCKS) { m.blob(x, y, 0, r, G.stone, { sz: 1.3, sy: 0.8 }); m.blob(x + r * 0.8, y + 5, 0, r * 0.5, G.stone, { sz: 0.8 }); }
function bridge(y, x0, x1) { for (let x = x0; x <= x1; x++) { const t = (x - x0) / (x1 - x0), k = Math.round(26 * Math.sin(t * Math.PI)); m.box(x, y - 17, 1, 34, k - 5, k, G.red, G.red, { float: true, add: x % 8 < 1.4 ? -0.14 : -0.03 }); for (const q of [-17, 14]) { m.box(x, y + q, 1, 3, k + 12, k + 15, G.red, G.red, { float: true, add: 0.07 }); if ((x - x0) % 22 < 4) m.box(x, y + q, 1, 3, k, k + 18, G.gold, G.red, { float: true }); } } }
bridge(500, 250, 400); bridge(1010, 130, 290); bridge(1600, 256, 420);
function hall(x, y, w, d) { m.box(x - w / 2 - 14, y - d / 2, w + 28, d + 20, 0, 9, G.wood); m.box(x - w / 2, y - d / 2, w, d, 9, 44, G.wood); for (let i = 0; i < Math.floor(w / 26); i++) { const a = x - w / 2 + 5 + i * 26; if (i % 3 === 1) continue; m.box(a, y + d / 2, 20, 1, 12, 40, G.paper, G.paper, { float: true }); m.light(a + 10, y + d / 2 + 12, 14, 44, "e0b070", 0.5, 0); } for (let i = 0; i <= 4; i++) m.cyl(x - w / 2 - 10 + i * (w + 20) / 4, y + d / 2 + 16, 2.4, 9, 44, G.wood, { float: true }); m.roof(x, y + 4, w / 2 + 24, d / 2 + 26, 44, 46, G.tile, { hip: 34, up: 10, ridge: G.gold }); }
hall(440, 170, 170, 62); hall(80, 700, 150, 60); hall(454, 1270, 160, 62); hall(90, 1800, 170, 60);
function lantern(x, y) { m.cyl(x, y, 7, 0, 4, G.stone); m.cyl(x, y, 3.2, 4, 20, G.stone); m.box(x - 7, y - 5, 14, 10, 20, 24, G.stone); m.box(x - 5, y - 4, 10, 8, 24, 33, G.stone, G.lamp); m.field(x - 11, y - 9, x + 12, y + 10, (a, b) => { const q = Math.max(Math.abs(a - x) / 11, Math.abs(b - y) / 9); return q > 1 ? null : 33 + 9 * (1 - q); }, G.stone, { float: true, z0: 33 }); m.light(x, y + 7, 26, 62, "e8c070", 0.65, 20); }
function tree(x, y, s) { let a = x; for (let q = 0; q < 40 * s; q++) { a = x + 6 * Math.sin(q / 13 + x); m.cyl(a, y, (5 - q / 22) * s, q, q + 1, G.bark); } for (let i = 0; i < 13; i++) { const t = i / 13 * TAU, r = i % 2 ? 30 : 17; m.blob(a + Math.cos(t) * r * s, y + Math.sin(t) * r * 0.72 * s, (46 + 14 * rand(i, x)) * s, (14 + 6 * rand(i, y)) * s, G.sakura, { sz: 0.72 }); } m.blob(a, y, 60 * s, 20 * s, G.sakura, { sz: 0.6 }); }
let k = 0; for (let gy = 20; gy < H; gy += 62) for (let gx = 10; gx < W; gx += 66) { k++; const x = gx + 40 * rand(k, 1), y = gy + 34 * rand(k, 2), near = (a, b) => m.top[(((y + b) | 0) % H + H) % H * W + clamp((x + a) | 0, 0, W - 1)] > 5; if (pond(x, y) < 1.14 || sand(x, y) < 1.12 || Math.abs(x - cx(y)) < 52 || near(0, 0) || near(26, 0) || near(-26, 0) || near(0, 26) || near(0, -26) || near(0, 60)) continue; if (rand(k, 3) < 0.8) tree(x, y, 0.8 + 0.4 * rand(k, 4)); else m.blob(x, y, 4, 13, G.moss, { sz: 0.8 }); }
for (let i = 0; i < 13; i++) { const y = 60 + i * 146, x = cx(y) + (i % 2 ? 34 : -34); if (pond(x, y) > 1.06) lantern(x, y); }
// 피안화 대신 물 위의 흰 꽃: 지지 않은 채 멈춰 있다
for (let i = 0; i < 46; i++) { const x = rand(i, 1) * W, y = rand(i, 2) * H; if (pond(x, y) < 0.9) for (let q = 0; q < 5; q++) m.blob(x + Math.cos(q * 1.26) * 3, y + Math.sin(q * 1.26) * 2.4, -5, 2.2, G.sakura, { sz: 0.6 }); }
export { m, H };
export const stages = { a: { amb: 0.36, sun: 0.42, lamp: 0.95, post: fog(H, "#34386c", 0.45, 70), grade: (c) => gray(c, 0.68, [1, 0.96, 1.02]) } };
