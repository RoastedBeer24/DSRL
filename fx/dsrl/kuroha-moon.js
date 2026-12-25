// 쿠로하 버스트 '흑월'의 검은 달(반복): 먹빛 원반 둘레에 진홍 테와 붉은 코로나 불꽃이 일렁이고,
// 둘레의 보랏빛 티끌과 먹 가닥이 나선을 그리며 달 속으로 빨려 든다. 가운데는 아주 어둡고 테 안쪽에 옅은 그믐 빛.
import { fit, WHITE, clamp, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL kuroha black moon", desc: "A black moon, looping: an ink-dark disc with a crimson rim and flickering red corona, violet motes and ink strands spiralling into it, a faint crescent glint inside the rim.",
  tags: ["dsrl", "shadow", "loop"],
  size: [192, 192], density: 2, origin: [96, 96], duration: 1.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#030205", "#140a1c", "#4a1a5a", "#ff2a4a", "#ffa0b8", "#b47aff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = (t / meta.duration) * Math.PI * 2, R0 = 20;
  // 빨려 드는 티끌과 먹 가닥 (나선)
  cycle(t, meta.duration, 26, 5, (g) => g.range(0.5, 1.1), (age, L, r) => {
    const u = age / L, a0 = r.range(0, 6.28), d = R0 + 2 + (r.range(14, 26)) * (1 - u) ** 1.5, a = a0 + u * 2.2;
    const x = Math.cos(a) * d, y = Math.sin(a) * d;
    const big = r.next() < 0.35;
    if (big) { for (let j = 0; j < 4; j++) { const aa = a - j * 0.08, dd = d + j * 1.2; p.blend(Math.cos(aa) * dd, Math.sin(aa) * dd, C[2], 0.8 * (1 - j / 4) * Math.sin(Math.PI * u)); } }
    p.blend(x, y, u > 0.8 ? C[3] : C[5], Math.sin(Math.PI * u));
  });
  // 코로나: 테 바깥으로 일렁이는 붉은 불꽃
  p.each(-R0 - 8, -R0 - 8, R0 + 8, R0 + 8, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    const fl = 2.5 + 1.8 * Math.sin(a * 7 + ph * 2) + 1.2 * Math.sin(a * 11 - ph * 3);
    if (d < R0 || d > R0 + fl) return;
    const v = (d - R0) / fl;
    p.blendPx(sx, sy, v < 0.35 ? C[4] : v < 0.7 ? C[3] : C[2], 1 - v * 0.6);
  });
  // 원반
  p.each(-R0, -R0, R0, R0, (x, y, sx, sy) => {
    const d = Math.hypot(x, y);
    if (d > R0) return;
    let c = C[0];
    if (d > R0 - 1.2) c = C[3];
    else if (d > R0 - 2.6) c = C[2];
    else {
      // 그믐 빛: 왼쪽 위 안쪽에 옅은 호
      const cd = Math.hypot(x + 4, y + 4);
      if (d > R0 - 5 && cd > R0 - 3 && x + y < -6) c = C[1];
    }
    p.blendPx(sx, sy, c, 1);
  });
  p.blend(-11, -12, C[4], 0.8); p.blend(-12, -10, C[3], 0.6);
}
