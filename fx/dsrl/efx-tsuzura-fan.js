// 츠즈라: 금 거미줄 무늬 쥘부채를 촤락 펼친다 (사돈이 왼쪽, 오른쪽을 향해 펼친다. 게임이 rot 로 돌린다).
// 0~0.18 부챗살이 한쪽 끝에서 반대쪽으로 쓸며 펼쳐지고, 금박 종이에 보랏빛 거미줄 무늬. 0.2~0.34 흰 광택이 부채면을 훑고,
// 0.35~0.6 금가루를 흘리며 옅어진다. 0.6초. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, hex, WHITE } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const R1 = 46, R0 = 14, SPAN = 1.25, RIBS = 11;   // 바깥·안쪽 반지름, 반쪽 펼침 각, 부챗살 수

export const meta = {
  name: "DSRL tsuzura fan", desc: "A gold folding fan with a violet spider-web pattern snaps open in a sweep, a white sheen runs across its face, then it fades shedding gold dust.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [120, 200], density: 2, origin: [12, 100], duration: 0.6, loop: false, fps: 30, bg: "dark",
  options: { palette: ["#2a1030", "#8a5a1a", "#ffc84a", "#fff0b0", "#ffffff"], web: "#9a6aff", seed: 1 },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5);
  const WEB = hex(o.web);
  if (t >= meta.duration - 0.02) return;
  const open = ease.outCubic(seg(t, 0, 0.16));
  const a0 = -SPAN, a1 = -SPAN + 2 * SPAN * Math.min(1.05, open);
  const fade = 1 - seg(t, 0.36, 0.58);
  const sheen = seg(t, 0.2, 0.34);
  // 부채면: 금박 그라데이션 + 거미줄 무늬(동심 호 셋, 부챗살)
  p.each(-2, -R1 - 2, R1 + 2, R1 + 2, (x, y, sx, sy) => {
    const r = Math.hypot(x, y), a = Math.atan2(y, x);
    if (r < R0 || r > R1 || a < a0 || a > a1) return;
    const u = (r - R0) / (R1 - R0), v = (a - a0) / (2 * SPAN);
    let c = u < 0.15 ? C[1] : u > 0.92 ? C[3] : C[2];
    // 부챗살 사이 접힌 결: 칸마다 한쪽이 조금 어둡다
    const rib = (a - -SPAN) / (2 * SPAN) * (RIBS - 1);
    if (rib - Math.floor(rib) < 0.35 && u > 0.15 && u < 0.92) c = C[1];
    let al = 0.92;
    // 거미줄 무늬
    for (const wr of [0.38, 0.62, 0.84]) if (Math.abs(u - wr) < 0.035) { c = WEB; al = 0.95; }
    if (Math.abs(rib - Math.round(rib)) < 0.06 && u > 0.3) { c = WEB; }
    // 광택: 부채면을 훑는 흰 띠
    const sd = Math.abs(v - (sheen * 1.3 - 0.15));
    if (sheen > 0 && sheen < 1 && sd < 0.05 && c !== WEB) c = sd < 0.02 ? WHITE : C[3];
    p.blendPx(sx, sy, c, al * fade);
  });
  // 부챗살 (안쪽 손잡이)
  for (let i = 0; i < RIBS; i++) {
    const a = -SPAN + 2 * SPAN * i / (RIBS - 1);
    if (a > a1) break;
    for (let r = 2; r < R0; r += 0.5) p.blend(Math.cos(a) * r, Math.sin(a) * r, C[1], 0.9 * fade);
  }
  p.disc(0, 0, 2, C[3], fade); p.blend(0, 0, WHITE, fade);
  // 금가루: 부채 끝에서 흘러내린다
  if (t > 0.22) {
    for (let i = 0; i < 18; i++) {
      const a = -SPAN + 2 * SPAN * rand(i, 31), k = seg(t, 0.22 + rand(i, 32) * 0.12, 0.6);
      if (k <= 0 || k >= 1) continue;
      const r = R1 + 1 + ease.outCubic(k) * (4 + rand(i, 33) * 8);
      p.blend(Math.cos(a) * r, Math.sin(a) * r + k * 4, rand(i, 34) < 0.3 ? WHITE : C[3], 1 - k);
    }
  }
}
