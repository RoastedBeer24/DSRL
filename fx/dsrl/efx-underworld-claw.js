// 저승 등불 거리: 나찰의 손톱 (붉은 손톱 자국이 맺힐 때, 보스에서). 오른쪽을 본다(게임이 조준 방향으로 돌린다).
// 부채꼴로 벌어진 세 줄 손톱 자국이 뒤에서 앞으로 확 그어지고(하얀 날 → 붉은 몸), 잠시 붉게 남았다가
// 핏빛 안개로 번지며 사라진다. 탄이 맺혀 날아가는 0.5초와 같은 길이.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL underworld claw", desc: "Rakshasa claws facing right: three fanned claw marks rip forward white-hot, linger red, then bleed out into a crimson haze.",
  tags: ["dsrl", "slash", "claw", "one-shot"],
  size: [128, 96], density: 2, origin: [12, 48], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0610", "#8a1a30", "#ff4a5a", "#ffb0b8", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const fade = 1 - ease.inQuad(clamp((t - 0.18) / 0.34));
  for (let i = 0; i < 3; i++) {
    const a = (i - 1) * 0.28, st = i * 0.025 + R.range(0, 0.015);
    const draw = ease.outCubic(clamp((t - st) / 0.09));
    if (draw <= 0) continue;
    const L = 42 + R.range(-3, 3), x0 = 8, bow = (i - 1) * 3 + 2;   // 살짝 휜 자국
    const end = L * draw, n = Math.ceil(end * 1.6);
    for (let j = 0; j <= n; j++) {
      const s = j / n * draw, d = x0 + L * s;
      const thick = Math.sin(Math.PI * s) * 1.8 + 0.4;                 // 가운데 굵고 양끝 뾰족
      const off = bow * Math.sin(Math.PI * s);
      const cx = Math.cos(a) * d - Math.sin(a) * off, cy = Math.sin(a) * d + Math.cos(a) * off;
      const tipAge = draw - s;                                         // 그은 지 얼마 안 된 곳일수록 하양
      for (let w = -thick; w <= thick; w += 0.5) {
        const e = Math.abs(w) / (thick + 0.01);
        const c = e < 0.4 && (tipAge < 0.25 || t < 0.12) ? WHITE : e < 0.55 ? C[3] : C[2];
        p.blend(cx - Math.sin(a) * w, cy + Math.cos(a) * w, c, fade * (1 - e * 0.6));
      }
      if (j % 4 === 0) p.light(cx, cy, C[2], 0.2 * fade);
    }
  }
  // 핏빛 안개: 자국을 따라 번지며 옅어진다
  const m = clamp((t - 0.15) / 0.38);
  if (m > 0 && m < 1) for (let i = 0; i < 6; i++) {
    const d = 14 + i * 6, y = R.range(-6, 6);
    p.disc(d, y + (y > 0 ? 3 : -3) * m, 2 + 4 * m, C[2], (q) => 0.16 * Math.sin(Math.PI * m) * (1 - q));
  }
}
