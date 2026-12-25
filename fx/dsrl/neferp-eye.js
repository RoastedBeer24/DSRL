// 네페르 버스트 '라의 눈'(반복): 하늘에 열린 태양의 눈(우제트). 금빛 눈썹 띠, 아몬드꼴 눈꺼풀(금 테) 안은 짙은 청금석,
// 눈동자는 흰 심지의 작은 태양이 맥박치고 빛살이 돈다. 눈 아래로 곧은 눈물 줄과 말려 올라가는 꼬리 무늬, 뒤로 옅은 빛살 후광.
// 광선은 눈동자(중심 0,0)에서 게임이 그린다. 0.8초. open 옵션으로 덜 뜬 눈을 그린다(neferp-eye-open 이 같은 그림을 쓴다).
import { fit, WHITE, clamp, TAU, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL nefer eye of Ra", desc: "A Wedjat sun eye open in the sky: gold brow band, almond lids rimmed gold over deep lapis, a pulsing small-sun pupil with turning rays, the straight tear line and curled tail below, faint ray halo behind.",
  tags: ["dsrl", "sun", "holy", "loop", "burst"],
  size: [272, 192], density: 2, origin: [136, 88], duration: 0.8, loop: true, fps: 20, bg: "dark",
  // 짙은 금, 금, 연금, 주황, 청금석, 청록
  options: { palette: ["#8a4a0a", "#ffc030", "#fff0a0", "#ff8a2a", "#16206a", "#5ae8d8"], open: 1 },
};

const W = 44, H = 17;
// 눈꺼풀 높이: 가운데가 가장 높고 양끝(눈꼬리)에서 0. 위는 둥글게, 아래는 납작하게
const upper = (x, o) => -H * o * Math.pow(Math.max(0, 1 - (x / W) ** 2), 0.75);
const lower = (x, o) => H * 0.62 * o * Math.max(0, 1 - (x / W) ** 2);

export function eye(p, t, o, open) {
  const C = fit(o.palette, 6), k = t / 0.8, pulse = 0.5 + 0.5 * Math.sin(k * TAU);
  const O = clamp(open, 0, 1.15);
  // 후광 빛살 (뜬 만큼)
  const ha = clamp((O - 0.3) / 0.7);
  if (ha > 0) for (let i = 0; i < 18; i++) {
    const a = i * TAU / 18 + k * TAU / 18, L = (i % 2 ? 10 : 18) * (0.85 + 0.15 * pulse), r0 = 30;
    for (let d = r0; d < r0 + L; d += 0.6) {
      const q = (d - r0) / L;
      p.blend(Math.cos(a) * d * 1.25, Math.sin(a) * d * 0.95, q < 0.3 ? C[2] : C[1], 0.32 * ha * (1 - q));
    }
  }
  // 눈썹 띠: 위로 휜 굵은 금 띠
  for (let x = -W * 0.85; x <= W + 6; x += 0.5) {
    const u = x / W, y = -H - 7 - 5 * (1 - u * u) + (x > W * 0.7 ? (x - W * 0.7) * 0.25 : 0);
    for (let d = 0; d < 3; d++) p.blend(x, y + d, d === 0 ? C[2] : d === 1 ? C[1] : C[0], O > 0.05 ? 1 : 0.6);
  }
  // 눈 속: 청금석. 눈동자 태양
  const pr = 10.5 * (0.95 + 0.05 * pulse);
  p.each(-W, -H - 1, W, H, (x, y, px, py) => {
    const xx = x + 0.5, yy = y + 0.5;
    if (yy < upper(xx, O) || yy > lower(xx, O)) return;
    const r = Math.hypot(xx - 1, yy);
    let c = C[4], a = 0.92;
    if (r < pr) c = r < 3 ? WHITE : r < 5.5 ? C[2] : r < 8.5 ? C[1] : C[3], a = 1;
    else if (r < pr + 3) { const q = (r - pr) / 3; c = C[3]; a = 0.6 * (1 - q) + 0.35; }
    p.blendPx(px, py, c, a);
    // 눈동자 안 빛살
    if (r >= 5.5 && r < pr) { const an = Math.atan2(yy, xx - 1) - k * TAU / 3; if (Math.abs(Math.sin(an * 6)) > 0.9) p.blendPx(px, py, C[2], 0.8); }
  });
  // 눈꺼풀 금 테 (위 두껍게)
  for (let x = -W; x <= W; x += 0.5) {
    const yu = upper(x, O), yl = lower(x, O);
    p.blend(x, yu - 1, C[0], 1); p.blend(x, yu, C[1], 1); p.blend(x, yu + 0.8, C[2], 0.7);
    p.blend(x, yl, C[1], 1); p.blend(x, yl + 1, C[0], 0.9);
  }
  // 눈꼬리 선: 바깥 눈꼬리에서 오른쪽으로 길게
  for (let x = W; x <= W + 12; x += 0.5) { p.blend(x, -0.5, C[1], 1); p.blend(x, 0.5, C[0], 0.9); }
  // 눈물 줄: 아래로 곧게
  const tx = -6, ty0 = lower(tx, O);
  for (let y = ty0; y <= ty0 + 22 * Math.max(O, 0.2); y += 0.5) { p.blend(tx, y, C[1], 1); p.blend(tx + 1, y, C[0], 0.9); }
  // 꼬리 무늬: 아래로 비스듬히 내려가 안으로 말린다
  const sx = 12, sy0 = lower(sx, O);
  for (let i = 0; i <= 60; i++) {
    const q = i / 60;
    let x, y;
    if (q < 0.5) { x = sx + 14 * q * 2; y = sy0 + 16 * q * 2 * Math.max(O, 0.2); }
    else { const a = (q - 0.5) * 2 * 1.7 * Math.PI, rr = 6 * (1 - (q - 0.5) * 1.2); x = sx + 14 - 6 + Math.cos(a) * rr; y = sy0 + 16 * Math.max(O, 0.2) - Math.sin(a) * rr * 0.9; }
    p.blend(x, y, C[1], 1); p.blend(x + 0.7, y + 0.7, C[0], 0.8);
  }
  // 눈동자 반짝임
  if (O > 0.6) { p.blend(-2, -3, WHITE, 1); p.blend(-3, -3, WHITE, 0.6); p.blend(-2, -4, WHITE, 0.6); }
}

export function draw(p, t, o) {
  p = hd(p); eye(p, t, o, o.open); }
