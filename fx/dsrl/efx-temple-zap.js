// 가라앉은 신전: 해파리 촉수의 전기 (촉수가 휩쓰는 순간, 해파리 몸에서). 하얀 번쩍임과 함께
// 가지 친 번개 촉수 여섯 갈래가 사방으로 뻗어 두 프레임마다 모양을 바꾸며 떨다가 끝에서부터 사그라든다.
import { fit, ease, WHITE, Rng, rng, clamp, bolt } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL temple zap", desc: "A jellyfish discharge: a white snap, six branching tentacle bolts crackling outward and re-forming every two frames, dying back from the tips.",
  tags: ["dsrl", "electric", "jellyfish", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.45, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0a30", "#5a2aa0", "#b090ff", "#e0d0ff", "#ffffff"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed), fr = Math.floor(t * 15);           // 두 프레임마다 다시 친다
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.95);
    p.glow(0, 0, 16, C[3], 0.8 * f);
  }
  const grow = ease.outExpo(clamp(t / 0.08)), die = clamp((k - 0.35) / 0.6);
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2 + R.range(-0.3, 0.3) + 0.5, L = R.range(19, 27) * grow;
    const r = rng(o.seed, i, fr);
    // 휘어진 촉수 모양: 끝이 살짝 감긴다
    const bend = R.range(-0.5, 0.5);
    const ex = Math.cos(a + bend) * L, ey = Math.sin(a + bend) * L;
    const pts = bolt(r, Math.cos(a) * 3, Math.sin(a) * 3, ex, ey, { jag: 0.28, depth: 4 });
    const n = pts.length, keep = Math.floor(n * (1 - die));
    for (let j = 1; j < keep; j++) {
      const [x0, y0] = pts[j - 1], [x1, y1] = pts[j], q = j / n;
      p.line(x0, y0, x1, y1, q < 0.35 ? WHITE : q < 0.7 ? C[3] : C[2]);
      if (j % 3 === 0) p.light(x1, y1, C[2], 0.25);
    }
    // 곁가지 하나
    if (keep > n * 0.5 && r.next() < 0.8) {
      const [bx, by] = pts[Math.floor(n * 0.45)], ba = a + bend + r.sign() * r.range(0.6, 1.1), bl = r.range(5, 9);
      const bp = bolt(r, bx, by, bx + Math.cos(ba) * bl, by + Math.sin(ba) * bl, { jag: 0.3, depth: 2 });
      for (let j = 1; j < bp.length; j++) p.line(bp[j - 1][0], bp[j - 1][1], bp[j][0], bp[j][1], C[2]);
    }
  }
  // 가운데 남는 전기 빛
  p.disc(0, 0, 3 * (1 - k), C[3], 0.6 * (1 - k));
  p.glow(0, 0, 10, C[2], 0.3 * (1 - k));
}
