// 네페르 버스트 '라의 눈'이 열린다: 가는 금빛 선(감은 눈)이 하늘에 그어지고 번쩍인 뒤 눈꺼풀이 위아래로 벌어지며
// 태양 눈동자가 드러난다. 끝 칸은 neferp-eye 첫 칸과 같다. 거꾸로 돌리면 감긴다. 0.6초.
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { eye } from "./neferp-eye.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer eye of Ra opening", desc: "A thin golden line (closed eye) streaks across the sky and flashes, then the lids part to reveal the sun pupil. Last frame matches the open loop; play backwards to close.",
  tags: ["dsrl", "sun", "holy", "one-shot", "burst"],
  size: [272, 192], density: 2, origin: [136, 88], duration: 0.6, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#8a4a0a", "#ffc030", "#fff0a0", "#ff8a2a", "#16206a", "#5ae8d8"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration;
  const line = ease.outCubic(clamp(k / 0.3)), open = ease.outBack(clamp((k - 0.35) / 0.65), 1.2);
  if (k < 0.35) {
    // 감은 눈: 가운데에서 양쪽으로 그어지는 금빛 선, 끝에서 번쩍
    const L = 48 * line;
    for (let x = -L; x <= L; x += 0.5) { p.blend(x, 0, k > 0.25 ? WHITE : C[2], 1); p.blend(x, 1, C[1], 0.8); p.blend(x, -1, C[1], 0.4); }
    if (k > 0.25) p.disc(1, 0, 4 * (1 - (k - 0.25) / 0.1), WHITE, 0.9);
    return;
  }
  eye(p, 0, o, open);
}
