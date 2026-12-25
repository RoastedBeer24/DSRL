// 쿠로하가 그림자 순간이동으로 떠난 자리에 남는 여우불(반복): 붉은 심지에서 보랏빛으로 식는 여우불 한 송이.
// 가운데는 흰 심지, 둘레는 진홍, 끝은 보라로 갈라져 두 갈래 꼬리처럼 흔들린다. 아래에는 검은 그을음이 맴돈다.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL kuroha wisp", desc: "A crimson-violet foxfire flame, looping: a white core, crimson body, violet forked tips swaying like two tails, black soot swirling at the base.",
  tags: ["dsrl", "fire", "shadow", "loop"],
  size: [48, 64], density: 2, origin: [24, 40], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#140818", "#6a1aa0", "#c02a6a", "#ff4a6a", "#ffb0c8"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  // 불꽃 몸: 아래가 둥글고 위로 두 갈래
  p.each(-10, -16, 10, 8, (x, y, sx, sy) => {
    const v = clamp((4 - y) / 18);                     // 0 아래 ~ 1 위
    const sway = Math.sin(ph + v * 3) * 2.2 * v;
    const fork = v > 0.45 ? Math.abs(Math.abs(x - sway) - 2.6 * (v - 0.45) * 3) : Math.abs(x - sway);
    const w = v < 0.45 ? 5.2 * Math.sqrt(1 - Math.pow((v - 0.25) / 0.45, 2) * 0.6) : 2.2 * (1 - (v - 0.45) / 0.55);
    if (y > 4 + Math.sin(ph * 2 + x) * 0.5 || w <= 0) return;
    const d = fork / w;
    if (d > 1) return;
    const heat = (1 - d) * (1 - v * 0.8);
    const c = heat > 0.75 ? WHITE : heat > 0.5 ? C[4] : heat > 0.28 ? C[3] : v > 0.55 ? C[1] : C[2];
    p.blendPx(sx, sy, c, d > 0.85 ? 0.6 : 1);
  });
  // 그을음
  for (let i = 0; i < 4; i++) {
    const a = ph + i * Math.PI / 2;
    p.disc(Math.cos(a) * 6, 6 + Math.sin(a) * 1.5, 1.4, C[0], 0.7);
  }
}
