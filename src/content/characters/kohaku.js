// 코하쿠 — 여우귀 무녀 (GDD 3.1). 외형은 확정, 전투 스타일과 수치는 초안·임시다.
// 캐릭터 파일 하나가 그 캐릭터의 그림, 능력치, 메인 샷, 서브웨폰, 버스트, 강화를 전부 가진다.
import { TAU, lerp } from '../../engine/util.js';
import sheetUrl from '../../../assets/characters/fox-shrine-maiden-sheet.png';
import sheetMeta from '../../../assets/characters/fox-shrine-maiden-sheet.json';
import base from '../../../assets/characters/fox-shrine-maiden-portrait.png';
import smile from '../../../assets/characters/fox-shrine-maiden-portrait-smile.png';
import wink from '../../../assets/characters/fox-shrine-maiden-portrait-wink.png';
import laugh from '../../../assets/characters/fox-shrine-maiden-portrait-laugh.png';

const UP = -Math.PI / 2;

export default {
  id: 'kohaku', name: '코하쿠', title: '여우귀 무녀',
  sheet: { url: sheetUrl, meta: sheetMeta },
  portraits: { base, smile, wink, laugh },
  // 판정점은 스프라이트 틀(32×48)의 (16, 24)
  stats: { speed: 158, focusSpeed: 72, maxHp: 3, hitR: 1.6 },
  quotes: { win: '"해냈다! 유부 먹으러 가자~!"', lose: '"으으… 한 번만 더 해 볼래!"' },

  /** 이 캐릭터가 쓰는 코드 도트. px는 src/engine/pixel.js. 결과는 g.S.char에 들어간다. */
  sprites(px) {
    return {
      talisman: px.rotated(12, 24, (u, v) => (Math.abs(u) > 5 || Math.abs(v) > 2.5 ? null : Math.abs(u) > 4 || Math.abs(v) > 1.5 ? '#c8a878' : Math.abs(u) < 2.4 && Math.abs(v) < 0.6 ? '#e0344a' : '#fff6e4')),
      bolt: px.rotated(8, 16, (u, v) => (Math.abs(v) > 1 || u < -3.5 || u > 3.5 ? null : u > 1 ? '#ffffff' : '#7fd0ff')),
    };
  },

  // 런 중 강화 (갈래와 효과는 GDD 3.1 초안, 수치는 임시)
  upgrades: [
    { id: 'tal', branch: '부적', name: '부적 한 장 더', desc: '한 번에 쏘는 부적이\n한 장 늘어난다.', max: 3 },
    { id: 'homing', branch: '부적', name: '끈질긴 부적', desc: '부적이 적을 더 날카롭게\n따라간다.', max: 2 },
    { id: 'split', branch: '부적', name: '갈라지는 부적', desc: '부적이 명중하면 작은 부적\n두 장으로 갈라진다.', max: 1 },
    { id: 'fox', branch: '여우불', name: '여우불 하나 더', desc: '주위를 도는 여우불이\n하나 늘어난다.', max: 3 },
    { id: 'radius', branch: '여우불', name: '넓게 도는 불', desc: '여우불이 더 넓게 돌고\n더 세게 태운다.', max: 2 },
    { id: 'ember', branch: '여우불', name: '옮겨붙는 불씨', desc: '적을 쓰러뜨리면 불씨가\n가까운 적에게 옮겨붙는다.', max: 1 },
    { id: 'charge', branch: '버스트', name: '빠른 충전', desc: '버스트 게이지가\n더 빨리 찬다.', max: 2, apply: (g, lv) => { g.mods.charge = 1 + 0.4 * lv; } },
    { id: 'ret', branch: '버스트', name: '되돌리는 꼬리', desc: '버스트로 지운 탄이\n부적이 되어 날아간다.', max: 1 },
    { id: 'emp', branch: '버스트', name: '타오르는 여운', desc: '버스트 발동 뒤 잠시\n여우불이 강해진다.', max: 1 },
  ],

  /** 런 시작 때 한 번. 캐릭터 전용 상태는 g.kit에 둔다. */
  init(g) {
    const k = (g.kit = { foxA: 0, fox: [], fireCd: 0, boltCd: 0, emp: 0, retBudget: 0, hitN: 0 });
    const S = g.S.char, fox = g.A.fx.foxfire, c = g.ctx;
    const foxFrame = (o = 0) => (Math.floor(g.time * fox.fps) + o) % fox.n;
    // 탄 그리기
    k.drawTalisman = (s) => { c.globalAlpha = 0.8; g.drawRot(S.talisman, s.ang, s.x, s.y); c.globalAlpha = 1; };
    k.drawBolt = (s) => { c.globalAlpha = 0.8; g.drawRot(S.bolt, s.ang, s.x, s.y); c.globalAlpha = 1; };
    k.drawEmber = (s) => g.drawFx(fox, foxFrame(), s.x, s.y + 4);
    k.drawTail = (s) => {
      s.trail.forEach((q, i) => { c.globalAlpha = 0.6 - i * 0.1; g.drawFx(fox, foxFrame(i * 2), q.x, q.y + 4); });
      c.globalAlpha = 1;
      g.drawFx(fox, foxFrame(), s.x, s.y + 8, 2);
    };
    // 부적: 명중하면 번쩍임, '갈라지는 부적'이 있으면 작은 부적 두 장으로
    k.talismanHit = (s) => {
      if (++k.hitN % 3 === 0) g.addFx('hit', s.x, s.y);
      if (g.up.split && !s.child) for (const d of [-0.42, 0.42]) g.addShot(this.talisman(g, s.x, s.y, s.ang + Math.PI + d, { child: true, sp: 300, dmg: 2, r: 3 }));
    };
    // 옮겨붙는 불씨
    g.events.on('kill', (e) => { if (g.up.ember && !e.boss) g.addShot({ x: e.x, y: e.y, ang: UP, sp: 230, dmg: 14, r: 5, turn: 9, range: 400, life: 2, draw: k.drawEmber }); });
    // 되돌리는 꼬리
    g.events.on('bulletCleared', (b) => { if (k.retBudget > 0) { k.retBudget--; g.addShot(this.talisman(g, b.x, b.y, UP, { child: true, sp: 380, dmg: 6 })); } });
  },

  talisman(g, x, y, ang, o) {
    return { x, y, ang, sp: 430, dmg: 4, r: 4, turn: 1.7 + 2.4 * g.up.homing, range: 260, draw: g.kit.drawTalisman, onHit: g.kit.talismanHit, ...o };
  },

  /** 매 갱신. c는 조작 상태 (src/game/controls.js). 메인 샷은 자동 발사다. */
  update(g, dt, c) {
    const k = g.kit, p = g.p;
    k.emp = Math.max(0, k.emp - dt);
    // 메인 샷: 유도 부적
    k.fireCd -= dt;
    if (k.fireCd <= 0) {
      k.fireCd += 0.13;
      const n = 2 + g.up.tal;
      for (let i = 0; i < n; i++) { const o = i - (n - 1) / 2; g.addShot(this.talisman(g, p.x + o * 7, p.y - 14, UP + o * (c.focus ? 0.02 : 0.07))); }
    }
    // 서브웨폰: 여우불. 평소에는 주위를 돌며 닿은 적을 태우고, 저속 이동 중에는 앞에 모여 집중 사격한다.
    const n = 2 + g.up.fox, R = 24 + 9 * g.up.radius, mul = k.emp > 0 ? 2.2 : 1;
    k.foxA += 3.2 * dt;
    k.fox.length = n;
    for (let i = 0; i < n; i++) {
      const a = k.foxA + (i / n) * TAU, o = i - (n - 1) / 2;
      const x = lerp(p.x + Math.cos(a) * R, p.x + o * 12, p.focus), y = lerp(p.y + Math.sin(a) * R, p.y - 30 + Math.abs(o) * 3, p.focus);
      k.fox[i] = { x, y };
      if (p.focus < 0.5) {
        const dps = (34 + 14 * g.up.radius) * mul;
        for (const e of g.foes) if (!e.dead && Math.hypot(e.x - x, e.y - y) < e.r + 9) g.hurt(e, dps * dt);
      }
    }
    if (p.focus > 0.8) {
      k.boltCd -= dt;
      if (k.boltCd <= 0) {
        k.boltCd += 0.2;
        for (const f of k.fox) g.addShot({ x: f.x, y: f.y - 8, ang: UP, sp: 380, dmg: 4.5 * mul, r: 4, draw: k.drawBolt });
      }
    }
  },

  /** 버스트: 구미(九尾). 아홉 갈래 여우불이 부채꼴로 퍼지며 탄을 지우고 큰 피해를 준다. */
  burst(g) {
    const k = g.kit, p = g.p;
    p.inv = Math.max(p.inv, 3);
    g.addFx('burst', p.x, p.y);
    g.clearRing(p.x, p.y, 520, 0.8);
    k.retBudget = g.up.ret ? 36 : 0;
    if (g.up.emp) k.emp = 7;
    g.shake = 0.3;
    for (let i = 0; i < 9; i++) g.addShot({ x: p.x, y: p.y - 6, ang: UP + (i - 4) * 0.3, sp: 250, dmg: 230, r: 14, pierce: true, clear: 26, trailLen: 5, draw: k.drawTail });
  },

  /** 플레이어 스프라이트 바로 아래에 그릴 것. */
  drawUnder(g) {
    const k = g.kit, fox = g.A.fx.foxfire, big = k.emp > 0 ? 2 : 1;
    k.fox.forEach((f, i) => g.drawFx(fox, (Math.floor(g.time * fox.fps) + i * 4) % fox.n, f.x, f.y + 3 * big, big));
  },
};
