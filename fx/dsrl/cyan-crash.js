// 시안: 시스템 다운 (1.3초). 체력이 바닥나 마지막 패턴에 들어설 때 보스 자리에서, 오류 창 무리가 열릴 때 작게.
// 하얀 섬광 뒤 경고 판(분홍 테 + 붉은 머리띠 + 'SYSTEM DOWN' 글자)이 가로로 '팍' 펼쳐져 지직이고(줄마다 어긋남, 색 분리),
// 0.75초쯤 판이 네모 조각(2~4px)으로 부서져 사방으로 흩어지며 떨어진다. 둘레에 가로 찢김 줄이 튄다.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL cyan system down", desc: "A system crash: a white flash, an error panel with SYSTEM DOWN snaps open and glitches line by line, then shatters into square pixel shards that scatter and fall.",
  tags: ["dsrl", "scifi", "glitch", "one-shot"],
  size: [300, 232], density: 2, origin: [150, 88], duration: 1.3, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#2a0620", "#8a1a62", "#ff5fc8", "#ffc4ec", "#ffffff"],
    accent: ["#042028", "#0c6a78", "#3ee8f0", "#b4fcff", "#ffffff"],
    alarm: ["#2a0408", "#8a1020", "#ff4a5a", "#ffb0b8", "#ffffff"], seed: 9,
  },
};

const PW = 40, PH = 15;        // 판 반 너비·반 높이
const BREAK = 0.75;
const hl = (p, x0, x1, y, c, a) => { for (let x = Math.round(x0); x <= Math.round(x1); x++) p.blend(x, y, c, a); };
const vl = (p, x, y0, y1, c, a) => { for (let y = Math.round(y0); y <= Math.round(y1); y++) p.blend(x, y, c, a); };

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 5), R = fit(o.alarm, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const fr = Math.floor(t * 30), Q = new Rng(o.seed * 7 + fr);
  // 섬광
  if (t < 0.1) { const f = 1 - t / 0.1; p.disc(0, 0, 8 + 10 * (1 - f), WHITE, 0.8 * f); p.disc(0, 0, 18, C[3], 0.25 * f); }
  if (t < BREAK) {
    // 판이 가로로 펼쳐진다 (0.04~0.18): 먼저 가로줄, 다음 위아래로
    const sx = ease.outExpo(Math.min(1, Math.max(0, (t - 0.03) / 0.1)));
    const sy = ease.outCubic(Math.min(1, Math.max(0, (t - 0.1) / 0.1)));
    const hw = PW * sx, hh = Math.max(1, PH * sy);
    for (let y = -Math.round(hh); y <= Math.round(hh); y++) {
      // 줄마다 어긋남: 몇 프레임마다 몇 줄이 옆으로 밀린다
      const L = new Rng(o.seed * 3 + y * 17 + Math.floor(fr / 2));
      const off = L.next() < 0.2 ? Math.round(L.range(-5, 5)) : 0;
      const head = y < -hh + 5;
      const edge = Math.abs(y) === Math.round(hh);
      const base = head ? R[2] : C[0];
      hl(p, -hw + off, hw + off, y, edge ? C[3] : base, edge ? 0.95 : head ? 0.92 : 0.88);
      if (off) { hl(p, -hw + off - 2, -hw + off + 6, y, A[2], 0.5); hl(p, hw + off - 6, hw + off + 2, y, C[2], 0.5); }
    }
    vl(p, -Math.round(hw), -hh, hh, C[3], 0.95); vl(p, Math.round(hw), -hh, hh, C[3], 0.95);
    if (sy >= 1) {
      // 머리띠의 느낌표 칸과 글자
      p.text("SYSTEM DOWN", 0, -2, fr % 10 < 7 ? WHITE : C[3], { font: "mini", align: "center" });
      hl(p, -PW + 3, -PW + 3, -PH + 1, WHITE, 1); vl(p, -PW + 3, -PH + 1, -PH + 2, WHITE, 1);
      // 진행 막대: 덜 찬 채로 멈춰 깜빡인다 (먹통)
      hl(p, -PW + 6, PW - 6, PH - 4, C[1], 0.7);
      if (fr % 6 < 4) hl(p, -PW + 6, -PW + 6 + 30, PH - 4, C[2], 0.95);
      // 판 둘레 색 분리 겹테
      if (fr % 5 < 2) { hl(p, -PW - 2, PW - 2, -PH - 1, A[2], 0.5); hl(p, -PW + 2, PW + 2, PH + 1, C[2], 0.5); }
    }
  } else {
    // 부서짐: 판이 네모 조각으로 흩어지며 떨어진다
    const s = (t - BREAK) / (meta.duration - BREAK);
    const B = new Rng(o.seed * 101);
    for (let i = 0; i < 46; i++) {
      const x0 = B.range(-PW, PW), y0 = B.range(-PH, PH), sz = 2 + Math.floor(B.next() * 3);
      const vx = x0 * B.range(0.6, 1.4) + B.range(-8, 8), vy = y0 * B.range(0.8, 1.6) - B.range(4, 14);
      const g = 60 * s * s;
      const x = x0 + vx * ease.outCubic(s), y = y0 + vy * ease.outCubic(s) + g;
      const col = B.next() < 0.2 ? WHITE : B.next() < 0.5 ? C[2] : B.next() < 0.5 ? A[2] : R[2];
      const a = (1 - s) * (s < 0.1 ? 1 : 0.9);
      if (x < -74 || x + sz > 74 || y < -43 || y + sz > 71) continue;
      for (let j = 0; j < sz; j++) hl(p, x, x + sz - 1, Math.round(y) + j, col, a);
    }
  }
  // 가로 찢김 줄 (판 둘레)
  if (t > 0.08 && t < 1.1) for (let i = 0; i < 3; i++) {
    if (Q.next() < 0.4) continue;
    const y = Math.round(Q.range(-36, 36)), x = Q.range(-56, 20), w = Q.range(12, 36);
    hl(p, x - 2, x + w - 2, y, C[2], 0.35); hl(p, x + 2, x + w + 2, y, A[2], 0.35);
  }
}
