// 리베타: 폭탄 그림자 (1.2초, 게임에서 sp 로 예고 시간에 맞춘다). 떨어지는 폭탄의 그림자가 땅에 커져 가는 예고.
// 짙은 반투명 그림자 원이 점점 빠르게 커지고(떨어질수록 가까워진다), 바깥에 붉은 조준 고리(끊긴 호 넷)가 돌며
// 네 꺾쇠가 고리로 조여 든다. 마지막 0.12초에 고리가 하얗게 번쩍인다(곧 터진다). 고리 반지름 22 = 폭발 범위
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL rivetta bomb shadow", desc: "A falling bomb's shadow: a dark translucent disc swells faster and faster inside a spinning red reticle whose four brackets close in, flashing white just before impact.",
  tags: ["dsrl", "warning", "telegraph", "one-shot"],
  size: [120, 120], density: 2, origin: [60, 60], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#14080a", "#6a1018", "#d8283a", "#ff8a8a", "#ffffff"], seed: 1 },
};

const RR = 22;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.995) return;
  const flash = k > 0.9;
  const fin = clamp((k - 0.9) / 0.1);
  // 그림자 원: 처음엔 작고 옅다가 점점 빠르게 커지고 짙어진다
  const r = 3 + (RR - 3) * ease.inQuad(k);
  p.disc(0, 0, r, (q) => (q > 0.8 ? C[1] : C[0]), (q) => (0.35 + 0.4 * k) * (q > 0.8 ? 1 : 0.8));
  // 그림자 가장자리: 커지는 것이 보이게 붉은 테
  for (let a = 0; a < Math.PI * 2; a += 1 / Math.max(3, r)) p.blend(Math.round(Math.cos(a) * r), Math.round(Math.sin(a) * r), C[2], 0.35 + 0.45 * k);
  // 조준 고리: 끊긴 호 넷이 돈다
  const rot = t * 2.6;
  const ra = Math.min(1, t / 0.15) * (flash ? 1 - fin * 0.6 : 0.55 + 0.45 * k);
  for (let j = 0; j < 4; j++) {
    const a0 = rot + j * Math.PI / 2 + 0.22, a1 = a0 + Math.PI / 2 - 0.44;
    for (let a = a0; a < a1; a += 0.05) {
      const x = Math.cos(a) * RR, y = Math.sin(a) * RR;
      p.blend(Math.round(x), Math.round(y), flash ? WHITE : C[2], ra);
      p.blend(Math.round(x * 0.93), Math.round(y * 0.93), flash ? C[3] : C[1], ra * 0.5);
    }
  }
  // 꺾쇠 넷이 바깥에서 고리로 조여 든다
  const d = RR + 3 + 10 * (1 - ease.outCubic(k));
  for (const [sx, sy] of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) {
    const cx = sx * d * 0.72, cy = sy * d * 0.72;
    for (let i = 0; i < 4; i++) {
      p.blend(Math.round(cx - sx * i), Math.round(cy), flash ? WHITE : C[3], ra);
      p.blend(Math.round(cx), Math.round(cy - sy * i), flash ? WHITE : C[3], ra);
    }
  }
  // 가운데 십자
  for (let i = -2; i <= 2; i++) { p.blend(i, 0, C[2], 0.5 * ra); p.blend(0, i, C[2], 0.5 * ra); }
  if (flash) p.disc(0, 0, r, C[3], (q) => 0.18 * (1 - fin) * (1 - q));
}
