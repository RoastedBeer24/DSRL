// 태양의 사막: 모래 언덕 사이로 이어지는 신전 길. 스핑크스 줄, 오벨리스크, 묻힌 신상, 오아시스
import { Map3, W, ramp, clamp, rand, tileNoise, tileFbm, hex, mix, tuft, gray, fog, seq, TAU } from "./lib.js";
const H = 1920, m = new Map3(H, [-0.62, -0.3, 0.62]);
const SS = ["2c1a12", "452a1a", "624024", "805a34", "9c764a", "b69264"];
const cx = (y) => 270 + 34 * Math.sin(y / H * TAU);
const G = {
  sand: m.material({ ramp: ramp(["2a180e", "402614", "5a381e", "744c2a", "8c623a", "a47a4e"]), soft: 1, dither: 0.09, tex: (u, v, x, y, z) => { const w = Math.sin((y + x * 0.35) / 2.6 + tileNoise(x / 80, y / 80, 0, 24, 4) * 9); return (tileFbm(x / 60, y / 60, 0, 32, 12) > 0.5 ? (w > 0.6 ? 0.045 : w < -0.75 ? -0.045 : 0) : 0) - 0.04; } }),
  pave: m.material({ ramp: ramp(SS), dither: 0.04, tex: (u, v, x, y) => { const b = Math.floor(y / 26), o = (b % 2) * 17, a = Math.floor((x + o) / 34); return (rand(a, b, 3) - 0.5) * 0.16 - 0.16 - (y % 26 < 1.4 || (x + o) % 34 < 1.4 ? 0.15 : 0); } }),
  stone: m.material({ ramp: ramp(SS), dither: 0.05, tex: (u, v, x, y, z, nx, ny, nz) => (nz < 0.6 ? (Math.floor(z) % 15 < 1 ? -0.13 : 0) : 0) + (tileNoise(x / 7, (y + z) / 7, 0, 0, 5) - 0.5) * 0.12 - 0.06 }),
  glyph: m.material({ ramp: ramp(SS), tex: (u, v, x, y, z) => { const a = Math.floor(u / 7), b = Math.floor(v / 9), q = u % 7, w = v % 9; return -0.08 - (q > 1 && q < 6 && w > 1 && w < 8 && rand(a, b, Math.floor(q / 2), Math.floor(w / 2)) > 0.5 ? 0.18 : 0); } }),
  gold: m.material({ ramp: ramp(["402a14", "6c4a1c", "9a7028", "c0963e", "dcbc6c"]) }),
  blue: m.material({ ramp: ramp(["152038", "1e3054", "2c4670", "406088"]) }),
  water: m.material({ ramp: ramp(["10302e", "18443e", "225a50", "347266", "549084"]), dither: 0.05, tex: (u, v, x, y) => (Math.sin(y / 3.4 + tileNoise(x / 12, y / 12, 0, 160, 3) * 7) > 0.92 ? 0.3 : 0) - 0.04 }),
  palm: m.material({ ramp: ramp(["14220f", "203418", "304a22", "44622c", "5e7c3c"]), soft: 1, tex: (u, v, x, y, z) => ((x + y) % 5 < 2 ? -0.13 : 0) }),
  trunk: m.material({ ramp: ramp(["22140e", "382216", "523622", "6c4c32"]), tex: (u, v) => (v % 6 < 1.5 ? -0.16 : 0) }),
  dark: m.material({ ramp: ramp(["140c0a", "1e120e", "2a1a12"]) }),
  bone: m.material({ ramp: ramp(["4a3a2c", "6e5a44", "927c60", "b49e80"]) }),
  cloth: m.material({ ramp: ramp(["341820", "54262a", "783a34", "985648"]), tex: (u, v, x) => (x % 16 < 8 ? 0.12 : -0.06) }),
};
// 언덕: 능선을 경계로 해가 드는 쪽은 완만하고 그늘 쪽은 가파르다
const dune = (x, y) => { const c = Math.abs(x - cx(y)), edge = clamp((c - 78) / 90) * (globalThis.BOSS ? clamp((Math.min(...[480, 1440].map((q) => Math.hypot(x - cx(q), y - q))) - 170) / 80) : 1), k = 1 / H * TAU, q = (x * 0.55 + 46 * Math.sin(y * k * 5 + x / 90) + 24 * Math.sin(y * k * 11 + 2)) / 118 + 40, f = q - Math.floor(q), r = f < 0.72 ? f / 0.72 : (1 - f) / 0.28; return r * r * (3 - 2 * r) * 40 * edge * (0.6 + 0.8 * tileNoise(x / 130, y / 130, 0, Math.round(H / 130), 7)); };
m.field(0, 0, W, H, (x, y) => dune(x, y), G.sand);
for (let y = 0; y < H; y++) for (let x = 180; x < 360; x++) { const d = Math.abs(x - cx(y)); if (d < 44 + (tileNoise(x / 8, y / 8, 0, 240, 6) - 0.5) * 9 && tileFbm(x / 40, y / 40, 0, 48, 8) < 0.63) { m.plot(x, y, 1, G.pave, 0, 0, 1, x, y, d > 40 ? 0.05 : 0); } }
const base = (x, y) => dune(x, y);
function obelisk(x, y, h, w = 12) { m.box(x - w - 4, y - w - 2, w * 2 + 8, w * 2 + 4, 0, 9, G.stone); for (let z = 9; z < h; z++) { const r = w * (1 - z / h * 0.34); for (let a = -r; a < r; a++) m.plot(x + a, y + r, z, G.glyph, 0, 1, 0, a + 14, h - z); m.solid(x, y, 0, h); for (let a = -r; a < r; a += 1) for (const b of [-r, 0, r - 1]) m.solid(x + a, y + b, 0, z); } const r = w * 0.66; m.field(x - r, y - r, x + r + 1, y + r + 1, (a, b) => { const q = Math.max(Math.abs(a - x), Math.abs(b - y)) / r; return q > 1 ? null : h + 18 * (1 - q); }, G.gold); }
function sphinx(x, y, d) { const z0 = 10; m.box(x - 24, y - 30, 48, 72, 0, z0, G.stone); for (let q = -20; q < 18; q++) m.blob(x, y + q, z0 + 9, 15, G.stone, { sz: 0.8 }); for (const s of [-1, 1]) { for (let q = 14; q < 38; q++) m.blob(x + s * 9, y + q, z0 + 5, 5.4, G.stone); m.blob(x + s * 13, y - 12, z0 + 8, 11, G.stone); } m.blob(x, y + 14, z0 + 32, 10.5, G.stone, { sz: 1.1 }); for (let q = 0; q < 24; q++) for (const s of [-1, 1]) m.box(x + s * (9 + q * 0.22) - 3, y + 8, 6, 9, z0 + 38 - q, z0 + 39 - q, q % 4 < 2 ? G.gold : G.blue); m.field(x - 12, y + 3, x + 13, y + 19, (a, b) => z0 + 40 + 5 * (1 - ((a - x) / 13) ** 2), G.gold); }
function column(x, y, h, cap) { m.cyl(x, y, 15, 0, 6, G.stone); m.cyl(x, y, 11, 6, h, G.glyph, cap ? {} : { cut: (d) => 5 * Math.round(2 * rand((d + 20) >> 3, x, y)) }); if (cap) { for (let i = 0; i < 12; i++) m.cyl(x, y, 11 + i * 0.6, h + i, h + i + 1, G.stone, { float: true, add: i % 4 < 2 ? 0.06 : -0.06 }); m.box(x - 17, y - 14, 34, 28, h + 12, h + 19, G.stone, G.stone, { float: true }); } }
function pylon(y) { const c = cx(y); for (const s of [-1, 1]) { const x = c + s * 94; for (let z = 0; z < 112; z++) { const w = 46 - z * 0.12, d = 22 - z * 0.06; for (let a = -w; a < w; a++) { m.plot(x + a, y + d, z, z > 98 ? G.gold : G.glyph, 0, 1, 0, a + 60, 112 - z); m.solid(x + a, y, 0, z); } } m.box(x - 34, y - 16, 68, 32, 110, 112, G.stone); m.box(x - 40, y - 20, 80, 40, 112, 118, G.stone); m.box(x - 5, y + 22, 10, 3, 24, 96, G.cloth, G.cloth, { float: true }); } m.box(c - 52, y - 14, 104, 28, 78, 98, G.stone, G.glyph, { float: true }); m.box(c - 56, y - 17, 112, 34, 98, 104, G.stone, G.stone, { float: true }); m.blob(c, y + 15, 88, 9, G.gold, { sz: 0.9 }); for (let a = 10; a < 40; a++) for (const s of [-1, 1]) m.box(c + s * a, y + 14, 1, 3, 88 - 1 + a * 0.05, 95 - a * 0.1, G.gold, G.gold, { float: true, add: a % 5 < 1 ? -0.2 : 0 }); }
function palm(x, y, s) { const z = base(x, y); let lx = x; for (let q = 0; q < 46 * s; q++) { lx = x + 7 * Math.sin(q / 40); m.cyl(lx, y, 3, z + q, z + q + 1, G.trunk); } for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + x; for (let q = 0; q < 26 * s; q++) { const k = q / (26 * s); m.blob(lx + Math.cos(a) * q, y + Math.sin(a) * q * 0.8, z + 48 * s + 6 * Math.sin(k * 2.4) - k * k * 20, 4.4 * (1 - k * 0.7), G.palm, { sz: 0.4 }); } } }
function pyramid(x, y, r, h) { m.field(x - r, y - r * 0.8, x + r + 1, y + r * 0.8, (a, b) => { const q = Math.max(Math.abs(a - x) / r, Math.abs(b - y) / (r * 0.8)); return q > 1 ? null : Math.max(dune(a, b) * 0.6, h * (1 - q) + (Math.floor(h * (1 - q)) % 9 < 4 ? 1.2 : 0)); }, (a, b, z) => (z > h * 0.86 ? G.gold : G.stone)); }
// 놓기 (구역 보스 맵은 바닥만 쓰고 boss/<구역>.js 가 따로 놓는다)
if (!globalThis.BOSS) {
pyramid(66, 330, 104, 124); pyramid(474, 1190, 96, 112); pyramid(480, 330, 58, 64);
pylon(620); pylon(1560);
for (const y of [90, 200, 760, 870, 980, 1700]) for (const s of [-1, 1]) sphinx(cx(y) + s * 78, y);
for (const [x, y, h] of [[178, 470, 128], [368, 470, 150], [170, 1390, 140], [366, 1390, 92]]) obelisk(x, y, h);
for (const [x, y, h, c] of [[166, 1090, 78, 1], [372, 1070, 52, 0], [160, 1190, 34, 0], [376, 1180, 78, 1], [168, 1290, 78, 1], [380, 1290, 26, 0]]) column(x, y, h, c);
// 묻힌 신상의 얼굴
{ const x = 82, y = 1180; m.blob(x, y, 10, 44, G.stone, { sz: 1 }); for (const s of [-1, 1]) m.blob(x + s * 16, y + 40, 26, 7, G.dark, { sz: 0.5 }); m.blob(x, y + 44, 14, 8, G.stone); for (let a = -52; a <= 52; a++) { const k = Math.abs(a) / 52; m.box(x + a, y - 10, 1, 24, 0, 50 - k * 26, a % 14 < 7 ? G.gold : G.blue, a % 14 < 7 ? G.gold : G.blue, { add: -0.08 }); } }
// 오아시스
for (let y = 720; y < 950; y++) for (let x = 0; x < 150; x++) { const q = Math.hypot((x - 58) / 72, (y - 838) / 78) + (tileNoise(x / 16, y / 16, 0, 0, 3) - 0.5) * 0.4; if (q < 1) { const i = y * W + x; for (let z = 0; z < 60; z++) { const j = ((y - z + H) % H) * W + x; if (m.z[j] < 60 && Math.abs((y - z) - (y - z)) < 1) break; } } }
m.field(0, 740, 146, 930, (x, y) => { const q = Math.hypot((x - 58) / 76, (y - 838) / 74) + (tileNoise(x / 16, y / 16, 0, 0, 3) - 0.5) * 0.36; return q < 1 ? 44 : q < 1.16 ? 45 : null; }, (x, y) => (Math.hypot((x - 58) / 76, (y - 838) / 74) + (tileNoise(x / 16, y / 16, 0, 0, 3) - 0.5) * 0.36 < 0.94 ? G.water : G.sand));
for (const [x, y, s] of [[14, 800, 1.1], [120, 780, 1], [136, 880, 1.15], [30, 926, 0.95], [86, 940, 1], [430, 740, 1.1], [470, 790, 0.9], [420, 40, 1], [96, 60, 1.1], [40, 1720, 1], [440, 1640, 1.1]]) palm(x, y, s);
// 천막과 뼈
for (const [x, y] of [[460, 900], [104, 1560], [452, 1800]]) { const z = base(x, y); m.roof(x, y, 40, 28, z + 20, 26, G.cloth, { hip: 30, up: -4, pow: 0.9 }); for (const [a, b] of [[-34, 22], [34, 22], [-34, -22], [34, -22]]) m.cyl(x + a, y + b, 2, z, z + 22, G.trunk); m.light(x, y + 26, z + 8, 46, "d89048", 0.5, 12); }
for (let i = 0; i < 7; i++) { const y = 540 + i * 15, x = 452; for (let a = 0; a < 3.1; a += 0.05) m.blob(x + Math.cos(a) * (22 - i), y, base(x, y) - 6 + Math.sin(a) * (30 - i * 2), 2.4, G.bone); }
for (let i = 0; i < 40; i++) { const x = rand(i, 1) * W, y = rand(i, 2) * H; if (Math.abs(x - cx(y)) < 60) continue; const z = base(x, y); m.blob(x, y, z, 4 + 6 * rand(i, 3), G.stone, { sz: 0.7 }); }
}
export const kit = { G, cx, base, obelisk, sphinx, column, pylon, palm, pyramid };
export { m, H };
export const stages = {
  a: { amb: 0.36, sun: 0.52, lamp: 0.5, post: fog(H, "#8a6238", 0.36, 60), grade: (c) => gray(c, 0.72, [1, 0.96, 0.96]) },
  b: { amb: 0.36, sun: 0.4, lamp: 1.2, post: fog(H, "#5c2c34", 0.6, 80), grade: (c) => gray(c, 0.66, [1.02, 0.78, 1.0]) },
};
