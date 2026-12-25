// 이그나(플레이어) 버스트 '용화'의 화룡 그림자(반복): 오른쪽으로 날아가는 거대한 용을 위에서 본 그림자.
// 검붉은 몸(반투명 그림자)에 녹은 불빛 테가 두르고, 등줄기를 따라 용암빛 비늘 줄이 빛난다. 뿔 둘, 금빛 눈.
// 박쥐꼴 날개가 크게 오르내리며 펄럭이고(한 바퀴 0.6초), 꼬리는 물결치며, 입에서는 불길이 새어 나온다.
import { fit, WHITE, clamp, hex, tileNoise } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna dragon shadow", desc: "The shadow of a huge fire dragon seen from above, flying right, looping: a dark translucent crimson body with a molten rim, a glowing lava line of scales down the spine, two horns, gold eyes, great bat wings beating, the tail rippling, fire leaking from the jaws.",
  tags: ["dsrl", "fire", "dragon", "silhouette", "burst", "loop"],
  size: [360, 264], density: 2, origin: [180, 132], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a0606", "#8a1020", "#e0283a", "#ff7a2e", "#ffc44a", "#fff4b0"], body: "#1a0405", wing: "#2c0608", gold: "#ffd870" },
};

const TAU = Math.PI * 2;

function inPoly(pts, x, y) {
  let ins = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [xi, yi] = pts[i], [xj, yj] = pts[j];
    if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) ins = !ins;
  }
  return ins;
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = t / meta.duration, BODY = hex(o.body), WING = hex(o.wing), G = hex(o.gold);
  const flap = Math.sin(ph * TAU);                 // 1 위로 다 편 날개 → -1 내려친 날개
  // 등줄기: x 에 따른 가운데 y (꼬리 쪽일수록 크게 물결)
  const spine = (x) => Math.sin(x * 0.045 - ph * TAU) * clamp((20 - x) / 70) * 8;
  // 몸 반폭: 머리(58~76) · 목(40~58) · 몸통(-8~40) · 꼬리(-86~-8)
  const half = (x) => {
    if (x > 78 || x < -86) return -1;
    if (x > 64) return 6.5 * Math.sqrt(Math.max(0, 1 - Math.pow((x - 64) / 14, 2)));       // 주둥이
    if (x > 52) return 6.5 + 1.5 * Math.sin(Math.PI * (x - 52) / 12);                          // 머리
    if (x > 38) return 4.2 + 1.2 * ((52 - x) / 14);                                             // 목
    if (x > -8) return 5.4 + 7 * Math.sin(Math.PI * (x + 8) / 46);                              // 몸통
    return 5.4 * Math.pow((x + 86) / 78, 1.3) + 0.4;                                            // 꼬리
  };
  // ── 날개 (몸 아래에 먼저)
  const span = 54 + 8 * flap, fore = 10 * flap;
  for (const sg of [-1, 1]) {
    const sh = [26, sg * 6], wr = [12 + fore * 0.5, sg * (span * 0.55)];
    const tips = [[-2 + fore, sg * span], [-22 + fore * 0.4, sg * span * 0.86], [-36, sg * span * 0.55]];
    const mem = [sh, wr, tips[0]];
    for (let i = 0; i < 3; i++) {
      const a = tips[i], b = i < 2 ? tips[i + 1] : [-6, sg * 8];
      for (let k = 1; k <= 4; k++) {
        const s = k / 5, sag = Math.sin(Math.PI * s) * 7;
        mem.push([a[0] + (b[0] - a[0]) * s + sag, a[1] + (b[1] - a[1]) * s - sg * sag * 0.6]);
      }
      mem.push(b);
    }
    let y0 = 1e9, y1 = -1e9;
    for (const q of mem) { y0 = Math.min(y0, q[1]); y1 = Math.max(y1, q[1]); }
    p.each(-44, Math.floor(y0), 30, Math.ceil(y1), (x, y, sx, sy) => {
      if (!inPoly(mem, x + 0.5, y + 0.5)) return;
      // 막 속에 불빛이 비친다 (손목 쪽이 밝다)
      const n = tileNoise(x * 0.1 + ph * 4, y * 0.1, 4, 0, 3) * 0.5 + 0.5;
      const lit = clamp(1 - Math.hypot(x - wr[0], y - wr[1]) / 40) * 0.5 + n * 0.2;
      p.blendPx(sx, sy, lit > 0.5 ? C[1] : WING, 0.7);
    });
    // 뒷전: 불꽃 테
    for (let i = 3; i < mem.length - 1; i++) p.line(mem[i][0], mem[i][1], mem[i + 1][0], mem[i + 1][1], C[3], 0.85);
    // 뼈: 검은 뼈 + 불빛 앞테
    p.beam(sh[0], sh[1], wr[0], wr[1], 2.6, BODY, 1);
    p.line(sh[0] + 1, sh[1], wr[0] + 1, wr[1], C[3], 0.9);
    for (const tp of tips) { p.beam(wr[0], wr[1], tp[0], tp[1], 1.6, BODY, 1); p.line(wr[0] + 0.5, wr[1], tp[0] + 0.5, tp[1], C[2], 0.8); }
    p.disc(wr[0], wr[1], 1.6, C[4], 1);
  }
  // ── 몸
  p.each(-88, -16, 80, 16, (x, y, sx, sy) => {
    const h = half(x);
    if (h <= 0) return;
    const d = Math.abs(y - spine(x)) - h;
    if (d > 0) return;
    let c = BODY, a = 0.9;
    if (d > -1.2) { c = C[3]; a = 1; }                          // 녹은 불빛 테
    else if (d > -2.2) { c = C[1]; a = 0.95; }
    // 등줄기 용암 비늘: 등뼈를 따라 점선으로 빛난다
    const sy0 = y - spine(x);
    if (Math.abs(sy0) < 1.1 && x < 56 && x > -70 && ((x + 200 - ph * 12) % 6) < 3.4) { c = x > -20 ? C[4] : C[3]; a = 1; }
    p.blendPx(sx, sy, c, a);
  });
  // 뿔 둘 (머리 뒤로 뻗는다)
  for (const sg of [-1, 1]) {
    p.beam(58, spine(58) + sg * 5, 44, spine(44) + sg * 11, 1.6, BODY, 1);
    p.line(58, spine(58) + sg * 5, 44, spine(44) + sg * 11, C[2], 0.8);
    p.blend(44, spine(44) + sg * 11, C[4], 1);
  }
  // 눈: 금빛
  for (const sg of [-1, 1]) { p.dot(64, spine(64) + sg * 3.5, G, 1); p.dot(65, spine(65) + sg * 3.5, WHITE, 1); }
  p.glow(64, spine(64), 6, C[4], 0.5);
  // 입에서 새어 나오는 불길
  for (let i = 0; i < 9; i++) {
    const u = (ph * 2 + i / 9) % 1, y = spine(78) + Math.sin(i * 2.3 + u * 7) * (1 + 4 * u);
    const x = 78 + 18 * u;
    p.disc(x, y, 2.4 * (1 - u) + 0.6, u < 0.25 ? C[5] : u < 0.6 ? C[4] : C[3], 0.9 * (1 - u));
  }
  // 꼬리 끝 불꽃
  p.disc(-86, spine(-86), 2.2, C[3], 0.9);
  p.blend(-86, spine(-86), C[5], 1);
}
