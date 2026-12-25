// 스카디: 흰 설원 늑대 (반복 0.5초, 옆모습, 오른쪽으로 달린다). 게임이 늑대 졸개 자리에 그린다(왼쪽으로 갈 때는 뒤집어).
// 덥수룩한 흰 털(위가 밝고 배 쪽은 얼음빛 그늘), 남색 윤곽, 쫑긋한 귀, 얼음빛으로 빛나는 눈, 남색 가죽 하네스와 가슴의 얼음 결정 장식,
// 크게 흔들리는 복슬 꼬리, 네 다리로 뛰는 갤럽. 발밑에서 눈가루가 튀어 뒤로 흩어진다.
// 색: fur(그늘 → 흰), navy(윤곽·하네스), ice(눈·결정)
import { fit, WHITE, cycle, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL skadi snow wolf", desc: "A white snow wolf galloping right: shaggy fur lit from above, navy outline and harness with an ice crystal pendant, glowing ice-blue eye, bushy swaying tail, snow kicked up behind.",
  tags: ["dsrl", "ice", "critter", "loop"],
  size: [104, 64], density: 2, origin: [54, 36], duration: 0.5, loop: true, fps: 16, bg: "dark",
  options: {
    fur: ["#5a6a9a", "#9cb2da", "#d4e2f6", "#f4f8ff", "#ffffff"],
    navy: ["#141c3c", "#2a3a78", "#4a62b8"],
    ice: ["#3a8ad8", "#8ad8ff", "#e0f8ff"], seed: 3,
  },
};

const E = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;
const segD = (x, y, ax, ay, bx, by) => {
  const dx = bx - ax, dy = by - ay, L = dx * dx + dy * dy || 1;
  const u = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / L));
  return Math.hypot(x - ax - dx * u, y - ay - dy * u);
};

// 다리 하나: 어깨(엉덩이) → 무릎 → 발. a 는 흔들림 각 (앞으로 +)
function leg(px, py, a, bend) {
  const kx = px + Math.sin(a) * 4.6, ky = py + Math.cos(a) * 4.6;
  const b = a + bend;
  return [[px, py], [kx, ky], [kx + Math.sin(b) * 4.8, ky + Math.cos(b) * 4.8]];
}

