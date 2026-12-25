// 균열의 베드르폴니르 '본다': 기체가 갈 자리에 뜨이는 눈(한 번, 0.9초. 게임이 예고 시간에 맞춰 빠르기를 바꾼다).
// 먹빛 아몬드꼴 틈이 번쩍 벌어지고, 보라 홍채 속 세로로 찢어진 눈동자가 좌우를 훑은 뒤 가운데에 멎는다.
// 둘레에서는 여덟 가닥 실이 안쪽으로 조여 들고 점선 고리가 좁혀진다(깃이 모여들 자리). 끝에 눈이 감기며 흰 금 한 줄이 남는다.
import { fit, WHITE, clamp, ease, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir seeing eye", desc: "A dark almond slit snaps open on the field: violet iris with a vertical slit pupil that darts left and right then settles, eight threads and a dashed ring tighten around it, then the lid shuts leaving a white line.",
  tags: ["dsrl", "rift", "eye", "telegraph", "one-shot"],
  size: [152, 152], density: 2, origin: [76, 76], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0f3a", "#5a2ea8", "#b47aff", "#e8dcff", "#ffffff"] },
};
const INK = "#0a0518";

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration;
  if (u >= 0.985) return;
  const open = ease.outBack(clamp(u / 0.18)) * (1 - ease.inCubic(clamp((u - 0.86) / 0.11)));
  const fa = clamp(u / 0.1) * (1 - clamp((u - 0.9) / 0.085));
  const W = 17, H = 8.2 * open;
  // 조여 드는 실 여덟 가닥
  const tk = ease.inOutQuad(clamp(u / 0.84));
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * TAU + 0.39, r0 = 35 - 11 * tk, len = 7 + 5 * tk, cx = Math.cos(a), cy = Math.sin(a);
    for (let j = 0; j <= len; j += 0.5) {
      const r = r0 - j;
      p.blend(cx * r, cy * r, j > len - 1.5 ? WHITE : j > len * 0.5 ? C[3] : C[2], fa * (0.25 + 0.65 * tk) * (0.35 + 0.65 * j / len));
    }
  }
  // 좁혀지는 점선 고리
  const rr = 31 - 9 * tk;
  for (let i = 0; i < 12; i++) {
    const a0 = (i / 12) * TAU - u * 2.2;
    p.arc(0, 0, rr, 1.6, a0, a0 + TAU / 24, C[2], fa * (0.3 + 0.5 * tk));
    p.arc(0, 0, rr, 0.8, a0, a0 + TAU / 24, C[4], fa * (0.15 + 0.6 * tk));
  }
  if (H > 0.4) {
    // 눈동자가 훑는다: 왼쪽 → 오른쪽 → 가운데
    const lx = u < 0.3 ? 0 : u < 0.46 ? -4 * ease.outCubic((u - 0.3) / 0.16) : u < 0.64 ? -4 + 8 * ease.inOutQuad((u - 0.46) / 0.18) : 4 * (1 - ease.outCubic(clamp((u - 0.64) / 0.14)));
    const ir = Math.min(5.8, H * 0.86);
    p.each(-W - 1, -10, W + 1, 10, (x, y, sx, sy) => {
      if (Math.abs(x) > W) return;
      const lim = H * (1 - (x / W) ** 2), ay = Math.abs(y);
      if (ay > lim + 0.9) return;
      const e = lim - ay;
      if (e < 1.25) return p.blendPx(sx, sy, e < 0.45 ? C[3] : WHITE, fa);
      const d = Math.hypot(x - lx, y);
      if (d < ir) {
        if (Math.hypot(x - lx + 1.6, y + 1.6) < 0.9) return p.blendPx(sx, sy, WHITE, fa);
        if (Math.abs(x - lx) < 1.25 * (1 - (y / (ir * 0.92)) ** 2) && ay < ir * 0.9) return p.blendPx(sx, sy, INK, fa);
        return p.blendPx(sx, sy, d > ir - 1.1 ? C[1] : d > ir * 0.55 ? C[2] : C[3], fa);
      }
      p.blendPx(sx, sy, INK, 0.94 * fa);
    });
    // 깃 속눈썹: 위 셋, 아래 둘
    for (const [bx, sgn, n] of [[-8, -1, 0], [0, -1, 1], [8, -1, 2], [-5, 1, 3], [5, 1, 4]]) {
      const by = sgn * (H * (1 - (bx / W) ** 2) + 1.4), a = sgn * Math.PI / 2 + (bx / 8) * 0.42 * -sgn * -1;
      const L = (sgn < 0 ? 5.5 : 3.2) * open;
      for (let j = 0; j <= L; j += 0.5) p.blend(bx + Math.cos(a) * j, by + Math.sin(a) * j, j < 1.5 ? WHITE : C[3], fa * (1 - j / (L + 2)));
    }
  }
  // 뜨이는 순간의 섬광, 감기는 순간의 흰 금
  if (u < 0.13) { const f = 1 - u / 0.13; p.glow(0, 0, 10 + 10 * f, C[2], 0.5 * f); p.disc(0, 0, 2 + 4 * f, WHITE, 0.85 * f); }
  if (u > 0.86) {
    const f = clamp((u - 0.86) / 0.06) * (1 - clamp((u - 0.93) / 0.055)), w = W + 6 * clamp((u - 0.86) / 0.1);
    for (let x = -w; x <= w; x += 0.5) p.blend(x, 0, WHITE, f * (1 - Math.abs(x) / (w + 1)));
    p.glow(0, 0, 9, C[3], 0.5 * f);
  }
}
