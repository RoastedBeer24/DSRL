// 작은 금 우상 (보스 카드 '아우렐리아'): 날개를 접은 용 모양 금상. 둘레의 빛은 게임이 더한다.
import { fit, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL aurelia-idol", desc: "A small golden dragon idol, wings folded, on a stepped base, lit from the upper left.",
  tags: ["dsrl", "relic"], size: [48, 60], origin: [24, 32], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#5a2e08", "#b8701a", "#f0b034", "#ffe28a", "#fffbe4", "#ff5a50"] },
};
const inPoly = (P, x, y) => { let k = false; for (let i = 0, j = P.length - 1; i < P.length; j = i++) if (P[i][1] > y !== P[j][1] > y && x < ((P[j][0] - P[i][0]) * (y - P[i][1])) / (P[j][1] - P[i][1]) + P[i][0]) k = !k; return k; };
const mir = (P) => P.map(([x, y]) => [-x, y]);
export function draw(p, t, o) {
  const C = fit(o.palette, 6);
  const wing = [[4, -8], [13, -17], [19, -14], [20, 2], [15, 14], [10, 16], [5, 8]], horn = [[2, -21], [6, -30], [8, -29], [6, -18]];
  const body = [[-6, -8], [-7, 4], [-9, 16], [9, 16], [7, 4], [6, -8]], head = [[-6, -20], [-7, -14], [-3, -7], [3, -7], [7, -14], [6, -20], [0, -23]];
  const base = [[-14, 16], [-14, 20], [-17, 20], [-17, 26], [17, 26], [17, 20], [14, 20], [14, 16]];
  const parts = [[wing, 0.35], [mir(wing), 0.62], [horn, 0.5], [mir(horn), 0.8], [body, 0.55], [head, 0.62], [base, 0.5]];
  p.each(-24, -32, 24, 28, (x, y, sx, sy) => {
    let k = -1, edge = false;
    for (const [P, l] of parts) if (inPoly(P, x, y)) { edge = !(inPoly(P, x - 1.4, y) && inPoly(P, x + 1.4, y) && inPoly(P, x, y - 1.4) && inPoly(P, x, y + 1.4)); const lit = !inPoly(P, x - 1.4, y - 1.4); k = edge ? (lit ? 0.95 : 0.05) : l - x * 0.012 - y * 0.004 + (P === wing || P[0][0] === -4 ? 0.12 * Math.sin((Math.abs(x) - y * 0.4) * 1.1) : 0); }
    if (k < 0) return;
    let c = k > 0.85 ? C[4] : k > 0.6 ? C[3] : k > 0.36 ? C[2] : k > 0.15 ? C[1] : C[0];
    if (Math.abs(Math.abs(x) - 2.8) < 1 && Math.abs(y + 14) < 1.1) c = C[5];
    if (Math.abs(x) < 4 && y > -4 && y < 14 && Math.floor(y / 2.2) % 2 === 0 && !edge) c = C[1];
    p.blendPx(sx, sy, c, 1);
  });
}
