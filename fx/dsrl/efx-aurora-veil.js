// 오로라 빙하 성채 시그리 '오로라': 화면 위쪽에 오로라 커튼이 일렁인다. 세로 결이 진 빛의 띠가 물결치며
// 아래로 흘러내리듯 번지고(초록 → 청록 → 끝자락 보라), 옅어지며 사라진다. 빛의 띠가 내려올 때마다 겹쳐 부른다. 1.8초.
// 망점 없이 진짜 알파, 탄보다 훨씬 옅게(아래층 배경 빛).
import { fit, ease, clamp, noise2 } from "../../core/index.js";

export const meta = {
  name: "DSRL aurora veil", desc: "An aurora curtain across the top of the screen: vertically streaked bands of green, cyan and a violet hem, rippling and flowing down, fading out.",
  tags: ["dsrl", "aurora", "one-shot"],
  size: [272, 128], origin: [136, 0], duration: 1.8, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#3a1a6a", "#7a4ad8", "#2ad8c8", "#6aff9a", "#e8fff0"], seed: 3 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const env = Math.sin(Math.PI * clamp(k / 0.98)) ** 1.3;
  const sd = o.seed || 0;
  p.each(-136, 0, 135, 127, (x, y, sx, sy) => {
    // 띠의 위쪽 선: 굽이치는 물결
    const top = 22 + 10 * Math.sin(x * 0.03 + t * 1.6 + sd) + 6 * Math.sin(x * 0.071 - t * 2.3);
    const len = 46 + 14 * noise2(x * 0.02, t * 0.6, sd) + 30 * ease.outCubic(k);
    const v = (y - top) / len;                                         // 0 위 가장자리 → 1 끝자락
    if (v < 0 || v > 1) return;
    // 세로 결: 가는 빛줄기가 흔들린다
    const streak = 0.55 + 0.45 * Math.sin(x * 0.9 + Math.sin(x * 0.13 + t * 3) * 3);
    const a = Math.min(0.8, (v < 0.08 ? v / 0.08 : Math.pow(1 - v, 0.6)) * (0.35 + 0.65 * streak) * env * 0.85);
    if (a < 0.02) return;
    const c = v < 0.1 ? C[4] : v < 0.45 ? C[3] : v < 0.75 ? C[2] : C[1];
    p.blendPx(sx, sy, c, a);
  });
}
