// 용의 둥지: 용암 바다 위 검은 바위섬과 용 신전. 거대한 뼈, 보물 더미, 용 석상, 용암 폭포
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const cx = (y) => 270 + 30 * Math.sin(y / H * TAU + 2);
const ST = ["180e10", "261618", "382224", "4c3230", "62443e", "7a5a4e"];
const G = {
  lava: m.material({ ramp: ramp(["34100e", "50180e", "742410", "9c3a12", "c05c1c", "d8882e"]), dither: 0.05, emit: (u, v) => { const wx = u + (tileNoise(u / 20, v / 20, 0, 96, 6) - 0.5) * 18, d = Math.abs(tileNoise(wx / 40, v / 40, 0, 48, 4) - 0.5), e = Math.abs(tileNoise(wx / 17, v / 17.14, 0, 112, 5) - 0.5), b = tileFbm(u / 80, v / 80, 0, 24, 8); return clamp(0.26 + (b - 0.5) * 0.7 + (d < 0.05 ? 0.4 - d * 5 : 0) + (e < 0.035 ? 0.17 : 0)); } }),
  rock: m.material({ ramp: ramp(["120a0e", "1c1114", "2a1a1c", "3a2626", "4e3632", "644a42"]), dither: 0.06, tex: (u, v, x, y, z, nx, ny, nz) => (tileFbm(x / 24, (y + z) / 24, 0, 80, 8) - 0.5) * 0.5 + (nz > 0.7 && Math.abs(tileNoise(x / 26, y / 26, 0, 74, 3) - 0.5) < 0.02 ? -0.18 : 0) - 0.05 }),
  edge: m.material({ ramp: ramp(["2a100e", "4a1a10", "7a3014", "a8501c"]), tex: () => 0.1 }),
  pave: m.material({ ramp: ramp(ST), dither: 0.05, tex: (u, v, x, y) => { const b = Math.floor(y / 24), o = (b % 2) * 15, a = Math.floor((x + o) / 30); return (rand(a, b, 3) - 0.5) * 0.2 - 0.12 - (y % 24 < 1.4 || (x + o) % 30 < 1.4 ? 0.16 : 0); } }),
  stone: m.material({ ramp: ramp(ST), dither: 0.05, tex: (u, v, x, y, z, nx, ny, nz) => (nz < 0.6 && Math.floor(z) % 13 < 1 ? -0.13 : 0) + (tileNoise(x / 6, (y + z) / 6, 0, 320, 5) - 0.5) * 0.14 - 0.05 }),
  roof: m.material({ ramp: ramp(["240c10", "3c1416", "581f1c", "743024", "904a34"]), tex: (u, v, x, y, z) => { const b = Math.floor(z / 7); return (z % 7 < 1.4 ? -0.12 : 0) + ((x + (b % 2) * 4) % 9 < 1.4 ? -0.1 : 0); } }),
  gold: m.material({ ramp: ramp(["3c2010", "6c4418", "9c7026", "c49a40", "e0c474"]), tex: (u, v, x, y, z) => (rand(x >> 1, (y - z) >> 1, 4) - 0.5) * 0.4 }),
  bone: m.material({ ramp: ramp(["34282a", "544442", "766458", "988470", "b8a68c"]) }),
  fall: m.material({ ramp: ramp(["6a2010", "a04014", "cc6c20", "e8a848"]), emit: (u, v) => 0.35 + 0.4 * tileNoise(u / 3, v / 16, 0, 0, 4) }),
  fire: m.material({ ramp: ramp(["a84818", "d88030", "f0b858", "f8e0a0"]), emit: (u, v) => 0.8 - Math.abs(u) * 0.05 }),
  scale: m.material({ ramp: ramp(["2a1012", "44181a", "622624", "803c30", "a0583e"]), tex: (u, v, x, y, z) => { const b = Math.floor((y + z) / 6); return ((x + (b % 2) * 4) % 8 < 1.6 ? -0.14 : 0) + ((y + z) % 6 < 1.4 ? -0.12 : 0); } }),
  crys: m.material({ ramp: ramp(["6a1c14", "a03820", "d06a38", "eca868"]), tex: () => 0.1 }),
};
const SEA = -46;
const pools = [[70, 260, 74, 110], [470, 460, 84, 120], [60, 900, 96, 130], [490, 1080, 70, 120], [66, 1480, 80, 120], [478, 1600, 90, 110], [270, 1290, 54, 44], [500, 40, 60, 90], [500, 1960, 60, 90]];
const hot = (x, y) => { let q = 9; for (const [a, b, c, d] of pools) q = Math.min(q, Math.hypot((x - a) / c, (y - b) / d)); return q + (tileNoise(x / 24, y / 24, 0, 80, 3) - 0.5) * 0.42 + (tileNoise(x / 8, y / 8, 0, 240, 4) - 0.5) * 0.08; };
function rocks(x, y, r, h) { m.field(x - r, y - r * 0.8, x + r, y + r * 0.8, (a, b) => { const q = Math.hypot((a - x) / r, (b - y) / (r * 0.8)) + (tileNoise(a / 9, b / 9, 0, 0, x) - 0.5) * 0.5; return q > 0.85 ? null : h * (1 - q) ** 0.8; }, G.rock); }
function pillar(x, y, h, on) { m.cyl(x, y, 15, 0, 8, G.stone); m.cyl(x, y, 10, 8, h, G.stone, on ? {} : { cut: (d) => 5 * Math.round(2 * rand((d + 20) >> 3, x, y)) }); if (on) { m.cyl(x, y, 14, h, h + 7, G.stone); m.blob(x, y, h + 14, 7, G.fire, { sz: 1.5 }); m.light(x, y + 12, h - 10, 74, "e88038", 0.7, 26); } }
function temple(y) { const c = cx(y); m.box(c - 116, y - 56, 232, 112, 0, 14, G.stone); for (let i = 0; i < 4; i++) m.box(c - 40, y + 56 + i * 5, 80, 5, 0, 11 - i * 3, G.pave, G.stone); for (const s of [-1, 1]) { m.box(c + s * 80 - 32, y - 44, 64, 78, 14, 74, G.stone); m.roof(c + s * 80, y - 5, 42, 52, 74, 46, G.roof, { ridge: G.gold, up: 10 }); for (const b of [-1, 1]) m.box(c + s * 80 + b * 16 - 5, y + 34, 10, 1, 26, 60, G.fire, G.fire, { float: true }); m.light(c + s * 80, y + 46, 30, 60, "e88038", 0.6, 0); } m.box(c - 50, y - 20, 100, 18, 76, 92, G.stone, G.stone, { float: true }); m.roof(c, y - 11, 62, 22, 92, 26, G.roof, { ridge: G.gold, up: 10 }); }
function statue(x, y, d) { m.box(x - 22, y - 18, 44, 38, 0, 16, G.stone); for (let q = 0; q < 40; q++) { const t = q / 40; m.blob(x - d * 6 * Math.sin(t * 5), y - 4 + 6 * Math.sin(t * 3), 22 + q * 1.5, 11 - t * 4, G.scale); } m.blob(x + d * 5, y + 8, 84, 8.5, G.scale, { sz: 0.8 }); m.blob(x + d * 8, y + 17, 80, 5.5, G.scale, { sz: 0.7 }); for (const s of [-1, 1]) { for (let q = 0; q < 16; q++) m.blob(x + d * 5 + s * (5 + q * 0.5), y + 2 - q * 0.4, 90 + q * 0.7, 2.6 - q * 0.12, G.bone); for (let q = 0; q < 30; q++) m.box(x + s * (8 + q), y - 8, 1, 3, 48 + q * 0.9 - 26 * (q / 30) * (0.6 + 0.4 * Math.abs(Math.sin(q / 5))), 56 + q * 1.1, G.scale, G.scale, { float: true, add: q % 10 < 2 ? 0.14 : 0 }); } m.blob(x + d * 7, y + 14, 87, 1.8, G.fire); }
function hoard(x, y, r) { m.field(x - r, y - r * 0.7, x + r, y + r * 0.7, (a, b) => { const q = Math.hypot((a - x) / r, (b - y) / (r * 0.7)); return q > 1 ? null : r * 0.62 * (1 - q * q) + rand(a >> 1, b >> 1, 3) * 1.6; }, G.gold); m.light(x, y + 10, 14, r * 2, "d8a040", 0.4, 10); }
function ribs(x, y, n, r) { for (let i = 0; i < n; i++) { const yy = y + i * 19, k = r * Math.sin((i + 1.4) / (n + 1.6) * Math.PI); for (let a = 0; a <= Math.PI; a += 0.03) m.blob(x + Math.cos(a) * k, yy, Math.sin(a) * k * 0.95, 3.4, G.bone); m.blob(x, yy, k * 0.95, 6, G.bone); } const h = y + n * 19 + 20; m.blob(x, h, 12, 21, G.bone, { sz: 0.8 }); m.blob(x, h + 22, 8, 13, G.bone, { sz: 0.8 }); for (const s of [-1, 1]) { m.blob(x + s * 9, h + 11, 24, 5, G.rock); for (let q = 0; q < 26; q++) m.blob(x + s * (15 + q * 0.6), h - 8 - q * 0.7, 18 + q * 0.5, 4 - q * 0.13, G.bone); } }
function bridge(y0, y1) { for (let y = y0; y < y1; y++) { const c = cx(y); m.box(c - 26, y, 52, 1, -9, 1, G.pave, G.stone, { float: true }); for (const s of [-1, 1]) m.box(c + s * 26 - 3, y, 6, 1, -9, y % 28 < 8 ? 17 : 9, G.stone, G.stone, { float: true }); } }
const ember = (p) => { for (let i = 0; i < 150; i++) p.px(rand(i, 1) * W, rand(i, 2) * H, hex(i % 3 ? "#a84c20" : "#d08838")); };
m.ground((x, y) => [G.lava, SEA]);
for (let x = 0; x < W; x++) { let last = null; for (let y = -8; y < H + 60; y++) { const q = hot(x, y), yy = ((y % H) + H) % H; if (q >= 1) { const d = Math.abs(x - cx(y)); m.plot(x, y, 0, d < 44 && tileFbm(x / 30, yy / 30, 0, 64, 8) < 0.64 ? G.pave : G.rock, 0, 0, 1, x, yy, q < 1.05 ? 0.08 : 0); m.solid(x, yy, SEA, 0); last = y; } else if (last !== null) { for (let z = SEA; z < 0; z++) m.plot(x, last + 0.9, z, z < SEA + 7 ? G.edge : G.rock, 0, 0.9, 0, x, -z, z < SEA + 16 ? 0.1 : 0); last = null; } } }
for (const [a, b, c, d] of pools) m.light(a, b, SEA, Math.max(c, d) * 1.35, "d85820", 0.55, 0);
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
bridge(1240, 1342); temple(690); temple(1770);
for (const [y, d] of [[130, 1], [380, 1], [560, 0], [900, 1], [1010, 1], [1150, 0], [1420, 1], [1540, 1]]) for (const s of [-1, 1]) { const x = cx(y) + s * 72; if (hot(x, y) > 1.1) pillar(x, y, d || s > 0 ? 66 : 34, d || s > 0); }
for (const [x, y, d] of [[178, 836, 1], [372, 850, -1], [196, 1640, 1], [340, 1650, -1]]) statue(x, y, d);
ribs(420, 180, 7, 46); ribs(140, 1120, 6, 42); hoard(420, 760, 44); hoard(462, 800, 28); hoard(120, 690, 34); hoard(410, 1450, 40); hoard(130, 1700, 30); hoard(170, 470, 26);
let k = 0; for (let i = 0; i < 90; i++) { k++; const x = rand(k, 1) * W, y = rand(k, 2) * H; if (Math.abs(x - cx(y)) < 80 || hot(x, y) < 1.16 || m.top[(y | 0) * W + (x | 0)] > 6) continue; if (rand(k, 3) < 0.25) { for (let j = 0; j < 4; j++) { const r = 3 + 2 * rand(k, j), px = x + (j - 1.5) * 6, h = 14 + 22 * rand(j, k); m.field(px - r, y - r, px + r + 1, y + r + 1, (a, b) => { const q = Math.max(Math.abs(a - px), Math.abs(b - y)) / r; return q > 1 ? null : h * (1 - q * q * 0.4); }, G.crys); } m.light(x, y + 8, 12, 50, "e86830", 0.5, 12); } else rocks(x, y, 12 + 22 * rand(k, 4), 16 + 44 * rand(k, 5)); }
}
export const kit = { G, SEA, cx, hot, rocks, pillar, temple, statue, hoard, ribs, bridge };
export { m, H };
export const stages = {
  a: { amb: 0.4, sun: 0.44, lamp: 0.85, post: fog(H, "#5a2820", 0.4, 120, { z0: SEA }), over: ember, grade: (c) => gray(c, 0.78, [1, 0.94, 0.98]) },
  b: { amb: 0.32, sun: 0.28, lamp: 1.2, post: fog(H, "#3a1a30", 0.7, 140, { z0: SEA }), over: ember, grade: (c) => gray(c, 0.72, [1, 0.78, 1.12]) },
};
