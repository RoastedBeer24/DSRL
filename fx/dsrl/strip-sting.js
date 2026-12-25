// 독침 창대 (멜리사): 호박빛 유리 같은 몸에 검은 마디가 되풀이되고 흰 광이 길게 흐른다. 가로로 이어진다.
import { fit, WHITE, clamp, mix } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-sting", desc: "Honey-amber lance shaft with black chitin bands and a running highlight. Tiles across.",
  tags: ["dsrl", "strip", "tile"], size: [64, 32], origin: [32, 16], duration: 0.05, loop: true, fps: 20, bg: "dark", density: 2, options: { palette: ["#1c0e06", "#8a4a08", "#f0a018", "#ffd860", "#fff6cc"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  p.each(-32, -16, 32, 16, (x, y, sx, sy) => {
    const v = (y + 0.0) / 16, av = Math.abs(v), q = (((x - av * 5) % 32) + 32) % 32, band = q < 10;
    if (av > 0.94) { p.blendPx(sx, sy, C[0], 0.9); return; }
    const l = 0.62 - v * 0.55 - av * 0.15; let c = band ? mix(C[0], C[1], clamp(l * 0.8)) : l > 0.75 ? C[3] : l > 0.4 ? C[2] : C[1];
    if (Math.abs(v + 0.42) < 0.13) c = band ? C[2] : WHITE;
    if (!band && (q < 11.5 || q > 30.5)) c = C[4];
    p.blendPx(sx, sy, c, 1);
  });
}
