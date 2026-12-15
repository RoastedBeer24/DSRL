// 아스모: 룬 페이지 (1.0초. 게임이 sp 로 문장이 다 쓰일 때까지 늘인다). 원점이 사상 전파의 씨앗 자리.
// 낡은 양피지 한 장이 흔들리며 내려앉고, 자홍 문장(원 + 하트 꼬리 + 획)이 그려지며 빛난다. 그 뒤 종이가 잉크로 스며
// 가로로 흩어진다 (문장이 양옆으로 복제되어 퍼지는 방향). 색: palette(자홍, 어두운 → 밝은), paper(양피지), ink(먹빛)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";

export const meta = {
  name: "DSRL asmo rune page", desc: "A worn parchment page flutters down, a magenta sigil draws itself on it and glows, then the page soaks into ink that streams away sideways.",
  tags: ["dsrl", "ink", "arcane", "telegraph", "one-shot"],
  size: [60, 52], origin: [30, 28], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a1050", "#c0309a", "#ff5fd0", "#ffc0ec", "#ffffff"],
    paper: ["#6a5640", "#b8a07a", "#e8dcc0", "#fff6e4"], ink: ["#0c0612", "#1e0c2e", "#3a1a5a", "#7a4ac0"], seed: 4,
  },
};

const LAND = 0.38, SOAK = 0.68;

export function draw(p, t, o) {
  const C = fit(o.palette, 5), Pp = fit(o.paper, 4), I = fit(o.ink, 4), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D, R = rng(o.seed);
  // 종이 자리와 기울기
  const fall = ease.outCubic(clamp(k / LAND));
  const cy = -20 * (1 - fall), cx = Math.sin(k * 14) * 5 * (1 - fall);
  const tilt = Math.sin(k * 11) * 0.5 * (1 - fall) + 0.08;
  const c = Math.cos(tilt), s = Math.sin(tilt);
  const soak = ease.inQuad(clamp((k - SOAK) / (1 - SOAK)));
  const W = 7, H = 9;
  if (soak < 1) p.each(cx - 14, cy - 14, cx + 14, cy + 14, (x, y, sx, sy) => {
    const lx = (x - cx) * c + (y - cy) * s, ly = -(x - cx) * s + (y - cy) * c;
    if (Math.abs(lx) > W || Math.abs(ly) > H) return;
    // 잉크로 스민다: 가장자리부터 먹빛으로 먹혀 들어간다
    const eat = Math.max(Math.abs(lx) / W, Math.abs(ly) / H);
    if (eat > 1 - soak) { if (eat > 1.15 - soak * 0.9) p.blendPx(sx, sy, I[1], 1 - soak); return; }
    const edge = Math.abs(lx) > W - 1 || Math.abs(ly) > H - 1;
    let col = edge ? Pp[1] : (lx + ly) < -4 ? Pp[3] : Pp[2];
    if (!edge && Math.abs(ly - 6) < 0.5 && Math.abs(lx) < 4) col = Pp[0];          // 아래 글줄
    if (!edge && Math.abs(ly + 6) < 0.5 && Math.abs(lx + 1) < 3) col = Pp[0];      // 위 글줄
    p.blendPx(sx, sy, col, 1);
  });
  // 문장: 원 + 가운데 하트 꼬리 획. 내려앉으면서 그려지고 빛난다
  const draw_ = clamp((k - 0.2) / 0.3), glow = (1 - soak) * draw_;
  if (glow > 0) {
    const n = 28;
    for (let i = 0; i < n * draw_; i++) {
      const a = -Math.PI / 2 + i / n * Math.PI * 2, x = Math.cos(a) * 4.2, y = Math.sin(a) * 4.2;
      p.blend(cx + x * c - y * s, cy + x * s + y * c, C[2], glow);
    }
    for (let i = 0; i <= 8 * draw_; i++) {
      const y = -3 + i * 0.85, x = Math.sin(i * 0.9) * 1.2;
      p.blend(cx + x * c - y * s, cy + x * s + y * c, i > 6 ? C[3] : C[1], glow);
    }
    p.blend(cx, cy, WHITE, glow);
    p.light(cx, cy, C[2], 0.5 * glow);
  }
  // 스민 잉크가 양옆으로 흘러간다 (글자가 복제되어 퍼지는 쪽)
  if (k > SOAK - 0.05) {
    const u = clamp((k - SOAK + 0.05) / (1 - SOAK + 0.05));
    for (let i = 0; i < 14; i++) {
      const sd = i % 2 ? 1 : -1, sp = R.range(10, 26), yy = cy + R.range(-4, 4);
      const x = cx + sd * (2 + sp * ease.outCubic(u)), f = (1 - u) * (i < 6 ? 1 : 0.7);
      p.blend(x, yy, i % 3 ? I[2] : C[2], f); p.blend(x - sd, yy, I[1], 0.7 * f);
      if (i % 3 === 0) p.light(x, yy, C[2], 0.25 * f);
    }
  }
}
