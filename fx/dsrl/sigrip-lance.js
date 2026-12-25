// 시그리 버스트 '발할라 돌격'의 오로라 창끝(반복): 오른쪽을 향한 커다란 창날. 흰 심지 → 하늘빛 날,
// 날 뒤로 날개 코등이가 펼쳐지고, 둘레를 오로라 불꽃(초록·청록·보라)이 너울대며 뒤로 길게 흐른다.
import { fit, WHITE, clamp, cycle, hex, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri aurora lance head", desc: "A giant aurora lance head facing right, looping: a white-hot core in a sky-blue leaf blade, a winged crossguard flaring behind it, aurora flames (green, teal, violet) rippling around and streaming far back.",
  tags: ["dsrl", "ice", "aurora", "spear", "projectile", "loop"],
  size: [168, 96], density: 2, origin: [112, 48], duration: 0.5, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], aurora: ["#5affc0", "#40e0d0", "#b080ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const AU = o.aurora.map(hex);
  // 오로라 불꽃: 창날 둘레에서 뒤로 흐르는 띠 셋
  for (let f = 0; f < 3; f++) {
    for (let x = 22; x > -56; x--) {
      const v = clamp((22 - x) / 78);
      const amp = 4 + 14 * v;
      const y = Math.sin(ph * (f % 2 ? 1 : -1) + v * 6 + f * 2.1) * amp * 0.55 + (f - 1) * (4 + 10 * v);
      const w = (1 - v) * 3 + 0.6;
      const c = AU[f];
      const a = (1 - v) ** 0.8 * 0.75;
      for (let k = -w; k <= w; k += 1) p.blend(x, y + k, Math.abs(k) < w * 0.4 ? mix(c, WHITE, 0.45) : c, a * (1 - Math.abs(k) / (w + 1)));
    }
  }
  // 날개 코등이: 위아래로 뒤로 젖힌 큰 깃 넷
  for (const sg of [-1, 1]) {
    for (let j = 0; j < 4; j++) {
      const L = 16 - j * 3, ax = -2 - j * 3, ang = sg * (2.2 + j * 0.12);
      for (let s = 0; s < L; s += 0.7) {
        const q = s / L, w = 1.8 * Math.sin(Math.PI * Math.min(1, q * 1.3));
        const x = ax + Math.cos(ang) * s, y = Math.sin(ang) * s;
        for (let k = -w; k <= w; k += 0.8) p.blend(x - Math.sin(ang) * k, y + Math.cos(ang) * k, Math.abs(k) < w * 0.4 ? WHITE : q > 0.7 ? AU[j % 3] : C[3], 0.95);
      }
    }
  }
  // 창날: 나뭇잎꼴 큰 날
  p.each(0, -11, 27, 11, (x, y, sx, sy) => {
    const u = clamp(x / 27);
    const half = 9.5 * Math.sin(Math.PI * Math.pow(u, 0.6)) + 0.2;
    const ay = Math.abs(y);
    if (ay > half) return;
    const q = ay / half;
    const pulse = 0.08 * Math.sin(ph * 2);
    const c = q < 0.3 + pulse || u > 0.9 ? WHITE : q < 0.6 ? C[3] : q < 0.86 ? C[2] : mix(C[2], AU[1], 0.5);
    p.blendPx(sx, sy, c, 1);
  });
  // 앞쪽 불티
  cycle(t, meta.duration, 10, 57, (g) => g.range(0.2, 0.35), (age, L, r) => {
    const u = age / L, a = r.range(-1.2, 1.2), d = 10 + 18 * u;
    p.blend(14 + Math.cos(a) * d * 0.6 - 30 * u, Math.sin(a) * d, u < 0.3 ? WHITE : AU[r.int(0, 2)], 0.9 * (1 - u));
  });
}
