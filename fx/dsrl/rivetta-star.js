// 리베타: 에이스의 격추 표시 별 (0.9초). 바닥 패턴 '정면 돌파'에 들어설 때와 기체를 노려 급강하하기 직전.
// 빨간 오각 별(금 테)이 크게 내리찍히듯 작아지며 박히고(하얀 한 칸), 금 고리가 퍼지고, 별 끝 다섯에서 금 반짝임이 튀고, 별은 반짝이다 사라진다
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL rivetta ace star", desc: "An ace's kill-mark star: a red five-point star with a gold rim slams in from large, a white hero frame, a golden ring spreads, sparkles fly from the five tips, then it glints and fades.",
  tags: ["dsrl", "emblem", "steampunk", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0810", "#a8141e", "#ff3a3a", "#ff9a8a", "#ffffff"], gold: ["#4a2e08", "#a8741a", "#ffcc4a", "#fff0b0", "#ffffff"], seed: 3 },
};

// 오각 별 안인가 (꼭짓점이 위, 바깥 반지름 R, 안쪽 0.4R). 열 꼭짓점 다각형의 짝수-홀수 판정
const inStar = (x, y, R) => {
  const pts = [];
  for (let i = 0; i < 10; i++) { const a = -Math.PI / 2 + i * Math.PI / 5, r = i % 2 ? R * 0.42 : R; pts.push([Math.cos(a) * r, Math.sin(a) * r]); }
  let inside = false;
  for (let i = 0, j = 9; i < 10; j = i++) {
    const [xi, yi] = pts[i], [xj, yj] = pts[j];
    if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
  }
  return inside;
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), G = fit(o.gold, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  const land = 0.16;
  const sc = t < land ? 2.2 - 1.2 * ease.inCubic(t / land) : 1 + 0.06 * Math.sin(Math.min(1, (t - land) / 0.15) * Math.PI);
  const fade = k > 0.65 ? 1 - (k - 0.65) / 0.32 : 1;
  const Rs = 13 * sc;
  const hero = t >= land && t < land + 0.05;
  const lim = Math.ceil(Rs + 2);
  for (let y = -lim; y <= lim; y++) for (let x = -lim; x <= lim; x++) {
    if (!inStar(x, y, Rs + 1.4)) continue;
    const rim = !inStar(x, y, Rs - 1.0);
    const lit = x + y * 0.6 < -1;
    p.blend(x, y, hero ? WHITE : rim ? (lit ? G[3] : G[2]) : (lit ? C[3] : C[2]), fade);
  }
  // 금 고리
  const rs = clamp((t - land) / 0.35);
  if (rs > 0 && rs < 1) {
    const rr = 12 + 22 * ease.outCubic(rs);
    for (let a = 0; a < Math.PI * 2; a += 0.03) p.blend(Math.round(Math.cos(a) * rr), Math.round(Math.sin(a) * rr), rs < 0.25 ? WHITE : G[3], 0.85 * (1 - rs));
  }
  // 별 끝 반짝임
  for (let i = 0; i < 5; i++) {
    const a = -Math.PI / 2 + i * (Math.PI * 2) / 5, st = land + R.range(0, 0.08), s = clamp((t - st) / 0.4);
    if (s <= 0 || s >= 1) continue;
    const d = 14 + 14 * ease.outQuart(s), x = Math.round(Math.cos(a) * d), y = Math.round(Math.sin(a) * d);
    const arm = Math.round(3 * (1 - s)) + 1;
    for (let j = -arm; j <= arm; j++) { p.blend(x + j, y, j === 0 ? WHITE : G[3], 1 - s); p.blend(x, y + j, j === 0 ? WHITE : G[3], 1 - s); }
  }
}
