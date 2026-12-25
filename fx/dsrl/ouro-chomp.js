// 우로보로스(플레이어) 버스트 '한입': 한입에 물린 적 위에 뜨는 이빨 자국(한 번). 위아래 송곳니 줄이 벌어졌다가 탁 닫히고,
// 맞물린 틈에서 흰 금빛 섬광과 조각이 튄다. 0.34초. 게임이 적 크기에 맞춰 키운다.
import { fit, WHITE, clamp, ease, Rng, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL ouro chomp", desc: "A bite landing on an enemy: two rows of fangs snap shut, a white-gold flash tears along the seam, shards and sparks fly.",
  tags: ["dsrl", "dragon", "gold", "bite", "one-shot"],
  size: [128, 128], density: 2, origin: [64, 64], duration: 0.34, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a3208", "#b87414", "#f0ae2c", "#ffd95e", "#fff6cc"], seed: 9 },
};

const IV = [hex("#6e4a44"), hex("#dcc79c"), hex("#f6ebcc")];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration, R = new Rng(o.seed);
  if (u >= 0.97) return;
  const shut = ease.inCubic(clamp(u / 0.26));           // 0 벌어짐 → 1 닫힘
  const gap = 17 * (1 - shut);                           // 이빨 뿌리가 가운데에서 떨어진 거리
  const fa = 1 - clamp((u - 0.5) / 0.4);
  // 송곳니 두 줄: 위는 아래로, 아래는 위로. 가운데가 길고 양옆이 짧은 활 모양
  const row = (dir, xs) => {
    for (const [x, w, L] of xs) {
      const root = -dir * (gap + 9 - Math.abs(x) * 0.12);
      for (let j = 0; j <= L; j += 0.5) {
        const q = j / L, hw = w * (1 - q ** 1.6);
        for (let v = -hw; v <= hw; v += 0.5) {
          const e = v / Math.max(hw, 0.3);
          p.blend(x + v, root + dir * j, e < -0.4 ? IV[0] : e < 0.45 ? (q > 0.75 ? C[3] : IV[2]) : IV[1], fa);
        }
      }
    }
  };
  row(1, [[-15, 2.2, 7], [-8, 2.6, 10], [0, 3, 12], [8, 2.6, 10], [15, 2.2, 7]]);
  row(-1, [[-11.5, 2.4, 9], [-4, 2.8, 11], [4, 2.8, 11], [11.5, 2.4, 9]]);
  // 맞물리는 순간의 섬광
  const k = clamp((u - 0.26) / 0.74);
  if (u >= 0.26) {
    const f = 1 - clamp(k / 0.5), HW = 26 * ease.outExpo(clamp(k / 0.25)), H = 0.8 + 4.5 * f * f;
    p.each(-HW, -H - 1, HW, H + 1, (x, y, sx, sy) => {
      const h = H * (1 - (Math.abs(x) / Math.max(HW, 1)) ** 2) + 0.4, e = Math.abs(y) / h;
      if (e < 1) p.blendPx(sx, sy, e < 0.45 ? WHITE : e < 0.75 ? C[4] : C[3], f * (1 - e * 0.5));
    });
    if (f > 0) { p.disc(0, 0, 3 + 5 * f, C[3], 0.6 * f); p.disc(0, 0, 1.5 + 3 * f, WHITE, f); }
    // 조각과 불티
    for (let i = 0; i < 16; i++) {
      const a = R.range(0, Math.PI * 2), v = R.range(10, 27), life = R.range(0.5, 1.0);
      const s = clamp(k / life);
      if (s >= 1) continue;
      const d = v * ease.outCubic(s), x = Math.cos(a) * d * 1.25, y = Math.sin(a) * d * 0.8 + 5 * s * s;
      p.blend(x, y, s < 0.3 ? WHITE : s < 0.6 ? C[4] : C[2], 1 - s);
      p.blend(x - Math.cos(a) * 1.3, y - Math.sin(a) * 0.9, C[2], (1 - s) * 0.5);
    }
  }
}
