// 불가사리의 한 입: 위아래 이빨 두 줄이 확 벌어졌다가 콱 다물리고, 맞물린 틈에서 섬광과 쇳부스러기가 튄 뒤 이빨 자국이 옅어진다. 0.55초 (다물리는 때 0.16초).
import { fit, clamp, ease, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bulgasari bite", desc: "A greedy bite: two rows of curved white fangs gape, snap shut with a crimson flash along the seam, iron crumbs spray out, the fang marks fade.",
  tags: ["dsrl", "dokkaebi", "bite", "impact", "one-shot"],
  size: [208, 208], density: 2, origin: [104, 104], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0610", "#b0182a", "#ff5a46", "#ffc0a0", "#ffffff"], seed: 5 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, SN = 0.16, R = new Rng(o.seed);
  if (t > D * 0.97) return;
  const cl = clamp(t / SN), af = clamp((t - SN) / (D - SN));
  const gape = 26 * (1 - cl * cl * cl), fade = 1 - af * af;
  // 턱의 기운: 이빨 뒤의 붉은 활
  for (const s of [-1, 1]) for (let i = -40; i <= 40; i++) {
    const x = i, e = Math.sqrt(Math.max(0, 1 - (x / 41) ** 2)), y = s * (e * 22 + gape * 0.55 + 2 + af * 5);
    for (let w = 0; w < 7 * e * fade; w += 0.5) p.blend(x, y + s * w, w < 1.5 ? C[3] : w < 3.5 ? C[2] : C[1], (1 - w / 7) * 0.9 * fade * clamp(cl * 3));
  }
  // 이빨: 굽은 엄니 일곱씩, 가운데가 길다
  for (const s of [-1, 1]) for (let i = 0; i < 7; i++) {
    const q = (i - 3) / 3, x = q * 33 + (s > 0 ? 4.5 : 0) * (1 - Math.abs(q)), e = Math.sqrt(1 - (q * 0.85) ** 2);
    const by = s * (e * 21 + gape * 0.55 + af * 5), L = (15 + 9 * e) * (i % 2 ? 0.8 : 1) * (1 - af * 0.55), w = 4.6 * (1 - af * 0.6);
    const tip = [x - q * 4, by - s * L];
    if (fade < 0.08) continue;
    p.poly([[x - w, by], [x + w, by], tip], C[3]);
    p.poly([[x - w * 0.55, by], [x + w * 0.3, by], tip], WHITE);
    p.line(x + w, by, tip[0], tip[1], C[2]);
  }
  // 다물리는 순간: 틈을 따라 찢어지는 빛
  if (t >= SN * 0.85) {
    const f = 1 - clamp((t - SN * 0.85) / 0.16);
    if (f > 0) p.each(-44, -9, 44, 9, (x, y, sx, sy) => {
      const h = 7.5 * f * (1 - (Math.abs(x) / 44) ** 2) + 0.4, e = Math.abs(y + 2 * Math.sin(x * 0.55)) / h;
      if (e <= 1) p.blendPx(sx, sy, e < 0.45 ? WHITE : e < 0.75 ? C[3] : C[2], f * (1.1 - e * 0.5));
    });
    // 쇳부스러기
    for (let i = 0; i < 26; i++) {
      const a = R.range(0, Math.PI * 2), v = R.range(20, 46), s = clamp((t - SN) / R.range(0.2, 0.38));
      if (s <= 0 || s >= 1) continue;
      const d = 6 + v * ease.outCubic(s), x = Math.cos(a) * d, y = Math.sin(a) * d * 0.8 + s * s * 10, z = 2.2 * (1 - s) + 0.5;
      p.poly([[x - z, y], [x, y - z], [x + z * 1.2, y], [x, y + z * 0.8]], i % 3 ? C[0] : C[1]);
      p.blend(x, y, i % 2 ? C[3] : C[2], 1 - s);
    }
  }
}
