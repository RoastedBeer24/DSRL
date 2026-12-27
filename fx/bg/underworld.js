// 저승 등불 거리: 검은 물길을 따라 늘어선 기와집과 붉은 등. 다리, 비석, 피안화, 물에 띄운 등
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const cx = (y) => 270 + 26 * Math.sin(y / H * TAU * 2);
const G = {
  river: m.material({ ramp: ramp(["080a1c", "0c1028", "121736", "1a2146", "26305a"]), dither: 0.04, tex: (u, v, x, y) => { const w = Math.sin(y / 4 + tileNoise(x / 20, y / 20, 0, 96, 3) * 7); return (tileFbm(x / 40, y / 40, 0, 48, 5) - 0.5) * 0.3 - 0.1 + (w > 0.94 ? 0.24 : 0); } }),
  pave: m.material({ ramp: ramp(["10101f", "1a192e", "26243e", "343150", "444064", "585278"]), dither: 0.04, tex: (u, v, x, y) => { const b = Math.floor(y / 18), o = (b % 2) * 14, a = Math.floor((x + o) / 28); return (rand(a, b, 3) - 0.5) * 0.2 - 0.1 - (y % 18 < 1.2 || (x + o) % 28 < 1.2 ? 0.16 : 0); } }),
  soil: m.material({ ramp: ramp(["0c0c1a", "141426", "1d1d34", "292944", "383858"]), dither: 0.1, soft: 1, tex: (u, v, x, y) => tuft(x, y, 7, 4, H) * 0.12 }),
  wall: m.material({ ramp: ramp(["16142a", "24203a", "36304e", "4a4262", "605676"]), tex: (u, v) => (u % 22 < 2 ? -0.18 : 0) + (v % 30 < 2 ? -0.12 : 0) }),
  tile: m.material({ ramp: ramp(["0e1024", "171a34", "222648", "30365c", "424872", "5a608c"]), tex: (u, v, x, y, z) => (x % 7 < 2 ? -0.13 : x % 7 < 4 ? 0.08 : 0) + (z % 8 < 1.3 ? -0.08 : 0) }),
  ridge: m.material({ ramp: ramp(["12122a", "20203e", "323256", "484870"]) }),
  stone: m.material({ ramp: ramp(["14142a", "222240", "343454", "4a4a6c", "646486", "8080a0"]), tex: (u, v, x, y, z) => (tileNoise(x / 6, (y + z) / 6, 0, 320, 8) - 0.5) * 0.2 }),
  red: m.material({ ramp: ramp(["260c1e", "42142a", "621f34", "82303e", "a04a4c"]) }),
  lamp: m.material({ ramp: ramp(["5a1a28", "98303a", "cc5844", "eca060", "f6d490"]), emit: (u, v) => clamp(0.85 - Math.abs(u) * 0.05) - ((v | 0) % 4 < 1 ? 0.14 : 0) }),
  soul: m.material({ ramp: ramp(["2a4a8a", "4a78b4", "86b0d4", "c0dcec"]), emit: () => 0.6 }),
  paper: m.material({ ramp: ramp(["3a2430", "a8643c", "d49850", "ecc07c"]), emit: (u, v) => (u % 7 < 1 || v % 9 < 1 ? 0.05 : 0.5) }),
  lily: m.material({ ramp: ramp(["340e24", "5a1630", "84243c", "a83c48"]), soft: 1, tex: (u, v, x, y, z) => tuft(x, y - z, 4, 6, H) * 0.3 }),
  willow: m.material({ ramp: ramp(["0e1a2a", "152638", "1e3446", "2a4454", "3a5664"]), soft: 1, tex: (u, v, x, y, z) => (x % 5 < 2 ? -0.13 : 0.03) }),
  bark: m.material({ ramp: ramp(["100e1e", "1c182c", "2a2440", "3a3254"]) }),
};
m.ground((x, y) => { const d = Math.abs(x - cx(y)); return d < 50 ? [G.river, -22] : d < 98 ? [G.pave, 0, d < 54 ? 0.12 : 0] : [G.soil, 0]; });
for (let y = 0; y < H; y++) for (const s of [-1, 1]) m.box(cx(y) + s * 52 - 3, y, 6, 1, -22, 4, G.stone, G.stone);
function lantern(x, y, z, r = 7, k = 0.75) { m.blob(x, y, z, r, G.lamp, { sz: 1.15 }); m.box(x - 3, y - 2, 6, 5, z + r, z + r + 3, G.bark, G.bark, { float: true }); m.box(x - 3, y - 2, 6, 5, z - r - 4, z - r - 1, G.bark, G.bark, { float: true }); m.light(x, y + 8, z - 4, 56, "e06048", k, 18); }
function house(x, y, w, d, h, s) { m.box(x, y, w, d, 0, h, G.wall); m.roof(x + w / 2, y + d / 2 + 2, w / 2 + 12, d / 2 + 14, h, d * 0.6, G.tile, { ridge: G.ridge, up: 7 }); const lit = rand(s, 2) < 0.75; for (let i = 0; i < Math.floor(w / 30); i++) { const a = x + 9 + i * 30; m.box(a, y + d, 19, 1, 10, 36, lit && i !== s % 3 ? G.paper : G.bark, lit && i !== s % 3 ? G.paper : G.bark, { float: true }); if (lit && i !== s % 3) m.light(a + 9, y + d + 12, 14, 42, "d08850", 0.5, 0); }
  if (rand(s, 3) < 0.6) { m.box(x, y - 2, w, d * 0.8, h + d * 0.3, h + 38, G.wall, G.wall); m.roof(x + w / 2, y + d * 0.4, w / 2 + 6, d * 0.44 + 8, h + 38, d * 0.5, G.tile, { ridge: G.ridge, up: 6 }); m.box(x + w / 2 - 14, y + d * 0.8 - 2, 28, 1, h + d * 0.3 + 6, h + 34, G.paper, G.paper, { float: true }); }
  for (const a of [6, w - 6]) lantern(x + a, y + d + 15, 32, 6, 0.55); }
