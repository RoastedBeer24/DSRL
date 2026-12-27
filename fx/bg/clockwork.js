// 태엽 공중 도시: 놋쇠 바닥 아래로 큰 톱니가 맞물린 거리. 벽돌집, 굴뚝, 증기관, 시계탑
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, gray, fog, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const BR = ["1c120e", "2e1e14", "46301c", "624628", "806038", "a07e4c"];
const G = {
  pit: m.material({ ramp: ramp(["0e0a0a", "15100e", "1e1712", "281f18"]), dither: 0.06, tex: (u, v, x, y) => (tileFbm(x / 50, y / 50, 0, Math.round(H / 50), 3) - 0.5) * 0.5 }),
  plate: m.material({ ramp: ramp(["17110f", "231a16", "32261e", "443428", "584536", "6e5846"]), dither: 0.04, tex: (u, v, x, y) => { const a = x % 36, b = y % 40; let L = (rand(Math.floor(x / 36), Math.floor(y / 40), 3) - 0.5) * 0.14 - 0.12; if (a < 1.4 || b < 1.4) L -= 0.16; if ((a > 3 && a < 6 || a > 32 && a < 35) && (b > 3 && b < 6 || b > 36 && b < 39)) L += 0.2; if (tileFbm(x / 24, y / 24, 0, 80, 6) > 0.62) L -= 0.1; return L; } }),
  rail: m.material({ ramp: ramp(["1a1412", "2c221c", "4a3a2c", "6c563e"]) }),
  grate: m.material({ ramp: ramp(["120d0c", "1e1713", "33271d", "4a392a"]), tex: (u, v, x, y) => (x % 7 < 2 || y % 7 < 2 ? 0.14 : -0.3) }),
  brass: m.material({ ramp: ramp(BR), dither: 0.04, tex: (u, v) => (rand(u >> 2, v >> 2, 3) > 0.9 ? -0.1 : 0) - 0.05 }),
  copper: m.material({ ramp: ramp(["1e1210", "341c16", "50301f", "70452c", "8e6040"]) }),
  brick: m.material({ ramp: ramp(["1a100f", "2a1a17", "3c2620", "50342a", "664636", "7c5a46"]), tex: (u, v, x, y, z) => { const b = Math.floor(z / 6); return (z % 6 < 1 || (u + (b % 2) * 6) % 12 < 1 ? -0.12 : 0) + (rand(Math.floor((u + (b % 2) * 6) / 12), b, 7) - 0.5) * 0.14 - 0.05; } }),
  roofA: m.material({ ramp: ramp(["161418", "221f24", "322e34", "443f46", "585260"]), tex: (u, v, x, y, z) => (z % 8 < 1.4 ? -0.13 : 0) + (x % 9 < 1 ? -0.07 : 0) }),
  roofB: m.material({ ramp: ramp(["12201e", "1b302c", "28443c", "385a4e", "4c7062"]), tex: (u, v, x, y, z) => (x % 12 < 1.4 ? 0.12 : 0) }),
  win: m.material({ ramp: ramp(["2a1e18", "8c5e2c", "c08c40", "e0b868"]), emit: (u, v) => (u % 5 < 1 || v % 7 < 1 ? 0.05 : 0.6) }),
  face: m.material({ ramp: ramp(["3a2c20", "a88a58", "cdb27c", "e6d2a0"]), emit: (u, v) => { const r = Math.hypot(u, v), a = (Math.atan2(v, u) / TAU * 12 + 12.5) % 1; if (r > 24 && Math.abs(a - 0.5) < 0.12) return 0.1; if (Math.abs(v + u * 0.4) < 1.6 && u > -3 && r < 20) return 0.05; if (Math.abs(u) < 1.6 && v < 3 && r < 15) return 0.05; return r > 28 ? 0.1 : 0.55; } }),
  dark: m.material({ ramp: ramp(["0e0a0a", "181210", "241b17"]) }),
  canvas: m.material({ ramp: ramp(["2c1e18", "443024", "604634", "7c5e48", "96785e"]), soft: 1, tex: (u, v, x, y, z) => ((x + 400) % 20 < 1.3 ? -0.14 : 0) }),
};
const X0 = 176, X1 = 364;
const pit = (x, y) => (x > 200 && x < 340 ? [[250, 430], [900, 1080], [1500, 1650]].some(([a, b]) => y > a && y < b) : (x < 150 || x > 390) && [[560, 760], [1180, 1330]].some(([a, b]) => y > a && y < b));
m.ground((x, y) => { const q = pit(x, y); return q ? [G.pit, -90] : (x > X0 && x < X1) ? [G.plate, 0, (x < X0 + 4 || x > X1 - 4) ? 0.1 : 0] : [G.grate, -5]; });
function gear(cx, cy, r, z, th, n, mt, a0 = 0) { const R = (x, y) => { const a = ((Math.atan2(y - cy, x - cx) + a0) / TAU * n + n * 2) % 1; return r + (a > 0.28 && a < 0.72 ? r * 0.12 + 4 : 0); }; const inn = (x, y) => { const d = Math.hypot(x - cx, y - cy); if (d > R(x, y)) return false; const s = ((Math.atan2(y - cy, x - cx) + a0) / TAU * 6 + 12) % 1; return !(d > r * 0.3 && d < r * 0.72 && s > 0.16 && s < 0.84); };
  for (let x = Math.floor(cx - r * 1.2 - 5); x <= cx + r * 1.2 + 5; x++) { let last = null; for (let y = Math.floor(cy - r * 1.2 - 5); y <= cy + r * 1.2 + 6; y++) { if (inn(x, y)) { const d = Math.hypot(x - cx, y - cy); m.plot(x, y, z, mt, 0, 0, 1, x, y, Math.abs(d - r * 0.86) < 1.5 ? -0.16 : d < r * 0.12 ? -0.2 : Math.abs(d - r * 0.22) < 1.5 ? -0.14 : 0); m.solid(x, y, z - th, z, true); last = y; } else if (last !== null) { for (let q = 1; q < th; q++) m.plot(x, last + 0.9, z - q, mt, 0, 1, 0, x, q, -0.05); last = null; } } } }
