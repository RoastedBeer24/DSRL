import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray } from "./lib.js";
const H = 1920, TAU = Math.PI * 2, m = new Map3(H);
const cxAt = (y) => 270 + 62 * Math.sin(y / H * TAU) + 22 * Math.sin(y / H * TAU * 2 + 1);
const G = {
  moss: m.material({ ramp: ramp(["120c20", "19122c", "1f1a36", "272440", "30304a", "3b3d54"]), dither: 0.1, soft: 1, tex: (u, v, x, y) => tuft(x, y, 7, 3, H) * 0.1 + (tileFbm(x / 60, y / 60, 9, 32, 5) - 0.5) * 0.35 - 0.1 }),
  stone: m.material({ ramp: ramp(["1c1630", "28203f", "352c4e", "443a5e", "554a6e", "685c80"]), dither: 0.05, tex: (u, v, x, y) => {
    const s = Math.floor(y / 15), q = y - s * 15, w = 26 + 10 * rand(s, 7), j = (x + rand(s, 3) * 40) % w; let L = (rand(Math.floor((x + rand(s, 3) * 40) / w), s, 9) - 0.5) * 0.13;
    if (q < 2) L += 0.13; else if (q > 11.5) L -= 0.2; if (j < 1.2) L -= 0.14; if (tileFbm(x / 22, y / 22, 24, Math.round(H / 22), 4) > 0.62) L -= 0.13; return L; } }),
  rock: m.material({ ramp: ramp(["1c1630", "2a2242", "393052", "4a4164", "5e5478", "76698e"]), dither: 0.06, tex: (u, v, x, y, z) => (tileNoise(x / 6, (y + z) / 6, 90, 320, 8) - 0.5) * 0.18 }),
  bark: m.material({ ramp: ramp(["150f1e", "20172a", "2d2136", "3c2d42", "4d3b4e"]), tex: (u, v) => (((u * 3) | 0) % 3 === 0 ? -0.1 : 0) }),
  cedar: m.material({ ramp: ramp(["0d0e20", "13172b", "1a2336", "223141", "2c404c", "3a5258", "4b6664"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 6, 11, H) * 0.14 }),
  leaf: m.material({ ramp: ramp(["12101f", "1a192e", "24253d", "30344b", "3f4558", "525a66"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 8, 21, H) * 0.15 }),
  sakura: m.material({ ramp: ramp(["2c1530", "47213f", "673052", "7c4060", "935571", "a96c84", "bf8a9b"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 7, 31, H) * 0.15 }),
  red: m.material({ ramp: ramp(["2c0f20", "481728", "6a2230", "8c3238", "a84842", "c06650"]), tex: (u, v, x) => (rand(x, Math.floor(v / 9), 5) > 0.93 ? -0.1 : 0) }),
  black: m.material({ ramp: ramp(["120c1c", "1a1326", "251b32", "332642", "443554"]) }),
  roof: m.material({ ramp: ramp(["171226", "211a34", "2d2444", "3a3056", "4a3f69", "5d517f"]), tex: (u, v, x, y, z) => (u % 8 < 2 ? -0.1 : u % 8 < 4 ? 0.09 : 0) + (z % 9 < 1.5 ? -0.09 : 0) + 0.06 }),
  wood: m.material({ ramp: ramp(["1b1222", "281a2c", "382538", "4a3242", "5e424c"]), tex: (u, v) => (u % 12 < 1 ? -0.12 : 0) }),
  lampS: m.material({ ramp: ramp(["8a4a30", "d08a48", "ffc873", "fff0b8"]), emit: (u, v) => 0.55 + 0.4 * (1 - Math.abs(v - 5) / 6) }),
  paper: m.material({ ramp: ramp(["6b2430", "a83c38", "e06c48", "ffb468", "ffe6a0"]), emit: (u, v) => clamp(0.95 - Math.abs(u) * 0.05 - Math.abs(v - 8) * 0.045) - (v % 4 < 1 ? 0.12 : 0) }),
  white: m.material({ ramp: ramp(["3a3454", "5a5476", "8a86a4", "bcb8cc"]) }),
};
// 바닥
for (let y = 0; y < H; y++) { const c = cxAt(y); for (let x = 0; x < W; x++) { const e = 44 + 5 * (tileNoise(x / 9, y / 9, 60, 213, 2) - 0.5) * 2, on = Math.abs(x - c) < e; const i = y * W + x; m.z[i] = 0; m.nz[i] = 1; m.mat[i] = on ? G.stone : G.moss; m.u[i] = x; m.v[i] = y; m.add[i] = on ? -0.03 : 0; } }
// 도리이
function torii(y, s = 1, full = true) {
  const c = cxAt(y), hw = 62 * s, h = 128 * s, r = 6.5 * s;
  for (const d of [-1, 1]) { m.cyl(c + d * hw, y, r, 0, h - 10, G.red); m.cyl(c + d * hw, y, r + 2, 0, 15 * s, G.black); }
  m.box(c - hw - 12 * s, y - 3, hw * 2 + 24 * s, 7, h - 42 * s, h - 32 * s, G.red, G.red, { float: true });
  const T = 88 * s;
  for (let a = -T; a <= T; a++) { const k = (a / T) ** 2 * 9 * s; m.box(c + a, y - 6 * s, 1, 13 * s, h - 12 * s + k, h - 2 * s + k, G.red, G.red, { float: true }); m.box(c + a, y - 8 * s, 1, 17 * s, h - 2 * s + k, h + 5 * s + k, G.black, G.black, { float: true, add: 0.06 }); }
  if (full) { m.box(c - 7, y + 1, 14, 4, h - 34, h - 10, G.black, G.black, { float: true }); m.box(c - 4, y + 4, 8, 2, h - 30, h - 13, G.lampS, G.white, { float: true, add: -0.1 });
    for (let a = -hw; a <= hw; a++) { const k = 10 * (1 - (a / hw) ** 2); m.box(c + a, y + 5, 1, 3, h - 50 - k, h - 45 - k + (Math.abs((a + 90) % 5) < 2 ? 1 : 0), G.white, G.white, { float: true, add: -0.12 }); }
    for (const a of [-36, -12, 12, 36]) { const k = 10 * (1 - (a / hw) ** 2); for (let q = 0; q < 13; q++) m.box(c + a + ((q / 4) | 0) % 2 * 3, y + 7, 5, 1, h - 63 - k + 12 - q, h - 62 - k + 12 - q, G.white, G.white, { float: true }); } }
}
function lantern(x, y, on = true) {
  m.box(x - 8, y - 6, 16, 12, 0, 5, G.rock); m.cyl(x, y, 3.5, 5, 24, G.rock); m.box(x - 7, y - 5, 14, 10, 24, 28, G.rock); m.box(x - 5, y - 4, 10, 8, 28, 38, G.rock, on ? G.lampS : G.black);
  m.field(x - 11, y - 8, x + 12, y + 9, (a, b) => { const q = Math.max(Math.abs(a - x) / 11, Math.abs(b - y) / 8.5); return q > 1 ? null : 38 + (1 - q) * 9; }, G.rock); m.blob(x, y, 48, 2.5, G.rock);
  if (on) m.light(x, y + 7, 32, 66, "ff8f58", 0.8, 24);
}
function cedar(x, y, s) { // 층층이 처진 가지: 층마다 원뿔 하나, 가장자리는 들쭉날쭉
  m.cyl(x, y, 4 * s, 0, 30 * s, G.bark); const n = 5;
  for (let i = 0; i < n; i++) { const R = (27 - i * 4.6) * s, z0 = (22 + i * 19) * s, hh = (34 - i * 1.5) * s, ph = rand(x, y, i) * 6;
    m.field(x - R - 2, y - R - 2, x + R + 3, y + R + 3, (a, b) => { const dx = a - x, dy = b - y, an = Math.atan2(dy, dx), d = Math.hypot(dx, dy) / (R * (0.86 + 0.14 * Math.sin(an * 9 + ph))); return d > 1 ? null : z0 + hh * (1 - d) ** 0.9 - 3 * d * d; }, G.cedar, { z0 }); } }
function tree(x, y, s, mat) { m.cyl(x, y, 4 * s, 0, 36 * s, G.bark); m.blob(x, y, 48 * s, 21 * s, mat, { sz: 0.8 }); const n = 6; for (let i = 0; i < n; i++) { const a = i / n * TAU + rand(x, y) * 6, r = (12 + 5 * rand(x, y, i)) * s; m.blob(x + Math.cos(a) * 19 * s, y + Math.sin(a) * 13 * s, (43 + 12 * rand(i, x)) * s, r, mat, { sz: 0.8 }); } }
function rock(x, y, r) { m.blob(x, y, 0, r, G.rock, { sz: 0.8 }); m.blob(x + r * 0.7, y + 3, 0, r * 0.55, G.rock, { sz: 0.8 }); }
function shrine(x, y) {
  m.box(x - 66, y - 34, 132, 76, 0, 12, G.rock); for (let i = 0; i < 3; i++) m.box(x - 16, y + 42 + i * 5, 32, 5, 0, 9 - i * 3, G.stone);
  m.box(x - 46, y - 24, 92, 48, 12, 58, G.wood); m.box(x - 14, y + 20, 28, 5, 12, 50, G.wood, G.lampS); m.light(x, y + 32, 28, 90, "ff9a4a", 0.9, 34);
  for (const a of [-54, -20, 20, 54]) m.cyl(x + a, y + 36, 3, 12, 58, G.red);
  const rf = (a, b) => { const dx = Math.abs(a - x), dy = b - y; if (dx > 76 || dy < -46 || dy > 50) return null; const t = 1 - Math.abs(dy - 2) / 48; return 54 + 46 * t ** 1.35 + (dx / 76) ** 3 * 7; };
  m.field(x - 76, y - 46, x + 77, y + 51, rf, G.roof, { float: true, z0: 52 }); m.box(x - 78, y - 1, 156, 6, 98, 106, G.black, G.black, { float: true });
  for (const d of [-1, 1]) for (let q = 0; q < 14; q++) { m.box(x + d * 70 + q * 0.6 * d, y + 2, 3, 3, 106 + q, 107 + q, G.black); m.box(x + d * 70 - q * 0.6 * d, y + 2, 3, 3, 106 + q, 107 + q, G.black); }
  for (const a of [-34, 34]) { m.cyl(x + a, y + 45, 5, 34, 50, G.paper, { float: true }); m.light(x + a, y + 52, 42, 46, "ff6a40", 0.8, 18); }
}
const fog = (col, amt, z1) => (c, x, sy, gy, z) => { const n = tileFbm(x / 90, sy / 60, 6, 32, 77), t = clamp((n - 0.34) * 2) * clamp(1 - z / z1) * amt; return t > 0.03 ? mix(c, col, Math.floor(t * 8 + 0.5) / 8) : c; };
const petals = (p, m, out) => { for (let i = 0; i < 260; i++) { const x = rand(i, 1) * W, y = rand(i, 2) * H, c = cxAt(y); if (Math.abs(x - c) < 110) { const col = ["8b4566", "ad5f7c", "673052"][i % 3]; p.px(x, y, hex("#" + col)); p.px(x + 1, y, hex("#" + col)); } } };
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
const sh = [[438, 640], [96, 1530]]; for (const [x, y] of sh) shrine(x, y);
for (const y of [230, 1330]) torii(y); for (let i = 0; i < 7; i++) torii(690 + i * 34, 0.74, false);
for (let i = 0; i < 9; i++) { const y = 70 + i * 212; if (y > 660 && y < 930) continue; for (const d of [-1, 1]) { const x = cxAt(y + d * 14) + d * 60; if (sh.some(([a, b]) => Math.abs(a - x) < 80 && Math.abs(b - y) < 70)) continue; lantern(x, y + d * 14); } }
// 숲
let k = 0; for (let gy = 0; gy < H; gy += 40) for (let gx = -10; gx < W + 20; gx += 46) {
  k++; const x = gx + (rand(k, 1) - 0.5) * 30 + ((gy / 40) % 2) * 22, y = gy + (rand(k, 2) - 0.5) * 24, d = Math.abs(x - cxAt(y)), q = rand(k, 3);
  if (d < 84 || sh.some(([a, b]) => Math.abs(a - x) < 96 && y - b > -58 && y - b < 104)) { if (d > 56 && d < 84 && q < 0.35) rock(x, y, 5 + 6 * rand(k, 4)); continue; }
  const near = d < 128; if (near && q < 0.42) tree(x, y, 0.85 + 0.35 * rand(k, 5), G.sakura); else if (q < 0.62) cedar(x, y, 0.85 + 0.4 * rand(k, 5)); else tree(x, y, 0.8 + 0.4 * rand(k, 5), G.leaf);
}
}
export const kit = { G, cx: cxAt, torii, lantern, cedar, tree, rock, shrine };
export { m, H };
export const stages = {
  a: { amb: 0.36, sun: 0.5, lamp: 0.75, post: fog(hex("#4a3560"), 0.62, 70), over: petals, grade: (c) => gray(c, 0.76, [1.06, 0.95, 1]) },
  b: { amb: 0.3, sun: 0.36, lamp: 1.25, post: fog(hex("#2b3566"), 0.85, 95), over: petals, grade: (c) => gray(c, 0.7, [0.82, 0.92, 1.22]) },
};
