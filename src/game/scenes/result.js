// 런 결과. 여기서 다시 하면 새 플레이 장면으로 간다.
import { W, H, STONES } from '../config.js';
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
    ui.dim(W, H);
    ui.text(won ? '런 클리어!' : '쓰러졌다…', W / 2, 40, { size: 22, align: 'center', color: won ? '#ffe46a' : '#ff8a7a' });
    ui.framed((won ? P.laugh : P.base) || P.base, W / 2 - 48, 82);
    ui.text(won ? g.char.quotes.win : g.char.quotes.lose, W / 2, 192, { size: 9, align: 'center', color: '#ffd0e4' });
    ui.text(`점수  ${g.score}`, W / 2, 222, { align: 'center' });
    ui.text(`최고 점수  ${this.best}`, W / 2, 242, { size: 9, align: 'center', color: '#b8a8c8' });
    ui.text(won ? '모든 구역 돌파' : g.isFinal ? '최종 구역에서 쓰러짐' : `구역 ${g.zone + 1}에서 쓰러짐`, W / 2, 262, { size: 9, align: 'center', color: '#b8a8c8' });
    this.app.ctx.drawImage(this.app.S.stone, W / 2 - 62, 281);
    ui.text(`차원석  +${this.earned}`, W / 2 - 48, 280, { color: '#bfefff' });
    ui.text(`보유 ${this.stones}`, W / 2 + 62, 282, { size: 9, align: 'right', color: '#8fb8d8' });
    if (g.picked.length) ui.text('고른 강화\n' + g.picked.join('\n'), W / 2, 306, { size: 9, align: 'center', color: '#d8c8e8' });
    if (this.t > 1 && Math.floor(time * 2) % 2) ui.text(input.touchSeen ? '화면을 눌러 다시 하기' : '화면을 누르거나 Z 키로 다시 하기', W / 2, H - 40, { size: 9, align: 'center' });
  }
  state() { return { ...this.play.state(), screen: 'result', won: this.won, earned: this.earned, stones: this.stones }; }
}
