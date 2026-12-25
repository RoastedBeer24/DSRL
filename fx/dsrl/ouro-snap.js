// 우로보로스(플레이어) 버스트 '한입': 용의 턱이 닫히는 순간, 이빨이 맞물린 틈을 따라 번쩍이는 섬광(한 번).
// 화면 폭만 한 흰 빛의 틈이 가운데에서 양옆으로 찢어지고, 이빨 자리마다 위아래로 빛 가시가 솟으며 불티가 튄다. 0.4초.
import { fit, WHITE, clamp, ease, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL ouro snap", desc: "Dragon jaws snapping shut: a screen-wide white seam tears outward from the centre, spikes of light jut up and down where the fangs meet, sparks spray, an amber line lingers.",
  tags: ["dsrl", "dragon", "gold", "impact", "one-shot"],
  size: [560, 152], density: 2, origin: [280, 76], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a3208", "#b87414", "#f0ae2c", "#ffd95e", "#fff6cc"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed);
  if (u >= 0.97) return;
  const open = ease.outExpo(clamp(u / 0.22));            // 틈이 양옆으로 찢어진다
  const f = 1 - clamp((u - 0.12) / 0.75);               // 밝기
  const HW = 138 * open, H = 1.2 + 7.5 * (1 - clamp(u / 0.3)) ** 2;
  // 빛의 틈: 가운데가 두껍고 양끝이 뾰족한 렌즈
  p.each(-HW, -H - 1, HW, H + 1, (x, y, sx, sy) => {
    const ax = Math.abs(x) / Math.max(HW, 1), h = H * (1 - ax ** 2.2) + 0.5;
    const e = Math.abs(y) / h;
    if (e > 1) return;
    p.blendPx(sx, sy, e < 0.4 ? WHITE : e < 0.72 ? C[4] : C[3], f * (1 - e * 0.5));
  });
  // 이빨 자리의 빛 가시: 위아래로 번갈아
  for (let i = 0; i < 22; i++) {
    const x = (i - 10.5) * 12.5 + R.range(-3, 3), up = i % 2 ? 1 : -1, L = R.range(9, 26) * (Math.abs(x) < 110 ? 1 : 0.6), dl = Math.abs(x) / 138 * 0.2;
    const s = clamp((u - dl) / 0.35);
    if (s <= 0 || s >= 1 || Math.abs(x) > HW) continue;
    const len = L * ease.outQuad(clamp(s / 0.3)) * (1 - ease.inQuad(clamp((s - 0.3) / 0.7)));
    for (let j = 0; j <= len; j += 0.5) {
      const q = j / Math.max(len, 0.5), w = 1.6 * (1 - q);
      for (let v = -w; v <= w; v += 0.5) p.blend(x + v, up * j, q < 0.3 ? WHITE : q < 0.65 ? C[4] : C[2], (1 - q) * (1 - s * 0.6));
    }
  }
  // 불티: 틈에서 위아래로 튀어 느려진다
  for (let i = 0; i < 46; i++) {
    const x0 = R.range(-132, 132), a = (R.next() < 0.5 ? -1 : 1) * Math.PI / 2 + R.range(-0.9, 0.9), v = R.range(14, 34), life = R.range(0.5, 1.0), dl = Math.abs(x0) / 138 * 0.18;
    const s = clamp((u - dl) / life);
    if (s <= 0 || s >= 1) continue;
    const d = v * ease.outCubic(s), x = x0 + Math.cos(a) * d, y = Math.sin(a) * d;
    p.blend(x, y, s < 0.3 ? WHITE : s < 0.6 ? C[4] : C[2], 1 - s);
    p.blend(x - Math.cos(a) * 1.2, y - Math.sin(a) * 1.2, C[2], (1 - s) * 0.55);
    if (i % 3 === 0) p.blend(x - Math.cos(a) * 2.4, y - Math.sin(a) * 2.4, C[1], (1 - s) * 0.35);
  }
  // 가운데의 눈부신 한 점
  const cf = 1 - clamp(u / 0.3);
  if (cf > 0) { p.disc(0, 0, 9 * cf + 2, C[3], 0.5 * cf); p.disc(0, 0, 5 * cf + 1, WHITE, cf); }
}
