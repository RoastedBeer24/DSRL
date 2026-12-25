// 노엘 버스트 A '빗자루 대소동'(반복): 빗자루를 탄 노엘의 그림자 모습이 오른쪽으로 쏜살같이 날아간다.
// 나무 자루와 짚 솔, 그 위에 걸터앉은 망토 차림의 마녀(뾰족 모자, 고양이 귀, 펄럭이는 망토 자락)는 짙은 보라 실루엣에
// 밝은 테를 둘렀고, 솔 뒤로 금빛·하늘빛 별가루와 바람 줄기가 길게 흩날린다. 반복.
import { fit, WHITE, cycle, hex } from "../../core/index.js";
import { hd } from "./lib/hd.js";

const inPoly = (pts, x, y) => { let c = false; for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) { const [xi, yi] = pts[i], [xj, yj] = pts[j]; if ((yi > y) !== (yj > y) && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) c = !c; } return c; };

export const meta = {
  name: "DSRL noel broom ride", desc: "A witch riding a broom dashes right: a violet silhouette with a pointed hat, cat ears and a fluttering cape, a wooden handle and straw brush, stardust and wind streaks streaming behind. Loop.",
  tags: ["dsrl", "arcane", "loop"],
  size: [200, 88], density: 2, origin: [124, 48], duration: 0.4, loop: true, fps: 20, bg: "dark",
  options: { palette: ["#1a1030", "#3a2a6a", "#8a7aff", "#c8b8ff", "#ffc83a", "#7ae0ff"] },
};

export function draw(p, t, o) {
  p = hd(p);
  const C = fit(o.palette, 6), k = t / meta.duration, ph = k * Math.PI * 2, bob = Math.sin(ph) * 0.8;
  const WOOD = hex("#8a5a2a"), WOOD2 = hex("#c08a4a"), STRAW = hex("#e8c060"), STRAW2 = hex("#a07a30");
  // 바람 줄기와 별가루 (뒤)
  cycle(t, meta.duration, 7, 2, 0.4, (age, L, r) => {
    const u = age / L, y = r.range(-10, 10), x0 = -14 - u * 30, len = 8 + r.range(0, 8);
    for (let j = 0; j < len; j += 0.5) p.blend(x0 - j, y, C[3], 0.45 * (1 - u) * (1 - j / len));
  });
  cycle(t, meta.duration, 16, 5, 0.4, (age, L, r) => {
    const u = age / L, x = -14 - u * 28 + r.range(-2, 2), y = 4 + r.range(-6, 6) + u * r.range(-4, 4);
    const c = r.next() < 0.5 ? C[4] : C[5];
    p.blend(x, y, u < 0.3 ? WHITE : c, 1 - u);
    if (r.next() < 0.4) { p.blend(x + 1, y, c, 0.5 * (1 - u)); p.blend(x - 1, y, c, 0.5 * (1 - u)); p.blend(x, y - 1, c, 0.5 * (1 - u)); p.blend(x, y + 1, c, 0.5 * (1 - u)); }
  });
  const by = 4 + bob;
  // 짚 솔
  p.each(-16, by - 6, -5, by + 6, (x, y, sx, sy) => {
    const u = (-5 - x) / 11, half = 1.4 + 4 * u, yy = y - by + Math.sin(ph * 2 + x) * 0.4 * u;
    if (Math.abs(yy) > half) return;
    p.blendPx(sx, sy, (Math.floor(yy * 1.5 + x) & 1) ? STRAW : STRAW2, 1);
  });
  p.blend(-5, by - 1, C[1], 1); p.blend(-5, by, C[1], 1); p.blend(-5, by + 1, C[1], 1);
  // 자루
  for (let x = -5; x <= 18; x += 0.5) { p.blend(x, by - 0.5, WOOD2, 1); p.blend(x, by + 0.5, WOOD, 1); }
  // 망토 자락: 뒤로 펄럭인다
  const cape = [[-1, by - 10], [2, by - 2], [-4, by + 1 + Math.sin(ph) * 1.5], [-10, by - 3 + Math.sin(ph + 1) * 2], [-13, by - 7 + Math.sin(ph + 2) * 2.5], [-6, by - 9]];
  // 몸: 걸터앉은 실루엣 (자루 위), 모자는 뒤로 젖혀진 뾰족 모자
  const body = [[0, by - 1], [7, by - 1], [6, by - 7], [4, by - 11], [0, by - 11], [-1, by - 6]];
  const head = (x, y) => Math.hypot(x - 3, y - (by - 14)) <= 3.2;
  const hat = [[-1, by - 15], [8, by - 15.5], [3, by - 17], [-6 + Math.sin(ph) * 0.8, by - 21]];
  const ear = (x, y) => (Math.abs(x - 5.5) < 1 && y > by - 18 && y < by - 15.5);
  const leg = [[5, by], [9, by], [11, by + 4], [9, by + 5]];
  p.each(-16, by - 24, 14, by + 8, (x, y, sx, sy) => {
    const inCape = inPoly(cape, x, y), inBody = inPoly(body, x, y) || inPoly(leg, x, y), inHead = head(x, y), inHat = inPoly(hat, x, y), inEar = ear(x, y);
    if (!(inCape || inBody || inHead || inHat || inEar)) return;
    // 테두리: 이웃이 비었으면 밝은 테
    const filled = (xx, yy) => inPoly(cape, xx, yy) || inPoly(body, xx, yy) || inPoly(leg, xx, yy) || head(xx, yy) || inPoly(hat, xx, yy) || ear(xx, yy);
    const edge = !filled(x - 1, y) || !filled(x, y - 1);
    const edge2 = !filled(x + 1, y) || !filled(x, y + 1);
    let c = inHat ? C[1] : inCape ? C[0] : C[1];
    if (inHead && !inHat) c = hex("#f0d0c0");
    if (edge) c = C[3]; else if (edge2) c = C[2];
    p.blendPx(sx, sy, c, 1);
  });
  // 모자 띠, 눈
  for (let x = 0; x <= 7; x++) p.blend(x, by - 15.2 + x * -0.05, C[5], 1);
  p.blend(5, by - 14, hex("#3ad0e0"), 1);
}
