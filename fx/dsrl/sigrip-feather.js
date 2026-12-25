// 시그리(플레이어) 기본 공격 얼음 깃털(반복): 오른쪽으로 날아가는 결정 깃털 한 장.
// 흰 깃대가 앞끝까지 곧게 뻗고, 양옆 깃가지가 뒤로 비스듬히 갈라지며 얼음빛(흰 → 하늘 → 파랑)으로 식는다.
// 깃 가장자리에 오로라빛(초록·보라)이 번갈아 스치고, 뒤로 서리 가루가 반짝이며 떨어진다.
import { fit, WHITE, clamp, cycle, hex, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL sigri ice feather", desc: "A crystal ice feather flying right, looping: a straight white quill, barbs sweeping back and cooling white to sky to blue, an aurora sheen (green then violet) sliding along the vane edge, frost glitter falling off behind.",
  tags: ["dsrl", "ice", "feather", "projectile", "loop"],
  size: [60, 28], density: 2, origin: [38, 14], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0a1a30", "#2a5a90", "#5aa0e0", "#a8e0ff", "#ffffff"], aurora: ["#5affc0", "#b080ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  const A0 = hex(o.aurora[0]), A1 = hex(o.aurora[1]);
  const sheen = mix(A0, A1, 0.5 + 0.5 * Math.sin(ph));
  // 깃: 깃대(y=0)를 가운데로 위아래 날개꼴. 앞(+x)은 뾰족, 가운데가 넓고, 뒤(-x)는 갈라진 깃가지
  p.each(-15, -5, 9, 5, (x, y, sx, sy) => {
    const u = clamp((x + 15) / 24);                          // 0 뒤끝 → 1 앞끝
    const cy = 0.9 * Math.sin(Math.PI * u) - 0.4;             // 깃대가 살짝 휜다
    const half = (y < cy ? 4.6 : 3.0) * Math.sin(Math.PI * Math.pow(u, 0.75)) + 0.2;   // 위 깃이 넓고 아래 깃은 좁다
    const ay = Math.abs(y - cy);
    if (ay > half) return;
    // 깃가지 결: 뒤로 비스듬한 줄무늬 (x + |y| 로 기울기). 뒤쪽에서는 결 사이가 비어 갈라진다
    const barb = ((x + ay * 1.3 + ph * 1.3) % 3 + 3) % 3;
    if (u < 0.45 && barb > 2.0 && ay > 1) return;
    const q = ay / half;                                      // 0 깃대 → 1 가장자리
    let c = q < 0.22 ? WHITE : q < 0.5 ? C[3] : q < 0.8 ? C[2] : C[1];
    if (q > 0.62 && Math.abs(u - (0.5 + 0.35 * Math.sin(ph))) < 0.16) c = sheen;  // 오로라가 깃을 따라 스친다
    if (u > 0.9) c = WHITE;
    p.blendPx(sx, sy, c, q > 0.85 ? 0.7 : 1);
  });
  // 깃대: 흰 줄이 뒤로 조금 더 빠져나온다
  for (let x = -17; x <= 8; x++) { const u = clamp((x + 15) / 24); p.blend(x, Math.round(0.9 * Math.sin(Math.PI * u) - 0.4), WHITE, 1); }
  // 서리 가루
  cycle(t, meta.duration, 6, 23, (g) => g.range(0.18, 0.3), (age, L, r) => {
    const u = age / L, x = -12 - 8 * u - r.range(0, 3), y = r.range(-4, 4) + Math.sin(ph + r.range(0, 6)) * u;
    p.blend(x, y, u < 0.35 ? WHITE : (r.next() < 0.5 ? C[3] : sheen), 0.9 * (1 - u));
  });
}
