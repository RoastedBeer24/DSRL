// 적 탄: 이동, 휘기·가속, 피격과 스침 판정.
import { drawRot, drawCentered } from '../../engine/pixel.js';
import { W, H, GRAZE_RADIUS, GAUGE, SCORE } from '../config.js';

export function updateBullets(g, dt) {
  const p = g.p;
  for (const b of g.bul) {
    if (b.dead) continue;
    b.t += dt;
    if (b.av) { b.ang += b.av * dt; b.av *= 1 - 0.5 * dt; }
    if (b.acc) b.sp = Math.min(b.max, b.sp * (1 + b.acc * dt));
    b.x += Math.cos(b.ang) * b.sp * dt; b.y += Math.sin(b.ang) * b.sp * dt;
    if (b.x < -18 || b.x > W + 18 || b.y < -18 || b.y > H + 18) { b.dead = true; continue; }
    if (p.dead) continue;
    const d = Math.hypot(b.x - p.x, b.y - p.y);
    if (d < b.b.r + p.hitR) { if (p.inv <= 0 && !g.god) { b.dead = true; g.hitPlayer(); } }
    else if (d < GRAZE_RADIUS && !b.grazed) { b.grazed = true; g.score += SCORE.graze; g.gain(GAUGE.perGraze); g.events.emit('graze', b); }
  }
}

export function drawBullets(g) {
  for (const b of g.bul) {
    if (b.b.rot) drawRot(g.ctx, b.b.rot, b.ang, b.x, b.y);
    else drawCentered(g.ctx, b.b.img, b.x, b.y);
  }
}
