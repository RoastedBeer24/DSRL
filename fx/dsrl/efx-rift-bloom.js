// 니힐: 공허 개화 (종막 바닥에 들어설 때, 조각 고리를 펼칠 때, 차원이 열린 직후). 몸 밑에 깔린다(under).
// 여덟 장의 공허 꽃잎(속은 짙은 공허, 가장자리는 흰 테 → 보랏빛)이 가운데에서 피어 천천히 돌고,
// 끝에서부터 빛 조각으로 부서지며 옅어진다. 피는 순간 하얀 섬광과 고리. 1.2초. 색은 팔레트(어두운 → 밝은).
// 흰 변형(efx-rift-bloom-white)은 게임이 col 로 연 세계의 빛깔을 입힌다.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL rift bloom", desc: "A void flower under the caster: eight petals of dark void with white-to-violet rims unfold and turn, then crumble from the tips into motes; a white flash and ring as it opens.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [200, 200], density: 2, origin: [100, 100], duration: 1.2, loop: false, fps: 24, bg: "dark",
  options: { palette: ["#08000e", "#3a1470", "#b47aff", "#e6ccff", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const grow = ease.outBack(Math.min(1, t / 0.4), 1.2);
  const rot = 0.5 * ease.outCubic(k);
  const crumble = Math.max(0, (k - 0.5) / 0.45);                 // 끝에서부터 부서진 정도 (0 ~ 1)
  const N = 8, L = 40 * grow, Wd = 0.42;                         // 꽃잎 길이, 반 각폭
  p.each(-46, -46, 46, 46, (x, y, sx, sy) => {
    const d = Math.hypot(x, y);
    if (d > L + 1 || d < 2) return;
    let a = Math.atan2(y, x) - rot;
    const seg = Math.PI * 2 / N;
    a = ((a % seg) + seg) % seg - seg / 2;                       // 가장 가까운 꽃잎의 축에서 벗어난 각
    const u = d / L;
    if (u > 1 - crumble * 0.35) return;                         // 끝이 조금씩 부서진다
    const half = Wd * Math.sin(Math.PI * Math.pow(u, 0.8));     // 꽃잎 모양: 가운데가 넓고 양끝이 뾰족
    const e = Math.abs(a) * d - half * d;                       // 테두리까지 거리 (px)
    if (e > 1.4) return;
    const fade = 1 - crumble;
    if (e < -1) p.blendPx(sx, sy, C[0], 0.85 * fade * fade);
    else if (e < 0.3) p.blendPx(sx, sy, k < 0.3 ? WHITE : C[3], fade);
    else p.blendPx(sx, sy, C[2], 0.6 * fade * (1.4 - e) / 1.1);
  });
  // 섬광과 고리
  if (t < 0.08) { const f = 1 - t / 0.08; p.disc(0, 0, 5 + 4 * f, WHITE, 0.9); p.disc(0, 0, 10 + 3 * f, C[3], 0.4 * f); }
  const u = Math.min(1, t / 0.5);
  if (u < 1) sring(p, 6 + 40 * ease.outExpo(u), 1.2, u < 0.2 ? WHITE : C[3], 0.7 * (1 - u));
  // 부서진 빛 조각: 꽃잎 끝에서 떨어져 바깥으로 흩어진다
  for (let i = 0; i < 24; i++) {
    const pi = i % N, st = R.range(0.5, 0.85), life = R.range(0.2, 0.3), off = R.range(-0.12, 0.12), v = R.range(6, 12);
    const s = (k - st) / life;
    if (s <= 0 || s >= 1) continue;
    const d = 40 * (1 - 0.35 * (st - 0.5) / 0.45) + v * ease.outCubic(s);
    const a = rot + pi * Math.PI * 2 / N + off;
    p.blend(Math.cos(a) * d, Math.sin(a) * d, s < 0.4 ? WHITE : C[3], 1 - s);
    p.blend(Math.cos(a) * (d - 1.5), Math.sin(a) * (d - 1.5), C[2], 0.5 * (1 - s));
  }
  // 가운데 눈
  p.disc(0, 0, 4 * grow, C[0], 0.9 * (1 - crumble));
}
