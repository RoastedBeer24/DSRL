// 여우불: 푸른 혼불. 둥근 몸통 위로 뾰족한 꼬리가 올라가며 좌우로 천천히 흔들린다. 이음매 없는 반복.
// 물방울 모양 하나의 실루엣을 흰 심지 → 하늘색 → 푸른색 → 짙은 푸른 테로 또렷하게 칠하고, 맨 바깥은 진짜 알파로 옅어진다.
// 흔들림은 사인 하나뿐이라 매끈하다. 무작위 불티 없음.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL foxfire", desc: "A clean blue spirit flame: one teardrop silhouette with a white core, its pointed tip swaying gently. Seamless loop.",
  tags: ["dsrl", "fire", "loop"],
  size: [16, 24], origin: [8, 17], duration: 0.6, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1b2a6b", "#2f5fd0", "#5fb4ff", "#b8ecff", "#ffffff"], seed: 1 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0, y0, x1, y1, (x, y, sx, sy) => { const r = fn(x, y); if (r) p.blendPx(sx, sy, r[0], r[1]); });

export function draw(p, t, o) {
  const C = fit(o.palette, 5), ph = (t / meta.duration) * Math.PI * 2, pulse = 0.5 - 0.5 * Math.cos(ph);
  const R = 5, TOP = -15 - 0.8 * pulse;                    // 몸통 반지름, 꼬리 끝 높이
  paint(p, -8, -17, 8, 7, (x, y) => {
    // 높이에 따라 가운데 축이 옆으로 휜다: 위로 갈수록 많이, 사인 하나로
    const up = Math.max(0, -y) / -TOP;                     // 0(몸통 중심) → 1(꼬리 끝)
    const cx = Math.sin(ph - up * 2.2) * 1.8 * up * up;
    const dx = x - cx;
    // 물방울: 아래는 원, 위로는 끝이 뾰족하게 좁아진다
    let w;
    if (y >= 0) w = Math.sqrt(Math.max(0, R * R - y * y));
    else w = y < TOP ? -1 : R * Math.pow(1 - up, 1.35);
    const e = w > 0.45 ? Math.abs(dx) / w : 2;
    if (e > 1.25) return;
    // 밝기: 실루엣을 따라 고른 동심 띠. 꼬리 쪽으로 갈수록 한 단계씩 어두워진다
    const I = (1 - e) * (1 - 0.55 * up) + 0.06 * pulse;
    if (e > 1) return [C[1], (1.25 - e) * 2];             // 바깥 한 칸: 진짜 알파
    if (I > 0.62) return [WHITE, 1];
    if (I > 0.4) return [C[3], 1];
    if (I > 0.18) return [C[2], 1];
    return [C[1], 1];
  });
}
