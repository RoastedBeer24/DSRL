// 불가사리의 달군 대검: 오른쪽으로 뻗은 톱니 칼날. 검은 쇠 몸에 붉은 금이 달아오르고 날 끝은 쇳물빛. 길이 100(자루 끝 0 → 칼끝 100), 게임이 길이에 맞춰 늘인다. 반복.
import { fit, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bulgasari blade", desc: "A red-hot jagged iron greatsword pointing right: dark iron body with glowing cracks, molten serrated edge.",
  tags: ["dsrl", "dokkaebi", "sword", "loop"],
  size: [232, 80], density: 2, origin: [12, 40], duration: 0.4, loop: true, fps: 15, bg: "dark",
  options: { palette: ["#1c0a10", "#5a1420", "#ff4636", "#ffa040", "#fff4d0"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-5, -19, 109, 19, (x, y, sx, sy) => {
    if (x < 0 || x > 104) return;
    if (x < 14) {   // 자루와 코등이
      const h = x > 10.5 ? 6.5 : 2.2;
      if (Math.abs(y) < h) p.blendPx(sx, sy, Math.abs(y) > h - 0.8 ? C[2] : x > 10.5 ? C[1] : Math.floor(x / 1.5) % 2 ? C[1] : C[0], 1);
      return;
    }
    const u = (x - 14) / 90, yc = y + 11 * u ** 2.2 - 3.5 * u, tooth = ((x - 14) / 15) % 1;   // 끝으로 갈수록 위로 휜다
    const tip = clamp((1 - u) / 0.34) ** 0.7;
    const back = -(4.6 + 2 * u) * tip - (u < 0.8 ? 4.4 * tooth ** 1.7 : 0);                          // 등: 앞으로 누운 톱니
    const edge = (5.6 + 5.8 * Math.sin(Math.min(1, u * 1.08) * Math.PI * 0.86) ** 1.3) * tip;         // 날: 배가 부른 곡선
    const n = 0.5 + 0.3 * Math.sin(x * 0.34 - k * Math.PI * 2) + 0.2 * Math.sin(x * 0.83 + k * Math.PI * 2);
    if (yc < back - 3.5 || yc > edge + 3.5) return;
    if (yc < back || yc > edge) { const e = yc < back ? back - yc : yc - edge; p.blendPx(sx, sy, C[2], (1 - e / 3.5) * 0.45); return; }
    const fe = edge - yc, fb = yc - back, hot = clamp((u - 0.55) / 0.45);
    if (fe < 0.9 + hot * 1.2) p.blendPx(sx, sy, C[4], 1);
    else if (fe < 2 + hot * 2.6 + n) p.blendPx(sx, sy, C[3], 1);
    else if (fe < 3.4 + hot * 4 + n * 1.8) p.blendPx(sx, sy, C[2], 1);
    else if (fb < 0.8) p.blendPx(sx, sy, C[3], 0.9);
    else {
      // 쇠 몸: 등 쪽이 밝은 두 단, 마디마다 비스듬히 갈라진 붉은 금
      const q = (((x - 20 + yc * 1.2) / 17) % 1 + 1) % 1, crack = Math.abs(q - 0.5) * 17 - 0.35 - 0.3 * Math.sin((u * 2 - k) * Math.PI * 2);
      p.blendPx(sx, sy, crack < 0 && fb > 1.6 ? C[2] : crack < 0.9 && fb > 1.6 ? C[1] : fb < 2.6 ? C[1] : C[0], 1);
    }
  });
  // 날에서 튀는 불티
  for (let i = 0; i < 9; i++) {
    const s = (k + i * 0.37) % 1, x = 22 + (i * 31.7) % 70, y = 10.5 - 6 * ((x - 14) / 90) ** 2 + s * 7;
    p.disc(x - s * 6, y, 1.1 * (1 - s) + 0.2, s < 0.4 ? C[4] : C[3], 1 - s);
  }
}
