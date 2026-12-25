// 메아리: 탈이 비틀리는 순간 (0.5초). 흉내 낸 예고가 뒤집힐 때 탈 위에 뜬다.
// 하얀 번쩍임과 함께 탈 얼굴 위로 귀까지 찢어지는 커다란 먹색 웃음(흰 이빨 줄)이 벌어지고, 분홍·얼음빛으로 갈라진 잔상이 좌우로 어긋나며,
// 들쭉날쭉한 금이 사방으로 뻗는다. 끝에 웃음이 다시 오므라들며 사라진다.
// 색: palette(빛), ink(먹), split(색 분리)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL meari twist", desc: "A white flash, a huge ink grin with white teeth tearing open ear to ear, pink and ice chromatic echoes sliding apart, jagged cracks radiating.",
  tags: ["dsrl", "dokkaebi", "mask", "telegraph", "one-shot"],
  size: [104, 72], density: 2, origin: [52, 28], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#24202e", "#5a5a78", "#b8bcd4", "#eef0fa", "#ffffff"],
    ink: ["#14101c", "#2a2434", "#4a4258"], split: ["#ff6a9a", "#7ae8ff"],
  },
};

const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, c, a); }
};

// 웃음 초승달: 폭 w, 벌어짐 h. 안쪽이면 [깊이 0..1] 아니면 -1
const grin = (x, y, w, h) => {
  if (Math.abs(x) > w) return -1;
  const q = x / w, top = 2 - 3.2 * q * q - (Math.abs(q) > 0.7 ? (Math.abs(q) - 0.7) * 10 : 0), bot = 2 + h * (1 - q * q);
  if (y < top || y > bot) return -1;
  return (y - top) / Math.max(0.5, bot - top);
};

export function draw(p, t, o) {
  p = hd(p);
  const P = fit(o.palette, 5), I = fit(o.ink, 3), S = fit(o.split, 2), k = t / meta.duration;
  if (k >= 0.99) return;
  const open = ease.outBack(clamp(k / 0.35)) * (1 - ease.inQuad(clamp((k - 0.7) / 0.3)));
  const w = 7 + 13 * open, h = 1 + 6 * open, fade = 1 - clamp((k - 0.8) / 0.2);
  // 번쩍임 (처음 0.12초)
  if (k < 0.24) {
    const f = 1 - k / 0.24;
    p.each(-12, -12, 12, 12, (x, y, sx, sy) => { const d = Math.hypot(x, y * 1.2); if (d < 11) p.blendPx(sx, sy, WHITE, 0.85 * f * (1 - d / 11)); });
  }
  // 금: 가운데에서 들쭉날쭉 뻗는다
  const L = 8 + 16 * ease.outCubic(clamp(k / 0.4));
  for (let i = 0; i < 7; i++) {
    const a = -Math.PI / 2 + (i - 3) * 0.55 + (i % 2 ? 0.12 : -0.1);
    let px = Math.cos(a) * 5, py = Math.sin(a) * 5 + 2;
    for (let j = 1; j <= 4; j++) {
      const r = 5 + (L - 5) * j / 4, jj = (j % 2 ? 1 : -1) * (i % 3 === 0 ? 1.6 : 1.0);
      const x = Math.cos(a) * r - Math.sin(a) * jj, y = Math.sin(a) * r + Math.cos(a) * jj + 2;
      lineB(p, px, py, x, y, j < 3 ? P[3] : P[2], 0.85 * fade * (1 - j / 5)); px = x; py = y;
    }
  }
  // 색 분리 잔상: 분홍은 왼쪽, 얼음빛은 오른쪽으로 어긋난다
  const sp = 1 + 3 * ease.outCubic(clamp(k / 0.3)) * (1 - k);
  p.each(-w - 6, -4, w + 6, h + 4, (x, y, sx, sy) => {
    if (grin(x + sp, y, w, h) >= 0 && grin(x, y, w, h) < 0) p.blendPx(sx, sy, S[0], 0.8 * fade);
    else if (grin(x - sp, y, w, h) >= 0 && grin(x, y, w, h) < 0) p.blendPx(sx, sy, S[1], 0.8 * fade);
  });
  // 웃음: 먹색 속, 위 테에 흰 이빨, 아래 붉은 잇몸
  p.each(-w - 1, -2, w + 1, h + 3, (x, y, sx, sy) => {
    const g = grin(x, y, w, h);
    if (g < 0) return;
    const tooth = g < 0.28 && Math.floor((x + 40) / 2) % 2 === 0;
    p.blendPx(sx, sy, tooth ? P[4] : g > 0.8 ? S[0] : I[0], fade);
  });
  // 테두리: 웃음 둘레를 하얗게
  p.each(-w - 2, -3, w + 2, h + 4, (x, y, sx, sy) => {
    if (grin(x, y, w, h) >= 0) return;
    if (grin(x, y + 1, w, h) >= 0 || grin(x, y - 1, w, h) >= 0 || grin(x + 1, y, w, h) >= 0 || grin(x - 1, y, w, h) >= 0) p.blendPx(sx, sy, P[4], 0.9 * fade);
  });
}
