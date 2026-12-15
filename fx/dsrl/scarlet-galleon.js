// 스칼렛(유령선 선장): 유령선을 위에서 내려다본 모습 (반복 1.2초). 뱃머리가 오른쪽. 게임이 돌려 그린다
// (1페이즈 현측 포격: 화면 옆에 세로로 떠오른 기함, 3페이즈·바닥: 가로지르는 작은 유령선 — variants 의 sloop).
// 검게 썩은 갑판(널빤지 결) + 청록 유령불이 타오르는 뱃전 테, 돛대마다 바람을 받아 부푼 진홍 돛(찢어진 구멍, 끝이 유령불로 흩어짐),
// 뱃전을 따라 고물 쪽으로 흘러가는 유령불, 고물의 등불 둘, 뱃전의 포문 뚜껑(ports 개, 간격 pgap. 게임이 이 자리에 포문 불을 켠다).
// 색: palette(진홍 돛, 어두운 → 밝은), ghost(유령불·뱃전 테), wood(갑판)
import { fit, WHITE, clamp, noise2, cycle, TAU } from "../../core/index.js";

// 반투명 1px 선 (망점 없이)
const lineB = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0))));
  for (let i = 0; i <= n; i++) { const u = i / n; p.blend(x0 + (x1 - x0) * u, y0 + (y1 - y0) * u, typeof c === "function" ? c(u) : c, typeof a === "function" ? a(u) : a); }
};

export const meta = {
  name: "DSRL scarlet ghost galleon", desc: "A ghost galleon seen from above, bow to the right: rotten black deck, crimson sails billowing with torn holes, teal ghost fire licking along the rails and streaming astern, stern lanterns, gun port lids.",
  tags: ["dsrl", "pirate", "ghost", "ship", "loop"],
  size: [168, 72], origin: [84, 36], duration: 1.2, loop: true, fps: 20, bg: "dark",
  options: {
    palette: ["#3a0610", "#8a1426", "#d8283e", "#ff6a7a", "#ffd0d6"],
    ghost: ["#06302e", "#14806e", "#3ef0d0", "#b0fff0", "#ffffff"],
    wood: ["#14080e", "#241018", "#36182a", "#4a2236"],
    len: 62, beam: 19, masts: 3, ports: 5, pgap: 26, sail: 9, seed: 7,
  },
};

