// 스카디: 얼음 덫 (반복 0.9초, 위에서 본 모습. 원점이 덫 가운데). 남색 쇠틀에 얼음 이빨이 달린 두 턱이 활짝 벌어져 있고,
// 가운데 발판에 얼음 결정이 박혀 있다. 이빨을 따라 서리 빛이 훑고 지나가며, 결정이 숨쉬듯 빛난다. 둘레에 짧은 사슬과 말뚝.
// 색: palette(얼음, 어두운 → 밝은), navy(쇠틀)
import { fit, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi ice trap", desc: "A hunter's ice trap seen from above: navy iron frame, two open jaws lined with ice teeth, an ice crystal on the trigger plate, a frost glint running along the teeth, a short chain and stake.",
  tags: ["dsrl", "ice", "prop", "loop"],
  size: [64, 52], density: 2, origin: [32, 26], duration: 0.9, loop: true, fps: 20, bg: "dark",
  options: {
    palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"],
    navy: ["#0c1430", "#26367a", "#4a62b8"],
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), N = fit(o.navy, 3), ph = (t / meta.duration) * TAU;
  // 사슬과 말뚝 (아래쪽으로)
  for (let i = 0; i < 4; i++) { const x = -1 + (i % 2), y = 6 + i * 1.6; p.px(x, y, i % 2 ? N[2] : N[1]); }
  p.px(0, 12, N[0]); p.px(-1, 12, N[1]); p.px(0, 11, N[2]);
  // 쇠틀: 가로로 길쭉한 고리 (두 턱이 양쪽으로 벌어진 모습)
  p.each(-15, -9, 15, 9, (x, y, sx, sy) => {
    const e = (x / 13) ** 2 + (y / 7.5) ** 2;
    if (e > 1.12 || e < 0.62) return;
    const rim = e > 0.98 || e < 0.72;
    p.blendPx(sx, sy, rim ? N[0] : (y < 0 ? N[2] : N[1]), 1);
  });
  // 얼음 이빨: 고리 안쪽으로 뾰족 (위 턱·아래 턱)
  for (let i = 0; i < 7; i++) {
    const u = (i - 3) / 3.4;
    for (const sd of [-1, 1]) {
      const x = u * 9.5, y0 = sd * Math.sqrt(Math.max(0, 1 - (x / 10.5) ** 2)) * 5.6;
      const glint = Math.cos(ph - i * 0.6 - (sd > 0 ? 0 : Math.PI)) > 0.82;
      p.px(x, y0, glint ? WHITE : C[3]);
      p.px(x, y0 - sd, glint ? C[3] : C[2]);
      if (i % 2 === 0) p.px(x, y0 - sd * 2, C[1]);
    }
  }
  // 가운데 발판과 얼음 결정
  p.each(-3, -2, 3, 2, (x, y, sx, sy) => { if (Math.abs(x) + Math.abs(y) * 1.4 < 3.4) p.blendPx(sx, sy, N[1], 1); });
  const br = 0.6 + 0.4 * Math.sin(ph);
  p.px(0, -1, C[3]); p.px(-1, 0, C[2]); p.px(1, 0, C[2]); p.px(0, 0, WHITE); p.px(0, 1, C[1]);
  p.light(0, 0, C[2], 0.35 + 0.35 * br);
  // 경첩 (양 끝)
  for (const sx of [-13, 12]) { p.px(sx, 0, N[2]); p.px(sx, -1, N[0]); p.px(sx, 1, N[0]); }
}
