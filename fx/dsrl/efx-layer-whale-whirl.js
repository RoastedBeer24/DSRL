// 오로라 빙하 고래 수인 겹 '소용돌이': 기체를 둘러싼 물살 고리(반지름 76, aurora.gd whale_whirl 과 같게)가 돌며 흐르다 바깥으로 풀린다.
// 0~0.35 물결 호들이 고리 자리에 맺히며 밝아지고, 0.35~1.4 시계 방향으로 돌며(flip 이면 반대) 조금씩 넓어지고 옅어진다.
// 흰 거품 머리, 하늘색 몸, 남색 꼬리. 적 아래(under)에 깔린다.
import { fit, ease, WHITE, clamp, seg } from "../../core/index.js";

const R0 = 76;

export const meta = {
  name: "DSRL whale whirl", desc: "A whirlpool ring of water currents swirls around a centre, foam-tipped arcs rotating and slowly unwinding outward.",
  tags: ["dsrl", "aurora", "water", "one-shot"],
  size: [200, 200], origin: [100, 100], duration: 1.4, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#081830", "#1c5a9c", "#5aa0e0", "#c4ecff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const born = ease.outCubic(seg(t, 0, 0.35)), fade = 1 - seg(t, 0.9, 1.38);
  const rot = t * 1.1 + 0.4 * t * t;                       // 돌아간 각도
  const rr = R0 + 10 * seg(t, 0.5, 1.4);                   // 풀리며 넓어진다
  for (let k = 0; k < 7; k++) {
    const a0 = k / 7 * Math.PI * 2 + rot, len = 1.15 * born;
    const band = (k % 2) * 5 - 2.5;
    for (let s = 0; s <= 1; s += 0.008) {
      const a = a0 - s * len, r = rr + band + s * 4;
      const x = Math.cos(a) * r, y = Math.sin(a) * r;
      const col = s < 0.08 ? WHITE : s < 0.3 ? C[3] : s < 0.7 ? C[2] : C[1];
      const w = 1.6 * (1 - s * 0.6);
      for (let v = -w; v <= w; v += 0.5) {
        const nx = Math.cos(a) * v, ny = Math.sin(a) * v;
        p.blend(x + nx, y + ny, Math.abs(v) < w * 0.4 ? col : C[s < 0.3 ? 2 : 1], (1 - s * 0.7) * 0.9 * fade);
      }
    }
  }
  // 안쪽의 옅은 물살 고리
  for (let a = 0; a < Math.PI * 2; a += 0.03) {
    const r = rr - 9 + Math.sin(a * 5 + t * 8) * 1.5;
    if (Math.sin(a * 3 - rot * 2) < 0.2) continue;
    p.blend(Math.cos(a) * r, Math.sin(a) * r, C[1], 0.35 * born * fade);
  }
}
