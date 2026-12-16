// 무명객 버스트 '폭풍의 눈': 위에서 본 폭풍(반복). 가운데는 고요한 눈(비어 있다), 그 둘레에 밝은 눈벽,
// 바깥으로 세 갈래 구름 띠가 감겨 돈다. 구름은 어두운 청록에서 옥빛·흰빛으로 층이 지고 전부 진짜 알파라 아래의 전장이 비친다.
// 한 바퀴의 3분의 1을 돌면 처음과 같아지므로(세 갈래 대칭) 이음매 없이 반복된다. 띠 사이에 휩쓸리는 흰 바람 줄.
import { fit, WHITE, clamp, Rng, TAU } from "../../core/index.js";

export const meta = {
  name: "DSRL mumyeong storm eye", desc: "A storm seen from above, looping: a calm empty eye, a bright eye wall, three spiral cloud bands winding round it in translucent layers from dark teal to jade to white, thin wind streaks swept along between them.",
  tags: ["dsrl", "wind", "storm", "loop"],
  size: [320, 320], origin: [160, 160], duration: 1.2, loop: true, fps: 15, bg: "dark",
  options: { palette: ["#0c2630", "#1c5560", "#4aa69c", "#aaeed8", "#f4fff9"], seed: 31, eye: 30 },
};

export function draw(p, t, o) {
  const C = fit(o.palette, 5), rot = (t / meta.duration) * TAU / 3, E = o.eye, RM = 159;
  p.each(-160, -160, 160, 160, (x, y, sx, sy) => {
    const r = Math.hypot(x, y);
    if (r < E - 5 || r > RM) return;
    const th = Math.atan2(y, x) - rot;
    const lg = Math.log(r / E);
    // 세 갈래 나선 + 가는 결 (모두 3의 배수로 돌아 반복이 맞는다)
    const sp = 3 * th + 6.2 * lg;
    let v = 0.5 + 0.5 * Math.sin(sp);
    v = v * v * (3 - 2 * v);
    v += 0.2 * Math.sin(sp * 3 + r * 0.3) + 0.13 * Math.sin(6 * th - r * 0.42 + 1.3) + 0.08 * Math.sin(9 * th + 14 * lg);
    const wall = Math.exp(-(((r - E - 3) / 6) ** 2));          // 눈벽
    const fade = clamp((RM - r) / 105) ** 0.8;                  // 바깥으로 옅어진다
    const inner = clamp((r - (E - 5)) / 6);
    const I = (v * 0.82 + wall * 0.7) * (0.35 + 0.65 * fade) * inner + wall * 0.15;
    if (I < 0.2 || fade <= 0) return;
    if (I > 1.12) p.blendPx(sx, sy, WHITE, 0.8 * fade);
    else if (I > 0.9) p.blendPx(sx, sy, C[4], 0.66 * fade);
    else if (I > 0.7) p.blendPx(sx, sy, C[3], 0.5 * fade);
    else if (I > 0.5) p.blendPx(sx, sy, C[2], 0.4 * fade);
    else if (I > 0.34) p.blendPx(sx, sy, C[1], 0.36 * fade);
    else p.blendPx(sx, sy, C[0], 0.3 * fade);
  });
  // 휩쓸리는 바람 줄: 세 갈래 대칭으로 놓고, 한 번 반복하는 동안 3분의 1(안쪽은 3분의 2) 바퀴를 돈다
  const R = new Rng(o.seed);
  for (let i = 0; i < 16; i++) {
    const r0 = R.range(E + 8, RM - 26), a0 = R.range(0, TAU / 3), len = R.range(0.22, 0.5), fast = r0 < E + 30 ? 2 : 1;
    for (let m = 0; m < 3; m++) {
      const head = a0 + m * TAU / 3 + rot * fast;
      const n = Math.ceil(len * r0);
      for (let j = 0; j <= n; j++) {
        const q = j / n, ang = head - q * len, rr = r0 + q * 3;
        p.blend(Math.cos(ang) * rr, Math.sin(ang) * rr, q < 0.2 ? WHITE : C[4], 0.8 * (1 - q) * clamp((RM - rr) / 70));
      }
    }
  }
}
