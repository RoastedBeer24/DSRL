// 가라카사 소녀: 우산을 털어 빗방울을 날릴 때 (우산 자리). 오른쪽을 본다(게임이 우산이 가리키는 쪽으로 돌린다).
// 우산 끝이 그리는 물의 호가 앞쪽으로 휙 퍼지며 얇아지고, 그 호에서 물보라 줄기가 가늘게 튀어 나가며 떨어진다.
// 둥근 알갱이는 쓰지 않는다(빗방울 탄과 헷갈리지 않게). 0.42초. 색은 팔레트(어두운 → 밝은). 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL youkai rain flick", desc: "An umbrella shaken forward: a thin arc of water sweeps out and thins, fine spray streaks fly off it and fall away.",
  tags: ["dsrl", "water", "one-shot"],
  size: [104, 104], density: 2, origin: [20, 52], duration: 0.42, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1a3a", "#2a5ab0", "#5aa8ff", "#b8e4ff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 물의 호: 반지름이 빠르게 커지며 가늘어진다. 가운데가 두껍고 끝이 가늘다
  const u = Math.min(1, t / 0.3), r = 6 + 12 * ease.outCubic(u), SP = 0.75;
  const fade = k < 0.3 ? 1 : Math.max(0, 1 - (k - 0.3) / 0.45);
  if (fade > 0) {
    p.each(-2, -26, 30, 26, (x, y, sx, sy) => {
      const d = Math.hypot(x, y), a = Math.atan2(y, x);
      if (Math.abs(a) > SP) return;
      const s = Math.abs(a) / SP;
      const th = (2.6 - 1.4 * u) * (1 - s * s) + 0.4;
      const e = r - d;
      if (e < -0.5 || e > th) return;
      const c = e < 0.7 ? (u < 0.35 ? WHITE : C[3]) : e < 1.5 ? C[3] : C[2];
      p.blendPx(sx, sy, c, fade * (1 - 0.6 * s) * (e < 0.7 ? 1 : 0.85));
    });
  }
  // 물보라 줄기: 호에서 앞으로 튀어 감속하며 아래로 처진다. 속도만큼 늘어난 가는 선
  for (let i = 0; i < 11; i++) {
    const a = R.range(-0.75, 0.75), v = R.range(150, 230), life = R.range(0.5, 0.9), st = R.range(0.02, 0.12);
    const s = Math.min(1, Math.max(0, (k - st) / life));
    if (s <= 0 || s >= 1) continue;
    const tt = s * life * D, drag = 6;
    const f = (1 - Math.exp(-drag * tt)) / drag;
    const vx = Math.cos(a) * v, vy = Math.sin(a) * v;
    const x = 9 * Math.cos(a) + vx * f, y = 9 * Math.sin(a) + vy * f + 40 * tt * tt;
    const sv = Math.exp(-drag * tt), len = 1 + 5 * sv;
    const nx = vx * sv, ny = vy * sv + 80 * tt, nl = Math.hypot(nx, ny) || 1;
    for (let j = 0; j <= len; j++) {
      const q = j / (len + 1);
      p.blend(x - nx / nl * j, y - ny / nl * j, j === 0 ? (s < 0.3 ? WHITE : C[3]) : C[2], (1 - s) * (1 - q));
    }
  }
}
