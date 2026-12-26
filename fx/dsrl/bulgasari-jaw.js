// 불가사리의 한 입 예고: 붉은 원 안에서 위아래 잇몸과 굽은 엄니가 천천히 다물려 온다. 게임이 예고가 찬 만큼(k) 칸을 골라 그린다 (반복 재생이 아니다).
// 원의 반지름은 44 (게임이 판정 크기에 맞춰 키운다). 니힐 메아리는 -nihil 변형
import { fit, clamp, ease, Rng, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL bulgasari jaw", desc: "Telegraph of a greedy bite: inside a hot rim, two gums of curved fangs slowly close; frame = progress.",
  tags: ["dsrl", "dokkaebi", "bite", "telegraph"],
  size: [208, 208], density: 2, origin: [104, 104], duration: 0.6, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#3a0610", "#b0182a", "#ff5a46", "#ffc0a0", "#ffffff"], seed: 4 },
};
export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = clamp(t / (meta.duration - 1 / meta.fps)), R0 = 44, R = new Rng(o.seed);
  const gap = 25 * (1 - ease.inQuad(k)) + 1.5, heat = 0.35 + 0.65 * k;
  // 바닥: 가운데로 갈수록 옅은 붉은 그늘
  p.each(-48, -48, 48, 48, (x, y, sx, sy) => {
    const d = Math.hypot(x, y) / R0;
    if (d > 1) return;
    p.blendPx(sx, sy, d > 0.8 ? C[1] : C[0], (0.12 + 0.2 * d * d) * (0.6 + 0.6 * k));
  });
  // 잇몸과 엄니 (원 안으로 자른다)
  for (const s of [-1, 1]) {
    p.each(-46, -46, 46, 46, (x, y, sx, sy) => {
      const yy = y * s, d = Math.hypot(x, y);
      if (d > R0 - 0.5 || yy <= 0) return;
      const edge = gap * 0.5 + 12 + 5 * (1 - (x / R0) ** 2) + 1.2 * Math.sin(x * 0.42 + s);
      if (yy < edge) return;
      const q = (yy - edge);
      p.blendPx(sx, sy, q < 1.3 ? C[3] : q < 3.4 ? C[2] : q < 8 ? C[1] : C[0], (q < 3.4 ? 0.95 : 0.8 - q * 0.02) * (0.5 + 0.5 * k));
    });
    for (let i = 0; i < 7; i++) {
      const u = (i - 3) / 3.45, x = u * 38 + (s > 0 ? 5.6 : 0) * (1 - Math.abs(u)), arch = 1 - (x / R0) ** 2;
      const by = s * (gap * 0.5 + 13.5 + 5 * arch), L = (13.5 + 6.5 * arch) * (i % 2 ? 0.78 : 1), w = 4.9 - Math.abs(u) * 1.5;
      if (Math.hypot(x, by) > R0 - 1) continue;
      const tip = [x - u * 5, by - s * L];
      p.poly([[x - w, by], [x + w, by], [x + w * 0.45 - u * 2, by - s * L * 0.55], tip, [x - w * 0.6 - u * 2, by - s * L * 0.5]], C[3], 0.75 + 0.25 * k);
      p.poly([[x - w * 0.7, by], [x + w * 0.15, by], [x - w * 0.1 - u * 2, by - s * L * 0.55], tip, [x - w * 0.5 - u * 2, by - s * L * 0.5]], WHITE, 0.8 + 0.2 * k);
      p.line(x + w, by, tip[0], tip[1], C[1], 0.9);
    }
  }
  // 테두리: 달아오르는 고리와 안쪽으로 난 톱니
  p.each(-50, -50, 50, 50, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), a = Math.atan2(y, x), saw = Math.abs(((a / Math.PI * 16 + 32) % 1) - 0.5) * 2;
    const e = d - R0;
    if (Math.abs(e) < 1.35) p.blendPx(sx, sy, Math.abs(e) < 0.55 ? C[3] : C[2], heat);
    else if (e < 0 && e > -1.3 - 3.4 * saw * heat) p.blendPx(sx, sy, C[2], 0.75 * heat);
    else if (e > 0 && e < 4.5) p.blendPx(sx, sy, C[1], (1 - e / 4.5) * 0.45 * heat);
  });
  // 다물리는 틈으로 떨어지는 침과 불티
  for (let i = 0; i < 10; i++) {
    const x = R.range(-28, 28), s = clamp((k * 1.6 + R.next()) % 1), y = -gap * 0.5 + s * gap;
    p.disc(x, y, 1.0 * (1 - s) + 0.4, i % 2 ? C[3] : C[2], 0.7 * heat);
  }
}
