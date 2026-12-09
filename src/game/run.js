// 런 한 판의 상태와, 콘텐츠(캐릭터·세계·강화)가 쓰는 공용 기능.
// 콘텐츠 코드는 이 객체를 g로 받아 여기 있는 것만 쓴다. 시스템 내부를 직접 건드리지 않는다.
import { mulberry32, compact } from '../engine/util.js';
import { Events } from '../engine/events.js';
import { drawFxFrame, drawFxRot } from '../engine/assets.js';
import { drawRot } from '../engine/pixel.js';
import { W, H, MAX_BULLETS, GAUGE, SCORE, INV_TIME, HIT_CLEAR_RADIUS } from './config.js';
import { COMMON_UPGRADES } from '../content/index.js';
import { beginZone, updateDirector } from './systems/director.js';
import { createPlayer, updatePlayer, drawPlayer } from './systems/player.js';
import { updateShots, drawShots } from './systems/shots.js';
import { updateFoes, drawFoes } from './systems/foes.js';
import { updateBullets, drawBullets } from './systems/bullets.js';

export class Run {
  constructor(app, character, seed) {
    this.W = W; this.H = H;
    this.ctx = app.ctx; this.char = character;
    this.A = { fx: app.A.fx, char: app.A.chars[character.id], bosses: app.A.bosses };
    this.S = { ...app.S, char: app.S.chars[character.id] };
    this.rng = mulberry32(seed);
    this.events = new Events();
    this.dt = 0; this.time = 0;
    this.p = createPlayer(character);
    this.shots = []; this.foes = []; this.bul = []; this.fx = []; this.rings = [];
    this.upgrades = [...character.upgrades, ...COMMON_UPGRADES];
    this.up = {}; for (const u of this.upgrades) this.up[u.id] = 0;   // 강화 단계
    this.mods = { charge: 1 };   // 강화가 바꾸는 공용 배율
    this.picked = [];
    this.zone = 0; this.diff = 1; this.score = 0; this.shake = 0;
    this.boss = null; this.god = false; this.ended = null;
    character.init(this);
    beginZone(this);
  }

  // ── 갱신과 그리기 (순서가 곧 규칙이다)
  update(dt, c) {
    this.dt = dt; this.time += dt;
    this.shake = Math.max(0, this.shake - dt);
    updateDirector(this, dt);
    if (this.ended) return;
    updatePlayer(this, dt, c);
    for (const r of this.rings) {
      r.t += dt; r.r += r.speed * dt;
      for (const b of this.bul) if (!b.dead && Math.hypot(b.x - r.x, b.y - r.y) < r.r) this.clearBullet(b);
      if (r.t > r.life) r.dead = true;
    }
    updateFoes(this, dt);
    updateShots(this, dt);
    updateBullets(this, dt);
    this.updateFx(dt);
    compact(this.foes); compact(this.shots); compact(this.bul); compact(this.rings);
  }
  updateFx(dt) {
    for (const f of this.fx) { f.t += dt; if (f.t * f.s.fps >= f.s.n) f.dead = true; }
    compact(this.fx);
  }
  /** 전장 그리기. 적 탄을 맨 위에 그려 항상 보이게 한다. */
  draw() {
    drawFoes(this);
    drawShots(this);
    drawPlayer(this);
    for (const f of this.fx) this.drawFx(f.s, Math.floor(f.t * f.s.fps), f.x, f.y);
    drawBullets(this);
  }

