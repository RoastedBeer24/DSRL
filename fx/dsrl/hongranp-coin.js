// 홍란(플레이어) 기본 공격 엽전(반복): 네모 구멍 뚫린 작은 금 엽전이 빙글빙글 돈다.
// 정면일 때는 테두리 → 금빛 몸 → 밝은 결, 옆으로 서면 가는 금빛 막대가 되고 그때 흰 반짝임이 스친다.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran coin", desc: "A small gold brass coin with a square hole spinning in place: face-on shows rim, gold body and bright sheen; edge-on it becomes a thin gold bar with a white glint.",
  tags: ["dsrl", "dokkaebi", "coin", "projectile", "loop"],
  size: [24, 24], density: 2, origin: [12, 12], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a1a08", "#a86a14", "#ffc44a", "#fff0a8"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), ph = (t / meta.duration) * Math.PI * 2;
  const w = Math.max(0.16, Math.abs(Math.cos(ph)));       // 가로 폭 (돌면서 좁아진다)
  const R = 4.6, H = 1.6;                                  // 반지름, 구멍 반폭
  const glint = w < 0.4;
  p.each(-6, -6, 6, 6, (x, y, sx, sy) => {
    const xx = (x + 0.5) / w, yy = y + 0.5;
    const d = Math.hypot(xx, yy);
    if (d > R) return;
    // 네모 구멍
    if (w > 0.45 && Math.abs(xx) < H && Math.abs(yy) < H) return;
    const rim = d > R - 1.1 || (w > 0.45 && Math.max(Math.abs(xx), Math.abs(yy)) < H + 0.9);
    // 비스듬한 결: 왼쪽 위가 밝다
    const lit = clamp(0.5 - (xx * 0.5 + yy * 0.7) / (R * 1.6));
    let c = rim ? C[1] : lit > 0.62 ? C[3] : C[2];
    if (glint) c = Math.abs(yy) < 1.6 ? WHITE : C[3];
    p.blendPx(sx, sy, c, 1);
  });
  if (!glint && Math.cos(ph) > 0.9) p.blend(-2, -2, WHITE, 0.9);
}
