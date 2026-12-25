// 별의 도서관 아스트레아 겹 1 '취소선': 보이지 않는 깃펜이 화면을 왼쪽에서 오른쪽으로 그으며 줄을 긋는다 (flip 이면 반대로).
// 0~0.95 펜 끝(흰 빛, 금빛 꼬리)이 가로로 지나가며 옅은 보랏빛 점선을 남긴다(예고 광선과 겹침).
// 1.0 점선이 한꺼번에 굵은 보랏빛 획으로 번쩍이고, 1.05~1.4 획이 글자 가루로 부서져 흩어진다. 가운데가 원점, 폭 270.
import { fit, ease, WHITE, Rng, clamp, seg } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const W = 270;

export const meta = {
  name: "DSRL astrea strike", desc: "An unseen quill draws a dotted strikethrough across the screen, then it flashes into a bold violet stroke and crumbles into glyph dust.",
  tags: ["dsrl", "library", "arcane", "one-shot"],
  size: [576, 56], density: 2, origin: [288, 28], duration: 1.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0a3a", "#6a4ab8", "#a98bff", "#fff0c0", "#ffffff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const R = new Rng(o.seed);
  const pen = W * ease.inOutQuad(seg(t, 0.05, 0.9)) - W / 2;   // 펜 끝 자리
  const hit = seg(t, 0.98, 1.04), crumble = seg(t, 1.05, 1.38);
  // 점선: 펜이 지나간 자리
  if (t < 1.0) {
    for (let x = -W / 2; x <= pen; x += 0.5) {
      if (Math.floor((x + W / 2) / 3) % 2) continue;
      p.blend(x, 0, C[2], 0.55);
    }
    // 펜 끝: 흰 점과 금빛 꼬리, 작은 획 흔들림
    if (t > 0.05 && t < 0.95) {
      for (let j = 0; j < 10; j++) p.blend(pen - j * 1.2, -Math.sin(t * 40 + j) * 0.6, j < 2 ? WHITE : C[3], 1 - j / 10);
      p.blend(pen, -1, WHITE, 0.9); p.blend(pen + 1, -2, C[3], 0.7);
    }
  }
  // 굵은 획: 번쩍인 뒤 끝부터 가루로
  if (t >= 0.98) {
    for (let x = -W / 2; x <= W / 2; x += 0.5) {
      const gone = rnd(x) < crumble;
      if (gone) continue;
      const w = 1.6 * (1 - crumble * 0.5);
      for (let v = -w - 0.5; v <= w + 0.5; v += 0.5) {
        const d = Math.abs(v);
        p.blend(x, v, hit < 1 || d < w * 0.4 ? WHITE : d < w ? C[2] : C[1], (d < w ? 0.95 : 0.45) * (1 - crumble * 0.6));
      }
    }
    // 글자 가루: 짧은 꺾인 획이 위아래로 흩어진다
    for (let i = 0; i < 26; i++) {
      const bx = R.range(-W / 2, W / 2), vy = R.range(-16, 16), vx = R.range(-6, 6);
      const tt = t - 1.04 - R.range(0, 0.1);
      if (tt <= 0) continue;
      const s = clamp(tt / 0.32);
      if (s >= 1) continue;
      const x = bx + vx * tt, y = vy * tt * 2;
      p.blend(x, y, s < 0.3 ? C[3] : C[2], 1 - s);
      p.blend(x + 1, y + (i % 2 ? 1 : -1), C[2], (1 - s) * 0.7);
    }
  }
}

function rnd(x) { const s = Math.sin(Math.floor(x) * 12.9898) * 43758.5453; return s - Math.floor(s); }
