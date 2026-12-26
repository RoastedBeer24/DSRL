// 떠다니는 책장(도서관 구역 환경): 나무 책장에 가죽 책이 꽂혀 있다. 칸 번호가 커질수록 탄을 막은 자국(그을음·빠진 책·금)이 는다.
import { hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";
export const meta = {
  name: "DSRL env shelf", desc: "A floating walnut bookshelf plank full of leather books; frames 0-4 are damage stages with scorch marks, missing books and cracks.",
  tags: ["dsrl", "env"], size: [136, 56], density: 2, origin: [68, 28], duration: 0.5, loop: true, fps: 10, bg: "dark", options: {},
};
const W = ["#2e1a14", "#5e3520", "#94582e", "#d09050"].map(hex), G = hex("#f0c860"), P = hex("#f4e6c4");
const BK = [["#5a1626", "#a02a3c", "#e06a6a"], ["#16305a", "#2a589c", "#72a8e8"], ["#1c4a34", "#2f8256", "#7cc896"], ["#4a2464", "#7a42a4", "#bc8ae0"], ["#6a4a12", "#b08020", "#ecc860"]].map((a) => a.map(hex));
const hash = (a, b, c = 0) => { const s = Math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453; return s - Math.floor(s); };
export function draw(p, t) {
  p = hd(p);
  const st = Math.round(t * 10);
  // 뒤판
  p.rect(-29, -9, 58, 17, W[0], 1);
  let x = -28;
  for (let i = 0; x < 27; i++) {
    const w = 3 + Math.floor(hash(i, 3) * 3), h = 11 + hash(i, 7) * 4, c = BK[Math.floor(hash(i, 11) * 5)], gone = hash(i, 5) < st * 0.13;
    const x1 = Math.min(28, x + w);
    if (!gone) p.each(x, 8 - h, x1, 8, (X, Y, sx, sy) => {
      const u = (X - x) / (x1 - x), v = (Y - 8 + h) / h;
      let q = u < 0.25 ? c[2] : u < 0.78 ? c[1] : c[0];
      if (Math.abs(v - 0.2) < 0.05 || Math.abs(v - 0.82) < 0.05) q = G;
      if (v < 0.06) q = P;
      p.blendPx(sx, sy, q, 1);
    });
    x = x1;
  }
  // 틀
  const wood = (x0, y0, x1, y1) => p.each(x0, y0, x1, y1, (X, Y, sx, sy) => {
    const v = (Y - y0) / (y1 - y0), g = Math.sin(X * 0.5 + Math.sin(Y * 2.2) * 1.4 + Y * 3);
    p.blendPx(sx, sy, v < 0.2 ? W[3] : v > 0.85 ? W[0] : g > 0.6 ? W[1] : W[2], 1);
  });
  wood(-32, 8, 32, 11.6); wood(-32, -11, 32, -8.4);
  for (const s of [-1, 1]) { wood(s < 0 ? -32 : 28.6, -11, s < 0 ? -28.6 : 32, 11.6); p.disc(s * 30.3, -9.8, 1.3, G, 1); p.disc(s * 30.3, 9.8, 1.3, G, 1); }
  // 상한 자국
  for (let i = 0; i < st * 4; i++) {
    const X = -26 + hash(i, 21) * 52, Y = -9 + hash(i, 23) * 18, r = 1.4 + hash(i, 27) * 1.4;
    p.disc(X, Y, r, hex("#140c10"), 0.75); p.disc(X, Y, r * 0.45, hex("#ff9a4a"), 0.5);
  }
  for (let i = 0; i < st; i++) {
    let X = -22 + hash(i, 31) * 44, Y = 11.4;
    for (let j = 0; j < 4; j++) { const nx = X + (hash(i, j, 41) - 0.5) * 6, ny = Y - 3 - hash(i, j, 43) * 2.4; p.line(X, Y, nx, ny, hex("#0c070a"), 1); X = nx; Y = ny; }
  }
}
