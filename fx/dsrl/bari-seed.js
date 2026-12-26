// 아뢰야식의 씨앗: 칸 0 은 빈 껍질, 1~6 은 차오른 씨앗이 숨 쉬듯 빛나는 반복. 흰 바탕이라 게임이 다음에 필 꽃의 빛을 입힌다.
import { clamp, hex, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL bari seed", desc: "A seed of memory: frame 0 is an empty husk, 1-6 a filled seed breathing light. White, tinted by the game.",
  tags: ["dsrl", "dokkaebi", "seed", "ui"],
  size: [36, 36], density: 2, origin: [18, 18], duration: 0.7, loop: false, fps: 10, bg: "dark", options: {},
};
export function draw(p, t) {
  p = hd(p);
  const i = Math.round(t * meta.fps), k = i ? (i - 1) / 6 : 0, b = 0.5 + 0.5 * Math.sin(k * Math.PI * 2);
  // 물방울꼴 씨앗: 위가 뾰족하다
  p.each(-8, -8, 8, 8, (x, y, sx, sy) => {
    const yy = y + 0.6, w = yy < 0 ? 2.7 * Math.sqrt(Math.max(0, 1 - (yy / 4.6) ** 2)) * (1 + yy / 7) : 2.7 * Math.sqrt(Math.max(0, 1 - (yy / 3.1) ** 2)), e = Math.abs(x) - w;
    if (!i) { if (yy > -4.6 && yy < 3.1 && e < 0) p.blendPx(sx, sy, e > -0.9 ? hex("#d8d0e4") : hex("#4a4460"), e > -0.9 ? 0.75 : 0.4); return; }
    if (yy > -4.6 && yy < 3.1 && e < 0) p.blendPx(sx, sy, e > -0.7 ? hex("#9a94a8") : Math.hypot(x + 0.6, yy + 0.4) < 1.1 + 0.5 * b ? WHITE : hex("#e4e0ec"), 1);
    else { const d = Math.hypot(x, yy * 0.8); if (d < 7) p.blendPx(sx, sy, WHITE, clamp(1 - d / 7) ** 1.5 * (0.4 + 0.4 * b)); }
  });
  if (i) for (const [dx, dy] of [[1, 0], [0, 1]]) for (let s = -1; s <= 1; s += 2) for (let j = 3; j < 4.5 + 2.4 * b; j += 0.5) p.blend(dx * s * j, dy * s * j - 0.6, WHITE, (1 - (j - 3) / 4) * 0.8);
}
