// 아스모: 사슬 마도서 개방 (1.4초). 원점이 마도서 가운데. 사슬로 X 자로 묶인 검보라 마도서가 떨며 사슬이 자홍으로 달아오르다가
// 사슬이 끊어져 고리가 튀고, 표지가 양쪽으로 활짝 펼쳐지며 속에서 자홍 빛과 룬 원이 솟고, 페이지가 흩날려 날아간다.
// 바닥 패턴의 시작(금서 해방)과 니힐 메아리(보랏빛으로 물들여)에 쓴다.
// 색: palette(자홍 빛, 어두운 → 밝은), cover(표지), brass(사슬·자물쇠), paper(페이지)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL asmo chained tome", desc: "A dark grimoire bound in an X of chains shudders as the chains glow magenta, the chains snap and links fly, the covers burst open with magenta light and a rune circle, and pages scatter.",
  tags: ["dsrl", "book", "arcane", "shadow", "one-shot"],
  size: [160, 144], density: 2, origin: [80, 76], duration: 1.4, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a1050", "#c0309a", "#ff5fd0", "#ffc0ec", "#ffffff"],
    cover: ["#12081c", "#2a1240", "#4a2470"], brass: ["#5a4628", "#a88a50", "#e0c890"], paper: ["#8a7458", "#c8b490", "#fff6e4"], seed: 9,
  },
};

const SNAP = 0.4, OPEN = 0.62;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), V = fit(o.cover, 3), B = fit(o.brass, 3), Pp = fit(o.paper, 3), D = meta.duration;
  if (t >= D - 0.01) return;
  const R = rng(o.seed);
  const fade = 1 - ease.inQuad(clamp((t - 0.95) / 0.45));
  const shake = t < SNAP ? Math.sin(t * 70) * 0.9 * (t / SNAP) : 0;
  if (t < SNAP) {
    // 닫힌 책 (앞에서 본 표지 20×26) + X 사슬 + 자물쇠
    const hot = t / SNAP;
    p.each(-11, -14, 11, 14, (x, y, sx, sy) => {
      x -= shake;
      if (Math.abs(x) > 10 || Math.abs(y) > 13) return;
      const edge = Math.abs(x) > 9 || Math.abs(y) > 12;
      let c = edge ? V[2] : (x + y < -8 ? V[2] : V[1]);
      if (x < -8) c = V[0];                                           // 책등
      if (!edge && Math.abs(Math.hypot(x, y) - 6) < 0.6) c = C[1];    // 표지의 문장 원
      p.blendPx(sx, sy, c, 1);
    });
    for (const sd of [-1, 1]) for (let i = -16; i <= 16; i++) {
      const x = i * 0.75 + shake, y = i * sd;
      const link = (i + 16) % 3 === 0;
      p.blend(x, y, hot > 0.5 && (i + Math.floor(t * 30)) % 4 === 0 ? C[3] : link ? B[2] : B[1], 1);
      if (hot > 0.3) p.light(x, y, C[2], 0.12 * hot);
    }
    p.rect(-2 + shake, -2, 5, 5, B[1]); p.px(0 + shake, 0, V[0]); p.px(0 + shake, 1, V[0]); p.px(-1 + shake, -2, B[2]);
    return;
  }
  // 끊어진 사슬 고리가 튄다
  for (let i = 0; i < 12; i++) {
    const a = R.range(0, Math.PI * 2), sp = R.range(30, 60), u = t - SNAP;
    const x = Math.cos(a) * sp * u, y = Math.sin(a) * sp * u + 70 * u * u;
    const f = clamp(1 - u / 0.7);
    if (f <= 0) continue;
    p.blend(x, y, B[2], f); p.blend(x + 1, y, B[1], f); p.blend(x, y + 1, B[1], f); p.blend(x + 1, y + 1, B[0], f); p.light(x, y, C[2], 0.15 * f);
  }
  if (t < SNAP + 0.1) p.each(-16, -16, 16, 16, (x, y, sx, sy) => { const d = Math.hypot(x, y); if (d < 15) p.blendPx(sx, sy, WHITE, 0.8 * (1 - d / 15) * (1 - (t - SNAP) / 0.1)); });
  // 펼쳐지는 표지와 페이지: 가운데 접힘에서 양쪽으로
  const op = ease.outBack(clamp((t - SNAP) / (OPEN - SNAP)));
  const half = 3 + 13 * op;
  p.each(-half - 2, -13, half + 2, 13, (x, y, sx, sy) => {
    const ax = Math.abs(x), q = ax / Math.max(half, 1), top = -10 - 2.5 * q * op, bot = 10 - 1.5 * q * op;
    if (ax > half + 1.5 || y < top - 1.5 || y > bot + 1.5) return;
    if (ax > half || y < top || y > bot) { p.blendPx(sx, sy, ax > half + 0.8 || y > bot + 0.8 ? V[0] : V[2], fade); return; }   // 표지 테
    // 페이지: 접힘(가운데)은 그늘, 가운데쯤이 밝고 바깥은 조금 어둡다. 글줄은 자홍으로 빛난다
    let c = ax < 1.2 ? V[1] : q < 0.25 ? Pp[0] : q < 0.8 ? Pp[1] : Pp[0];
    if (ax > 2.5 && ax < half - 2 && Math.abs(((y + 20) % 3.5) - 1.75) < 0.45) c = Math.sin(x * 1.3 + y + t * 20) > 0.3 ? C[3] : C[1];
    p.blendPx(sx, sy, c, fade);
  });
  // 속에서 솟는 자홍 빛과 룬 원
  const lt = clamp((t - SNAP) / 0.25) * fade;
  for (let i = 0; i < 10; i++) {
    const x = (i - 4.5) * 2.2, h = 10 + 10 * Math.sin(i * 1.7 + t * 9);
    for (let y = -14; y > -14 - h * lt; y--) p.blend(x, y, y < -14 - h * lt + 3 ? C[3] : C[2], 0.8 * lt * (1 - (-14 - y) / (h + 1)));
  }
  const rr = 6 + 10 * ease.outCubic(clamp((t - OPEN) / 0.4));
  if (t > OPEN) {
    const ra = fade * clamp((t - OPEN) / 0.15);
    for (let i = 0; i < 48; i++) {
      const a = i / 48 * Math.PI * 2 + t * 1.5, x = Math.cos(a) * rr, y = -22 + Math.sin(a) * rr * 0.45;
      p.blend(x, y, i % 6 === 0 ? WHITE : C[2], ra);
    }
    p.light(0, -22, C[2], 0.5 * ra);
  }
  p.light(0, -6, C[2], 0.6 * lt);
  // 흩날리는 페이지
  for (let i = 0; i < 7; i++) {
    const st = OPEN - 0.1 + i * 0.05, u = t - st;
    if (u < 0) continue;
    const sd = i % 2 ? 1 : -1, x = sd * (4 + R.range(20, 34) * u), y = -6 - R.range(26, 44) * u + 30 * u * u, f = clamp(1 - u / 0.75);
    if (f <= 0) continue;
    const sw = Math.sin(u * 14 + i) * 1.5;
    p.each(x - 3, y - 3, x + 3, y + 3, (xx, yy, sx, sy) => {
      const lx = xx - x, ly = yy - y;
      if (Math.abs(lx + ly * 0.3 * sw) > 2.2 || Math.abs(ly) > 2.8) return;
      p.blendPx(sx, sy, Math.abs(ly) < 0.6 ? C[2] : Pp[1], f);
    });
  }
}
