// 균열의 베드르폴니르 '간파' 예고: 대시가 끝날 자리를 움켜쥐려는 발톱(한 번, 0.7초).
// 앞발톱 셋과 뒷발톱 하나가 바깥에서 굽은 채 조여 들고, 찍힐 자리(반지름 15)의 테가 점점 붉게 깜빡인다. 끝에 발톱 끝이 맞닿으며 번쩍인다.
import { fit, WHITE, clamp, ease, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir talon warning", desc: "Four hooked talons (three front, one hind) close in around a marked circle whose rim blinks redder and faster, ending in a flash as the tips meet.",
  tags: ["dsrl", "rift", "telegraph", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0f3a", "#5a2ea8", "#b47aff", "#e8dcff", "#ffffff"], hot: "#ff6a9a" },
};
const RAD = 15;

function claw(p, a, d0, len, C, al) {
  // 뿌리(바깥)에서 끝(안쪽)으로 굽어 드는 갈고리
  for (let s = 0; s <= 1; s += 0.03) {
    const r = d0 + len * (1 - s), th = a + 0.55 * (1 - s) ** 2, w = 2.6 * (1 - s) ** 0.8 + 0.45;
    const cx = Math.cos(th) * r, cy = Math.sin(th) * r, nx = -Math.sin(th), ny = Math.cos(th);
    for (let v = -w; v <= w; v += 0.5) p.blend(cx + nx * v, cy + ny * v, Math.abs(v) > w - 0.7 ? C[1] : v < 0 ? WHITE : C[3], al);
  }
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), u = t / meta.duration;
  const k = ease.inQuad(clamp(u / 0.92)), fin = clamp(u / 0.1);
  const bl = 0.5 + 0.5 * Math.sin(u * u * 70);
  // 찍힐 자리
  p.each(-RAD - 2, -RAD - 2, RAD + 2, RAD + 2, (x, y, sx, sy) => {
    const d = Math.hypot(x, y);
    if (d < RAD - 1) p.blendPx(sx, sy, C[1], fin * (0.12 + 0.2 * k) * (0.6 + 0.4 * d / RAD));
    else if (d < RAD + 0.6) p.blendPx(sx, sy, k > 0.35 && bl > 0.5 ? o.hot : C[2], fin * (0.55 + 0.4 * k));
  });
  // 가운데 십자 금
  for (let j = -3; j <= 3; j += 0.5) { p.blend(j, 0, C[3], fin * 0.5); p.blend(0, j, C[3], fin * 0.5); }
  const d0 = 26 - 21 * k;
  for (const a of [-Math.PI / 2 - 0.75, -Math.PI / 2, -Math.PI / 2 + 0.75]) claw(p, a, d0, 10, C, fin);
  claw(p, Math.PI / 2, d0, 8, C, fin);
  if (u > 0.9) { const f = (u - 0.9) / 0.1; p.glow(0, 0, 8 + 10 * f, C[3], 0.7); p.disc(0, 0, 3 + 3 * f, WHITE, 0.9); }
}
