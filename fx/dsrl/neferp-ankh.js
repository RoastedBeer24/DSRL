// 네페르 앙크 광선의 발사 표시: 빛가루가 모여 금빛 앙크(고리 + 가로대 + 기둥)가 위에서 아래로 그려지고, 고리 안이 청록빛으로 차오른다.
// 0.4 지점에서 하얗게 번쩍(광선이 나가는 순간)하고, 앙크가 위로 조금 떠오르며 흩어진다. 0.5초. 중심은 가로대 가운데.
import { fit, ease, WHITE, Rng, clamp, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer ankh flash", desc: "Motes gather into a golden ankh drawn top to bottom, its loop fills with turquoise light, a white flash as the beam fires, then the ankh lifts and scatters.",
  tags: ["dsrl", "holy", "charge", "one-shot", "sun"],
  size: [64, 80], density: 2, origin: [32, 36], duration: 0.5, loop: false, fps: 30, bg: "dark",
  // 짙은 금, 금, 연금, 청록
  options: { palette: ["#a8600c", "#ffc030", "#fff0a0", "#5ae8d8"], seed: 9 },
};

// 앙크의 점들 (가로대 가운데가 0,0). 위에서 아래 순서
function ankhPts() {
  const pts = [];
  for (let i = 0; i < 28; i++) {            // 고리: 위가 둥근 물방울
    const a = -Math.PI / 2 + (i / 28) * TAU, rx = 4.2, ry = 5.6;
    pts.push([Math.cos(a) * rx, -6 + Math.sin(a) * ry, 0]);
  }
  for (let x = -8; x <= 8; x += 0.5) pts.push([x, 0, 1]);      // 가로대
  for (let y = 0; y <= 15; y += 0.5) pts.push([0, y, 2]);      // 기둥
  return pts;
}
const PTS = ankhPts();

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.98) return;
  const draw = ease.outCubic(clamp(k / 0.32)), fire = clamp((k - 0.4) / 0.1), out = clamp((k - 0.55) / 0.45);
  const lift = -5 * ease.outQuad(out), al = 1 - ease.inQuad(out);
  // 모여드는 빛가루
  if (k < 0.35) for (let i = 0; i < 12; i++) {
    const a = R.range(0, TAU), d0 = R.range(12, 18), d = d0 * (1 - ease.inQuad(k / 0.35));
    p.blend(Math.cos(a) * d, Math.sin(a) * d, i % 3 ? C[2] : C[3], 0.9);
  }
  // 고리 안 청록 빛
  const fill = clamp((k - 0.15) / 0.25) * al;
  p.each(-4, -12, 4, 0, (x, y, px, py) => {
    const q = Math.hypot((x + 0.5) / 3.4, (y + 0.5 + 6) / 4.8);
    if (q < 1) p.blendPx(px, py + Math.round(lift), fire > 0 && fire < 1 ? WHITE : C[3], fill * (0.35 + 0.4 * (1 - q)));
  });
  // 앙크: 그려진 만큼만. 두꺼운 테(짙은 금) 위에 금 몸, 가운데 연금
  const n = Math.floor(PTS.length * draw);
  for (let i = 0; i < n; i++) {
    const [x, y] = PTS[i], yy = y + lift;
    for (const [dx, dy] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) p.blend(x + dx, yy + dy, C[0], 0.7 * al);
  }
  for (let i = 0; i < n; i++) {
    const [x, y] = PTS[i], c = fire > 0 && fire < 1 ? WHITE : i > n - 4 ? WHITE : C[1];
    p.blend(x, y + lift, c, al);
  }
  for (let i = 0; i < n; i += 2) { const [x, y] = PTS[i]; p.blend(x, y + lift, C[2], 0.5 * al); }
  // 번쩍: 가로대 가운데에서 흰 섬광과 테
  if (fire > 0 && fire < 1) {
    p.disc(0, 0, 4 * (1 - fire) + 1, WHITE, 1 - fire);
    p.ring(0, -2, 6 + 10 * fire, 1, C[2], 1 - fire);
  }
  // 흩어지는 금가루
  if (out > 0) for (let i = 0; i < 10; i++) {
    const [x, y] = PTS[(i * 13) % PTS.length], v = R.range(3, 8);
    p.blend(x + R.range(-1, 1) * v * out, y + lift - v * out, C[2], 1 - out);
  }
}
