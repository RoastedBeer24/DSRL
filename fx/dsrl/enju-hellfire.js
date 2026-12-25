// 엔쥬(꼬마 염라 판관): 지옥불이 확 치솟음 (0.9초). 업보의 추가 떨어진 자리, 지옥 수레바퀴가 불붙을 때, 저울 접시가 끓을 때.
// 바닥(y=0)에서 혀 모양 불길 여럿이 엇갈려 솟구쳤다가(밖은 진홍, 안은 주황, 심지는 노랑·흰빛) 흔들리며 잦아들고,
// 불티가 춤추며 떠오르고, 바닥에 붉은 불씨 고리가 잠깐 남는다.
// 색: palette(지옥불, 어두운 → 밝은)
import { fit, ease, clamp, Rng, WHITE, noise } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL enju hellfire burst", desc: "Hellfire bursting up from the ground: staggered tongues of flame, crimson outside and orange to yellow-white inside, swaying as they die down, embers dancing upward, a red ember ring left on the ground.",
  tags: ["dsrl", "underworld", "fire", "one-shot"],
  size: [104, 144], density: 2, origin: [52, 116], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0606", "#a0101a", "#ff4a1a", "#ffa030", "#fff0a0"], seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 불길 혀: 아래에서 솟아 오르는 가늘어지는 꼴. 높이는 빨리 솟고 천천히 잦아든다
  const tongues = [];
  for (let i = 0; i < 7; i++) {
    const x0 = (i - 3) * 3.2 + R.range(-1.2, 1.2), hmax = i === 3 ? 44 : R.range(18, 36), w = R.range(3.2, 5.2), st = R.range(0, 0.12), ph = R.range(0, 6);
    const u = clamp((t - st) / 0.16), down = clamp((t - st - 0.2) / 0.55);
    const h = hmax * ease.outBack(u) * (1 - ease.inQuad(down));
    if (h < 1) continue;
    tongues.push({ x0, h, w: w * (1 - down * 0.5), ph });
  }
  for (const layer of [0, 1, 2, 3]) {
    for (const g of tongues) {
      for (let y = 0; y >= -g.h; y -= 1) {
        const v = -y / g.h;                                  // 0 바닥 … 1 끝
        const sway = (noise(y * 0.18 + t * 9 + g.ph, o.seed) - 0.5) * 4 * v;
        const half = g.w * Math.pow(1 - v, 0.7) * (1 - layer * 0.26);
        if (half < 0.4) continue;
        const col = layer === 0 ? C[1] : layer === 1 ? C[2] : layer === 2 ? C[3] : (v < 0.35 ? WHITE : C[4]);
        for (let x = -half; x <= half; x += 1) p.blend(g.x0 + x + sway, y, col, 0.95);
      }
    }
  }
  // 불티
  for (let i = 0; i < 16; i++) {
    const x0 = R.range(-10, 10), vy = R.range(30, 60), st = R.range(0.05, 0.45), life = R.range(0.3, 0.5), ph = R.range(0, 6);
    const s = clamp((t - st) / life);
    if (s <= 0 || s >= 1) continue;
    const x = x0 + Math.sin(s * 8 + ph) * 3, y = -6 - vy * s;
    p.blend(x, y, s < 0.4 ? C[4] : C[3], 1 - s);
    p.blend(x, y + 1, C[2], 0.6 * (1 - s));
  }
  // 바닥의 불씨 고리
  const g = clamp((t - 0.04) / 0.7);
  if (g > 0 && g < 1) {
    const rx = 8 + 10 * ease.outCubic(g);
    for (let a = 0; a < Math.PI * 2; a += 0.08) {
      const x = Math.cos(a) * rx, y = Math.sin(a) * rx * 0.3;
      p.blend(x, y + 1, (Math.floor(a * 6) % 2) ? C[3] : C[2], 0.8 * (1 - g));
    }
  }
}
