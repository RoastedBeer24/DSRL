// 리라(플레이어)의 하트 음표 탄(반복): 머리가 하트인 8분음표 하나. 흰 심지 → 밝은 분홍 → 분홍 몸 → 짙은 테,
// 오른쪽 어깨에서 기둥이 솟고 끝에 깃발이 살랑인다. 한 바퀴(0.5초 = 한 박)에 한 번 두근 부풀고, 둘레에 작은 반짝이가 번갈아 켜진다.
// 탄은 돌리지 않고 똑바로 세워 그린다(음표가 뒤집히지 않게). 꼬리는 게임이 그린다.
import { fit, WHITE, clamp } from "../../core/index.js";
import { heartSdf } from "../pickups/_lib.js";
import { hd } from "./lib/hd.js";

export const meta = {
  name: "DSRL lyra heart note", desc: "An upright eighth note whose head is a heart: white core, bright pink, pink body, deep rim; the stem rises from its right shoulder with a fluttering flag. It throbs once per loop (one beat) and tiny sparkles wink around it.",
  tags: ["dsrl", "projectile", "loop", "music"],
  size: [48, 52], density: 2, origin: [22, 30], duration: 0.5, loop: true, fps: 20, bg: "dark",
  // 테, 몸, 밝은 몸, 반짝이 색
  options: { palette: ["#a8206a", "#ff4a9a", "#ffaad2", "#8af0ff"] },
};

const star4 = (p, x, y, L, c, a) => {
  p.blend(x, y, WHITE, a);
  for (let d = 1; d <= L; d++) { const k = a * (1 - (d - 1) / (L + 0.5)); p.blend(x + d, y, c, k); p.blend(x - d, y, c, k); p.blend(x, y + d, c, k); p.blend(x, y - d, c, k); }
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 4), k = t / meta.duration;
  // 두근: 박자 처음에 빨리 부풀었다 천천히 돌아온다
  const beat = Math.exp(-k * 7) * (k < 0.05 ? k / 0.05 : 1), s = 1 + 0.2 * beat, W = 5.4 * s;
  // 기둥과 깃발 (하트 뒤에 먼저)
  const sx = 4, top = -12, sway = Math.sin(k * Math.PI * 2) * 0.8;
  for (let y = -2; y >= top; y--) p.blend(sx, y, y < top + 2 ? WHITE : C[2], 1);
  for (let y = -2; y >= top + 1; y--) p.blend(sx + 1, y, C[1], 0.55);
  const flag = [[1, 0], [2, 1], [3, 2], [3, 3], [3.5 + sway * 0.5, 4.5], [3 + sway, 6]];
  for (const [fx, fy] of flag) { p.blend(sx + fx, top + fy, C[2], 1); p.blend(sx + fx - 0.6, top + fy + 1, C[1], 0.7); }
  // 하트 머리
  p.each(-8, -8, 8, 8, (x, y, px, py) => {
    const d = heartSdf(x + 0.5, y + 0.5, 0, 0.5, W, W * 0.9);
    if (d > 0.35) return;
    const e = -d;
    let c = e < 0.8 ? C[0] : e < 1.9 ? C[1] : C[2];
    // 왼쪽 위 볼록에 흰 심지
    if (Math.hypot(x + 2.2, y + 0.8) < 1.3 + 0.6 * beat) c = WHITE;
    p.blendPx(px, py, c, d > 0 ? 0.55 : 1);
  });
  // 반짝이 둘: 번갈아 켜진다
  const a1 = clamp(Math.sin(k * Math.PI * 2) * 1.4), a2 = clamp(-Math.sin(k * Math.PI * 2) * 1.4);
  if (a1 > 0.05) star4(p, -7, -6, 2, C[3], a1);
  if (a2 > 0.05) star4(p, 8, 5, 1, C[3], a2);
}
