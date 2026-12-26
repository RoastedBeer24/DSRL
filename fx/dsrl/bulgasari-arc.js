// 대검이 쓸고 갈 부채꼴 예고: 반지름 160, 오른쪽을 가운데로 ±1.25라디안. 위(음의 각)에서 아래로 벤다(반대쪽은 게임이 뒤집는다). 톱니 난 테두리와 베는 쪽으로 흐르는 쇳빛 결. 반복.
import { fit, clamp, tileFbm } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const HALF = 1.25;
const Z = 1.6;   // 아래 길이는 모두 반지름 100 기준
export const meta = {
  name: "DSRL bulgasari arc", desc: "Telegraph sector of a greatsword sweep: serrated hot rim, ember streaks flowing in the direction of the cut.",
  tags: ["dsrl", "dokkaebi", "telegraph", "loop"],
  size: [346, 640], density: 2, origin: [4, 320], duration: 0.6, loop: true, fps: 10, bg: "dark",
  options: { palette: ["#4a0814", "#d8242c", "#ff6a34", "#ffe0a0"] },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  p.each(-1, -159, 171, 159, (x, y, sx, sy) => {
    const r = Math.hypot(x, y) / Z, a = Math.atan2(y, x);
    if (r > 105 || Math.abs(a) > HALF + 0.05) return;
    const side = (HALF - Math.abs(a)) * r;                 // 옆 변까지의 거리
    if (side < 0) return;
    const e = 100 - r;
    if (e < 0) { p.blendPx(sx, sy, C[1], (1 + e / 5) * 0.4); return; }
    const u = (a + HALF) / (HALF * 2);                     // 0 = 베기 시작
    const saw = 1 - (((u * 26) % 1) + 1) % 1;              // 안쪽으로 난 톱니
    if (e < 1.1) { p.blendPx(sx, sy, C[3], 0.95); return; }
    if (e < 1.6 + 5.5 * saw) { p.blendPx(sx, sy, C[2], 0.8); return; }
    if (side < 0.7) { p.blendPx(sx, sy, a < 0 ? C[3] : C[2], a < 0 ? 0.95 : 0.6); return; }
    // 바탕: 바깥일수록 붉다
    p.blendPx(sx, sy, C[1], 0.07 + 0.17 * (r / 100) ** 2);
    // 흐르는 결: 자리(r)마다 길이가 다른 초승달 줄기 셋
    for (const [rr, w, ph] of [[82, 3.4, 0], [60, 2.8, 0.36], [38, 2.2, 0.7]]) {
      const q = (((u - k - ph) % 1) + 1) % 1, tail = q > 0.62 ? (q - 0.62) / 0.38 : 0;   // 머리가 q=1
      const h = w * Math.sin(Math.min(1, tail) ** 1.6 * Math.PI * 0.92 + 0.02), d = Math.abs(r - rr);
      if (tail > 0 && d < h) p.blendPx(sx, sy, d < h * 0.4 ? C[3] : C[2], (0.25 + 0.7 * tail) * clamp(u * 8) * clamp((1 - u) * 8));
    }
    const n = tileFbm(u * 6 - k * 1, r / 14, 1, 0, 3, 8);
    if (n > 0.62) p.blendPx(sx, sy, C[2], (n - 0.62) * 0.7 * (r / 100));
  });
}
