// 태양의 사막: 태양 원반 (네페르가 광선을 모을 때 보스 둘레). 빛줄기 열둘이 짧게 돋아 천천히 돌며 길어지고,
// 금빛 코로나 고리가 맥박치며, 끝에서 하얗게 번쩍인 뒤(광선이 나가는 순간) 빛줄기가 흩어진다.
// eclipse 를 켜면 일식: 가운데가 검은 원반이고 둘레만 타오른다(일식 페이즈, 니힐의 검은 태양).
// 게임이 재생 속도를 광선 예고 시간에 맞춘다(sp). 1.0초. 빛줄기는 반지름 32 안쪽, 광선 예고 띠와 헷갈리지 않게 짧고 옅게.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL desert sun", desc: "A sun disc gathering: twelve rays sprout and turn, a corona pulses, a white flare as the beams fire, rays scatter. Optional eclipse: a black disc, only the rim burning.",
  tags: ["dsrl", "sun", "holy", "charge", "one-shot"],
  size: [168, 168], density: 2, origin: [84, 84], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1606", "#8a5210", "#ffb03a", "#fff0a0", "#ffffff"], seed: 3, eclipse: false, core: "#120818" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, EC = o.eclipse, CORE = hex(o.core);
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  const g = ease.outCubic(clamp(t / 0.3)), fire = k >= 0.82 ? clamp((k - 0.82) / 0.16) : 0;
  const pulse = 1 + 0.08 * Math.sin(t * 26), rot = 0.6 * k;
  const disc = (6 + 3 * g) * pulse * (1 - 0.6 * ease.inQuad(fire));
  // 빛줄기: 가늘고 끝이 뾰족한 삼각형, 바깥으로 옅어진다. 흩어질 때 바깥으로 밀려난다
  for (let i = 0; i < 12; i++) {
    const a = rot + (i / 12) * Math.PI * 2, big = i % 2 === 0;
    const L = (big ? 22 : 14) * g * (0.9 + 0.1 * Math.sin(t * 9 + i)) + 2, r0 = disc + 2 + 14 * ease.outCubic(fire);
    const Wd = big ? 2.2 : 1.5, al = (big ? 0.75 : 0.5) * (1 - fire);
    if (al <= 0.01) continue;
    const ca = Math.cos(a), sa = Math.sin(a);
    p.each(-r0 - L - 2, -r0 - L - 2, r0 + L + 2, r0 + L + 2, (x, y, sx, sy) => {
      const u = x * ca + y * sa - r0, v = -x * sa + y * ca;
      if (u < 0 || u > L) return;
      const q = u / L, half = Wd * (1 - q);
      if (Math.abs(v) > half) return;
      p.blendPx(sx, sy, Math.abs(v) < half * 0.4 && q < 0.5 ? WHITE : q < 0.6 ? C[3] : C[2], al * (1 - q * 0.8));
    });
  }
  // 코로나 고리 (맥박)
  sring(p, disc + 3 + 1.5 * Math.sin(t * 20), 1.3, C[3], 0.6 * g * (1 - fire));
  // 원반
  if (EC) {
    p.disc(0, 0, disc + 1.5, C[3], 0.95 * g * (1 - fire * 0.5));
    sring(p, disc + 0.8, 1.1, WHITE, 0.95 * g);
    p.disc(0, 0, disc, CORE, 0.95 * g);
  } else {
    p.disc(0, 0, disc + 1.5, C[2], 0.8 * g);
    p.disc(0, 0, disc, C[3], 0.95 * g);
    p.disc(-1, -1, disc * 0.6, WHITE, 0.95 * g);
  }
  // 빛: 일식이면 가운데를 비우고 테에만
  if (EC) p.glowRing(0, 0, disc + 2, 5, C[2], 0.35 * g * (1 - fire));
  else p.glow(0, 0, 18 + 6 * g, C[2], 0.4 * g * (1 - fire));
  // 발사 순간의 하얀 섬광
  if (fire > 0 && fire < 1) {
    const f = 1 - fire;
    if (fire < 0.4) p.disc(0, 0, disc + 4, EC ? C[3] : WHITE, 0.8 * (1 - fire / 0.4));
    sring(p, 10 + 20 * ease.outCubic(fire), 1.5, WHITE, 0.8 * f);
    if (!EC) p.glow(0, 0, 24, C[3], 0.8 * f);
  }
  void R;
}
