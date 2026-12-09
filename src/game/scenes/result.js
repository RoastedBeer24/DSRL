// 런 결과. 여기서 다시 하면 새 플레이 장면으로 간다.
import { W, H, STONES, PORTRAIT } from '../config.js';
import { sfx } from '../sound.js';
import { readControls } from '../controls.js';
import { PlayScene } from './play.js';

export class ResultScene {
  constructor(app, play, won) {
    this.app = app; this.play = play; this.run = play.run; this.won = won; this.t = 0;
    this.best = Math.max(app.save.get('best', 0), this.run.score);
    app.save.set('best', this.best);
    // 차원석: 돌파한 구역 수 + 점수 + 클리어 보너스 (공식은 임시, config.js의 STONES)
    const g = this.run, cleared = g.zone + (won ? 1 : 0);
    this.earned = cleared * STONES.perZone + Math.floor(g.score * STONES.perScore) + (won ? STONES.clear : 0);
    this.stones = app.save.get('stones', 0) + this.earned;
    app.save.set('stones', this.stones);
  }
  enter() { this.app.input.setButtons(null); }
  update(dt) {
    const { input, scenes } = this.app, c = readControls(input);
    input.takeDrag();
    this.t += dt;
    this.run.updateFx(dt);
    if (this.t > 1 && (c.confirm || c.tapped)) { sfx(this.app, 'select'); scenes.set(new PlayScene(this.app)); }
  }
  draw() {
    const { ui, input, time } = this.app, g = this.run, won = this.won, P = g.A.char.portraits;
    ui.dim(W, H, 0.93);
    ui.text(won ? '런 클리어!' : '쓰러졌다…', W / 2, 22, { size: 22, align: 'center', color: won ? '#ffe46a' : '#ff8a7a' });
    ui.framed((won ? P.laugh : P.sad) || P.base, W / 2 - PORTRAIT / 2, 58);
    ui.text(won ? g.char.quotes.win : g.char.quotes.lose, W / 2, 196, { size: 9, align: 'center', color: '#ffd0e4' });
    // 표: 왼쪽 항목, 오른쪽 값. 값이 길어져도 서로 겹치지 않는다
    const rows = [
      ['점수', String(g.score), '#ffffff'],
      ['최고 점수', String(this.best), '#ffd24a'],
      ['도달', won ? '모든 구역 돌파' : g.isFinal ? '최종 구역' : `구역 ${g.zone + 1}`, '#d8c8e8'],
      ['차원석', `+${this.earned}`, '#bfefff'],
      ['보유 차원석', String(this.stones), '#8fb8d8'],
    ];
    ui.panel(36, 216, W - 72, rows.length * 17 + 9, '#4a3a68', '#16101f');
    rows.forEach(([k, v, col], n) => {
      const y = 222 + n * 17;
      ui.text(k, 46, y, { size: 9, color: '#b8a8c8' });
      ui.text(v, W - 46, y, { size: 9, align: 'right', color: col });
    });
    this.app.ctx.drawImage(this.app.S.stone, 46 + 34, 222 + 3 * 17 - 1);
    if (g.picked.length) {
      ui.text('고른 강화', W / 2, 322, { size: 9, align: 'center', color: '#ffd24a' });
      ui.text(ui.wrap(g.picked.join(' · '), W - 40, 9), W / 2, 338, { size: 9, align: 'center', color: '#d8c8e8' });
    }
    if (this.t > 1 && Math.floor(time * 2) % 2) ui.text(input.touchSeen ? '화면을 눌러 다시 하기' : 'Z 키 · 클릭으로 다시 하기', W / 2, H - 40, { size: 9, align: 'center' });
  }
  state() { return { ...this.play.state(), screen: 'result', won: this.won, earned: this.earned, stones: this.stones }; }
}
