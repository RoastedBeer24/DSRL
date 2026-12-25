// 도깨비 장터: 둔갑 연기. '펑' 하고 하얀 섬광 뒤에 둥근 연기 뭉치 여섯이 바깥으로 부풀며 옅어지고,
// 그 사이로 반짝이 몇 개가 튄다. 홍란 '둔갑 장터'에서 엽전이 둔갑하는 순간, 주머니가 터지는 순간 등. 0.6초.
// 연기는 진짜 알파 원판(위쪽을 밝게), 반짝이는 십자. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dokkaebi poof", desc: "Transformation smoke: a white pop, six round puffs swelling outward and thinning, a few twinkles flicked out between them.",
  tags: ["dsrl", "dokkaebi", "smoke", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1e3e", "#6a5a8a", "#b8a8d8", "#ece4ff", "#ffffff"], spark: "#ffd86a", seed: 4 },
};

const hexn = (h) => { const v = parseInt(h.replace("#", ""), 16); return (255 << 24) | ((v & 255) << 16) | (v & 0xff00) | ((v >> 16) & 255); };

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, S = hexn(o.spark || "#ffd86a");
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 펑: 첫 두 프레임 하얀 섬광
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 5 + 2 * f, WHITE, 0.9);
    p.glow(0, 0, 14, C[3], 0.7 * f);
  }
  // 연기 뭉치: 바깥으로 밀려나며 부풀고 옅어진다
  const n = 7;
  for (let i = 0; i < n; i++) {
    const a = (i / n) * Math.PI * 2 + R.range(-0.3, 0.3), dist = R.range(7, 13), r0 = R.range(3, 5.2), life = R.range(0.55, 0.85);
    const u = clamp(k / life);
    if (u >= 1) continue;
    const d = dist * ease.outQuart(u) + 1, r = r0 * (0.6 + 0.7 * ease.outCubic(u)), fade = 1 - ease.inQuad(u);
    const x = Math.cos(a) * d, y = Math.sin(a) * d - 3 * u;
    // 아래 그림자 → 몸 → 위쪽 밝은 테
    p.disc(x + 0.7, y + 1, r, C[1], 0.4 * fade);
    p.disc(x, y, r * 0.9, (dd, an) => (Math.sin(an - 0.6) < -0.3 && dd > 0.35 ? C[3] : C[2]), (dd) => (0.62 - 0.25 * dd) * fade);
    if (u < 0.25) p.disc(x - 0.6, y - 0.8, r * 0.45, WHITE, 0.8 * (1 - u / 0.25));
  }
  // 가운데 남는 옅은 김
  if (k > 0.05) p.disc(0, -2 * k, 4 + 4 * k, C[2], 0.25 * (1 - k));
  // 펑 하고 퍼지는 고리
  if (k < 0.4) { const u = k / 0.4, rr = 4 + 14 * ease.outExpo(u); p.each(-rr - 2, -rr - 2, rr + 2, rr + 2, (x, y, sx, sy) => {
    const d = Math.abs(Math.hypot(x, y) - rr); if (d < 1) p.blendPx(sx, sy, u < 0.3 ? WHITE : C[3], (1 - u) * (1 - d)); }); }
  // 반짝이: 연기 사이로 튀어 나간다
  for (let i = 0; i < 4; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(12, 18), st = R.range(0.02, 0.12), u = clamp((t - st) / 0.4);
    if (u <= 0 || u >= 1) continue;
    const x = Math.cos(a) * sp * ease.outQuart(u), y = Math.sin(a) * sp * ease.outQuart(u);
    const arm = u < 0.5 ? 2 : 1;
    p.blend(x, y, WHITE, 1 - u);
    for (let j = 1; j <= arm; j++) for (const [dx, dy] of [[j, 0], [-j, 0], [0, j], [0, -j]]) p.blend(x + dx, y + dy, S, (1 - u) * (1 - j / (arm + 1)));
    p.light(x, y, S, 0.3 * (1 - u));
  }
}
