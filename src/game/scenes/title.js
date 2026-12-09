import { W, H, SPRITE_W, SPRITE_H } from '../config.js';
import { readControls } from '../controls.js';
import { FINAL } from '../../content/index.js';
import { createBackground } from '../systems/background.js';
import { PlayScene } from './play.js';
import { music, sfx, drawSoundToggle, tapSoundToggle } from '../sound.js';

const TOGGLE = { x: 4, y: 4 };

export class TitleScene {
  constructor(app) { this.app = app; this.bg = createBackground(FINAL); }
  enter() { this.app.input.setButtons(null); music(this.app, 'stage'); }
  update() {
    const c = readControls(this.app.input);
    this.app.input.takeDrag();
    if (tapSoundToggle(this.app, TOGGLE.x, TOGGLE.y)) return;
    if (c.confirm || c.tapped) { sfx(this.app, 'select'); this.app.scenes.set(new PlayScene(this.app)); }
  }
  draw() {
    const { ctx, ui, time, character: ch, input } = this.app, A = this.app.A.chars[ch.id], best = this.app.save.get('best', 0), stones = this.app.save.get('stones', 0);
    this.bg.draw(ctx, time);
    drawSoundToggle(this.app, TOGGLE.x, TOGGLE.y);
    ctx.drawImage(this.app.S.stone, W - 14, 6);
    ui.text(String(stones), W - 18, 6, { size: 9, align: 'right', color: '#bfefff' });
    ui.text('DSRL', W / 2, 44, { size: 44, align: 'center', color: '#ffe46a' });
    ui.text('가제 · 베타 빌드', W / 2, 98, { size: 9, align: 'center', color: '#d8c8e8' });
    if (best) ui.text(`최고 점수  ${best}`, W / 2, 114, { size: 9, align: 'center', color: '#ffd24a' });
    ui.framed(A.portraits.base, W / 2 - 48, 130);
    ui.text(`${ch.name} — ${ch.title}`, W / 2, 238, { size: 9, align: 'center', color: '#ff8ab8' });
    const idle = A.sheet.meta.animations.idle, fr = idle.frames[Math.floor(time * idle.fps) % idle.frames.length];
    ctx.drawImage(A.sheet.img, fr * SPRITE_W, 0, SPRITE_W, SPRITE_H, W / 2 - SPRITE_W, 254, SPRITE_W * 2, SPRITE_H * 2);
    if (Math.floor(time * 2) % 2) ui.text(input.touchSeen ? '화면을 눌러 시작' : '화면을 누르거나 Z 키로 시작', W / 2, 362, { align: 'center' });
    ui.text('이동  방향키 · WASD · 화면 드래그\n저속  Shift · 저속 버튼 (판정점 표시)\n버스트  X · 화면 두 번 누르기 (게이지가 찼을 때)\n일시정지  Esc · 오른쪽 위 버튼   소리  M', W / 2, 392, { size: 9, align: 'center', color: '#b8a8c8' });
    ui.text('적과 보스는 임시 그림입니다', W / 2, H - 14, { size: 9, align: 'center', color: '#7a6a8a' });
  }
}
