// 시그리 버스트 시작(한 번): 발키리의 빛 날개. 가운데 섬광에서 큰 날개 한 쌍이 위로 활짝 펼쳐진다.
// 깃은 겹겹의 긴 빛 깃(흰 깃대 → 하늘 → 오로라빛 끝)이고, 다 펼친 뒤 깃이 하나씩 떨어져 흩날리며 사라진다. 0.9초.
import { fit, ease, WHITE, Rng, clamp, hex, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri valkyrie wings", desc: "Valkyrie wings of light: from a central flash a great pair of wings sweeps up and open, layered long feathers (white quill, sky body, aurora tips); fully spread they shed feathers that drift and fade.",
  tags: ["dsrl", "ice", "holy", "wings", "burst", "one-shot"],
  size: [264, 168], density: 2, origin: [132, 120], duration: 0.9, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], aurora: ["#5affc0", "#40e0d0", "#b080ff"], seed: 7 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, u = t / D;
  if (u >= 0.97) return;
  const AU = o.aurora.map(hex), R = new Rng(o.seed);
  const open = ease.outBack(clamp(t / 0.32), 1.2);           // 날개가 펼쳐진다
  const fade = 1 - clamp((t - 0.5) / 0.35);                  // 깃이 흩어지며 사라진다
  // 섬광
  const f = 1 - clamp(t / 0.12);
  if (f > 0) { p.disc(0, 0, 3 + 8 * f, WHITE, f); p.disc(0, 0, 8 + 6 * f, C[3], 0.2 * f); }
  for (const sg of [-1, 1]) {
    // 날개뼈: 어깨 → 손목(높이) → 끝. 펼침에 따라 위·바깥으로 들린다
    const sh = [sg * 3, -6], wr = [sg * (10 + 22 * open), -8 - 34 * open], tp = [sg * (14 + 40 * open), -10 - 22 * open];
    const bone = (v) => v < 0.55
      ? [sh[0] + (wr[0] - sh[0]) * (v / 0.55), sh[1] + (wr[1] - sh[1]) * (v / 0.55)]
      : [wr[0] + (tp[0] - wr[0]) * ((v - 0.55) / 0.45), wr[1] + (tp[1] - wr[1]) * ((v - 0.55) / 0.45)];
    // 깃 줄 셋 (덮깃 → 둘째 깃 → 칼깃). 깃은 뼈에서 아래·바깥으로 늘어진다
    for (let row = 2; row >= 0; row--) {
      const n = 9 - row * 2;
      for (let i = 0; i < n; i++) {
        const v = (i + 0.5) / n;
        const [bx, by] = bone(v);
        // 안쪽 깃은 아래로, 바깥 깃(칼깃)은 바깥으로 눕는다
        const a = Math.PI / 2 - sg * (0.15 + 1.25 * v * v) * (0.5 + 0.5 * open);
        const len = (row === 2 ? 9 : row === 1 ? 16 : 22 + 12 * v) * (0.6 + 0.4 * open);
        const drop = clamp((t - 0.48 - (1 - v) * 0.12 - row * 0.04) / 0.3);
        const dx = sg * drop * 8 * (1 + v), dy = drop * drop * 18;
        const al = fade * (1 - drop * 0.6);
        if (al <= 0.02) continue;
        const ca = Math.cos(a), sa = Math.sin(a), nx = -sa, ny = ca;
        const tip = AU[(i + row) % 3];
        for (let s = 0; s <= len; s += 0.8) {
          const q = s / len, w = (row === 2 ? 2.6 : 2.2) * Math.sin(Math.PI * Math.min(1, 0.15 + q * 0.95));
          const x = bx + ca * s + dx, y = by + sa * s + dy;
          for (let k = -w; k <= w; k += 0.8) {
            const e = Math.abs(k) / (w + 0.01);
            const c = e < 0.25 ? WHITE : q > 0.7 ? mix(tip, WHITE, 0.15) : e < 0.6 ? C[3] : C[2];
            p.blend(x + nx * k, y + ny * k, c, al * (q > 0.85 ? 0.75 : 0.95));
          }
        }
      }
    }
    // 날개뼈의 흰 테
    if (fade > 0.05) for (let v = 0; v <= 1; v += 0.02) { const [x, y] = bone(v); p.blend(x, y, WHITE, fade); p.blend(x, y - 1, C[3], fade * 0.8); }
  }
  // 흩날리는 깃 부스러기
  for (let i = 0; i < 18; i++) {
    const sg = i % 2 ? 1 : -1, st = 0.45 + R.range(0, 0.25), s = clamp((t - st) / 0.35);
    if (s <= 0 || s >= 1) continue;
    const x = sg * R.range(14, 56) + Math.sin(s * 7 + i) * 3, y = R.range(-50, -10) + 22 * s;
    p.line(x, y, x - sg * 2, y + 1.5, s < 0.3 ? WHITE : AU[i % 3], 0.85 * (1 - s));
  }
}
