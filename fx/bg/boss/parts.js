// 구역 보스 맵이 함께 쓰는 소품. 지도(m)를 받아 그린다
import { W, TAU, ramp, rand, clamp } from "../lib.js";
export const mat = (m, cols, o = {}) => m.material({ ramp: ramp(cols), ...o });
// 고리: 반지름 r0~r1 에 무늬. fn(각도 0~1, 반지름) 이 false 면 비운다
export function ring(m, x, y, r0, r1, z, mt, fn, o = {}) { m.decal(x, y, r1, z, (a, b, r) => (r >= r0 && r < r1 && (!fn || fn((Math.atan2(b, a) / TAU + 1) % 1, r)) ? mt : null), { k: 0.94, ...o }); }
// 바닥에 그은 선 (빛나는 금·별자리·거미줄)
export function line(m, x0, y0, x1, y1, z, mt, w = 2, wob = 0, s = 1) { const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.2); for (let i = 0; i <= n; i++) { const t = i / n, q = wob ? (rand(Math.floor(t * 14), s) - 0.5) * wob * Math.sin(t * Math.PI) : 0, x = x0 + (x1 - x0) * t + q, y = y0 + (y1 - y0) * t; for (let a = 0; a < w; a++) for (let b = 0; b < w; b++) m.plot(x + a, y + b, z, mt, 0, 0, 1, x, y); } }
export function starPts(x, y, r, n = 5, k = 0.45, a0 = -Math.PI / 2) { const p = []; for (let i = 0; i < n * 2; i++) { const a = a0 + i / (n * 2) * TAU, q = i % 2 ? r * k : r; p.push([x + Math.cos(a) * q, y + Math.sin(a) * q * 0.94]); } return p; }
// 땅에 박힌 큰 검. h 는 보이는 길이, lean 은 기울기
export function sword(m, x, y, h, blade, hilt, lean = 0, w = 7) { for (let z = 0; z < h; z++) { const a = x + lean * z, k = w; m.box(a - k, y, k, 3, z, z + 1, blade, blade, { float: true, add: 0.34 }); m.box(a, y, k, 3, z, z + 1, blade, blade, { float: true, add: 0.08 }); }
  const a = x + lean * h; m.box(a - w * 2.4, y - 1, w * 4.8, 6, h, h + 6, hilt, hilt, { float: true }); for (let z = 0; z < h * 0.26; z++) m.box(a - 2.5 + lean * z, y, 5, 4, h + 6 + z, h + 7 + z, hilt, hilt, { float: true, add: z % 5 < 2 ? 0.1 : -0.1 }); m.blob(a + lean * h * 0.26, y + 1, h * 1.26 + 8, 5, hilt); m.solid(x, y, 0, h); }
// 떠 있는 불 (여우불·유령불·혼불)
export function wisp(m, x, y, z, r, mt, col, k = 0.8, halo = 22) { m.blob(x, y, z, r, mt, { sz: 1.35 }); m.blob(x + 1, y, z + r * 1.4, r * 0.5, mt, { sz: 1.6 }); m.light(x, y + 8, z - 2, 62, col, k, halo); }
// 깃대와 드리운 천
export function banner(m, x, y, h, w, pole, cloth, trim, fn) { m.cyl(x, y, 2.4, 0, h + 8, pole); m.blob(x, y, h + 11, 3.6, pole); m.box(x - w / 2 - 3, y + 1, w + 6, 3, h, h + 3, pole, pole, { float: true }); const len = h * 0.62; for (let a = 0; a < w; a++) { const d = len - Math.abs(a - w / 2) * 0.7, u = a - w / 2; for (let q = 0; q < d; q++) { const edge = a < 2 || a > w - 3 || q > d - 3; m.plot(x + u, y + 4 + Math.sin(a / 3 + q / 11), h - q, edge ? trim : fn && fn(u, q, len) ? trim : cloth, 0.2 * Math.sin(a / 3 + q / 11), 0.8, 0.2, a, q); } } m.solid(x, y, 0, h); }
// 나무 상자, 통
export function crate(m, x, y, s, wood, band) { m.box(x - s, y - s * 0.8, s * 2, s * 1.6, 0, s * 1.5, wood); for (const a of [-s, s - 3]) m.box(x + a, y + s * 0.8, 3, 1, 0, s * 1.5, band); }
export function drum(m, x, y, r, h, mt, band) { m.cyl(x, y, r, 0, h, mt); for (const z of [h * 0.2, h * 0.7]) m.cyl(x, y, r + 0.8, z, z + 3, band, { float: true }); }
export function gem(m, x, y, z, r, mt) { m.field(x - r, y - r, x + r + 1, y + r + 1, (a, b) => { const q = (Math.abs(a - x) + Math.abs(b - y)) / r; return q > 1 ? null : z + r * 1.5 * (1 - q); }, mt, { z0: z }); }
export { W, TAU, rand, clamp };
