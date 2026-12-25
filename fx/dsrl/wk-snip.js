// 와카모: 금 가위가 가지를 자르는 순간 (0.4초). 원점이 자른 자리.
// 두 날이 X 로 닫히며 번쩍이고, 자른 자리에서 가는 금빛 선이 비스듬히 그어진다.
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL wakamo snip", desc: "Two golden blades close in an X with a flash, and a thin diagonal gold cut line streaks out.",
  tags: ["dsrl", "slash", "one-shot"], size: [96, 96], density: 2, origin: [48, 48], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#6a4a10", "#b08a30", "#e8c060", "#fff0b0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 1) return;
  const c = ease.outCubic(clamp(k / 0.35)), f = clamp((k - 0.35) / 0.65), a = 1 - ease.inQuad(f);
  const open = 0.9 * (1 - c);
  for (const sd of [-1, 1]) {
    const th = Math.PI / 4 * sd + sd * open;
    for (let s = -12; s <= 12; s++) {
      const x = Math.cos(th) * s, y = Math.sin(th) * s;
      p.blend(x, y, Math.abs(s) > 9 ? C[3] : C[2], a * (k < 0.35 ? 0.9 : 1));
    }
  }
  if (k > 0.3 && k < 0.5) p.glow(0, 0, 9, C[3], 1 - Math.abs(k - 0.4) / 0.1);
  if (f > 0) {
    const L = 22 * ease.outCubic(f);
    p.line(-L, L * 0.5, L, -L * 0.5, f < 0.3 ? WHITE : C[2], a);
  }
}
