// 도깨비 장터 홍란 '나와라 뚝딱': 도깨비방망이를 내리치는 금빛 휘두름. 위에서 아래로 반달 궤적이 쓸고,
// 끝에서 '뚝딱' 하고 팔방 별빛이 터지며 금가루가 튄다(그때 주머니가 날아간다). 오른쪽을 본다. 0.55초.
// 궤적은 진짜 알파 띠(앞쪽 흰 날 → 금빛 → 주황 꼬리), 별빛은 여덟 갈래 빛줄기.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dokkaebi club", desc: "A golden club swing: a half-moon smear sweeping down, then a starburst 'ttukddak' at its end with gold dust flicked out. Faces right.",
  tags: ["dsrl", "dokkaebi", "melee", "one-shot"],
  size: [128, 128], density: 2, origin: [48, 60], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a1a08", "#c86a1a", "#ffb84a", "#ffe89a", "#ffffff"], seed: 6 },
};

const A0 = -2.3, A1 = 0.55, SW = 0.16, RAD = 17;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  // 휘두름: 앞 끝(head)은 빠르게 내려가고 꼬리(tail)는 늦게 따라온다
  const head = A0 + (A1 - A0) * ease.outQuart(clamp(t / SW));
  const tail = A0 + (A1 - A0) * ease.inOutQuad(clamp((t - 0.04) / 0.3));
  if (head - tail > 0.03) {
    p.each(-RAD - 5, -RAD - 5, RAD + 5, RAD + 5, (x, y, sx, sy) => {
      const d = Math.hypot(x, y), an = Math.atan2(y, x);
      if (an < tail || an > head) return;
      const u = (an - tail) / (head - tail);                 // 0 꼬리 → 1 앞 끝
      const w = 1 + 7.5 * Math.pow(u, 1.3);                     // 앞쪽이 두껍다
      const v = (RAD - d) / w;                                // 0 바깥 날 → 1 안쪽
      if (v < 0 || v > 1) return;
      const c = v < 0.25 && u > 0.6 ? WHITE : v < 0.55 ? C[3] : C[2];
      p.blendPx(sx, sy, c, (0.35 + 0.65 * u) * (1 - v * 0.6));
    });
    const hx = Math.cos(head) * (RAD - 2), hy = Math.sin(head) * (RAD - 2);
    p.glow(hx, hy, 10, C[2], 0.5);
  }
  // 뚝딱: 끝에서 여덟 갈래 별빛
  const ix = Math.cos(A1) * (RAD - 2), iy = Math.sin(A1) * (RAD - 2), it = SW * 0.85;
  if (t > it) {
    const u = clamp((t - it) / (D - it));
    if (u < 0.35) {
      const f = 1 - u / 0.35, L = 5 + 12 * ease.outExpo(u / 0.35);
      p.disc(ix, iy, 2 + 3 * f, WHITE, 0.95 * f);
      for (let i = 0; i < 8; i++) {
        const a = i * Math.PI / 4 + 0.2, len = i % 2 ? L * 0.55 : L;
        for (let j = 1; j <= len; j++) p.blend(ix + Math.cos(a) * j, iy + Math.sin(a) * j, j < len * 0.4 ? WHITE : C[3], f * (1 - j / (len + 1)));
      }
      p.glow(ix, iy, 16, C[2], 0.7 * f);
    }
    // 금가루: 감속하며 흩어지고 살짝 떨어진다
    for (let i = 0; i < 9; i++) {
      const a = R.range(-1.6, 1.9), sp = R.range(9, 20), life = R.range(0.6, 1);
      const s = clamp(u / life);
      if (s >= 1) continue;
      const d = sp * ease.outQuart(s), x = ix + Math.cos(a) * d, y = iy + Math.sin(a) * d + 3 * s * s;
      p.blend(x, y, s < 0.3 ? WHITE : C[3], 1 - s);
      p.blend(x - Math.cos(a), y - Math.sin(a), C[2], 0.6 * (1 - s));
      p.light(x, y, C[2], 0.25 * (1 - s));
    }
  }
}
