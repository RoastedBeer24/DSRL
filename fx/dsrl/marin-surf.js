// 마린 대시 '파도 타기': 기체를 밀어 주는 뱃머리 파도. 위가 진행 방향(게임이 대시 방향으로 돌린다). 이음매 없는 반복.
// 앞으로 굽은 초승달 마루(흰 물보라 → 물빛 → 파랑 띠)가 기체 양옆으로 넘쳐 보이고, 뒤로는 갈라지는 흰 물살 두 줄과
// 진짜 알파로 옅어지는 짙은 물빛 자취가 남는다. 마루와 물살은 주기 안의 사인으로만 일렁여 이음매가 없다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL marin surf", desc: "A bow wave a rider dashes on: a forward-curving crescent crest of white foam and blue water spilling past both sides; two white wake lines splitting behind and a fading trail.",
  tags: ["dsrl", "water", "loop"],
  size: [104, 120], origin: [52, 36], density: 2, duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#0d2a5c", "#1b64b0", "#3fb6e0", "#b8f2ff", "#ffffff"], seed: 2 },
};
const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2;
  paint(p, -26, -18, 26, 42, (x, y) => {
    const ax = Math.abs(x);
    // 마루: 가운데가 가장 앞이고 양옆으로 갈수록 뒤로 휜 초승달 띠
    if (ax < 23) {
      const front = -12 + 0.034 * ax * ax + 0.8 * Math.sin(ph + x * 0.45);
      const th = 7 - ax * 0.15 + 0.6 * Math.sin(ph * 2 - x * 0.3);   // 띠 두께
      const d = y - front;
      if (d >= 0 && d < th) {
        if (d < 1.3) return [WHITE, 1];
        if (d < 2.8) return [C[3], 1];
        if (d < th * 0.7) return [C[2], 0.95];
        return [C[1], 0.85];
      }
    }
    // 뒤로 갈라지는 물살 두 줄: 뿔 끝에서 바깥으로 벌어지며 뒤로. 마디진 물살이 뒤로 흘러간다.
    // 옅어질 때는 알파 대신 색을 한 단계씩 내려 회색으로 바래지 않게 한다
    const back = -12 + 0.034 * ax * ax + 6;                 // 마루 띠의 뒤 가장자리 언저리
    if (y > 0 || (y > back && ax < 23)) {
      const yy = Math.max(0, y);
      const wx = 17 + yy * 0.18;                            // 물살 줄의 가로 위치
      const dl = Math.abs(ax - wx);
      const fade = 1 - yy / 40;
      if (fade <= 0) return;
      if (y > 0 && dl < 1.3) {
        const flow = 0.5 + 0.5 * Math.sin(y * 0.55 - ph);   // 뒤로 흘러가는 마디
        const v = fade * (0.6 + 0.4 * flow);
        if (v > 0.75) return [WHITE, 1];
        if (v > 0.5) return [C[3], 1];
        if (v > 0.28) return [C[2], 0.9];
        return [C[1], 0.8];
      }
      // 물살 사이의 자취: 가로 물결무늬가 뒤로 흘러가며 옅어진다
      if (ax < wx - 1) {
        const rip = Math.sin(y * 0.7 - ph + Math.cos(x * 0.4) * 0.8);
        if (rip > 0.82 && fade > 0.35) return [C[2], 0.75 * fade];
        return [C[1], 0.32 * fade * fade];
      }
    }
  });
}
