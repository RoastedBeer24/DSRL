// 오로라 빙하 성채: 얼어붙은 호수와 설원, 성채의 성벽과 문, 아랫마을, 눈 덮인 전나무, 얼음 절벽
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H);
const cx = (y) => 270 + 30 * Math.sin(y / H * TAU * 2 + 1);
const SN = ["1c3450", "284664", "385a78", "4c708c", "64889e", "80a0b0"], ST = ["101c2e", "1a2a40", "283c54", "3a5068", "50687e", "6a8294"];
const G = {
  snow: m.material({ ramp: ramp(SN), soft: 1, dither: 0.06, tex: (u, v, x, y) => (tileFbm(x / 50, y / 50, 0, 38, 4) - 0.5) * 0.22 - 0.12 }),
  path: m.material({ ramp: ramp(["1a2e46", "243c56", "324e68", "44627a", "587688"]), soft: 1, dither: 0.06, tex: (u, v, x, y) => (tileFbm(x / 18, y / 18, 0, 107, 4) - 0.5) * 0.4 - 0.12 }),
  ice: m.material({ ramp: ramp(["12324a", "1a425c", "265670", "366c84", "4e8898", "78acb4"]), dither: 0.04, tex: (u, v, x, y) => { const d = Math.abs(tileNoise(x / 46, y / 46.83, 0, 41, 7) - 0.5), e = Math.abs(tileNoise(x / 19, y / 19.2, 0, 100, 9) - 0.5); return (tileFbm(x / 60, y / 60, 0, 32, 5) - 0.5) * 0.4 + 0.04 + (d < 0.012 ? 0.34 : d < 0.024 ? 0.14 : e < 0.012 ? 0.16 : 0); } }),
  stone: m.material({ ramp: ramp(ST), dither: 0.04, tex: (u, v, x, y, z) => { const b = Math.floor(z / 8), j = (u + 60 + (b % 2) * 8) % 17; return -0.1 - (z % 8 < 1 || j < 1 ? 0.11 : 0) + (rand(Math.floor((u + 60 + (b % 2) * 8) / 17), b, 5) - 0.5) * 0.1; } }),
  top: m.material({ ramp: ramp(SN), soft: 1, tex: () => -0.02 }),
  cliff: m.material({ ramp: ramp(["0c2640", "14385a", "205070", "346c88", "528ca0", "7cb0bc"]), tex: (u, v, x, y, z) => (tileNoise(x / 5, z / 26, 0, 0, 8) - 0.5) * 0.5 }),
  crystal: m.material({ ramp: ramp(["124458", "1e6478", "348a98", "5cb0b8", "98d8d8"]), tex: () => 0.08 }),
  wood: m.material({ ramp: ramp(["161a28", "242836", "363844", "4a4a52", "5e5c60"]), tex: (u, v) => (v % 6 < 1.2 ? -0.13 : 0) }),
  fir: m.material({ ramp: ramp(["0a1c2a", "10283a", "18384a", "264c5c", "42687a", "688c9c"]), soft: 1, tex: (u, v, x, y, z, nx, ny, nz) => tuft(x, y - z, 6, 11, H) * 0.14 + (tileNoise(x / 6, (y - z) / 6, 0, 320, 3) > 0.62 ? 0.24 : 0) }),
  win: m.material({ ramp: ramp(["2c2430", "a86c38", "d8a050", "f0cc80"]), emit: (u, v) => (u % 6 < 1 || v % 7 < 1 ? 0.1 : 0.55) }),
  flag: m.material({ ramp: ramp(["122a50", "1c4070", "2c5c8c", "4c80a8"]), tex: (u, v) => (u < 1 ? 0.2 : 0) }),
  dark: m.material({ ramp: ramp(["060e1a", "0a1624", "122234"]) }),
};
const lake = (x, y) => { const k = Math.hypot((x - 270) / 230, (y - 1290) / 250), q = Math.hypot((x - 60) / 130, (y - 200) / 120); return Math.min(k, q) + (tileNoise(x / 36, y / 36.2, 0, 53, 3) - 0.5) * 0.3; };
const drift = (x, y) => { const d = clamp((Math.abs(x - cx(y)) - 46) / 60) * (globalThis.BOSS ? clamp((Math.min(...[480, 1440].map((q) => Math.hypot(x - cx(q), y - q))) - 140) / 50) : 1); return Math.round(d * 16 * tileFbm(x / 70, y / 71.1, 0, 27, 12) * 2) / 2; };
m.field(0, 0, W, H, (x, y) => { const q = lake(x, y); return q < 1 ? -7 : q < 1.05 ? 1 : drift(x, y); }, (x, y) => (lake(x, y) < 1 ? G.ice : Math.abs(x - cx(y)) < 40 + 8 * tileNoise(x / 9, y / 9.05, 0, 212, 5) ? G.path : G.snow));
function tower(x, y, r, h, o = {}) { m.cyl(x, y, r + 3, 0, 10, G.stone); m.cyl(x, y, r, 10, h, G.stone); for (let a = 0; a < 10; a++) { const t = a / 10 * TAU; m.box(x + Math.cos(t) * r - 3, y + Math.sin(t) * r - 3, 7, 6, h, h + 8, G.top, G.stone); } if (o.roof) m.field(x - r - 4, y - r - 4, x + r + 5, y + r + 5, (a, b) => { const d = Math.hypot(a - x, b - y) / (r + 4); return d > 1 ? null : h + 7 + r * 2.1 * (1 - d); }, (a, b, z) => (((a * 0.7 + z) | 0) % 17 < 12 ? G.top : G.flag), { float: true, z0: h }); m.box(x - 3, y + r, 6, 1, h * 0.55, h * 0.55 + 15, G.win, G.win, { float: true }); m.light(x, y + r + 8, h * 0.5, 44, "e8a860", 0.5, 0); if (o.flag) m.box(x - 5, y + r, 10, 2, h * 0.14, h * 0.46, G.flag, G.flag, { float: true }); }
function wall(x0, x1, y, h) { m.box(x0, y - 11, x1 - x0, 22, 0, h, G.top, G.stone); for (let x = x0; x < x1 - 6; x += 14) for (const b of [-11, 5]) m.box(x, y + b, 8, 6, h, h + 9, G.top, G.stone); }
function gate(y) { const c = Math.round(cx(y)); wall(0, c - 58, y, 58); wall(c + 58, W, y, 58); tower(c - 58, y, 21, 104, { roof: 1, flag: 1 }); tower(c + 58, y, 21, 104, { roof: 1, flag: 1 }); m.box(c - 40, y - 12, 80, 24, 60, 82, G.top, G.stone, { float: true }); for (let x = c - 38; x < c + 34; x += 14) m.box(x, y + 6, 8, 6, 82, 91, G.top, G.stone, { float: true }); for (let x = c - 34; x <= c + 32; x += 8) m.box(x, y + 6, 2, 2, 46, 60, G.dark, G.dark, { float: true }); for (const x of [36, 504]) tower(x, y, 17, 84, {}); }
function house(x, y, s) { const w = 58, d = 40; m.box(x - w / 2, y - d / 2, w, d, 0, 26, G.wood); m.roof(x, y, w / 2 + 7, d / 2 + 9, 24, 36, G.top, { ridge: G.wood, up: 0, pow: 1 }); m.box(x + 12, y - 8, 9, 9, 30, 70, G.top, G.stone); for (const a of [-20, 6]) { m.box(x + a, y + d / 2, 11, 1, 8, 21, G.win, G.win, { float: true }); m.light(x + a + 5, y + d / 2 + 9, 8, 46, "e8a050", 0.6, 0); } }
function fir(x, y, s) { const z = lake(x, y) < 1.05 ? 0 : drift(x, y); m.cyl(x, y, 3 * s, z, z + 16 * s, G.wood); for (let i = 0; i < 4; i++) { const R = (22 - i * 4.6) * s, z0 = z + (12 + i * 17) * s, hh = (30 - i) * s, ph = rand(x, y, i) * 6; m.field(x - R - 1, y - R - 1, x + R + 2, y + R + 2, (a, b) => { const dx = a - x, dy = b - y, d = Math.hypot(dx, dy) / (R * (0.86 + 0.14 * Math.sin(Math.atan2(dy, dx) * 8 + ph))); return d > 1 ? null : z0 + hh * (1 - d) ** 0.9 - 3 * d * d; }, G.fir, { z0 }); } }
function cliff(x, y, rx, ry, h) { m.field(x - rx, y - ry, x + rx, y + ry, (a, b) => { const q = Math.hypot((a - x) / rx, (b - y) / ry) + (tileNoise(a / 16, b / 16, 0, 0, x) - 0.5) * 0.4; return q > 0.9 ? null : Math.max(0, Math.round(h * Math.min(1, (0.9 - q) * 3.4) / 13) * 13 + tileFbm(a / 40, b / 40, 0, 0, 2) * 7); }, (a, b, z) => (z > h * 0.95 ? G.top : G.cliff)); }
function crystal(x, y, s) { const z = lake(x, y) < 1 ? -7 : drift(x, y); for (let i = 0; i < 6; i++) { const a = i * 1.2, r = (3 + 2 * rand(i, x)) * s, px = x + Math.cos(a) * 9 * s * (i ? 1 : 0), py = y + Math.sin(a) * 6 * s * (i ? 1 : 0), h = (i ? 14 + 14 * rand(i, y) : 42) * s; m.field(px - r, py - r, px + r + 1, py + r + 1, (c, d) => { const q = Math.max(Math.abs(c - px), Math.abs(d - py)) / r; return q > 1 ? null : z + h * (1 - q * q * 0.4); }, G.crystal); } m.light(x, y + 8, 12, 62, "58c8c8", 0.55, 14); }
// 하늘빛이 눈밭에 비친 띠
const band = (cols, amt) => (c, x, sy) => { const a = sy / H * TAU, d = x - 270 - 120 * Math.sin(a * 2 + 0.5) - 40 * Math.sin(a * 5), e = x - 270 - 130 * Math.sin(a + 3) - 36 * Math.sin(a * 4 + 1); let k = clamp(1 - Math.abs(d) / 74) * (0.6 + 0.4 * Math.sin(sy / 7 + x / 40)), q = clamp(1 - Math.abs(e) / 56) * (0.6 + 0.4 * Math.sin(sy / 9 - x / 36)); k = Math.floor(k * 6) / 6 * amt; q = Math.floor(q * 6) / 6 * amt; if (k > 0) c = mix(c, hex(cols[0]), k); return q > 0 ? mix(c, hex(cols[1]), q) : c; };
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
gate(520); gate(1680); cliff(470, 200, 96, 90, 92); cliff(56, 1010, 100, 84, 104); cliff(506, 1010, 60, 70, 66); cliff(516, 1500, 70, 60, 78);
let s = 0; for (const [x, y] of [[80, 660], [160, 740], [66, 800], [420, 640], [484, 730], [404, 810], [104, 1780], [440, 1800], [500, 1880]]) house(x, y, ++s);
for (const [x, y, q] of [[90, 230, 1.2], [170, 300, 0.8], [130, 1180, 1.2], [440, 1290, 1.4], [180, 1420, 1], [380, 1130, 0.8], [360, 420, 0.8]]) crystal(x, y, q);
// 갇힌 배: 얼어붙은 호수
{ const x = 130, y = 1330; for (let q = -58; q <= 58; q++) { const k = 18 * Math.sqrt(1 - (q / 60) ** 2); m.box(x + q, y - k + q * 0.2, 1, k * 2, -7, 12 + 14 * (q / 58) ** 2, Math.abs(q) % 14 < 2 ? G.wood : G.dark, G.wood); } m.cyl(x, y, 2.4, 8, 90, G.wood); m.box(x - 26, y, 52, 2, 66, 69, G.wood, G.wood, { float: true }); m.box(x - 20, y + 1, 34, 1, 40, 66, G.flag, G.flag, { float: true, add: -0.08 }); }
let k = 0; for (let gy = 0; gy < H; gy += 46) for (let gx = 0; gx < W; gx += 42) { k++; const x = gx + 30 * rand(k, 1), y = gy + 30 * rand(k, 2); if (Math.abs(x - cx(y)) < 74 || lake(x, y) < 1.12 || rand(k, 3) < 0.38) continue; const near = (a, b) => m.top[(((y + b) | 0) % H + H) % H * W + clamp((x + a) | 0, 0, W - 1)] > 20; if (near(0, 0) || near(20, 0) || near(-20, 0) || near(0, 24) || near(0, -20) || near(0, 50)) continue; fir(x, y, 0.8 + 0.45 * rand(k, 4)); }
for (let i = 0; i < 12; i++) { const y = 80 + i * 160, c = cx(y), d = i % 2 ? 1 : -1; if (lake(c + d * 52, y) < 1.05 || Math.abs(y - 520) < 60 || Math.abs(y - 1680) < 60) continue; m.cyl(c + d * 52, y, 3, 0, 30, G.stone); m.box(c + d * 52 - 5, y - 4, 10, 9, 30, 40, G.top, G.win); m.light(c + d * 52, y + 8, 28, 64, "e8a058", 0.65, 18); }
}
export const kit = { G, cx, lake, drift, tower, wall, gate, house, fir, cliff, crystal };
export { m, H };
export const stages = {
  a: { amb: 0.38, sun: 0.46, lamp: 0.7, post: seq(fog(H, "#4a6c88", 0.45, 60), band(["#3c8c8c", "#3c6ca0"], 0.16)), grade: (c) => gray(c, 0.72, [0.98, 0.98, 1]) },
  b: { amb: 0.32, sun: 0.34, lamp: 1.2, post: seq(fog(H, "#1c3460", 0.5, 70), band(["#38b088", "#8050b8"], 0.42)), grade: (c) => gray(c, 0.7, [0.82, 0.92, 1.14]) },
};
