// 리라의 소라 마이크(반복): 백코러스로 떠다니는 작은 소라 마이크. 분홍 소라 껍데기 머리에 진주빛 손잡이,
// 머리에서 작은 음파 호가 박자마다 퍼진다.
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra conch mic", desc: "A small floating conch-shell microphone: a pink spiral shell head on a pearly handle, little sound arcs pulsing out of the head on every beat.",
  tags: ["dsrl", "music", "loop"],
  size: [48, 52], density: 2, origin: [24, 26], duration: 0.5, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#a8306a", "#ff7ab8", "#ffd0e6", "#e8e0ff", "#8af0ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, bob = Math.round(Math.sin(k * Math.PI * 2) * 0.6);
  // 손잡이 (아래로 가늘어짐)
  for (let y = 1; y <= 9; y++) { const w = y < 4 ? 1.5 : 1; for (let x = -w; x <= w; x += 0.5) p.blend(x, y + bob, Math.abs(x) < 0.6 ? C[3] : mix2(C, x), 1); }
  p.blend(0, 10 + bob, C[0], 1);
  // 조개 머리: 손잡이 끝에서 위로 펼친 부채꼴, 골이 진 줄무늬
  p.each(-7, -9, 7, 1, (x, y, px, py) => {
    const xx = x + 0.5, yy = y + 0.5 - bob, d = Math.hypot(xx, yy - 1), a = Math.atan2(xx, -(yy - 1));
    const R = 7.2 - 0.5 * Math.abs(Math.sin(a * 7.5)) ** 0.5;
    if (Math.abs(a) > 1.15 || d > R || d < 1.2) return;
    let c = d > R - 1 ? C[0] : Math.cos(a * 7.5) > 0.35 ? C[2] : C[1];
    if (Math.abs(a + 0.35) < 0.18 && d > 2.5 && d < R - 1.6) c = WHITE;
    p.blendPx(px, py, c, 1);
  });
  for (const x of [-2, -1, 1, 2]) p.blend(x, 1 + bob, C[0], 1);
  // 음파 호: 박자 처음에 퍼진다
  const q = clamp(k / 0.6);
  if (q < 1) for (let a = -2.4; a < -0.7; a += 0.08) { const r = 8 + 5 * q; p.blend(Math.cos(a) * r, -2 + bob + Math.sin(a) * r, q < 0.25 ? WHITE : C[4], 1 - q); }
}
const mix2 = (C, x) => (x < 0 ? C[3] : C[0]);
