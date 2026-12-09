// 코하쿠의 유도 부적: 빛나는 종이 부적이 주홍빛 꼬리를 끌며 날아간다. 오른쪽을 향해 그리고, 게임에서 돌려 쓴다.
import { fit, cycle, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL talisman", desc: "A glowing paper talisman flying right, trailing vermilion and gold light that sheds sparks. Seamless loop.",
  tags: ["dsrl", "projectile", "loop"],
  size: [36, 16], origin: [25, 8], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#7a1626", "#e0344a", "#ff8a5a", "#ffd24a", "#fff3c8", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 6), ph = (t / meta.duration) * TAU;
  // 꼬리: 뒤로 갈수록 가늘어지고 붉어지며 흩어진다
  for (let d = 4; d <= 22; d += 0.5) {
    const u = (d - 4) / 18, w = 2.2 * (1 - u) * (1 - u) + 0.3, y = Math.sin(ph + d * 0.55) * u * 1.6;
    const c = u < 0.2 ? C[4] : u < 0.45 ? C[3] : u < 0.7 ? C[2] : C[1];
    for (let v = -w; v <= w; v += 0.5) p.dot(-d, y + v, c, (1 - u) * 1.25 - Math.abs(v) / (w + 0.5) * 0.4);
  }
  p.glowLine(-18, 0, 0, 0, 4, C[2], 0.45);
  // 떨어져 나가는 불티
  cycle(t, meta.duration, 5, o.seed, 0.3, (age, life, r) => {
    const k = age / life, x = -6 - r.range(0, 10) - k * 8, y = r.range(-3, 3) * (0.4 + k);
    p.px(x, y, k < 0.5 ? C[4] : C[3]);
  });
  // 부적 본체: 종이, 붉은 글씨, 흰 앞머리
  p.rect(-5, -2, 10, 4, C[3]);
  p.rect(-4, -1, 9, 2, C[4]);
  p.rect(-2, -1, 4, 2, C[1]);
  p.px(Math.sin(ph) > 0 ? -1 : 0, -1, C[2]);
  p.rect(3, -1, 2, 2, WHITE);
  p.px(5, -1, WHITE); p.px(5, 0, WHITE);
  p.glow(1, 0, 8, C[3], 0.55 + 0.1 * Math.sin(ph));
  p.glow(4, 0, 4, WHITE, 0.4);
}
