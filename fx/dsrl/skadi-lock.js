// 스카디: 잠김 표적 (1.2초. 게임이 sp 로 맞춘다: 0.8초 지점이 잠기는 순간). 원점이 표적 가운데.
// 남색 테를 두른 얼음빛 조준경 고리가 네 토막으로 돌며 크게 나타나 조여 들고, 바깥 눈금 넷이 따라 들어온다.
// 잠기는 순간 하얗게 번쩍이며 토막이 십자 자리에 멈추고 십자선이 뻗는다. 그 뒤 가운데 마름모가 점점 빨리 깜빡이다 사라진다.
// 색: palette(얼음 고리, 어두운 → 밝은), navy(테)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi lock-on", desc: "A hunter's scope reticle: four icy arc segments with a navy rim spin in and tighten, then lock with a white flash, crosshairs extend and the center diamond blinks faster.",
  tags: ["dsrl", "ice", "ui", "telegraph", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 72], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#123a6a", "#3a8ad8", "#9ad8ff", "#e0f6ff", "#ffffff"],
    navy: ["#0c1430", "#26367a"],
  },
};

const LOCK = 0.8;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), N = fit(o.navy, 2), D = meta.duration;
  if (t >= D - 0.02) return;
  const k = clamp(t / LOCK), locked = t >= LOCK, u = clamp((t - LOCK) / (D - LOCK));
  const born = ease.outCubic(clamp(t / 0.15));
  const fade = locked ? 1 - ease.inQuad(clamp((u - 0.75) / 0.25)) : 1;
  const r = locked ? 11 : 30 - 19 * ease.inOutQuad(k);
  const spin = locked ? 0 : (1 - ease.outCubic(k)) * 3.2 + 0.25;
  const flash = locked && u < 0.15;
  const A = born * fade;
  // 고리 네 토막 (남색 테 + 얼음빛 심지)
  p.each(-r - 4, -r - 4, r + 4, r + 4, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) - r;
    if (Math.abs(d) > 1.8) return;
    let a = Math.atan2(y, x) - spin - Math.PI / 4;
    a = ((a % (Math.PI / 2)) + Math.PI / 2) % (Math.PI / 2);
    if (a < 0.26 || a > Math.PI / 2 - 0.26) return;
    if (Math.abs(d) > 0.8) p.blendPx(sx, sy, N[1], 0.8 * A);
    else p.blendPx(sx, sy, flash ? WHITE : locked ? C[3] : C[2], A);
  });
  // 눈금 넷: 토막 사이에서 안쪽을 가리킨다
  for (let i = 0; i < 4; i++) {
    const a = spin + i * Math.PI / 2, c = Math.cos(a), s = Math.sin(a);
    for (let l = -4; l <= 5; l++) {
      const x = c * (r + l), y = s * (r + l);
      p.blend(x + s * 0.8, y - c * 0.8, N[0], 0.6 * A);
      p.blend(x, y, l < 0 ? C[3] : WHITE, A);
    }
  }
  // 잠긴 뒤: 십자선이 뻗고 가운데 마름모가 깜빡인다
  if (locked) {
    const ext = ease.outQuart(clamp(u / 0.2)) * 12;
    for (let i = 0; i < 4; i++) {
      const c = Math.round(Math.cos(i * Math.PI / 2)), s = Math.round(Math.sin(i * Math.PI / 2));
      for (let l = r * 0.4; l <= r + 5 + ext; l++) p.blend(c * l, s * l, l > r + 2 ? C[2] : WHITE, (l > r + 2 ? 0.8 : 0.95) * fade);
    }
    const on = Math.sin(t * (18 + 40 * u)) > -0.3 || flash;
    if (on) for (const [x, y] of [[0, -2], [-1, -1], [0, -1], [1, -1], [-2, 0], [-1, 0], [0, 0], [1, 0], [2, 0], [-1, 1], [0, 1], [1, 1], [0, 2]]) p.blend(x, y, WHITE, fade);
    p.light(0, 0, C[2], 0.5 * fade);
    if (flash) p.each(-r - 6, -r - 6, r + 6, r + 6, (x, y, sx, sy) => {
      const d = Math.abs(Math.hypot(x, y) - (r + 6 * (u / 0.15)));
      if (d < 0.8) p.blendPx(sx, sy, WHITE, 0.9 * (1 - u / 0.15));
    });
  }
}
