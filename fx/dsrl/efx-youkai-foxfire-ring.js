// 쿠로하: 여우불 고리가 퍼질 때 (보스 몸에서). 바깥 가장자리가 불혀처럼 일렁이는 여우불 고리가
// 빠르게 퍼지며 얇아지고, 불티가 떨어져 나와 식는다. 처음 두 프레임은 하얀 섬광. 탄과 헷갈리지 않게 이어진 띠로 그린다. 0.55초.
// 색은 팔레트(어두운 → 밝은). 붉은 여우불이 기본이고, 보랏빛은 변형으로 굽는다. 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL youkai foxfire ring", desc: "A foxfire wreath: a ring whose outer edge licks like flame snaps outward from a white flash, thins and sheds embers.",
  tags: ["dsrl", "fire", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0612", "#8a1428", "#ff3a4a", "#ffa088", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 4 + 3 * f, WHITE, 0.95);
    p.disc(0, 0, 8 + 2 * f, C[3], 0.4 * f);
  }
  // 불꽃 화환: 바깥 가장자리가 불혀처럼 일렁이는 고리가 빠르게 퍼지며 얇아진다 (탄과 헷갈리지 않게 이어진 띠)
  const g = ease.outQuart(Math.min(1, k / 0.75)), rr = 5 + 17 * g;
  const th = 2.4 * (1 - 0.6 * k) + 0.5;                        // 띠 두께
  const fade = k < 0.4 ? 1 : Math.max(0, 1 - (k - 0.4) / 0.55);
  const PH = R.range(0, 6.28);
  p.each(-27, -27, 27, 27, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x);
    // 불혀: 각도마다 바깥으로 솟는 높이. 시간에 따라 흔들린다
    const lick = Math.max(0, Math.sin(a * 9 + PH + k * 9)) * 0.6 + Math.max(0, Math.sin(a * 5 - k * 13 + 2)) * 0.4;
    const out = th * 0.5 + (3 + 4 * (1 - k)) * lick * lick * Math.min(1, k * 8);
    const e = d - rr;                                           // 0 띠 가운데, + 바깥
    if (e < -th * 0.5 - 0.6 || e > out) return;
    // 안쪽 가장자리가 가장 밝고 바깥 불혀 끝으로 갈수록 어둡다
    const q = (e + th * 0.5) / (out + th * 0.5);               // 0 안쪽 → 1 불혀 끝
    let c, al = fade;
    if (q < 0.22) c = k < 0.25 ? WHITE : C[3];
    else if (q < 0.5) c = C[2];
    else { c = C[1]; al *= 0.85; }
    if (e < -th * 0.5) al *= 0.5;
    // 후반에는 고리가 군데군데 끊어져 불꽃 조각으로 흩어진다
    if (k > 0.3) al *= Math.min(1, Math.max(0, 1.3 + Math.sin(a * 7 + PH * 2) * 0.9 - (k - 0.3) * 3.2));
    p.blendPx(sx, sy, c, al);
  });
  // 불티: 고리에서 떨어져 나와 위로 조금 뜨며 식는다
  for (let i = 0; i < 10; i++) {
    const a = R.range(0, 6.28), st = R.range(0.1, 0.35), life = R.range(0.35, 0.55), v = R.range(4, 9);
    const s = Math.min(1, Math.max(0, (k - st) / life));
    if (s <= 0 || s >= 1) continue;
    const d0 = 5 + 17 * ease.outQuart(Math.min(1, st / 0.75)) + 2 + v * ease.outCubic(s);
    p.blend(Math.cos(a) * d0, Math.sin(a) * d0 - 4 * s, s < 0.35 ? C[3] : C[2], 1 - s);
  }
}
