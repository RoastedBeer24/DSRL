// 폐허 도시: 홀로그램 전송 (순찰 안드로이드의 드론 자리가 맺힐 때 0.8초, FA-00 의 포대 드론이 나타날 때).
// 가로 주사선이 위에서 아래로 훑으며 네모 와이어 틀과 옅은 격자를 그려 내고, 칸 안에 픽셀 조각이 깜빡인다.
// 끝에 틀이 하얗게 번쩍이며 가운데로 접혀 사라진다(그 자리에서 드론이 쏜다). 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0)));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL scifi warp", desc: "A hologram materialising: a scanline sweeps down drawing a wire square and a faint grid, pixel fragments flicker inside, then the frame flashes white and folds into the centre.",
  tags: ["dsrl", "scifi", "spawn", "one-shot"],
  size: [88, 88], density: 2, origin: [44, 44], duration: 0.8, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06222a", "#107a8a", "#4ae8ff", "#b0f8ff", "#ffffff"], seed: 3 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const H = 12;
  const scan = ease.inOutQuad(Math.min(1, t / 0.45));            // 주사선 진행
  const sy = -H - 2 + (2 * H + 4) * scan;
  const fold = k > 0.82 ? ease.inCubic((k - 0.82) / 0.16) : 0;  // 끝에 접힘
  const h = H * (1 - fold), fl = k > 0.82 && k < 0.9;
  const c1 = fl ? WHITE : C[3], al = 0.9;
  // 틀: 주사선이 지나간 만큼만 세로 변이 그려진다
  const yb = Math.min(h, sy);
  if (yb > -h) {
    bline(p, -h, -h, -h, yb, c1, al); bline(p, h, -h, h, yb, c1, al);
    bline(p, -h, -h, h, -h, c1, al);
    if (sy >= h) bline(p, -h, h, h, h, c1, al);
  }
  // 귀퉁이 강조 (밝은 점)
  if (scan >= 1) for (const [x, y] of [[-h, -h], [h, -h], [-h, h], [h, h]]) { p.blend(x, y, WHITE, 1); p.blend(x * 1.18, y * 1.18, C[2], 0.7); }
  // 격자: 옅게
  if (fold < 1) for (let g = -h + 6; g < h; g += 6) {
    if (g < sy) bline(p, -h + 1, g, h - 1, g, C[1], 0.45);
    bline(p, g, -h + 1, g, Math.min(h - 1, sy), C[1], 0.45);
  }
  // 픽셀 조각: 두 프레임마다 자리가 바뀐다
  const fr = Math.floor(t * 15), Q = new Rng(o.seed * 17 + fr);
  if (fold < 1) for (let i = 0; i < 6; i++) {
    const x = Math.round(Q.range(-h + 2, h - 2)), y = Math.round(Q.range(-h + 2, h - 2));
    if (y > sy) continue;
    p.blend(x, y, Q.next() < 0.4 ? WHITE : C[2], 0.8);
    if (Q.next() < 0.5) p.blend(x + 1, y, C[2], 0.6);
  }
  // 주사선: 밝은 가로줄과 아래 옅은 띠
  if (scan < 1) {
    bline(p, -H - 3, sy, H + 3, sy, WHITE, 0.95);
    bline(p, -H - 1, sy - 1, H + 1, sy - 1, C[3], 0.5);
    bline(p, -H, sy - 2, H, sy - 2, C[2], 0.25);
  }
  if (fl) { p.disc(0, 0, 2.5, C[3], 0.6); p.blend(0, 0, WHITE, 1); }
}
