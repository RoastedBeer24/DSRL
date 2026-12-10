// 부적 명중: 붉은 인(印)이 흰빛으로 번쩍 찍혔다 붉게 식으며 옅어지고, 빛나는 종이 조각 여섯이 대칭으로 흩어진다.
// 인장은 네모 테두리 안에 십자 획, 또렷한 한 칸 선. 고리 하나가 퍼진다. 조각은 2×1 작은 직사각형으로 깜빡이지 않고,
// 진짜 알파로 옅어지며 아래로 처진다. 무작위 없음.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL talisman hit", desc: "A paper talisman bursts on contact: a red seal stamps white then cools and fades, a warm ring spreads, six glowing scraps fly out symmetrically.",
  tags: ["dsrl", "impact", "one-shot"],
  size: [36, 36], origin: [18, 18], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#c9b48a", "#f4ead0", "#ffffff", "#5a3a2a", "#d8243c", "#ffd9a0"], seed: 6 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 6), k = t / meta.duration;
  if (k >= 0.95) return;
  const fade = 1 - k / 0.95;
  const s = t < 0.04 ? 5 : 4, sa = t < 0.18 ? 1 : Math.max(0, 1 - (t - 0.18) / 0.08);   // 인장 크기·알파
  const sc = t < 0.04 ? WHITE : t < 0.09 ? C[5] : C[4];
  const ring = 4 + 12 * ease.outCubic(Math.min(1, k / 0.8));
  const sd = 3 + 13 * ease.outCubic(k), drop = 10 * k * k;
  paint(p, -18, -18, 18, 18, (fx, fy) => {
    const x = Math.floor(fx), y = Math.floor(fy), ax = Math.abs(x), ay = Math.abs(y);   // 가운데 칸 (0, 0)
    if (sa > 0) {
      if ((Math.max(ax, ay) === s) || (x === 0 && ay <= s - 2) || (y === 0 && ax <= s - 2)) return [sc, sa];
    }
    for (let i = 0; i < 6; i++) {                                // 종이 조각
      const a = -Math.PI / 2 + (i * Math.PI * 2) / 6 + Math.PI / 6;
      const px = Math.round(Math.cos(a) * sd), py = Math.round(Math.sin(a) * sd + drop);
      if (k > 0.08 && (x === px || x === px + 1) && y === py) return [i % 2 ? C[2] : C[5], Math.min(1, fade * 2)];
    }
    const r = Math.hypot(fx, fy);
    if (k > 0.05 && k < 0.85 && Math.abs(r - ring) < 0.55) return [C[5], Math.min(1, 1.3 * (1 - k / 0.85))];
  });
}