  // ── 콘텐츠용 기능
  /** 적 탄 발사. kind는 '모양:색'. o: { av 휘는 정도, acc 가속, max 최고 속도 } */
  shoot(x, y, ang, sp, kind, o) {
    if (this.bul.length >= MAX_BULLETS) return;
    this.bul.push({ x, y, ang, sp, b: this.S.bullets[kind], av: o?.av || 0, acc: o?.acc || 0, max: o?.max || 0, t: 0 });
  }
  /**
   * 플레이어 탄 추가. { x, y, ang, sp, dmg, r, draw(s) } 에 더해
   * turn·range 유도, life 수명, pierce 관통(dmg가 초당 피해가 된다), clear 주변 탄 제거 반지름, trailLen 잔상 수, onHit(s, e).
   */
  addShot(s) { s.t = 0; if (s.trailLen) s.trail = []; this.shots.push(s); return s; }
  /** 이펙트 재생. name은 assets/fx/ 의 시트 이름. */
  addFx(name, x, y) { this.fx.push({ s: this.A.fx[name], x, y, t: 0 }); }
  drawFx(sheet, frame, x, y, scale) { drawFxFrame(this.ctx, sheet, frame, x, y, scale); }
  /** 오른쪽을 보는 시트 프레임을 ang 방향으로 돌려 그린다 (탄 이펙트용). */
  drawFxRot(sheet, frame, ang, x, y) { drawFxRot(this.ctx, sheet, frame, ang, x, y); }
  drawRot(rot, ang, x, y) { drawRot(this.ctx, rot, ang, x, y); }
  /** 가장 가까운 적 (없으면 null). */
  nearest(x, y, maxD = 1e9) {
    let best = null, bd = maxD;
    for (const e of this.foes) {
      if (e.dead || e.y < -4) continue;
      const d = Math.hypot(e.x - x, e.y - y);
      if (d < bd) { bd = d; best = e; }
    }
    return best;
  }
  hurt(e, dmg) {
    if (e.dead || (e.boss && e.t < 1.5)) return;
    e.hp -= dmg; e.flash = 0.05;
    this.gain(dmg * GAUGE.perDamage);
    if (e.hp <= 0) this.kill(e);
  }
  kill(e) {
    e.dead = true;
    this.score += e.def.score;
    if (!e.boss) this.gain(GAUGE.perKill);
    this.addFx(e.boss ? 'boom' : 'pop', e.x, e.y);
    if (e.def.death && e.y < H * 0.68) e.def.death(this, e);
    this.events.emit('kill', e);
    if (e.boss) {
      this.boss = null; this.shake = 0.6;
      this.clearAll();
      for (const f of this.foes) if (!f.dead) { f.dead = true; this.addFx('pop', f.x, f.y); }
      this.events.emit('bossDown', e);
    }
  }
  /** 버스트 게이지 충전. */
  gain(v) {
    const p = this.p, was = p.gauge;
    p.gauge = Math.min(100, p.gauge + v * this.mods.charge);
    if (was < 100 && p.gauge >= 100) this.events.emit('gaugeFull');
  }
  clearBullet(b) {
    if (b.dead) return;
    b.dead = true;
    this.score += SCORE.clear;
    if (this.fx.length < 60) this.addFx('hit', b.x, b.y);
    this.events.emit('bulletCleared', b);
  }
  clearAll() { for (const b of this.bul) this.clearBullet(b); }
  /** (x, y)에서 퍼져 나가며 탄을 지우는 고리. */
  clearRing(x, y, speed, life) { this.rings.push({ x, y, r: 0, t: 0, speed, life }); }
  hitPlayer() {
    const p = this.p;
    if (this.god || p.inv > 0 || p.dead) return;
    p.hp--; p.inv = INV_TIME; this.shake = 0.35;
    this.addFx('pop', p.x, p.y);
    for (const b of this.bul) if (Math.hypot(b.x - p.x, b.y - p.y) < HIT_CLEAR_RADIUS) this.clearBullet(b);
    this.gain(GAUGE.onHit);
    this.events.emit('playerHit');
    if (p.hp <= 0) { p.dead = true; this.addFx('boom', p.x, p.y); this.shake = 0.6; this.events.emit('playerDown'); }
  }

  // ── 강화
  /** 지금 뽑을 수 있는 강화 중 n개. */
  rollUpgrades(n) {
    const pool = this.upgrades.filter((u) => this.up[u.id] < u.max && (!u.available || u.available(this)));
    for (let i = pool.length - 1; i > 0; i--) { const j = Math.floor(this.rng() * (i + 1)); [pool[i], pool[j]] = [pool[j], pool[i]]; }
    return pool.slice(0, n);
  }
  applyUpgrade(u) {
    if (!u.instant) { this.up[u.id]++; this.picked.push(u.name); }
    u.apply?.(this, this.up[u.id]);
    this.events.emit('upgrade', u);
  }
  /** 강화를 고른 뒤 다음 구역으로. */
  nextZone() { this.zone++; this.bul.length = 0; this.shots.length = 0; beginZone(this); }

  /** 플레이테스트용 상태 요약. */
  state() {
    const p = this.p;
    return {
      zone: this.zone + 1, world: this.world.id, phase: this.phase,
      player: { x: Math.round(p.x), y: Math.round(p.y), hp: p.hp, gauge: Math.round(p.gauge), anim: p.anim },
      foes: this.foes.length, bullets: this.bul.length, shots: this.shots.length, fx: this.fx.length,
      boss: this.boss ? { name: this.boss.def.name, hp: Math.round(this.boss.hp), phase: this.boss.phase } : null,
      score: this.score, upgrades: this.picked.slice(),
    };
  }
}
