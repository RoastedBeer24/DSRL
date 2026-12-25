// 스칼렛: 화약통 (1.6초. 게임이 sp 로 맞춘다. 원점이 통이 떨어지는 자리). 구역 겹 '화약통'.
// 0~0.22초 위에서 통이 떨어져 쿵 내려앉고(먼지), 도화선 불꽃이 불티를 튀기며 타 내려간다.
// 0.8초부터 통이 붉게·하얗게 점점 빨리 깜빡이고, 1.12초에 터진다(섬광·진홍 불덩이·청록 충격 고리·나뭇조각). 그 순간 탄이 나간다.
// 색: palette(불), ghost(고리), wood(통)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 반투명 1px 선 (망점 없이)
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};

export const meta = {
  name: "DSRL scarlet powder keg", desc: "A powder keg drops in and thuds down, its fuse sparks and burns down, the keg blinks red-white faster and faster, then blows up with a flash, crimson fireballs, a teal shock ring and splinters.",
  tags: ["dsrl", "pirate", "explosion", "telegraph", "one-shot"],
  size: [144, 160], density: 2, origin: [72, 88], duration: 1.6, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#2a0810", "#8a1424", "#ff4050", "#ffa060", "#fff0c8"],
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"],
    wood: ["#3a1a10", "#7a3a1c", "#b0602a", "#c8c8d0"], seed: 8,
  },
};

const BOOM = 1.12;

export function draw(p, t, o) {
  p = hd(p);
  const F = fit(o.palette, 5), G = fit(o.ghost, 5), Wd = fit(o.wood, 4), D = meta.duration;
  if (t >= D - 0.02) return;
  if (t < BOOM) {
    // ── 통이 떨어진다
    const fall = clamp(t / 0.22), y0 = -36 * (1 - ease.inQuad(fall));
    const sq = t > 0.22 && t < 0.32 ? Math.sin((t - 0.22) / 0.1 * Math.PI) : 0;
    if (fall < 1) for (let i = 1; i <= 3; i++) lineB(p, -3 + i * 2, y0 - 8 - i * 3, -3 + i * 2, y0 - 14 - i * 4, G[2], 0.4);
    const blink = t > 0.8 && Math.sin((t - 0.8) * (25 + 60 * (t - 0.8))) > 0;
    // 통: 가운데가 불룩한 나무통 + 쇠테 둘 + 하얀 해골 표시
    p.each(-8, y0 - 9, 8, y0 + 9, (x, y, sx, sy) => {
      const yy = (y - y0) * (1 + sq * 0.2);
      if (yy < -6.5 || yy > 6.5) return;
      const hw = 4 + 1.1 * Math.cos(yy / 6.5 * Math.PI / 2) + sq * 0.8;
      if (Math.abs(x) > hw) return;
      let c = x < -hw + 1.6 ? Wd[2] : x > hw - 1.4 ? Wd[0] : Wd[1];
      if (Math.abs(Math.abs(yy) - 3.8) < 0.7) c = Wd[3];
      if (Math.abs(yy) > 5.6) c = Wd[0];
      if (blink) c = Math.abs(Math.abs(yy) - 3.8) < 0.7 ? WHITE : F[2];
      p.blendPx(sx, sy, c, 1);
    });
    if (!blink) { p.px(-1, Math.round(y0) - 1, WHITE); p.px(1, Math.round(y0) - 1, WHITE); p.px(0, Math.round(y0), Wd[3]); }
    // 내려앉을 때 먼지
    if (t > 0.2 && t < 0.6) for (let i = 0; i < 5; i++) {
      const R = rng(o.seed, i), k = (t - 0.2) / 0.4, s = i % 2 ? 1 : -1;
      p.disc(s * (5 + 9 * ease.outCubic(k) * R.range(0.6, 1.2)), 6 - 2 * k, 1.5 + 2 * k, Wd[2], 0.4 * (1 - k));
    }
    // 도화선: 통 위에서 휘어 오르고, 불꽃이 타 내려간다
    const burnK = clamp((t - 0.3) / (BOOM - 0.3));
    const fuse = (u) => [Math.sin(u * 2.6) * 2.5, y0 - 6.5 - u * 7];
    for (let i = 0; i <= 10; i++) {
      const u = i / 10;
      if (u > 1 - burnK) continue;
      const [fx, fy] = fuse(u);
      p.blend(fx, fy, Wd[0], 1);
    }
    if (t > 0.26) {
      const [sx0, sy0] = fuse(1 - burnK);
      p.blend(sx0, sy0, WHITE, 1); p.light(sx0, sy0, F[3], 0.6);
      for (let i = 0; i < 6; i++) {
        const R = rng(o.seed + 3, i, Math.floor(t * 30)), a = R.range(-Math.PI, 0), d = R.range(1, 4);
        p.blend(sx0 + Math.cos(a) * d, sy0 + Math.sin(a) * d, R.next() < 0.5 ? F[4] : F[3], 0.9);
      }
    }
    return;
  }
  // ── 폭발
  const te = t - BOOM, De = D - BOOM;
  {
    const k = clamp(te / 0.35), r = 6 + 26 * ease.outCubic(k);
    if (k < 1) p.each(-r - 2, -r - 2, r + 2, r + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - r);
      if (d < 1.6) p.blendPx(sx, sy, d < 0.6 && k < 0.5 ? WHITE : G[3], (1 - d / 1.6) * (1 - k));
    });
  }
  for (let i = 0; i < 9; i++) {
    const R = rng(o.seed + 5, i), st = R.range(0, 0.05), life = R.range(0.25, De - 0.06);
    const k = (te - st) / life;
    if (k <= 0 || k >= 1) continue;
    const a = R.range(0, Math.PI * 2), d = R.range(2, 12) * ease.outCubic(k);
    const x = Math.cos(a) * d, y = Math.sin(a) * d - 5 * k;
    const r = (3 + R.range(0, 3)) * (0.6 + 0.6 * ease.outQuad(Math.min(1, k * 2))) * (1 - 0.4 * k);
    p.disc(x, y, r, k < 0.3 ? F[3] : k < 0.65 ? F[2] : F[0], 0.95 * (1 - k * k));
    if (k < 0.6) p.disc(x - 0.6, y - 0.6, r * 0.6, k < 0.25 ? WHITE : k < 0.45 ? F[4] : F[3], 0.9 * (1 - k));
  }
  if (te < 0.08) { const k = 1 - te / 0.08; p.disc(0, 0, 12 * k + 3, WHITE, 0.95 * k); }
  for (let i = 0; i < 8; i++) {
    const R = rng(o.seed + 11, i), life = R.range(0.35, De - 0.02), k = te / life;
    if (k >= 1) continue;
    const a = -Math.PI / 2 + R.range(-1.5, 1.5), sp = R.range(45, 75);
    const x = Math.cos(a) * sp * te, y = Math.sin(a) * sp * te + 140 * te * te;
    const ang = R.range(0, 6) + te * R.range(8, 16), L = R.range(1.5, 2.5);
    lineB(p, x - Math.cos(ang) * L, y - Math.sin(ang) * L, x + Math.cos(ang) * L, y + Math.sin(ang) * L, i % 3 ? Wd[1] : Wd[3], k < 0.7 ? 1 : (1 - k) / 0.3);
  }
}
