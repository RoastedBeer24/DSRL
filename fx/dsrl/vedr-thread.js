// 균열의 베드르폴니르 '미래의 실': 광선을 따라 이어 붙이는 타일(반복, 오른쪽이 끝 쪽. 가로 48 로 이음매 없이 이어진다).
// mode "warn": 가늘게 떨리는 흰 실에 보랏빛 번짐, 빛 구슬 하나가 끝 쪽으로 흐른다(매듭이 갈 방향).
// mode "on": 켜진 실. 흰 심지에 보라 가장자리, 결이 끝 쪽으로 빠르게 흐르고 가장자리에서 불티가 튄다.
// strands 3 이면 '모든 미래의 현': 세 가닥이 한 줄을 이룬다(warn), 켜지면 줄 전체가 빛난다(on).
import { fit, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL vedrfolnir fate thread tile", desc: "A tileable thread of fate: in warn mode a thin trembling white thread with a violet haze and a bead of light flowing along it; in on mode a lit beam with a white core, violet edges and fast ripples. Three strands make a wide string.",
  tags: ["dsrl", "rift", "beam", "tile", "loop"],
  size: [96, 64], density: 2, origin: [0, 32], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a0f3a", "#5a2ea8", "#b47aff", "#e8dcff", "#ffffff"], mode: "warn", strands: 1 },
};
const TW = 48;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration, n = o.strands;
  if (o.mode === "warn") {
    if (n > 1) p.each(0, -15, TW, 15, (x, y, sx, sy) => p.blendPx(sx, sy, C[1], 0.16 + 0.05 * Math.sin((x / TW) * TAU + k * TAU)));
    for (let s = 0; s < n; s++) {
      const y0 = n > 1 ? (s - 1) * 10 : 0, ph = s * 2.1;
      const yy = (x) => y0 + Math.sin((x / TW) * TAU * 2 + k * TAU + ph) * 1.2 + Math.sin((x / TW) * TAU * 5 - k * TAU * 2 + ph) * 0.5;
      for (let x = 0; x < TW; x += 0.5) {
        const y = yy(x);
        p.blend(x, y - 1, C[2], 0.3); p.blend(x, y + 1, C[2], 0.3); p.blend(x, y, WHITE, 0.92);
      }
      const bx = ((k + s * 0.37) * TW) % TW;
      for (const dx of [0, -TW, TW]) { p.glow(bx + dx, yy(bx), 4, C[2], 0.55); p.disc(bx + dx, yy(bx), 1.4, WHITE, 1); }
    }
    return;
  }
  // 켜진 실 / 현
  const hw = n > 1 ? 14.5 : 5.5;
  p.each(0, -16, TW, 16, (x, y, sx, sy) => {
    const ay = Math.abs(y), rip = 0.5 + 0.5 * Math.sin((x / TW) * TAU * 3 - k * TAU * 2 + ay * 0.5);
    const edge = hw + Math.sin((x / TW) * TAU * 4 + k * TAU * 2) * 0.7;
    if (ay > edge) return;
    const e = ay / edge;
    if (e < 0.3 + 0.12 * rip) return p.blendPx(sx, sy, WHITE, 1);
    if (e < 0.58) return p.blendPx(sx, sy, rip > 0.6 ? WHITE : C[3], 0.95);
    if (e < 0.84) return p.blendPx(sx, sy, C[2], 0.85);
    p.blendPx(sx, sy, C[1], 0.6);
  });
  for (let i = 0; i < 5; i++) {
    const x = ((i * 11.3 + k * TW * 2) % TW), y = (i % 2 ? 1 : -1) * (hw + 0.5 + ((i * 7) % 3));
    p.blend(x, y, WHITE, 0.9); p.blend(x - 1, y, C[2], 0.6);
  }
}
