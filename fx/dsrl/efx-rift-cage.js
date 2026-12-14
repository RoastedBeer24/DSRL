// 니힐 종막 바닥: 기체를 감싼 조각 고리가 맺힐 때 (기체 자리, 1초 — 조각이 맺히는 시간과 같다).
// 빈자리가 오른쪽(게임이 빈자리 방향으로 돌린다). 반대편에서 양쪽으로 가는 공허의 고리(반지름 88)가 그어져 빈자리 앞에서 멈추고,
// 고리 위로 빛이 흘러 빈자리 쪽 끝 두 점이 깜빡여 출구를 알려 준다. 끝에 고리가 조금 조이며 하얗게 번쩍인다. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL rift cage", desc: "A void ring of radius 88 around the target, gap facing right: drawn both ways from the far side, light flowing along it, gap ends blinking, a final white flash.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [196, 196], origin: [98, 98], duration: 1.0, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#08000e", "#3a1470", "#b47aff", "#e6ccff", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.97) return;
  const GAP = 0.5 + 0.08;                                        // 빈자리 반 각 (게임의 0.5 보다 조금 넓게)
  const span = (Math.PI - GAP) * ease.outCubic(Math.min(1, t / 0.35));  // 반대편(π)에서 양쪽으로 그어진 각
  const fin = k > 0.85;
  const R0 = 88 - 3 * (fin ? ease.outCubic((k - 0.85) / 0.1) : 0);
  const flow = t * 3;
  p.each(-R0 - 3, -R0 - 3, R0 + 3, R0 + 3, (x, y, sx, sy) => {
    const d = Math.hypot(x, y), e = Math.abs(d - R0);
    if (e > 2.2) return;
    const a = Math.atan2(y, x), fromFar = Math.PI - Math.abs(a); // 반대편에서 잰 각
    if (fromFar > span) return;
    const wave = 0.5 + 0.5 * Math.sin(a * 10 - flow * 6);        // 고리를 따라 흐르는 빛
    if (e < 0.7) p.blendPx(sx, sy, fin ? WHITE : wave > 0.8 ? C[3] : C[2], 0.9);
    else p.blendPx(sx, sy, C[1], 0.5 * (2.2 - e) / 1.5);
  });
  // 빈자리 쪽 끝 두 점: 깜빡임
  if (span > Math.PI - GAP - 0.01) for (const s of [-1, 1]) {
    const a = s * GAP, x = Math.cos(a) * R0, y = Math.sin(a) * R0, on = Math.floor(t * 10) % 2 === 0;
    p.disc(x, y, on ? 2.2 : 1.4, on || fin ? WHITE : C[3], 1);
  }
  // 긋는 끝의 하얀 점
  if (span < Math.PI - GAP) for (const s of [-1, 1]) {
    const a = s * (Math.PI - span);
    p.disc(Math.cos(a) * R0, Math.sin(a) * R0, 1.8, WHITE, 1);
  }
}
