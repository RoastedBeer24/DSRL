// 니힐: 하늘이 찢어지는 금 (균열에서 조각이 갈라져 나올 때, 찢김 광선이 가로지를 때). 가로로 길게 그려 둔다(게임이 금 방향으로 돌린다).
// 가운데에서 양끝으로 하얀 지그재그 금이 달려 나가고(0 ~ 0.3), 금이 벌어지며 안쪽은 별빛 몇 점이 박힌 짙은 공허,
// 가장자리는 흰 테 → 보랏빛으로 빛난다. 가장자리에서 하얀 조각이 떨어져 나가 흩어지고, 둘레의 보랏빛 티끌이 틈으로 빨려 든다.
// 0.55 무렵 가장 넓게 열리고 끝으로 갈수록 다시 닫힌다. 1초 (게임이 sp 로 늘이고 줄인다). 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL rift tear", desc: "A horizontal tear in space: a white zigzag crack races out, splits open onto a starry void with glowing white-violet lips, flakes peel off, motes are drawn in, then it seals.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [288, 96], density: 2, origin: [144, 48], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#08000e", "#3a1470", "#b47aff", "#e6ccff", "#ffffff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.98) return;
  const R = new Rng(o.seed);
  const HL = 64;                                                // 반 길이
  const run = ease.outCubic(Math.min(1, t / 0.3)) * HL;         // 금이 달려 나간 거리
  const open = k < 0.3 ? 0 : k < 0.55 ? ease.outCubic((k - 0.3) / 0.25) : k < 0.75 ? 1 : 1 - ease.inCubic((k - 0.75) / 0.23);
  const W = 5.5 * open;                                         // 가운데 반 너비
  // 금의 중심선: 고정된 지그재그 (칸마다 정해진 흔들림)
  const zig = (x) => { const i = Math.floor((x + HL) / 4), f = ((x + HL) / 4) - i; const r0 = Math.sin(i * 12.9898 + o.seed) * 2.4, r1 = Math.sin((i + 1) * 12.9898 + o.seed) * 2.4; return r0 + (r1 - r0) * f; };
  // 틈과 가장자리
  p.each(-HL - 1, -12, HL + 1, 12, (x, y, sx, sy) => {
    if (Math.abs(x) > run) return;
    const u = Math.abs(x) / HL, cy = zig(x) * (1 - u * 0.3);
    const hw = W * Math.pow(Math.max(0, 1 - u * u), 0.8) + 0.5; // 반 너비 (끝으로 뾰족)
    const d = Math.abs(y - cy);
    if (d > hw + 1.6) return;
    if (d <= hw - 0.6 && hw > 1.2) {                            // 안쪽: 공허, 드문드문 별빛
      const h = Math.sin(Math.floor(x) * 127.1 + Math.floor(y) * 311.7) * 43758.5, st = h - Math.floor(h) > 0.975 ? C[3] : C[0];
      p.blendPx(sx, sy, st, 0.95);
    } else if (d <= hw + 0.4) {                                 // 입술: 흰 테
      p.blendPx(sx, sy, open > 0.1 || run < HL ? WHITE : C[3], 0.95 * (1 - u * 0.4));
    } else {                                                    // 바깥 번짐: 보랏빛
      p.blendPx(sx, sy, C[2], 0.55 * (1 - (d - hw - 0.4) / 1.2) * (1 - u * 0.5));
    }
  });
  // 달려 나가는 금의 끝: 하얀 불꽃
  if (run < HL - 0.5) for (const s of [-1, 1]) {
    const x = s * run, y = zig(x);
    p.disc(x, y, 1.6, WHITE, 1);
    p.blend(x + s * 2, y, C[3], 0.7);
  }
  // 하얀 조각: 가장자리에서 떨어져 위아래로 흩어지며 돈다
  for (let i = 0; i < 12; i++) {
    const x0 = R.range(-HL * 0.8, HL * 0.8), side = R.next() < 0.5 ? -1 : 1, st = R.range(0.3, 0.6), life = R.range(0.3, 0.45);
    const v = R.range(10, 18), sp = R.range(-10, 10);
    const s = (k - st) / life;
    if (s <= 0 || s >= 1 || Math.abs(x0) > run) continue;
    const x = x0 + R.range(-4, 4) * s, y = zig(x0) + side * (2 + v * ease.outCubic(s)), r = sp * s;
    const cx = Math.cos(r), cy = Math.sin(r);
    p.blend(x, y, WHITE, 1 - s);
    p.blend(x + cx, y + cy, C[3], 0.8 * (1 - s));
    p.blend(x - cx * 0.8 + cy, y - cy * 0.8 - cx, C[2], 0.6 * (1 - s));
  }
  // 빨려 드는 티끌: 둘레에서 틈으로
  for (let i = 0; i < 14; i++) {
    const x0 = R.range(-HL * 0.7, HL * 0.7), side = R.next() < 0.5 ? -1 : 1, st = R.range(0.3, 0.7), life = R.range(0.2, 0.3);
    const s = (k - st) / life;
    if (s <= 0 || s >= 1 || open < 0.2) continue;
    const y = zig(x0) + side * (14 - 12 * ease.inQuad(s));
    p.blend(x0, y, C[3], 0.9 * Math.sin(Math.PI * s));
    p.blend(x0, y - side, C[2], 0.5 * Math.sin(Math.PI * s));
  }
}
