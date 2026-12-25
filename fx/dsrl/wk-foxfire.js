// 와카모: 떠 있는 청백 여우불 (0.8초 반복). 원점이 불꽃 가운데.
// 아래가 둥근 불꽃이 위로 일렁이고, 흰 심지에서 꼬리처럼 끝이 말려 올라간다.
import { fit, WHITE, TAU, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL wakamo foxfire", desc: "A floating blue-white foxfire: a round-bottomed flame flickers upward with a curling tip and a white core.",
  tags: ["dsrl", "fire", "loop"], size: [64, 64], density: 2, origin: [32, 36], duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a3a8a", "#3a7ae0", "#7ac8ff", "#d8f0ff", "#ffffff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = t / meta.duration * TAU;
  p.glow(0, 0, 9, C[2], 0.35);
  for (let y = -12; y <= 5; y++) {
    const k = clamp((5 - y) / 17);            // 0 아래 → 1 위
    const w = y > 0 ? Math.sqrt(Math.max(0, 25 - y * y)) : 5 * (1 - k) + 0.5;
    const cx = Math.sin(ph + k * 3.2) * 2.4 * k;
    for (let x = -Math.ceil(w); x <= Math.ceil(w); x++) {
      const d = Math.abs(x) / Math.max(w, 0.5);
      if (d > 1) continue;
      const c = d < 0.35 && k < 0.6 ? WHITE : d < 0.6 ? C[3] : d < 0.85 ? C[2] : C[1];
      p.blend(Math.round(x + cx), y, c, 0.95 - 0.3 * k);
    }
  }
  // 말려 올라가는 끝
  const tx = Math.sin(ph + 3.2) * 2.4, ty = -13;
  p.blend(Math.round(tx + Math.cos(ph) * 1.5), ty - 1, C[3], 0.8);
  p.blend(Math.round(tx + Math.cos(ph) * 2.5), ty - 2, C[2], 0.6);
}
