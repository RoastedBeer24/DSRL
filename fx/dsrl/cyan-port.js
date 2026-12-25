// 시안: 방화벽 포트(틈) 열림 표시 (1.0초. 게임이 sp 로 벽 예고 시간에 맞춘다). 레이저 벽이 움직이기 전, 벽의 틈 자리에 뜬다.
// 가운데서 맞물려 있던 위아래 문짝(가로 막대 + 귀)이 '철컥' 벌어져 틈 높이(반 높이 h)까지 열리고,
// 틈 안에 진행 방향을 가리키는 꺾쇠 셋(>>>)이 차례로 흐른다. 끝에 문짝이 하얗게 한 번 번쩍인다(벽이 움직이기 시작).
// 오른쪽이 진행 방향 (flip 으로 왼쪽). 색: palette(청록), accent(분홍).
import { fit, ease, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL cyan firewall port", desc: "A firewall port opening: two clamped gate bars snap apart to the gap height, chevrons stream through toward the sweep direction, a white blink as the wall moves.",
  tags: ["dsrl", "scifi", "ui", "one-shot"],
  size: [72, 144], density: 2, origin: [36, 72], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#042028", "#0c6a78", "#3ee8f0", "#b4fcff", "#ffffff"],
    accent: ["#2a0620", "#8a1a62", "#ff5fc8", "#ffc4ec", "#ffffff"], h: 22, seed: 1,
  },
};

const hl = (p, x0, x1, y, c, a) => { for (let x = Math.round(x0); x <= Math.round(x1); x++) p.blend(x, y, c, a); };
const vl = (p, x, y0, y1, c, a) => { for (let y = Math.round(y0); y <= Math.round(y1); y++) p.blend(x, y, c, a); };

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const H = o.h;
  const op = ease.outBack ? ease.outBack(Math.min(1, Math.max(0, (t - 0.08) / 0.3))) : ease.outCubic(Math.min(1, Math.max(0, (t - 0.08) / 0.3)));
  const y = Math.min(H + 1, 2 + (H - 2) * op);
  const fin = k > 0.86;
  const inA = Math.min(1, t / 0.06);
  const bc = fin ? WHITE : C[3];
  // 문짝: 가로 막대(폭 13) + 양끝 귀(세로 3px) — 위는 아래로, 아래는 위로 귀가 꺾인다
  for (const s of [-1, 1]) {
    const yy = Math.round(s * y);
    hl(p, -6, 6, yy, bc, 0.95 * inA);
    hl(p, -5, 5, yy + s, C[2], 0.5 * inA);
    vl(p, -7, Math.min(yy, yy - s * 3), Math.max(yy, yy - s * 3), bc, 0.9 * inA);
    vl(p, 7, Math.min(yy, yy - s * 3), Math.max(yy, yy - s * 3), bc, 0.9 * inA);
    p.blend(-7, yy, WHITE, inA); p.blend(7, yy, WHITE, inA);
    // 문짝 바깥: 벽이 이어지는 자리에 짧은 눈금 셋
    for (let j = 1; j <= 3; j++) p.blend(0, yy + s * (2 + j * 3), A[2], (0.7 - j * 0.15) * inA);
  }
  // 틈 안: 진행 방향 꺾쇠 셋이 차례로 흐른다 (열린 뒤)
  if (op > 0.6) {
    const ph = (t * 3) % 1;
    for (let i = 0; i < 3; i++) {
      const cx = -8 + i * 6 + ph * 6, a = (1 - Math.abs(cx) / 12) * (fin ? 0.4 : 0.85);
      if (a <= 0) continue;
      const col = i === 2 ? WHITE : A[2];
      for (let j = 0; j <= 3; j++) { p.blend(Math.round(cx - j), -j, col, a); p.blend(Math.round(cx - j), j, col, a); }
    }
  }
  // 번쩍임
  if (fin) {
    const f = (k - 0.86) / 0.12;
    vl(p, 0, -y + 2, y - 2, WHITE, 0.35 * (1 - f));
  }
}
