// 마법 왕국: 주문을 외울 때 시전자 밑에 깔리는 마법진 (under). 바깥 고리가 한 바퀴 그려지고,
// 고리 사이 띠에 룬 눈금이 돌며, 안쪽에 육망성(겹친 두 삼각형)이 새겨진다. 다 그려지면 한 번 번쩍이고
// 천천히 돌며 옅어진다. 1초. 색은 팔레트(어두운 → 밝은). 기본은 노엘의 연보랏빛 푸름, 금빛·푸름·보라는 변형.
import { fit, ease, WHITE } from "../../core/index.js";

const sarc = (p, r, w, a0, a1, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d >= w) return;
  let g = Math.atan2(y, x) - a0;
  g = ((g % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2);
  if (g > a1 - a0) return;
  p.blendPx(sx, sy, c, a * (1 - d / w));
});
const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL fantasy magic circle", desc: "A magic circle under the caster: the outer ring drawn around, rune ticks turning in the band, a hexagram scribed inside; one flash, then it turns and fades.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [72, 72], origin: [36, 36], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#10143a", "#2a3a9a", "#8a9aff", "#d0d8ff", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const dr = ease.outCubic(Math.min(1, t / 0.26));
  const fl = t > 0.26 && t < 0.33 ? 1 - (t - 0.26) / 0.07 : 0;
  const fade = k < 0.5 ? 1 : Math.max(0, 1 - (k - 0.5) / 0.46);
  const rot = 0.9 * k;                                          // 천천히 돈다
  const R1 = 30, R2 = 24, R3 = 19;
  // 고리 사이 띠: 옅은 빛
  sarc(p, (R1 + R2) / 2, (R1 - R2) / 2, rot - Math.PI / 2, rot - Math.PI / 2 + dr * Math.PI * 2, C[1], 0.3 * fade);
  // 바깥 고리 두 줄
  sarc(p, R1, 1.2, -Math.PI / 2, -Math.PI / 2 + dr * Math.PI * 2, fl ? WHITE : C[3], fade);
  sarc(p, R2, 0.9, Math.PI / 2, Math.PI / 2 + dr * Math.PI * 2, fl ? WHITE : C[2], 0.9 * fade);
  if (dr < 1) p.disc(Math.cos(-Math.PI / 2 + dr * Math.PI * 2) * R1, Math.sin(-Math.PI / 2 + dr * Math.PI * 2) * R1, 1.5, WHITE, 1);
  // 룬 눈금: 띠 안에서 돈다. 짧은 획 셋이 한 묶음
  const tk = Math.min(1, Math.max(0, (t - 0.1) / 0.2));
  for (let i = 0; i < 12; i++) {
    if (i / 12 > tk) continue;
    const a = rot * 1.6 + i * Math.PI / 6, ca = Math.cos(a), sa = Math.sin(a);
    const m = (R1 + R2) / 2, tx = -sa, ty = ca;
    const c = fl ? WHITE : C[3], al = 0.9 * fade;
    switch (i % 3) {
      case 0: bline(p, ca * (m - 2), sa * (m - 2), ca * (m + 2), sa * (m + 2), c, al); break;
      case 1: bline(p, ca * m - tx * 1.5, sa * m - ty * 1.5, ca * m + tx * 1.5, sa * m + ty * 1.5, c, al); p.blend(ca * (m + 1.5), sa * (m + 1.5), c, al); break;
      default: p.blend(ca * m, sa * m, c, al); p.blend(ca * m + tx * 1.5, sa * m + ty * 1.5, c, al * 0.7); p.blend(ca * m - tx * 1.5, sa * m - ty * 1.5, c, al * 0.7);
    }
  }
  // 육망성: 두 삼각형이 꼭짓점부터 그어진다. 반대로 돈다
  const hx = Math.min(1, Math.max(0, (t - 0.12) / 0.18));
  if (hx > 0) {
    for (let s = 0; s < 2; s++) {
      const b = -rot * 0.7 - Math.PI / 2 + s * Math.PI;
      for (let j = 0; j < 3; j++) {
        const a0 = b + j * Math.PI * 2 / 3, a1 = a0 + Math.PI * 2 / 3;
        const x0 = Math.cos(a0) * R3, y0 = Math.sin(a0) * R3, x1 = Math.cos(a1) * R3, y1 = Math.sin(a1) * R3;
        bline(p, x0, y0, x0 + (x1 - x0) * hx, y0 + (y1 - y0) * hx, fl ? WHITE : C[2], 0.8 * fade);
      }
    }
    sarc(p, R3 * 0.5, 0.8, 0, Math.PI * 2 * hx, fl ? WHITE : C[2], 0.7 * fade);
  }
  if (fl) { p.disc(0, 0, 3 + 3 * fl, C[3], 0.5 * fl); p.disc(0, 0, 1.5 + 1.5 * fl, WHITE, 0.9 * fl); }
}
