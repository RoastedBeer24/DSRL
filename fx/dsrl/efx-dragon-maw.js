// 용암 용의 둥지 이그나 '화염 숨결': 숨을 내뿜는 동안 입가에서 불길이 일렁이며 아래쪽 부채꼴로 넘실거리고
// 불티가 튄다. 반복 시트(게임이 숨결 시간만큼 재생하고 보스를 따라간다). 0.5초 한 바퀴.
// 불길은 진짜 알파 혀(흰 심지 → 노랑 → 주황 → 붉은 끝), 이음매 없이 돈다.
import { fit, WHITE, clamp, rand } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL dragon maw", desc: "Fire roaring at a dragon's mouth while she breathes: flame tongues lapping in a downward fan around a white-hot core, sparks spitting out. Seamless loop.",
  tags: ["dsrl", "dragon", "fire", "loop"],
  size: [112, 112], density: 2, origin: [56, 36], duration: 0.5, loop: true, fps: 30, bg: "dark",
  options: { palette: ["#3a0a08", "#c83010", "#ff7a2e", "#ffc44a", "#fff4b0"], seed: 1 },
};

const TAU = Math.PI * 2;

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), D = meta.duration, ph = t / D;
  // 불의 혀: 아래쪽 반원 둘레에 일곱 개, 길이가 이음매 없이 일렁인다
  for (let i = 0; i < 7; i++) {
    const a = Math.PI / 2 + (i - 3) * 0.32, L = 13 + 6 * Math.sin(TAU * (ph * (i % 2 ? 2 : 1) + i * 0.37)) + (i === 3 ? 8 : 0);
    const ca = Math.cos(a), sa = Math.sin(a), nx = -sa, ny = ca;
    for (let j = 0; j <= L; j += 0.5) {
      const q = j / L, w = 2.6 * Math.sin(Math.PI * Math.min(1, q * 1.2 + 0.15)) * (1 - q * 0.4);
      const curl = Math.sin(TAU * ph * 2 + q * 5 + i) * 1.4 * q;
      for (let v = -w; v <= w; v += 0.5) {
        const e = Math.abs(v) / Math.max(w, 0.3), heat = (1 - q) * (1 - e * 0.6);
        const c = heat > 0.7 ? C[4] : heat > 0.48 ? C[3] : heat > 0.25 ? C[2] : C[1];
        p.blend(ca * j + nx * (v + curl), 2 + sa * j + ny * (v + curl), c, (heat > 0.25 ? 0.85 : 0.6) * (1 - q * 0.5));
      }
    }
  }
  // 입가의 뜨거운 심지
  p.disc(0, 2, 4.5, C[3], 0.9);
  p.disc(0, 2, 2.8, WHITE, 0.95);
  p.glow(0, 6, 22, C[2], 0.55);
  // 불티: 이음매 없이 돈다 (주기마다 같은 자리)
  for (let i = 0; i < 8; i++) {
    const u = (ph + rand(i, 11)) % 1, a = Math.PI / 2 + (rand(i, 3) - 0.5) * 2.2, sp = 22 + 14 * rand(i, 5);
    const x = Math.cos(a) * sp * u, y = 2 + Math.sin(a) * sp * u;
    p.blend(x, y, u < 0.3 ? WHITE : C[3], 1 - u);
    p.light(x, y, C[2], 0.2 * (1 - u));
  }
}
