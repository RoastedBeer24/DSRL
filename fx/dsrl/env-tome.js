// 펼쳐진 금서(별의 도서관 구역 환경): 검붉은 가죽 책이 펼쳐진 채 떠 있고, 책장 위로 붉은 글자가 떠오른다.
import { clamp, mix, hex, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env tome", desc: "A forbidden open tome: dark crimson cover, parchment pages with ink lines, a slit eye in the gutter and red letters rising.",
  tags: ["dsrl", "env", "loop"], size: [104, 92], density: 2, origin: [52, 54], duration: 1.4, loop: true, fps: 14, bg: "dark", options: {},
};
const K = ["#1c0612", "#5a1030", "#a02850"].map(hex), P = ["#a88a60", "#e4cc9c", "#fff4d8"].map(hex), I = hex("#3a2030"), E = ["#ff3a4a", "#ffb060"].map(hex), G = hex("#e0a840");
export function draw(p, t) {
  p = hd(p);
  const ph = t / meta.duration, fl = Math.sin(ph * TAU);
  p.each(-23, -13, 23, 15, (x, y, sx, sy) => {
    const u = Math.abs(x) / 22, lift = 3.6 * Math.sin(clamp(u) * Math.PI) + 0.7 * fl * u, Y = y + lift - 1;
    if (u > 1 || Y < -10 || Y > 12) return;
    if (u > 0.94 || Y > 9.6 || Y < -8.8) { p.blendPx(sx, sy, u > 0.97 || Y > 11 || Y < -9.5 ? K[0] : u > 0.84 && (Y > 9.6 || Y < -8.8) ? G : Y > 0 ? K[1] : K[2], 1); return; }
    let c = Y > 8.4 ? P[0] : mix(P[2], P[0], clamp(1 - u * 5.5) * 0.9 + clamp((u - 0.7) * 1.1));
    const ln = ((Y + 9) % 2.7);
    if (ln < 0.95 && u > 0.17 && u < 0.84 && Y < 7.4 && Math.sin(x * 1.7 + Math.floor((Y + 9) / 2.7) * 4) > -0.55) c = I;
    if (u < 0.03) c = K[0];
    p.blendPx(sx, sy, c, 1);
  });
  const o = 1.6 + 2.1 * clamp(0.65 + 0.6 * fl);   // 책등의 눈
  p.each(-7, -5, 7, 5, (x, y, sx, sy) => {
    const h = o * (1 - (x / 6.2) ** 2);
    if (Math.abs(x) > 6.2 || Math.abs(y) > h + 0.7) return;
    p.blendPx(sx, sy, Math.abs(y) > h - 0.2 ? K[0] : Math.abs(x) < 0.8 ? K[0] : Math.hypot(x, y) < 2.6 ? (Math.hypot(x, y) < 1.6 ? E[1] : E[0]) : P[2], 1);
  });
  const L = [["111", "101", "111", "101"], ["110", "111", "101", "110"], ["011", "110", "010", "111"], ["101", "111", "010", "101"]];   // 떠오르는 글자
  for (let i = 0; i < 4; i++) {
    const u = (ph + i / 4) % 1, x = [-14, 8, -7, 15][i] + 1.5 * Math.sin(u * 6 + i), y = -8 - u * 15, a = clamp(u * 6) * (1 - u);
    L[i].forEach((r, j) => [...r].forEach((q, k) => { if (q === "1") p.rect(x + k * 1.3, y + j * 1.3, 1.3, 1.3, mix(E[1], E[0], u), a); }));
  }
}
