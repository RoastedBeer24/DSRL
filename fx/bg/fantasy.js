// 마법 왕국: 구름 위에 뜬 섬들, 학원 탑과 다리, 섬 사이로 빛을 주고받는 큰 거울
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const ST = ["171f3c", "232e50", "324064", "455578", "5d6e8e", "7a8ba4", "9aa9bb"];
const cloudL = (x, y) => tuft(x, y, 64, 3, H) * 0.16 + tuft(x, y, 24, 5, H) * 0.09 + (tileFbm(x / 90, y / 90, 0, Math.round(H / 90), 9) - 0.5) * 0.5 - 0.06;
const G = {
  cloud: m.material({ ramp: ramp(["1a2850", "24365f", "304470", "3e5582", "506894", "667ea6"]), dither: 0.06, soft: 1, tex: (u, v, x, y) => cloudL(x, y) }),
  grass: m.material({ ramp: ramp(["12253a", "1a3548", "244452", "315458", "42665e", "567868"]), soft: 1, dither: 0.05, tex: (u, v, x, y) => tuft(x, y, 7, 11, H) * 0.12 - 0.05 }),
  cliff: m.material({ ramp: ramp(["161a38", "20264a", "2c345c", "3c4670", "505c84"]), tex: (u, v, x, y, z) => (tileNoise(x / 7, z / 16, 0, 0, 8) - 0.5) * 0.4 + ((x + Math.floor(z / 11) * 5) % 13 < 1 ? -0.1 : 0) }),
  pave: m.material({ ramp: ramp(ST), tex: (u, v, x, y) => { const b = Math.floor(y / 12), j = (x + (b % 2) * 11) % 22; return (rand(Math.floor((x + (b % 2) * 11) / 22), b, 3) - 0.5) * 0.14 - 0.24 - (y % 12 < 1.2 || j < 1.2 ? 0.13 : 0); } }),
  wall: m.material({ ramp: ramp(ST), dither: 0.04, tex: (u, v, x, y, z) => { const b = Math.floor(z / 7), j = (u + 40 + (b % 2) * 6) % 13; return -0.14 - (z % 7 < 1 || j < 1 ? 0.09 : 0) + (rand(Math.floor((u + 40 + (b % 2) * 6) / 13), b, 5) - 0.5) * 0.08; } }),
  slate: m.material({ ramp: ramp(["141a48", "1e2660", "2c3678", "3e4a8e", "5662a2", "7480b8"]), tex: (u, v, x, y, z) => { const b = Math.floor(z / 7); return (z % 7 < 1.4 ? -0.12 : 0) + ((x + (b % 2) * 4) % 8 < 1 ? -0.08 : 0); } }),
  gold: m.material({ ramp: ramp(["3c3040", "64503e", "907044", "b89454", "d8bc78"]) }),
  glass: m.material({ ramp: ramp(["5a4838", "a07c48", "d0a860", "ecd090"]), emit: (u, v) => 0.55 + 0.3 * rand(u >> 1, v >> 2, 4) }),
  mirror: m.material({ ramp: ramp(["28407a", "3c5c98", "5c80b4", "88a8cc", "b4cce0"]), tex: (u, v, x, y, z) => ((x + z) % 26 < 7 ? 0.36 : 0.12) }),
  crystal: m.material({ ramp: ramp(["2c2c6c", "40408c", "5a5cae", "7c84cc", "a8b4e4"]), tex: () => 0.1 }),
  leaf: m.material({ ramp: ramp(["15223e", "1c2f4c", "27405a", "355466", "486a72", "608078"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 7, 21, H) * 0.15 }),
  bark: m.material({ ramp: ramp(["1a1830", "282440", "3a344e", "50485e"]) }),
  banner: m.material({ ramp: ramp(["1c2c70", "2c4090", "4058a8", "6480c4"]), tex: (u, v) => (u < 1 || v % 40 > 36 ? 0.3 : 0) }),
};
const SEA = -150;
m.ground((x, y) => [G.cloud, SEA]);
// 섬: 가장자리가 들쭉날쭉한 윗면과 아래로 뾰족하게 좁아지는 절벽
function island(cx, cy, rx, ry, z, path) {
  const e = (x, y) => Math.hypot((x - cx) / rx, (y - cy) / ry) + (tileNoise(x / 26, y / 26, 0, 0, cx) - 0.5) * 0.22 + (tileNoise(x / 9, y / 9, 0, 0, cy) - 0.5) * 0.06;
  for (let x = Math.floor(cx - rx * 1.3); x < cx + rx * 1.3; x++) { let last = null; for (let y = Math.floor(cy - ry * 1.3); y < cy + ry * 1.4; y++) { const q = e(x, y); if (q < 1) { const zz = z, pv = path && path(x, y); m.plot(x, y, zz, pv ? G.pave : G.grass, 0, 0, 1, x, y, q > 0.95 ? 0.1 : 0); m.solid(x, y, zz - 40, zz, true); last = y; } else if (last !== null) { const w = clamp(1 - Math.abs(x - cx) / rx), dp = 26 + 74 * w * (0.7 + 0.6 * tileNoise(x / 14, 0, 0, 0, cx + 2)); for (let q2 = 0; q2 < dp; q2++) m.plot(x, last + 0.9, z - q2, G.cliff, (x - cx) / rx * 0.4, 0.8, 0, x, q2, q2 < 5 ? 0.12 : -q2 / dp * 0.24); last = null; } } }
}
function tower(x, y, r, h, z = 0, o = {}) { m.cyl(x, y, r + 3, z, z + 9, G.wall); m.cyl(x, y, r, z + 9, z + h, G.wall); m.cyl(x, y, r + 4, z + h - 6, z + h, G.wall, { float: true });
  const R = r + 7, ch = r * 2.5; m.field(x - R, y - R, x + R + 1, y + R + 1, (a, b) => { const d = Math.hypot(a - x, b - y) / R; return d > 1 ? null : z + h + ch * (1 - d) ** 1.12; }, G.slate, { float: true, z0: z + h }); m.blob(x, y, z + h + ch + 3, 3, G.gold);
  for (let i = 0; i < (o.win ?? 2); i++) { const q = z + h * (0.32 + i * 0.3); m.box(x - 3, y + r, 6, 1, q, q + 13, G.glass, G.glass, { float: true }); m.light(x, y + r + 8, q, 38, "e8b060", 0.5, 0); }
  if (o.flag) m.box(x - 5, y + r, 10, 2, z + h * 0.3, z + h * 0.72, G.banner, G.banner, { float: true }); }
function hall(x, y, w, d, h) { m.box(x - w / 2, y - d / 2, w, d, 0, h, G.wall); m.roof(x, y, w / 2 + 6, d / 2 + 8, h, d * 0.62, G.slate, { ridge: G.gold, up: 0, pow: 1 }); for (let i = 0; i < Math.floor(w / 24); i++) { const a = x - w / 2 + 12 + i * 24; m.box(a - 4, y + d / 2, 8, 1, h * 0.25, h * 0.72, G.glass, G.glass, { float: true }); m.light(a, y + d / 2 + 10, 12, 34, "e8b060", 0.45, 0); } }
function mirror(x, y, r) { m.box(x - 5, y - 4, 10, 8, 0, 12, G.wall); for (let a = -r - 5; a <= r + 5; a++) for (let b = -r - 5; b <= r + 5; b++) { const d = Math.hypot(a, b), z = 16 + r + b; if (d < r) m.plot(x + a, y + 1, z, G.mirror, 0, 0.6, 0.3, a, b); else if (d < r + 5) { m.plot(x + a, y + 2, z, G.gold, 0, 0.7, 0.4, a, b, d > r + 3 ? 0.12 : 0); } if (d < r + 5) m.solid(x + a, y, 12, 16 + r + b, true); } m.light(x, y + 16, 20, 64, "88a8e0", 0.5, 22); }
function bridge(x, y0, y1, z = 0, w = 27) { for (let y = y0; y < y1; y++) { const t = (y - y0) / (y1 - y0), k = z + Math.round(9 * Math.sin(t * Math.PI)); m.box(x - w, y, w * 2, 1, k - 12, k, G.pave, G.wall, { float: true }); for (const s of [-1, 1]) m.box(x + s * w - 2, y, 4, 1, k - 10, k + (y % 26 < 6 ? 15 : 8), G.wall, G.wall, { float: true, add: 0.05 }); } for (let y = y0 + 20; y < y1 - 10; y += 60) for (const s of [-1, 1]) m.cyl(x + s * w, y, 5, -70, -6, G.wall, { float: true }); }
function tree(x, y, s) { m.cyl(x, y, 3.4 * s, 0, 24 * s, G.bark); for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, r = (11 + 4 * rand(x, i)) * s; m.blob(x + Math.cos(a) * 11 * s, y + Math.sin(a) * 8 * s, (31 + 8 * rand(i, y)) * s, r, G.leaf, { sz: 0.85 }); } m.blob(x, y, 42 * s, 13 * s, G.leaf); }
function crystal(x, y, s) { for (let i = 0; i < 5; i++) { const a = i * 1.3, r = (3 + 2 * rand(i, x)) * s, px = x + Math.cos(a) * 7 * s * (i ? 1 : 0), py = y + Math.sin(a) * 5 * s * (i ? 1 : 0), h = (i ? 14 + 8 * rand(i, y) : 30) * s; m.field(px - r, py - r, px + r + 1, py + r + 1, (c, d) => { const q = Math.max(Math.abs(c - px), Math.abs(d - py)) / r; return q > 1 ? null : h * (1 - q * q * 0.35); }, G.crystal); } m.light(x, y + 8, 10, 52, "7c80e0", 0.55, 14); }
const road = (cx, cy, r) => (x, y) => Math.abs(x - 270) < 27 || (r && Math.hypot(x - cx, (y - cy) * 1.15) < r);
const over = (p) => { for (let i = 0; i < 120; i++) { const x = rand(i, 1) * W, y = rand(i, 2) * H; p.px(x, y, hex(i % 3 ? "#5c78b0" : "#8a80b0")); } };
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
bridge(270, 345, 600); bridge(270, 955, 1175); bridge(270, 1515, 1730); bridge(270, 1912, 1990);
island(270, 210, 216, 158, 0, road(270, 230, 74)); island(270, 780, 226, 200, 0, road(270, 800, 88)); island(270, 1345, 210, 190, 0, road(270, 1330, 70)); island(270, 1822, 200, 112, 0, road());
island(60, 520, 70, 48, -34); island(488, 510, 58, 44, -20); island(44, 1090, 66, 50, -26); island(500, 1580, 70, 56, -30); island(50, 1620, 62, 46, -12); island(498, 1080, 60, 40, -44);
m.cyl(270, 230, 30, 0, 8, G.wall, { top: G.pave }); mirror(270, 226, 27);
hall(118, 180, 118, 60, 52); tower(66, 226, 15, 112, 0, { flag: 1 }); tower(420, 200, 20, 140, 0, { win: 3, flag: 1 }); tower(462, 262, 12, 74, 0, { win: 1 });
hall(116, 720, 130, 70, 62); tower(178, 776, 13, 96, 0, {}); tower(54, 800, 18, 150, 0, { win: 3, flag: 1 }); hall(432, 830, 110, 62, 50); tower(384, 706, 22, 164, 0, { win: 3, flag: 1 }); tower(476, 730, 14, 92, 0, { win: 1 });
m.cyl(270, 800, 38, 0, 5, G.wall, { top: G.pave }); m.cyl(270, 800, 26, 5, 12, G.wall, { top: G.mirror }); m.cyl(270, 800, 6, 12, 34, G.gold); m.blob(270, 800, 42, 9, G.crystal); m.light(270, 812, 30, 90, "88a0f0", 0.6, 30);
mirror(130, 1310, 34); mirror(414, 1390, 30); tower(420, 1260, 17, 118, 0, { flag: 1 }); hall(120, 1440, 104, 54, 46); crystal(200, 1240, 1.1); crystal(352, 1470, 1.2); tower(150, 1830, 16, 110, 0, { flag: 1 }); tower(396, 1850, 13, 84, 0, {}); crystal(206, 1888, 0.9);
crystal(60, 512, 1); tower(488, 500, 11, 70, -20, { win: 1 }); crystal(46, 1085, 1.1); crystal(500, 1570, 1.4); mirror(50, 1612, 18);
let k = 0; for (const [cx, cy, rx, ry] of [[270, 210, 190, 150], [270, 780, 210, 200], [270, 1345, 190, 190], [270, 1830, 170, 110]]) for (let i = 0; i < 26; i++) { k++; const a = rand(k, 1) * TAU, q = 0.55 + 0.42 * rand(k, 2), x = cx + Math.cos(a) * rx * q, y = cy + Math.sin(a) * ry * q; if (Math.abs(x - 270) < 46 || Math.hypot(x - cx, y - cy) < 100 || m.top[(((y | 0) % H + H) % H) * W + clamp(x | 0, 0, W - 1)] > 10) continue; tree(x, y, 0.7 + 0.4 * rand(k, 3)); }
}
export const kit = { G, SEA, island, tower, hall, mirror, bridge, tree, crystal, road };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.48, lamp: 0.8, post: fog(H, "#33497c", 0.5, 160, { z0: SEA }), over, grade: (c) => gray(c, 0.78, [1, 0.98, 1]) },
  b: { amb: 0.32, sun: 0.34, lamp: 1.2, post: fog(H, "#33306c", 0.7, 180, { z0: SEA }), over, grade: (c) => gray(c, 0.72, [0.98, 0.84, 1.18]) },
};
