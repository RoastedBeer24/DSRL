// 진입점: 엔진 부품을 조립하고 첫 장면을 올린다.
import { createLoop } from './engine/loop.js';
import { fitCanvas } from './engine/display.js';
import { Input } from './engine/input.js';
import { Scenes } from './engine/scenes.js';
import { createUi } from './engine/ui.js';
import { createSave } from './engine/save.js';
import { createAudio } from './engine/audio.js';
import { W, H, STEP, FONT, FONT_SMALL, SAVE_PREFIX, DOUBLE_TAP } from './game/config.js';
import { loadSounds } from './game/sound.js';
import { loadGame } from './game/assets.js';
import { CHARACTERS } from './content/index.js';
import { TitleScene } from './game/scenes/title.js';

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
fitCanvas(canvas, W, H);

const seedParam = Number(new URLSearchParams(location.search).get('seed'));

const save = createSave(SAVE_PREFIX);
const audio = createAudio({ save });
loadSounds(audio);   // 소리는 기다리지 않는다. 다 읽히면 그때부터 난다

loadGame().then(({ A, S }) => {
  // 장면들이 함께 쓰는 것들
  const app = {
    ctx, A, S,
    input: new Input(canvas, W, H),
    scenes: new Scenes(),
    ui: createUi(ctx, { font: FONT, fontSmall: FONT_SMALL }),
    save, audio,
    seed: seedParam || (Date.now() & 0xffffff) + 1,
    runs: 0, time: 0,
    character: CHARACTERS[0],   // 캐릭터 선택 화면이 생기면 거기서 바꾼다
  };
  app.input.doubleTapTime = DOUBLE_TAP.time; app.input.doubleTapDist = DOUBLE_TAP.dist;
  const loop = createLoop({
    step: STEP,
    update(dt) {
      app.time += dt;
      if (app.input.hit('KeyM')) audio.toggleMuted();
      app.scenes.update(dt);
      audio.update();
      app.input.endStep();
    },
    draw() { ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.imageSmoothingEnabled = false; app.scenes.draw(); },
  });
  app.scenes.set(new TitleScene(app));
  document.addEventListener('visibilitychange', () => { const s = app.scenes.top; if (document.hidden && 'paused' in s) s.paused = true; audio.hold(document.hidden); });
  loop.start();

  // 개발·플레이테스트용 훅 (.claude/skills/playtest 참고)
  window.__dsrl = {
    app,
    get run() { return app.scenes.stack.find((s) => s.run)?.run; },
    advance: (ms) => loop.advance(ms),
    state: () => app.scenes.top.state?.() ?? { screen: 'title' },
  };
}).catch((e) => {
  ctx.fillStyle = '#fff';
  ctx.fillText('불러오기 실패: ' + e.message, 8, 20);
  console.error(e);
});
