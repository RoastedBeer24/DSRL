// FA-00(플레이어) 정밀 빔 포구 섬광: 빔이 나가는 자리의 날카로운 별 모양 섬광. 오른쪽이 빔 방향(게임이 돌린다).
// 흰 심지의 작은 마름모, 앞쪽으로 긴 빛살, 옆으로 짧은 빛살 한 쌍, 뒤로 아주 짧은 빛살. 청록 테가 진짜 알파로 옅어진다.
// 빛살 길이가 매끈하게 맥동한다.
import { fit, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL fa00p muzzle", desc: "A sharp star-shaped muzzle flare facing right: small white diamond core, a long forward ray, short side rays, a tiny back ray.",
  tags: ["dsrl", "muzzle", "loop"],
  size: [56, 40], origin: [20, 20], density: 2, duration: 0.2, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#06262c", "#0e6f80", "#2fd0e8", "#a8f8ff", "#ffffff"], seed: 3 },
};

const paint = (p, x0, y0, x1, y1, fn) => p.each(x0 * 2, y0 * 2, x1 * 2, y1 * 2, (x, y, sx, sy) => { const r = fn(x / 2, y / 2); if (r) p.blendPx(sx, sy, r[0], r[1]); });   // 2배 밀도: 좌표는 화면 px 그대로 쓰고 반 칸마다 칠한다

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration, s = 0.85 + 0.15 * Math.cos(k * Math.PI * 2);
  paint(p, -10, -10, 18, 10, (x, y) => {
    const dx = x, dy = Math.abs(y);
    const dia = 1 - (Math.abs(dx) + dy) / (4.5 * s);
    const fwd = dx > 0 && dy < 0.6 ? 1 - dx / (16 * s) : 0;
    const fwd2 = dx > 0 && dy < 1.6 ? (1 - dx / (9 * s)) * 0.7 : 0;
    const side = Math.abs(dx) < 0.6 ? 1 - dy / (8 * s) : 0;
    const back = dx < 0 && dy < 0.6 ? 1 - (-dx) / (6 * s) : 0;
    const I = Math.max(dia * 1.4, fwd, fwd2, side * 0.8, back * 0.7);
    if (I <= 0) return;
    if (I > 0.7) return [WHITE, 1];
    if (I > 0.45) return [C[3], 1];
    if (I > 0.22) return [C[2], 1];
    return [C[1], I / 0.22];
  });
}
