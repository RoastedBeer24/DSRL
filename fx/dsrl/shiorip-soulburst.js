// 시오리 혼꽃(한 번): 베인 적·낫 일섬 자리에서 혼이 터져 나온다. 흰 섬광 뒤 푸른 꽃잎 여섯 장이
// 피안화처럼 바깥으로 휘어 피고(끝이 말려 올라간다), 꽃술 같은 붉은 실이 가늘게 뻗었다 사라진다.
// 꽃잎이 흩어지며 혼 조각이 위로 흔들리며 날아오른다. 0.5초.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL shiori soul bloom", desc: "A soul bursting out like a spider lily: a white flash, six blue flame petals curling outward, thin crimson stamens flicking out, then the petals scatter into rising soul flecks.",
  tags: ["dsrl", "ghost", "soul", "burst", "flower", "one-shot"],
  size: [112, 120], density: 2, origin: [56, 64], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], red: "#ff4a6a", seed: 8 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t / D >= 0.97) return;
  const R = new Rng(o.seed);
  const f = 1 - clamp(t / 0.08);
  if (f > 0) p.disc(0, 0, 2 + 5 * f, WHITE, f);
  // 꽃잎: 가운데에서 휘어 뻗는 불꽃 혀. 길이는 빠르게 자랐다가 끝에서 풀린다
  const grow = ease.outExpo(clamp(t / 0.16)), die = clamp((t - 0.18) / 0.28);
  const L = 17 * grow;
  for (let i = 0; i < 6; i++) {
    const a0 = (i / 6) * Math.PI * 2 - Math.PI / 2 + 0.25, curl = 0.9;
    const segs = 18;
    for (let j = 0; j <= segs; j++) {
      const v = j / segs;
      if (v > 1 - die * 0.9) continue;                         // 끝에서부터 풀린다
      const a = a0 + curl * v * v, d = L * v;
      const x = Math.cos(a) * d, y = Math.sin(a) * d - 2 * die * v;
      const w = 2.2 * Math.sin(Math.PI * Math.min(1, v * 1.25)) * (1 - die * 0.5);
      const hot = (1 - v) * (1 - die);
      const c = hot > 0.6 ? WHITE : hot > 0.32 ? C[3] : C[2];
      p.disc(x, y, Math.max(0.5, w), c, (1 - die * 0.8));
      if (w > 1.2) p.blend(x, y, C[1], 0.3);
    }
    // 꽃술: 꽃잎 사이로 붉은 실
    const sa = a0 + Math.PI / 6, sl = 12 * ease.outCubic(clamp((t - 0.05) / 0.12)) * (1 - die);
    if (sl > 1) {
      for (let j = 0; j < sl; j++) {
        const a = sa + 0.4 * (j / 14) ** 2;
        p.blend(Math.cos(a) * j, Math.sin(a) * j, j > sl - 1.5 ? WHITE : hex(o.red), 0.85 * (1 - die));
      }
    }
  }
  // 날아오르는 혼 조각
  for (let i = 0; i < 9; i++) {
    const a = R.range(0, Math.PI * 2), d0 = R.range(6, 14), st = 0.15 + R.range(0, 0.12), ph = R.range(0, 6);
    const s = clamp((t - st) / 0.3);
    if (s <= 0 || s >= 1) continue;
    const x = Math.cos(a) * d0 + Math.sin(ph + s * 8) * 1.6, y = Math.sin(a) * d0 * 0.7 - 16 * ease.outQuad(s);
    p.blend(x, y, s < 0.4 ? WHITE : C[3], 1 - s);
    p.blend(x, y + 1, C[2], 0.6 * (1 - s));
  }
}