export function draw(p, t, o) {
  const S = fit(o.palette, 5), G = fit(o.ghost, 5), Wd = fit(o.wood, 4);
  const L = o.len, B = o.beam, ph = (t / meta.duration) * TAU;
  // 반폭: 고물(왼쪽 끝)은 넓적하고, 가운데가 가장 넓고, 이물(오른쪽)로 뾰족해진다
  const hw = (x) => {
    const u = (x + L) / (2 * L);
    if (u < 0 || u > 1) return -1;
    if (u < 0.5) return B * (0.66 + 0.34 * Math.sin((u / 0.5) * Math.PI / 2));
    return B * Math.pow(Math.cos(((u - 0.5) / 0.5) * Math.PI / 2), 0.85);
  };

  // ── 선체 아래 옅은 유령 안개 (반투명)
  p.each(-L - 4, -B - 5, L + 6, B + 5, (x, y, sx, sy) => {
    const h = hw(clamp(x, -L, L * 0.99));
    if (h < 0) return;
    const d = Math.abs(y) - h;
    if (d > 0 && d < 4) p.blendPx(sx, sy, G[1], 0.22 * (1 - d / 4) * (0.8 + 0.2 * Math.sin(ph * 2 + x * 0.2)));
  });

  // ── 갑판: 널빤지 결, 뱃전 테(유령불 청록), 안쪽 진홍 띠
  p.each(-L, -B, L, B, (x, y, sx, sy) => {
    const h = hw(x);
    if (h < 0 || Math.abs(y) > h) return;
    const e = h - Math.abs(y);
    if (e < 1.1) {
      const fl = Math.sin(x * 0.7 - ph * 3 + (y > 0 ? 1.3 : 0)) > 0.86;
      p.blendPx(sx, sy, fl ? WHITE : G[3], 0.95);
      return;
    }
    if (e < 2.1) { p.blendPx(sx, sy, S[1], 0.9); return; }
    const row = Math.floor(y + 40);
    const plank = row % 4 === 0;
    const seam = (Math.floor(x + row * 7) % 19) === 0;          // 널빤지 이음매
    const rot = noise2(x * 0.15, y * 0.3, o.seed) > 0.5;   // 썩은 얼룩
    p.blendPx(sx, sy, plank || seam ? Wd[0] : rot ? Wd[1] : Wd[2], 0.88);
  });
  // 고물 갑판(선장실 지붕)과 이물 갑판: 한 단 밝은 판 + 청록 테
  const qd = Math.min(18, L * 0.3);
  p.each(-L + 2, -B, -L + qd, B, (x, y, sx, sy) => {
    const h = hw(x) - 3;
    if (Math.abs(y) > h) return;
    const edge = Math.abs(Math.abs(y) - h) < 0.8 || Math.abs(x - (-L + qd)) < 0.8;
    p.blendPx(sx, sy, edge ? G[2] : Wd[3], edge ? 0.7 : 0.9);
  });
  // 키(고물 끝) 와 뱃머리 기움 돛대
  p.line(-L - 3, 0, -L, 0, Wd[3]);
  p.line(L * 0.95, 0, L + 12, 0, Wd[3]);
  p.line(L * 0.95, -1, L + 9, -1, G[1]);
  // 앞 삼각돛(청록, 비침)
  p.each(L * 0.7, -9, L + 12, 0, (x, y, sx, sy) => {
    const k = (x - L * 0.7) / (L * 0.3 + 12);
    if (y < -9 * (1 - k) || y > -0.5) return;
    p.blendPx(sx, sy, Math.abs(y + 9 * (1 - k)) < 1 ? G[3] : G[2], 0.35);
  });

  // ── 포문 뚜껑 (양쪽 뱃전). 게임이 이 자리에 불을 켠다
  for (let i = 0; i < o.ports; i++) {
    const x = (i - (o.ports - 1) / 2) * o.pgap;
    const h = hw(x);
    for (const s of [-1, 1]) {
      p.rect(Math.round(x) - 1, Math.round(s * (h - 1.5)) - (s < 0 ? 0 : 1), 3, 2, Wd[0]);
      p.blend(x, s * (h + 0.5), S[3], 0.8);
    }
  }

  // ── 돛대와 돛: 돛은 가로대(활대)에 매달려 뱃전 밖까지 뻗고, 바람을 받아 앞으로(오른쪽) 부푼다
  const masts = o.masts === 1 ? [L * 0.05] : o.masts === 2 ? [-L * 0.3, L * 0.3] : [-L * 0.48, -L * 0.02, L * 0.42];
  masts.forEach((mx, mi) => {
    const span = (mi === 1 || o.masts === 1 ? 1.45 : 1.3) * B;
    const bul = o.sail * (1 + 0.18 * Math.sin(ph + mi * 1.7));
    // 밧줄: 돛대에서 양쪽 뱃전으로
    for (const s of [-1, 1]) for (const dx of [-6, -2]) lineB(p, mx - 1, 0, mx + dx, s * (hw(mx + dx) - 1), Wd[3], 0.7);
    // 활대
    p.line(mx - 1, -span - 1, mx - 1, span + 1, Wd[3]);
    // 돛: 활대 앞쪽으로 부푼 초승달 (가운데가 두껍다)
    p.each(mx - 2, -span - 1, mx + bul + 4, span + 1, (x, y, sx, sy) => {
      const v = y / span;
      if (Math.abs(v) > 1) return;
      const w = 1 - v * v;
      const front = mx + bul * w;
      const back = mx - 0.5 + bul * 0.35 * w;
      if (x < back || x > front + 0.5) return;
      // 찢어진 구멍과 너덜한 끝
      const n = noise2(x * 0.5 + mi * 9, y * 0.4 + Math.sin(ph) * 0.25, o.seed + 3);
      const edge = Math.abs(v) > 0.84;
      if (n > (edge ? 0.2 : 0.7)) return;
      const k = (x - back) / Math.max(1, front - back);          // 0 뒤 → 1 앞(바람 받는 면, 밝다)
      const seam = Math.abs(((y + span) % 7) - 3.5) < 0.5;       // 돛 솔기
      let c = k > 0.78 ? S[3] : k > 0.4 ? S[2] : S[1];
      if (seam && k < 0.85) c = S[1];
      if (y < -span * 0.2 && k > 0.5 && k < 0.78) c = S[3];      // 위쪽에서 빛을 받는다
      p.blendPx(sx, sy, edge ? G[2] : c, edge ? 0.7 : 0.95);
      if (k > 0.85 && Math.abs(v) < 0.4) p.light(x, y, S[3], 0.1);
    });
    // 돛대 꼭대기 망대
    p.circle(mx - 1, 0, 1.6, Wd[3]);
    p.blend(mx - 1, 0, G[3], 0.9);
  });

  // ── 고물 등불 둘 (깜빡인다)
  for (const s of [-1, 1]) {
    const k = 0.6 + 0.4 * Math.sin(ph * 2 + (s > 0 ? 2 : 0));
    p.blend(-L + 1, s * (hw(-L + 1) - 2), WHITE, k);
    p.light(-L + 1, s * (hw(-L + 1) - 2), G[2], 0.5 * k);
    p.blend(-L, s * (hw(-L + 1) - 2), G[2], 0.6 * k);
  }

  // ── 유령불: 뱃전에서 일어나 고물 쪽(왼쪽)으로 흘러가며 식는다. 돛 끝에서도 흩날린다
  cycle(t, meta.duration, Math.round(L * 0.9), o.seed, (g) => g.range(0.35, 0.7), (age, life, R) => {
    const x0 = R.range(-L * 0.9, L * 0.8), s = R.next() < 0.5 ? -1 : 1;
    const k = age / life;
    const x = x0 - k * R.range(10, 22), y = s * (hw(x0) + 0.5 + k * R.range(1, 4)) + Math.sin(age * 14 + x0) * 0.6;
    const c = k < 0.25 ? WHITE : k < 0.55 ? G[3] : G[2];
    p.blend(x, y, c, (1 - k) * 0.95);
    p.blend(x + 1, y, G[2], (1 - k) * 0.6);
    if (k < 0.6) p.blend(x + 2, y - s * 0.0, G[1], (1 - k) * 0.4);
    if (k < 0.35) p.blend(x, y + s, G[2], 0.7);
  });
  cycle(t, meta.duration, masts.length * 6, o.seed + 1, 0.6, (age, life, R, i) => {
    const mx = masts[i % masts.length], s = R.next() < 0.5 ? -1 : 1, span = 1.35 * B;
    const k = age / life;
    p.blend(mx - k * R.range(8, 16), s * (span + k * R.range(1, 5)), k < 0.3 ? G[3] : G[2], (1 - k) * 0.8);
  });
}