export function draw(p, t, o) {
  p = hd(p);
  const F = fit(o.fur, 5), N = fit(o.navy, 3), I = fit(o.ice, 3);
  const ph = (t / meta.duration) * TAU;
  const by = -Math.sin(ph * 2) * 0.8 - Math.sin(ph) * 0.6;      // 몸이 들썩인다
  const stretch = Math.sin(ph) * 1.2;                             // 갤럽: 늘어났다 모였다
  // 다리 (가까운 쪽 / 먼 쪽). 앞다리와 뒷다리는 반 박자 어긋난다
  const fA = Math.sin(ph) * 0.95, bA = Math.sin(ph + Math.PI) * 0.95;
  const legsNear = [leg(6 + stretch * 0.5, 3 + by, fA, -Math.max(0, Math.cos(ph)) * 1.0), leg(-9 - stretch * 0.5, 2 + by, -bA, Math.max(0, -Math.cos(ph)) * 1.1 + 0.25)];
  const legsFar = [leg(4 + stretch * 0.5, 3 + by, fA - 0.5, -0.6), leg(-11 - stretch * 0.5, 2 + by, -bA + 0.5, 0.5)];
  // 꼬리: 엉덩이에서 뒤로 크게 휘며 흔들린다
  const tail = [];
  for (let i = 0; i <= 8; i++) {
    const u = i / 8;
    tail.push([-13 - stretch * 0.4 - u * 9.5, -3 + by + u * 1.5 + Math.sin(ph + u * 2.2) * (0.8 + u * 2.2), 2.0 + 1.9 * Math.sin(u * Math.PI * 0.85)]);
  }
  // 몸 안팎 판정: 0 바깥, 1 먼 다리, 2 몸
  const inBody = (x, y) => {
    if (E(x, y, -2.5, -1 + by, 9.6 + stretch * 0.3, 5.0) <= 1) return true;
    if (E(x, y, 5 + stretch * 0.3, 0.2 + by, 6, 5.8) <= 1) return true;            // 가슴
    if (E(x, y, -8.5 - stretch * 0.3, -0.6 + by, 5.4, 5.2) <= 1) return true;      // 엉덩이
    if (E(x, y, -8.6 - stretch * 0.5, 2.4 + by, 3.6, 3.6) <= 1) return true;       // 뒷다리 허벅지
    if (E(x, y, 10 + stretch * 0.3, -3.6 + by, 4.0, 4.8) <= 1) return true;        // 목
    const hx = 13.6 + stretch * 0.3, hy = -6.2 + by;
    if (E(x, y, hx, hy, 4.8, 4.1) <= 1) return true;                                // 머리
    if (E(x, y, hx + 4.8, hy + 1.2, 3.8, 1.9) <= 1) return true;                   // 주둥이
    if (E(x, y, hx + 3.6, hy + 2.8, 2.8, 1.2) <= 1) return true;                   // 아래턱
    // 귀 둘
    const ear = (x0, y0, x1, y1, x2, y2) => {
      const d1 = (x1 - x0) * (y - y0) - (y1 - y0) * (x - x0), d2 = (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1), d3 = (x0 - x2) * (y - y2) - (y0 - y2) * (x - x2);
      return (d1 >= 0 && d2 >= 0 && d3 >= 0) || (d1 <= 0 && d2 <= 0 && d3 <= 0);
    };
    if (ear(hx - 1.0, hy - 2.8, hx + 0.6, hy - 8.2, hx + 2.6, hy - 2.6)) return true;
    if (ear(hx - 3.6, hy - 2.2, hx - 2.8, hy - 7.0, hx - 0.6, hy - 3.0)) return true;
    // 갈기: 목덜미의 덥수룩한 털
    if (E(x, y, 7 + stretch * 0.3, -5.5 + by, 4.5, 2.6) <= 1) return true;
    for (const [tx, ty, tr] of tail) if (Math.hypot(x - tx, y - ty) <= tr) return true;
    return false;
  };
  const inLeg = (x, y, legs, w) => legs.some((L) => segD(x, y, ...L[0], ...L[1]) <= w || segD(x, y, ...L[1], ...L[2]) <= w * 0.9);
  const W = 52, H = 32, ox = 27, oy = 18;
  const grid = new Array(W * H).fill(0);
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const x = i - ox + 0.5, y = j - oy + 0.5;
    if (inBody(x, y) || inLeg(x, y, legsNear, 1.25)) grid[j * W + i] = 2;
    else if (inLeg(x, y, legsFar, 1.15)) grid[j * W + i] = 1;
  }
  // 윤곽 (남색) 먼저
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    if (grid[j * W + i]) continue;
    const nb = (a, b) => a >= 0 && a < W && b >= 0 && b < H && grid[b * W + a];
    if (nb(i - 1, j) || nb(i + 1, j) || nb(i, j - 1) || nb(i, j + 1)) p.px(i - ox, j - oy, N[0]);
  }
  // 털 칠하기: 위가 밝고(빛은 왼쪽 위) 아래·배 쪽은 얼음빛 그늘. 먼 다리는 한 단계 어둡다
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const g = grid[j * W + i];
    if (!g) continue;
    const x = i - ox + 0.5, y = j - oy + 0.5;
    if (g === 1) { p.px(i - ox, j - oy, F[1]); continue; }
    const up = !grid[(j - 1) * W + i] || !grid[(j - 2) * W + i];
    const down = j + 1 >= H || !grid[(j + 1) * W + i];
    // 털 결: 몇 픽셀마다 어두운 털 가닥
    // 옆구리 털 결: 몸 가운데 아래로 물결 모양 그늘 띠
    const wave = 1.2 + by + Math.sin(x * 0.9 + ph) * 0.6;
    let c = F[3];
    if (y > wave && x > -16 && x < 12) c = F[2];               // 배·다리 쪽 그늘
    if (y > 4.2 + by) c = F[1];
    if (up) c = F[4];
    if (down) c = F[1];
    p.px(i - ox, j - oy, c);
  }
  // 꼬리 끝과 갈기의 흰 털끝
  const [ttx, tty] = tail[8];
  p.px(ttx - 1, tty, WHITE); p.px(ttx, tty - 1, F[4]);
  // 하네스: 가슴을 두르는 남색 띠와 등 띠, 가슴의 얼음 결정
  const hx0 = 3 + stretch * 0.3;
  for (let yy = -5; yy <= 5; yy++) {
    const x = hx0 + yy * 0.22, y = yy + by;
    if (grid[Math.floor(y + oy) * W + Math.floor(x + ox)] === 2) { p.px(x, y, N[1]); p.px(x + 1, y, N[2]); }
  }
  for (let xx = -9; xx <= 3; xx++) {
    const y = -5.2 + by + Math.abs(xx + 3) * 0.08;
    if (grid[Math.floor(y + oy + 0.5) * W + Math.floor(xx + ox)] === 2) p.px(xx, y + 0.5, N[1]);
  }
  const cx = 9 + stretch * 0.3, cy = 3.5 + by;
  p.px(cx, cy - 1, I[1]); p.px(cx - 1, cy, I[1]); p.px(cx + 1, cy, I[0]); p.px(cx, cy, I[2]); p.px(cx, cy + 1, I[0]);
  p.light(cx, cy, I[1], 0.5);
  // 눈 (얼음빛) 과 코
  const ex = 14.6 + stretch * 0.3, ey = -6.6 + by;
  p.px(ex, ey, I[2]); p.px(ex + 1, ey, I[1]);
  p.light(ex, ey, I[1], 0.7);
  p.px(17.8 + stretch * 0.3 + 3.4, -5 + by, N[0]);
  p.px(17.8 + stretch * 0.3 + 2.4, -3.6 + by, N[1]);   // 입선
  // 발밑 눈가루: 뒤로 흩어진다
  cycle(t, meta.duration, 10, o.seed, 0.35, (age, life, R, i) => {
    const k = age / life;
    const x = (i % 2 ? 4 : -12) - k * R.range(10, 18), y = 11 - Math.sin(k * Math.PI) * R.range(3, 7);
    p.blend(x, y, k < 0.4 ? WHITE : F[2], (1 - k) * 0.9);
  });
}
