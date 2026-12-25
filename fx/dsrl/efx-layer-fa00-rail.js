// FA-00 겹 2 '측면 레일건': 화면 옆 가장자리에서 오른쪽(+x)을 겨눈 레일건 포신에 전하가 모인다 (게임이 rot 로 방향을, sp 로 예고 시간을 맞춘다).
// 0~0.2 두 가닥 레일이 앞으로 미끄러져 나온다. 그 사이로 빛 알갱이가 빨려 들고, 레일 사이에 번개가 튀며 앞 끝의 빛 덩이가 자란다.
// 0.85~1.0 레일이 하얗게 달아오르고, 1.0 에 포구 섬광이 앞으로 터지며(그 순간 광선이 나간다) 레일이 반동으로 물러나 꺼진다. 1.25초.
import { fit, ease, rand, seg, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL fa00 rail", desc: "A side railgun charging toward +x: twin rails slide out, motes stream in between them, arcs crackle and a ball of light grows at the tip; the rails glow white, then a forward muzzle flash and recoil.",
  tags: ["dsrl", "scifi", "one-shot"],
  size: [120, 72], density: 2, origin: [20, 36], duration: 1.25, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#06202a", "#0e5a6a", "#2ec8e0", "#a8f8ff", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const slide = ease.outCubic(seg(t, 0, 0.2));
  const charge = seg(t, 0.15, 1.0);
  const hot = seg(t, 0.85, 1.0);
  const fire = seg(t, 1.0, 1.22), fade = 1 - fire;
  const flash = t >= 1.0 && t < 1.07;
  const recoil = t > 1.0 ? ease.outCubic(fire) * 5 : 0;
  const x0 = -8 + 8 * slide - recoil, x1 = x0 + 18 * slide;
  const G = 4.5;                                                     // 레일 사이 반폭
  // 레일 두 가닥
  for (const s of [-1, 1]) {
    for (let w = 0; w < 2; w += 0.5) {
      const c = flash ? WHITE : t > 1.0 ? (w < 1 ? C[2] : C[1]) : hot > 0.5 ? C[4] : w < 1 ? C[3] : C[1];
      bline(p, x0, s * (G + w), x1, s * (G + w), c, fade);
    }
    p.blend(x1, s * G, hot > 0 ? WHITE : C[3], fade);
  }
  // 빨려 드는 빛 알갱이
  if (t < 1.0) {
    for (let i = 0; i < 10; i++) {
      const ph = (t * 1.8 + rand(i, 1)) % 1, a = rand(i, 2) * Math.PI * 2, r = 16 * (1 - ease.inCubic(ph));
      const px = x1 + 4 + Math.cos(a) * r, py = Math.sin(a) * r * 0.8;
      p.blend(px, py, ph > 0.7 ? WHITE : C[2], Math.min(1, ph * 3) * charge);
    }
  }
  // 레일 사이 번개
  if (t > 0.2 && t < 1.0 && Math.floor(t * 20) % 2 === 0) {
    const n = 4, xs = (i) => x0 + (x1 - x0) * i / n;
    for (let i = 0; i < n; i++) {
      const ya = (rand(i, Math.floor(t * 20)) - 0.5) * 2 * G, yb = (rand(i + 1, Math.floor(t * 20)) - 0.5) * 2 * G;
      bline(p, xs(i), ya, xs(i + 1), yb, C[3], 0.85);
    }
  }
  // 앞 끝의 빛 덩이
  const br = (1 + 3.2 * ease.inCubic(charge)) * (t < 1.0 ? 1 : 0);
  if (br > 0.3) {
    p.disc(x1 + 3, 0, br + 1.5, C[2], 0.8);
    p.disc(x1 + 3, 0, br, C[3], 0.95);
    p.disc(x1 + 3, 0, br * 0.55, WHITE, 1);
  }
  // 포구 섬광: 앞으로 길게, 위아래 짧게
  if (t >= 1.0) {
    const k = fire, L = 34 * ease.outCubic(Math.min(1, k * 3)) * (1 - k * 0.4), Hh = 6 * (1 - k);
    p.each(x1, -Hh - 1, x1 + L + 1, Hh + 1, (x, y, sx, sy) => {
      const u = (x - x1) / Math.max(1, L), v = Math.abs(y) / Math.max(0.5, Hh * (1 - u * 0.7));
      if (u < 0 || u > 1 || v > 1) return;
      p.blendPx(sx, sy, v < 0.35 && !(k > 0.5) ? WHITE : v < 0.7 ? C[3] : C[2], (1 - k) * (1 - u * 0.5));
    });
    for (let i = 0; i < 6; i++) {
      const a = (rand(i, 3) - 0.5) * 2.2, r = 4 + ease.outCubic(k) * (10 + rand(i, 4) * 10);
      p.blend(x1 + 2 + Math.cos(a) * r, Math.sin(a) * r, rand(i, 5) < 0.4 ? WHITE : C[3], 1 - k);
    }
  }
}
