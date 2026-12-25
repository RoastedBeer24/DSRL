// 홍란 판돈 큰 엽전(반복): 네모 구멍 둘레에 두 겹 테, 구멍 네 옆의 글자 자리(돋을 점), 아래로 늘어진 붉은 술.
// 엽전이 살짝 흔들리며(폭이 조금 줄었다 늘었다) 겉면에 비스듬한 빛이 훑고 지나간다. 0.8초.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL hongran big coin", desc: "A big brass coin with a square hole, looping: double rim, four raised character marks around the hole, a red tassel hanging below that sways; the coin wobbles slightly and a diagonal sheen sweeps across.",
  tags: ["dsrl", "dokkaebi", "coin", "loop"],
  size: [88, 104], density: 2, origin: [44, 44], duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#3a1a08", "#a86a14", "#ffc44a", "#fff0a8", "#e0483e", "#7a1a1a"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = (t / meta.duration) * Math.PI * 2;
  const w = 0.86 + 0.14 * Math.cos(ph), RR = 17, HS = 5;
  const sheen = -1.2 + 2.6 * ((t / meta.duration) % 1);
  // 붉은 술: 아래로 늘어져 흔들린다
  const sw = Math.sin(ph) * 1.5;
  p.each(-4, RR - 2, 4, 30, (x, y, sx, sy) => {
    const v = (y - RR + 2) / 13;
    const cx = sw * v;
    if (v < 0.25) { const kn = Math.abs(v - 0.2) < 0.08 ? 2.2 : 1.1; if (Math.abs(x + 0.5 - cx) < kn) p.blendPx(sx, sy, kn > 2 ? C[3] : C[4], 1); return; }
    const half = 1.0 + 3.4 * (v - 0.25);
    if (Math.abs(x + 0.5 - cx) < half) p.blendPx(sx, sy, ((x + 20) % 2) ? C[4] : C[5], v > 0.92 ? 0.6 : 1);
  });
  p.each(-RR - 1, -RR - 1, RR + 1, RR + 1, (x, y, sx, sy) => {
    const xx = (x + 0.5) / w, yy = y + 0.5;
    const d = Math.hypot(xx, yy);
    if (d > RR) return;
    const m = Math.max(Math.abs(xx), Math.abs(yy));
    if (m < HS) return;                                     // 구멍
    const rim = d > RR - 2 || m < HS + 1.6 || Math.abs(d - (RR - 4.2)) < 0.6;
    const lit = clamp(0.5 - (xx * 0.5 + yy * 0.7) / (RR * 1.6));
    const sh = Math.abs((xx + yy) / (RR * 1.4) - sheen);
    let c = rim ? C[1] : lit > 0.6 ? C[3] : C[2];
    if (!rim && sh < 0.07) c = WHITE; else if (!rim && sh < 0.16) c = C[3];
    if (d > RR - 0.8) c = C[0];
    p.blendPx(sx, sy, c, 1);
  });
  // 글자 자리: 구멍 위·아래·좌·우의 돋을 획
  for (const [dx, dy] of [[0, -9], [0, 9], [-9, 0], [9, 0]]) {
    for (let s = -2; s <= 2; s++) {
      const x = (dx + (dy ? s : 0)) * w, y = dy + (dx ? s : 0);
      p.blend(x, y, C[1], 0.9);
    }
    p.blend(dx * w, dy, C[3], 0.8);
  }
}