function chimney(x, y, z, h, r = 6) { m.cyl(x, y, r, z, z + h, G.brick, { top: G.dark }); m.cyl(x, y, r + 2, z + h - 5, z + h, G.copper, { top: G.dark }); }
function house(x, y, w, d, h, s) { m.box(x, y, w, d, 0, h, G.roofA, G.brick); const t = s % 3; m.roof(x + w / 2, y + d / 2, w / 2 + 4, d / 2 + 4, h, d * 0.55, t ? G.roofA : G.roofB, { up: 0, pow: 1, ridge: G.copper }); chimney(x + w * (0.2 + 0.6 * rand(s)), y + d * 0.35, h, d * 0.55 + 20);
  for (let i = 0; i < Math.floor(w / 24); i++) for (let j = 0; j < Math.floor(h / 30); j++) { if (rand(s, i, j) < 0.35) { m.box(x + 8 + i * 24, y + d, 10, 1, 10 + j * 30, 26 + j * 30, G.dark, G.dark, { float: true }); continue; } m.box(x + 8 + i * 24, y + d, 10, 1, 10 + j * 30, 26 + j * 30, G.win, G.win, { float: true }); m.light(x + 13 + i * 24, y + d + 10, 12 + j * 30, 32, "e09a48", 0.45, 0); } }
function pipe(x0, y0, x1, y1, z, r = 5) { const n = Math.hypot(x1 - x0, y1 - y0); for (let i = 0; i <= n; i++) { const t = i / n; m.blob(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z, i % 40 < 4 ? r + 1.6 : r, G.copper, { add: i % 40 < 4 ? 0.06 : 0 }); } }
function clock(x, y) { m.box(x - 40, y - 32, 80, 64, 0, 150, G.brick); for (const [a, b] of [[-42, -34], [36, -34], [-42, 28], [36, 28]]) m.box(x + a, y + b, 7, 7, 0, 164, G.brass); m.box(x - 46, y - 38, 92, 76, 150, 158, G.brass); m.roof(x, y, 44, 36, 158, 66, G.roofB, { hip: 44, up: 0, pow: 1.2 }); m.blob(x, y, 228, 4, G.brass);
  for (let a = -32; a <= 32; a++) for (let b = -32; b <= 32; b++) { const d = Math.hypot(a, b); if (d < 29) m.plot(x + a, y + 33, 108 + b, G.face, 0, 1, 0, a, -b); else if (d < 33) m.plot(x + a, y + 34, 108 + b, G.brass, 0, 0.8, 0.4, a, b, 0.05); } m.light(x, y + 46, 100, 92, "e0a858", 0.6, 30); }
