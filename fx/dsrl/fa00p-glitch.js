// FA-00(플레이어) 산데비스탄 기동: 대시를 시작하는 자리의 색수차 섬광. 0.36초.
// 초록·자홍으로 갈라진 두 고리가 서로 어긋난 채 퍼지고(초록은 왼쪽, 자홍은 오른쪽으로 한 칸씩 밀림),
// 가로로 찢긴 글리치 조각(초록·자홍·흰색의 가는 막대)이 좌우로 튀어 나가며 옅어진다. 첫 프레임은 흰 세로 섬광.
// 망점 없이 진짜 알파. 바깥 번짐은 게임이 더한다.
import { ease, WHITE, Rng, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const GREEN = hex("#3dff8a"), GREEN_D = hex("#0e8a4a"), MAG = hex("#ff3df0"), MAG_D = hex("#8a1a80");
const sring = (p, cx, r, w, c, a) => p.each(cx - r - w - 1, -r - w - 1, cx + r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x - cx, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL fa00p glitch", desc: "A chromatic-aberration burst for a sandevistan-style dash: green and magenta rings split apart, torn horizontal glitch slivers fly sideways, a white vertical flash first.",
  tags: ["dsrl", "dash", "glitch", "one-shot"],
  size: [160, 112], density: 2, origin: [80, 56], duration: 0.36, loop: false, fps: 30, bg: "dark",
  options: { seed: 6 },
};

export function draw(p, t, o) {
  p = hd(p);
  const D = meta.duration, k = t / D;
  if (k >= 0.96) return;
  const R = new Rng(o.seed);
  // 흰 세로 섬광 (기체 모양을 따라)
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    for (let y = -16; y <= 16; y++) {
      const w = (2 + 3 * f) * (1 - Math.abs(y) / 18);
      for (let x = -w; x <= w; x++) p.blend(x, y, WHITE, 0.85 * f);
    }
  }
  // 어긋난 고리 두 겹
  const u = Math.min(1, t / 0.3), r = 4 + 16 * ease.outExpo(u), sep = 1 + 2.5 * u;
  if (u < 1) {
    sring(p, -sep, r, 1.3, GREEN, 0.9 * (1 - u));
    sring(p, sep, r, 1.3, MAG, 0.9 * (1 - u));
  }
  // 글리치 조각: 가로 막대가 좌우로 튄다
  for (let i = 0; i < 12; i++) {
    const side = i % 2 ? 1 : -1, y = Math.round(R.range(-18, 18)), len = Math.round(R.range(4, 12));
    const v = R.range(14, 26), st = R.range(0, 0.08), life = R.range(0.18, 0.3);
    if (t < st) continue;
    const s = (t - st) / life;
    if (s >= 1) continue;
    const x0 = side * (3 + v * ease.outCubic(s)), col = i % 3 === 0 ? WHITE : (side < 0 ? GREEN : MAG), dk = side < 0 ? GREEN_D : MAG_D;
    for (let j = 0; j < len; j++) {
      const x = x0 + side * j, q = j / len;
      p.blend(x, y, q < 0.3 ? col : dk, (1 - s) * (1 - q * 0.7));
    }
  }
}
