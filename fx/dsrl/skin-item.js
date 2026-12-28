// 스킨 전용 투사체·소품(반복): 옵션 kind 로 무엇을 그릴지 고른다. 색은 variants-skins.json 의 palette.
// 모두 오른쪽을 향해 그리고(선 것은 위가 위) 게임에서 원래 이펙트 자리에 그대로 바꿔 끼운다. 크기는 원래 것과 비슷하게 맞춘다.
// 팔레트: [테두리(어둠), 본색, 밝은 색, 포인트, 포인트 밝은 색]. VFX 풍: 흰 심지 → 밝은 색 → 본색, 뒤로 옅은 빛 꼬리.
import { fit, WHITE, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";
import { fillPoly } from "./lib/sdf.js";

export const meta = {
  name: "DSRL skin item", desc: "Costume projectiles and props: fan, lantern, wisteria, eye disc, fang, sun blade, wind-up key, pocket watch, crescent, trident, feather, letter and more, chosen by the kind option. Seamless loop.",
  tags: ["dsrl", "projectile", "loop"],
  size: [144, 112], density: 2, origin: [80, 56], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { kind: "fan", palette: ["#7a4a10", "#ffc83c", "#fff0a8", "#d8243c", "#ff8a70"], s: 1, dur: 0.4 },
};
const TAU = Math.PI * 2, R = Math.round;
const P = (n, f) => Array.from({ length: n }, (_, i) => f(i, i / n));
const rot = (pts, a, ox = 0, oy = 0) => pts.map(([x, y]) => [ox + x * Math.cos(a) - y * Math.sin(a), oy + x * Math.sin(a) + y * Math.cos(a)]);
// 면: 테두리 → 본색 → 밝은 색 (위쪽이 더 밝다)
const solid = (p, pts, edge, base, lite, w = 1) => { const ys = pts.map((q) => q[1]), y0 = Math.min(...ys), h = Math.max(...ys) - y0 || 1; fillPoly(p, pts, (d, x, y) => d < 0.7 * w ? edge : (y - y0) / h < 0.45 ? lite : base); };
const disc = (p, x, y, r, fn) => p.each(x - r - 1, y - r - 1, x + r + 1, y + r + 1, (xx, yy, sx, sy) => { const d = Math.hypot(xx - x, yy - y), a = clamp((r - d) * 2 + 0.5); if (a <= 0) return; const c = fn(d / r, xx - x, yy - y); if (c) p.blendPx(sx, sy, Array.isArray(c) ? c[0] : c, a * (Array.isArray(c) ? c[1] : 1)); });
const ring = (p, x, y, r, w, c, a = 1) => p.each(x - r - w, y - r - w, x + r + w, y + r + w, (xx, yy, sx, sy) => { const d = Math.abs(Math.hypot(xx - x, yy - y) - r), k = clamp((w / 2 - d) * 2 + 0.5); if (k > 0) p.blendPx(sx, sy, typeof c === "function" ? c(Math.atan2(yy - y, xx - x)) : c, k * a); });
// 뒤로 흐르는 빛 꼬리: x0 에서 왼쪽으로 L, 반폭 w
const tail = (p, x0, L, w, c, c2, k, a = 0.5) => p.each(x0 - L, -w - 1, x0, w + 1, (x, y, sx, sy) => { const u = (x0 - x) / L, ww = w * (1 - u) ** 0.8 * (1 + 0.15 * Math.sin((u * 3 + k) * TAU)), e = Math.abs(y) / (ww || 1e-6); if (e < 1) p.blendPx(sx, sy, e < 0.35 ? c2 : c, a * (1 - u) * (1 - e * e * 0.7)); });
const spark = (p, x, y, r, c, a) => { if (a <= 0.03) return; for (let d = -r; d <= r; d += 0.5) { const q = a * (1 - Math.abs(d) / (r + 0.5)); p.blend(x + d, y + 0.01, c, q); p.blend(x + 0.01, y + d, c, q); } p.blend(x, y, WHITE, a); };
const flame = (p, x0, y0, w, h, C, k) => p.each(x0 - w - 2, y0 - h - 2, x0 + w + 2, y0 + w + 1, (x, y, sx, sy) => { const v = (y0 - y) / h; const sway = Math.sin((k + v * 0.7) * TAU) * 1.4 * Math.max(0, v); const hw = v < 0 ? Math.sqrt(Math.max(0, 1 - (v * h / w) ** 2)) * w : w * (1 - v) ** 0.75 * (1 + 0.12 * Math.sin((k * 2 + v) * TAU)); const e = Math.abs(x - x0 - sway) / (hw || 1e-6); if (v > 1 || e > 1) return; const q = e + Math.max(0, v) * 0.5; p.blendPx(sx, sy, q < 0.35 ? WHITE : q < 0.7 ? C[2] : q < 1.05 ? C[1] : C[0], q > 1.2 ? 0.7 : 1); });
const crescent = (p, x, y, r, a, C) => { const ox = Math.cos(a) * r * 0.45, oy = Math.sin(a) * r * 0.45, r2 = r * 0.82; p.each(x - r - 1, y - r - 1, x + r + 1, y + r + 1, (xx, yy, sx, sy) => { const d = r - Math.hypot(xx - x, yy - y), i = Math.hypot(xx - x - ox, yy - y - oy) - r2, m = Math.min(d, i), k = clamp(m * 2 + 0.5); if (k > 0) p.blendPx(sx, sy, m < 0.6 ? C[1] : m < 1.4 ? C[2] : WHITE, k); }); };
const leaf = (p, x, y, L, w, a, C) => { const n = 9, top = P(n + 1, (i) => [-L / 2 + (L * i) / n, -w * Math.sin(Math.PI * (i / n) ** 0.8)]), bot = P(n + 1, (i) => [L / 2 - (L * i) / n, w * Math.sin(Math.PI * (1 - i / n) ** 0.8)]); solid(p, rot([...top, ...bot], a, x, y), C[0], C[1], C[2], 0.8); const [q0, q1] = rot([[-L / 2, 0], [L / 2 - 1, 0]], a, x, y); p.line(...q0, ...q1, C[0], 0.7); };
const hexa = (r, a0 = 0) => P(6, (i) => [Math.cos(a0 + (i * TAU) / 6) * r, Math.sin(a0 + (i * TAU) / 6) * r]);
const flake = (p, x, y, r, a, C) => { for (let i = 0; i < 6; i++) { const q = a + (i * TAU) / 6, c = Math.cos(q), s = Math.sin(q); p.line(x, y, x + c * r, y + s * r, C[2]); p.line(x + c * r * 0.2, y + s * r * 0.2, x + c * r * 0.75, y + s * r * 0.75, WHITE); for (const z of [-1, 1]) for (const u of [0.5, 0.78]) { const b = q + z * 0.9, l = r * 0.3 * (1.3 - u); p.line(x + c * r * u, y + s * r * u, x + c * r * u + Math.cos(b) * l, y + s * r * u + Math.sin(b) * l, C[1]); } } disc(p, x, y, r * 0.2, () => WHITE); };

const K = {
  // 금박 부채: 살이 비치는 펼친 부채가 앞으로 날아간다
  fan(p, C, k) {
    tail(p, -5, 15, 3, C[1], C[2], k, 0.4);
    const px = -7, R0 = 15;
    p.each(px, -13, px + R0 + 1, 13, (x, y, sx, sy) => {
      const d = Math.hypot(x - px, y), a = Math.atan2(y, x - px), e = clamp((R0 - d) * 2 + 0.5) * clamp((0.82 - Math.abs(a)) * 14);
      if (e <= 0 || d < 2) return;
      const rib = Math.abs(((a + 0.82) / 0.234) % 1 - 0.5) > 0.38, band = d > R0 - 2;
      p.blendPx(sx, sy, d < 6 ? (rib ? C[0] : C[3]) : band ? C[3] : d > R0 - 4 ? WHITE : rib ? C[0] : Math.abs(a - 0.82 + 1.64 * k) < 0.16 ? WHITE : d > 10 ? C[2] : C[1], e);
    });
    disc(p, px + 1, 0, 1.6, () => C[2]);
  },
  // 초롱불: 배부른 종이 초롱, 안쪽 불빛이 일렁인다. 위가 위
  lantern(p, C, k) {
    const f = 0.5 + 0.5 * Math.sin(k * TAU);
    p.each(-7, -16, 7, 0, (x, y, sx, sy) => {
      const v = (y + 8) / 7, e = Math.hypot(x / 6, v); if (e > 1.02) return;
      const rib = Math.abs(((y + 15) / 2.4) % 1 - 0.5) > 0.4, g = Math.hypot(x / 4.4, (y + 7) / 5.5) - 0.12 * f;
      p.blendPx(sx, sy, e > 0.88 ? C[0] : g < 0.42 ? WHITE : g < 0.8 ? C[2] : rib ? C[0] : C[1], 1);
    });
    p.rect(-3, -16.5, 6, 1.5, C[3]); p.rect(-3, -1.5, 6, 1.5, C[3]);
    const s = Math.sin(k * TAU) * 0.8; p.line(0, 0, s, 5, C[3]); p.line(-0.8, 0.5, s - 1, 4, C[4]); p.line(0.8, 0.5, s + 1, 4, C[4]);
  },
  // 청사초롱: 위는 붉고 아래는 푸른 사각 초롱
  bluered(p, C, k) {
    const f = 0.5 + 0.5 * Math.sin(k * TAU), pts = [[-4, -16], [4, -16], [6, -8], [4, 0], [-4, 0], [-6, -8]];
    fillPoly(p, pts, (d, x, y) => { const g = Math.hypot(x / 3.4, (y + 8) / 5) - 0.15 * f; return d < 0.8 ? C[0] : g < 0.45 ? WHITE : y < -8 ? (g < 0.9 ? C[2] : C[1]) : g < 0.9 ? C[4] : C[3]; });
    p.rect(-4.5, -17.5, 9, 1.5, "#ffd27a"); p.rect(-4.5, 0, 9, 1.2, "#ffd27a");
    const s = Math.sin(k * TAU) * 0.8; for (const q of [-1, 0, 1]) p.line(q, 1, q + s, 6, C[1]);
  },
  // 등꽃 송이: 보랏빛 꽃잎이 뒤로 갈수록 작아지며 흩날린다
  wisteria(p, C, k) {
    for (let i = 13; i >= 0; i--) { const u = i / 13, x = 5 - u * 20, y = Math.sin(i * 2.4 + k * TAU) * (3.4 * (1 - u) + 0.6), r = 2.7 * (1 - u * 0.65), a = 1 - u * 0.75; disc(p, x, y, r, (d, dx, dy) => [d > 0.75 ? C[0] : dy < -0.2 * r ? C[2] : C[1], a]); if (i % 3 === 0) p.blend(x, y, i % 2 ? C[4] : WHITE, a); }
  },
  // 호루스의 눈이 박힌 원반
  eyedisc(p, C, k) {
    for (let i = 0; i < 12; i++) { const a = (i / 12 + k / 12) * TAU; p.line(Math.cos(a) * 7.5, Math.sin(a) * 7.5, Math.cos(a) * (i % 2 ? 9.5 : 11), Math.sin(a) * (i % 2 ? 9.5 : 11), C[2]); }
    disc(p, 0, 0, 7.5, (d) => d > 0.86 ? C[2] : d > 0.72 ? C[0] : C[1]);
    fillPoly(p, [[-5, 0], [-2.5, -2.4], [1, -2.6], [5, 0], [1, 2], [-2.5, 1.8]], (d) => d < 0.6 ? C[0] : WHITE);
    disc(p, 0, -0.2, 1.9, (d) => d > 0.7 ? C[3] : "#10203a"); p.blend(-0.5, -0.8, WHITE, 1);
    p.line(-1, 2, -1.6, 5, C[3]); p.line(1, 2.2, 3.4, 4.6, C[3]); p.line(-4.6, -3.6, 3, -4, C[3]);
  },
  // 자칼 송곳니: 휘어진 흰 이빨, 뿌리에 금 고리
  fang(p, C, k) {
    tail(p, -6, 14, 2.4, C[1], C[2], k, 0.4);
    const n = 8, up = P(n + 1, (i, u) => { u = i / n; return [-7 + 18 * u, -3.4 * (1 - u) ** 0.7 + 2.4 * u * u]; }), dn = P(n + 1, (i) => { const u = 1 - i / n; return [-7 + 18 * u, 3 * (1 - u) ** 0.8 + 2.6 * u * u]; });
    fillPoly(p, [...up, ...dn], (d, x, y) => d < 0.6 ? C[1] : y < 0 ? WHITE : C[2]);
    p.rect(-7.5, -3.8, 3, 7.4, C[3]); p.rect(-6.8, -3.2, 1, 6.2, C[4]); spark(p, 9 - 14 * k, -0.6, 2, WHITE, 0.9 * Math.sin(k * Math.PI));
  },
  // 해 무늬 고리 칼: 고리에 여덟 날이 돌아간다
  sunblade(p, C, k) {
    const a0 = (k * TAU) / 8;
    for (let i = 0; i < 8; i++) solid(p, rot([[6, -2.4], [9, -1.6], [13, 2.2], [8, 2], [6, 2.2]], a0 + (i * TAU) / 8), C[0], C[1], C[2], 0.8);
    ring(p, 0, 0, 6, 3, C[0]); ring(p, 0, 0, 6, 1.8, C[2]); disc(p, 0, 0, 2.6, (d) => d < 0.5 ? WHITE : C[1]);
    for (let i = 0; i < 4; i++) { const a = a0 + (i * TAU) / 4; p.line(Math.cos(a) * 2.4, Math.sin(a) * 2.4, Math.cos(a) * 5, Math.sin(a) * 5, C[1]); }
  },
  // 각진 육각 탄
  hexshot(p, C, k) {
    tail(p, -4, 16, 2.6, C[1], C[2], k, 0.55);
    solid(p, [[-6, -2.6], [2, -3], [9, 0], [2, 3], [-6, 2.6], [-4, 0]], C[0], C[1], C[2], 0.9);
    fillPoly(p, [[-3, -1], [3, -1.1], [6, 0], [3, 1.1], [-3, 1]], () => WHITE);
    for (let i = 0; i < 2; i++) { const u = (k + i / 2) % 1, h = rot(hexa(2 + 2.4 * u), 0, -8 - 9 * u, 0); for (let j = 0; j < 6; j++) p.line(...h[j], ...h[(j + 1) % 6], C[2], 0.6 * (1 - u)); }
  },
  // 육각 고리 (모으기)
  hexring(p, C, k) { for (let i = 0; i < 2; i++) { const u = 1 - ((k + i / 2) % 1), h = hexa(4 + 9 * u, i * 0.52); for (let j = 0; j < 6; j++) p.line(...h[j], ...h[(j + 1) % 6], i ? C[1] : C[2], 0.9 * (1 - u) + 0.1); } disc(p, 0, 0, 2.4 + Math.sin(k * TAU) * 0.5, (d) => d < 0.6 ? WHITE : C[2]); },
  // 흰 소형 드론
  minidrone(p, C, k) {
    tail(p, -6, 12 + 2 * Math.sin(k * TAU), 2, C[3], C[4], k, 0.8);
    solid(p, [[-6, -1.6], [-9, -5], [-4, -4], [1, -2.4], [8, 0], [1, 2.4], [-4, 4], [-9, 5], [-6, 1.6]], C[0], C[1], C[2], 0.8);
    p.line(-4, 0, 3, 0, C[3]); disc(p, 4, 0, 1.4, (d) => d < 0.6 ? WHITE : C[4]); p.blend(-7.5, -4, C[3], 1); p.blend(-7.5, 4, C[3], 1);
  },
  // 노란 부적을 두른 도깨비불. 위가 위
  slipfire(p, C, k) {
    flame(p, 0, -1, 5, 13, C, k);
    const a = Math.sin(k * TAU) * 0.12; solid(p, rot([[-2, -4.5], [2, -4.5], [2, 5], [-2, 5]], a, 0, -2), "#8a6010", C[3], C[4], 0.7);
    for (const y of [-4.5, -2.4, -0.2]) p.line(-0.9, y, 0.9, y + 0.8, "#d02828"); p.line(0, -5, 0, 1.6, "#d02828", 0.8);
  },
  // 부적 한 장
  slip(p, C, k) { const w = 3 * Math.abs(Math.cos(k * Math.PI)) + 0.8; solid(p, [[-w, -6], [w, -6], [w, 6], [-w, 6]], C[0], C[3], C[4], 0.8); if (w > 2) for (const y of [-4, -1.5, 1]) p.line(-w * 0.45, y, w * 0.45, y + 1, "#d02828"); },
  // 은빛 시계 톱니: 시침·분침이 돈다
  clockgear(p, C, k) {
    const n = 10, a0 = (k * TAU) / n, r = 7.4, pts = []; for (let i = 0; i < n; i++) for (const [u, q] of [[-0.3, r], [-0.18, r + 2.4], [0.18, r + 2.4], [0.3, r]]) { const a = a0 + ((i + u) * TAU) / n; pts.push([Math.cos(a) * q, Math.sin(a) * q]); }
    solid(p, pts, C[0], C[1], C[2], 0.9); disc(p, 0, 0, 5.6, (d) => d > 0.86 ? C[0] : [d > 0.6 ? "#e8f2ff" : WHITE, 1]);
    for (let i = 0; i < 12; i += 1) { const a = (i * TAU) / 12; p.blend(Math.cos(a) * 4.2, Math.sin(a) * 4.2, C[3], i % 3 ? 0.4 : 1); }
    p.line(0, 0, 0, -3.6, C[3]); p.line(0, 0, 2.4, 1, C[3]); disc(p, 0, 0, 1, () => C[4]);
  },
  // 태엽 열쇠
  key(p, C, k) {
    tail(p, -6, 11, 2, C[1], C[2], k, 0.45);
    const f = 0.45 + 0.55 * Math.abs(Math.cos(k * Math.PI)); for (const z of [-1, 1]) p.each(-10, z > 0 ? 0 : -5.5, -2, z > 0 ? 5.5 : 0, (x, y, sx, sy) => { const d = Math.hypot((x + 6) / 3.6, (y - z * 2.7 * f) / (2.7 * f)); if (d < 1) { if (d > 0.42) p.blendPx(sx, sy, d > 0.85 ? C[0] : y < 0 ? C[2] : C[1], 1); } });
    solid(p, [[-3, -1.3], [8, -1.3], [8, 1.3], [-3, 1.3]], C[0], C[1], C[2], 0.7); solid(p, [[5, 0.6], [8, 0.6], [8, 3.6], [6.6, 3.6], [6.6, 2.4], [5, 2.4]], C[0], C[1], C[2], 0.6); p.blend(6, -0.4, WHITE, 1);
  },
  // 회중시계
  watch(p, C, k) {
    ring(p, 0, -11.5, 2.2, 1.2, C[1]); p.rect(-1.2, -10, 2.4, 2.4, C[2]);
    disc(p, 0, 0, 8.6, (d, x, y) => d > 0.93 ? C[0] : d > 0.74 ? (y < 0 ? C[2] : C[1]) : d > 0.68 ? C[0] : d < 0.4 ? WHITE : C[4]);
    for (let i = 0; i < 12; i++) { const a = (i * TAU) / 12; p.blend(Math.cos(a) * 5, Math.sin(a) * 5, C[0], i % 3 ? 0.45 : 1); }
    const a = k * TAU - Math.PI / 2; p.line(0, 0, Math.cos(a) * 4.6, Math.sin(a) * 4.6, C[3]); p.line(0, 0, 2, -2, C[0]); disc(p, 0, 0, 1, () => C[3]);
  },
  // 스테인드글라스 비늘: 검은 납선 사이로 색 유리
  glassscale(p, C, k) {
    tail(p, -5, 15, 3, C[1], C[2], k, 0.5);
    const g = Math.sin(k * TAU) * 0.5 + 0.5; fillPoly(p, [[-7, 0], [-3, -4.6], [4, -3.6], [10, 0], [4, 3.6], [-3, 4.6]], (d, x, y) => { const l = Math.min(Math.abs(y - 0.18 * (x - 10)), Math.abs(y + 0.18 * (x - 10)), Math.abs(x + 1)); return d < 0.9 || l < 0.45 ? C[0] : x < -1 ? C[3] : Math.abs(y) < 0.18 * Math.abs(x - 10) ? (g > 0.5 ? WHITE : C[2]) : y < 0 ? C[2] : C[1]; });
    p.blend(1, -1.8, C[4], 1);
  },
  // 물방울 음표
  dropnote(p, C, k) {
    const s = 1 + 0.08 * Math.sin(k * TAU); p.each(-7, -6, 4, 6, (x, y, sx, sy) => { const v = (y + 1) / (4.4 * s), u = (x + 2) / (3.8 * s), h = v < 0 ? 1 - Math.min(1, -v) ** 1.2 : Math.sqrt(Math.max(0, 1 - v * v)); if (Math.abs(v) > 1 || Math.abs(u) > h) return; const e = Math.max(Math.abs(u) / h, Math.abs(v)); p.blendPx(sx, sy, e > 0.8 ? C[0] : u < -0.1 && v > -0.2 && v < 0.35 ? WHITE : e > 0.5 ? C[1] : C[2], e > 0.8 ? 1 : 0.92); });
    p.rect(1.2, -11, 1.2, 11, C[2]); p.line(2, -11, 5.4, -7.6, C[2]); p.line(5.4, -7.6, 4.8, -4.6, C[1]); p.line(2, -9.6, 4.8, -6.6, C[1]); for (let i = 0; i < 2; i++) { const u = (k + i / 2) % 1; disc(p, -5 - i * 3, 2 - 8 * u, 0.9, () => [C[4], 1 - u]); }
  },
  // 해파리 갓: 비치는 갓과 하늘거리는 다리
  jelly(p, C, k) {
    const b = 1 + 0.07 * Math.sin(k * TAU); for (let i = 0; i < 6; i++) { let x0 = -10 + i * 4, y0 = 1; for (let j = 1; j <= 9; j++) { const x = -10 + i * 4 + Math.sin(k * TAU + j * 0.7 + i) * 0.24 * j, y = 1 + j * 1.7; p.line(x0, y0, x, y, i % 2 ? C[3] : C[2], 0.75 * (1 - j / 11)); x0 = x; y0 = y; } }
    p.each(-16, -17, 16, 4, (x, y, sx, sy) => { const v = (y - 1) / (15 / b), u = x / (14 * b), wav = 0.08 * Math.sin(x * 1.1 + k * TAU); if (v > 0.06 + wav) return; const e = Math.hypot(u, v); if (e > 1) return; p.blendPx(sx, sy, e > 0.9 ? C[2] : v > -0.1 ? C[3] : u < -0.2 && e > 0.55 && e < 0.72 ? WHITE : C[1], e > 0.9 ? 1 : v > -0.1 ? 0.9 : 0.42 + 0.3 * e); });
    for (const [x, y] of [[-5, -6], [4, -8], [7, -3], [-1, -11]]) disc(p, x, y, 1.3, () => [C[4], 0.8]);
  },
  // 검은 삼지창
  trident(p, C, k) {
    tail(p, -4, 14, 2.2, C[3], C[4], k, 0.5);
    solid(p, [[-12, -0.9], [3, -0.9], [3, 0.9], [-12, 0.9]], C[0], C[1], C[1], 0.4); p.line(-10, -0.8, 2, -0.8, C[2]);
    solid(p, [[2, -1.3], [11, 0], [2, 1.3]], C[3], C[1], C[2], 0.6); for (const z of [-1, 1]) solid(p, [[1, 0], [1, z * 4.6], [9.5, z * 3.8], [3, z * 2.8], [3.2, 0]], C[3], C[1], C[2], 0.6);
    spark(p, 10, 0, 2.5, C[4], 0.5 + 0.5 * Math.sin(k * TAU));
  },
  // 유령 닻
  anchor(p, C, k) {
    const a = 0.75 + 0.15 * Math.sin(k * TAU); ring(p, 0, -9.5, 2.3, 1.4, C[2], a); p.rect(-0.9, -7, 1.8, 15, C[2], a); p.rect(-4.5, -5, 9, 1.6, C[1], a);
    p.each(-10, -1, 10, 10, (x, y, sx, sy) => { const d = Math.hypot(x, y - 0); if (y > 1.5 && Math.abs(d - 8) < 1.3 * (0.5 + y / 8)) p.blendPx(sx, sy, d < 7.6 ? C[2] : C[1], a); }); for (const z of [-1, 1]) fillPoly(p, [[z * 9.6, -1.6], [z * 10.4, 3.4], [z * 5.6, 2]], () => [C[2], a]);
  },
  // 초승달 별탄
  moonshot(p, C, k) { tail(p, 0, 20, 3, C[1], C[2], k, 0.5); crescent(p, 0, 0, 6.4, 0.3 + Math.sin(k * TAU) * 0.12 + Math.PI, C); spark(p, 3.4, 0, 2.4, C[4], 0.55 + 0.45 * Math.sin(k * TAU)); for (let i = 0; i < 3; i++) { const u = (k + i / 3) % 1; p.blend(-6 - 12 * u, Math.sin(i * 2.6) * 3, C[2], 0.9 * (1 - u)); } },
  // 흰 깃
  feather(p, C, k) {
    tail(p, -4, 12, 1.8, C[1], C[2], k, 0.4);
    const n = 8, b = Math.sin(k * TAU) * 0.5, up = P(n + 1, (i) => [-9 + (19 * i) / n, -3.4 * Math.sin(Math.PI * (i / n) ** 1.25) + b * (1 - i / n)]), dn = P(n + 1, (i) => { const u = 1 - i / n; return [-9 + 19 * u, 2.4 * Math.sin(Math.PI * u ** 1.25) + b * (1 - u)]; });
    fillPoly(p, [...up, ...dn], (d, x, y) => { const barb = Math.abs(((x + Math.abs(y) * 1.2 + 20) / 2.6) % 1 - 0.5) > 0.42; return d < 0.55 ? C[1] : barb ? C[1] : y < 0 ? WHITE : C[2]; }); p.line(-12, b, 9, 0, C[0], 0.8);
  },
  // 샛별: 길쭉한 네 갈래 별
  daystar(p, C, k) { const q = 1 + 0.12 * Math.sin(k * TAU); const pts = P(8, (i) => { const r = i % 2 ? 2 : (i % 4 ? 7 : 11) * q, a = (i * TAU) / 8; return [Math.sin(a) * r, -Math.cos(a) * r]; }); solid(p, pts, C[1], C[2], WHITE, 0.6); ring(p, 0, 0, 5.4, 0.8, C[3], 0.6); disc(p, 0, 0, 1.8, () => WHITE); },
  // 붉은 술이 달린 엽전
  tasselcoin(p, C, k) {
    const w = 0.72 + 0.28 * Math.cos(k * TAU); p.each(-8, -8, 8, 8, (x, y, sx, sy) => { const u = x / w, d = Math.hypot(u, y), m = Math.max(Math.abs(u), Math.abs(y)); if (d > 6.2 || m < 1.8) return; p.blendPx(sx, sy, d > 5.4 ? C[0] : d > 4.6 ? C[2] : m < 2.6 ? C[0] : Math.abs(u + y + 6 - 14 * k) < 1.4 ? WHITE : C[1], 1); });
    const s = Math.sin(k * TAU); disc(p, 0, 7, 1.2, () => C[4]); for (let i = -1; i <= 1; i += 0.5) p.line(i, 7.6, i * 1.4 + s, 13, i % 1 ? C[4] : C[3]);
  },
  // 오방색 띠 고리
  fivecord(p, C, k) { const F = ["#2a6ae0", "#e8303a", "#ffd23a", "#ffffff", "#20304a"]; ring(p, 0, 0, 6.6, 3.6, "#0a1410", 0.8); ring(p, 0, 0, 6.6, 2.6, (a) => F[Math.floor((((a / TAU + 2 + k / 5) % 1) * 5))]); disc(p, 0, 0, 2.8, (d) => d < 0.5 ? WHITE : d < 0.8 ? C[2] : C[1]); },
  // 표본 꼬리표가 달린 씨앗
  tagseed(p, C, k) {
    tail(p, -2, 13, 2, C[1], C[2], k, 0.4); const s = Math.sin(k * TAU); p.line(-3, 0, -9, 3 + s, "#fff8e0", 0.9);
    solid(p, rot([[-4, -2.6], [2, -2.6], [4, 0], [2, 2.6], [-4, 2.6]], -0.35 + s * 0.12, -11, 4 + s), "#8a6a3a", C[3], C[4], 0.7); p.line(-13.4, 3.4 + s, -10, 2.4 + s, "#8a6a3a"); p.line(-13, 5.2 + s, -10.4, 4.4 + s, "#8a6a3a", 0.8);
    leaf(p, 2, 0, 11, 3.6, 0, C); p.line(-3, 0, -5, -3, C[2]); p.blend(3, -1.4, WHITE, 1);
  },
  // 유리 화분(유리병 속의 꽃): 오른쪽을 겨눈다
  glasspot(p, C, k) {
    const s = Math.sin(k * TAU); solid(p, [[-12, -5], [-7, -6], [-7, 6], [-12, 5]], "#5a3018", "#b0683a", "#e0a070", 0.8); p.line(-7, 0, 5, s * 0.6, C[0]); leaf(p, -2, -2.4, 7, 2, -0.5, C); leaf(p, -1, 2.6, 7, 2, 0.5, C);
    for (let i = 0; i < 5; i++) { const a = (i * TAU) / 5 + k * TAU / 5; disc(p, 6 + Math.cos(a) * 2.5, s * 0.6 + Math.sin(a) * 2.5, 1.9, (d) => d > 0.7 ? C[3] : C[4]); } disc(p, 6, s * 0.6, 1.6, (d) => d < 0.6 ? WHITE : "#ffd23a");
    p.each(-8, -8, 14, 8, (x, y, sx, sy) => { const e = x < 5 ? Math.abs(y) / 7 : Math.hypot((x - 5) / 8, y / 7); if (e > 1 || x < -7) return; p.blendPx(sx, sy, e > 0.88 ? "#e8fff4" : "#c8fff0", e > 0.88 ? 0.85 : y < -3.5 && y > -5 ? 0.6 : 0.1); });
  },
  // 잎 화살 / 잎사귀
  leafarrow(p, C, k) { tail(p, -8, 14, 1.8, C[1], C[2], k, 0.4); p.line(-15, 0, 6, 0, C[3]); p.line(-15, 0.6, 6, 0.6, C[0]); leaf(p, 8, 0, 11, 3, 0, C); for (const x of [-14, -10.5]) { leaf(p, x, -1.8, 5.5, 1.4, 2.7, C); leaf(p, x, 1.8, 5.5, 1.4, -2.7, C); } spark(p, 13, 0, 2, C[4], 0.5 + 0.5 * Math.sin(k * TAU)); },
  leaf(p, C, k) { leaf(p, 0, 0, 13, 3.8 * (0.5 + 0.5 * Math.abs(Math.cos(k * Math.PI))), 0, C); },
  leafbolt(p, C, k) { tail(p, 8, 34, 4.6, C[1], C[2], k, 0.75); fillPoly(p, [[2, -4], [14, 0], [2, 4], [5, 0]], (d) => d < 0.8 ? C[1] : WHITE); for (let i = 0; i < 6; i++) { const u = (k + i / 6) % 1; leaf(p, 4 - 26 * u, (i % 2 ? 1 : -1) * (2.4 + 2.4 * u), 6 * (1 - u * 0.5), 1.7 * (1 - u * 0.5), Math.PI + (i % 2 ? -0.6 : 0.6), C); } },
  // 눈 결정
  snowflake(p, C, k) { tail(p, 0, 15, 2.4, C[1], C[2], k, 0.35); flake(p, 0, 0, 7.6, (k * TAU) / 6, C); },
  // 결정 창
  crystalspear(p, C, k) {
    tail(p, -14, 26, 2.4, C[3], C[4], k, 0.5); solid(p, [[-26, -1], [8, -1.2], [8, 1.2], [-26, 1]], C[0], C[1], C[2], 0.5); fillPoly(p, [[4, 0], [9, -4.6], [26, 0], [9, 4.6]], (d, x, y) => d < 0.7 ? C[0] : Math.abs(y) < 0.7 ? WHITE : y < 0 ? C[2] : x < 11 ? C[3] : C[1]);
    for (const z of [-1, 1]) fillPoly(p, [[2, 0], [7, z * 7], [6, z * 1.6]], (d) => d < 0.5 ? C[0] : C[2]); flake(p, -2, 0, 4.2, (k * TAU) / 6, C); spark(p, 25, 0, 4, C[4], 0.5 + 0.5 * Math.sin(k * TAU));
  },
  // 밀랍 봉한 편지
  letter(p, C, k) {
    for (let i = 0; i < 6; i++) { const u = (k + i / 6) % 1; disc(p, -5 - 10 * u, Math.sin(i * 2.4) * 3.4, 1.4 * (1 - u) + 0.3, () => [C[2], 0.8 * (1 - u)]); }
    solid(p, [[-6.5, -4.6], [6.5, -4.6], [6.5, 4.6], [-6.5, 4.6]], C[0], C[1], WHITE, 0.8); p.line(-6, -4, 0, 0.8, C[0]); p.line(6, -4, 0, 0.8, C[0]); p.line(-6, 4, -1.6, 0.4, C[0], 0.5); p.line(6, 4, 1.6, 0.4, C[0], 0.5); disc(p, 0, 0.8, 2.2, (d, x, y) => d > 0.8 ? "#8a1420" : y < -0.3 && x < 0.2 ? C[4] : C[3]);
  },
  // 등불이 든 얼음 결정. 위가 위
  lampcrystal(p, C, k) {
    const f = 0.5 + 0.5 * Math.sin(k * TAU); for (const z of [-1, 1]) solid(p, [[z * 3, 7], [z * 5, 1], [z * 7.5, 7]], C[0], C[1], C[2], 0.7);
    fillPoly(p, [[0, -12], [5, -7], [5, 7], [-5, 7], [-5, -7]], (d, x, y) => { const g = Math.hypot(x / 3.6, (y - 0.5) / 5) - 0.15 * f; return d < 0.8 ? C[0] : g < 0.45 ? WHITE : g < 0.75 ? C[4] : g < 1 ? C[3] : x < -1.5 ? WHITE : x > 2 ? C[1] : C[2]; });
  },
  // 초승달과 리본
  moonribbon(p, C, k) { const s = Math.sin(k * TAU) * 0.7; crescent(p, 0, -1, 7, -0.5, [C[0], C[3], C[4]]); for (const z of [-1, 1]) solid(p, [[-3, 4], [-3 + z * 5.5, 1 + s * z], [-3 + z * 5, 7 + s * z]], C[0], C[1], C[2], 0.6); p.line(-3, 4.5, -5.5 + s, 10, C[1]); p.line(-3, 4.5, -0.5 + s, 10, C[1]); disc(p, -3, 4.2, 1.5, () => C[2]); spark(p, 4, -3, 2.4, WHITE, 0.5 + 0.5 * Math.sin(k * TAU)); },
  // 요정 날개 깃펜
  wingquill(p, C, k) {
    tail(p, -4, 12, 1.8, C[1], C[2], k, 0.4); const f = 0.75 + 0.25 * Math.sin(k * TAU); for (const [L, w, a] of [[13, 3.6, 2.75], [10, 2.8, -2.65]]) { const n = 8, pts = [...P(n + 1, (i) => [(L * i) / n, -w * f * Math.sin(Math.PI * (i / n) ** 1.3)]), ...P(n + 1, (i) => { const u = 1 - i / n; return [L * u, w * f * Math.sin(Math.PI * u ** 1.3)]; })]; fillPoly(p, rot(pts, a, 1, 0), (d, x) => d < 0.7 ? [C[2], 1] : [C[1], Math.abs((x + 30) / 3 % 1 - 0.5) > 0.4 ? 0.9 : 0.5]); }
    p.line(-7, 0, 7, 0, C[4]); solid(p, [[5, -1.6], [11, 0], [5, 1.6]], C[0], C[3], C[4], 0.5); spark(p, -9, -3, 2, WHITE, Math.sin(k * Math.PI));
  },
  // 방울 술과 부적 조각
  belltassel(p, C, k) { const s = Math.sin(k * TAU); disc(p, 0, -4, 3.4, (d, x, y) => d > 0.82 ? "#5a3a10" : y < -1 ? "#fff0a8" : "#e0a83a"); p.line(-2, -3, 2, -3, "#5a3a10"); for (let i = -1; i <= 1; i += 0.5) p.line(i, -1, i * 1.8 + s, 8, i % 1 ? C[1] : C[2]); solid(p, rot([[-1.4, -3], [1.4, -3], [1.4, 3], [-1.4, 3]], 0.3 + s * 0.2, 4 + s, 4), "#8a7a5a", "#fff4d8", WHITE, 0.6); p.line(3.6 + s, 3, 4.4 + s, 5, C[1]); },
  // 금빛 꽃잎
  petal(p, C, k) { const w = 3.4 * (0.4 + 0.6 * Math.abs(Math.cos(k * Math.PI))); fillPoly(p, [[-5, 0], [-2, -w], [3, -w * 0.9], [5, -1], [3.8, 0], [5, 1], [3, w * 0.9], [-2, w]], (d, x) => d < 0.6 ? C[0] : x < -1 ? C[1] : x < 2 ? C[2] : WHITE); },
};

export function draw(p, t, o) {
  p = hd(p); const put = p.blendPx.bind(p); p.blendPx = (x, y, c, a) => put(x, y, typeof c === "string" ? hex(c) : c, a);
  const C = fit(o.palette, 5), k = (t / meta.duration) % 1, f = K[o.kind];
  if (o.s !== 1) { const s = o.s, h = Object.create(p); scaled(h, p, s); return f(h, C, k); }
  f(p, C, k);
}
// 크게 그리기: 좌표를 s 배로 넓힌다 (면은 다시 계산되어 매끈하다)
function scaled(h, p, s) {
  h.each = (x0, y0, x1, y1, fn) => p.each(x0 * s, y0 * s, x1 * s, y1 * s, (x, y, a, b) => fn(x / s, y / s, a, b));
  h.line = (a, b, c, d, col, al) => { for (const o of [-0.35, 0.35]) { p.line(a * s + o, b * s, c * s + o, d * s, col, al); p.line(a * s, b * s + o, c * s, d * s + o, col, al); } };
  h.rect = (x, y, w, hh, c, a) => p.rect(x * s, y * s, w * s, hh * s, c, a);
  h.blend = (x, y, c, a) => h.each(x - 0.6, y - 0.6, x + 0.6, y + 0.6, (xx, yy, sx, sy) => { if (Math.hypot(xx - x, yy - y) < 0.55) p.blendPx(sx, sy, c, a); });
  h.blendPx = (...a) => p.blendPx(...a);
}
