// 메아리: 흰 머리카락이 바닥으로 쏟아져 퍼진다 (1.2초, 바닥에. 원점이 머리 쪽). 머리카락 그물이 펼쳐질 때 메아리 몸에서.
// 가는 흰 머리 가닥 스물 남짓이 아래로 부채꼴을 그리며 물결치듯 길게 흘러내리고, 끝으로 갈수록 옅다. 다 퍼진 뒤 스르르 사라진다.
// 색: palette(머리)
import { fit, ease, WHITE, clamp, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL meari hair spill", desc: "Twenty thin white hair strands pouring downward in a wavy fan, fading toward the tips, then dissolving.",
  tags: ["dsrl", "dokkaebi", "hair", "one-shot"],
  size: [280, 192], density: 2, origin: [140, 16], duration: 1.2, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#24202e", "#5a5a78", "#b8bcd4", "#eef0fa", "#ffffff"], seed: 4, count: 22 },
};

export function draw(p, t, o) {
  p = hd(p);
  const P = fit(o.palette, 5), k = t / meta.duration, R = new Rng(o.seed * 31);
  const grow = ease.outCubic(clamp(k / 0.55)), fade = 1 - ease.inQuad(clamp((k - 0.7) / 0.3));
  for (let i = 0; i < o.count; i++) {
    const a = Math.PI / 2 + (i / (o.count - 1) - 0.5) * 2.3 + R.range(-0.08, 0.08);
    const L = (55 + R.range(0, 30)) * grow, ph = R.range(0, 6.28), wv = R.range(1.2, 2.6);
    const c = i % 3 === 0 ? P[4] : i % 3 === 1 ? P[3] : P[2];
    let px = Math.cos(a) * 3, py = Math.sin(a) * 3;
    for (let s = 3; s <= L; s += 1) {
      const u = s / Math.max(1, L);
      const side = Math.sin(s * 0.16 + ph + t * 5) * wv * u;
      const x = Math.cos(a) * s - Math.sin(a) * side, y = Math.sin(a) * s * 0.8 + Math.cos(a) * side;
      p.blend(x, y, c, (1 - u * 0.75) * 0.85 * fade);
      px = x; py = y;
    }
  }
}
