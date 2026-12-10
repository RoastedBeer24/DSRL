// 셀레스 대시 '찌르기': 지나간 자리에 남는 베인 자국. 오른쪽이 진행 방향. 번쩍인 뒤 가늘어지며 사라진다.
import { Rng, fit, TAU, WHITE } from "../../core/index.js";

export const meta = {
  name: "DSRL celes thrust", desc: "A slash mark left along a dash: a lens of light snaps open, thins and fades with a few chips.",
  tags: ["dsrl", "melee", "one-shot"],
  size: [30, 16], origin: [15, 8], duration: 0.27, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#27356b", "#c9a04a", "#ffe9a0", "#fff8dc", "#ffffff"], seed: 7 },
};

export function create(o) {
  const C = fit(o.palette, 5), R = new Rng(o.seed), D = meta.duration;
  const chips = Array.from({ length: 5 }, () => ({ x: R.range(-9, 9), s: R.next() < 0.5 ? -1 : 1, v: R.range(20, 45) }));
  let t = 0;
  return {
    update(dt) { t += dt; },
    draw(p) {
      const k = t / D;
      if (k >= 0.96) return;
      const L = k < 0.5 ? 13 : 13 * (1.5 - k), hw = Math.max(0.7, k < 0.15 ? 1.5 + k * 12 : 3.3 * (1 - k) ** 1.3);
      const sh = k * 4;                            // 자국이 진행 방향으로 조금 밀린다
      p.shade(-14, -4, 15, 4, (x, y, out) => {
        const q = (x - sh) / L;
        if (Math.abs(q) > 1) return;
        const h = hw * (1 - q * q) * (0.6 + 0.4 * (q + 1) / 2), ay = Math.abs(y);
        if (ay > h) return;
        if (ay < h * 0.4 || h < 0.8) return k < 0.6 ? WHITE : k < 0.8 ? C[3] : C[1];
        out.a = k < 0.5 ? 1 : 1.6 - k * 1.4;
        return k < 0.4 ? C[2] : C[1];
      });
      if (k > 0.1 && k < 0.8) for (const s of chips) p.px(s.x + sh, s.s * Math.min(7, 2 + s.v * (t - 0.027)), k < 0.45 ? C[3] : C[1]);
      p.glow(sh, 0, 7, C[2], 0.5 * (1 - k));
    },
  };
}
