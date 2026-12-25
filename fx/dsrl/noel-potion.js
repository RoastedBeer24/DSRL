// 노엘이 던지는 물약병(반복): 둥근 바닥의 유리 플라스크가 빙글 돌며 날아간다. 코르크 마개, 유리 테(밝은 하늘빛 흰색),
// 안의 물약은 팔레트 색으로 출렁이며(돌아도 물약 면은 아래로), 유리에 흰 반짝임이 맺힌다. 물약 색은 변형으로 바꾼다.
import { fit, WHITE, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL noel potion", desc: "A round potion flask tumbling: a cork, a bright glass rim, coloured potion sloshing inside with a level surface, a white glint on the glass. Seamless loop.",
  tags: ["dsrl", "arcane", "loop", "projectile"],
  size: [44, 44], density: 2, origin: [22, 22], duration: 0.5, loop: true, fps: 20, bg: "dark",
  // 물약 어두움 → 밝음 (기본: 분홍 물약), 유리 테, 코르크
  options: { palette: ["#5a0a3a", "#c02a8a", "#ff6ac8", "#ffc0ec"], glass: "#d8f0ff", cork: "#a06a3a" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration, rot = k * Math.PI * 2;
  const G = hex(o.glass), K = hex(o.cork), K2 = hex("#d09a5a");
  const ca = Math.cos(rot), sa = Math.sin(rot);
  // 병의 자기 좌표: 몸통 원(0, 1.5) 반지름 4.6, 목(-1.4~1.4, -6~-3), 마개(-1.6~1.6, -8~-6)
  const level = Math.sin(rot * 2) * 0.7;
  p.each(-10, -10, 10, 10, (x, y, sx, sy) => {
    const lx = ca * x + sa * y, ly = -sa * x + ca * y;        // 세상 → 병
    const body = Math.hypot(lx, ly - 1.5);
    const inBody = body <= 4.6, inNeck = Math.abs(lx) <= 1.5 && ly >= -6.2 && ly <= -2.5, inCork = Math.abs(lx) <= 1.7 && ly >= -8.4 && ly < -6.2;
    if (inCork) { p.blendPx(sx, sy, ly < -7.6 ? K2 : K, 1); return; }
    if (!inBody && !inNeck) return;
    const rim = inBody ? body > 3.7 && !(inNeck && ly < -2.5) : Math.abs(lx) > 0.6;
    if (rim) { p.blendPx(sx, sy, G, 1); return; }
    // 물약: 세상 기준 아래쪽이 찬다 (수면은 level 근처)
    if (y > level - 0.5 + (inNeck ? 99 : 0)) {
      const depth = y - level;
      p.blendPx(sx, sy, depth < 1 ? C[3] : depth < 2.5 ? C[2] : C[1], 1);
    } else p.blendPx(sx, sy, C[0], 0.55);
  });
  // 반짝임: 병의 왼쪽 위 (병과 함께 돈다)
  const gx = ca * -2 - sa * -0.5, gy = sa * -2 + ca * -0.5;
  p.blend(gx, gy, WHITE, 1); p.blend(gx + ca, gy + sa, WHITE, 0.6);
}
