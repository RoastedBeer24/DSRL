// 균열의 우로보로스 몸 뒤: 제 꼬리를 문 검은 뱀 고리. 머리는 오른쪽(각도 0)이고, 게임이 돌리고 타원으로 누른다.
import { fit, clamp, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL ouro-coil", desc: "A black serpent ring swallowing its own tail: overlapping scales, gold ridge plates, violet rim light, a glowing eye.",
  tags: ["dsrl", "boss"], size: [232, 232], origin: [116, 116], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#07030c", "#1a0d28", "#38205a", "#a060ff", "#e0c0ff", "#8a5a18", "#ffcc48", "#fff4c8"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 8), T = Math.PI * 2, R = 50;
  p.each(-58, -58, 58, 58, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = (Math.atan2(y, x) + T) % T, u = 1 - a / T, s = a * R; // u 1 머리 … 0 꼬리 끝
    // 머리: 각도 0 에서 시계 반대쪽(위쪽, a 가 큰 쪽)으로 물고 있다
    const hx = x - R, hy = y; // 머리 가운데
    const hl = (hy + 2) / 12, hw = 7 * Math.sqrt(clamp(1 - hl * hl)) * (hy > 0 ? 0.92 : 1.05), inH = Math.abs(hl) < 1 && Math.abs(hx) < hw;
    if (inH) {
      const e = hw - Math.abs(hx); let c = e < 1 ? C[3] : hx < -1 ? C[2] : C[1];
      if (Math.hypot(Math.abs(hx) - 3.8, hy - 1) < 1.3) c = C[7]; else if (Math.hypot(Math.abs(hx) - 3.8, hy - 1) < 2.2) c = C[6];
      if (Math.abs(hx) < 0.7 && hy < -1) c = C[6]; if (hy > 7 && Math.abs(hx) < 3) c = C[0];
      p.blendPx(sx, sy, c, clamp(e * 2 + 0.3)); return;
    }
    const half = 1.6 + 3.6 * clamp(a < 1 ? 1 : 1) * (0.35 + 0.65 * Math.sin(clamp(u * 1.15 + 0.05) * Math.PI * 0.62)); const d = r - R, k = Math.abs(d) / half; if (k > 1) {
      const pn = Math.round(s / 9), pd = s - pn * 9, h = d - half; if (d > 0 && h < 2.6 && Math.abs(pd + h * 0.8) < 2.2 * (1 - h / 2.8)) p.blendPx(sx, sy, pd < -0.4 ? C[6] : C[5], 0.95); return; }
    const row = Math.floor((d / half + 1) * 2.5), q = (((s + (row % 2) * 2.2) % 4.4) + 4.4) % 4.4 / 4.4, arc = Math.abs(((d / half + 1) * 2.5) % 1 - 0.5) * 2;
    let c = mix(C[1], C[2], clamp(0.75 - k * 0.4 - d / half * 0.3) * (0.35 + 0.65 * q)); if (q < 0.2 + 0.2 * arc) c = C[0];
    if (k > 0.8) c = d < 0 ? C[3] : C[2]; if (Math.abs(d) < half * 0.16 && Math.floor(s / 4.4) % 2 === 0) c = C[5];
    p.blendPx(sx, sy, c, clamp((1 - k) * half * 2 + 0.25));
  });
}