const steam = (p) => { for (let i = 0; i < 26; i++) { const x0 = i % 2 ? 40 + 120 * rand(i, 1) : 380 + 130 * rand(i, 1), y0 = rand(i, 2) * H; for (let q = 0; q < 9; q++) for (const w of [-H, 0, H]) p.disc(x0 + q * 3 + 5 * Math.sin(q + i), y0 - q * 8 + w, 5 + q * 1.9, hex("#5a4c46"), 0.16 * (1 - q / 10)); } };
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
gear(270, 340, 74, -46, 14, 16, G.brass); gear(210, 390, 34, -30, 10, 10, G.copper, 0.2); gear(322, 282, 30, -24, 9, 9, G.copper);
gear(250, 990, 70, -44, 14, 16, G.brass, 0.1); gear(326, 1040, 36, -28, 10, 11, G.copper); gear(304, 934, 26, -20, 8, 9, G.brass);
gear(270, 1574, 62, -40, 13, 14, G.brass); gear(214, 1536, 30, -22, 9, 9, G.copper, 0.3);
gear(66, 660, 78, -40, 14, 18, G.brass); gear(140, 720, 34, -20, 9, 10, G.copper); gear(474, 640, 74, -44, 14, 16, G.brass, 0.2); gear(410, 716, 30, -20, 9, 9, G.copper); gear(70, 1250, 66, -36, 13, 15, G.brass); gear(478, 1262, 62, -36, 13, 14, G.copper);
// 구멍 위 다리 (난간 달린 좁은 길)
for (const [a, b] of [[244, 436], [894, 1086], [1494, 1656]]) { m.box(238, a, 64, b - a, -8, 0, G.plate, G.brass, { float: true }); for (const x of [236, 301]) { m.box(x, a, 3, b - a, 12, 15, G.rail, G.rail, { float: true, add: 0.1 }); for (let y = a; y < b; y += 22) m.box(x, y, 3, 3, 0, 12, G.rail); } }
for (const x of [X0, X1 - 3]) for (let y = 0; y < H; y += 24) { if (pit(x < 270 ? 205 : 335, y) || pit(x < 270 ? 140 : 400, y)) { } m.box(x, y, 3, 3, 0, 12, G.rail); m.box(x, y, 3, 24, 12, 15, G.rail, G.rail, { float: true }); }
let s = 0; for (const [x, y, w, d, h] of [[-20, 60, 90, 56, 74], [84, 40, 78, 60, 52], [-10, 250, 120, 62, 90], [114, 330, 54, 50, 48], [10, 470, 96, 54, 62], [-24, 880, 100, 60, 84], [92, 850, 76, 56, 54], [6, 1070, 130, 58, 66], [-20, 1420, 110, 62, 90], [104, 1450, 62, 54, 56], [20, 1660, 120, 60, 70], [378, 30, 84, 58, 60], [470, 70, 90, 60, 92], [380, 440, 100, 58, 64], [486, 470, 80, 56, 86], [376, 830, 70, 56, 90], [454, 860, 100, 60, 58], [382, 1090, 120, 56, 62], [380, 1400, 90, 60, 84], [478, 1440, 80, 54, 58], [400, 1800, 120, 60, 72]]) house(x, y, w, d, h, ++s);
clock(452, 268); clock(82, 1850);
pipe(X0 - 14, 0, X0 - 14, 240, 6); pipe(X1 + 12, 440, X1 + 12, 880, 6); pipe(X0 - 14, 780, X0 - 14, 1160, 6); pipe(X1 + 12, 1360, X1 + 12, H, 6); pipe(150, 1356, 390, 1356, 74, 6); for (const x of [150, 390]) m.cyl(x, 1356, 6, 0, 74, G.copper);
// 비행선 (지붕 위에 매여 있다)
{ const cx = 446, cy = 1660; for (let q = -84; q <= 84; q++) m.blob(cx + q * 0.94, cy + q * 0.2, 116, 31 * Math.sqrt(1 - (q / 92) ** 2) + 1, G.canvas, { sz: 0.9 }); m.box(cx - 24, cy + 8, 50, 16, 62, 78, G.copper, G.copper, { float: true }); for (const a of [-50, 40]) m.rope(cx + a, cy + 20, 92, cx + a + 20, cy + 70, 0, -4, G.rail); m.box(cx - 100, cy - 26, 28, 3, 100, 140, G.copper, G.copper, { float: true }); }
for (let i = 0; i < 16; i++) { const y = 40 + i * 120, l = i % 2, x = l ? X0 + 12 : X1 - 14; if (pit(270, y) ) continue; m.cyl(x, y, 2, 0, 38, G.rail); m.box(x - 4, y - 4, 9, 9, 38, 48, G.rail, G.win, { float: true }); m.light(x, y + 8, 38, 62, "e8a050", 0.6, 18); }
}
export const kit = { G, X0, X1, gear, chimney, house, pipe, clock };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.48, lamp: 0.75, post: fog(H, "#5a4636", 0.5, 120, { z0: -60 }), over: steam, grade: (c) => gray(c, 0.82, [1, 0.97, 0.98]) },
  b: { amb: 0.3, sun: 0.32, lamp: 1.25, post: fog(H, "#40303c", 0.7, 140, { z0: -60 }), over: steam, grade: (c) => gray(c, 0.78, [0.98, 0.88, 1.12]) },
};
