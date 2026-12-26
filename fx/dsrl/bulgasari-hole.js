// 베어 먹힌 자리: 이빨 자국 모양으로 뜯긴 검은 구멍. 가장자리는 쇳물처럼 달아올라 일렁이고 부스러기가 소용돌이치며 빨려 든다. 반지름 44, 반복.
import { fit, clamp, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bulgasari hole", desc: "A bitten-out void: scalloped tooth-mark rim glowing like molten iron, dark swirl inside, crumbs spiralling inward.",
  tags: ["dsrl", "dokkaebi", "void", "hazard", "loop"],
  size: [208, 208], density: 2, origin: [104, 104], duration: 0.6, loop: true, fps: 15, bg: "dark",
  options: { palette: ["#0c0408", "#7a0c1c", "#ff4636", "#ff9a3a", "#fff0c8"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, T = Math.PI * 2;
  p.each(-52, -52, 52, 52, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x), u = (a / T + 1) % 1;
    // 이빨 자국 열한 개: 바깥으로 둥글게 물리고 사이가 뾰족하다
    const lobe = Math.abs(Math.sin(u * Math.PI * 11)) ** 0.55, rim = 40.2 + 4.6 * lobe, e = d - rim;
    if (e > 5) return;
    if (e > 0) { p.blendPx(sx, sy, e < 1 ? C[2] : C[1], (1 - e / 5) * (e < 1 ? 0.9 : 0.5)); return; }
    const n = 0.5 + 0.28 * Math.sin(u * T * 5 + k * T) + 0.22 * Math.sin(u * T * 8 - k * T + d * 0.12);   // 한 바퀴가 이어지는 일렁임
    if (-e < 1.3) { p.blendPx(sx, sy, C[4], 1); return; }
    if (-e < 2.8 + 1.6 * n) { p.blendPx(sx, sy, C[3], 1); return; }
    if (-e < 5 + 4 * n) { p.blendPx(sx, sy, C[2], 0.95); return; }
    // 안: 짙은 어둠과 안으로 감기는 붉은 결
    const sw = Math.sin(a * 3 + d * 0.2 + k * T), depth = clamp(d / rim);
    p.blendPx(sx, sy, C[0], 0.97);
    const g = clamp(sw * 0.9 + (n - 0.5) * 1.4 - 0.15) * depth ** 1.3;
    if (g > 0.02) p.blendPx(sx, sy, C[1], g * 0.85);
  });
  // 빨려 드는 부스러기
  for (let i = 0; i < 22; i++) {
    const s = (k + ((i * 7) % 22) / 22) % 1, r = 38 * (1 - s) ** 0.8, a = i * 2.399 + (i % 4) * 0.7 + s * 2.6, x = Math.cos(a) * r, y = Math.sin(a) * r, z = 1.7 * (1 - s) + 0.35;
    p.poly([[x - z, y], [x, y - z * 1.3], [x + z, y], [x, y + z]], i % 3 ? C[2] : C[3], clamp(s * 6) * (1 - s * 0.4));
    if (i % 3 === 0) p.disc(x, y, z * 0.45, C[4], 1 - s);
  }
}
