// 구역 돌파 보상: 강화 3개 중 1개 선택.
import { W, H, PORTRAIT } from '../config.js';
import { readControls } from '../controls.js';
import { sfx } from '../sound.js';

const BRANCH_COLOR = { 부적: '#ff6a7a', 여우불: '#6fbcff', 버스트: '#ff8ab8', 회복: '#8fe09a' };
const CARD = { x: 8, w: 254, h: 84, y0: 176, gap: 92 };

export class UpgradeScene {
  constructor(app, play) {
    this.app = app; this.play = play; this.run = play.run;
    this.choices = this.run.rollUpgrades(3);
    this.sel = 0; this.t = 0;
  }
  enter() { this.app.input.setButtons(null); }
  update(dt) {
    const { input } = this.app, c = readControls(input), n = this.choices.length;
    input.takeDrag();
    this.t += dt;
    this.run.updateFx(dt);
    if (!n) return this.pick(null);
    if (c.up) this.sel = (this.sel + n - 1) % n;
    if (c.down) this.sel = (this.sel + 1) % n;
    if (c.up || c.down) sfx(this.app, 'select');
    if (this.t < 0.5) return; // 직전 조작이 그대로 선택이 되지 않게 잠깐 막는다
    let pick = c.confirm ? this.sel : -1;
    for (const t of input.taps) this.choices.forEach((u, i) => { const y = CARD.y0 + i * CARD.gap; if (t.x >= CARD.x && t.x <= CARD.x + CARD.w && t.y >= y && t.y <= y + CARD.h) pick = i; });
    if (pick >= 0) this.pick(this.choices[pick]);
  }
  pick(u) {
    if (u) this.run.applyUpgrade(u);
    this.run.nextZone();
    this.app.scenes.pop();
    this.play.resume();
  }
  draw() {
    const { ctx, ui, input } = this.app, g = this.run;
    ui.dim(W, H, 0.93);
    ui.framed(g.A.char.portraits.smile || g.A.char.portraits.base, 8, 36);
    ui.text('구역 돌파 보상', 148, 70, { size: 9, color: '#ffd24a' });
    ui.text('강화 선택', 148, 86, { size: 22, color: '#ffe46a' });
    ui.text('셋 중 하나를\n고르세요', 148, 118, { size: 9, color: '#d8c8e8' });
    this.choices.forEach((u, i) => {
      const y = CARD.y0 + i * CARD.gap, on = i === this.sel, col = BRANCH_COLOR[u.branch] || '#f3e6c8';
      ui.panel(CARD.x, y, CARD.w, CARD.h, on ? '#ffffff' : col, on ? '#3a2a58' : '#1e1630');
      ctx.fillStyle = col; ctx.fillRect(CARD.x + 1, y + 1, 4, CARD.h - 2);
      ui.text(u.branch, CARD.x + 12, y + 7, { size: 9, color: col });
      if (!u.instant) ui.text(g.up[u.id] ? `${g.up[u.id]}단계 → ${g.up[u.id] + 1}단계` : '새 강화', CARD.x + CARD.w - 8, y + 7, { size: 9, align: 'right', color: '#b8a8c8' });
      ui.text(u.name, CARD.x + 12, y + 23, { size: 11 });
      ui.text(ui.wrap(u.desc, CARD.w - 24, 9), CARD.x + 12, y + 44, { size: 9, color: '#d8c8e8' });
    });
    ui.text(input.touchSeen ? '카드를 눌러 선택' : '↑↓ 선택 · Z 결정', W / 2, H - 20, { size: 9, align: 'center', color: '#b8a8c8' });
  }
  state() { return { ...this.play.state(), screen: 'upgrade', choices: this.choices.map((u) => u.id) }; }
}
