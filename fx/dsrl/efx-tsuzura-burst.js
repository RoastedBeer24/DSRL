// 츠즈라: 고치·새끼 거미가 터진다. 보랏빛 실 뭉치가 부풀어 터지며 여덟 가닥 은실이 바깥으로 풀리고,
// 작은 새끼 거미 그림자들이 사방으로 흩어지며, 금빛 티끌이 반짝인다. 0.55초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, hex, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a * (0.4 + 0.6 * i / n));
};

export const meta = {
  name: "DSRL tsuzura burst", desc: "A violet silk bundle swells and bursts: eight silver strands unravel outward, tiny spiderling silhouettes scatter in all directions, gold motes twinkle.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0a2e", "#5a2a9a", "#b47aff", "#ffd86a", "#ffffff"], silk: "#d8d4f8", seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const k = t / meta.duration, SILK = hex(o.silk);
  // 부풀어 터지는 실 뭉치
  const swell = ease.outCubic(seg(t, 0, 0.12)), pop = seg(t, 0.1, 0.35);
  if (pop < 1) {
    const r = 3 + 5 * swell + 6 * pop;
    p.disc(0, 0, r, C[1], 0.55 * (1 - pop));
    p.disc(0, 0, r * 0.6, t < 0.13 ? WHITE : C[2], 0.8 * (1 - pop));
  }
  // 풀리는 은실 여덟 가닥 (조금 휘어 나간다)
  for (let i = 0; i < 8; i++) {
    const a = i / 8 * Math.PI * 2 + rand(i, 41) * 0.3, bend = (rand(i, 42) - 0.5) * 0.6;
    const L = ease.outCubic(seg(t, 0.06, 0.3)) * (16 + rand(i, 43) * 9);
    const fade = 1 - seg(t, 0.28, 0.52);
    if (L <= 0 || fade <= 0) continue;
    const m = [Math.cos(a + bend) * L * 0.5, Math.sin(a + bend) * L * 0.5];
    const e = [Math.cos(a) * L, Math.sin(a) * L];
    bline(p, 0, 0, m[0], m[1], SILK, 0.8 * fade);
    bline(p, m[0], m[1], e[0], e[1], SILK, 0.8 * fade);
    p.blend(e[0], e[1], WHITE, 0.9 * fade);
  }
  // 새끼 거미 그림자: 몸 두 칸 + 다리 점
  for (let i = 0; i < 7; i++) {
    const a = rand(i, 51) * Math.PI * 2, d = 4 + ease.outCubic(seg(t, 0.08, 0.5)) * (14 + rand(i, 52) * 10);
    const fade = 1 - seg(t, 0.38, 0.53);
    if (fade <= 0 || t < 0.08) continue;
    const x = Math.cos(a) * d, y = Math.sin(a) * d, wig = Math.floor(t * 30 + i) % 2;
    p.blend(x, y, C[0], 0.95 * fade); p.blend(x + Math.cos(a), y + Math.sin(a), C[1], 0.95 * fade);
    p.blend(x - 1, y - 1 + wig, C[1], 0.7 * fade); p.blend(x + 1, y + 1 - wig, C[1], 0.7 * fade);
    p.blend(x + 1, y - 1 + wig, C[1], 0.7 * fade); p.blend(x - 1, y + 1 - wig, C[1], 0.7 * fade);
  }
  // 금빛 티끌
  for (let i = 0; i < 10; i++) {
    const a = rand(i, 61) * Math.PI * 2, d = ease.outCubic(k) * (8 + rand(i, 62) * 16);
    const tw = Math.sin(t * 40 + i * 2) > 0.3;
    const fade = 1 - seg(t, 0.25, 0.53);
    if (fade > 0) p.blend(Math.cos(a) * d, Math.sin(a) * d, tw ? WHITE : C[3], fade);
  }
}
