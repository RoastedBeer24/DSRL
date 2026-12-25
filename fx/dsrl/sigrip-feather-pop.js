// 시그리 얼음 깃털 명중(한 번): 흰 십자 반짝임이 번쩍이고, 작은 얼음 조각 여섯이 바깥으로 튀며 식는다. 0.3초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri feather hit", desc: "An ice feather striking: a white four-point glint flashes, six small ice chips burst outward and cool to blue.",
  tags: ["dsrl", "ice", "hit", "one-shot"],
  size: [56, 56], density: 2, origin: [28, 28], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration;
  if (u >= 0.95) return;
  const R = new Rng(o.seed);
  // 십자 반짝임
  const s = 1 - clamp(t / 0.14);
  if (s > 0) {
    const L = 3 + 7 * ease.outQuad(1 - s);
    p.line(-L, 0, L, 0, (v) => (Math.abs(v - 0.5) < 0.18 ? WHITE : C[3]), s);
    p.line(0, -L, 0, L, (v) => (Math.abs(v - 0.5) < 0.18 ? WHITE : C[3]), s);
    p.disc(0, 0, 1.5 + 2 * s, WHITE, s);
  }
  // 조각
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.3, 0.3), sp = R.range(9, 13);
    const k = ease.outCubic(clamp(u * 1.2)), d = 2 + sp * k;
    const x = Math.cos(a) * d, y = Math.sin(a) * d + 3 * u * u;
    const fade = 1 - clamp((u - 0.35) / 0.6);
    if (fade <= 0) continue;
    const c = u < 0.25 ? WHITE : u < 0.55 ? C[3] : C[2];
    p.blend(x, y, c, fade);
    p.blend(x - Math.cos(a), y - Math.sin(a), C[2], 0.6 * fade);
  }
}
