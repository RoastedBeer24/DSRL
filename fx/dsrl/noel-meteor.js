// 노엘 버스트 B 의 유성(반복): 오른쪽으로 떨어지는 별똥. 머리는 흰 심지에 금빛 별 모양, 뒤로 금 → 주황 → 보라로 식는
// 긴 불꼬리가 넘실대고, 꼬리 옆으로 하늘빛 별가루가 튄다. 게임이 떨어지는 방향으로 돌려 쓴다.
import { fit, WHITE, cycle, star } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const inPoly = (pts, x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };

export const meta = {
  name: "DSRL noel meteor", desc: "A falling star flying right: a white-hot gold star head, a long flame tail cooling gold to orange to violet, sky-blue stardust flicking off the sides. Loop.",
  tags: ["dsrl", "projectile", "fire", "loop"],
  size: [112, 44], density: 2, origin: [88, 22], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#5a2a9a", "#ff6a3a", "#ffb03a", "#ffe07a", "#7ae0ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, ph = k * Math.PI * 2;
  // 꼬리
  for (let x = -40; x <= 0; x += 0.5) {
    const u = -x / 40, w = 4.6 * (1 - u) ** 0.8 + 0.3, y0 = Math.sin(u * 7 - ph) * 1.4 * u;
    for (let y = -w; y <= w; y += 0.5) {
      const v = Math.abs(y) / w, heat = (1 - u) * (1 - v * 0.7);
      const c = heat > 0.8 ? WHITE : heat > 0.55 ? C[3] : heat > 0.35 ? C[2] : heat > 0.2 ? C[1] : C[0];
      p.blend(x, y + y0, c, (1 - u * 0.8) * (1 - v * v) * 0.5);
    }
  }
  cycle(t, meta.duration, 10, 7, 0.3, (age, L, r) => {
    const u = age / L, x = -4 - u * 30, side = r.next() < 0.5 ? -1 : 1, y = side * (3 + u * r.range(3, 7));
    p.blend(x, y, u < 0.3 ? WHITE : C[4], 1 - u);
  });
  const sp = star(0, 0, 2.3, 5.4, 5, ph / 5 - Math.PI / 2);
  p.each(-7, -7, 7, 7, (x, y, sx, sy) => { if (inPoly(sp, x, y)) { const d = Math.hypot(x, y); p.blendPx(sx, sy, d < 2 ? WHITE : C[3], 1); } });
}
