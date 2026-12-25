// 룬 검기사: 룬 표식이 새겨질 때 (1초, 게임이 sp 로 맞춘다). 작은 고리가 한 바퀴 그려지고,
// 그 안에 룬 한 자(세로 획 + 갈래 획)가 붓끝 빛으로 한 획씩 새겨진다. 고리 바깥 네 귀퉁이에 꺾쇠가 돌아 들어오며
// 끝으로 갈수록 밝아지고, 마지막 프레임에 하얗게 차오른다(그 자리에서 터진다). 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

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
// 룬 획: [시작, 끝] 쌍. 세로 기둥과 갈래 (특정 문자를 본뜨지 않은 일반적인 모양)
const STROKES = [[[0, -7], [0, 7]], [[0, -3], [4, -7]], [[0, -3], [-4, -7]], [[0, 2], [4, 6]]];

export const meta = {
  name: "DSRL fantasy rune mark", desc: "A rune being carved: a small ring drawn around, then a stave rune scribed stroke by stroke with a bright nib, corner brackets turning in, brightening to white at the end.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [80, 80], density: 2, origin: [40, 40], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1430", "#1f3f9a", "#5a8aff", "#b8ccff", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const hot = Math.max(0, (k - 0.6) / 0.35);                    // 끝으로 갈수록 밝게
  const lc = hot > 0.7 ? WHITE : hot > 0.3 ? C[3] : C[2];
  // 고리
  const rg = ease.outCubic(Math.min(1, t / 0.25));
  sarc(p, 11, 1.0, -Math.PI / 2, -Math.PI / 2 + rg * Math.PI * 2, lc, 0.85);
  // 꺾쇠 넷: 바깥에서 돌며 들어온다
  const br = ease.outCubic(Math.min(1, t / 0.5)), ba = Math.PI / 4 + (1 - br) * 1.2, bd = 16 - 2 * br;
  for (let i = 0; i < 4; i++) {
    const a = ba + i * Math.PI / 2;
    sarc(p, bd, 0.9, a - 0.28, a + 0.28, C[3], 0.8 * br);
  }
  // 룬: 한 획씩, 붓끝에 하얀 점
  const per = 0.12, st0 = 0.22;
  STROKES.forEach(([[x0, y0], [x1, y1]], i) => {
    const q = Math.min(1, Math.max(0, (t - st0 - i * per) / per));
    if (q <= 0) return;
    const ex = x0 + (x1 - x0) * ease.outQuad(q), ey = y0 + (y1 - y0) * ease.outQuad(q);
    bline(p, x0, y0, ex, ey, lc, 1);
    if (q < 1) p.disc(ex, ey, 1.2, WHITE, 1);
  });
  // 가운데 빛: 마지막에 차오른다
  if (k > 0.88) { p.disc(0, 0, 3.5, C[3], 0.5); p.disc(0, 0, 2, WHITE, 0.95); }
}
