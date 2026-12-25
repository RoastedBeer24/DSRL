// 노엘의 별 마법 탄(반복): 또렷한 오각별 하나가 빙글 돌며 오른쪽으로 날아간다. 별은 흰 심지 → 금빛 몸 → 연보랏빛 테,
// 뒤로는 하늘색·보랏빛 별가루 꼬리가 반짝이며 흩어진다. 별사탕(둥근 알갱이)이 아니라 뾰족한 다섯 꼭짓점이 읽혀야 한다.
import { fit, WHITE, star, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const inPoly = (pts, x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };

export const meta = {
  name: "DSRL noel star", desc: "A sharp five-pointed magic star spinning as it flies right: white core, gold body, lilac rim, a trail of sky-blue and violet stardust twinkling behind. Seamless loop.",
  tags: ["dsrl", "projectile", "loop", "arcane"],
  size: [64, 36], density: 2, origin: [44, 18], duration: 0.4, loop: true, fps: 20, bg: "dark",
  // 테, 몸, 밝은 몸, 꼬리 하늘색, 꼬리 보라
  options: { palette: ["#8a6aff", "#ffc83a", "#fff0a0", "#7ae0ff", "#c08aff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, rot = -Math.PI / 2 + k * (Math.PI * 2 / 5) * 2;
  // 별가루 꼬리
  cycle(t, meta.duration, 9, 3, 0.4, (age, L, r) => {
    const u = age / L, x = -4 - u * 16 + r.range(-1, 1), y = r.range(-3, 3) * (0.4 + u);
    const c = r.next() < 0.5 ? C[3] : C[4];
    p.blend(x, y, u < 0.25 ? WHITE : c, 1 - u);
    if (u < 0.4 && r.next() < 0.4) { p.blend(x + 1, y, c, 0.5 * (1 - u)); p.blend(x - 1, y, c, 0.5 * (1 - u)); p.blend(x, y + 1, c, 0.5 * (1 - u)); p.blend(x, y - 1, c, 0.5 * (1 - u)); }
  });
  p.blend(-3, 0, C[2], 0.6); p.blend(-5, 0, C[3], 0.45); p.blend(-7, 0, C[4], 0.3);
  const outer = star(0, 0, 2.4, 6.2, 5, rot), mid = star(0, 0, 1.6, 4.4, 5, rot);
  p.each(-7, -7, 7, 7, (x, y, sx, sy) => {
    if (!inPoly(outer, x, y)) return;
    const d = Math.hypot(x, y);
    p.blendPx(sx, sy, d < 1.3 ? WHITE : inPoly(mid, x, y) ? (d < 2.6 ? C[2] : C[1]) : C[0], 1);
  });
}
