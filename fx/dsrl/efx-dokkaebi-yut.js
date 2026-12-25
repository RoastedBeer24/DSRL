// 도깨비 장터 홍란 '윷놀이': 윷가락 네 개가 홍란 손에서 튀어 올라 빙글빙글 돌다가 떨어지고,
// 땅에 닿는 순간 달빛 금가루로 흩어진다(그 자리에서 결과대로 탄이 나간다). 0.75초.
// 윷가락은 불투명 도트(앞면 흰 나무에 검은 눈금, 뒷면 갈색 둥근 등), 꼬리와 금가루만 진짜 알파.
import { fit, ease, WHITE, Rng, clamp, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const sring = (p, r, w, c, a) => p.each(-r - w - 1, -r - w - 1, r + w + 1, r + w + 1, (x, y, sx, sy) => {
  const d = Math.abs(Math.hypot(x, y) - r);
  if (d < w) p.blendPx(sx, sy, c, a * (1 - d / w));
});

export const meta = {
  name: "DSRL dokkaebi yut", desc: "Four yut sticks tossed up, tumbling and flipping face/back, falling back and bursting into moonlit gold dust.",
  tags: ["dsrl", "dokkaebi", "one-shot"],
  size: [144, 144], density: 2, origin: [72, 88], duration: 0.75, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a1a08", "#8a5a2a", "#ffb84a", "#ffe08a", "#ffffff"], seed: 5 },
};

const FACE = hex("#f0e6c8"), FACE2 = hex("#c8b48c"), MARK = hex("#2a1a10"), BARK = hex("#a0683a"), BARK2 = hex("#6a3e1e"), EDGE = hex("#140a06");
const LAND = 0.5;

// 윷가락 한 개: 가운데 (x, y), 방향 th, 뒤집힘 s(-1..1, 양수면 앞면)
function stick(p, x, y, th, s) {
  const L = 7.5, cw = Math.cos(th), sw = Math.sin(th), hw = 1.1 + 1.0 * Math.abs(s);
  p.each(x - 10, y - 10, x + 10, y + 10, (lx, ly, sx, sy) => {
    const dx = lx - x, dy = ly - y, u = dx * cw + dy * sw, v = -dx * sw + dy * cw;
    if (Math.abs(u) > L + 0.6 || Math.abs(v) > hw + 0.6) return;
    const edge = Math.abs(u) > L - 0.4 || Math.abs(v) > hw - 0.4;
    let c;
    if (edge) c = EDGE;
    else if (s > 0) c = (Math.abs(v) < 0.6 && (Math.abs(Math.abs(u) - 3.4) < 0.6 || Math.abs(u) < 0.5)) ? MARK : (v < 0 ? FACE : FACE2);
    else c = v < 0 ? BARK : BARK2;
    p.put(sx, sy, c, 1);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const R = new Rng(o.seed);
  // 던지는 순간: 손에서 하얀 섬광과 고리
  if (t < 0.12) {
    const f = 1 - t / 0.12;
    p.disc(0, 0, 3 + 3 * f, WHITE, 0.8 * f);
    sring(p, 4 + 14 * ease.outExpo(t / 0.12), 1.2, C[3], f);
    p.glow(0, 0, 14, C[2], 0.6 * f);
  }
  for (let i = 0; i < 4; i++) {
    const vx = (i - 1.5) * R.range(20, 26) + R.range(-4, 4), vy = -R.range(160, 185);
    const spin = R.range(9, 14) * (i % 2 ? 1 : -1), flip = R.range(10, 16), ph = R.range(0, 6);
    const land = LAND + R.range(-0.04, 0.04);
    const g = -2 * vy / land;                     // 손 높이로 돌아오게 맞춘 중력
    const pos = (tt) => [vx * tt, vy * tt + 0.5 * g * tt * tt];
    if (t < land) {
      // 지나온 자리에 달빛 꼬리
      for (let j = 1; j <= 5; j++) {
        const tt = t - j * 0.018;
        if (tt < 0) break;
        const [qx, qy] = pos(tt);
        p.blend(qx, qy, j < 2 ? C[3] : C[2], 0.5 * (1 - j / 6));
      }
      const [x, y] = pos(t);
      stick(p, x, y, ph + spin * t, Math.cos(ph * 1.7 + flip * t));
      p.light(x, y, C[3], 0.25);
    } else {
      // 땅에 닿아 금가루로: 짧은 섬광, 사방으로 감속하는 가루
      const [x, y] = pos(land), u = clamp((t - land) / (D - land));
      if (u < 0.18) { p.disc(x, y, 3.2 * (1 - u / 0.18) + 1, WHITE, 0.9); p.glow(x, y, 9, C[3], 0.6); }
      if (u < 0.45) { const w = u / 0.45, rr = 2 + 5 * ease.outExpo(w); p.each(x - rr - 2, y - rr - 2, x + rr + 2, y + rr + 2, (lx, ly, sx, sy) => {
        const d = Math.abs(Math.hypot(lx - x, ly - y) - rr); if (d < 1.1) p.blendPx(sx, sy, w < 0.3 ? WHITE : C[3], (1 - w) * (1 - d / 1.1)); }); }
      // 십자 반짝임
      if (u < 0.4) { const arm = 5 * (1 - u / 0.4); for (let j = -arm; j <= arm; j++) { const q = 1 - Math.abs(j) / (arm + 1); p.blend(x + j, y, q > 0.6 ? WHITE : C[3], q); p.blend(x, y + j, q > 0.6 ? WHITE : C[3], q); } }
      for (let k = 0; k < 9; k++) {
        const a = R.range(0, Math.PI * 2), sp = R.range(7, 15), d = sp * ease.outQuart(u);
        const cx = Math.cos(a), cy = Math.sin(a), px = x + cx * d, py = y + cy * d + 4 * u * u;
        const tail = 2.5 * (1 - u);
        for (let j = 0; j <= tail; j++) p.blend(px - cx * j, py - cy * j, j === 0 ? (u < 0.35 ? WHITE : C[3]) : C[2], (1 - u) * (1 - j / (tail + 1)));
        p.light(px, py, C[2], 0.3 * (1 - u));
      }
    }
  }
}
