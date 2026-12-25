// 이그나(플레이어) 보조 '화염 숨결'(반복): 입(왼쪽 끝)에서 오른쪽으로 퍼지는 짧은 불의 부채꼴.
// 입가는 흰빛으로 끓고, 바깥으로 갈수록 노랑 → 주황 → 진홍으로 식으며 가장자리가 너울대고 끝이 연기처럼 흩어진다.
// 불덩이 결이 입에서 밖으로 굴러 나가고(이음매 없는 흐름), 불티가 튄다. spread·len 으로 부채의 폭·길이를 바꾼다(청염 변형).
import { fit, WHITE, clamp, tileNoise, tileFbm } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna fire breath", desc: "A short cone of dragon fire breathed to the right, looping: white boiling at the mouth, cooling to yellow, orange and crimson outward, wavering edges, billows rolling outward seamlessly, sparks.",
  tags: ["dsrl", "fire", "dragon", "breath", "cone", "loop"],
  size: [264, 208], density: 2, origin: [12, 104], duration: 0.4, loop: true, fps: 24, bg: "dark",
  options: { palette: ["#3a0808", "#b0181e", "#ff5a1e", "#ffa030", "#ffe070", "#fff8d0"], spread: 0.42, len: 118, seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = t / meta.duration, S = o.spread, L = o.len;
  const H = Math.ceil(Math.tan(S + 0.12) * L) + 2;
  p.each(-2, -H, L + 6, H, (x, y, sx, sy) => {
    const r = Math.hypot(x, y * 1.0);
    if (r > L + 4) return;
    const a = Math.atan2(y, x), q = r / L;                       // 0 입 → 1 끝
    // 굴러 나가는 결: 반지름 방향으로 한 바퀴에 정확히 6칸 흐른다
    const n = tileFbm(r * 0.09 - ph * 6, a * 7 + 20, 6 * 1, 0, o.seed, 3);
    const edge = S * (0.55 + 0.45 * Math.min(1, q * 2.2)) * (1 + n * 0.35);
    const d = Math.abs(a) / Math.max(edge, 0.02);
    if (d > 1) return;
    const tail = q > 0.8 ? (q - 0.8) / 0.2 : 0;                  // 끝은 흩어진다
    const heat = (1 - q) * 0.95 + n * 0.25 - d * d * 0.35 - tail * 0.4;
    if (heat < -0.12) return;
    const c = heat > 0.78 ? WHITE : heat > 0.62 ? C[5] : heat > 0.46 ? C[4] : heat > 0.3 ? C[3] : heat > 0.12 ? C[2] : C[1];
    const al = (heat > 0.12 ? 0.92 : 0.5 + heat * 2) * (1 - tail * 0.8) * (d > 0.85 ? 0.7 : 1);
    if (al > 0.03) p.blendPx(sx, sy, c, al);
  });
  // 입가의 흰 심지
  p.disc(1, 0, 3.2, C[5], 0.95);
  p.disc(1, 0, 1.8, WHITE, 1);
  // 불티: 부채 안에서 바깥으로 (주기마다 같은 자리)
  for (let i = 0; i < 12; i++) {
    const u = (ph * (i % 3 === 0 ? 2 : 1) + i * 0.083) % 1, a = (((i * 0.618) % 1) - 0.5) * 2 * S * 1.05;
    const r = 8 + (L + 4) * u, x = Math.cos(a) * r, y = Math.sin(a) * r + Math.sin(u * 9 + i) * 1.5;
    p.blend(x, y, u < 0.35 ? WHITE : u < 0.7 ? C[4] : C[3], 0.95 * (1 - u * u));
  }
}
