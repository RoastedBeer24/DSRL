import { W, H, SPRITE_W, SPRITE_H, PORTRAIT } from '../config.js';
import { readControls } from '../controls.js';
import { FINAL } from '../../content/index.js';
import { createBackground } from '../systems/background.js';
import { PlayScene } from './play.js';
import { music, sfx, drawSoundToggle, tapSoundToggle } from '../sound.js';

const TOGGLE = { x: 4, y: 4 };

export class TitleScene {
  constructor(app) { this.app = app; this.bg = createBackground(FINAL); }
  enter() { this.app.input.setButtons(null); music(this.app, 'title'); }
  update() {
    const c = readControls(this.app.input);
    this.app.input.takeDrag();
    if (tapSoundToggle(this.app, TOGGLE.x, TOGGLE.y)) return;
    if (c.confirm || c.tapped) { sfx(this.app, 'select'); this.app.scenes.set(new PlayScene(this.app)); }
  }
  draw() {
    const { ctx, ui, time, character: ch, input } = this.app, A = this.app.A.chars[ch.id], best = this.app.save.get('best', 0), stones = this.app.save.get('stones', 0), touch = input.touchSeen;
    this.bg.draw(ctx, time);
    drawSoundToggle(this.app, TOGGLE.x, TOGGLE.y);
    ctx.drawImage(this.app.S.stone, W - 14, 6);
    ui.text(String(stones), W - 18, 6, { size: 9, align: 'right', color: '#bfefff' });
    ui.text('DSRL', W / 2, 30, { size: 44, align: 'center', color: '#ffe46a' });
    ui.text('가제 · 베타', W / 2, 84, { size: 9, align: 'center', color: '#d8c8e8' });
    ui.framed(A.portraits.base, W / 2 - PORTRAIT / 2, 106);
    ui.text(`${ch.title} ${ch.name}`, W / 2, 242, { size: 9, align: 'center', color: '#ff8ab8' });
    const idle = A.sheet.meta.animations.idle, fr = idle.frames[Math.floor(time * idle.fps) % idle.frames.length];
    ctx.drawImage(A.sheet.img, fr * SPRITE_W, 0, SPRITE_W, SPRITE_H, W / 2 - SPRITE_W, 256, SPRITE_W * 2, SPRITE_H * 2);
    if (Math.floor(time * 2) % 2) ui.text(touch ? '화면을 눌러 시작' : 'Z 키 · 클릭으로 시작', W / 2, 362, { align: 'center' });
    if (best) ui.text(`최고 점수  ${best}`, W / 2, 382, { size: 9, align: 'center', color: '#ffd24a' });
    // 조작 안내는 지금 쓰는 기기 것만
    const help = touch
      ? [['드래그', '이동'], ['저속 버튼', '정밀 이동 · 판정점 표시'], ['두 번 누르기', '버스트']]
      : [['방향키 · WASD', '이동'], ['Shift', '정밀 이동 · 판정점 표시'], ['X', '버스트'], ['Esc · M', '일시정지 · 소리']];
    help.forEach(([k, v], n) => {
      ui.text(k, W / 2 - 6, 404 + n * 14, { size: 9, align: 'right', color: '#ffe2b8' });
      ui.text(v, W / 2 + 6, 404 + n * 14, { size: 9, color: '#b8a8c8' });
    });
    ui.text('일반 적은 임시 그림입니다', W / 2, H - 13, { size: 9, align: 'center', color: '#6a5a7a' });
  }
}
