// 멜리사: 일벌 근위병 (반복 0.25초, 앞모습. 원점이 몸 가운데). 게임이 일벌 졸개 자리에 그린다(돌격하는 쪽이 그림의 아래가 되게 돌려서).
// 동글동글한 꼬마 벌: 금빛 투구(작은 깃털 장식)와 까만 큰 눈, 복슬복슬한 노란 털 깃, 금·검정 줄무늬 배, 배 끝의 까만 독침,
// 오른손에 아래를 겨눈 작은 금 창. 호박빛 반투명 날개 넷이 빠르게 붕붕 떨고, 날개 끝에 빛이 스친다.
// 색: gold(어두운 → 밝은), black(줄무늬·윤곽), wing(날개)
import { fit, WHITE, TAU } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL melissa worker bee", desc: "A chubby worker bee guard seen from the front: gold helmet with a tiny plume, big black eyes, fluffy yellow collar, gold and black striped body ending in a black stinger, a tiny gold spear pointing down, four amber translucent wings buzzing fast.",
  tags: ["dsrl", "nature", "critter", "loop"],
  size: [60, 60], density: 2, origin: [30, 30], duration: 0.25, loop: true, fps: 24, bg: "dark",
  options: {
    gold: ["#5a3006", "#b06a0c", "#ffbe30", "#ffe58a", "#fff8dc"],
    black: ["#120a04", "#2c1e10", "#4e3a22"],
    wing: ["#d0801a", "#ffc860", "#ffe8b0"],
    red: ["#b02a3a", "#e04a5a", "#ff7a5a"],
  },
};

const E = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2;

