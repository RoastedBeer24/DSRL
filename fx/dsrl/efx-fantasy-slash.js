// 룬 검기사: 조준한 검격의 호를 날릴 때. 오른쪽을 본다(게임이 쏘는 방향으로 돌린다).
// 날카로운 초승달 검기가 위에서 아래로 한 번에 그어진다: 바깥 날은 하얗고 안쪽으로 푸르게 옅어지며 양끝이 바늘처럼 가늘다.
// 그은 뒤 앞으로 조금 밀리며 뒤에서부터 사라지고, 날 끝에서 반짝임 두셋. 0.3초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, WHITE, Rng } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL fantasy slash", desc: "A sword-arc slash facing right: a sharp crescent swept top to bottom, white edge to blue inside, needle tips, vanishing from the back, a couple of glints.",
  tags: ["dsrl", "melee", "one-shot"],
  size: [96, 112], density: 2, origin: [20, 56], duration: 0.3, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#0a1430", "#1f3f9a", "#5a8aff", "#b8ccff", "#ffffff"], seed: 2 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), k = t / meta.duration;
  if (k >= 0.95) return;
  const R = new Rng(o.seed);
  const sw = ease.outCubic(Math.min(1, (t + 0.025) / 0.09)), SP = 1.05;
  const push = 5 * ease.outCubic(k), r = 17;
  const gone = Math.max(0, (k - 0.3) / 0.6);                     // 뒤(위 끝)에서부터 사라지는 정도
  p.each(-2, -27, 36, 27, (x, y, sx, sy) => {
    const xx = x - push, d = Math.hypot(xx, y), a = Math.atan2(y, xx);
    if (Math.abs(a) > SP) return;
    const pos = (a + SP) / (2 * SP);                              // 0 위 → 1 아래
    if (pos > sw || pos < gone) return;
    const s = Math.abs(a) / SP;
    const th = 4.5 * Math.pow(1 - s * s, 1.2) * (1 - 0.4 * k);
    const e = r - d;
    if (e < -0.5 || e > th) return;
    const q = e / Math.max(0.5, th);
    const c = q < 0.25 ? WHITE : q < 0.55 ? C[3] : C[2];
    p.blendPx(sx, sy, c, (q < 0.55 ? 1 : 0.7) * (1 - 0.3 * k));
  });
  // 날 끝 반짝임
  for (let i = 0; i < 3; i++) {
    const a = R.range(-0.8, 0.8), st = R.range(0.05, 0.14), life = 0.12;
    const s = (t - st) / life;
    if (s <= 0 || s >= 1) continue;
    const x = Math.cos(a) * (r + 1) + push, y = Math.sin(a) * (r + 1), L = Math.round(3 * Math.sin(Math.PI * s));
    p.blend(x, y, WHITE, 1);
    for (let j = 1; j <= L; j++) {
      const al = 1 - j / (L + 1);
      p.blend(x + j, y, C[3], al); p.blend(x - j, y, C[3], al); p.blend(x, y + j, C[3], al); p.blend(x, y - j, C[3], al);
    }
  }
}
