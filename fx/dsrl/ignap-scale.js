// 이그나(플레이어) 기본 공격 불꽃 비늘(반복): 오른쪽으로 날아가는 루비빛 용 비늘 한 장.
// 앞이 뾰족한 둥근 비늘(검붉은 바탕 → 진홍 → 밝은 붉은 결)에 금빛 테가 두르고, 가운데 흰빛 광택이 스친다.
// 뒤로는 비늘에서 타오르는 불꽃 꼬리(흰 → 노랑 → 주황 → 붉은 끝)가 너울대고 불티가 떨어진다.
import { fit, WHITE, clamp, hex, mix, tileNoise } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL igna flame scale", desc: "A ruby dragon scale flying right, looping: a pointed rounded scale (dark red base, crimson body, bright ridges) with a gold rim and a white sheen sliding over it, a flickering flame tail streaming behind and embers dropping off.",
  tags: ["dsrl", "fire", "dragon", "scale", "projectile", "loop"],
  size: [60, 32], density: 2, origin: [40, 16], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#2a0606", "#8a1020", "#e0283a", "#ff7a2e", "#ffc44a", "#fff4b0"], gold: "#ffd870" },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), ph = t / meta.duration, G = hex(o.gold);
  // 불꽃 꼬리: 비늘 뒤(-x)로 늘어지는 불길. 흐르는 잡음으로 너울댄다 (한 바퀴에 정확히 4칸 흘러 이음매 없음)
  p.each(-20, -6, -1, 6, (x, y, sx, sy) => {
    const u = clamp((-x - 1) / 18);                            // 0 비늘 뒤 → 1 꼬리 끝
    const n = tileNoise(-x * 0.35 + ph * 4, y * 0.4 + 7, 4, 0, 3);
    const w = (4.2 - 3.4 * u) + n * 1.2 * u;
    const d = Math.abs(y + n * 1.4 * u) / Math.max(w, 0.3);
    if (d > 1) return;
    const heat = (1 - u) * (1 - d * 0.7) + n * 0.1;
    const c = heat > 0.72 ? C[5] : heat > 0.5 ? C[4] : heat > 0.28 ? C[3] : C[2];
    p.blendPx(sx, sy, c, (heat > 0.28 ? 0.92 : 0.55) * (1 - u * 0.35));
  });
  // 비늘: 앞(+x)이 뾰족한 방패꼴. 가운데 결(세로 줄)이 진다
  p.each(-4, -6, 9, 6, (x, y, sx, sy) => {
    const u = (x + 4) / 12;                                     // 0 뒤 → 1 앞끝
    if (u < 0 || u > 1) return;
    const half = 5.2 * Math.sqrt(Math.max(0, 1 - Math.pow((u - 0.35) / 0.65, 2))) * (u < 0.35 ? 0.85 + 0.15 * u / 0.35 : 1);
    const ay = Math.abs(y + 0.5);
    if (ay > half) return;
    const q = ay / Math.max(half, 0.3);
    let c = q > 0.78 ? G : u < 0.2 ? C[1] : q < 0.3 ? C[3] : C[2];
    // 결: 앞을 향한 갈매기 줄무늬
    if (q <= 0.78 && ((x - ay * 0.8 + 40) % 4) < 1) c = mix(c, C[1], 0.6);
    // 흰 광택이 앞뒤로 스친다
    const sh = 0.5 + 0.45 * Math.sin(ph * Math.PI * 2);
    if (q < 0.55 && Math.abs(u - sh) < 0.12 && y < 0.5) c = WHITE;
    p.blendPx(sx, sy, c, 1);
  });
  p.glow(2, 0, 9, C[3], 0.35);
  // 불티
  for (let i = 0; i < 4; i++) {
    const u = (ph * 2 + i * 0.27) % 1, x = -6 - 14 * u, y = (i % 2 ? 1 : -1) * (2 + 3 * u) + Math.sin(i * 3 + u * 6);
    p.blend(x, y, u < 0.4 ? C[5] : C[4], 0.95 * (1 - u));
  }
}
