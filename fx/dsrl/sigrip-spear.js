// 시그리 던진 창(반복): 오른쪽으로 날아가는 얼음 투창. 은빛 자루, 날개 모양 코등이(발키리 투구의 날개),
// 나뭇잎꼴 얼음 창날(가장자리는 흰 날, 속은 하늘 → 파랑), 코등이에서 오로라 띠가 너울거리며 뒤로 흐른다.
import { fit, WHITE, clamp, cycle, hex, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri thrown spear", desc: "A thrown ice javelin flying right, looping: a silver shaft, a small winged crossguard, a leaf-shaped ice blade with a white edge, and an aurora ribbon (green to violet) rippling back from the guard.",
  tags: ["dsrl", "ice", "spear", "projectile", "loop"],
  size: [120, 40], density: 2, origin: [84, 20], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], aurora: ["#5affc0", "#40e0d0", "#b080ff"], silver: ["#5a6a80", "#c8d4e4"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const AU = o.aurora.map(hex), S0 = hex(o.silver[0]), S1 = hex(o.silver[1]);
  // 오로라 띠: 코등이(x=0)에서 뒤로 두 가닥, 물결치며 가늘어진다
  for (let f = 0; f < 2; f++) {
    for (let x = -1; x > -40; x--) {
      const v = -x / 40;
      const y = Math.sin(ph * (f ? 1 : -1) + v * 7 + f * 2.2) * (1 + 3.5 * v) + (f ? 1.2 : -1.2) * v;
      const c = AU[Math.min(2, Math.floor(v * 3 + 0.5 * Math.sin(ph) + 0.5))];
      const a = (1 - v) * 0.85;
      p.blend(x, y, c, a);
      if (v < 0.6) p.blend(x, y + (f ? 1 : -1), mix(c, WHITE, 0.3), a * 0.5);
    }
  }
  // 자루: 은빛 두 줄 (윗줄 밝게)
  p.line(-34, 0, 0, 0, S1, 1);
  p.line(-34, 1, 0, 1, S0, 1);
  p.blend(-35, 0, S0, 1);
  // 날개 코등이: 위아래로 뒤로 젖힌 작은 깃 셋
  for (const sg of [-1, 1]) {
    for (let j = 0; j < 3; j++) {
      const L = 5 - j;
      p.line(-j * 1.5, sg * 1, -j * 1.5 - L * 0.7, sg * (1 + L), j === 0 ? WHITE : C[3], 1);
    }
  }
  // 창날: 나뭇잎꼴. 가장자리 흰 날, 속 하늘 → 파랑, 가운데 결
  p.each(1, -5, 20, 6, (x, y, sx, sy) => {
    const u = clamp((x - 1) / 18);
    const half = 4.2 * Math.sin(Math.PI * Math.pow(u, 0.62)) + 0.1;
    const ay = Math.abs(y - 0.5);
    if (ay > half) return;
    const q = ay / half;
    const c = q > 0.72 || u > 0.88 ? WHITE : q < 0.18 ? C[1] : q < 0.45 ? C[2] : C[3];
    p.blendPx(sx, sy, c, 1);
  });
  // 날을 스치는 빛
  const gx = 2 + ((t / meta.duration) * 22) % 22;
  if (gx < 16) p.line(gx, -2, gx + 1, 3, WHITE, 0.8);
  // 서리 가루
  cycle(t, meta.duration, 5, 41, (g) => g.range(0.2, 0.32), (age, L, r) => {
    const u = age / L;
    p.blend(-6 - 22 * u - r.range(0, 6), r.range(-5, 5), u < 0.3 ? WHITE : C[3], 0.8 * (1 - u));
  });
}
