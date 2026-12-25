// 츠즈라: 은실이 튕기는 순간. 실을 따라 흰 빛이 번쩍이고, 세 반파로 크게 떨리며 잦아들고(매듭은 게임의 실이 그린다),
// 은빛·금빛 실밥 부스러기가 실과 수직으로 튀어 흩어진다. 게임이 rot 로 실 방향에 맞춘다. 0.5초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const HL = 56;   // 실 반 길이
const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL tsuzura pluck", desc: "A taut silver silk thread is plucked: a white flash runs along it, it shivers in a three-loop standing wave that dies down, and silver and gold lint flicks off perpendicular.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [248, 64], density: 2, origin: [124, 32], duration: 0.5, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0e30", "#6a4ab8", "#c8c4f0", "#ffe08a", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const k = t / meta.duration;
  const amp = 6 * Math.pow(1 - k, 2);
  const fade = 1 - seg(t, 0.3, 0.48);
  const flash = 1 - seg(t, 0, 0.1);
  // 떨리는 실: 정상파 (마디 둘)
  let px = -HL, py = 0;
  for (let x = -HL; x <= HL; x += 1) {
    const w = Math.sin(Math.PI * 3 * (x + HL) / (2 * HL));
    const y = amp * w * Math.cos(t * 95);
    const end = Math.min(1, (HL - Math.abs(x)) / 10);
    bline(p, px, py, x, y, flash > 0.3 ? WHITE : C[2], (0.55 + 0.45 * flash) * fade * end);
    // 떨리는 자취 (흐린 겹)
    p.blend(x, -y * 0.6, C[1], 0.3 * fade * end * (1 - k));
    px = x; py = y;
  }
  // 실밥 부스러기: 실과 수직으로 튄다
  for (let i = 0; i < 16; i++) {
    const x0 = (rand(i, 3) - 0.5) * 2 * HL * 0.9, s = rand(i, 4) < 0.5 ? -1 : 1;
    const d = ease.outCubic(seg(t, 0.02, 0.42)) * (5 + rand(i, 5) * 10);
    const x = x0 + (rand(i, 6) - 0.5) * 6 * k, y = s * (1 + d);
    const c = rand(i, 7) < 0.3 ? C[3] : C[2];
    const a = (1 - seg(t, 0.15 + rand(i, 8) * 0.15, 0.46)) * 0.95;
    if (a <= 0) continue;
    p.blend(x, y, rand(i, 9) < 0.35 ? WHITE : c, a);
    p.blend(x, y - s, c, a * 0.5);
  }
}
