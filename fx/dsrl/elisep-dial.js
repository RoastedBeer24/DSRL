// 엘리제(플레이어) 시간 정지 시계판: 멈춘 시간 동안 엘리제 둘레에 떠 있는 큰 시계판 (반복). 바늘은 게임이 그린다.
// 겹 테 둘(바깥 굵은 금 테, 안쪽 가는 테), 열두 자리 표시(3·6·9·12 는 두 줄 막대, 나머지는 마름모), 분 눈금 60,
// 테 안쪽을 따라 천천히 도는 톱니 고리(한 바퀴 돌 때마다 톱니 한 칸 → 이음매 없음), 판은 옅은 호박빛 유리.
// 반복 1.2초. 판이 엘리제와 기체를 가리지 않게 속은 아주 옅게.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL elisep dial", desc: "A large floating clock face for the stopped time: double gold rim, twelve hour marks, sixty minute ticks, an inner cog ring turning slowly, faint amber glass.",
  tags: ["dsrl", "clock", "time", "loop"],
  size: [264, 264], density: 2, origin: [132, 132], duration: 1.2, loop: true, fps: 12, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 1 },
};

const ring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, typeof c === "function" ? c(Math.atan2(y, x)) : c, a * (1 - (d / w) * 0.4));
});

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  const R = 60;
  const lit = (a) => (Math.cos(a + 2.36) > 0.3 ? C[3] : Math.cos(a + 2.36) > -0.4 ? C[2] : C[1]);
  // 유리 판 (아주 옅게, 테 쪽으로 조금 진하게)
  p.disc(0, 0, R - 2, C[2], (q) => 0.04 + 0.08 * q * q);
  // 바깥 테 (굵게, 빛 받는 쪽 밝게) + 안쪽 가는 테
  ring(p, R, 1.8, lit, 0.95);
  ring(p, R + 2.6, 0.7, C[1], 0.7);
  ring(p, R - 13, 0.7, C[2], 0.55);
  // 분 눈금
  for (let i = 0; i < 60; i++) {
    if (i % 5 === 0) continue;
    const a = (i / 60) * Math.PI * 2 - Math.PI / 2;
    p.blend(Math.cos(a) * (R - 3.5), Math.sin(a) * (R - 3.5), C[3], 0.7);
  }
  // 시 표시
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2 - Math.PI / 2, ca = Math.cos(a), sa = Math.sin(a);
    if (i % 3 === 0) {
      for (const off of [-1.4, 1.4]) {
        const ox = -sa * off, oy = ca * off;
        p.line(ca * (R - 4) + ox, sa * (R - 4) + oy, ca * (R - 11) + ox, sa * (R - 11) + oy, i === 0 ? WHITE : C[3], 1);
      }
      p.light(ca * (R - 7), sa * (R - 7), C[3], 0.25);
    } else {
      const cx = ca * (R - 7), cy = sa * (R - 7);
      p.each(cx - 3, cy - 3, cx + 3, cy + 3, (x, y, sx, sy) => {
        const u = (x - cx) * ca + (y - cy) * sa, v = -(x - cx) * sa + (y - cy) * ca;
        if (Math.abs(u) / 2.6 + Math.abs(v) / 1.3 > 1) return;
        p.blendPx(sx, sy, u < 0 ? C[3] : C[2], 0.95);
      });
    }
  }
  // 안쪽 톱니 고리: 24 톱니, 반복마다 한 칸 돈다
  const N = 24, rot = k * (Math.PI * 2 / N), RG = R - 19;
  p.each(-RG - 4, -RG - 4, RG + 4, RG + 4, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    let u = ((a - rot) / (Math.PI * 2)) * N; u -= Math.floor(u);
    const r = RG + (u > 0.15 && u < 0.5 ? 2.2 : 0);
    if (d > r || d < RG - 2.4) return;
    p.blendPx(sx, sy, r - d < 0.8 ? lit(a) : C[1], 0.55);
  });
  // 가운데 작은 톱니 (반대로)
  const N2 = 10, rot2 = -k * (Math.PI * 2 / N2);
  p.each(-9, -9, 9, 9, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    let u = ((a - rot2) / (Math.PI * 2)) * N2; u -= Math.floor(u);
    const r = 5.5 + (u > 0.15 && u < 0.5 ? 1.8 : 0);
    if (d > r || d < 2) return;
    p.blendPx(sx, sy, lit(a), 0.8);
  });
  void clamp;
}
