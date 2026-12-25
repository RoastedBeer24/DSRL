// 쿠로하(플레이어)의 검은 부적: 먹빛 종이에 붉은 저주 글씨가 타오르는 부적. 오른쪽을 향해 그리고, 게임에서 돌려 쓴다.
// 코하쿠의 흰 부적과 반대로 종이는 어둡고, 테두리와 글씨가 붉게 달아올라 빛을 낸다. 둘레에 진짜 알파의 붉은 빛 테 한 칸,
// 뒤로는 보랏빛 그을음 잔상 두 겹과 흩어지는 검은 재 몇 점. 움직임: 글씨를 따라 흐르는 흰 띠와 테의 맥동.
import { fit, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL kuroha talisman", desc: "A black ofuda flying right: dark paper with a smouldering crimson rim and burning red curse glyphs, a translucent red halo, violet soot afterimages and a few ash flecks. Seamless loop.",
  tags: ["dsrl", "projectile", "loop", "shadow"],
  size: [72, 32], density: 2, origin: [50, 16], duration: 0.4, loop: true, fps: 20, bg: "dark",
  // 종이 어둠, 종이, 종이 밝은 면, 붉은 테, 글씨, 그을음(보라)
  options: { palette: ["#0c0710", "#1e1226", "#3a2840", "#ff3a5a", "#ff9ab0", "#7a3aa0"] },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

function glyph(x, y) {
  if (x === -5) return y >= -2 && y <= 1;                         // 세로 획
  if (x === -4) return y === -1;                                  // 가로 삐침
  if (x === -2 || x === -1) return y === (x === -2 ? 0 : -1);     // 꺾인 획
  if (x === 1) return y >= -1 && y <= 0;
  return false;
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration, pulse = 0.5 - 0.5 * Math.cos(k * Math.PI * 2);
  const band = -8 + k * 16;
  paint(p, -25, -8, 11, 8, (fx, fy) => {
    const x = Math.floor(fx), y = Math.floor(fy);
    if (x >= -8 && x <= 7 && y >= -3 && y <= 2) {
      const edge = x === -8 || x === 7 || y === -3 || y === 2;
      if (edge) return [(x + y + Math.floor(k * 8)) % 5 === 0 ? C[4] : C[3], 1];   // 달아오른 테두리, 불씨가 테를 따라 돈다
      if (x >= 3 && x <= 5 && y >= -1 && y <= 0) return [x === 4 ? WHITE : C[4], 1]; // 인장: 여우 눈
      if (glyph(x, y)) return [Math.abs(x - band) < 1.5 ? WHITE : C[4], 1];
      return [y === -2 ? C[2] : y === 1 ? C[0] : C[1], 1];
    }
    if (x >= -9 && x <= 8 && y >= -4 && y <= 3) {
      const corner = (x === -9 || x === 8) && (y === -4 || y === 3);
      if (!corner) return [C[3], 0.3 + 0.2 * pulse];
    }
    if (y >= -3 && y <= 2) {
      if (x >= -14 && x <= -10) return [C[5], 0.34 * (x + 15) / 5];
      if (x >= -19 && x <= -16) return [C[5], 0.14 * (x + 20) / 4];
    }
  });
  // 흩어지는 재: 뒤로 흘러가며 옅어진다 (반복에 맞게 위상으로)
  for (let i = 0; i < 3; i++) {
    const ph = (k + i / 3) % 1, x = -10 - ph * 14, y = -3 + ((i * 5) % 7) + Math.sin(ph * 6.28 + i) * 1.2;
    p.blend(x, y, i === 1 ? C[3] : C[2], 0.7 * (1 - ph));
  }
}
