// 시오리의 혼 등롱(반복): 위에서 끈에 매달린 둥근 종이 등롱. 검은 위·아래 테, 대나무 살이 가로로 지나고,
// 속에서 타는 푸른 혼불이 종이를 비춰 가운데는 차가운 흰빛, 가장자리는 따뜻한 등롱 빛으로 물든다.
// 불이 일렁일 때마다 종이 밝기가 흔들리고, 아래에 매단 붉은 술이 살랑인다.
import { fit, WHITE, clamp, mix, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL shiori lantern", desc: "A round paper lantern hanging on a string, looping: black rims, bamboo ribs across, a blue soul flame inside lighting the paper cool white at the heart and warm amber at the edges, the light breathing with the flame, a red tassel swaying below.",
  tags: ["dsrl", "lantern", "ghost", "soul", "loop"],
  size: [56, 96], density: 2, origin: [28, 40], duration: 0.8, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a1030", "#2040a0", "#5a8aff", "#b0d0ff", "#ffffff"], warm: ["#3a1004", "#a8400c", "#ff8a2a", "#ffd090", "#fff4e0"], red: "#ff4a6a", dark: "#1a1014" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), W = fit(o.warm, 5), ph = (t / meta.duration) * Math.PI * 2;
  const flick = 0.5 + 0.5 * Math.sin(ph * 2) * 0.6 + 0.2 * Math.sin(ph * 3 + 1);
  const rx = 8, ry = 10;
  // 끈
  p.line(0, -19, 0, -ry - 2, hex(o.dark), 1);
  // 종이 몸
  p.each(-rx - 1, -ry - 1, rx + 1, ry + 1, (x, y, sx, sy) => {
    const q = Math.hypot(x / rx, y / ry);
    if (q > 1) return;
    const rib = ((Math.floor(y) % 4) + 4) % 4 === 1 && Math.abs(y) < ry - 1;
    // 속 불빛: 가운데(조금 아래)가 차가운 흰빛, 바깥으로 갈수록 등롱 빛
    const lc = Math.hypot(x / rx, (y - 2) / ry) / (0.75 + 0.15 * flick);
    let c;
    if (lc < 0.35) c = WHITE;
    else if (lc < 0.55) c = C[3];
    else if (lc < 0.8) c = W[3];
    else c = W[2];
    if (q > 0.8) c = W[1];
    if (q > 0.93) c = W[0];
    if (rib) c = q > 0.7 ? W[0] : mix(c, W[1], 0.55);
    // 왼쪽 위가 밝다
    if (x < -rx * 0.4 && y < -ry * 0.3 && !rib && q > 0.6) c = W[4];
    p.blendPx(sx, sy, c, 1);
  });
  // 속의 혼불 (종이 너머로 비치는 혀)
  for (let j = 0; j < 6; j++) {
    const yy = 3 - j * 1.3, xx = Math.sin(ph * 2 + j * 0.9) * 0.8 * (j / 5);
    p.blend(xx, yy, j < 3 ? WHITE : C[3], 0.5 * (1 - j / 7));
  }
  // 위·아래 검은 테
  p.rect(-5, -ry - 2, 10, 3, hex(o.dark), 1);
  p.rect(-5, ry - 1, 10, 3, hex(o.dark), 1);
  p.line(-4, -ry - 2, 3, -ry - 2, W[1], 1);
  p.line(-4, ry + 1, 3, ry + 1, W[0], 1);
  p.disc(0, ry + 3, 1, hex(o.red), 1);
  // 붉은 술
  const sw = Math.sin(ph) * 1.2;
  p.line(0, ry + 2, sw * 0.4, ry + 5, hex(o.red), 1);
  for (let j = 0; j < 7; j++) {
    const v = j / 6, x = sw * (0.4 + v) + (j % 2 ? 0.6 : -0.6) * v;
    p.blend(x, ry + 5 + j * 1.6, j > 4 ? hex("#a02040") : hex(o.red), 1 - v * 0.3);
  }
  // 종이 둘레의 은은한 빛 (바깥 번짐 대신 몇 점만)
  for (let i = 0; i < 8; i++) {
    const a = (i / 8) * Math.PI * 2 + ph * 0.25;
    p.light(Math.cos(a) * (rx + 1), Math.sin(a) * (ry + 1), W[2], 0.18 * flick);
  }
}