// 다리
function bridge(y) { const c = cx(y); for (let x = -76; x <= 76; x++) { const k = Math.round(22 * Math.sqrt(Math.max(0, 1 - (x / 80) ** 2))); m.box(c + x, y - 24, 1, 48, k - 6, k, G.red, G.red, { float: true, add: Math.abs(x) % 9 < 1.5 ? -0.14 : -0.04 }); for (const q of [-24, 21]) { m.box(c + x, y + q, 1, 3, k + 13, k + 16, G.red, G.red, { float: true, add: 0.08 }); if (((x + 80) % 19) < 3) m.box(c + x, y + q, 1, 3, k, k + 18, G.red, G.red, { float: true }); } } }
function grave(x, y, k) { m.box(x - 9, y - 7, 18, 14, 0, 6, G.stone); m.box(x - 6, y - 4, 12, 8, 6, 26 + 8 * rand(k), G.stone); if (rand(k, 2) < 0.4) { m.blob(x + 12, y + 6, 10, 3.6, G.soul, { sz: 1.3 }); m.light(x + 12, y + 8, 10, 40, "5888d8", 0.6, 12); } }
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
let s = 0; for (const [x, y, w, d, h] of [[-26, 40, 116, 60, 50], [104, 200, 52, 50, 42], [-20, 270, 104, 62, 54], [0, 620, 120, 58, 48], [-30, 780, 100, 60, 56], [40, 1080, 104, 56, 46], [-26, 1250, 120, 62, 52], [8, 1690, 104, 58, 50], [388, 90, 130, 60, 52], [400, 420, 116, 60, 50], [470, 560, 100, 58, 48], [392, 720, 110, 62, 54], [420, 1130, 130, 60, 50], [396, 1290, 100, 58, 46], [404, 1560, 130, 62, 54], [460, 1730, 100, 56, 48]]) { const c = cx(y + d), w2 = x < 200 ? Math.min(w, c - 106 - x) : w, x2 = x < 200 ? x : Math.max(x, c + 106); house(x2, y, w2, d, h, ++s); }
// 등 줄
for (let i = 0; i < 9; i++) { const y = 60 + i * 212, c = cx(y); if (i === 4) continue; for (const q of [-1, 1]) m.cyl(c + q * 88, y, 3, 0, 84, G.red); m.rope(c - 88, y, 80, c + 88, y, 80, 7, G.bark, 35, (a, b, z) => lantern(a, b + 1, z - 11, 6.5, 0.6)); }
bridge(530); bridge(1470);
// 저승문
{ const y = 968, c = cx(y); for (const q of [-1, 1]) { m.box(c + q * 84 - 15, y - 15, 30, 30, 0, 118, G.stone); m.box(c + q * 84 - 19, y - 19, 38, 38, 0, 14, G.stone); lantern(c + q * 84, y + 21, 64, 9, 0.8); } m.box(c - 100, y - 10, 200, 20, 96, 114, G.red, G.red, { float: true }); m.roof(c, y, 132, 34, 120, 32, G.tile, { ridge: G.ridge, up: 12 }); m.box(c - 24, y + 11, 48, 3, 92, 118, G.ridge, G.ridge, { float: true, add: 0.1 }); }
let k = 0; for (let i = 0; i < 240; i++) { k++; const x = rand(k, 1) * W, y = rand(k, 2) * H, d = Math.abs(x - cx(y)), near = (a, b) => { const X = clamp((x + a) | 0, 0, W - 1), Y = (((y + b) | 0) % H + H) % H; return m.top[Y * W + X] > 8; }; if (d < 108 || near(0, 0) || near(18, 0) || near(-18, 0) || near(0, 22) || near(0, -16)) continue; const q = rand(k, 3);
  if (q < 0.3) grave(x, y, k); else if (q < 0.42) { m.cyl(x, y, 4, 0, 48, G.bark); for (let j = 0; j < 9; j++) { const a = j / 9 * TAU, r = 18; for (let g = 0; g < 38 + 10 * rand(k, j); g += 3) m.blob(x + Math.cos(a) * (r + g * 0.12), y + Math.sin(a) * r * 0.7, 62 - g, 5.6 - g * 0.07, G.willow, { sz: 1 }); } m.blob(x, y, 60, 19, G.willow, { sz: 0.6 }); } else for (let j = 0; j < 6; j++) { const a = x + (rand(k, j, 1) - 0.5) * 34, b = y + (rand(k, j, 2) - 0.5) * 22; m.blob(a, b, 7, 4.6, G.lily, { sz: 0.6 }); } }
for (let i = 0; i < 34; i++) { const y = rand(i, 5) * H, x = cx(y) + (rand(i, 6) - 0.5) * 72; m.box(x - 5, y - 4, 10, 8, -22, -19, G.bark); m.box(x - 3, y - 3, 6, 6, -19, -11, G.lamp, G.lamp); m.light(x, y + 5, -18, 34, "e08050", 0.6, 10); }
}
export const kit = { G, cx, lantern, house, bridge, grave };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.42, lamp: 0.85, post: fog(H, "#33386a", 0.55, 80, { z0: -22 }), grade: (c) => gray(c, 0.84, [1, 0.97, 1]) },
  b: { amb: 0.32, sun: 0.3, lamp: 1.2, post: fog(H, "#2c4c6e", 0.8, 100, { z0: -22 }), grade: (c) => gray(c, 0.78, [0.9, 1, 1.12]) },
};
