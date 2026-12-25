// 가라카사 겹 '우산 그늘': 기체 곁에 지우산이 펼쳐진다. 그 아래가 빗줄기를 피할 자리다 (게임이 sp 로 빗줄기가 지날 때까지 늘인다).
// 0~0.2 접힌 우산이 위로 솟으며 활짝 펴진다(살이 부채처럼 벌어짐). 그 뒤 살랑 흔들리며 떠 있고, 갓 둘레가 숨 쉬듯 밝아진다.
// 0.55 부터 갓 위에 빗방울이 톡톡 튀고, 1.75~2.0 우산이 빙글 돌며 물방울을 털고 사라진다. 2초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};

export const meta = {
  name: "DSRL karakasa umbrella", desc: "An oiled-paper umbrella pops open beside the player and floats there, swaying, rim breathing light; raindrops patter on it, then it twirls, flicks the water off and fades.",
  tags: ["dsrl", "water", "one-shot"],
  size: [112, 104], density: 2, origin: [56, 52], duration: 2.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1a2a", "#1a4a7a", "#4a90e0", "#a8d8ff", "#ffffff"], seed: 1, accent: "#ff6a7a" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), R = fit([o.accent], 1)[0];
  if (t >= meta.duration - 0.02) return;
  const open = ease.outBack(seg(t, 0, 0.22));
  const end = seg(t, 1.75, 1.98), fade = 1 - end;
  const twirl = ease.inCubic(end) * 2.2;
  const sway = Math.sin(t * 4.2) * 0.08 * (1 - end);
  const rise = (1 - ease.outCubic(seg(t, 0, 0.22))) * 6;
  const W = 22 * open, H = 9 * Math.max(0.2, open);
  const cy = -4 + rise, breathe = 0.5 + 0.5 * Math.sin(t * 7);
  const ca = Math.cos(sway), sa = Math.sin(sway);
  const T = (x, y) => [x * ca - (y - cy) * sa, x * sa + (y - cy) * ca + cy];
  // 갓: 위가 둥근 반타원. 살 사이 칸을 번갈아 밝고 어둡게 (지우산의 종이 칸)
  const ribs = 8;
  p.each(-W - 2, cy - H - 2, W + 2, cy + 3, (x, y, sx, sy) => {
    const lx = x * ca + (y - cy) * sa, ly = -x * sa + (y - cy) * ca;   // 우산 쪽 좌표 (흔들림 되돌림)
    if (ly > 0.6 || W < 1) return;
    const d = Math.hypot(lx / W, ly / H);
    if (d > 1) return;
    const ang = Math.atan2(ly, lx) + twirl;                          // -PI..0
    const cell = Math.floor(((ang % Math.PI) + Math.PI * 2) % Math.PI / (Math.PI / ribs));
    let c = cell % 2 ? C[2] : C[1];
    if (d > 0.86) c = (breathe > 0.6 && t > 0.25) ? C[4] : C[3];   // 갓 둘레가 숨 쉬듯 밝다
    else if (ly < -H * 0.55 && lx < 0) c = cell % 2 ? C[3] : C[2]; // 왼쪽 위 빛
    p.blendPx(sx, sy, c, (d > 0.86 ? 0.95 : 0.7) * fade);
  });
  if (open > 0.3) {
    // 꼭지와 붉은 테 띠
    const [tx, ty] = T(0, cy - H - 1.5);
    p.disc(tx, ty, 1.2, R, fade);
    for (let x = -W * 0.95; x <= W * 0.95; x += 0.5) {
      const [bx, by] = T(x, cy + 0.5);
      p.blend(bx, by, R, 0.85 * fade);
    }
    // 대: 갓 가운데에서 아래로, 끝이 J 로 굽는다
    const [h0x, h0y] = T(0, cy), [h1x, h1y] = T(0, cy + 15);
    bline(p, h0x, h0y, h1x, h1y, C[0], fade);
    bline(p, h0x + 0.6, h0y, h1x + 0.6, h1y, C[1], 0.8 * fade);
    const [jx, jy] = T(-2.5, cy + 17);
    bline(p, h1x, h1y, jx, jy, C[1], fade);
  }
  // 빗방울이 갓 위에 튄다
  if (t > 0.55 && t < 1.8) {
    for (let i = 0; i < 10; i++) {
      const st = 0.55 + rand(i, 1) * 1.15, k = (t - st) / 0.22;
      if (k < 0 || k > 1) continue;
      const lx = (rand(i, 2) - 0.5) * 2 * W * 0.85, ly = -H * Math.sqrt(Math.max(0, 1 - (lx / W) ** 2)) + cy;
      const [x, y] = T(lx, ly - 1);
      for (const s of [-1, 1]) p.blend(x + s * (1 + 3 * k), y - 2 * Math.sin(Math.PI * k), C[3], 1 - k);
      if (k < 0.3) p.blend(x, y, WHITE, 1);
    }
  }
  // 털 때: 물방울이 둘레로 흩어진다
  if (end > 0) {
    for (let i = 0; i < 12; i++) {
      const a = i / 12 * Math.PI * 2 + rand(i, 7), r = W * 0.6 + ease.outCubic(end) * (12 + rand(i, 8) * 8);
      p.disc(Math.cos(a) * r, cy + Math.sin(a) * r * 0.6, 0.9, rand(i, 9) < 0.4 ? WHITE : C[3], 1 - end);
    }
  }
}
