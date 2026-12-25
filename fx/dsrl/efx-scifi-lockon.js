// 폐허 도시: 조준 고정 (광선 예고가 비칠 때 노리는 자리에, 0.85초. 게임이 sp 로 예고 시간에 맞춘다).
// 네 귀퉁이 꺾쇠가 45도 돌아간 채 바깥에서 조여 들어와 바로 서고, 가운데 십자 눈금이 켜져 깜빡인다.
// 끝에 꺾쇠가 한 번 더 조이며 하얗게 번쩍인다(그 순간 광선이 나간다). 탄과 헷갈리지 않게 가는 선만. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL scifi lockon", desc: "A target lock: four corner brackets rotated 45 degrees close in and square up, a centre crosshair blinks on, then a last snap and white flash as it fires.",
  tags: ["dsrl", "scifi", "ui", "one-shot"],
  size: [116, 116], density: 2, origin: [58, 58], duration: 0.85, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a14", "#8a1a2a", "#ff4a5a", "#ffa0a8", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const close = ease.outCubic(Math.min(1, t / 0.4));
  const snap = k > 0.86 ? ease.outCubic(Math.min(1, (k - 0.86) / 0.06)) : 0;
  const h = 20 - 11 * close - 3 * snap;                         // 꺾쇠 자리 (반 너비)
  const rot = (1 - close) * Math.PI / 4;
  const ca = Math.cos(rot), sa = Math.sin(rot);
  const T = (x, y) => [x * ca - y * sa, x * sa + y * ca];
  const fin = k > 0.86;
  const blink = Math.floor(t * 12) % 2 === 0;
  const col = fin ? WHITE : close < 1 ? C[2] : blink ? C[3] : C[2];
  const al = Math.min(1, t / 0.08) * (fin ? 1 : 0.95);
  const arm = 4 + 1.5 * (1 - close);
  for (let i = 0; i < 4; i++) {
    const sx = i & 1 ? 1 : -1, sy = i & 2 ? 1 : -1;
    const c0 = T(sx * h, sy * h), c1 = T(sx * (h - arm), sy * h), c2 = T(sx * h, sy * (h - arm));
    bline(p, c0[0], c0[1], c1[0], c1[1], col, al);
    bline(p, c0[0], c0[1], c2[0], c2[1], col, al);
  }
  // 가운데 십자 눈금: 꺾쇠가 다 조인 뒤 켜진다
  if (close > 0.9) {
    const g = fin ? WHITE : C[3], ga = fin ? 1 : blink ? 0.9 : 0.55;
    bline(p, -6, 0, -3, 0, g, ga); bline(p, 3, 0, 6, 0, g, ga);
    bline(p, 0, -6, 0, -3, g, ga); bline(p, 0, 3, 0, 6, g, ga);
    p.blend(0, 0, fin ? WHITE : C[2], ga);
  }
}
