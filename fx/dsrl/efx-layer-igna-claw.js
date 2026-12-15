// 용암 용의 둥지 이그나 겹 1 '용의 발톱': 기체 곁을 비스듬히 긋는 발톱 자국 셋 (게임이 rot 로 기울인다. 가로가 광선 방향).
// 0~0.9 자국 자리를 따라 열기가 그을리듯 붉은 잔불 줄이 가운데부터 양끝으로 번진다(예고 광선과 겹침).
// 0.95 하얀 심지 → 금빛 → 주황의 날카로운 할퀸 획이 번쩍이고, 1.0~1.35 잔불 불티가 흩날리며 식는다. 34px 간격(dragon.gd igna_claw 와 같게).
import { fit, ease, WHITE, Rng, clamp, seg } from "../../core/index.js";

const L = 140, GAP = 34;

export const meta = {
  name: "DSRL igna claw", desc: "Three parallel claw scratches: smouldering ember lines spread from the middle, then flash into white-gold slashes and cool into drifting sparks.",
  tags: ["dsrl", "dragon", "fire", "one-shot"],
  size: [296, 96], origin: [148, 48], duration: 1.35, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#3a0c06", "#a8320e", "#ff7a2e", "#ffd080", "#ffffff"], seed: 4 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.02) return;
  const R = new Rng(o.seed);
  const spread = ease.outCubic(seg(t, 0, 0.85));            // 그을린 줄의 길이
  const slash = seg(t, 0.93, 1.02);                          // 할퀴는 획
  const cool = seg(t, 1.0, 1.33);
  for (let k = 0; k < 3; k++) {
    const y0 = (k - 1) * GAP, lag = k * 0.04;
    const reach = L * clamp(spread - lag);
    // 그을린 잔불 줄: 가운데가 진하고 끝으로 옅다, 미세하게 일렁인다
    for (let x = -reach; x <= reach; x += 0.5) {
      const u = Math.abs(x) / L, fl = 0.5 + 0.5 * Math.sin(x * 0.4 + t * 18 + k);
      const a = (0.55 - 0.35 * u) * (1 - cool) * (0.7 + 0.3 * fl);
      p.blend(x, y0, slash > 0 && slash < 1 ? WHITE : C[1], a);
      if (fl > 0.8) p.blend(x, y0 - 1, C[2], a * 0.6);
    }
    // 할퀸 획: 가운데 굵고 양끝 가는 초승달 모양, 끝에서 가운데로 휘어 든다
    if (t > 0.93 && t < 1.25) {
      const f = 1 - seg(t, 1.02, 1.25);
      const len = L * ease.outExpo(slash);
      for (let x = -len; x <= len; x += 0.5) {
        const u = Math.abs(x) / L, w = (2.2 - 2.0 * u) * f, bow = (1 - u * u) * 3;
        for (let v = -w - 1; v <= w + 1; v += 0.5) {
          const d = Math.abs(v);
          const col = d < w * 0.45 ? WHITE : d < w ? C[3] : C[2];
          p.blend(x, y0 + v - bow, col, (d < w ? 0.95 : 0.5) * f);
        }
      }
    }
    // 불티: 획이 지나간 자리에서 위로 흩날리다 식는다
    for (let i = 0; i < 9; i++) {
      const st = 0.95 + R.range(0, 0.1), tt = t - st;
      const bx = R.range(-L * 0.8, L * 0.8), vx = R.range(-14, 14), vy = R.range(-34, -12);
      if (tt <= 0 || tt > 0.38) continue;
      const s = tt / 0.38;
      p.blend(bx + vx * tt, y0 + vy * tt, s < 0.25 ? WHITE : s < 0.6 ? C[3] : C[2], 1 - s);
    }
  }
}
