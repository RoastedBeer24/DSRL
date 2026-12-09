// 플레이 장면: 런을 돌리고, 구역이 끝나면 강화 장면을, 런이 끝나면 결과 장면을 위에 올린다.
import { W, H, STORY_DELAY } from '../config.js';
import { BUTTONS, readControls } from '../controls.js';
import { Run } from '../run.js';
import { createBackground } from '../systems/background.js';
import { drawHud } from '../systems/hud.js';
import { drawHitbox } from '../systems/player.js';
import { UpgradeScene } from './upgrade.js';
import { ResultScene } from './result.js';
import { DialogueScene } from './dialogue.js';
import { bindRunSounds, sfx, drawSoundToggle, tapSoundToggle, SOUND_TOGGLE_W } from '../sound.js';

const TOGGLE = { x: W / 2 - SOUND_TOGGLE_W / 2, y: 276 };

export class PlayScene {
  constructor(app) {
    this.app = app;
    this.paused = false;
    // 다시 할 때마다 다른 런이 되도록 시드를 민다 (주소에 seed를 주면 첫 런은 항상 같다)
    this.run = new Run(app, app.character, app.seed + app.runs++ * 7919);
    this.bg = createBackground(this.run.world, this.run.zone + 1);
    bindRunSounds(app, this.run);
    // 이야기: 보스를 만났을 때(meet)와 쓰러뜨렸을 때(defeat). 대사는 플레이어 캐릭터의 story[보스 id]
    this.story = null;
    const queue = (kind) => (e) => { const lines = app.character.story?.[e.def.id]?.[kind]; if (lines?.length) this.story = { boss: e.def, lines, t: STORY_DELAY[kind] }; };
    this.run.events.on('bossSpawn', queue('meet'));
    this.run.events.on('bossDown', queue('defeat'));
    this.run.events.on('zoneStart', (w) => { this.bg = createBackground(w, this.run.zone + 1); });
  }
  enter() { this.app.input.setButtons(BUTTONS); }
  update(dt) {
    const { input, scenes } = this.app, g = this.run;
    const c = readControls(input);
    c.drag = input.takeDrag();
    const was = this.paused;
    if (c.pause) this.paused = !this.paused;
    else if (this.paused && tapSoundToggle(this.app, TOGGLE.x, TOGGLE.y)) { /* 소리만 바꾸고 계속 멈춰 있는다 */ }
    else if (this.paused && (c.tapped || c.confirm)) this.paused = false;
    if (was !== this.paused) sfx(this.app, 'select');
    this.app.audio.duck(this.paused);
    if (this.paused) return;
    g.update(dt, c);
    if (this.story && !g.p.dead && (this.story.t -= dt) <= 0) {
      const s = this.story; this.story = null;
      return scenes.push(new DialogueScene(this.app, this, s.boss, s.lines));
    }
    if (g.ended === 'zoneClear') { g.ended = null; scenes.push(new UpgradeScene(this.app, this)); }
    else if (g.ended) scenes.push(new ResultScene(this.app, this, g.ended === 'won'));
  }
  /** 강화 장면이 닫히며 부른다. */
  resume() { this.app.input.setButtons(BUTTONS); }
  draw() {
    const { ctx, ui, scenes } = this.app, g = this.run, live = scenes.top === this;
    ctx.save();
    if (g.shake > 0 && !this.paused) ctx.translate(Math.round(Math.sin(g.time * 90) * g.shake * 6), Math.round(Math.cos(g.time * 70) * g.shake * 6));
    this.bg.draw(ctx, g.time);
    g.draw();
    drawHitbox(g);
    ctx.restore();
    drawHud(this.app, g, { live: live && !this.paused });
    if (this.paused) {
      ui.dim(W, H, 0.7);
      ui.text('일시정지', W / 2, 210, { align: 'center', size: 22 });
      ui.text(this.app.input.touchSeen ? '화면을 눌러 계속' : 'Esc · 클릭으로 계속', W / 2, 246, { align: 'center', size: 9, color: '#d8c8e8' });
      drawSoundToggle(this.app, TOGGLE.x, TOGGLE.y);
    }
  }
  state() { return { screen: 'play', paused: this.paused, ...this.run.state() }; }
}
