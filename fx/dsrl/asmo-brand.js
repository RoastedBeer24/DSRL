// 아스모: 하트 낙인 (1.0초. 게임이 sp 로 낙인이 조여 들 때까지 늘인다). 원점이 낙인 가운데 (기체가 있던 자리). 바닥에 깔린다.
// 하트 탄 테두리(게임이 그린다) 안쪽에 작은 자홍 하트 문장이 맨 위 오목한 곳부터 양쪽으로 그려지고, 가운데에 자물쇠 열쇠 구멍이 맺힌다.
// 속이 옅게 물들며 점점 빨리 맥박치고, 끝에 하얗게 번쩍이며 사라진다 (하트 탄이 가운데로 끌려 들어오는 순간).
// 하트 모양은 asmo.gd 의 _heart_pt 와 같은 곡선 (크기 sc).
// 색: palette(자홍, 어두운 → 밝은), ink(먹빛)
import { fit, ease, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL asmo heart brand", desc: "A magenta heart sigil draws itself from the top notch down both sides, a keyhole forms in the middle, the inside pulses faster and faster, then it flashes white and fades.",
  tags: ["dsrl", "heart", "telegraph", "ground", "one-shot"],
  size: [128, 120], density: 2, origin: [64, 56], duration: 1.0, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#5a1050", "#c0309a", "#ff5fd0", "#ffc0ec", "#ffffff"], ink: ["#0c0612", "#1e0c2e", "#3a1a5a"], sc: 1.35 },
};

const hp = (u, s) => [16 * Math.sin(u) ** 3 * s, -(13 * Math.cos(u) - 5 * Math.cos(2 * u) - 2 * Math.cos(3 * u) - Math.cos(4 * u) + 1) * s];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), I = fit(o.ink, 3), D = meta.duration, s = o.sc;
  if (t >= D - 0.01) return;
  const k = t / D;
  const tr = ease.inOutQuad(clamp(k / 0.45)), end = clamp((k - 0.88) / 0.12), fade = 1 - ease.inQuad(end);
  const beat = Math.max(0, Math.sin(Math.pow(k, 1.6) * 40)) * clamp(k / 0.4);
  // 속 물들임 (반투명): 하트 안쪽을 짝수-홀수로 판정
  if (tr > 0.98) {
    const pts = [];
    for (let i = 0; i <= 48; i++) pts.push(hp(-Math.PI + i / 48 * Math.PI * 2, s));
    p.each(-24, -20, 24, 24, (x, y, sx, sy) => {
      let inside = false;
      for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
        const [xi, yi] = pts[i], [xj, yj] = pts[j];
        if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
      }
      if (inside) p.blendPx(sx, sy, end > 0 ? WHITE : C[1], (0.12 + 0.18 * beat + 0.5 * end) * fade);
    });
  }
  // 테두리: 맨 위(u=0)에서 양쪽으로 아래 끝(u=π)까지 그려 나간다
  const n = 70;
  for (let i = 0; i <= n * tr; i++) {
    const u = i / n * Math.PI;
    for (const sd of [-1, 1]) {
      const [x, y] = hp(u * sd, s);
      p.blend(x, y, end > 0 ? WHITE : i > n * tr - 4 ? C[4] : C[2], fade);
      p.blend(x * 1.06, y * 1.06 + 0.4, C[0], 0.6 * fade);
    }
  }
  // 그려 나가는 붓끝 반짝임
  if (tr < 1) for (const sd of [-1, 1]) { const [x, y] = hp(tr * Math.PI * sd, s); p.blend(x, y, WHITE, 1); p.light(x, y, C[3], 0.5); }
  // 열쇠 구멍
  const kh = clamp((k - 0.3) / 0.2);
  if (kh > 0) {
    p.each(-4, -6, 4, 7, (x, y, sx, sy) => {
      const inHole = Math.hypot(x, y + 2) < 2.4 * kh || (Math.abs(x) < 1.1 * kh + 0.4 * (y - 0.5) * kh && y > -1 && y < 5 * kh);
      const rim = Math.hypot(x, y + 2) < 3.4 * kh || (Math.abs(x) < 2.1 * kh + 0.4 * (y - 0.5) * kh && y > -2 && y < 6 * kh);
      if (inHole) p.blendPx(sx, sy, I[0], fade);
      else if (rim) p.blendPx(sx, sy, end > 0 ? WHITE : C[3], fade);
    });
    p.light(0, 0, C[2], (0.3 + 0.4 * beat) * fade);
  }
  // 떠오르는 작은 반짝임
  for (let i = 0; i < 6; i++) {
    const ph = (k * 1.6 + i / 6) % 1, x = Math.sin(i * 2.3) * 14 * s / 1.35, y = 8 - ph * 22;
    p.blend(x, y, C[3], Math.sin(ph * Math.PI) * 0.8 * fade * clamp(k / 0.3));
  }
}
