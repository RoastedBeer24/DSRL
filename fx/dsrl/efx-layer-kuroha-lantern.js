// 쿠로하 겹 2 '여우의 혼례 행렬': 행렬이 들어오는 화면 끝에 여우불 등롱이 켜진다 (게임이 sp 로 예고 시간에 맞춘다).
// 0~0.25 불씨 하나가 깜빡이며 붙고, 둥근 종이 등롱 테두리(가로 살 셋)가 그려진다. 속에서 여우불이 일렁이며 차오르고
// 불티가 위로 날린다. 0.85~1.0 불이 확 부풀어 하얗게 번쩍이고(그 순간 행렬이 출발), 1.2초에 꺼진다. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

// 진짜 알파 타원 (안쪽 rin 비율부터 테 색)
const sell = (p, rx, ry, cin, cedge, edge, a) => p.each(-rx - 1, -ry - 1, rx + 1, ry + 1, (x, y, sx, sy) => {
  const d = Math.hypot(x / rx, y / ry);
  if (d > 1) return;
  p.blendPx(sx, sy, d > edge ? cedge : cin, a);
});
const sring = (p, R, w, c, a) => p.each(-R - w, -R - w, R + w, R + w, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - R);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL kuroha lantern", desc: "A paper lantern of foxfire lights at the screen edge: an ember catches, the round lantern frame draws in, the flame swells and flickers with rising sparks, then flares white and goes out.",
  tags: ["dsrl", "fire", "one-shot"],
  size: [80, 96], density: 2, origin: [40, 52], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0a14", "#8a2a1a", "#ff8a3a", "#ffd0a0", "#ffffff"], seed: 1, violet: "#b46aff" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), V = fit([o.violet], 1)[0];
  if (t >= meta.duration - 0.02) return;
  const frame = ease.outCubic(seg(t, 0.05, 0.3));
  const fill = ease.outCubic(seg(t, 0.15, 0.85));
  const flare = seg(t, 0.85, 1.0), out = seg(t, 1.0, 1.18);
  const fade = 1 - out;
  const flash = t >= 1.0 && t < 1.07;
  const RX = 9, RY = 11;
  // 등롱 몸통: 반투명 종이 (속불이 비친다)
  if (frame > 0) {
    sell(p, RX * frame + 0.01, RY * frame + 0.01, C[0], C[2], 0.84, 0.9 * fade);
    // 테두리와 가로 살
    for (let k = -1; k <= 1; k++) {
      const y = k * RY * 0.5 * frame, hw = RX * Math.sqrt(1 - (k * 0.5) ** 2) * frame;
      bline(p, -hw + 1, y, hw - 1, y, C[1], 0.8 * fade);
    }
    // 위아래 테 (검은 옻칠)
    for (let x = -4 * frame; x <= 4 * frame; x += 0.5) {
      p.blend(x, -RY * frame - 1.5, C[1], fade); p.blend(x, -RY * frame - 0.5, C[0], fade);
      p.blend(x, RY * frame + 0.5, C[0], fade); p.blend(x, RY * frame + 1.5, C[1], fade);
    }
  }
  // 속불: 일렁이는 여우불 (주황 속, 보랏빛 끝)
  const fr = (2 + 4.5 * fill + 2 * ease.outCubic(flare)) * fade;
  if (fr > 0.3) {
    const wob = Math.sin(t * 31) * 0.8;
    p.disc(wob * 0.4, 1, fr * 1.15, V, 0.45);
    p.disc(wob * 0.5, 1, fr, C[2], 0.95);
    p.disc(wob * 0.7, 0, fr * 0.68, C[3], 0.95);
    p.disc(wob, -fr * 0.55, fr * 0.42, C[3], 0.9);                     // 불꽃 끝
    p.disc(wob * 0.8, 0.5, fr * 0.32, flash ? WHITE : C[4], 0.95);
  }
  // 불씨: 처음 붙을 때 깜빡임
  if (t < 0.2 && Math.floor(t * 30) % 2 === 0) p.disc(0, 0, 1.2, WHITE, 1);
  // 불티: 위로 날린다
  for (let i = 0; i < 7; i++) {
    const st = 0.2 + rand(i, 2) * 0.7, k = (t - st) / 0.45;
    if (k < 0 || k > 1) continue;
    const x = (rand(i, 3) - 0.5) * 12 + Math.sin(k * 6 + i) * 2, y = -RY * 0.6 - k * (12 + rand(i, 4) * 8);
    p.blend(x, y, k < 0.4 ? C[3] : rand(i, 5) < 0.5 ? V : C[2], 1 - k);
  }
  // 번쩍: 행렬이 출발할 때 둘레로 퍼지는 고리
  if (t > 0.98) {
    const k = seg(t, 0.98, 1.18), R = 10 + 10 * ease.outCubic(k);
    sring(p, R, 1.5, flash ? WHITE : C[3], 1 - k);
  }
}
