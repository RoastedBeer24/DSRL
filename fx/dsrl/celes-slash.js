// 셀레스 버스트 '빛의 일섬': 화면을 가로지르는 넓은 검기 띠의 한 조각. 가로 40 간격으로 이어 붙인다. 위로 쓸고 올라간다.
// 위가 앞날: 진짜 알파의 옅은 앞빛 한 칸 → 흰 칼날 → 연금빛 → 금빛, 그 아래로 빛의 자취가 진짜 알파로 매끈하게 옅어진다.
// 가로 무늬는 40 칸 주기라 이어 붙여도 이음매가 없다. 칼날을 따라 미끄러지는 하이라이트 하나만 움직인다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes slash", desc: "One 40px-wide tile of a broad horizontal blade of light sweeping upward: white edge, gold body, a smooth translucent wake; tiles left to right.",
  tags: ["dsrl", "burst", "loop", "tile"],
  size: [40, 36], origin: [20, 9], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 6 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

const W = 40;
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  const top = -5;
  paint(p, -20, -9, 20, 27, (x, y) => {
    const u = (x + 20) / W;                                // 0..1, 한 조각에 한 주기
    let hd = Math.abs(u - k); hd = Math.min(hd, 1 - hd);  // 흐르는 하이라이트까지의 거리(주기)
    const hl = hd < 0.08;
    const dy = y - top;
    if (dy < -1) return;
    if (dy < 0) return [C[2], 0.4];                        // 앞날 위 한 칸의 옅은 빛
    if (dy < 3) return [WHITE, 1];                         // 칼날
    if (dy < 5) return [hl ? WHITE : C[3], 1];
    if (dy < 7) return [hl ? C[3] : C[2], 1];
    // 자취: 길이는 한 주기의 완만한 물결, 진짜 알파로 매끈하게 옅어진다
    const len = 17 + 2 * Math.cos(u * Math.PI * 2 * 2);
    const q = (dy - 7) / len;
    if (q >= 1) return;
    const a = (1 - q) * (1 - q);
    return [q < 0.55 ? C[2] : C[1], a * 0.9];
  });
}
