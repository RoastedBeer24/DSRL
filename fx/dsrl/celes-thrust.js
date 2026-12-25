// 셀레스 대시 '찌르기': 지나간 자리에 남는 베인 자국. 오른쪽이 진행 방향. 번쩍인 뒤 가늘어지며 사라진다.
// 양 끝이 뾰족한 렌즈 모양 빛: 흰 심지 → 연금빛 → 금빛 테. 위아래로 작은 빛 점 두 쌍이 대칭으로 벌어지고, 끝에는 진짜 알파로 옅어진다.
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes thrust", desc: "A clean slash mark along a dash: a pointed lens of light snaps open, thins and fades, with two symmetric pairs of glints.",
  tags: ["dsrl", "melee", "one-shot"],
  size: [60, 32], origin: [30, 16], density: 2, duration: 0.27, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 7 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.95) return;
  const open = k < 0.15 ? ease.outCubic(k / 0.15) : 1;
  const L = 13.5 * (0.7 + 0.3 * open) * (k < 0.55 ? 1 : 1 - (k - 0.55) * 0.6);
  const hw = Math.max(0.6, 3.4 * open * (k < 0.2 ? 1 : Math.pow(1 - (k - 0.2) / 0.75, 1.4)));
  const sh = 3 * ease.outCubic(k);                         // 자국이 진행 방향으로 조금 밀린다
  const fade = k < 0.6 ? 1 : 1 - (k - 0.6) / 0.35;
  const gd = 2 + 5 * ease.outCubic(k);                     // 빛 점이 벌어지는 거리
  paint(p, -15, -8, 15, 8, (x, y) => {
    const q = (x - sh) / L, ay = Math.abs(y);              // y 는 칸 중심 (… -0.5, 0.5 …): 두 줄 심지
    if (Math.abs(q) < 1) {
      const h = hw * (1 - q * q);
      if (ay < h + 0.5) {
        const v = ay / (h + 0.5);                          // 0 가운데 → 1 테
        const c = v < 0.4 ? WHITE : v < 0.7 ? C[3] : v < 0.9 ? C[2] : C[1];
        return [c, Math.min(1, fade * (v < 0.9 ? 1.2 : 0.8))];
      }
    }
    // 빛 점 두 쌍: x = ±5, 위아래 대칭
    if (k > 0.1 && k < 0.85 && Math.abs(Math.abs(x - sh) - 5) < 0.5 && Math.abs(ay - gd) < 0.5)
      return [k < 0.45 ? WHITE : C[2], Math.min(1, (1 - k) * 1.8)];
  });
}
