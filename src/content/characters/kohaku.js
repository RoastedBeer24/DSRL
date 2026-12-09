// 코하쿠 — 여우귀 무녀 (GDD 3.1). 외형은 확정, 전투 스타일과 수치는 초안·임시다.
// 캐릭터 파일 하나가 그 캐릭터의 그림, 능력치, 메인 샷, 서브웨폰, 버스트, 강화를 전부 가진다.
import { TAU, lerp } from '../../engine/util.js';
import sheetUrl from '../../../assets/characters/fox-shrine-maiden-sheet.png';
import sheetMeta from '../../../assets/characters/fox-shrine-maiden-sheet.json';
import base from '../../../assets/characters/fox-shrine-maiden-portrait.png';
import smile from '../../../assets/characters/fox-shrine-maiden-portrait-smile.png';
import sad from '../../../assets/characters/fox-shrine-maiden-portrait-sad.png';
import laugh from '../../../assets/characters/fox-shrine-maiden-portrait-laugh.png';

const UP = -Math.PI / 2;

export default {
  id: 'kohaku', name: '코하쿠', title: '여우귀 무녀',
  sheet: { url: sheetUrl, meta: sheetMeta },
  portraits: { base, smile, laugh, sad },   // 128×128
  // 판정점은 스프라이트 틀(32×48)의 (16, 24)
  stats: { speed: 158, focusSpeed: 72, maxHp: 3, hitR: 1.6 },
  quotes: { win: '"해냈다! 다 같이 유부 먹으러 가자~!"', lose: '"으으… 한 판만 더 할래!"' },

  // 이야기: 보스 id별로 만났을 때(meet)와 쓰러뜨렸을 때(defeat). who는 'me'(코하쿠) 또는 'boss', face는 그쪽 초상화 표정.
  // 캐릭터마다 이 표가 따로 있어서, 같은 보스라도 누구로 만나느냐에 따라 이야기가 달라진다.
  story: {
    kuroha: {
      meet: [
        { who: 'me', face: 'laugh', text: '쿠로하?! 쿠로하 맞지! 이게 얼마 만이야~!' },
        { who: 'boss', face: 'base', text: '……코하쿠. 여긴 네가 올 곳이 아니야.' },
        { who: 'me', face: 'sad', text: '왜 그래? 우리, 유부 하나도 반씩 나눠 먹던 사이잖아.' },
        { who: 'boss', face: 'angry', text: '그때의 나는 이제 없어. 돌아가. 안 가면 쫓아낼 수밖에.' },
        { who: 'me', face: 'base', text: '싫어. 쿠로하를 두고는 안 가!' },
      ],
      defeat: [
        { who: 'boss', face: 'base', text: '……여전하네. 한번 정하면 물러설 줄을 몰라.' },
        { who: 'me', face: 'sad', text: '쿠로하, 대체 무슨 일이 있었던 거야?' },
        { who: 'boss', face: 'base', text: '아직은 말 못 해. ……균열 너머에 가면, 알게 될 거야.' },
        { who: 'me', face: 'smile', text: '그럼 다 끝나고 꼭 들려줘. 약속이야!' },
        { who: 'boss', face: 'smirk', text: '……바보 여우.' },
      ],
    },
    noel: {
      meet: [
        { who: 'boss', face: 'base', text: '어라라~? 꼬리 달린 손님이네! 혹시 길 잃었어?' },
        { who: 'me', face: 'base', text: '하늘에 난 균열을 꿰매러 가는 길이야. 지나가도 돼?' },
        { who: 'boss', face: 'grin', text: '안 되지~ 마침 새 마법을 시험해 볼 상대가 필요했거든!' },
        { who: 'me', face: 'sad', text: '에에, 그런 게 어딨어!' },
        { who: 'boss', face: 'grin', text: '여기 있지롱! 자, 간다~!' },
      ],
      defeat: [
        { who: 'boss', face: 'cry', text: '우와앙, 모자 끝이 그을렸잖아! 졌다, 졌어~' },
        { who: 'me', face: 'smile', text: '미안! 그래도 재밌었지?' },
        { who: 'boss', face: 'base', text: '……응, 엄청! 균열은 저쪽이야.' },
        { who: 'boss', face: 'grin', text: '다음엔 내가 이길 거니까, 각오해 둬!' },
      ],
    },
    fa00: {
      meet: [
        { who: 'boss', face: 'base', text: '미확인 개체 접근. 귀, 꼬리 확인. 분류… 불명.' },
        { who: 'me', face: 'smile', text: '안녕! 나는 코하쿠야. 너는 이름이 뭐야?' },
        { who: 'boss', face: 'base', text: '형식 번호 FA-00. 본 공역은 봉쇄 중입니다. 즉시 이탈하십시오.' },
        { who: 'me', face: 'base', text: '에프에이… 그럼 "에이"라고 부를게! 근데 난 저 너머로 가야 해.' },
        { who: 'boss', face: 'base', text: '경고 무시 확인. 배제 절차를 개시합니다.' },
      ],
      defeat: [
        { who: 'boss', face: 'damaged', text: '기체 손상 72퍼센트. 전투 속행 불가.' },
        { who: 'me', face: 'sad', text: '괜찮아? 내가 너무 세게 했나…' },
        { who: 'boss', face: 'damaged', text: '……질문. 적대 개체의 손상을 염려하는 이유는.' },
        { who: 'me', face: 'smile', text: '싸웠다고 다 적인 건 아니잖아. 다음엔 같이 유부 먹자!' },
        { who: 'boss', face: 'base', text: '"유부". 기록에 없는 단어. ……저장합니다.' },
      ],
    },
    nihil: {
      meet: [
        { who: 'boss', face: 'base', text: '……왔구나. 꿰매러 온 아이.' },
        { who: 'me', face: 'base', text: '네가 하늘을 찢은 거야?' },
        { who: 'boss', face: 'base', text: '찢은 게 아니야. 이은 거야. 전부 하나로 섞이면… 아무도 혼자가 아니게 되니까.' },
        { who: 'me', face: 'sad', text: '그건 섞이는 게 아니라, 다 없어지는 거잖아!' },
        { who: 'boss', face: 'base', text: '……그래도 괜찮아. 조용해질 테니까.' },
        { who: 'me', face: 'smile', text: '안 돼. 시끌벅적한 쪽이 훨씬 좋단 말이야. 내가 보여 줄게!' },
      ],
      defeat: [
        { who: 'boss', face: 'base', text: '……따뜻해. 이게, 네가 말한 거야?' },
        { who: 'me', face: 'smile', text: '응. 혼자가 싫으면 섞지 말고, 놀러 오면 돼.' },
        { who: 'boss', face: 'base', text: '놀러… 가도, 돼?' },
        { who: 'me', face: 'laugh', text: '당연하지! 유부도 나눠 줄게!' },
        { who: 'boss', face: 'smile', text: '……응. 그럼, 닫을게. 또 봐, 코하쿠.' },
      ],
    },
  },

  // 런 중 강화 (갈래와 효과는 GDD 3.1 초안, 수치는 임시)
  upgrades: [
    { id: 'tal', branch: '부적', name: '부적 한 장 더', desc: '한 번에 날리는 부적이 한 장 늘어난다.', max: 3 },
    { id: 'homing', branch: '부적', name: '끈질긴 부적', desc: '부적이 적을 더 끈질기게 쫓아간다.', max: 2 },
    { id: 'split', branch: '부적', name: '갈라지는 부적', desc: '부적이 맞으면 작은 부적 두 장으로 갈라진다.', max: 1 },
    { id: 'fox', branch: '여우불', name: '여우불 하나 더', desc: '곁을 도는 여우불이 하나 늘어난다.', max: 3 },
    { id: 'radius', branch: '여우불', name: '넓게 도는 불', desc: '여우불이 더 넓게 돌고, 더 세게 태운다.', max: 2 },
    { id: 'ember', branch: '여우불', name: '옮겨붙는 불씨', desc: '적을 쓰러뜨리면 불씨가 가까운 적에게 옮겨붙는다.', max: 1 },
    { id: 'charge', branch: '버스트', name: '빠른 충전', desc: '버스트 게이지가 더 빨리 찬다.', max: 2, apply: (g, lv) => { g.mods.charge = 1 + 0.4 * lv; } },
    { id: 'ret', branch: '버스트', name: '되돌리는 꼬리', desc: '버스트로 지운 탄이 부적이 되어 되돌아간다.', max: 1 },
    { id: 'emp', branch: '버스트', name: '타오르는 여운', desc: '버스트를 쓴 뒤 한동안 여우불이 강해진다.', max: 1 },
  ],

  /** 런 시작 때 한 번. 캐릭터 전용 상태는 g.kit에 둔다. */
  init(g) {
    const k = (g.kit = { foxA: 0, fox: [], fireCd: 0, boltCd: 0, emp: 0, retBudget: 0, hitN: 0, shotN: 0 });
    const fx = g.A.fx, fox = fx.foxfire, c = g.ctx;
    const loopFrame = (s, o = 0) => (Math.floor(g.time * s.fps) + o) % s.n;
    const foxFrame = (o = 0) => (Math.floor(g.time * fox.fps) + o) % fox.n;
    // 탄 그리기: 부적과 여우불 화살은 이펙트 시트(fx/dsrl/talisman.js, foxbolt.js)를 진행 방향으로 돌려 그린다.
    // 탄마다 시작 프레임을 달리해 한꺼번에 깜빡이지 않게 한다.
    k.drawTalisman = (s) => g.drawFxRot(fx.talisman, loopFrame(fx.talisman, s.seed), s.ang, s.x, s.y);
    k.drawBolt = (s) => g.drawFxRot(fx.foxbolt, loopFrame(fx.foxbolt, s.seed), s.ang, s.x, s.y);
    k.drawEmber = (s) => g.drawFx(fox, foxFrame(), s.x, s.y + 4);
    k.drawTail = (s) => {
      s.trail.forEach((q, i) => { c.globalAlpha = 0.6 - i * 0.1; g.drawFx(fox, foxFrame(i * 2), q.x, q.y + 4); });
      c.globalAlpha = 1;
      g.drawFx(fox, foxFrame(), s.x, s.y + 8, 2);
    };
    // 부적: 명중하면 번쩍임, '갈라지는 부적'이 있으면 작은 부적 두 장으로
    k.talismanHit = (s) => {
      if (++k.hitN % 2 === 0 && g.fx.length < 60) g.addFx('talisman-hit', s.x, s.y);
      if (g.up.split && !s.child) for (const d of [-0.42, 0.42]) g.addShot(this.talisman(g, s.x, s.y, s.ang + Math.PI + d, { child: true, sp: 300, dmg: 2, r: 3 }));
    };
    // 옮겨붙는 불씨
    g.events.on('kill', (e) => { if (g.up.ember && !e.boss) g.addShot({ x: e.x, y: e.y, ang: UP, sp: 230, dmg: 14, r: 5, turn: 9, range: 400, life: 2, draw: k.drawEmber }); });
    // 되돌리는 꼬리
    g.events.on('bulletCleared', (b) => { if (k.retBudget > 0) { k.retBudget--; g.addShot(this.talisman(g, b.x, b.y, UP, { child: true, sp: 380, dmg: 6 })); } });
  },

  talisman(g, x, y, ang, o) {
    return { x, y, ang, seed: g.kit.shotN++ % 8, sp: 430, dmg: 4, r: 4, turn: 1.7 + 2.4 * g.up.homing, range: 260, draw: g.kit.drawTalisman, onHit: g.kit.talismanHit, ...o };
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
        for (const f of k.fox) g.addShot({ x: f.x, y: f.y - 8, ang: UP, sp: 380, dmg: 4.5 * mul, r: 4, seed: k.shotN++ % 6, draw: k.drawBolt });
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
