// 이그나(플레이어) 용의 날개(한 번): 가운데 불꽃이 터지며 박쥐꼴 용 날개 한 쌍이 위·바깥으로 확 펼쳐진다.
// 날개뼈는 흑금(검은 뼈에 금빛 테), 손가락뼈 셋 사이의 막은 불길(진홍 → 주황, 가장자리 노랑)이고 뒷전은 물결 모양.
// 다 펼친 뒤 한 번 크게 내려치고, 막이 불티로 부서져 흩날리며 사라진다. 0.7초. 돌진 시작(작게)과 버스트(크게)에 쓴다.
import { fit, WHITE, clamp, ease, hex, Rng, tileNoise } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna dragon wings", desc: "Dragon wings of fire: from a burst of flame a pair of bat-like wings sweeps up and open, black-gold bones with three finger spars, membranes of fire (crimson to orange, yellow edges) with scalloped trailing edges; one big downbeat, then the membranes break into embers and fade.",
  tags: ["dsrl", "fire", "dragon", "wings", "burst", "one-shot"],
  size: [248, 160], density: 2, origin: [124, 112], duration: 0.7, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a0606", "#8a1020", "#e0283a", "#ff7a2e", "#ffc44a", "#fff4b0"], bone: "#1a0a08", gold: "#ffd870", seed: 5 },
};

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
  const C = fit(o.palette, 6), D = meta.duration, u = t / D, R = new Rng(o.seed);
  if (u >= 0.98) return;
  const BONE = hex(o.bone), G = hex(o.gold);
  const open = ease.outBack(clamp(t / 0.26), 1.3);
  const beat = Math.sin(Math.PI * clamp((t - 0.3) / 0.22)) * 0.35;   // 한 번 내려친다
  const burn = clamp((t - 0.42) / 0.26);                              // 막이 불티로 부서진다
  const fade = 1 - clamp((t - 0.55) / 0.15);
  // 가운데 불꽃
  const f = 1 - clamp(t / 0.09);
  if (f > 0) { p.disc(0, -4, 7 + 7 * f, C[3], 0.55 * f); p.disc(0, -4, 4 + 5 * f, C[4], 0.8 * f); p.disc(0, -4, 2 + 3 * f, WHITE, f); }
  for (const sg of [-1, 1]) {
    // 어깨 → 손목 → 손가락 끝 셋 (펼침에 따라 들리고, 내려칠 때 아래로)
    const sh = [sg * 4, -6];
    const wr = [sg * (8 + 22 * open), -10 - 30 * open + 18 * beat];
    const tips = [
      [sg * (14 + 44 * open), -14 - 30 * open + 26 * beat],
      [sg * (16 + 42 * open), -4 - 12 * open + 22 * beat],
      [sg * (12 + 30 * open), 4 + 4 * open + 14 * beat],
    ];
    // 막: 손목 – 손가락 끝 사이를 잇고 뒷전은 안쪽으로 오목한 물결
    const mem = [sh, wr, tips[0]];
    for (let i = 0; i < 3; i++) {
      const a = tips[i], b = i < 2 ? tips[i + 1] : [sg * 6, 6];
      for (let k = 1; k <= 4; k++) {
        const s = k / 5, sag = Math.sin(Math.PI * s) * 6;
        mem.push([a[0] + (b[0] - a[0]) * s - sg * sag * 0.5, a[1] + (b[1] - a[1]) * s - sag]);
      }
      mem.push(b);
    }
    if (fade > 0.02) {
      let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
      for (const [x, y] of mem) { x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
      p.each(Math.floor(x0), Math.floor(y0), Math.ceil(x1), Math.ceil(y1), (x, y, sx, sy) => {
        if (!inPoly(mem, x + 0.5, y + 0.5)) return;
        // 불길 결: 바깥으로 흐르는 잡음. 부서질 때 잡음이 낮은 곳부터 구멍이 난다
        const n = tileNoise(x * 0.18 + 9, y * 0.18 - t * 6, 0, 0, 7) * 0.5 + 0.5;
        if (n < burn * 1.1) return;
        // 뼈에 가까울수록 밝다 (핏줄처럼 불빛이 뼈를 따라 흐른다)
        let db = 1e9;
        for (const tp of tips) {
          const vx = tp[0] - wr[0], vy = tp[1] - wr[1], L2 = vx * vx + vy * vy;
          const s = clamp(((x - wr[0]) * vx + (y - wr[1]) * vy) / L2);
          db = Math.min(db, Math.hypot(wr[0] + vx * s - x, wr[1] + vy * s - y));
        }
        const heat = 0.78 - clamp(db / 9) * 0.5 + (n - 0.5) * 0.3;
        const c = n < burn * 1.1 + 0.08 ? C[5] : heat > 0.62 ? C[4] : heat > 0.45 ? C[3] : heat > 0.28 ? C[2] : C[1];
        p.blendPx(sx, sy, c, 0.78 * fade);
      });
      // 뒷전 가장자리: 노란 불꽃 테
      for (let i = 3; i < mem.length - 1; i++) p.line(mem[i][0], mem[i][1], mem[i + 1][0], mem[i + 1][1], C[4], 0.85 * fade * (1 - burn * 0.8));
      // 뼈: 흑금 (검은 뼈 + 금빛 윗테)
      const bf = fade * (1 - burn * 0.6);
      const boneLine = (a, b, w) => { p.beam(a[0], a[1], b[0], b[1], w, BONE, bf); p.line(a[0], a[1] - 1, b[0], b[1] - 1, G, 0.9 * bf); };
      boneLine(sh, wr, 2.4);
      for (const tp of tips) boneLine(wr, tp, 1.6);
      // 손목의 발톱과 루비
      p.disc(wr[0], wr[1], 1.8, C[2], fade);
      p.blend(wr[0], wr[1] - 0.5, WHITE, fade);
    }
  }
  // 흩날리는 불티
  for (let i = 0; i < 22; i++) {
    const sg = i % 2 ? 1 : -1, st = 0.36 + R.range(0, 0.22), s = clamp((t - st) / 0.3);
    const x0 = sg * R.range(10, 56), y0 = R.range(-44, 4);
    if (s <= 0 || s >= 1) continue;
    const x = x0 + sg * s * 6 + Math.sin(s * 8 + i) * 2, y = y0 - 10 * s;
    p.blend(x, y, s < 0.3 ? WHITE : s < 0.6 ? C[4] : C[3], 0.95 * (1 - s));
  }
}
