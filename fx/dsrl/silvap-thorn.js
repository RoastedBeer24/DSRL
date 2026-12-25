// 실바(플레이어) 덩굴 포탑의 가시 씨(반복): 오른쪽으로 날아가는 짙은 초록 가시. 끝이 호박빛으로 달아오르고,
// 몸통에는 연두 결이 흐르며, 뒤로 작은 잎 지느러미 둘이 파닥인다. 지나온 길에 연두 빛가루. 반투명은 진짜 알파.
import { fit, WHITE, clamp, cycle } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva thorn", desc: "A flying thorn seed, looping: a dark green spike with an amber-hot tip, a lime grain flowing along it, two leaf fins fluttering behind, green motes trailing.",
  tags: ["dsrl", "forest", "thorn", "projectile", "loop"],
  size: [56, 24], density: 2, origin: [38, 12], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#123012", "#2a6a1e", "#5aa83a", "#a8e070", "#ffffff"], tip: ["#c86a10", "#ffb040", "#ffe8a0"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), T = fit(o.tip, 3), ph = (t / meta.duration) * Math.PI * 2;
  // 가시 몸통: 뒤(-10)는 두껍고 앞(+7)으로 뾰족
  p.each(-11, -3, 8, 3, (x, y, sx, sy) => {
    const u = clamp((x + 10) / 17), half = 3.2 * Math.pow(1 - u, 0.85) + 0.15;
    const ay = Math.abs(y + 0.5 + 1.2 * u * u);     // 끝이 살짝 위로 휜 장미 가시
    if (ay > half) return;
    const q = ay / half;
    let c = q > 0.7 ? C[0] : y + 0.5 < 0 ? C[2] : C[1];
    if (Math.abs(u - ((ph / (Math.PI * 2)) % 1)) < 0.12 && q < 0.6) c = C[3];   // 결이 앞으로 흐른다
    if (u > 0.72) c = u > 0.88 ? WHITE : q < 0.5 ? T[2] : T[1];
    p.blendPx(sx, sy, c, 1);
  });
  // 잎 지느러미: 위아래로 파닥
  const fl = 1.5 + Math.sin(ph * 2) * 1.0;
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) {
    const x = -8 - i, y = s * (1.5 + i * fl * 0.35);
    p.blend(x, y, i < 2 ? C[3] : C[2], 1 - i * 0.15);
    p.blend(x + 1, y, C[2], 0.8 - i * 0.15);
  }
  // 빛가루
  cycle(t, meta.duration, 4, 17, (g) => g.range(0.16, 0.26), (age, L, r) => {
    const u = age / L;
    p.blend(-11 - 8 * u, r.range(-2, 2), u < 0.3 ? WHITE : C[3], 0.85 * (1 - u));
  });
}
