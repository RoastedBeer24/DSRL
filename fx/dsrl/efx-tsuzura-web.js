// 츠즈라: 거미집이 펼쳐진다 (보스 밑이나 거미집 패턴 아래에 under 로 깐다).
// 0~0.35 가운데에서 열두 갈래 은실이 뻗고, 0.3~0.9 바깥으로 감아 나가는 나선 줄이 칸마다 이어진다(그리는 끝이 밝다).
// 0.6 부터 교차점에 금 이슬이 반짝이고, 0.95~1.1 한 번 떨린 뒤 1.5초까지 옅어진다. 색은 팔레트(어두운 → 밝은).
import { fit, ease, rand, seg, WHITE } from "../../core/index.js";

const N = 12, R = 88, TURNS = 5, R0 = 12;
const bline = (p, x0, y0, x1, y1, c, a) => {
  const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * 1.5));
  for (let i = 0; i <= n; i++) p.blend(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c, a);
};
// 바큇살 각도 (조금씩 들쭉날쭉)
const spokeA = (i) => i / N * Math.PI * 2 + (rand(i, 21) - 0.5) * 0.12;

export const meta = {
  name: "DSRL tsuzura web", desc: "An orb-weaver web unfurls: twelve silver spokes shoot out, a spiral thread winds outward from the hub chord by chord with a bright drawing head, gold dew twinkles on the crossings, it shivers once and fades.",
  tags: ["dsrl", "arcane", "one-shot"],
  size: [184, 184], origin: [92, 92], duration: 1.5, loop: false, fps: 20, bg: "dark",
  options: { palette: ["#1a0e30", "#5a3a9a", "#b8b0e8", "#ffd86a", "#ffffff"], seed: 1 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5);
  if (t >= meta.duration - 0.03) return;
  const grow = ease.outCubic(seg(t, 0, 0.35));
  const spin = seg(t, 0.3, 0.9);
  const shiver = t > 0.95 && t < 1.12 ? Math.sin(t * 120) * 1.2 * (1 - seg(t, 0.95, 1.12)) : 0;
  const fade = 1 - seg(t, 1.1, 1.47);
  const sag = (x, y) => [x + shiver * (y / R), y + shiver * (x / R)];
  // 바큇살
  for (let i = 0; i < N; i++) {
    const a = spokeA(i), L = R * grow * (0.92 + rand(i, 22) * 0.08);
    const [x1, y1] = sag(Math.cos(a) * L, Math.sin(a) * L);
    bline(p, 0, 0, x1, y1, C[2], 0.55 * fade);
    if (t < 0.36) p.blend(x1, y1, WHITE, 0.9);
  }
  // 나선 줄: 바큇살 사이 칸마다 곧은 줄
  const total = N * TURNS, upto = spin * total;
  for (let j = 0; j < Math.min(total, Math.ceil(upto)); j++) {
    const i0 = j % N, i1 = (j + 1) % N;
    const r0 = R0 + (R - 6 - R0) * j / total, r1 = R0 + (R - 6 - R0) * (j + 1) / total;
    const a0 = spokeA(i0), a1 = spokeA(i1);
    let [x0, y0] = sag(Math.cos(a0) * r0, Math.sin(a0) * r0);
    let [x1, y1] = sag(Math.cos(a1) * r1, Math.sin(a1) * r1);
    const part = Math.min(1, upto - j);
    x1 = x0 + (x1 - x0) * part; y1 = y0 + (y1 - y0) * part;
    const head = spin < 1 && upto - j < 3;
    bline(p, x0, y0, x1, y1, head ? WHITE : C[2], (head ? 0.95 : 0.7) * fade);
    // 이슬: 교차점의 금 방울 (반짝임)
    if (t > 0.6 && rand(j, 23) < 0.28) {
      const tw = 0.5 + 0.5 * Math.sin(t * 14 + j);
      p.blend(x0, y0, C[3], (0.5 + 0.5 * tw) * fade);
      if (tw > 0.8) { p.blend(x0 + 1, y0, C[3], 0.5 * fade); p.blend(x0 - 1, y0, C[3], 0.5 * fade); p.blend(x0, y0 + 1, C[3], 0.5 * fade); p.blend(x0, y0 - 1, C[3], 0.5 * fade); }
    }
  }
  // 가운데 매듭
  p.disc(0, 0, 2.2 * grow, C[3], 0.9 * fade);
  p.blend(0, 0, WHITE, fade);
}
