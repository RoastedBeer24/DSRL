// 마이트(스핑크스 판관)의 니힐 메아리: 균열 너머에서 떠오르는 보랏빛 석판 (2.0초). 반쪽엔 앙크(산다), 반쪽엔 ✕(판결).
// 떠오름(0~0.3) → 기호가 새겨지고 테가 차오름 → 1.3초 판결 순간 하얗게 번쩍 → 금 가며 부서져 흩어진다.
// 앙크가 왼쪽(flip 이면 오른쪽). 색: palette(돌, 어두운 → 밝은), glyph(기호 빛), doom(✕)
import { fit, ease, clamp, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL maite tablet nihil echo", desc: "A violet stone tablet rises from a rift, an ankh carved on the left half and a cross on the right, its rim fills like a timer, flashes white at the verdict and crumbles away.",
  tags: ["dsrl", "rift", "one-shot"],
  size: [120, 140], density: 2, origin: [60, 64], duration: 2.0, loop: false, fps: 24, bg: "dark",
  options: {
    palette: ["#140a24", "#2a1848", "#4a2e78", "#6e4aa8", "#9a7ad0"],
    glyph: ["#5a2aa8", "#b47aff", "#e0c8ff", "#ffffff"], doom: ["#7a1a3a", "#ff4a8a", "#ffc0d8"], verdict: 1.3, seed: 6,
  },
};

const ANKH = ["..##..", ".#..#.", ".#..#.", "..##..", "######", "..##..", "..##..", "..##..", "..##.."];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.glyph, 4), X = fit(o.doom, 3), D = meta.duration, V = o.verdict;
  if (t >= D * 0.98) return;
  const R = new Rng(o.seed);
  const hw = 14, hh = 18;
  const kin = ease.outCubic(clamp(t / 0.3)), brk = clamp((t - V - 0.05) / (D - V - 0.1));
  const hot = clamp(1 - Math.abs(t - V) / 0.15);
  const oy = (1 - kin) * 10 + brk * brk * 16;
  const keep = (x, y) => {
    if (brk <= 0) return true;
    const h = ((x * 73856093) ^ (y * 19349663) ^ o.seed) >>> 0;
    return (h % 1000) / 1000 > brk * 1.2 - 0.1 + 0.15 * Math.abs(x) / hw;
  };
  const A = kin * (1 - clamp((brk - 0.5) / 0.5));
  // 돌판
  for (let y = -hh; y <= hh; y++) for (let x = -hw; x <= hw; x++) {
    if (!keep(x, y)) continue;
    const edge = Math.min(hw - Math.abs(x), hh - Math.abs(y));
    let col = y < -hh * 0.2 ? C[3] : C[2];
    if (edge < 1) col = C[0]; else if (edge < 2) col = C[4];
    p.blend(x, Math.round(y + oy), hot > 0 && edge < 2 ? WHITE : col, 0.92 * A);
  }
  // 차오르는 테 (위 가운데부터 양쪽으로)
  const fill = clamp((t - 0.2) / (V - 0.2));
  const per = hw + 2 * hh + hw;
  for (const sd of [-1, 1]) {
    let left = per * fill;
    const seg = [[0, -hh + 2, sd * (hw - 2), -hh + 2], [sd * (hw - 2), -hh + 2, sd * (hw - 2), hh - 2], [sd * (hw - 2), hh - 2, 0, hh - 2]];
    for (const [x0, y0, x1, y1] of seg) {
      const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0));
      for (let j = 0; j <= n && left > 0; j++, left--) {
        const x = Math.round(x0 + (x1 - x0) * j / n), y = Math.round(y0 + (y1 - y0) * j / n);
        if (keep(x, y)) p.blend(x, Math.round(y + oy), hot > 0 ? WHITE : G[2], 0.95 * A);
      }
    }
  }
  // 가운데 금 + 기호 (새겨지듯)
  const gk = clamp((t - 0.2) / 0.3) * A;
  for (let y = -hh + 3; y <= hh - 3; y++) if (keep(0, y)) p.blend(0, Math.round(y + oy), G[1], 0.6 * gk);
  const sx = o.flip ? 1 : -1;
  for (let j = 0; j < ANKH.length; j++) for (let i = 0; i < 6; i++) {
    if (ANKH[j][i] !== "#") continue;
    const x = -7 + i - 2, y = -9 + j * 2;
    for (let v = 0; v < 2; v++) if (keep(x, y + v)) p.blend(x, Math.round(y + v + oy), hot > 0 ? WHITE : (v ? G[2] : G[3]), gk);
  }
  for (let d = -5; d <= 5; d++) {
    for (const [x, y] of [[7 + d * 0.8, d * 1.2], [7 - d * 0.8, d * 1.2]]) {
      const xx = Math.round(x), yy = Math.round(y);
      if (keep(xx, yy)) { p.blend(xx, yy + Math.round(oy), hot > 0 ? WHITE : X[1], gk); p.blend(xx + 1, yy + Math.round(oy), X[0], 0.6 * gk); }
    }
  }
  // 부서진 조각
  if (brk > 0) for (let i = 0; i < 16; i++) {
    const x0 = R.range(-hw, hw), y0 = R.range(-hh, hh), vx = x0 * R.range(1.5, 3), vy = R.range(-20, 10);
    const tt = t - V, u = clamp(brk * 1.3);
    if (u >= 1) continue;
    p.rect(Math.round(x0 + vx * tt), Math.round(y0 + vy * tt + 90 * tt * tt + oy), 2, 2, C[R.int(2, 4)], 1 - u);
  }
}
