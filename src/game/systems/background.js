// 세계별 배경: 코드로 그린 구름 두 겹과 흩날리는 입자. 세계 파일의 bg 색 네 가지를 쓴다.
import { mulberry32, TAU } from '../../engine/util.js';
import { canvas } from '../../engine/pixel.js';
import { W, H } from '../config.js';

export function createBackground(world, seed = 1) {
  const r = mulberry32(seed * 31 + world.id.length * 977 + 5), [c0, c1, c2, c3] = world.bg;
  const layer = (fn) => { const c = canvas(W, H); fn(c.getContext('2d')); return c; };
  // 위아래가 이어지도록 세 번 찍는다
  const ell = (x, cx, cy, rx, ry) => {
    for (const oy of [-H, 0, H])
      for (let j = Math.floor(cy - ry); j <= cy + ry; j++) {
        const v = (j + 0.5 - cy) / ry, hw = Math.floor(rx * Math.sqrt(Math.max(0, 1 - v * v)));
        if (hw > 0) x.fillRect(Math.round(cx - hw), j + oy, hw * 2, 1);
      }
  };
  const clouds = (x, n, rx, ry, sx, sy) => { for (let i = 0; i < n; i++) { const cx = r() * W, cy = r() * H; for (let k = 0; k < 4; k++) ell(x, cx + (r() - 0.5) * sx, cy + (r() - 0.5) * sy, rx[0] + r() * rx[1], ry[0] + r() * ry[1]); } };
  const far = layer((x) => {
    x.fillStyle = c1; clouds(x, 7, [18, 26], [5, 6], 60, 14);
    x.fillStyle = c2; for (let i = 0; i < 40; i++) x.fillRect(Math.floor(r() * W), Math.floor(r() * H), 1, 1);
  });
  const near = layer((x) => { x.fillStyle = c2; clouds(x, 5, [12, 22], [3, 5], 50, 10); });
  const motes = Array.from({ length: 16 }, () => ({ x: r() * W, y: r() * H, sp: 30 + r() * 50, w: r() * TAU, s: r() < 0.3 ? 2 : 1 }));
  return {
    draw(ctx, t) {
      ctx.fillStyle = c0;
      ctx.fillRect(0, 0, W, H);
      for (const [img, sp] of [[far, 10], [near, 26]]) {
        const y = Math.floor((t * sp) % H);
        ctx.drawImage(img, 0, y); ctx.drawImage(img, 0, y - H);
      }
      ctx.fillStyle = c3;
      ctx.globalAlpha = 0.55;
      for (const m of motes) ctx.fillRect(Math.floor((m.x + Math.sin(t * 1.3 + m.w) * 8 + W) % W), Math.floor((m.y + t * m.sp) % H), m.s, m.s);
      ctx.globalAlpha = 1;
    },
  };
}
