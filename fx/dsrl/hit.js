// 탄 명중: 작은 별빛 반짝임과 대각선으로 짧게 튀는 빛 점 네 개. 대칭, 무작위 없음.
// 흰 심지 → 연분홍 → 붉은 테. 끝은 진짜 알파로 옅어진다.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL hit", desc: "A tiny clean hit glint: a white plus star that shrinks, and four symmetric diagonal sparks.", tags: ["dsrl", "impact", "one-shot"],
  size: [24, 24], origin: [12, 12], duration: 0.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#7a1626", "#ff6a5a", "#ffd0c0", "#ffffff"], seed: 2 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 4), k = t / meta.duration;
  if (k >= 0.95) return;
  const L = k < 0.15 ? 3 + 20 * k : 6 * Math.max(0, 1 - (k - 0.15) / 0.55);   // 별빛 팔 길이
  const sd = 2 + 7 * ease.outCubic(k), fade = 1 - k / 0.95;                    // 빛 점 거리
  paint(p, -12, -12, 12, 12, (x, y) => {
    const ax = Math.abs(x + 0.5), ay = Math.abs(y + 0.5);   // 가운데 칸(-1, -1) 기준
    if (L > 0.5 && (ax === 0 || ay === 0) && ax + ay <= L) {
      const q = (ax + ay) / Math.max(1, L);
      return [q < 0.3 ? WHITE : q < 0.65 ? C[2] : C[1], 1];
    }
    if (k < 0.4 && ax === 1 && ay === 1) return [C[2], 0.7];
    if (k > 0.08 && ax === ay) {
      const d = ax * Math.SQRT2;
      if (Math.abs(d - sd) < 0.75) return [k < 0.45 ? WHITE : C[2], Math.min(1, fade * 1.5)];
      if (d < sd && d > sd - 2.2) return [C[1], fade * 0.5];   // 짧은 꼬리
    }
  });
}
