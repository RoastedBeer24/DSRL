// 어둠의 구멍 (시야가 좁아지는 패턴): 가운데가 맑고 바깥으로 부드럽게 짙어진다. 게임(draw.gd 의 _env)이 둘레를 같은 색으로 채운다.
import { fit, clamp } from "../../core/index.js";
export const meta = {
  name: "DSRL strip-dark", desc: "Vignette hole: clear center melting smoothly into darkness.",
  tags: ["dsrl", "strip"], size: [256, 256], origin: [128, 128], duration: 0.05, loop: true, fps: 20, bg: "light", density: 2, options: { palette: ["#030008", "#030008"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 2);
  p.each(-128, -128, 128, 128, (x, y, sx, sy) => { const k = clamp((Math.hypot(x, y) / 128 - 0.6) / 0.38), a = k * k * (3 - 2 * k); if (a > 0.004) p.blendPx(sx, sy, C[0], a); });
}
