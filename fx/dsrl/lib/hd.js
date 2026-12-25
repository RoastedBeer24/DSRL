// 2배 밀도로 그리기: 화면 크기(1배) 좌표로 짠 이펙트를 고치지 않고 두 배로 곱게 굽는다.
// 쓰는 법: meta 의 size·origin 을 두 배로 적고 density: 2 를 넣은 뒤, draw 첫 줄에서 p = hd(p).
// - 면(each·disc·shade…)은 화소마다 다시 계산되어 가장자리가 두 배로 매끈해진다.
// - 점은 부드러운 작은 점으로, 1픽셀 선은 가는 빛줄기로, 망점(순서 디더)은 진짜 투명도로 바뀐다.
import { Painter, clamp } from "../../../core/index.js";
const S = 2;
class HD extends Painter {
  // tx·ty(원점)는 이미 두 배로 적은 meta.origin 에서 온다
  toX(x, y) { return super.toX(x * S, y * S); }
  toY(x, y) { return super.toY(x * S, y * S); }
  fromX(sx, sy) { return super.fromX(sx, sy) / S; }
  fromY(sx, sy) { return super.fromY(sx, sy) / S; }
  cellX(x, y) { return Math.floor(this.toX(x, y)); }
  cellY(x, y) { return Math.floor(this.toY(x, y)); }
  // 망점으로 흐리던 것은 진짜 투명도가 되면 어두워 보여 조금 진하게
  put(sx, sy, c, a = 1) { this.blendPx(sx, sy, c, a < 1 ? Math.max(0, a) ** 0.7 : 1); }
  _spot(x, y, fn) {
    // 정수 자리의 점은 칸 하나(2×2)를 꽉 채운다 (이어 찍어 면을 만드는 경우). 그 밖에는 자리를 살린 부드러운 점
    const whole = (v) => Math.abs(v - Math.round(v)) < 1e-6;
    if (whole(x) && whole(y)) {
      const X = Math.floor(this.toX(x + 0.5, y + 0.5) - S / 2 + 1e-6), Y = Math.floor(this.toY(x + 0.5, y + 0.5) - S / 2 + 1e-6);
      for (let j = 0; j < S; j++) for (let i = 0; i < S; i++) fn(X + i, Y + j, 1);
      return;
    }
    const cx = this.toX(x, y), cy = this.toY(x, y), r = 1.15;
    for (let sy = Math.floor(cy - 2); sy <= cy + 2; sy++) for (let sx = Math.floor(cx - 2); sx <= cx + 2; sx++) {
      const k = clamp(r + 0.5 - Math.hypot(sx + 0.5 - cx, sy + 0.5 - cy));
      if (k > 0) fn(sx, sy, k);
    }
  }
  blend(x, y, c, a) { this._spot(x, y, (sx, sy, k) => this.blendPx(sx, sy, c, a * k)); }
  px(x, y, c) { this.blend(x, y, c, 1); }
  dot(x, y, c, a = 1) { if (a > 0) this._spot(x, y, (sx, sy, k) => this.blendPx(sx, sy, c, Math.min(1, a) ** 0.7 * k)); }
  light(x, y, c, k = 1) { this._spot(x, y, (sx, sy, q) => this.add(sx, sy, c, k * q)); }
  line(x0, y0, x1, y1, c, a = 1) {
    const dx = x1 - x0, dy = y1 - y0, L2 = dx * dx + dy * dy || 1e-9, fc = typeof c === "function", fa = typeof a === "function";
    this.each(Math.min(x0, x1) - 1, Math.min(y0, y1) - 1, Math.max(x0, x1) + 1, Math.max(y0, y1) + 1, (x, y, sx, sy) => {
      const u = clamp(((x - x0) * dx + (y - y0) * dy) / L2), d = Math.hypot(x0 + dx * u - x, y0 + dy * u - y) * S;
      const k = clamp(1.35 - d);
      if (k > 0) this.blendPx(sx, sy, fc ? c(u) : c, Math.min(1, Math.max(0, fa ? a(u) : a)) ** 0.7 * k);
    });
  }
  rect(x, y, w, h, c, a = 1) {
    this.each(x, y, x + w, y + h, (lx, ly, sx, sy) => { if (lx >= x && ly >= y && lx < x + w && ly < y + h) this.blendPx(sx, sy, c, a); });
  }
  glow(x, y, r, c, k = 0.5) { super.glow(x, y, r * S, c, k); }
  glowLine(x0, y0, x1, y1, r, c, k = 0.5) { super.glowLine(x0, y0, x1, y1, r * S, c, k); }
  glowRing(x, y, R, r, c, k = 0.5) { super.glowRing(x, y, R * S, r * S, c, k); }
}
export const hd = (p) => {
  if (p instanceof HD) return p;
  const q = new HD(p.frame);
  q.tx = p.tx; q.ty = p.ty; q.fx = p.fx; q.cs = p.cs; q.sn = p.sn; q.fade = p.fade; q.lightK = p.lightK;
  return q;
};