export function draw(p, t, o) {
  p = hd(p);
  const G = fit(o.gold, 5), K = fit(o.black, 3), Wg = fit(o.wing, 3), R = fit(o.red, 3);
  const ph = (t / meta.duration) * TAU;
  const by = Math.sin(ph) * 0.5;          // 날갯짓에 몸이 살짝 들썩인다
  // ── 날개 (몸 뒤): 위 날개 둘·아래 날개 둘. 빠르게 떨어 위아래로 벌어졌다 모인다
  const flap = Math.sin(ph * 2);
  for (const sd of [-1, 1]) {
    for (const [cx, cy, rx, ry, a0, al] of [[8.2, -5.5, 6.4, 3.4, -0.55, 0.62], [7.2, -0.8, 4.6, 2.4, 0.25, 0.55]]) {
      const ang = (a0 + flap * 0.32) * sd;
      const ca = Math.cos(ang), sa = Math.sin(ang);
      const wx = cx * sd, wy = cy + by + flap * 0.8;
      p.each(wx - rx - 1, wy - rx - 1, wx + rx + 1, wy + rx + 1, (x, y, sx, sy) => {
        const dx = x - wx, dy = y - wy;
        const u = dx * ca + dy * sa, v = -dx * sa + dy * ca;
        const e = (u / rx) ** 2 + (v / ry) ** 2;
        if (e > 1) return;
        const rim = e > 0.7;
        // 날개맥: 가운데를 따라 한 줄
        const vein = Math.abs(v) < 0.45 && Math.abs(u) < rx * 0.8;
        p.blendPx(sx, sy, rim ? Wg[1] : vein ? Wg[0] : Wg[2], rim ? 0.85 : vein ? 0.55 : al);
      });
      // 날개 끝에 스치는 빛
      p.light(wx + ca * rx * 0.7 * sd, wy + sa * rx * 0.7 * sd, Wg[2], 0.25 + 0.2 * (flap > 0 ? 1 : 0));
    }
  }
  // ── 몸 판정 (윤곽을 두르려고 먼저 모양만 잡는다)
  const W = 30, H = 30, ox = 15, oy = 15;
  const grid = new Uint8Array(W * H);
  const inBody = (x, y) => {
    if (E(x, y, 0, 3.6 + by, 5.4, 5.6) <= 1) return 1;                 // 배
    if (E(x, y, 0, -1.2 + by, 5.0, 2.2) <= 1) return 2;                // 털 깃
    if (E(x, y, 0, -5.6 + by, 4.6, 4.1) <= 1) return 3;                // 머리
    // 독침 (배 끝에서 아래로 뾰족)
    if (y > 8.6 + by && y < 11.8 + by && Math.abs(x) < (11.8 + by - y) * 0.42) return 4;
    return 0;
  };
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) grid[j * W + i] = inBody(i - ox + 0.5, j - oy + 0.5);
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    if (grid[j * W + i]) continue;
    const nb = (a, b) => a >= 0 && a < W && b >= 0 && b < H && grid[b * W + a];
    if (nb(i - 1, j) || nb(i + 1, j) || nb(i, j - 1) || nb(i, j + 1)) p.px(i - ox, j - oy, K[0]);
  }
  for (let j = 0; j < H; j++) for (let i = 0; i < W; i++) {
    const g = grid[j * W + i];
    if (!g) continue;
    const x = i - ox + 0.5, y = j - oy + 0.5;
    const lit = x < -1.5 && y < 0 + by;       // 빛은 왼쪽 위
    let c;
    if (g === 1) {
      // 줄무늬: 금·검정 띠가 번갈아 (위가 밝고 오른쪽 아래가 어둡다)
      const band = Math.floor((y - by + 1.2) / 2.4) % 2 === 0;
      const sh = x + (y - by - 3.6) * 0.6;
      if (band) c = sh < -2.5 ? G[3] : sh > 2.5 ? G[1] : G[2];
      else c = sh < -2.5 ? K[2] : K[1];
    } else if (g === 2) {
      // 털 깃: 복슬한 노란 털 (끝이 들쭉날쭉 밝다)
      c = (i + j) % 3 === 0 ? G[4] : x < 0 ? G[3] : G[2];
    } else if (g === 3) {
      // 머리: 위는 금 투구, 아래는 동그란 얼굴 (노란 털빛)
      const helm = y < -7.2 + by;
      if (helm) c = lit ? G[4] : x > 2 ? G[1] : G[2];
      else c = x < -2 ? G[4] : G[3];
    } else c = y > 10.6 + by ? G[3] : K[0];
    p.px(x - 0.5, y - 0.5, c);
  }
  // 투구 테두리 줄과 꼭대기 깃털 장식
  for (let x = -3; x <= 3; x++) p.px(x, Math.round(-7.6 + by), K[1]);
  p.px(0, -10 + by, G[4]); p.px(0, -11 + by, WHITE); p.px(1, -12 + by, G[3]); p.px(-1, -11 + by, G[3]);
  p.light(0, -11 + by, G[3], 0.35);
  // 더듬이: 투구 옆에서 바깥으로 휘어 끝이 동그랗다
  for (const sd of [-1, 1]) {
    const tw = Math.sin(ph + sd) * 0.4;
    p.px(sd * 3, -9 + by, K[1]); p.px(sd * 4, -10 + by, K[1]); p.px(sd * 5 + tw, -11 + by, K[1]);
    p.px(sd * 5 + tw, -12 + by, K[2]); p.px(sd * 6 + tw, -12 + by, K[2]);
  }
  // 눈: 까맣고 큰 눈에 흰 반짝임
  for (const sd of [-1, 1]) {
    const ex = sd > 0 ? 1 : -3, ey = -5.5 + by;
    p.px(ex, ey, K[0]); p.px(ex + 1, ey, K[0]); p.px(ex, ey + 1, K[0]); p.px(ex + 1, ey + 1, K[0]); p.px(ex, ey + 2, K[1]); p.px(ex + 1, ey + 2, K[1]);
    p.px(ex, ey, WHITE);
  }
  // 볼 (발그레)
  p.blend(-4, -3 + by, R[2], 0.7); p.blend(3, -3 + by, R[2], 0.7);
  // 창: 오른손(화면 오른쪽)에 쥐고 아래를 겨눈다. 자루는 금, 촉은 하얗게 빛난다
  const sx0 = 6.5;
  for (let y = -7; y <= 8; y++) p.px(sx0, y + by, y % 3 === 0 ? G[1] : G[2]);
  // 촉: 잎 모양으로 벌어졌다 뾰족하게
  p.px(sx0, 8 + by, G[3]); p.px(sx0 - 1, 9 + by, G[2]); p.px(sx0 + 1, 9 + by, G[1]); p.px(sx0, 9 + by, G[4]);
  p.px(sx0, 10 + by, G[4]); p.px(sx0, 11 + by, WHITE);
  p.light(sx0, 11 + by, G[3], 0.4);
  p.px(sx0 - 1, -1 + by, K[1]); p.px(sx0 - 1, 0 + by, K[0]);    // 손
  p.px(sx0 + 1, -6 + by, R[1]); p.px(sx0 + 1, -5 + by, R[0]); // 술
  // 독침 끝 빛
  p.light(0, 11 + by, G[3], 0.3);
}
