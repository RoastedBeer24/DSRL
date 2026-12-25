// 태엽 공중 도시: 시간 정지의 시계판 (엘리제가 탄을 멈출 때 보스 둘레). 시계판 테가 크게 들어와 자리 잡고,
// 눈금 열두 개가 차례로 켜지며 바늘이 똑딱 돈다. 39% 지점(탄이 멈추는 순간) 하얗게 번쩍하며 바늘이 멈추고,
// 96% 지점(탄이 다시 흐르는 순간) 눈금이 바깥으로 튕겨 흩어진다. 게임이 재생 속도로 두 순간을 맞춘다(sp). 1.4초.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});
// 굵기 있는 선분 (진짜 알파)
const seg = (p, x0, y0, x1, y1, w, c, a) => {
  const L = Math.hypot(x1 - x0, y1 - y0), n = Math.ceil(L * 1.5);
  for (let i = 0; i <= n; i++) {
    const u = i / n, x = x0 + (x1 - x0) * u, y = y0 + (y1 - y0) * u;
    p.blend(x, y, c, a);
    if (w > 1) p.blend(x + 0.5, y + 0.5, c, a * 0.5);
  }
};

export const meta = {
  name: "DSRL clockwork dial", desc: "Time stop: a clock face rim snaps in around the caster, twelve ticks light in turn, a hand ticks round, freezes in a white flash, then the ticks burst outward as time resumes.",
  tags: ["dsrl", "clock", "time", "one-shot"],
  size: [208, 208], density: 2, origin: [104, 104], duration: 1.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1e06", "#8a6210", "#ffc860", "#fff0b0", "#ffffff"], seed: 1, stop: 0.39, go: 0.96 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D, ST = o.stop, GO = o.go;
  if (k >= 0.995) return;
  const R = new Rng(o.seed);
  const R0 = 34, inA = ease.outCubic(clamp(t / 0.16));
  const rr = R0 + 14 * (1 - inA);                                  // 크게 들어와 자리 잡는다
  const brk = clamp((k - GO) / (1 - GO));                          // 다시 흐를 때 흩어짐
  // 멈춘 동안은 조금 옅게 (그 사이 탄이 잘 보이게)
  const live = k < GO ? (k < ST ? 1 : 0.7) : 0;
  const frozen = k >= ST;
  // 멈추는 순간의 섬광
  const fl = frozen ? clamp(1 - (k - ST) * D / 0.12) : 0;
  // 테
  if (live) {
    sring(p, rr, 1.5, fl > 0.3 ? WHITE : C[3], 0.85 * inA * live);
    sring(p, rr - 4, 1.0, C[2], 0.35 * inA * live);
    if (frozen) sring(p, rr + 3 + 6 * (1 - fl), 1.2, WHITE, 0.7 * fl);
  }
  // 눈금: 차례로 켜지고, 흩어질 때 바깥으로 튕긴다
  for (let i = 0; i < 12; i++) {
    const a = (i / 12) * Math.PI * 2 - Math.PI / 2, big = i % 3 === 0;
    const on = clamp((t - 0.05 - i * 0.025) / 0.08);
    if (on <= 0) continue;
    const fly = 18 * ease.outCubic(brk), al = on * (1 - brk) * (big ? 1 : 0.8) * (k < ST || brk > 0 ? 1 : 0.75);
    if (al <= 0.01) continue;
    const r1 = rr - 2 + fly, r2 = rr - (big ? 8 : 5) + fly;
    const c = fl > 0.3 ? WHITE : big ? C[4] : C[3];
    seg(p, Math.cos(a) * r1, Math.sin(a) * r1, Math.cos(a) * r2, Math.sin(a) * r2, 1, c, al);
    if (big) p.light(Math.cos(a) * r1, Math.sin(a) * r1, C[2], 0.3 * al);
  }
  // 바늘: 똑딱 돌다가 멈춘다. 멈춘 동안은 떨린다
  if (live) {
    const steps = Math.floor(Math.min(k, ST) * D * 10);
    const ah = -Math.PI / 2 + steps * (Math.PI * 2 / 12) + (frozen ? Math.sin(t * 90) * 0.03 : 0);
    const am = -Math.PI / 2 + steps * (Math.PI * 2 / 60) * 3;
    seg(p, 0, 0, Math.cos(ah) * (rr - 10), Math.sin(ah) * (rr - 10), 2, frozen ? WHITE : C[3], 0.9 * inA * live);
    seg(p, 0, 0, Math.cos(am) * (rr - 16), Math.sin(am) * (rr - 16), 2, C[2], 0.8 * inA * live);
    p.disc(0, 0, 2, WHITE, 0.9 * inA * live);
  }
  // 흩어질 때: 테가 하얗게 퍼지며 사라진다
  if (brk > 0) sring(p, rr + 20 * ease.outCubic(brk), 1.4, brk < 0.3 ? WHITE : C[3], 0.8 * (1 - brk));
  void R;
}
