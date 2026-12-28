// 다각형까지의 거리(안쪽이 양수). 그림을 2배 밀도 화소로 매끈하게 채우고 테두리를 두를 때 쓴다.
export const sdf = (pts) => (x, y) => {
  let d = Infinity, ins = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [ax, ay] = pts[j], [bx, by] = pts[i], ex = bx - ax, ey = by - ay;
    const u = Math.max(0, Math.min(1, ((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey || 1e-9)));
    d = Math.min(d, Math.hypot(ax + ex * u - x, ay + ey * u - y));
    if ((ay > y) !== (by > y) && x < ((bx - ax) * (y - ay)) / (by - ay) + ax) ins = !ins;
  }
  return ins ? d : -d;
};
// 다각형을 칠한다. fn(깊이, x, y) → 색 (또는 [색, 알파]). 가장자리 반 화소는 부드럽게
export const fillPoly = (p, pts, fn) => {
  const f = sdf(pts), xs = pts.map((q) => q[0]), ys = pts.map((q) => q[1]);
  p.each(Math.min(...xs) - 1, Math.min(...ys) - 1, Math.max(...xs) + 1, Math.max(...ys) + 1, (x, y, sx, sy) => {
    const d = f(x, y), a = Math.min(1, d + 0.6);
    if (a <= 0) return;
    const r = fn(d, x, y); if (!r) return;
    const [c, k] = Array.isArray(r) && Array.isArray(r[0]) || (Array.isArray(r) && r.length === 2) ? r : [r, 1];
    p.blendPx(sx, sy, c, a * k);
  });
};
