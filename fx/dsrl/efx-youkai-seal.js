// 쿠로하: 쫓아오는 부적을 띄울 때 보스 밑에 깔리는 먹 인장 (under). 붉은 바깥 고리가 붓으로 한 바퀴 그려지고,
// 안쪽 고리와 겹친 두 네모(팔각 별), 고리 사이 여덟 획이 새겨진다. 고리 사이 띠는 옅은 먹으로 어둡다.
// 다 그려지면 한 번 하얗게 번쩍이고 천천히 돌며 옅어진다. 0.9초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

// 매끈한 호: 반지름 r, 굵기 w, 각도 a0 에서 a1 까지
const sarc = (p, r, w, a0, a1, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d >= w) return;
  let g = Math.atan2(y, x) - a0;
  g = ((g % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2);
  if (g > a1 - a0) return;
  p.blendPx(sx, sy, c, a * (1 - d / w));
});
// 진짜 알파 선
const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL youkai seal", desc: "A black-ink seal circle under the caster: a crimson ring brushed around, inner ring, an eight-pointed star of two squares, eight strokes; one white flash, then it turns and fades.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c0410", "#3a0c26", "#d0283e", "#ff8a98", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const draw0 = Math.min(1, t / 0.24);                         // 그려지는 정도
  const fl = t > 0.24 && t < 0.31 ? 1 - (t - 0.24) / 0.07 : 0; // 번쩍
  const fade = k < 0.55 ? 1 : Math.max(0, 1 - (k - 0.55) / 0.42);
  const rot = -Math.PI / 2 + 0.5 * ease.outCubic(k);           // 천천히 돈다
  const sc = 1 + 0.06 * ease.outCubic(Math.min(1, t / 0.3));
  const R1 = 29 * sc, R2 = 21 * sc;
  // 고리 사이 먹 띠 (어둡게)
  sarc(p, (R1 + R2) / 2, (R1 - R2) / 2, rot, rot + Math.PI * 2 * ease.outCubic(draw0), C[0], 0.55 * fade);
  // 바깥 고리: 붓으로 한 바퀴
  const sw = ease.outCubic(draw0) * Math.PI * 2;
  sarc(p, R1, 1.3, rot, rot + sw, fl > 0 ? WHITE : C[2], fade);
  if (draw0 < 1) {                                             // 붓끝이 지나가는 자리의 흰 점
    const bx = Math.cos(rot + sw) * R1, by = Math.sin(rot + sw) * R1;
    p.disc(bx, by, 1.6, WHITE, 1);
  }
  // 안쪽 고리 (조금 늦게)
  const d1 = Math.min(1, Math.max(0, (t - 0.06) / 0.2));
  if (d1 > 0) sarc(p, R2, 0.9, rot + Math.PI, rot + Math.PI + ease.outCubic(d1) * Math.PI * 2, fl > 0 ? WHITE : C[3], 0.85 * fade);
  // 여덟 획: 고리 사이를 잇는 짧은 붓질
  const d2 = Math.min(1, Math.max(0, (t - 0.1) / 0.16));
  for (let i = 0; i < 8; i++) {
    const a = rot + i * Math.PI / 4 + Math.PI / 8, q = Math.min(1, d2 * 8 - i);
    if (q <= 0) continue;
    const ca = Math.cos(a), sa = Math.sin(a);
    bline(p, ca * (R2 + 1.5), sa * (R2 + 1.5), ca * (R2 + 1.5 + (R1 - R2 - 3) * q), sa * (R2 + 1.5 + (R1 - R2 - 3) * q), fl > 0 ? WHITE : C[3], 0.9 * fade);
  }
  // 겹친 두 네모 (팔각 별): 반대로 돈다
  const d3 = Math.min(1, Math.max(0, (t - 0.12) / 0.16));
  if (d3 > 0) {
    for (let s = 0; s < 2; s++) {
      const b = -rot * 0.6 + s * Math.PI / 4;
      for (let j = 0; j < 4; j++) {
        const a0 = b + j * Math.PI / 2, a1 = a0 + Math.PI / 2;
        const x0 = Math.cos(a0) * (R2 - 2), y0 = Math.sin(a0) * (R2 - 2);
        const x1 = Math.cos(a1) * (R2 - 2), y1 = Math.sin(a1) * (R2 - 2);
        bline(p, x0, y0, x0 + (x1 - x0) * d3, y0 + (y1 - y0) * d3, fl > 0 ? C[3] : C[2], 0.75 * fade);
      }
    }
  }
  // 가운데: 먹이 고였다가 번쩍
  p.disc(0, 0, 5 * sc, C[0], 0.5 * fade);
  if (fl > 0) { p.disc(0, 0, 3 + 3 * fl, C[3], 0.5 * fl); p.disc(0, 0, 1.5 + 1.5 * fl, WHITE, 0.9 * fl); }
}
