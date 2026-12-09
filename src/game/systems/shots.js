// 플레이어 탄. 탄의 성질은 필드로 정한다 (Run.addShot 설명 참고). 캐릭터마다 다른 것은 값과 draw뿐이다.
import { clamp, angDiff } from '../../engine/util.js';
import { W, H } from '../config.js';

export function updateShots(g, dt) {
  for (const s of g.shots) {
    if (s.dead) continue;
    s.t += dt;
    if (s.turn) {
      const tgt = g.nearest(s.x, s.y, s.range || 260);
      if (tgt) s.ang += clamp(angDiff(s.ang, Math.atan2(tgt.y - s.y, tgt.x - s.x)), -s.turn * dt, s.turn * dt);
    }
    if (s.life && s.t > s.life) { s.dead = true; continue; }
    s.x += Math.cos(s.ang) * s.sp * dt; s.y += Math.sin(s.ang) * s.sp * dt;
    if (s.x < -24 || s.x > W + 24 || s.y < -24 || s.y > H + 24) { s.dead = true; continue; }
    if (s.trail && (s.trailT = (s.trailT || 0) - dt) <= 0) {
      s.trailT = 0.04; s.trail.unshift({ x: s.x, y: s.y });
      if (s.trail.length > s.trailLen) s.trail.pop();
    }
    if (s.clear) for (const b of g.bul) if (!b.dead && Math.hypot(b.x - s.x, b.y - s.y) < s.clear) g.clearBullet(b);
    for (const e of g.foes) {
      if (e.dead || Math.hypot(e.x - s.x, e.y - s.y) > e.r + s.r) continue;
      if (s.pierce) { g.hurt(e, s.dmg * dt); continue; }
      s.dead = true;
      s.onHit?.(s, e);
      g.hurt(e, s.dmg);
      break;
    }
  }
}

export function drawShots(g) {
  for (const s of g.shots) s.draw(s);
}
