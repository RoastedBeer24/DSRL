// 별의 도서관 아스트레아 '별자리': 별이 자리를 잡는 곳에 옅은 별빛이 먼저 맺혔다가, 0.8초 째에 별이 박히며
// 네 갈래 긴 빛살과 작은 반짝이 둘레가 번쩍인 뒤 천천히 반짝이며 잦아든다. 1.3초.
import { fit, ease, WHITE, clamp, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL library star", desc: "A star settling into a constellation: a faint glimmer gathers, then at 0.8 s it pins in with long four-way rays and a ring of tiny twinkles, twinkling down.",
  tags: ["dsrl", "library", "star", "one-shot"],
  size: [96, 96], density: 2, origin: [48, 48], duration: 1.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1a08", "#8a6a1a", "#ffd24a", "#fff0b0", "#ffffff"], seed: 2 },
};

const PIN = 0.8;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  if (t < PIN) {
    // 맺힘: 옅은 빛이 점점 밝아진다
    const u = t / PIN;
    p.blend(0, 0, WHITE, 0.4 + 0.5 * u);
    p.glow(0, 0, 4 + 6 * u, C[2], 0.25 * u);
    const arm = 1 + 3 * u;
    for (let j = 1; j <= arm; j++) for (const [dx, dy] of [[j, 0], [-j, 0], [0, j], [0, -j]]) p.blend(dx, dy, C[3], (0.25 + 0.5 * u) * (1 - j / (arm + 1)));
    return;
  }
  const u = clamp((t - PIN) / (D - PIN));
  const tw = 0.75 + 0.25 * Math.sin(u * 30);                      // 반짝임
  const L = (16 * (1 - ease.outQuad(u)) + 3) * (u < 0.1 ? 1.2 : 1) * tw, l2 = L * 0.45;
  for (const [dx, dy, len] of [[1, 0, L], [-1, 0, L], [0, 1, L], [0, -1, L], [0.7, 0.7, l2], [-0.7, 0.7, l2], [0.7, -0.7, l2], [-0.7, -0.7, l2]])
    for (let j = 1; j <= len; j++) p.blend(dx * j, dy * j, j < len * 0.35 ? WHITE : j < len * 0.7 ? C[3] : C[2], (1 - j / (len + 1)) * (1 - u * 0.7));
  p.disc(0, 0, 2.2 * (1 - u) + 1, WHITE, 1 - u * 0.5);
  p.glow(0, 0, 14, C[2], 0.6 * (1 - u));
  // 둘레 반짝이: 고리 자리에서 하나씩 깜빡
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3 + 0.5, r = 6 + 6 * ease.outCubic(u), b = Math.max(0, Math.sin((u * 3 + rand(i, 3)) * Math.PI * 2)) * (1 - u);
    if (b > 0.1) p.blend(Math.cos(a) * r, Math.sin(a) * r, b > 0.6 ? WHITE : C[3], b);
  }
}
