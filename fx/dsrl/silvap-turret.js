// 실바(플레이어) 덩굴 포탑의 머리(반복): 오른쪽을 겨누는 꽃봉오리. 통통한 분홍 봉오리를 뾰족한 연두 꽃받침
// 넷(위아래 큰 둘, 안쪽 작은 둘)이 뒤에서 감싸고, 숨 쉬듯 벌어졌다 오므라든다. 봉오리 끝이 벌어지며 호박빛이
// 맥박친다(쏘는 입). 덩굴 줄기는 게임이 코드로 그린다(봉오리 뒤쪽 -x 에서 이어진다).
import { fit, WHITE, clamp } from "../../core/index.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL silva vine bud", desc: "A vine turret head aiming right, looping: a plump pink bud held by four pointed green sepals that breathe open and shut, an amber glow pulsing at the tip.",
  tags: ["dsrl", "forest", "plant", "turret", "loop"],
  size: [60, 56], density: 2, origin: [26, 28], duration: 0.8, loop: true, fps: 15, bg: "dark",
  options: { palette: ["#5a1838", "#c04a80", "#ff8ac0", "#ffd0e6", "#ffffff"], leaf: ["#16361a", "#2f6e22", "#5aa83a", "#a8e070"], glow: ["#c86a10", "#ffb040", "#ffe8a0"] },
};

// 뾰족한 잎: 밑 (bx,by) 에서 각 a 로 길이 L, 폭 W. 잎맥이 밝다
function leaf(p, bx, by, a, L, W, Lc, bend) {
  p.each(bx - L - 2, by - L - 2, bx + L + 2, by + L + 2, (x, y, sx, sy) => {
    const dx = x + 0.5 - bx, dy = y + 0.5 - by;
    let u = (dx * Math.cos(a) + dy * Math.sin(a)) / L;
    if (u < 0 || u > 1) return;
    const v = (-dx * Math.sin(a) + dy * Math.cos(a)) - bend * u * u * L;
    const half = W * Math.sin(Math.PI * Math.pow(u, 0.55)) * (1 - u * 0.25);
    if (Math.abs(v) > half) return;
    const q = Math.abs(v) / half;
    p.blendPx(sx, sy, q > 0.75 ? Lc[0] : q < 0.2 ? Lc[3] : v < 0 ? Lc[2] : Lc[1], 1);
  });
}

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 5), L = fit(o.leaf, 4), G = fit(o.glow, 3), ph = (t / meta.duration) * Math.PI * 2;
  const br = 0.5 + 0.5 * Math.sin(ph);          // 0 오므림 → 1 벌어짐
  // 안쪽 작은 꽃받침 둘 (봉오리 뒤)
  for (const s of [-1, 1]) leaf(p, -5, s * 0.5, s * (0.95 + 0.3 * br), 7, 2.2, L, -s * 0.25);
  // 봉오리: 통통한 달걀꼴 (뒤 -5 → 앞 +7)
  p.each(-6, -7, 9, 7, (x, y, sx, sy) => {
    const u = (x + 0.5 + 5) / 12.5;
    if (u < 0 || u > 1) return;
    const half = 5.6 * Math.sin(Math.PI * Math.pow(u, 0.7)) * (1 + 0.06 * br);
    const ay = Math.abs(y + 0.5);
    if (ay > half) return;
    const q = ay / half;
    const seam = Math.abs(q - 0.45) < 0.1 && u > 0.3 && u < 0.9;   // 겹친 꽃잎 경계
    let c = q > 0.84 ? C[0] : seam ? C[1] : y + 0.5 < -1 ? C[3] : y + 0.5 < 1.5 ? C[2] : C[1];
    if (u > 0.84 && q < 0.45) c = q < 0.2 ? WHITE : G[2];
    p.blendPx(sx, sy, c, 1);
  });
  // 끝의 빛 (쏘는 입)
  p.disc(7.5, 0, 1.4 + 1.6 * br, (d) => (d < 0.4 ? WHITE : d < 0.75 ? G[2] : G[1]), (d) => (1 - d * d) * (0.5 + 0.5 * br));
  // 위아래 큰 꽃받침: 뒤에서 봉오리 옆구리를 감싸고 끝이 앞쪽 바깥으로 벌어진다
  for (const s of [-1, 1]) leaf(p, -6, s * 1.5, s * (0.32 + 0.28 * br), 11, 2.6, L, -s * (0.35 - 0.2 * br));
  // 줄기 목
  for (let x = -13; x <= -5; x++) for (let y = -1; y <= 1; y++) p.blend(x, y + Math.round(Math.sin(ph + x * 0.4) * 0.4), y === -1 ? L[2] : y === 1 ? L[0] : L[1], 1);
}
