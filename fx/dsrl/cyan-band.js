// 시안: 화면 띠 일그러짐 (0.4초, 보기용). 화면 가로 한 띠가 잠깐 찢어진다.
// 1~2px 높이의 가는 주사선 토막들이 좌우로 어긋나 밀리고(분홍·청록 색 분리), 사이사이 흰 토막이 번쩍이며,
// 몇 프레임마다 모양이 확 바뀐다(지직). 진짜 알파로 옅게만 그려 아래 탄·기체를 가리지 않는다(탄은 게임이 맨 위에 그린다).
import { fit, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL cyan glitch band", desc: "A horizontal screen tear: thin scanline slivers shoved sideways with pink and cyan split, white sparks, the shape snapping every few frames.",
  tags: ["dsrl", "scifi", "glitch", "screen", "one-shot"],
  size: [560, 40], density: 2, origin: [280, 20], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#042028", "#0c6a78", "#3ee8f0", "#b4fcff", "#ffffff"],
    accent: ["#2a0620", "#8a1a62", "#ff5fc8", "#ffc4ec", "#ffffff"], seed: 4,
  },
};

const hl = (p, x0, x1, y, c, a) => { for (let x = Math.max(-140, Math.round(x0)); x <= Math.min(139, Math.round(x1)); x++) p.blend(x, y, c, a); };

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  // 지직: 3프레임마다 모양이 바뀐다
  const step = Math.floor(t * 30 / 2), Q = new Rng(o.seed * 41 + step);
  const fade = k < 0.15 ? 1 : 1 - (k - 0.15) / 0.82;
  const sh = Math.round(Q.range(-6, 6));
  for (let y = -9; y <= 9; y++) {
    if (Q.next() < 0.45) continue;
    const n = 1 + Math.floor(Q.next() * 2);
    for (let i = 0; i < n; i++) {
      const x0 = Q.range(-140, 120), w = Q.range(14, 70), off = sh + Math.round(Q.range(-3, 3));
      const edge = Math.abs(y) > 6 ? 0.5 : 1;
      // 색 분리: 분홍 토막과 청록 토막이 2~3px 어긋나 겹친다
      hl(p, x0 + off - 3, x0 + off + w * 0.5 - 3, y, A[2], 0.5 * fade * edge);
      hl(p, x0 + off + w * 0.5 + 3, x0 + off + w + 3, y, C[2], 0.5 * fade * edge);
      if (Q.next() < 0.3) hl(p, x0 + off + w * 0.3, x0 + off + w * 0.7, y, C[3], 0.55 * fade * edge);
    }
    // 흰 불꽃 토막
    if (Q.next() < 0.18) { const x = Q.range(-130, 130); hl(p, x, x + Q.range(2, 8), y, WHITE, 0.8 * fade); }
  }
  // 띠 위아래 경계: 가는 밝은 줄이 잠깐
  if (k < 0.5) { const x = Q.range(-140, 0); hl(p, x, x + 140, -10 + (step % 2), C[3], 0.3 * fade); hl(p, x + 40, x + 180, 9 - (step % 2), A[3], 0.3 * fade); }
}
