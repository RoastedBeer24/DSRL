// 이그나(플레이어) 버스트 운석(반복): 오른쪽으로 떨어지는 불타는 운석.
// 검붉은 바위 속에 녹은 금이 갈라져 빛나고, 앞머리는 흰빛으로 달아오른 불꽃 덮개, 뒤로 굵은 불꽃 꼬리와 연기, 불티.
import { fit, WHITE, clamp, hex, tileNoise, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna meteor", desc: "A burning meteor falling right, looping: a dark red rock with molten gold cracks, a white-hot flame cap at the front, a thick fire tail and smoke behind, sparks.",
  tags: ["dsrl", "fire", "dragon", "meteor", "projectile", "loop"],
  size: [104, 52], density: 2, origin: [72, 26], duration: 0.3, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a0606", "#8a1020", "#e0283a", "#ff7a2e", "#ffc44a", "#fff4b0"], rock: "#3a1410", smoke: "#2a1416" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = t / meta.duration, ROCK = hex(o.rock), SM = hex(o.smoke);
  // 꼬리: 연기(바깥) + 불꽃(안)
  p.each(-36, -11, 2, 11, (x, y, sx, sy) => {
    const u = clamp(-x / 34);
    const n = tileNoise(-x * 0.25 + ph * 5, y * 0.35 + 4, 5, 0, 11);
    const w = 7.5 - 4 * u + n * 2 * u;
    const d = Math.abs(y + n * 2.2 * u) / Math.max(w, 0.3);
    if (d > 1) return;
    const heat = (1 - u) * (1 - d * 0.75) + n * 0.12;
    if (heat < 0.08) { p.blendPx(sx, sy, SM, 0.5 * (1 - u)); return; }
    const c = heat > 0.7 ? C[5] : heat > 0.5 ? C[4] : heat > 0.3 ? C[3] : C[2];
    p.blendPx(sx, sy, c, 0.9 * (1 - u * 0.4));
  });
  // 바위
  p.each(-6, -7, 8, 7, (x, y, sx, sy) => {
    const r = Math.hypot(x - 1, y) + tileNoise(Math.atan2(y, x - 1) * 1.5 + 5, 2, 0, 0, 3) * 0.9;
    if (r > 5.8) return;
    const crack = Math.abs(tileNoise(x * 0.6, y * 0.6, 0, 0, 21)) < 0.12;
    const lit = (x - 1) / 6;                                   // 앞쪽이 달아오른다
    let c = crack ? C[4] : lit > 0.35 ? C[2] : ROCK;
    if (r > 4.8 && lit > 0) c = C[4];
    p.blendPx(sx, sy, c, 1);
  });
  // 앞머리 불꽃 덮개
  for (let a = -1.3; a <= 1.3; a += 0.12) {
    const r = 6.5 + 1.2 * Math.sin(a * 5 + ph * Math.PI * 2);
    p.blend(1 + Math.cos(a) * r, Math.sin(a) * r, Math.abs(a) < 0.5 ? WHITE : C[5], 0.9);
  }
  p.glow(2, 0, 14, C[3], 0.5);
  // 불티
  for (let i = 0; i < 6; i++) {
    const u = (ph + rand(i, 3)) % 1, y = (rand(i, 5) - 0.5) * 14 * (0.4 + u);
    p.blend(-6 - 28 * u, y, u < 0.3 ? WHITE : C[4], 1 - u);
  }
}
