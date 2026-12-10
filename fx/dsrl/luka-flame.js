// 루카 새끼 용의 불꽃: 작은 용이 뱉는 길쭉한 불덩이. 오른쪽이 진행 방향. 흰 머리 → 노랑 → 주황,
// 꼬리는 두 갈래로 일렁이며 진짜 알파로 옅어진다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL luka flame", desc: "A small elongated dragon-fire bolt: white-yellow head, orange body, a forked flickering tail.",
  tags: ["dsrl", "projectile", "fire", "loop"],
  size: [18, 9], origin: [12, 4], duration: 0.25, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#6a1a04", "#e0501a", "#ffa030", "#fff0a0", "#ffffff"], seed: 1 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2, pulse = 0.5 - 0.5 * Math.cos(ph);
  paint(p, -12, -4.5, 6, 4.5, (x, y) => {
    // 머리: 앞이 둥근 물방울
    const hx = Math.max(0, x - 0.5), d = Math.hypot(hx / 1.3, y);
    if (x >= -1 && d <= 3.0) return [d < 1.0 + 0.4 * pulse ? WHITE : d < 2.0 ? C[3] : C[2], 1];
    if (x > -1) return;
    const q = Math.min(1, -(x + 1) / 11);
    // 두 갈래 꼬리: 위아래 줄기가 엇갈려 흔들린다
    const sp = 1.4 * q;
    const a = Math.abs(y - sp - Math.sin(ph + q * 6) * 0.7 * q);
    const b = Math.abs(y + sp - Math.sin(ph + 2 + q * 6) * 0.7 * q);
    const h = 2.6 * (1 - q) + 0.4;
    const v = Math.min(a, b) / h;
    if (v > 1) return;
    const c = q < 0.25 ? C[3] : v < 0.5 && q < 0.6 ? C[2] : C[1];
    return [c, Math.min(1, (1 - q) * 1.6)];
  });
}
