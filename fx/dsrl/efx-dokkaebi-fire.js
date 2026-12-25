// 도깨비 장터: 도깨비불이 켜진다. 작은 섬광과 함께 푸른 불꽃이 피어올라 일렁이다가(맺혀 있는 동안),
// 끝에 위로 휙 꺼지며 불티를 남긴다. 홍란 '나와라 뚝딱'의 도깨비불, 니힐 차원 등. 1.2초.
// 불꽃은 흰 심지 → 밝은 청록 → 푸른 몸 → 보랏빛 가장자리, 가장자리는 진짜 알파.
import { fit, ease, WHITE, Rng, clamp, noise2 } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL dokkaebi fire", desc: "A dokkaebi wisp-fire lights: a small flash, a blue ghost flame swells and flickers, then flicks upward and goes out leaving embers.",
  tags: ["dsrl", "dokkaebi", "fire", "one-shot"],
  size: [72, 96], density: 2, origin: [36, 64], duration: 1.2, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1450", "#2a4ac8", "#3ac8ff", "#a8fff4", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  // 켜지는 순간
  if (t < 0.14) {
    const f = 1 - t / 0.14;
    p.disc(0, 0, 2 + 3 * f, WHITE, 0.85 * f);
    sring(p, 3 + 9 * ease.outExpo(t / 0.14), 1.1, C[3], 0.8 * f);
    p.glow(0, 0, 12, C[2], 0.5 * f);
  }
  // 불꽃의 크기: 피어오르고(0.1~0.3) 일렁이다(~0.95) 위로 휙 꺼진다
  const grow = ease.outBack(clamp((t - 0.06) / 0.25));
  const out = clamp((t - 0.92) / 0.2);
  const H = (15 + 2 * Math.sin(t * 17)) * grow * (1 + 0.6 * out), W = 6 * grow * (1 - 0.8 * out);
  const lift = -10 * ease.inQuad(out);
  if (H > 1 && W > 0.4) {
    p.each(-W - 4, -H - 4 + lift, W + 4, 5 + lift, (x, y, sx, sy) => {
      const yy = (4 - (y - lift)) / (H + 4);                 // 0 밑동 → 1 끝
      if (yy < 0 || yy > 1) return;
      const sway = Math.sin(yy * 4.2 - t * 13) * 1.6 * yy + (noise2(yy * 3, t * 6, 3) - 0.5) * 2 * yy;
      // 둥근 불덩이 밑동 + 꼬리처럼 가늘어지는 끝 (도깨비불 모양)
      const w = yy < 0.32 ? W * Math.sqrt(Math.max(0, 1 - Math.pow((yy - 0.32) / 0.34, 2))) : W * Math.pow((1 - yy) / 0.68, 1.3);
      const d = Math.abs(x - sway) / Math.max(w, 0.3);
      if (d > 1) return;
      const heat = (1 - d) * (1 - yy * 0.7) + (noise2(x * 0.3, y * 0.25 - t * 7, 7) - 0.5) * 0.14;
      const c = heat > 0.66 ? WHITE : heat > 0.46 ? C[3] : heat > 0.22 ? C[2] : C[1];
      const a = (heat > 0.22 ? 0.95 : 0.45 + heat * 2) * (1 - out);
      p.blendPx(sx, sy, c, a);
    });
    p.glow(0, -H * 0.35 + lift, 6 + H * 0.6, C[2], 0.35 * (1 - out));
  }
  // 불티: 위로 흔들리며 오른다
  for (let i = 0; i < 7; i++) {
    const st = R.range(0.15, 1.0), life = R.range(0.3, 0.5), u = (t - st) / life;
    if (u < 0 || u > 1) continue;
    const x = R.range(-4, 4) + Math.sin(u * 6 + i) * 2, y = -4 - u * R.range(14, 22);
    p.blend(x, y, u < 0.3 ? C[3] : C[2], 1 - u);
    p.light(x, y, C[2], 0.2 * (1 - u));
  }
}
