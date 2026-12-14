// 도깨비 장터 홍란 '판돈 몰빵': 탄으로 만든 커다란 엽전의 테두리를 금빛 붓끝이 한 바퀴 그리고,
// 겉면에 빛이 비스듬히 한 번 훑고 지나간 뒤, 엽전이 떨어지기 시작할 때 번쩍이며 사라진다. 1.3초.
// shape "hole" 이면 같은 흐름으로 가운데 네모 구멍(빠져나갈 자리)의 테두리만 그린다.
import { fit, ease, WHITE, clamp } from "../../core/index.js";

export const meta = {
  name: "DSRL dokkaebi big coin", desc: "A gold brush tip traces the rim of a giant coin, a sheen sweeps across it, then it flashes and fades as the coin drops. shape 'hole' draws the square hole instead.",
  tags: ["dsrl", "dokkaebi", "one-shot"],
  size: [140, 140], origin: [70, 70], duration: 1.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a1a08", "#a86a14", "#ffc44a", "#fff0a8", "#ffffff"], shape: "ring", seed: 1 },
};

const RR = 64, HS = 18;

export function draw(p, t, o) {
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.97) return;
  const hole = o.shape === "hole";
  const trace = ease.inOutQuad(clamp(t / 0.45));                       // 그려진 몫
  const fade = 1 - ease.inQuad(clamp((t - 1.0) / 0.28));
  const flash = Math.max(0, 1 - Math.abs(t - 0.98) / 0.08);
  // 테두리 위의 점을 0..1 로 나타낸다 (원은 위에서 시계 방향, 네모는 둘레 길이)
  const pos = hole
    ? (x, y) => {
        const ax = Math.abs(x), ay = Math.abs(y);
        if (Math.abs(Math.max(ax, ay) - HS) > 1.3) return -1;
        let s;
        if (ay >= ax) s = y < 0 ? (x + HS) / (8 * HS) : 0.5 + (HS - x) / (8 * HS);
        else s = x > 0 ? 0.25 + (y + HS) / (8 * HS) : 0.75 + (HS - y) / (8 * HS);
        return s;
      }
    : (x, y) => {
        const d = Math.hypot(x, y);
        if (Math.abs(d - RR) > 1.4) return -1;
        return ((Math.atan2(y, x) + Math.PI / 2 + Math.PI * 4) % (Math.PI * 2)) / (Math.PI * 2);
      };
  const E = (hole ? HS : RR) + 3;
  const sheen = -1 + 2.6 * clamp((t - 0.45) / 0.5);                    // 비스듬한 빛의 자리 (-1..1.6)
  p.each(-E, -E, E, E, (x, y, sx, sy) => {
    const s = pos(x, y);
    if (s < 0 || s > trace) return;
    const head = trace - s;                                            // 붓끝에서 떨어진 정도
    const sh = Math.abs((x + y) / (E * 1.4) - sheen);                  // 빛줄기와의 거리
    let c = C[2], a = 0.85;
    if (head < 0.03 && trace < 1) { c = WHITE; a = 1; }
    else if (sh < 0.08 || flash > 0.4) { c = WHITE; a = 1; }
    else if (sh < 0.2) c = C[3];
    p.blendPx(sx, sy, c, a * fade);
  });
  // 붓끝 빛
  if (trace < 1) {
    const ang = trace * Math.PI * 2 - Math.PI / 2;
    let hx, hy;
    if (hole) {
      const q = trace * 4, side = Math.floor(q), f = q - side;
      [hx, hy] = [[-HS + 2 * HS * f, -HS], [HS, -HS + 2 * HS * f], [HS - 2 * HS * f, HS], [-HS, HS - 2 * HS * f]][Math.min(3, side)];
    } else { hx = Math.cos(ang) * RR; hy = Math.sin(ang) * RR; }
    p.disc(hx, hy, 2.2, WHITE, 0.9);
    p.glow(hx, hy, 10, C[2], 0.7);
  }
  // 안쪽 옅은 금빛과 번쩍임
  if (!hole) p.disc(0, 0, RR - 2, C[2], 0.06 * trace * fade + 0.12 * flash);
  else p.each(-HS, -HS, HS, HS, (x, y, sx, sy) => p.blendPx(sx, sy, C[3], 0.08 * trace * fade + 0.2 * flash));
}
