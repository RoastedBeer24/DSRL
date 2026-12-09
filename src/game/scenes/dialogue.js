// 대화 장면: 보스를 만났을 때와 쓰러뜨렸을 때의 짧은 이야기. 플레이 장면 위에 올라가고, 끝나면 내려간다.
// 대사는 플레이어 캐릭터 파일의 story에 보스 id별로 있다 (캐릭터마다 이야기가 다르다).
//   줄 하나: { who: 'me' | 'boss', face: 표정 이름, text: 대사 }
import { W, H, PORTRAIT } from '../config.js';
import { readControls } from '../controls.js';
import { sfx } from '../sound.js';

const BOX = { x: 6, y: 336, w: W - 12, h: 92 };
const SKIP = { x: W - 62, y: 44, w: 56, h: 16 };
const TYPE_SPEED = 38;   // 초당 글자 수

export class DialogueScene {
  constructor(app, play, boss, lines, onDone) {
    this.app = app; this.play = play; this.boss = boss; this.lines = lines; this.onDone = onDone;
    this.i = 0; this.t = 0; this.age = 0;
  }
  enter() { this.app.input.setButtons(null); }
  finish() { this.app.scenes.pop(); this.play.resume(); this.onDone?.(); }
  update(dt) {
    const { input } = this.app, c = readControls(input);
    input.takeDrag();
    this.t += dt; this.age += dt;
    if (this.age < 0.25) return;   // 직전 조작이 대사를 넘기지 않게
    const skip = c.pause || input.taps.some((p) => p.x >= SKIP.x - 4 && p.y >= SKIP.y - 6 && p.y <= SKIP.y + SKIP.h + 6);
    if (skip) { sfx(this.app, 'select'); return this.finish(); }
    if (c.confirm || c.tapped) {
      const full = this.lines[this.i].text.length;
      if (this.t * TYPE_SPEED < full) this.t = full / TYPE_SPEED;   // 다 안 나왔으면 먼저 끝까지 보여 준다
      else { sfx(this.app, 'select'); this.i++; this.t = 0; if (this.i >= this.lines.length) this.finish(); }
    }
  }
  draw() {
    const { ctx, ui, input, time } = this.app, g = this.play.run;
    const line = this.lines[Math.min(this.i, this.lines.length - 1)], me = line.who === 'me';
    const mine = g.A.char.portraits, theirs = g.A.bosses[this.boss.id]?.portraits || {};
    ui.dim(W, H, 0.55);
    // 왼쪽은 플레이어, 오른쪽은 보스. 말하지 않는 쪽은 어둡게 뒤로 뺀다. 표정은 그쪽이 마지막으로 말한 줄의 것
    const faceOf = (who, set) => { for (let k = Math.min(this.i, this.lines.length - 1); k >= 0; k--) if (this.lines[k].who === who) return set[this.lines[k].face] || set.base; return set.base; };
    const py = BOX.y - PORTRAIT - 8;
    const put = (img, x, on) => {
      if (!img) return;
      ui.framed(img, x, py + (on ? 0 : 4));
      if (!on) { ctx.fillStyle = 'rgba(8,6,12,0.6)'; ctx.fillRect(x - 2, py + 2, PORTRAIT + 4, PORTRAIT + 4); }
    };
    put(faceOf('me', mine), 5, me);
    put(faceOf('boss', theirs), W - PORTRAIT - 5, !me);
    // 대사 상자
    const col = me ? '#ff8ab8' : (this.boss.color || '#b8a0ff');
    ui.panel(BOX.x, BOX.y, BOX.w, BOX.h, col);
    const name = me ? g.char.name : this.boss.name;
    ui.panel(me ? BOX.x + 6 : BOX.x + BOX.w - 6 - 70, BOX.y - 9, 70, 17, col);
    ui.text(name, me ? BOX.x + 41 : BOX.x + BOX.w - 41, BOX.y - 6, { size: 9, align: 'center', color: col });
    const text = ui.wrap(line.text, BOX.w - 20), n = Math.floor(this.t * TYPE_SPEED);
    ui.text(text.slice(0, n + (text.slice(0, n).match(/\n/g) || []).length), BOX.x + 10, BOX.y + 16);
    if (n >= line.text.length && Math.floor(time * 3) % 2) ui.text('▼', BOX.x + BOX.w - 16, BOX.y + BOX.h - 16, { size: 9, color: col });
    // 건너뛰기
    ui.panel(SKIP.x, SKIP.y, SKIP.w, SKIP.h, '#7a6a8a', '#1e1630');
    ui.text(input.touchSeen ? '건너뛰기' : '건너뛰기 Esc', SKIP.x + SKIP.w / 2, SKIP.y + 3, { size: 9, align: 'center', color: '#b8a8c8' });
  }
  state() { return { ...this.play.state(), screen: 'dialogue', line: this.i, text: this.lines[Math.min(this.i, this.lines.length - 1)].text }; }
}
