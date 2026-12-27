// 세계수의 숲: 하늘까지 닿은 나무의 뿌리와 줄기, 개울, 나무 위 엘프 마을과 흔들다리, 벌집, 빛나는 버섯
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const cx = (y) => 270 + 50 * Math.sin(y / H * TAU + 1) + 16 * Math.sin(y / H * TAU * 3), sx = (y) => 96 + 40 * Math.sin(y / H * TAU * 2 + 3);
const G = {
  moss: m.material({ ramp: ramp(["0c1a16", "13261c", "1c3424", "28442c", "385636", "4c6a44"]), soft: 1, dither: 0.08, tex: (u, v, x, y) => tuft(x, y, 7, 3, H) * 0.13 + (tileFbm(x / 56, y / 56.47, 0, 34, 5) - 0.5) * 0.36 - 0.08 + (rand(x >> 1, y >> 1, 9) > 0.993 ? 0.3 : 0) }),
  path: m.material({ ramp: ramp(["1a1a16", "28261e", "3a3528", "4e4834", "645c44"]), soft: 1, dither: 0.08, tex: (u, v, x, y) => (tileFbm(x / 16, y / 16, 0, 120, 4) - 0.5) * 0.45 - 0.08 }),
  water: m.material({ ramp: ramp(["0c2a2c", "123a3a", "1c4e4a", "2c665c", "4c8874"]), dither: 0.04, tex: (u, v, x, y) => (Math.sin(y / 4.4 + tileNoise(x / 11, y / 11.03, 0, 174, 3) * 7) > 0.88 ? 0.28 : 0) - 0.06 }),
  bark: m.material({ ramp: ramp(["17130f", "241d17", "352b20", "4a3d2c", "60513a", "78684c"]), dither: 0.05, tex: (u, v, x, y, z) => (tileNoise(x / 4, (y + z) / 26, 0, 74, 8) - 0.5) * 0.5 - 0.02 + (tileFbm(x / 20, (y - z) / 20, 0, 96, 3) > 0.63 ? -0.1 : 0) }),
  leaf: m.material({ ramp: ramp(["0e2019", "163020", "21432a", "2f5834", "426e40", "5c864e"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 8, 21, H) * 0.16 }),
  gold: m.material({ ramp: ramp(["2c2a14", "464218", "666022", "887e34", "a89c50"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 7, 31, H) * 0.16 }),
  fern: m.material({ ramp: ramp(["10281c", "1a3c26", "285432", "3c6e40", "588a52"]), soft: 1, tex: (u, v, x, y, z) => ((x + y) % 5 < 2 ? -0.13 : 0) }),
  stone: m.material({ ramp: ramp(["18201e", "26302a", "38433a", "4c584a", "64705c"]), tex: (u, v, x, y, z) => (tileNoise(x / 6, (y + z) / 6, 0, 320, 8) - 0.5) * 0.24 }),
  plank: m.material({ ramp: ramp(["201812", "32261a", "483826", "604c34", "786244"]), tex: (u, v, x, y) => (y % 7 < 1.2 ? -0.15 : 0) }),
  roof: m.material({ ramp: ramp(["1c2c1a", "2a4224", "3e5a30", "567440", "728e54"]), tex: (u, v, x, y, z) => (z % 6 < 1.4 ? -0.13 : 0) + (rand(x >> 2, z >> 2, 4) - 0.5) * 0.14 }),
  win: m.material({ ramp: ramp(["3a2c18", "a88038", "d8b058", "f0d890"]), emit: (u, v) => 0.55 }),
  cap: m.material({ ramp: ramp(["14303c", "1e485a", "30687a", "4c8a90", "78aca4"]), tex: (u, v, x, y, z) => (rand(x >> 2, (y - z) >> 2, 5) > 0.86 ? 0.26 : 0.04) }),
  stem: m.material({ ramp: ramp(["3c4c48", "5c6e64", "80907e", "a4b09a"]) }),
  hive: m.material({ ramp: ramp(["3c260e", "644016", "8c6020", "b08434", "d0a854"]), tex: (u, v, x, y, z) => { const b = Math.floor(z / 6); return (z % 6 < 1.4 || (x + (b % 2) * 4) % 8 < 1.4 ? -0.2 : 0.04); } }),
  flower: m.material({ ramp: ramp(["4c2c50", "74486c", "a07090", "c89cb0"]), tex: () => 0.1 }),
};
const bed = (x, y) => Math.abs(x - sx(y)) + (tileNoise(x / 12, y / 12, 0, 160, 6) - 0.5) * 16;
m.ground((x, y) => { if (bed(x, y) < 25) return [G.water, -9]; const d = Math.abs(x - cx(y)) + (tileNoise(x / 10, y / 10, 0, 192, 7) - 0.5) * 20; return d < 40 ? [G.path, 0] : [G.moss, 0, bed(x, y) < 28 ? 0.1 : 0]; });
// 뿌리: 굽이치며 땅에 묻힌다
function root(x, y, an, len, r, s) { let a = an; for (let i = 0; i < len; i++) { a += (tileNoise(i / 26, s, 0, 0, s) - 0.5) * 0.09; x += Math.cos(a); y += Math.sin(a) * 0.8; const k = i / len, z = r * 0.5 * Math.sin(i / 38 + s) - k * r * 0.7; m.blob(x, y, z, r * (1 - k * 0.75), G.bark, { sz: 0.9 }); } }
// 거대한 줄기 (세계수의 곁줄기): 위쪽은 화면 밖으로 이어지듯 잎이 덮는다
function trunk(x, y, r, h, s) { for (let i = 0; i < 9; i++) root(x + Math.cos(i * 0.7) * r * 0.6, y + Math.sin(i * 0.7) * r * 0.4, i * 0.7 + rand(s, i) * 0.4, r * (2 + 1.6 * rand(s, i, 2)), r * 0.3, s * 9 + i); for (let z = 0; z < h; z++) { const k = r * (1 + 0.55 * Math.exp(-z / 16)); for (let a = -k; a <= k; a++) { const q = Math.sqrt(1 - (a / k) ** 2), n = 1 + 0.06 * Math.sin(a / 3 + s); m.plot(x + a, y + q * k * 0.8 * n, z, G.bark, a / k * 0.9, q, 0.1, a, h - z, Math.sin(a / 3.4 + z / 40 + s) > 0.7 ? -0.13 : 0); } } for (let a = -r; a <= r; a++) for (let b = -r * 0.8; b <= r * 0.8; b++) if (Math.hypot(a / r, b / r / 0.8) < 1) { m.plot(x + a, y + b, h, G.bark, 0, 0, 1, a, b); m.solid(x + a, y + b, 0, h); } }
function canopy(x, y, z, r, s, mt = G.leaf) { for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, q = r * (0.55 + 0.35 * rand(s, i)); m.blob(x + Math.cos(a) * q, y + Math.sin(a) * q * 0.75, z + 10 * rand(s, i, 1), r * (0.3 + 0.14 * rand(s, i, 2)), mt, { sz: 0.7 }); } m.blob(x, y, z + 10, r * 0.62, mt, { sz: 0.6 }); for (let i = 0; i < 6; i++) m.blob(x + (rand(s, i, 5) - 0.5) * r, y + (rand(s, i, 6) - 0.5) * r * 0.7, z + 26 + 8 * rand(s, i, 7), r * 0.3, mt, { sz: 0.7 }); }
function house(x, y, z, s) { m.cyl(x, y, 38, z - 7, z, G.plank, { float: true }); m.cyl(x, y - 4, 21, z, z + 28, G.plank, { float: true }); m.field(x - 32, y - 36, x + 33, y + 29, (a, b) => { const d = Math.hypot(a - x, b - y + 4) / 31; return d > 1 ? null : z + 26 + 36 * (1 - d) ** 1.25; }, G.roof, { float: true, z0: z + 26 }); m.box(x - 5, y + 17, 11, 1, z + 4, z + 22, G.win, G.win, { float: true }); m.light(x, y + 27, z + 8, 54, "e8c068", 0.65, 14); }
function mush(x, y, s, k = 1) { m.cyl(x, y, 3.4 * s, 0, 17 * s, G.stem); m.blob(x, y, 17 * s, 12 * s, G.cap, { sy: 0.62, sz: 0.55 }); m.light(x, y + 8, 12 * s, 52 * s, "58c0b8", 0.55 * k, 12); }
function tree(x, y, s, mt) { m.cyl(x, y, 5 * s, 0, 36 * s, G.bark); m.blob(x, y, 52 * s, 22 * s, mt, { sz: 0.8 }); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU + rand(x, y) * 6; m.blob(x + Math.cos(a) * 20 * s, y + Math.sin(a) * 14 * s, (46 + 13 * rand(i, x)) * s, (12 + 6 * rand(x, y, i)) * s, mt, { sz: 0.8 }); } }
function hang(x0, y0, z0, x1, y1, z1) { const n = Math.hypot(x1 - x0, y1 - y0) | 0; for (let i = 0; i <= n; i++) { const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, z = z0 + (z1 - z0) * t - 22 * 4 * t * (1 - t) * 0.6; if (i % 6 < 5) m.box(x, y - 8, 1.6, 17, z - 2, z, G.plank, G.plank, { float: true }); for (const b of [-9, 9]) { m.box(x, y + b, 1, 2, z + 11, z + 13, G.bark, G.bark, { float: true }); if (i % 14 < 1) m.box(x, y + b, 2, 2, z, z + 12, G.bark, G.bark, { float: true }); } } }
const mote = (p) => { for (let i = 0; i < 130; i++) p.glow(rand(i, 1) * W, rand(i, 2) * H, 3, hex(i % 3 ? "#7ca850" : "#d0c070"), 0.35); };
const rays = (col, amt) => (c, x, sy) => { const t = (x + sy * 0.5) / 60, k = clamp((tileNoise(t, 0, 16, 0, 5) - 0.6) * 3) * clamp(tileFbm(x / 120, sy / 120, 0, 16, 6) * 1.4 - 0.3) * amt; return k > 0.04 ? mix(c, hex(col), Math.floor(k * 8) / 8) : c; };
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
trunk(452, 520, 50, 126, 1); trunk(60, 1210, 44, 112, 2); trunk(480, 1560, 46, 130, 3); trunk(40, 330, 34, 100, 4);
root(420, 900, 3.0, 330, 21, 41); root(520, 1010, 3.35, 300, 16, 42); root(130, 1720, 0.15, 300, 19, 43); root(20, 720, 0.2, 200, 16, 44);
house(382, 566, 92, 1); house(126, 1254, 80, 2); house(412, 1620, 98, 3); house(104, 372, 74, 4);
hang(140, 380, 74, 346, 556, 92); hang(160, 1268, 80, 376, 1610, 98);
canopy(478, 470, 140, 74, 5); canopy(20, 1170, 126, 64, 6, G.gold); canopy(512, 1500, 142, 66, 7); canopy(8, 290, 112, 52, 8);
for (const [x, y, r] of [[330, 1090, 20], [368, 1120, 14], [440, 1290, 18]]) { m.cyl(x, y, r * 0.5, 0, 14, G.bark); m.blob(x, y, 14 + r, r, G.hive, { sz: 1.25 }); m.blob(x, y + r * 0.9, 14 + r * 0.8, r * 0.26, G.bark); m.light(x, y + r + 6, 16, 54, "e0a840", 0.55, 12); }
let k = 0; for (let gy = 0; gy < H; gy += 34) for (let gx = 0; gx < W; gx += 36) { k++; const x = gx + 30 * rand(k, 1), y = gy + 28 * rand(k, 2), d = Math.abs(x - cx(y)); const near = (a, b) => m.top[(((y + b) | 0) % H + H) % H * W + clamp((x + a) | 0, 0, W - 1)] > 9; if (bed(x, y) < 40 || d < 54 || near(0, 0) || near(16, 0) || near(-16, 0) || near(0, 18) || near(0, -14)) continue; const q = rand(k, 3); if (q < 0.42 && d > 84) tree(x, y, 0.75 + 0.45 * rand(k, 4), q < 0.09 ? G.gold : G.leaf); else if (q < 0.485) mush(x, y, 0.6 + 0.7 * rand(k, 4)); else if (q < 0.74) for (let i = 0; i < 7; i++) { const a = i / 7 * TAU; for (let j = 0; j < 13; j++) m.blob(x + Math.cos(a) * j, y + Math.sin(a) * j * 0.8, 8 + 5 * Math.sin(j / 4.2) - j * 0.5, 2.6 - j * 0.12, G.fern); } else if (q < 0.84) for (let i = 0; i < 5; i++) m.blob(x + 16 * (rand(k, i) - 0.5), y + 12 * (rand(i, k) - 0.5), 5, 2.4, G.flower); else if (q < 0.92) m.blob(x, y, 0, 7 + 7 * rand(k, 5), G.stone, { sz: 0.8 }); }
}
export const kit = { G, cx, sx, bed, root, trunk, canopy, house, mush, tree, hang };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.48, lamp: 0.7, post: fog(H, "#3a5a48", 0.4, 90), over: mote, grade: (c) => gray(c, 0.74, [1, 0.96, 1]) },
  b: { amb: 0.31, sun: 0.32, lamp: 1.25, post: fog(H, "#1e4450", 0.7, 110), over: mote, grade: (c) => gray(c, 0.76, [0.84, 0.95, 1.2]) },
};
