// 엘리제(플레이어) 시간 정지 시전: 시계판이 들어서는 순간. 흰 섬광과 함께 고리가 튀어 나가 시계판 테 자리에 서고,
// 테가 12시에서부터 시계 방향으로 그어지며, 열두 시 표시가 바깥에서 차례로 날아와 박힌다(흰 꼬리).
// 마지막에 판 전체가 하얗게 '찰칵' 번쩍인 뒤 옅어진다(그 뒤는 반복 시계판 elisep-dial 이 잇는다). 0.55초.
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL elisep stop", desc: "Time stop cast: a white flash and a ring snapping out to the dial rim, the rim drawn clockwise from twelve, hour marks flying in one by one, then a white click-flash across the face.",
  tags: ["dsrl", "clock", "time", "one-shot"],
  size: [300, 300], density: 2, origin: [150, 150], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a5214", "#e0a03a", "#ffe08a", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, R = 60;
  if (k >= 0.97) return;
  const click = clamp((t - 0.4) / 0.12);                     // 마지막 번쩍임 0→1
  const fade = 1 - ease.inQuad(click);
  // 첫 섬광
  if (t < 0.08) { const f = 1 - t / 0.08; p.disc(0, 0, 5 + 6 * f, WHITE, 0.95); p.disc(0, 0, 12 * f + 4, C[3], 0.4 * f); }
  // 튀어 나가는 고리
  const u = clamp(t / 0.16);
  if (u < 1) {
    const rr = 6 + (R + 10) * ease.outExpo(u);
    p.each(-rr - 2, -rr - 2, rr + 2, rr + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - rr);
      if (d < 1.6) p.blendPx(sx, sy, u < 0.4 ? WHITE : C[3], (1 - u) * (1 - d / 1.6));
    });
  }
  // 테가 12시에서 시계 방향으로 그어진다
  const sweep = ease.outCubic(clamp((t - 0.06) / 0.26)) * Math.PI * 2;
  if (sweep > 0) {
    p.each(-R - 3, -R - 3, R + 3, R + 3, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - R);
      if (d > 1.8) return;
      let a = Math.atan2(y, x) + Math.PI / 2; if (a < 0) a += Math.PI * 2;
      if (a > sweep) return;
      const head = sweep - a < 0.35 && sweep < Math.PI * 2 - 0.01;
      p.blendPx(sx, sy, head || click > 0 && click < 0.5 ? WHITE : C[3], fade * (1 - d / 1.8 * 0.4));
    });
  }
  // 시 표시가 바깥에서 날아와 박힌다
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2 - Math.PI / 2, ca = Math.cos(a), sa = Math.sin(a);
    const s = clamp((t - 0.08 - i * 0.022) / 0.12);
    if (s <= 0) continue;
    const d = R - 7 + 30 * (1 - ease.outCubic(s)), big = i % 3 === 0, L = big ? 4 : 2.5;
    const c = s < 1 || (click > 0 && click < 0.5) ? WHITE : big ? C[4] : C[3];
    p.line(ca * (d + L), sa * (d + L), ca * (d - L), sa * (d - L), c, fade);
    if (big) p.line(ca * (d + L) - sa, sa * (d + L) + ca, ca * (d - L) - sa, sa * (d - L) + ca, c, fade * 0.8);
    if (s < 1) p.line(ca * (d + L), sa * (d + L), ca * (d + L + 8 * (1 - s)), sa * (d + L + 8 * (1 - s)), C[3], 0.6 * (1 - s));
  }
  // 찰칵: 판 전체가 하얗게
  if (click > 0 && click < 1) {
    p.disc(0, 0, R - 1, WHITE, (q) => (0.05 + 0.25 * q * q) * (1 - click));
    p.each(-R - 6, -R - 6, R + 6, R + 6, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - (R + 4 * click));
      if (d < 1.2) p.blendPx(sx, sy, WHITE, (1 - click) * (1 - d / 1.2));
    });
  }
}
