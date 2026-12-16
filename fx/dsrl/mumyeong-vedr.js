// 무명객: 베드르폴니르의 바람 모습(반복 0.36초, 옆모습, 오른쪽으로 난다). 예지가 켜져 있을 때 기체 둘레를 돌고,
// 예지로 피할 때 앞장서 날며, 강화 '매서운 부리'에서는 적에게 날아가 쫀다. 게임이 날아가는 방향으로 돌려 그린다.
// 희고 둥근 작은 새: 통통한 몸, 작은 머리, 짧은 금빛 부리, 까만 눈, 퍼덕이는 날개(깃 결이 보이는 부채꼴), 짧은 꼬리깃. 옥빛 테와 흩날리는 빛 가루.
import { fit, WHITE, cycle, TAU, hex } from "../../core/index.js";

export const meta = {
  name: "DSRL mumyeong vedrfolnir", desc: "A tiny round white hawk made of wind flying right: plump body, small head, short gold beak, dark eye, a flapping fan wing with feather lines, a short tail, jade rim light and drifting motes.",
  tags: ["dsrl", "wind", "bird", "critter", "loop"],
  size: [38, 30], origin: [20, 15], duration: 0.36, loop: true, fps: 25, bg: "dark",
  options: { palette: ["#12403a", "#2f9480", "#7fe0b8", "#d2fbe4", "#ffffff"], beak: ["#b8802a", "#ffd870"], seed: 5 },
};

const inEll = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};
const EYE = hex("#1a2a30");

export function draw(p, t, o) {
  const G = fit(o.palette, 5), Bk = fit(o.beak, 2), ph = (t / meta.duration) * TAU;
  const bob = Math.round(-Math.sin(ph) * 1.0);
  // 꼬리깃: 짧은 부채 셋
  for (let i = 0; i < 3; i++) {
    const x1 = -12 - (i === 1 ? 1.5 : 0) + Math.sin(ph + i) * 0.5, y1 = 1 + (i - 1) * 2.2 + bob * 0.6;
    lineB(p, -5, 1 + bob, x1, y1, (u) => (u < 0.5 ? G[4] : G[3]), (u) => 1 - u * 0.4);
    lineB(p, -5, 2 + bob, x1 + 1, y1 + 1, G[2], (u) => 0.7 - u * 0.4);
  }
  // 날개: 어깨에서 부채꼴로 퍼덕인다 (위로 올렸다 아래로 친다)
  const wa = Math.PI + 0.25 + 1.15 * Math.sin(ph);
  const sx0 = 1, sy0 = -1 + bob, L = 12;
  const tips = [];
  for (let i = 0; i < 5; i++) {
    const a = wa + (i - 2) * 0.2 * (1 + 0.3 * Math.cos(ph));
    const l = L - Math.abs(i - 1.2) * 1.7;
    tips.push([sx0 + Math.cos(a) * l, sy0 + Math.sin(a) * l]);
  }
  p.each(-16, -15, 16, 15, (x, y, sx, sy) => {
    for (let i = 0; i < tips.length - 1; i++) {
      const [ax, ay] = tips[i], [bx, by] = tips[i + 1];
      const d1 = (ax - sx0) * (y - sy0) - (ay - sy0) * (x - sx0), d2 = (bx - ax) * (y - ay) - (by - ay) * (x - ax), d3 = (sx0 - bx) * (y - by) - (sy0 - by) * (x - bx);
      if ((d1 >= 0 && d2 >= 0 && d3 >= 0) || (d1 <= 0 && d2 <= 0 && d3 <= 0)) { p.blendPx(sx, sy, G[3], 0.8); return; }
    }
  });
  tips.forEach(([x, y], i) => lineB(p, sx0, sy0, x, y, (u) => (u > 0.75 ? G[2] : i === 0 ? WHITE : G[4]), (u) => (i === 0 ? 1 : 0.9 - u * 0.2)));
  // 몸통 + 머리: 통통하고 희다. 위쪽이 밝고 아래 테는 옥빛
  p.each(-8, -8, 11, 7, (x, y, sx, sy) => {
    const yb = y - bob;
    const body = inEll(x, yb, -0.5, 1, 6.2, 4.4), head = inEll(x, yb, 5.2, -2, 3.7, 3.5);
    if (body > 1 && head > 1) return;
    const rim = body > 0.62 && head > 0.55;
    const low = yb > (x > 2 ? -0.5 : 2.2);
    p.blendPx(sx, sy, rim ? (low ? G[2] : G[3]) : low ? G[3] : WHITE, 1);
  });
  // 가슴의 깃 결
  lineB(p, -2, 3 + bob, 0, 4 + bob, G[2], 0.7);
  lineB(p, 1, 3 + bob, 3, 4 + bob, G[2], 0.7);
  // 부리와 눈
  p.px(9, -2 + bob, Bk[1]); p.px(10, -1 + bob, Bk[1]); p.px(9, -1 + bob, Bk[0]);
  p.px(6, -3 + bob, EYE); p.px(7, -3 + bob, EYE);
  p.blend(6, -4 + bob, WHITE, 0.9);
  // 빛 가루: 날개 끝과 꼬리에서 뒤로
  cycle(t, meta.duration, 8, o.seed, 0.3, (age, life, R, i) => {
    const k = age / life, fromTail = i % 2 === 0;
    const [tx, ty] = tips[0];
    const x0 = fromTail ? -12 + R.range(0, 2) : tx, y0 = fromTail ? 1 + R.range(-2, 2) : ty;
    const x = x0 - k * R.range(4, 9), y = y0 + Math.sin(age * 16 + i) * 0.8;
    p.blend(x, y, k < 0.35 ? WHITE : G[3], (1 - k) * 0.85);
  });
}
