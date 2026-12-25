// 광선 뿌리의 섬광(몸): 앞으로 터져 나가는 불꽃 왕관. 잿빛으로 그려 두고 게임이 광선 색을 입힌다. 오른쪽이 쏘는 쪽. 2배 밀도.
import { fit, clamp, rand, mix, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL beam flare", desc: "Looping muzzle crown at a beam's root: a soft ball with jagged flame petals thrown forward and sideways.",
  tags: ["dsrl", "beam", "muzzle", "loop"], size: [112, 112], origin: [48, 56], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#7a7a7a", "#ffffff"] },
};
export function draw(p, t, o) {
  const C = fit(o.palette, 2), k = t / meta.duration;
  p.each(-48, -56, 64, 56, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), th = Math.atan2(y, x);
    let R = 19;
    // 꽃잎처럼 뻗는 불꽃: 앞쪽이 길고, 저마다 다른 박자로 늘었다 준다
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * TAU + 0.3 * rand(i, 1), fwd = 0.55 + 0.45 * Math.cos(a), len = (10 + 24 * fwd) * (0.65 + 0.35 * Math.sin(TAU * (k * (1 + (i % 2)) + rand(i, 2))));
      let d = Math.abs(((th - a + Math.PI * 3) % TAU) - Math.PI); const w = 0.32;
      if (d < w) R = Math.max(R, 17 + len * (1 - d / w) ** 1.6);
    }
    const q = r / R;
    if (q < 1) p.blendPx(sx, sy, mix(C[0], C[1], clamp(1.25 - q * 0.9)), clamp((1 - q) * 3.2) * 0.95);
  });
}
