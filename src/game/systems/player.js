// 플레이어: 이동, 저속, 버스트 발동, 스프라이트 애니메이션. 무기는 캐릭터 파일이 맡는다.
import { clamp, lerp } from '../../engine/util.js';
import { W, H, SPRITE_W, SPRITE_H, GAUGE } from '../config.js';

export function createPlayer(ch) {
  return { x: W / 2, y: H - 80, hp: ch.stats.maxHp, maxHp: ch.stats.maxHp, hitR: ch.stats.hitR, inv: 0, gauge: GAUGE.start, anim: 'idle', animT: 0, dir: 0, dirHold: 0, focus: 0, dead: false };
}

export function updatePlayer(g, dt, c) {
  const p = g.p, st = g.char.stats;
  let mvx = 0;
  if (!p.dead) {
    let ax = c.ax, ay = c.ay;
    if (ax && ay) { ax *= 0.7071; ay *= 0.7071; }
    const sp = c.focus ? st.focusSpeed : st.speed;
    // 키보드는 속도로, 드래그는 손가락이 움직인 만큼 그대로 옮긴다
    const dx = ax * sp * dt + c.drag.x, dy = ay * sp * dt + c.drag.y;
    p.x = clamp(p.x + dx, 8, W - 8);
    p.y = clamp(p.y + dy, 20, H - 14);
    mvx = dx / dt;
    p.focus = lerp(p.focus, c.focus ? 1 : 0, Math.min(1, dt * 10));
    p.inv = Math.max(0, p.inv - dt);
    g.char.update(g, dt, c);
    if (c.burst && (p.gauge >= 100 || g.god) && g.phase !== 'clear') {
      p.gauge = 0;
      g.char.burst(g);
      g.events.emit('burst');
    }
  }
  animate(g, dt, mvx);
}

// 시트 JSON의 idle / leftIn / left / rightIn / right 를 쓴다. 돌아올 때는 진입 프레임을 거꾸로 재생한다.
function animate(g, dt, mvx) {
  const p = g.p, an = g.A.char.sheet.meta.animations;
  const want = mvx < -18 ? -1 : mvx > 18 ? 1 : 0;
  if (want) { p.dir = want; p.dirHold = 0.1; } else if ((p.dirHold -= dt) <= 0) p.dir = 0;
  const side = p.dir < 0 ? 'left' : 'right';
  if (p.dir && p.anim !== side && p.anim !== side + 'In') { p.anim = side + 'In'; p.animT = 0; }
  if (!p.dir && ['left', 'leftIn', 'right', 'rightIn'].includes(p.anim)) { p.anim = p.anim.replace('In', '') + 'Out'; p.animT = 0; }
  p.animT += dt;
  if (p.anim.endsWith('In') || p.anim.endsWith('Out')) {
    const a = an[p.anim.replace('Out', 'In')];
    if (p.animT * a.fps >= a.frames.length) { p.anim = p.anim.endsWith('In') ? p.anim.replace('In', '') : 'idle'; p.animT = 0; }
  }
}
function frameOf(g) {
  const p = g.p, an = g.A.char.sheet.meta.animations;
  const rev = p.anim.endsWith('Out'), a = an[rev ? p.anim.replace('Out', 'In') : p.anim];
  let i = Math.floor(p.animT * a.fps);
  i = a.loop ? i % a.frames.length : Math.min(i, a.frames.length - 1);
  return a.frames[rev ? a.frames.length - 1 - i : i];
}

export function drawPlayer(g) {
  const p = g.p, c = g.ctx;
  if (p.dead) return;
  g.char.drawUnder?.(g);
  if (p.inv <= 0 || Math.floor(g.time * 15) % 2)
    c.drawImage(g.A.char.sheet.img, frameOf(g) * SPRITE_W, 0, SPRITE_W, SPRITE_H, Math.round(p.x - SPRITE_W / 2), Math.round(p.y - SPRITE_H / 2), SPRITE_W, SPRITE_H);
  g.char.drawOver?.(g);
}

/** 판정점. 저속 이동 중에만 보이고, 탄 위에 그려야 하므로 따로 부른다. */
export function drawHitbox(g) {
  const p = g.p, c = g.ctx;
  if (p.dead || p.focus <= 0.3) return;
  const x = Math.round(p.x), y = Math.round(p.y);
  c.fillStyle = '#e0344a'; c.fillRect(x - 2, y - 3, 4, 6); c.fillRect(x - 3, y - 2, 6, 4);
  c.fillStyle = '#ffffff'; c.fillRect(x - 1, y - 2, 2, 4); c.fillRect(x - 2, y - 1, 4, 2);
}
