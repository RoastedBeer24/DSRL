// 스칼렛: 닻이 꽂힌 자리의 소용돌이 (2.4초. 게임이 sp 로 맞춘다. 원점이 닻이 박힌 자리). 적 아래에 옅게 깐다.
// 0~0.35초 물결 고리가 퍼지며 나선 팔 셋이 자라고, 팔이 돌며 안쪽으로 감겨 든다(물거품 점이 팔을 탄다).
// 가운데는 진홍빛이 비치는 깊은 눈. 끝 0.4초에 안쪽으로 빨려 들며 사라진다. 색: ghost(물살), palette(가운데 진홍)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL scarlet maelstrom", desc: "A maelstrom where the anchor bit: a ripple ring spreads, three spiral current arms grow and wind inward with foam riding them around a deep crimson eye, then it all gets sucked in.",
  tags: ["dsrl", "pirate", "water", "whirlpool", "one-shot"],
  size: [168, 168], density: 2, origin: [84, 84], duration: 2.4, loop: false, fps: 25, bg: "dark",
  options: {
    ghost: ["#062030", "#0c6a7a", "#3ae0e0", "#b0fff4", "#ffffff"],
    palette: ["#1a0410", "#6a0f20", "#d8283e", "#ff8090"], seed: 6,
  },
};

export function draw(p, t, o) {
  p = hd(p);
  const G = fit(o.ghost, 5), S = fit(o.palette, 4), D = meta.duration;
  if (t >= D - 0.02) return;
  const born = ease.outCubic(clamp(t / 0.35)), end = clamp((t - (D - 0.45)) / 0.43), live = 1 - ease.inQuad(end);
  const R0 = (34 * born) * (1 - 0.7 * ease.inQuad(end));
  const spin = t * 2.6 + ease.inQuad(end) * 4;
  // 물결 고리 (처음에 퍼진다)
  if (t < 0.6) {
    const k = t / 0.6, r = 8 + 32 * ease.outCubic(k);
    p.each(-r - 2, -r - 2, r + 2, r + 2, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - r);
      if (d < 1.3) p.blendPx(sx, sy, d < 0.5 ? WHITE : G[3], (1 - d / 1.3) * (1 - k) * 0.9);
    });
  }
  // 바닥 물빛 (옅게)
  p.each(-R0, -R0, R0, R0, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) / Math.max(1, R0);
    if (d > 1) return;
    p.blendPx(sx, sy, d < 0.25 ? S[0] : G[1], (d < 0.25 ? 0.6 : 0.16 * (1 - d)) * live);
  });
  // 나선 팔 셋: 바깥에서 안쪽으로 감기며 돈다
  for (let arm = 0; arm < 3; arm++) {
    const a0 = arm * (Math.PI * 2 / 3) + spin;
    // 팔을 가로지르는 거리로 칠한다 (굵기가 가운데서 두껍고 양끝이 가늘다, 바깥쪽 가장자리가 밝다)
    const N = 140;
    for (let i = 0; i < N; i++) {
      const s = i / (N - 1);                   // 0 바깥 → 1 안쪽
      const r = R0 * (1 - s * 0.88);
      const a = a0 + s * 3.4;
      const w = 0.6 + 1.7 * Math.sin(Math.PI * s);
      const al = Math.sin(Math.PI * Math.min(1, s * 1.15)) * 0.85 * live;
      for (let j = -1; j <= 1; j++) {
        const rr = r + j * w * 0.6;
        const c = j === 1 ? (s > 0.25 && s < 0.6 ? WHITE : G[3]) : j === 0 ? G[2] : G[1];
        p.blend(Math.cos(a) * rr, Math.sin(a) * rr, c, al * (j === 1 ? 0.9 : j === 0 ? 0.75 : 0.5));
      }
    }
    // 가는 물살 (팔 사이)
    for (let i = 0; i < 70; i++) {
      const s = i / 69, r = R0 * 0.92 * (1 - s * 0.8), a = a0 + Math.PI / 3 + s * 3.0;
      p.blend(Math.cos(a) * r, Math.sin(a) * r, G[2], Math.sin(Math.PI * s) * 0.35 * live);
    }
  }
  // 물거품 점: 팔을 타고 안쪽으로 빨려 든다
  for (let i = 0; i < 14; i++) {
    const R = rng(o.seed, i), per = R.range(0.7, 1.1), u = ((t + R.range(0, per)) % per) / per;
    const r = R0 * (1 - u * 0.85), a = R.range(0, 6.3) + spin + u * 3.4;
    p.blend(Math.cos(a) * r, Math.sin(a) * r, u < 0.6 ? WHITE : G[3], Math.sin(Math.PI * u) * 0.9 * live);
  }
  // 가운데 깊은 눈: 진홍빛이 맥동한다
  const pr = 3 + 1.2 * Math.sin(t * 7);
  p.disc(0, 0, pr * born * (1 - end * 0.6), S[1], 0.75 * live);
  p.blend(0, 0, S[3], 0.9 * live);
  p.light(0, 0, S[2], 0.35 * live);
}
