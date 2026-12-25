// 리라가 타고 뛰어오르는 큰 거품(반복): 속은 거의 비치고, 테두리는 무지갯빛(청록 → 분홍 → 연보라)이 천천히 돌며,
// 몸이 살짝 출렁인다. 왼쪽 위에 흰 초승달 하이라이트, 오른쪽 아래에 작은 반사점. 서라운드 앰프·거품 감옥에도 쓴다.
import { fit, WHITE, TAU, clamp, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra bubble", desc: "A big soap-film bubble: nearly clear inside, an iridescent rim (cyan to pink to lilac) slowly turning, a gentle wobble, a white crescent highlight top-left and a small glint bottom-right.",
  tags: ["dsrl", "water", "loop"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 1.2, loop: true, fps: 20, bg: "dark",
  // 청록, 분홍, 연보라, 속빛
  options: { palette: ["#6af0ff", "#ff8ad2", "#b89aff", "#9ae8ff"], r: 17 },
};


export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), ph = t / meta.duration, R0 = o.r;
  const rad = (a) => R0 + 0.7 * Math.sin(3 * a + ph * TAU) + 0.4 * Math.sin(2 * a - ph * TAU * 2);
  p.each(-R0 - 3, -R0 - 3, R0 + 3, R0 + 3, (x, y, px, py) => {
    const xx = x + 0.5, yy = y + 0.5, d = Math.hypot(xx, yy), a = Math.atan2(yy, xx), r = rad(a), e = r - d;
    if (e < -0.2) return;
    // 무지갯빛 테: 각도에 따라 세 색이 돌며 섞인다
    const u = ((a / TAU + ph) % 1 + 1) % 1 * 3, i = Math.floor(u), f = u - i;
    const col = mix(C[i % 3], C[(i + 1) % 3], f);
    if (e < 1.4) { p.blendPx(px, py, e < 0.6 && Math.sin(a * 2 + ph * TAU) > 0.6 ? WHITE : col, 0.95); return; }
    if (e < 2.6) { p.blendPx(px, py, col, 0.42); return; }
    // 속: 아주 옅은 빛, 가장자리로 갈수록 조금 진하게
    p.blendPx(px, py, C[3], 0.06 + 0.1 * clamp(1 - e / (R0 * 0.7)));
  });
  // 하이라이트: 왼쪽 위 초승달 + 작은 점
  for (let a = -2.75; a < -1.55; a += 0.04) {
    const r = R0 - 4.2, x = Math.cos(a) * r, y = Math.sin(a) * r;
    p.blend(x, y, WHITE, 0.95);
    if (a > -2.5 && a < -1.8) p.blend(x * 0.92, y * 0.92, WHITE, 0.55);
  }
  p.disc(-R0 * 0.18, -R0 * 0.66, 1.2, WHITE, 0.9);
  const g = 0.6 + 0.4 * Math.sin(ph * TAU * 2);
  p.disc(R0 * 0.5, R0 * 0.52, 1.1, WHITE, 0.7 * g);
}
