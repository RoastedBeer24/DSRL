// 셀레스 버스트 '빛의 일섬': 화면 폭에 가까운 큰 초승달 검기. 볼록한 쪽(위)이 앞이고 위로 날아간다. 2배 밀도.
// 얇은 흰 날 뒤로 금빛 결이 날을 따라 흐르고, 안쪽 끝자락이 빛 깃털로 풀린다. 날 앞에는 옅은 압력파, 날 위에는 반짝임.
// 판정(celes.gd _slash)은 꼭대기에서 18 아래를 기준으로 반지름 150 의 호를 쓴다. 모양을 바꿔도 이 호는 그대로 둔다.
import { fit, WHITE, clamp, mix, rand, TAU } from "../../core/index.js";
export const meta = {
  name: "DSRL celes burst crescent", desc: "A huge crescent sword wave: razor white edge, gold light combed along the blade, trailing edge unravelling into feathers of light.",
  tags: ["dsrl", "projectile", "loop"], size: [472, 192], origin: [236, 52], duration: 0.4, loop: true, fps: 20, bg: "dark", density: 2,
  options: { palette: ["#3a3f86", "#c48a2c", "#ffd878", "#fff3c4", "#ffffff"] },
};
const R = 150, SP = 0.84, CY = -18 + R;
const h2 = (i, j, s) => { const v = Math.sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return v - Math.floor(v); };
const nz = (gx, gy, n, s) => {
  const i = Math.floor(gx), j = Math.floor(gy), u = gx - i, v = gy - j, su = u * u * (3 - 2 * u), sv = v * v * (3 - 2 * v), h = (a, b) => h2(((a % n) + n) % n, b, s);
  return (h(i, j) * (1 - su) + h(i + 1, j) * su) * (1 - sv) + (h(i, j + 1) * (1 - su) + h(i + 1, j + 1) * su) * sv;
};
export function draw(p, t, o) {
  const C = fit(o.palette, 5), k = t / meta.duration;
  p.each(-236, -52, 236, 140, (px, py, sx, sy) => {
    const x = px / 2, y = py / 2, d = Math.hypot(x, y - CY), th = Math.atan2(x, CY - y);
    if (Math.abs(th) > SP + 0.06) return;
    const u = clamp((th + SP) / (2 * SP)), end = Math.sin(Math.PI * u), dep = R - d;   // dep: 날에서 안쪽으로 들어온 깊이
    if (dep < 0) { const w = 5 * end; if (dep > -w && end > 0.05) p.blendPx(sx, sy, C[2], 0.28 * end * (1 + dep / w) ** 2); return; }
    // 결: 날을 따라 한쪽으로 흐르는 가는 빛줄기 (깊을수록 옅다). 안쪽 끝자락은 깃털처럼 들쭉날쭉하다
    const a0 = u * 7, st = nz(a0 - k * 7, dep / 1.5, 7, 1) * 0.6 + nz(a0 * 3 - k * 21, dep / 1.1 + 9, 21, 2) * 0.4;
    const w = (1 + 25 * end ** 0.8) * (0.74 + 0.36 * nz(a0 * 3 - k * 21 - dep * 0.05, 3, 21, 4));
    if (dep > w || end < 0.015) return;
    const q = dep / w, I = (1 - q) * 0.95 + (st - 0.5) * 0.95 * clamp(dep / 5), edge = 0.6 + 1.5 * end;
    if (dep < edge) { p.blendPx(sx, sy, WHITE, clamp(end * 8)); return; }
    p.blendPx(sx, sy, I > 0.84 ? C[3] : I > 0.56 ? C[2] : I > 0.4 ? mix(C[1], C[2], 0.5) : I > 0.16 ? C[1] : C[0], clamp((1 - q) * 2.6) * clamp(0.45 + I * 0.8) * clamp(end * 5));
  });
  // 뒤로 흩어지는 빛 깃털과 날 위의 반짝임
  for (let i = 0; i < 26; i++) {
    const u = (k + rand(i, 1)) % 1, th = (rand(i, 2) - 0.5) * 2 * SP * 0.92, end = Math.cos(th / SP * Math.PI / 2), r = R - 18 * end - u * 30, x = Math.sin(th) * r * 2, y = (CY - Math.cos(th) * r) * 2, L = 7 * (1 - u) + 2;
    if (y > 136) continue;
    p.line(x, y, x - Math.sin(th) * L, y + Math.cos(th) * L, i % 3 ? C[2] : C[3], (1 - u) * 0.85);
  }
  for (let i = 0; i < 7; i++) {
    const th = (i / 6 - 0.5) * 2 * SP * 0.8, tw = Math.max(0, Math.sin(TAU * (k + rand(i, 5)))), x = Math.sin(th) * (R - 2) * 2, y = (CY - Math.cos(th) * (R - 2)) * 2, L = Math.round(11 * tw);
    for (let j = -L; j <= L; j++) { const a = 1 - Math.abs(j) / (L + 1); p.blend(x + j, y, WHITE, a); p.blend(x, y + j * 0.8, WHITE, a); }
  }
}
