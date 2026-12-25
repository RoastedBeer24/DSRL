// 시안: 글리치 도착 표식 (0.55초. 게임이 sp 로 예고 시간에 맞춘다). 탄이 건너뛸 자리에 먼저 뜬다.
// 네 귀퉁이 꺾쇠가 분홍·청록으로 갈라져(색 분리) 지직이며 흔들리다가 점점 겹쳐 맞춰지고,
// 둘레에 픽셀 조각(1~3px 가로 토막)이 깜빡인다. 가운데에 옅은 네모(건너올 데이터 탄의 그림자).
// 끝에 하얗게 번쩍이며 가로로 찢어지는 줄이 튀고 사라진다(그 순간 탄이 나타난다).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL cyan glitch mark", desc: "A glitch target: corner brackets split into pink and cyan, jittering and slowly converging, pixel shards flicker around, then a white flash with a horizontal tear.",
  tags: ["dsrl", "scifi", "glitch", "ui", "one-shot"],
  size: [72, 44], density: 2, origin: [36, 22], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#042028", "#0c6a78", "#3ee8f0", "#b4fcff", "#ffffff"],
    accent: ["#2a0620", "#8a1a62", "#ff5fc8", "#ffc4ec", "#ffffff"], seed: 2,
  },
};

const hl = (p, x0, x1, y, c, a) => { for (let x = Math.round(x0); x <= Math.round(x1); x++) p.blend(x, y, c, a); };
const vl = (p, x, y0, y1, c, a) => { for (let y = Math.round(y0); y <= Math.round(y1); y++) p.blend(x, y, c, a); };

const brackets = (p, h, dx, dy, c, a) => {
  for (const [sx, sy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    const x = Math.round(sx * h + dx), y = Math.round(sy * h + dy);
    hl(p, Math.min(x, x - sx * 2), Math.max(x, x - sx * 2), y, c, a);
    vl(p, x, Math.min(y, y - sy * 2), Math.max(y, y - sy * 2), c, a);
  }
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const fr = Math.floor(t * 30), Q = new Rng(o.seed * 13 + fr);
  const inA = Math.min(1, t / 0.08);
  const conv = ease.inQuad(Math.min(1, k / 0.8));          // 0 → 1: 색 분리가 줄어든다
  const split = Math.round((1 - conv) * (2 + (fr % 3 === 0 ? 2 : 0)));
  const jy = fr % 4 === 1 && k < 0.7 ? (Q.next() < 0.5 ? -1 : 1) : 0;
  const h = 6 + Math.round(2 * (1 - ease.outCubic(Math.min(1, k / 0.5))));
  const flash = k > 0.84;
  if (!flash) {
    // 색 분리: 분홍은 왼쪽, 청록은 오른쪽으로 갈라졌다가 맞춰진다
    if (split) { brackets(p, h, -split, jy, A[2], 0.8 * inA); brackets(p, h, split, -jy, C[2], 0.8 * inA); }
    brackets(p, h, 0, 0, fr % 6 < 3 ? C[3] : WHITE, 0.95 * inA);
    // 가운데: 옅은 네모 그림자 (점점 또렷)
    const g = 0.15 + 0.4 * conv;
    for (let y = -2; y <= 2; y++) hl(p, -2, 2, y, Math.abs(y) === 2 ? C[2] : C[3], g * (Math.abs(y) === 2 ? 0.7 : 1));
    // 픽셀 조각: 프레임마다 자리가 바뀐다
    for (let i = 0; i < 5; i++) {
      const x = Math.round(Q.range(-13, 10)), y = Math.round(Q.range(-9, 9)), w = 1 + Math.floor(Q.next() * 3);
      if (Math.abs(x) < 4 && Math.abs(y) < 4) continue;
      hl(p, x, x + w - 1, y, Q.next() < 0.5 ? A[2] : C[2], 0.75 * inA);
    }
  } else {
    const f = (k - 0.84) / 0.14;
    // 번쩍임: 네모가 하얗게, 가로로 찢어지는 줄
    for (let y = -3; y <= 3; y++) hl(p, -3, 3, y, WHITE, 0.95 * (1 - f * 0.6));
    const L = 6 + 8 * ease.outCubic(f);
    hl(p, -L, L, -1, A[3], 0.8 * (1 - f)); hl(p, -L + 2, L + 2, 1, C[3], 0.8 * (1 - f));
    hl(p, -L - 3, -L, 0, WHITE, 0.7 * (1 - f)); hl(p, L, L + 3, 0, WHITE, 0.7 * (1 - f));
    brackets(p, h + Math.round(2 * f), 0, 0, WHITE, 0.9 * (1 - f));
  }
}
