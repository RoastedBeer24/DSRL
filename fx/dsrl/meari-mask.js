// 메아리: 떠 있는 종이 탈 (돈다. 게임이 dur 로 떠 있는 시간을 정한다). 탈놀이에서 남의 패턴을 흉내 내는 탈, 겹 1 의 엿듣는 탈.
// 하얀 종이 탈이 아래위로 살짝 떠 흔들리고, 양옆에 먹색 술 두 가닥과 턱 밑 작은 금 방울이 흔들린다.
// 얼굴(face): laugh 웃는 탈(^ ^ 눈, 귀까지 찢어진 입, 붉은 볼), cry 우는 탈(처진 눈, 먹물 눈물 자국, 처진 입), crack 깨진 탈(한쪽 눈이 뚫리고 금이 간 이빨 웃음).
// 색: palette(종이), ink(먹), bell(방울), cheek(볼)
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL meari paper mask", desc: "A floating white paper mask bobbing gently, ink tassels and a tiny gold bell swaying below; laughing, crying or cracked face.",
  tags: ["dsrl", "dokkaebi", "mask", "loop"],
  size: [60, 80], density: 2, origin: [30, 26], duration: 1.6, loop: true, fps: 15, bg: "dark",
  options: {
    palette: ["#24202e", "#5a5a78", "#b8bcd4", "#eef0fa", "#ffffff"],
    ink: ["#14101c", "#2a2434", "#8a84a0"], bell: ["#6a5010", "#d8b050", "#fff0b0"], cheek: "#ff8aa0",
    face: "laugh",
  },
};

const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, c, a); }
};

export function draw(p, t, o) {
  p = hd(p);
  const P = fit(o.palette, 5), I = fit(o.ink, 3), B = fit(o.bell, 3), CK = fit([o.cheek], 1)[0];
  const ph = (t / meta.duration) * Math.PI * 2;
  const bob = Math.round(Math.sin(ph) * 1.2);
  const sw = Math.sin(ph + 0.8);
  // 술 두 가닥 (탈 귀퉁이에서 늘어져 흔들린다)
  for (const sx of [-1, 1]) {
    const x0 = sx * 7, y0 = 3 + bob;
    let px = x0, py = y0;
    for (let i = 1; i <= 9; i++) {
      const x = x0 + sx * 0.4 * i + sw * 0.25 * i * i / 9, y = y0 + i * 1.25;
      lineB(p, px, py, x, y, I[2], 0.95); px = x; py = y;
    }
    for (let k = -1; k <= 1; k++) lineB(p, px + k, py, px + k + sw * 0.8, py + 5, k === 0 ? I[1] : I[2], 0.9);
    p.blend(px, py - 0.5, B[1], 1);
  }
  // 턱 밑 방울
  const bx = Math.round(sw * 1.6), by = 12 + bob;
  lineB(p, 0, 8 + bob, bx, by - 2, I[2], 0.9);
  p.each(bx - 3, by - 3, bx + 3, by + 3, (x, y, sx, sy) => {
    const dx = x - bx, dy = y - by;
    if (dx * dx + dy * dy > 4.4) return;
    p.blendPx(sx, sy, dy < -0.8 ? B[2] : dy > 0.9 ? B[0] : B[1], 1);
  });
  p.blend(bx, by + 1, I[0], 1);
  // 탈 (종이: 왼쪽 위가 밝고 테두리가 옅은 쥐색)
  const RX = 7.2, RY = 8.8, cy = bob;
  p.each(-RX - 1, -RY - 1 + cy, RX + 1, RY + 1 + cy, (x, y, sx, sy) => {
    const u = x / RX, v = (y - cy) / RY, d = Math.hypot(u, v);
    if (d > 1) return;
    let c = d > 0.86 ? P[2] : (u + v < -0.6 ? P[4] : P[3]);
    if (d > 0.86 && u + v < -0.4) c = P[3];
    p.blendPx(sx, sy, c, 1);
  });
  const f = o.face;
  const ink = (x, y) => p.blend(x, y + cy, I[0], 1);
  if (f === "laugh" || f === "crack") {
    // 웃는 눈 ^ ^ (crack 은 왼쪽 눈 대신 뚫린 구멍)
    for (const sx of [-1, 1]) {
      if (f === "crack" && sx < 0) {
        p.each(-6, -5 + cy, -1, 0 + cy, (x, y, px, py) => { if (Math.hypot(x + 3.3, y - cy + 2.4) < 1.9) p.blendPx(px, py, I[0], 1); });
        continue;
      }
      for (let i = -2; i <= 2; i++) ink(sx * 3.3 + i, -2.6 - (2 - Math.abs(i)) * 0.6 + (i * sx > 0 ? 0.6 : 0));
    }
    // 귀까지 찢어진 입: 위 테가 치켜 올라간 초승달, 속은 먹, 붉은 잇몸 줄
    p.each(-7, 0 + cy, 7, 7 + cy, (x, y, px, py) => {
      const yy = y - cy, top = 2.6 - 0.06 * x * x - (Math.abs(x) > 4 ? (Math.abs(x) - 4) * 0.7 : 0), bot = 3.2 + 2.4 * (1 - (x / 6.2) ** 2);
      if (Math.abs(x) > 6.4 || yy < top || yy > bot) return;
      const teeth = f === "crack" && yy < top + 1.2 && Math.floor(x + 7) % 2 === 0 && Math.abs(x) < 5;
      p.blendPx(px, py, teeth ? P[4] : (yy > bot - 0.6 && Math.abs(x) < 3.5 ? CK : I[0]), 1);
    });
    if (f === "laugh") for (const sx of [-1, 1]) for (let i = 0; i < 2; i++) p.blend(sx * (5 - i), 0.5 + cy, CK, 0.75);
    if (f === "crack") {
      // 금: 오른쪽 위에서 뚫린 눈을 지나 아래로
      const pts = [[5, -8], [3, -5], [4, -3], [1, -1], [-1, 1], [-3, 3], [-2, 6], [-4, 8]];
      for (let i = 1; i < pts.length; i++) lineB(p, pts[i - 1][0], pts[i - 1][1] + cy, pts[i][0], pts[i][1] + cy, I[1], 0.95);
    }
  } else {
    // 우는 탈: 바깥으로 처진 눈, 먹물 눈물 자국, 처진 작은 입
    for (const sx of [-1, 1]) {
      for (let i = -2; i <= 2; i++) ink(sx * 3.3 + i, -2.4 + i * sx * 0.45);
      const drip = 2 + 2.5 * (0.5 + 0.5 * Math.sin(ph * 0.5 + sx));
      lineB(p, sx * 3.6, -1 + cy, sx * 3.8, -1 + drip + cy, I[1], 0.85);
    }
    p.each(-4, 2 + cy, 4, 7 + cy, (x, y, px, py) => {
      const yy = y - cy, top = 3.6 + 0.12 * x * x * -1 + 0.8, ar = Math.abs(yy - (3.4 + 0.14 * x * x));
      if (Math.abs(x) < 3.4 && ar < 0.7) p.blendPx(px, py, I[0], 1);
    });
  }
}
