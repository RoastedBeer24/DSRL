// 노엘 겹 '별자리 긋기'·'반짝이 변신 주문': 별이 맺히는 자리의 반짝임 (게임이 sp 로 맺히는 시간에 맞춘다).
// 0~0.15 작은 빛점이 톡 튀며 네 갈래 빛살이 뻗고, 그 뒤 천천히 돌며 빛살이 길어졌다 줄었다 숨 쉰다. 둘레에 작은 반짝이 셋이 돈다.
// 0.85~1.0 빛살이 짧게 조였다가 하얗게 번쩍이며 둥근 테가 퍼진다(그 순간 별이 터진다). 1.15초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, seg, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const ray = (p, ang, len, c, a) => {
  const ca = Math.cos(ang), sa = Math.sin(ang);
  for (let r = 0; r <= len; r += 0.5) p.blend(ca * r, sa * r, c, a * (1 - r / (len + 1)) ** 0.6);
};
const sring = (p, R, w, c, a) => p.each(-R - w, -R - w, R + w, R + w, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - R);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL noel twinkle", desc: "A star twinkle: a point of light pops, four rays reach out and slowly turn and breathe with three tiny sparkles orbiting, then the rays pinch in and it flashes white with an expanding thin ring.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [72, 72], density: 2, origin: [36, 36], duration: 1.15, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a2a0a", "#8a6a1a", "#ffd24a", "#fff0a0", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const pop = ease.outBack(seg(t, 0, 0.15));
  const pinch = ease.inCubic(seg(t, 0.85, 1.0));
  const out = seg(t, 1.0, 1.13);
  const flash = t >= 1.0 && t < 1.06;
  const rot = t * 1.4;
  const breathe = 1 + 0.25 * Math.sin(t * 13);
  const len = (7 * pop * breathe) * (1 - 0.6 * pinch) * (1 - out);
  if (len > 0.3) {
    for (let i = 0; i < 4; i++) {
      ray(p, rot + i * Math.PI / 2, len, flash ? WHITE : C[3], 1);
      ray(p, rot + i * Math.PI / 2 + Math.PI / 4, len * 0.45, C[2], 0.8);
    }
  }
  // 가운데: 흰 심지 → 밝은 색 → 본색
  const cr = (1.6 * pop + 1.2 * pinch) * (1 - out);
  if (cr > 0.2) {
    p.disc(0, 0, cr + 1.2, C[2], 0.85);
    p.disc(0, 0, cr + 0.4, C[3], 0.95);
    p.disc(0, 0, cr * 0.6, WHITE, 1);
  }
  // 둘레를 도는 작은 반짝이 셋
  if (t > 0.1 && t < 0.95) {
    const k = seg(t, 0.1, 0.3) * (1 - seg(t, 0.8, 0.95));
    for (let i = 0; i < 3; i++) {
      const a = -t * 3 + i * Math.PI * 2 / 3, r = 9 + Math.sin(t * 5 + i) * 1.5;
      const tw = Math.floor(t * 15 + i) % 3 !== 0;
      if (tw) p.blend(Math.cos(a) * r, Math.sin(a) * r, i === 0 ? C[4] : C[3], k);
    }
  }
  // 번쩍: 둥근 테가 퍼진다
  if (t > 0.98) {
    const k = seg(t, 0.98, 1.13);
    sring(p, 3 + 12 * ease.outCubic(k), 1.3, flash ? WHITE : C[3], 1 - k);
  }
}
