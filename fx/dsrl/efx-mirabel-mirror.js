// 마법 왕국 미라벨 '거울 반사': 거울 조각이 자리를 잡는다. 은 테두리가 위에서부터 양쪽으로 그어지며 타원 거울이 맺히고,
// 보랏빛 유리 속으로 흰 반사광이 두 번 비껴 지나간 뒤 옅어진다. 긴 축이 가로(게임이 거울 면 방향으로 돌린다). 1.6초.
import { fit, ease, WHITE, clamp, hex, mix } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL mirabel mirror", desc: "A floating oval mirror shard forms: a silver rim traced from the top both ways, violet glass fading in, two white sheens sweeping across, then it fades. Long axis horizontal.",
  tags: ["dsrl", "fantasy", "mirror", "one-shot"],
  size: [80, 44], density: 2, origin: [40, 22], duration: 1.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#1a0c34", "#4a2a8a", "#9a6ae0", "#e2d4ff", "#ffffff"], seed: 1 },
};

const RX = 14, RY = 6;
const SIL = [hex("#5a5e7e"), hex("#a8aed0"), hex("#e4e8fa")];

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration;
  if (t >= D * 0.98) return;
  const form = clamp(t / 0.28);                         // 테두리가 그어지는 정도
  const fill = clamp((t - 0.08) / 0.3);                 // 유리가 차오름
  const out = 1 - ease.inQuad(clamp((t - 1.3) / 0.28)); // 사라짐
  const A = out;
  // 유리: 위가 밝고 아래가 어두운 보랏빛. 진짜 반투명
  if (fill > 0) {
    p.each(-RX, -RY, RX, RY, (x, y, sx, sy) => {
      const e = (x / (RX - 1.2)) ** 2 + (y / (RY - 1.2)) ** 2;
      if (e > 1) return;
      const v = (y + RY) / (2 * RY);                     // 0 위 .. 1 아래
      let c = mix(C[3], C[1], ease.inOutQuad(clamp(v * 1.15 - 0.1)));
      let a = (0.5 + 0.25 * v) * fill * A;
      // 늘 남는 거울 광택: 왼쪽 위의 짧은 빗금 둘
      const q = x + y * 0.9;
      if ((Math.abs(q + RX * 0.5) < 0.8 || Math.abs(q + RX * 0.5 - 3) < 0.5) && y < 1) { c = mix(c, C[4], 0.7); a = Math.max(a, 0.7 * fill * A); }
      // 반사광: 비스듬한 띠가 두 번 지나간다
      for (const [t0, w] of [[0.3, 7], [0.9, 5]]) {
        const s = (t - t0) / 0.45;
        if (s < 0 || s > 1) continue;
        const pos = -RX - 6 + (2 * RX + 12) * ease.inOutCubic(s);
        const d = Math.abs(q - pos), d2 = Math.abs(q - pos + w * 0.9);
        if (d2 < 0.8) { c = mix(c, C[4], 0.8); a = Math.max(a, 0.7 * A); }
        if (d < w * 0.5) {
          const k = 1 - d / (w * 0.5);
          c = mix(c, k > 0.55 ? WHITE : C[3], Math.min(1, k * 1.4));
          a = Math.max(a, 0.85 * k * A);
        }
      }
      // 위쪽 가장자리의 얇은 밝은 결
      if (e > 0.62 && y < 0) { c = mix(c, C[4], 0.5); a = Math.max(a, 0.6 * fill * A); }
      p.blendPx(sx, sy, c, a);
    });
  }
  // 은 테두리: 맨 위에서 양쪽으로 그어진다. 위는 밝고 아래는 어둡다
  const N = 72;
  for (let i = 0; i <= N; i++) {
    const u = i / N;                                     // 0 위 .. 1 아래 (한쪽)
    if (u > form) break;
    for (const sgn of [-1, 1]) {
      const ang = -Math.PI / 2 + sgn * u * Math.PI;
      const x = Math.cos(ang) * RX, y = Math.sin(ang) * RY;
      const lit = 0.5 - 0.5 * Math.sin(ang);             // 위 1 .. 아래 0
      const c = lit > 0.7 ? SIL[2] : lit > 0.3 ? SIL[1] : SIL[0];
      const lead = form < 1 && u > form - 0.06;
      p.blend(x, y, lead ? WHITE : c, A);
    }
  }
  // 양 끝 장식(작은 마름모)과 위쪽 꼭지
  if (form >= 1) {
    for (const sx of [-1, 1]) {
      const cx = sx * (RX + 1.5);
      p.blend(cx, 0, SIL[2], A); p.blend(cx + sx, 0, SIL[1], A);
      p.blend(cx, -1, SIL[1], 0.8 * A); p.blend(cx, 1, SIL[0], 0.8 * A);
    }
    p.blend(0, -RY - 1, SIL[2], A); p.blend(-1, -RY - 1, SIL[1], 0.7 * A); p.blend(1, -RY - 1, SIL[1], 0.7 * A);
    p.blend(0, -RY - 2, C[3], 0.8 * A);
  }
  // 반짝임: 테두리가 다 그어질 때 왼쪽 위에서, 그리고 한 번 더
  for (const [t0, x0, y0] of [[0.26, -RX * 0.55, -RY + 0.5], [1.0, RX * 0.45, -RY + 1]]) {
    const s = (t - t0) / 0.3;
    if (s < 0 || s > 1) continue;
    const L = 5 * Math.sin(s * Math.PI);
    p.blend(x0, y0, WHITE, A);
    for (let j = 1; j <= L; j++) {
      const k = (1 - j / (L + 1)) * A;
      for (const [dx, dy] of [[j, 0], [-j, 0], [0, j * 0.6], [0, -j * 0.6]]) p.blend(x0 + dx, y0 + dy, j < 2 ? WHITE : C[3], k);
    }
  }
}
