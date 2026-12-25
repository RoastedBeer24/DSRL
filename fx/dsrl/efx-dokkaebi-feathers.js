// 도깨비 장터 중간보스 그슨새: 검은 깃털 바람. 날개를 치는 순간 앞쪽 부채꼴로 검보랏빛 깃털이 흩날리고
// 바람결 두 줄이 휘어 지나간다. 오른쪽을 본다(게임이 쏘는 방향으로 돌린다). 0.7초.
// 깃털은 불투명 도트(어두운 깃 + 밝은 깃대), 바람결과 빛은 진짜 알파.
import { fit, ease, WHITE, Rng, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dokkaebi feathers", desc: "A wingbeat of black feathers: dark violet feathers scatter in a forward cone, tumbling and drifting, two wind streaks curl past. Faces right.",
  tags: ["dsrl", "dokkaebi", "wind", "one-shot"],
  size: [160, 144], density: 2, origin: [28, 72], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#120a22", "#3a2468", "#8a6ad8", "#d0c0ff", "#ffffff"], seed: 3 },
};

// 깃털 하나: (x, y), 방향 th, 길이 L
function feather(p, x, y, th, L, C, a) {
  const cx = Math.cos(th), cy = Math.sin(th), nx = -cy, ny = cx;
  for (let j = -L; j <= L; j += 0.5) {
    const w = 1.6 * Math.sin(Math.PI * (j + L) / (2 * L)) * (j > 0 ? 1 : 0.8);
    for (let v = -w; v <= w; v += 0.5) {
      const edge = Math.abs(v) > w - 0.6;
      p.blend(x + cx * j + nx * v, y + cy * j + ny * v, Math.abs(v) < 0.4 ? C[2] : edge ? C[1] : C[0], a * (edge ? 0.6 : 0.85));
    }
  }
  p.blend(x - cx * (L + 1), y - cy * (L + 1), C[2], a * 0.7);
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 날갯짓 순간
  if (t < 0.08) {
    const f = 1 - t / 0.08;
    p.disc(0, 0, 2 + 2 * f, C[3], 0.6 * f);
    p.glow(0, 0, 14, C[2], 0.6 * f);
  }
  // 바람결: 앞으로 휘며 지나가는 두 줄
  for (let s = -1; s <= 1; s += 2) {
    const u = clamp((t - 0.02) / 0.4);
    if (u <= 0 || u >= 1) continue;
    const head = 8 + 46 * ease.outCubic(u), tailL = 22 * (1 - u * 0.5);
    for (let x = Math.max(4, head - tailL); x <= head; x += 0.5) {
      const q = (head - x) / tailL;                          // 0 앞 → 1 꼬리
      const y = s * (6 + 0.004 * x * x * 1.2) * (0.6 + 0.4 * u);
      p.blend(x, y, q < 0.15 ? WHITE : q < 0.5 ? C[3] : C[2], (1 - q) * (1 - u) * 0.9);
    }
  }
  // 깃털: 앞쪽 부채꼴로 튀어 나가 감속하고, 흔들리며 가라앉는다
  for (let i = 0; i < 9; i++) {
    const a = R.range(-0.7, 0.7), sp = R.range(22, 44), life = R.range(0.7, 1), st = R.range(0, 0.08);
    const s = clamp((k - st) / life);
    if (s <= 0 || s >= 1) continue;
    const d = 4 + sp * ease.outQuart(s), sway = Math.sin(s * 9 + i) * 2.5 * s;
    const x = Math.cos(a) * d, y = Math.sin(a) * d + sway + 6 * s * s;
    feather(p, x, y, a + Math.sin(s * 7 + i * 2) * 1.2, R.range(2.5, 3.8), C, 1 - ease.inQuad(s));
    if (s < 0.4) p.light(x, y, C[2], 0.25 * (1 - s / 0.4));
  }
}
