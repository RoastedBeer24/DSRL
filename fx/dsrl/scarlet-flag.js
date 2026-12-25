// 스칼렛: 해적 깃발 (2.2초. 게임이 sp 로 맞춘다. 원점이 깃발 가운데). 구역 겹 '해적 깃발'과 바닥 '망자의 함대'의 시작.
// 0~0.35초 깃대가 솟으며 검은 깃발이 펼쳐지고, 바람에 물결친다(끝자락이 찢겨 너덜하다). 가운데 해골과 엇갈린 뼈.
// 0.55~1.0초 해골 눈구멍에 청록 유령불이 차오르고 1.0초에 번쩍(그 순간 해골 탄이 나간다). 1.75초부터 유령불로 흩어져 사라진다.
// 색: ghost(눈·테), bone(해골)
import { fit, ease, WHITE, clamp, noise2, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL scarlet jolly roger", desc: "A pirate flag: the pole shoots up and a black tattered flag unfurls and ripples, skull and crossbones; teal ghost fire fills the eye sockets and flashes, then the flag burns away into ghost embers.",
  tags: ["dsrl", "pirate", "flag", "one-shot"],
  size: [120, 128], density: 2, origin: [60, 64], duration: 2.2, loop: false, fps: 25, bg: "dark",
  options: {
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"],
    bone: ["#8a8070", "#e8e0d0"], cloth: ["#0a0610", "#1c1224", "#2c1c34"], seed: 5,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const G = fit(o.ghost, 5), Bn = fit(o.bone, 2), Cl = fit(o.cloth, 3), D = meta.duration;
  if (t >= D - 0.02) return;
  const rise = ease.outBack(clamp(t / 0.35)), unf = ease.outCubic(clamp((t - 0.12) / 0.35));
  const dy = (1 - rise) * 22;
  const burn = clamp((t - 1.75) / 0.42);              // 흩어짐 0 → 1
  const born = clamp(t / 0.12);
  const eye = clamp((t - 0.55) / 0.45), flash = t > 1.0 && t < 1.12;
  const PX = -16, TOP = -22 + dy, FW = 30 * unf, FH = 19;
  // 깃대
  for (let y = TOP - 2; y <= 28; y++) {
    if (burn > 0 && noise2(PX, y * 0.4, o.seed) * 0.5 + 0.5 < burn) continue;
    p.blend(PX, y, y < TOP ? G[3] : Bn[0], born);
    p.blend(PX - 1, y, Cl[2], 0.8 * born);
  }
  p.blend(PX, TOP - 3, WHITE, born);
  // 깃발 천: 기둥에서 멀수록 크게 물결친다
  const wave = (u) => Math.sin(u * 5.5 - t * 9) * 1.8 * u + Math.sin(u * 2.3 - t * 4) * 0.8 * u;
  p.each(PX, TOP - 4, PX + 32, TOP + FH + 4, (x, y, sx, sy) => {
    const u = (x - PX) / 30;
    if (u < 0 || x - PX > FW) return;
    const yy = y - TOP - wave(u);
    if (yy < 0 || yy > FH) return;
    // 찢긴 끝자락 (오른쪽 가장자리)
    const tear = u > 0.82 && noise2(yy * 0.7, 3, o.seed) * 0.5 + 0.5 < (u - 0.82) / 0.18 * 1.2;
    if (tear) return;
    if (burn > 0 && noise2(x * 0.35, y * 0.35, o.seed + 1) * 0.5 + 0.5 < burn * 1.1) return;
    const edge = yy < 1 || yy > FH - 1 || x - PX > FW - 1;
    const shade = Math.sin(u * 5.5 - t * 9) > 0.4 ? Cl[2] : Cl[1];
    p.blendPx(sx, sy, edge ? G[2] : shade, edge ? 0.8 * born : 0.94 * born);
  });
  // 해골과 엇갈린 뼈 (깃발과 함께 물결친다)
  if (unf > 0.6) {
    const cx = PX + 15, cy0 = TOP + FH / 2 - 1, w = wave(0.5), cy = cy0 + w;
    const ba = (unf - 0.6) / 0.4 * (1 - burn);
    for (const s of [-1, 1]) {
      for (let i = -6; i <= 6; i++) p.blend(cx + i, cy + 3 + s * i * 0.55, Bn[1], ba * 0.95);
      p.blend(cx - 7, cy + 3 - s * 4, Bn[1], ba); p.blend(cx + 7, cy + 3 + s * 4, Bn[1], ba);
    }
    p.each(cx - 5, cy - 6, cx + 5, cy + 4, (x, y, sx, sy) => {
      const dx = x - cx, dyy = y - cy;
      const inS = Math.hypot(dx, dyy + 1.2) < 4.2 || (Math.abs(dx) < 2.4 && dyy > 1 && dyy < 3.6);
      if (!inS) return;
      const sock = Math.hypot(Math.abs(dx) - 1.7, dyy + 0.8) < 1.15;
      if (sock) {
        const c = flash ? WHITE : eye > 0.6 ? G[3] : eye > 0 ? G[2] : Cl[0];
        p.blendPx(sx, sy, c, ba);
        if (eye > 0) p.light(x, y, G[2], 0.4 * eye * ba);
        return;
      }
      if (Math.abs(dx) < 0.6 && dyy > 1.1 && dyy < 2.1) { p.blendPx(sx, sy, Cl[0], ba); return; }
      p.blendPx(sx, sy, dyy < -2 ? WHITE : Bn[1], ba * 0.95);
    });
    // 눈에서 피어오르는 유령불
    if (eye > 0 && burn < 1) for (let i = 0; i < 4; i++) {
      const R = rng(o.seed + 3, i), per = 0.4, k = ((t + R.range(0, per)) % per) / per;
      const s = i % 2 ? 1 : -1;
      p.blend(cx + s * 1.7 + Math.sin(t * 12 + i) * 0.6, cy - 1 - k * 6, k < 0.3 ? WHITE : G[3], (1 - k) * eye * 0.9);
    }
  }
  // 흩어지는 유령불 불씨
  if (burn > 0) for (let i = 0; i < 24; i++) {
    const R = rng(o.seed + 7, i), st = R.range(0, 0.5), k = clamp((burn - st) / 0.5);
    if (k <= 0 || k >= 1) continue;
    const x = PX + R.range(0, 30) + Math.sin(k * 6 + i) * 2, y = TOP + R.range(0, FH) - k * 16;
    p.blend(x, y, k < 0.3 ? WHITE : G[3], (1 - k) * 0.9);
  }
}
