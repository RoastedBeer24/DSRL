// 아스모: 잉크 분열 (0.55초. 게임이 sp 로 기다림 시간에 맞춘다). 원점이 멈춘 잉크 방울, 오른쪽(+x)이 방울이 가던 쪽.
// 먹빛 방울이 자홍 막을 두른 채 위아래(새끼가 갈라져 나갈 두 쪽)로 늘어나며 가운데가 잘록해지고, 막 안에서 보랏빛 씨앗 둘이 비친다.
// 끝에 하얀 번쩍임과 함께 둘로 톡 갈라지며 잉크 방울과 자홍 반짝임이 튄다. 사상 전파의 글자 복제 반짝임으로도 작게 쓴다.
// 색: palette(자홍 막, 어두운 → 밝은), ink(먹빛 속, 어두운 → 밝은)
import { fit, ease, WHITE, clamp, rng } from "../../core/index.js";

export const meta = {
  name: "DSRL asmo ink split", desc: "A dark ink droplet with a magenta membrane stretches into two lobes, pinches in the middle like a dividing cell, then pops apart with a white flash and a spray of ink beads.",
  tags: ["dsrl", "ink", "shadow", "telegraph", "one-shot"],
  size: [44, 44], origin: [22, 22], duration: 0.55, loop: false, fps: 30, bg: "dark",
  options: {
    palette: ["#5a1050", "#c0309a", "#ff5fd0", "#ffc0ec", "#ffffff"],
    ink: ["#0c0612", "#1e0c2e", "#3a1a5a", "#7a4ac0"], seed: 3,
  },
};

const SPLIT = 0.74;

export function draw(p, t, o) {
  const C = fit(o.palette, 5), I = fit(o.ink, 4), D = meta.duration;
  if (t >= D - 0.01) return;
  const k = t / D;
  if (k < SPLIT) {
    // 세포: 두 원의 메타볼. 갈라질수록 위아래로 벌어지고 가운데가 잘록해진다
    const q = ease.inOutQuad(k / SPLIT), s = 1 + 4.2 * q, r = 4.6 - 0.9 * q, wob = Math.sin(t * 40) * 0.35 * q;
    const field = (x, y) => r * r / ((x - wob) ** 2 + (y - s) ** 2 + 0.01) + r * r / ((x + wob) ** 2 + (y + s) ** 2 + 0.01);
    const born = ease.outBack(clamp(k / 0.12));
    p.each(-12, -14, 12, 14, (x, y, sx, sy) => {
      const f = field(x / born, y / born);
      if (f < 0.85) return;
      if (f < 1.15) { p.blendPx(sx, sy, f < 1.0 ? C[2] : C[3], 1); return; }       // 빛나는 막
      const deep = clamp((f - 1.15) / 2.5);
      p.blendPx(sx, sy, deep > 0.6 ? I[0] : deep > 0.25 ? I[1] : I[2], 1);
    });
    // 막 안에 비치는 씨앗 둘 (새끼가 될 자리)
    for (const sd of [-1, 1]) {
      const y = sd * s * 0.95;
      p.blend(0, y, C[1], 0.7 * q); p.blend(1, y, I[3], 0.6 * q); p.blend(0, y - sd, I[3], 0.4 * q);
      p.light(0, y, C[2], 0.25 * q);
    }
    p.blend(-2, -s - 1, WHITE, 0.9); p.blend(-2, s - 2, C[4], 0.6 * q);   // 반짝임
    // 잘록해지는 허리에 자홍 실
    if (q > 0.5) p.line(-2, 0, 2, 0, C[3], 1);
    p.light(0, 0, C[2], 0.2 + 0.3 * q);
    return;
  }
  // 갈라짐: 번쩍임 → 위아래로 튀는 잉크 방울과 반짝임
  const u = (k - SPLIT) / (1 - SPLIT), fade = 1 - ease.inQuad(u);
  if (u < 0.35) {
    const fr = 7 * (1 - u / 0.35) + 2;
    p.each(-fr, -fr - 5, fr, fr + 5, (x, y, sx, sy) => {
      const d = Math.hypot(x * 1.3, y * 0.75);
      if (d < fr) p.blendPx(sx, sy, d < fr * 0.45 ? WHITE : C[3], 0.9 * (1 - d / fr));
    });
  }
  const R = rng(o.seed);
  for (let i = 0; i < 12; i++) {
    const sd = i % 2 ? 1 : -1, a = sd * (Math.PI / 2) + R.range(-0.7, 0.7), sp = R.range(10, 18), big = i < 4;
    const d = 3 + sp * ease.outCubic(u), x = Math.cos(a) * d, y = Math.sin(a) * d;
    if (big) { p.blend(x, y, I[1], fade); p.blend(x + 1, y, I[2], fade); p.blend(x, y + sd, C[2], 0.9 * fade); }
    else p.blend(x, y, i % 3 ? C[3] : WHITE, fade);
    p.light(x, y, C[2], 0.2 * fade);
  }
  // 갈라진 두 방울이 잠깐 남는다
  for (const sd of [-1, 1]) {
    const y = sd * (6 + 4 * ease.outCubic(u));
    p.each(-4, y - 4, 4, y + 4, (x, yy, sx, sy) => {
      const d = Math.hypot(x, yy - y);
      if (d > 3.2 * fade) return;
      p.blendPx(sx, sy, d > 2.2 * fade ? C[2] : I[1], fade);
    });
  }
}
