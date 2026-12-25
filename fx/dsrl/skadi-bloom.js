// 스카디: 얼음꽃 (0.55초. 원점이 화살이 꽂힌 자리). 하얀 섬광 뒤 얼음 결정 가시 여섯이 꽃잎처럼 뻗어 나오고(큰 셋·작은 셋 번갈아),
// 가시 끝에서 조각이 튀며 반투명 눈안개가 퍼졌다 사라진다. 가운데에 박힌 화살 깃이 잠깐 보인다.
// 색: palette(얼음, 어두운 → 밝은), navy(가시 테)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi ice bloom", desc: "Where an ice arrow strikes: a white flash, six crystal spikes bloom outward like petals, shards fly off the tips and a translucent snow haze spreads and fades.",
  tags: ["dsrl", "ice", "impact", "one-shot"],
  size: [112, 112], density: 2, origin: [56, 56], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"],
    navy: ["#0c1430", "#26367a"], seed: 5,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), N = fit(o.navy, 2), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  const grow = ease.outQuart(clamp(t / 0.12));
  const fade = 1 - ease.inQuad(clamp((t - 0.22) / 0.31));
  // 눈안개 (반투명)
  const hr = 4 + 16 * ease.outCubic(clamp(t / 0.4));
  p.each(-hr, -hr, hr, hr, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) / hr;
    if (d > 1) return;
    p.blendPx(sx, sy, C[3], (1 - d) * 0.35 * (1 - k));
  });
  // 결정 가시
  const R = rng(o.seed);
  const a0 = R.range(0, 1);
  for (let i = 0; i < 6; i++) {
    const a = a0 + i * Math.PI / 3, big = i % 2 === 0;
    const L = (big ? 13 : 8) * grow * (0.75 + 0.25 * fade), w = big ? 2.6 : 1.8;
    const c = Math.cos(a), s = Math.sin(a);
    p.each(-L - 2, -L - 2, L + 2, L + 2, (x, y, sx, sy) => {
      const along = x * c + y * s, side = Math.abs(-x * s + y * c);
      if (along < 0 || along > L) return;
      const hw = w * (1 - along / L) + 0.3;
      if (side > hw + 0.7) return;
      if (side > hw) { p.blendPx(sx, sy, N[1], 0.8 * fade); return; }
      p.blendPx(sx, sy, side < hw * 0.4 ? (along > L * 0.6 ? WHITE : C[3]) : C[2], fade);
    });
    p.light(c * L, s * L, C[2], 0.4 * fade);
  }
  // 가운데 섬광
  if (t < 0.1) {
    const fr = 6 * (1 - t / 0.1);
    p.each(-fr, -fr, fr, fr, (x, y, sx, sy) => { if (Math.hypot(x, y) < fr) p.blendPx(sx, sy, WHITE, 0.9); });
  }
  p.blend(0, 0, WHITE, fade); p.light(0, 0, C[3], 0.6 * fade);
  // 조각: 가시 끝에서 튀어 날아간다
  for (let i = 0; i < 10; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(26, 44), st = R.range(0.04, 0.12);
    if (t < st) continue;
    const q = ease.outCubic(clamp((t - st) / 0.35)), d = 6 + sp * q * 0.55;
    p.blend(Math.cos(a) * d, Math.sin(a) * d, q < 0.5 ? WHITE : C[2], (1 - q) * 0.95);
  }
}
