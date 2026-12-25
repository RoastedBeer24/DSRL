// 시안: 커서 클릭 (0.5초). 시안의 커다란 커서가 '딸깍' 누르는 자리 (커서 탄이 생길 때, 선택 상자를 긋기 시작할 때).
// 화살표 커서가 위에서 살짝 떨어져 내려와 눌리고(1px 내려앉음), 끝점에서 네모 물결 둘이 시차를 두고 번지며
// 작은 + 반짝임 넷이 대각선으로 튄다. 커서 끝점이 원점. 색: palette(커서 테두리·물결), accent(물결 둘째).
import { fit, ease, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL cyan cursor click", desc: "A big pointer cursor drops in and clicks: two square ripples spread from the tip one after the other and four tiny plus sparks pop diagonally.",
  tags: ["dsrl", "scifi", "ui", "one-shot"],
  size: [72, 72], density: 2, origin: [28, 28], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#2a0620", "#8a1a62", "#ff5fc8", "#ffc4ec", "#ffffff"],
    accent: ["#042028", "#0c6a78", "#3ee8f0", "#b4fcff", "#ffffff"], seed: 1,
  },
};

// 화살표 커서 (끝점 0,0, 왼쪽 위를 가리킴). '#' 테두리, 'o' 속
const CUR = [
  "#.......",
  "##......",
  "#o#.....",
  "#oo#....",
  "#ooo#...",
  "#oooo#..",
  "#ooooo#.",
  "#ooo####",
  "#o#o#...",
  "##.#o#..",
  "#...#o#.",
  "....##..",
];

const hl = (p, x0, x1, y, c, a) => { for (let x = Math.round(x0); x <= Math.round(x1); x++) p.blend(x, y, c, a); };
const vl = (p, x, y0, y1, c, a) => { for (let y = Math.round(y0); y <= Math.round(y1); y++) p.blend(x, y, c, a); };
const sq = (p, r, c, a) => { r = Math.round(r); hl(p, -r, r, -r, c, a); hl(p, -r, r, r, c, a); vl(p, -r, -r + 1, r - 1, c, a); vl(p, r, -r + 1, r - 1, c, a); };

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), A = fit(o.accent, 5), D = meta.duration, k = t / D;
  if (k >= 0.98) return;
  const press = 0.14;
  // 커서: 떨어져 내려와(0~0.14) 눌리고, 끝에 옅어진다
  const drop = t < press ? -4 * (1 - ease.outCubic(t / press)) : (t < press + 0.08 ? 1 : 0);
  const ca = k < 0.7 ? Math.min(1, t / 0.05) : 1 - (k - 0.7) / 0.28;
  for (let j = 0; j < CUR.length; j++) for (let i = 0; i < CUR[j].length; i++) {
    const ch = CUR[j][i];
    if (ch === ".") continue;
    p.blend(i + 1, j + 1 + drop, ch === "#" ? C[2] : (t >= press && t < press + 0.06 ? C[3] : WHITE), 0.95 * ca);
  }
  // 네모 물결 둘 (눌린 뒤)
  for (let i = 0; i < 2; i++) {
    const s = (t - press - i * 0.07) / 0.3;
    if (s <= 0 || s >= 1) continue;
    sq(p, 2 + (i ? 9 : 12) * ease.outCubic(s), s < 0.2 ? WHITE : i ? A[2] : C[3], (i ? 0.6 : 0.85) * (1 - s));
  }
  // + 반짝임 넷
  const s = (t - press) / 0.3;
  if (s > 0 && s < 1) for (const [sx, sy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    const d = 4 + 9 * ease.outCubic(s), x = Math.round(sx * d), y = Math.round(sy * d), a = 1 - s;
    p.blend(x, y, WHITE, a); p.blend(x - 1, y, C[3], a * 0.7); p.blend(x + 1, y, C[3], a * 0.7); p.blend(x, y - 1, C[3], a * 0.7); p.blend(x, y + 1, C[3], a * 0.7);
  }
}
