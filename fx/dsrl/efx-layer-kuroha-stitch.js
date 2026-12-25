// 쿠로하 겹 1 '균열 꿰매기': 가로로 길게 벌어지는 차원의 균열을 검은 부적이 꿰매 닫는다 (게임이 rot 로 기울이고 sp 로 예고 시간에 맞춘다).
// 0~0.35 가운데부터 양끝으로 들쭉날쭉한 균열이 찢어지며 벌어진다(검은 속, 붉은 테, 잔금).
// 0.3~0.8 부적이 꽂힐 일곱 자리에 붉은 X 꿰맴이 차례로 새겨진다. 0.85~1.0 균열이 팽팽히 달아오르고,
// 1.0 에 하얗게 번쩍이며 실이 당겨져 균열이 닫히고 먹 방울이 튄다. 1.3초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const L = 138, N = 7, GAP = 38;                                   // 균열 반 길이, 꿰맴 수와 간격 (youkai.gd KL 과 같게)
const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};
// 균열의 들쭉날쭉한 중심선: x 에서의 y 와 그 자리의 벌어진 반폭
const jag = (x) => {
  const i = Math.floor((x + L) / 9), f = (x + L) / 9 - i;
  const y0 = (rand(i, 7) - 0.5) * 5, y1 = (rand(i + 1, 7) - 0.5) * 5;
  return y0 + (y1 - y0) * f;
};

export const meta = {
  name: "DSRL kuroha stitch", desc: "A long jagged dimensional crack tears open from the middle, red X stitches appear along it one by one, it strains and glows, then snaps shut in a white flash with ink droplets.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [584, 88], density: 2, origin: [292, 44], duration: 1.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a0210", "#3a0c26", "#d0283e", "#ff8a98", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const open = ease.outCubic(seg(t, 0, 0.35));                    // 찢어진 길이
  const strain = seg(t, 0.82, 1.0);                                // 팽팽함
  const close = ease.inCubic(seg(t, 1.0, 1.12));                   // 닫힘
  const fade = 1 - seg(t, 1.05, 1.28);
  const flash = t >= 1.0 && t < 1.07;
  const reach = L * open;
  // 균열: 반폭은 가운데가 넓고 끝으로 가늘다
  for (let x = -reach; x <= reach; x += 0.5) {
    const u = Math.abs(x) / L;
    const w = (3.2 - 2.4 * u) * (1 - close) * (0.85 + 0.25 * strain) * Math.min(1, (reach - Math.abs(x)) / 10 + 0.25);
    const y = jag(x);
    if (w > 0.15) {
      for (let v = -w - 1.2; v <= w + 1.2; v += 0.5) {
        const d = Math.abs(v);
        if (d <= w) p.blend(x, y + v, flash ? WHITE : C[0], 0.95 * fade);            // 검은 속
        else p.blend(x, y + v, flash ? C[3] : strain > 0.4 ? C[3] : C[2], (0.9 - (d - w) * 0.5) * fade);   // 붉은 테
      }
    } else if (close > 0 && fade > 0) {
      p.blend(x, y, flash ? WHITE : C[3], 0.8 * fade);                              // 닫힌 자리의 실선
    }
  }
  // 잔금: 균열에서 비스듬히 뻗는 짧은 금 (벌어질 때만)
  for (let i = 0; i < 14; i++) {
    const x = (rand(i, 3) - 0.5) * 2 * L * 0.92;
    if (Math.abs(x) > reach - 4) continue;
    const s = rand(i, 4) < 0.5 ? -1 : 1, ln = 4 + rand(i, 5) * 6, k = (1 - close) * fade;
    if (k <= 0) continue;
    const y = jag(x);
    bline(p, x, y + s * 2, x + (rand(i, 6) - 0.5) * 8, y + s * (2 + ln), C[2], 0.6 * k);
  }
  // 꿰맴: 부적이 꽂힐 자리마다 X 자 (가운데부터 바깥으로 차례로)
  for (let i = 0; i < N; i++) {
    const x = (i - (N - 1) / 2) * GAP, ord = Math.abs(i - (N - 1) / 2) / ((N - 1) / 2);
    const q = ease.outBack(seg(t, 0.3 + ord * 0.32, 0.42 + ord * 0.32));
    if (q <= 0) continue;
    const y = jag(x), h = 4.5 * q * (1 - 0.5 * close), c = flash ? WHITE : strain > 0.5 && Math.floor(t * 20) % 2 ? WHITE : C[3];
    bline(p, x - h, y - h, x + h, y + h, c, 0.95 * fade);
    bline(p, x - h, y + h, x + h, y - h, c, 0.95 * fade);
    if (q > 0.9 && t < 0.95) p.blend(x, y, WHITE, 0.6);
  }
  // 닫힐 때: 먹 방울이 위아래로 튄다
  if (t > 1.0) {
    const k = seg(t, 1.0, 1.28);
    for (let i = 0; i < 18; i++) {
      const x = (rand(i, 11) - 0.5) * 2 * L * 0.95, s = rand(i, 12) < 0.5 ? -1 : 1;
      const y = jag(x) + s * (2 + ease.outCubic(k) * (6 + rand(i, 13) * 12));
      p.disc(x, y, 1.3 * (1 - k) + 0.3, rand(i, 14) < 0.3 ? C[2] : C[1], 0.9 * (1 - k));
    }
  }
}
