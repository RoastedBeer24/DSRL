// 상승 기류의 결(태엽 공중 도시 구역 환경): 앞으로 흐르는 긴 바람 줄과 옅은 증기, 가운데로 흐르는 쐐기. 흰빛 민트. 가로로 끝이 이어진다.
import { clamp, mix, hex, WHITE, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-draft", desc: "An updraft weave: long wind streaks, thin steam and soft chevrons pointing along +x, minty white. Tiles along x.",
  tags: ["dsrl", "strip"], size: [256, 108], origin: [128, 54], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#5ad8c0", "#d8fff2"] },
};
const h1 = (n) => { const s = Math.sin(n * 127.1) * 43758.5453; return s - Math.floor(s); };
export function draw(p, t, o) {
  const [A, B] = o.palette.map(hex);
  p.each(-128, -54, 128, 54, (x, y, sx, sy) => {
    const u = (x + 128) / 256, v = (y + 0.5) / 54, av = Math.abs(v), edge = clamp((1 - av) * 5);
    const steam = 0.5 + 0.25 * Math.sin(u * TAU * 2 + v * 3) + 0.25 * Math.sin(u * TAU * 3 - v * 5 + 1.4);
    let a = 0.13 * steam * edge + (av > 0.955 ? 0.5 : 0), c = A;
    for (let i = 0; i < 15; i++) {   // 바람 줄: 머리는 밝고 꼬리는 사라진다
      const vy = -0.9 + 1.8 * (i + 0.5) / 15 + 0.02 * Math.sin(u * TAU + i), L = 0.24 + 0.3 * h1(i), q = ((u - h1(i + 40)) % 1 + 1) % 1;
      if (q > L) continue;
      const k = clamp(1.5 - Math.abs(v - vy) * 54) * (q / L) ** 1.4;
      if (k * 0.8 > a) { a = k * 0.8; c = mix(A, B, k); }
    }
    const cq = ((u * 2 + av * 0.42) % 1 + 1) % 1, ck = clamp(1 - Math.abs(cq - 0.6) * 26) * clamp((0.62 - av) * 6);   // 쐐기
    if (ck * 0.62 > a) { a = ck * 0.62; c = B; }
    p.blendPx(sx, sy, c, a);
  });
}
