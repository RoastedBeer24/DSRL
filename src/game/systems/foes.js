// 적과 보스: 등장, 움직임, 패턴 호출. 무엇을 쏘는지는 세계 파일이 정한다.
import { TAU, lerp, easeOut } from '../../engine/util.js';
import { drawCentered } from '../../engine/pixel.js';
import { W, H, ZONE_HP_SCALE, BOSS_HP_SCALE, BOSS_ATTACK_EVERY } from '../config.js';

/** 웨이브 w의 i번째 적을 내보낸다. */
export function spawnEnemy(g, w, i, s) {
  const def = g.world.enemies[w.e], r = g.rng;
  let x = W / 2;
  if (w.x === 'col') x = s.baseX;
  else if (w.x === 'rand') x = 20 + r() * (W - 40);
  else if (w.x === 'spread') x = w.n > 1 ? 40 + (i * (W - 80)) / (w.n - 1) : W / 2;
  const hp = def.hp * (1 + g.zone * ZONE_HP_SCALE);
  const e = { def, x, y: -16, hp, max: hp, r: def.r, t: 0, cd: {}, move: w.move, flash: 0 };
  MOVES[w.move].init(e, g, w, i);
  g.foes.push(e);
}

// 움직임 종류. 추가하려면 { init(e, g, w, i), update(e, dt), gone(e) }를 넣고 웨이브의 move에 이름을 쓴다.
export const MOVES = {
  // 흔들리며 아래로 지나간다
  drift: {
    init(e, g, w) { e.bx = e.x; e.sp = (w.e === 'c' ? 34 : 46) + g.rng() * 12; e.amp = 10; e.ph = g.rng() * TAU; },
    update(e, dt) { e.y += e.sp * dt; e.x = e.bx + Math.sin(e.t * 1.5 + e.ph) * e.amp; },
    gone: (e) => e.y > H + 24,
  },
  // 내려와 자리를 잡고 버티다 위로 빠진다
  dive: {
    init(e, g) { e.ty = 56 + g.rng() * 90; e.stay = 5.5; },
    update(e, dt) {
      if (e.t < 1) e.y = lerp(-16, e.ty, easeOut(e.t));
      else if (e.t < 1 + e.stay) e.y = e.ty + Math.sin((e.t - 1) * 2) * 3;
      else e.y -= (e.t - 1 - e.stay) * 90 * dt;
    },
    gone: (e) => e.t > 2 && e.y < -24,
  },
  // 옆에서 들어와 가로질러 간다
  sweep: {
    init(e, g, w, i) { e.dir = i % 2 ? -1 : 1; e.x = e.dir > 0 ? -14 : W + 14; e.by = 50 + g.rng() * 100 + i * 5; e.y = e.by; e.sp = 62; },
    update(e, dt) { e.x += e.dir * e.sp * dt; e.y = e.by + Math.sin(e.t * 2) * 12; },
    gone: (e) => e.t > 1 && (e.x < -20 || e.x > W + 20),
  },
};

export function spawnBoss(g, def) {
  const hp = def.hp * (1 + g.zone * BOSS_HP_SCALE);
  const e = { def, boss: true, x: W / 2, y: -40, hp, max: hp, r: def.r, t: 0, pt: 0, cd: {}, phase: 0, pause: 0, flash: 0, anim: 'idle', animT: 0, atkCd: 0 };
  g.foes.push(e); g.boss = e;
  g.events.emit('bossSpawn', e);
}

function updateBoss(g, e, dt) {
  const k = Math.min(1, e.t / 1.5);
  e.x = W / 2 + Math.sin((e.t - 1.5) * 0.55) * 64 * (e.t > 1.5 ? Math.min(1, (e.t - 1.5) / 2) : 0);
  e.y = lerp(-40, 84, easeOut(k)) + Math.sin(e.t * 0.9) * 6 * k;
  // 체력 구간이 바뀌면 탄을 지우고 잠깐 쉰 뒤 다음 패턴으로
  const n = e.def.phases.length, idx = Math.min(n - 1, Math.floor((1 - e.hp / e.max) * n));
  if (idx !== e.phase) {
    e.phase = idx; e.pt = 0; e.cd = {}; e.pause = 1.3;
    g.clearAll();
    g.addFx('pop', e.x, e.y); g.shake = 0.25;
  }
  e.animT += dt;
  const A = g.A.bosses[e.def.id]?.sheet.meta.animations;
  if (e.anim === 'attack' && A && e.animT * A.attack.fps >= A.attack.frames.length) { e.anim = 'idle'; e.animT = 0; }
  if (e.pause > 0) { e.pause -= dt; e.atkCd = 0; }
  else if (e.t > 1.6 && !g.p.dead) {
    e.pt += dt; e.def.phases[e.phase](g, e);
    // 공격 모션: 패턴을 시작할 때와 그 뒤 일정 간격으로
    e.atkCd -= dt;
    if (e.atkCd <= 0 && A?.attack) { e.atkCd = BOSS_ATTACK_EVERY; e.anim = 'attack'; e.animT = 0; }
  }
}

export function updateFoes(g, dt) {
  const p = g.p;
  for (const e of g.foes) {
    if (e.dead) continue;
    e.t += dt; e.flash = Math.max(0, e.flash - dt);
    if (e.boss) updateBoss(g, e, dt);
    else {
      const m = MOVES[e.move];
      m.update(e, dt);
      if (m.gone(e)) { e.dead = true; continue; }
      // 화면 아래쪽까지 내려온 적은 쏘지 않는다 (피할 틈이 없어서)
      if (e.def.fire && e.y > 8 && e.y < H * 0.68 && !p.dead) e.def.fire(g, e);
    }
    if (Math.hypot(e.x - p.x, e.y - p.y) < e.r + 3) g.hitPlayer();
  }
}

export function drawFoes(g) {
  for (const e of g.foes) {
    const B = e.boss && g.A.bosses[e.def.id];
    if (!B) { drawCentered(g.ctx, (e.flash > 0 ? g.S.white : g.S.enemies)[e.def.spr], e.x, e.y); continue; }
    const m = B.sheet.meta, [fw, fh] = m.frame, an = m.animations[e.anim] || m.animations.idle;
    const fr = an.frames[Math.floor(e.animT * an.fps) % an.frames.length];
    g.ctx.drawImage(e.flash > 0 ? B.sheet.white : B.sheet.img, fr * fw, 0, fw, fh, Math.round(e.x - fw / 2), Math.round(e.y - fh / 2), fw, fh);
  }
}
