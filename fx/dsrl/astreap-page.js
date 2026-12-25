// 아스트레아 순간이동(페이지 넘김): 몸 앞에 별자리가 수놓인 책장이 한 장 펼쳐졌다가 왼쪽 가장자리를 축으로 넘어가며 몸을 덮고,
// 다 넘어간 책장은 글자 점과 별가루로 흩어져 위로 사라진다. 떠날 때는 그대로, 나타날 때는 거꾸로 돌려 쓴다. 0.4초.
// 중심은 기체 판정점.
import { fit, ease, WHITE, clamp, Rng, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL astrea page turn", desc: "A pale page embroidered with a constellation unfolds in front of the body, turns over around its left edge to cover it, then dissolves into glyph dots and stardust drifting up.",
  tags: ["dsrl", "library", "teleport", "page", "one-shot"],
  size: [104, 128], density: 2, origin: [52, 68], duration: 0.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1c1840", "#3a3090", "#8a6ae0", "#c8b8ff", "#ece4ff", "#ffd060"], seed: 13 },
};

const PW = 22, PH = 30;           // 책장 크기
const STARS = [[0.25, 0.22], [0.55, 0.35], [0.4, 0.6], [0.75, 0.7], [0.6, 0.88]];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration, R = new Rng(o.seed);
  if (k >= 0.98) return;
  const TURN = 0.55;
  const sx0 = -PW / 2, top = -PH / 2 - 2;
  if (k < TURN + 0.08) {
    // 넘김: 각도 0 → PI. 보이는 폭 = cos 배. 뒷면은 어둡게
    const th = Math.PI * ease.inOutSine(clamp(k / TURN));
    const cw = Math.cos(th), back = cw < 0;
    const fade = 1 - clamp((k - TURN) / 0.08);
    const w = Math.abs(cw) * PW;
    // 넘어가는 동안 위아래 가장자리가 조금 휜다 (원근)
    const lift = Math.sin(th) * 3;
    for (let x = 0; x <= Math.ceil(w); x++) {
      const u = x / Math.max(1, w);                       // 축에서 바깥까지
      const xx = back ? sx0 - x : sx0 + x;
      const yt = top - lift * u, yb = top + PH + lift * u;
      for (let y = Math.floor(yt); y <= yb; y++) {
        const v = (y - yt) / (yb - yt);
        const edge = x >= w - 0.8 || y <= yt + 0.5 || y >= yb - 0.5;
        let c = back ? mix(C[1], C[2], 0.3 + 0.3 * u) : mix(C[4], C[3], 0.25 + 0.35 * u);
        if (edge) c = back ? C[2] : WHITE;
        // 앞면 글자 줄: 세 칸마다 한 줄, 빈칸이 군데군데
        if (!back && !edge && (y - Math.floor(yt)) % 4 === 2 && u > 0.12 && u < 0.88 && Math.sin(x * 2.3 + y * 1.7) > -0.35) c = C[2];
        p.blend(xx, y, c, 0.92 * fade);
      }
      // 앞면 별자리 자수(금실)
      if (!back) for (const [su, sv] of STARS) if (Math.abs(u - su) < 0.5 / Math.max(1, w)) p.blend(xx, yt + sv * (yb - yt), C[5], fade);
    }
    // 축(왼쪽 가장자리) 빛
    for (let y = top; y <= top + PH; y++) p.blend(sx0, y, C[3], 0.7 * fade);
    // 넘어가는 가장자리의 흰 빛줄
    const ex = back ? sx0 - w : sx0 + w;
    for (let y = top - lift; y <= top + PH + lift; y++) p.blend(ex, y, WHITE, 0.9 * fade * Math.sin(th + 0.3));
  }
  // 흩어짐: 책장 자리에서 글자 점과 별가루가 위로
  if (k > TURN - 0.1) {
    const q0 = clamp((k - (TURN - 0.1)) / (1 - TURN + 0.1));
    for (let i = 0; i < 46; i++) {
      const x0 = R.range(-PW, 0) + 0, y0 = R.range(top, top + PH), d = R.range(0, 0.3);
      const q = clamp((q0 - d) / (1 - d));
      if (q <= 0 || q >= 1) continue;
      const vx = R.range(-8, 8), vy = R.range(-26, -10);
      const x = x0 + PW / 2 - 6 + vx * ease.outQuad(q) + Math.sin(q * 7 + i) * 1.5, y = y0 + vy * ease.outQuad(q);
      const c = q < 0.15 ? WHITE : i % 4 === 0 ? C[5] : i % 2 ? C[3] : C[2];
      p.blend(x, y, c, 1 - q * q);
      if (i % 5 === 0) p.blend(x + 1, y, c, (1 - q) * 0.6);
    }
  }
}
