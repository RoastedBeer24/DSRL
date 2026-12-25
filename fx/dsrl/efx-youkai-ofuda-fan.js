// 쿠로하: 검은 부적 부채를 날릴 때. 오른쪽을 본다(게임이 쏘는 방향으로 돌린다).
// 먹물 붓질 한 획이 앞쪽 부채꼴로 휙 그어진다: 속은 짙은 먹, 바깥 날은 붉은 주홍, 앞날에 흰 빛.
// 붓끝에서 붉은 불티가 몇 점 흩어진다. 0.38초. 무작위는 시드로만.
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL youkai ofuda fan", desc: "A black-ink brush stroke swept in a forward fan with a crimson edge and a white leading glint, a few crimson sparks.",
  tags: ["dsrl", "shadow", "one-shot"],
  size: [104, 96], density: 2, origin: [20, 48], duration: 0.38, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0c0410", "#3a0c26", "#d0283e", "#ff8a98", "#ffffff"], seed: 5 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, k = t / D;
  if (k >= 0.97) return;
  const R = new Rng(o.seed);
  // 시작 섬광: 붓끝이 닿는 자리
  if (t < 0.07) {
    const f = 1 - t / 0.07;
    p.disc(0, 0, 1.5 + 1.5 * f, WHITE, 0.95);
    p.disc(0, 0, 3 + 2 * f, C[2], 0.4 * f);
  }
  // 붓 획: 반지름 15 안팎의 초승달을 위에서 아래로 0.1초에 휙 긋는다. 가운데가 두껍고 끝이 가늘며,
  // 획 전체가 앞으로 조금 밀려 나가며 옅어진다
  const sweep = ease.outCubic(Math.min(1, t / 0.1)), SP = 0.72;
  const r = 13 + 5 * ease.outCubic(Math.min(1, t / 0.3));
  const fade = k < 0.3 ? 1 : Math.max(0, 1 - (k - 0.3) / 0.6);
  if (fade > 0) {
    p.each(-2, -26, 30, 26, (x, y, sx, sy) => {
      const d = Math.hypot(x, y), a = Math.atan2(y, x);
      if (Math.abs(a) > SP) return;
      const pos = (a + SP) / (2 * SP);                         // 0 위 끝 → 1 아래 끝 (긋는 방향)
      if (pos > sweep) return;
      const s = Math.abs(a) / SP;                               // 0 가운데 → 1 끝
      const th = 7.5 * Math.pow(1 - s * s, 0.8) * (1 - 0.35 * k); // 붓 두께
      const e = r - d;                                          // 0 바깥 날 → th 안쪽
      if (e < -0.5 || e > th) return;
      // 안쪽 먹물 끝은 붓결처럼 갈라진다 (각도마다 고정된 길이)
      const strand = 0.6 + 0.4 * Math.abs(Math.sin(a * 19.0 + 1.3));
      if (e > th * strand) return;
      const head = sweep < 1 && pos > sweep - 0.12;             // 지금 긋는 붓끝
      let c, al;
      if (e < 0.8) { c = head || t < 0.12 ? WHITE : C[3]; al = 1; }
      else if (e < 1.8) { c = C[2]; al = 1; }
      else if (e < 3) { c = C[1]; al = 0.95; }
      else { c = C[0]; al = 0.9; }
      p.blendPx(sx, sy, c, al * fade * (1 - 0.4 * s));
    });
  }
  // 붉은 불티: 붓 끝에서 조금 늦게 흩어진다
  for (let i = 0; i < 6; i++) {
    const a = R.range(-0.9, 0.9), v = R.range(10, 20), st = R.range(0.1, 0.3), life = R.range(0.4, 0.6);
    const s = Math.min(1, Math.max(0, (k - st) / life));
    if (s <= 0 || s >= 1) continue;
    const d = 12 + v * ease.outCubic(s);
    p.blend(Math.cos(a) * d, Math.sin(a) * d, s < 0.3 ? WHITE : C[3], 1 - s);
  }
}
