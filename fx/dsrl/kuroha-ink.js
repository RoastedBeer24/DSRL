// 쿠로하의 먹물 산탄 한 방울: 오른쪽으로 날아가는 먹 덩어리. 머리는 둥글고 검게 윤이 나며 위쪽에 보랏빛 윤기,
// 뒤로는 가늘어지며 출렁이는 먹 꼬리와, 떨어져 따라오는 작은 방울 둘. 가장자리에 붉은 기가 살짝 돈다. 반복.
import { fit, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 진짜 알파로 칠하는 도형 (p.arc·p.ellipse·p.line 은 알파가 1 보다 작으면 망점이 된다)
const TE = (p, cx, cy, rx, ry, c, a) => p.each(cx - rx - 1, cy - ry - 1, cx + rx + 1, cy + ry + 1, (x, y, sx, sy) => {
  const dx = (x - cx) / rx, dy = (y - cy) / ry; if (dx * dx + dy * dy <= 1) p.blendPx(sx, sy, c, a);
});
const TA = (p, cx, cy, r, w, a0, a1, c, a) => p.each(cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1, (x, y, sx, sy) => {
  const dx = x - cx, dy = y - cy, d = Math.hypot(dx, dy); if (d > r) return;
  let g = Math.atan2(dy, dx) - a0; g -= Math.floor(g / (Math.PI * 2)) * Math.PI * 2; if (g > a1 - a0) return;
  const u = g / (a1 - a0 || 1), ww = typeof w === "function" ? w(u) : w; if (ww <= 0 || d < r - ww) return;
  p.blendPx(sx, sy, c, typeof a === "function" ? a(u) : a);
});
const TL = (p, x0, y0, x1, y1, c, a) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 2)); for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a); };

export const meta = {
  name: "DSRL kuroha ink shot", desc: "A glob of ink flying right: a glossy black round head with a violet sheen, a wobbling tapering ink tail and two trailing droplets, a faint crimson rim. Seamless loop.",
  tags: ["dsrl", "projectile", "loop", "liquid"],
  size: [52, 28], density: 2, origin: [38, 14], duration: 0.3, loop: true, fps: 20, bg: "dark",
  // 먹, 먹 밝은 면, 보랏빛 윤기, 윤기 밝음, 붉은 테
  options: { palette: ["#07040b", "#1c1028", "#5a3a8a", "#c8a8ff", "#ff4a6a"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, w = Math.sin(k * Math.PI * 2);
  // 꼬리: 머리에서 뒤로 가늘어지며 위아래로 출렁인다
  for (let x = -12; x <= 0; x += 0.5) {
    const u = -x / 12, y = Math.sin(u * 5 - k * Math.PI * 2) * 1.2 * u, r = 2.6 * (1 - u) + 0.4;
    p.disc(x, y, r + 0.7, C[4], 0.18 * (1 - u));
    p.disc(x, y, r, C[1], 0.95 - u * 0.5);
  }
  // 떨어져 따라오는 방울
  const d1 = -15 + w * 0.8, d2 = -19 - w * 0.6;
  p.disc(d1, 1 + w * 0.5, 1.1, C[1], 0.85);
  p.blend(d1 - 0.4, 0.4 + w * 0.5, C[2], 0.8);
  p.disc(d2, -1.2, 0.7, C[1], 0.6);
  // 머리
  const sq = 1 + 0.08 * w;
  TE(p, 0, 0, 3.6 * sq, 3.2 / sq, C[4], 0.55);
  TE(p, 0, 0, 3.1 * sq, 2.8 / sq, C[0], 1);
  TE(p, -0.3, -0.3, 2.4, 2.0, C[1], 1);
  // 윤기: 위쪽 호와 흰 점
  TA(p, 0, 0, 2.2, 0.9, -2.6, -1.0, C[2], 0.95);
  p.blend(-0.6, -1.6, C[3], 1);
  p.blend(0.4, -1.8, WHITE, 0.9);
}
