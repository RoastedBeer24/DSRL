// 리라의 작은 음표(반복): 음파 고리를 타고 도는 음표, 콘서트에 흩날리는 음표. 옵션 beam 이 1 이면 두 음표를 이은 ♫.
// 둥근 머리는 흰 심지 → 밝은 색 → 본색, 기둥과 깃발은 밝은 색. 한 바퀴에 한 번 반짝 커졌다 돌아온다.
import { fit, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra small note", desc: "A small upright music note (an eighth note, or two beamed notes), white core in the round head, bright stem and flag, a quick twinkle once per loop.",
  tags: ["dsrl", "music", "loop"],
  size: [36, 36], density: 2, origin: [16, 22], duration: 0.5, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#c0307a", "#ff6ab0", "#ffc0e0"], beam: 0 },
};

const head = (p, x, y, C, s) => {
  // 기울어진 타원 머리
  p.each(x - 4, y - 3, x + 3, y + 3, (xx, yy, px, py) => {
    const dx = xx + 0.5 - x, dy = yy + 0.5 - y, u = dx * 0.85 + dy * 0.5, v = -dx * 0.5 + dy * 0.85;
    const e = (u * u) / (2.6 * s) ** 2 + (v * v) / (1.8 * s) ** 2;
    if (e > 1) return;
    p.blendPx(px, py, e < 0.18 ? WHITE : e < 0.55 ? C[2] : e < 0.85 ? C[1] : C[0], 1);
  });
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 3), k = t / meta.duration, tw = Math.max(0, 1 - k * 4), s = 1 + 0.15 * tw;
  if (o.beam) {
    for (let y = -8; y <= 0; y++) { p.blend(-1, y, C[2], 1); p.blend(5, y - 1, C[2], 1); }
    for (let x = -1; x <= 5; x++) { p.blend(x, -8 - x / 6, x < 1 || tw > 0.4 ? WHITE : C[2], 1); p.blend(x, -7 - x / 6, C[1], 1); }
    head(p, -3, 1, C, s * 0.9); head(p, 3, 0, C, s * 0.9);
  } else {
    for (let y = -9; y <= 0; y++) p.blend(1, y, y < -7 ? WHITE : C[2], 1);
    const fl = [[2, -9], [3, -8], [4, -7], [4, -6], [4, -5], [3, -4]];
    for (const [x, y] of fl) p.blend(x, y, C[2], 1);
    head(p, -1, 1, C, s);
  }
  if (tw > 0.05) { const L = 1 + 3 * tw; for (let d = 1; d <= L; d++) { const a = tw * (1 - d / (L + 1)); p.blend(-5 - d, -6, C[2], a); p.blend(-5 + d, -6, C[2], a); p.blend(-5, -6 - d, C[2], a); p.blend(-5, -6 + d, C[2], a); } p.blend(-5, -6, WHITE, tw); }
}
