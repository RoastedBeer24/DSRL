// 소리 배치: 어떤 사건에 어떤 효과음·음악을 트는가. 음량은 config.js의 SOUND.
// assets/audio/ 의 mp3는 전부 자동으로 읽는다. 파일 이름이 곧 소리 이름이다 (music-* 는 음악).
import { SOUND } from './config.js';

const files = import.meta.glob('../../assets/audio/*.mp3', { eager: true, import: 'default' });

export function loadSounds(audio) {
  const now = {}, later = {};
  for (const [path, url] of Object.entries(files)) {
    const name = path.split('/').pop().replace('.mp3', '');
    (name.startsWith('music-') ? later : now)[name] = url;   // 음악은 크므로 쓰일 때 불러온다
  }
  audio.lazy(later);
  return audio.load(now);
}

/** 효과음 하나. 음량은 SOUND.sfx에서 찾는다. */
export function sfx(app, name, o) { app.audio.play(name, { volume: SOUND.sfx[name] ?? 0.5, ...o }); }
/** 음악 이름: 'title', 'world-<세계 id>', 'boss-<보스 id>'. 파일은 assets/audio/music-<이름>.mp3 */
export function music(app, name) { app.audio.music(name ? 'music-' + name : null, { volume: SOUND.music }); }
const worldMusic = (w) => w.music || 'world-' + w.id;

/** 런의 사건에 소리를 붙인다. */
export function bindRunSounds(app, g) {
  music(app, worldMusic(g.world));
  const on = (ev, fn) => g.events.on(ev, fn);
  on('zoneStart', (w) => { music(app, worldMusic(w)); app.audio.preload('music-boss-' + w.boss.id); });
  on('bossWarn', () => { music(app, null); sfx(app, 'warn'); });
  on('bossSpawn', (e) => music(app, 'boss-' + e.def.id));
  on('kill', (e) => { if (!e.boss) sfx(app, 'pop', { minGap: 0.06, rate: 0.92 + Math.random() * 0.16 }); });   // 소리 높낮이만 바꾸는 것이라 g.rng를 쓰지 않는다
  on('bossDown', () => { music(app, null); sfx(app, 'boom'); });
  on('zoneClear', () => sfx(app, 'clear'));
  on('playerHit', () => sfx(app, 'hurt'));
  on('playerDown', () => { music(app, null); sfx(app, 'boom'); });
  on('burst', () => sfx(app, 'burst'));
  on('gaugeFull', () => sfx(app, 'ready'));
  on('upgrade', () => sfx(app, 'powerup'));
}

// 소리 켬/끔 글자 버튼 (제목·일시정지 화면). 키보드는 어디서나 M.
const TOGGLE = { w: 64, h: 16 };
export function drawSoundToggle(app, x, y) {
  const m = app.audio.muted;
  app.ui.panel(x, y, TOGGLE.w, TOGGLE.h, m ? '#7a6a8a' : '#ffe46a', '#1e1630');
  app.ui.text(m ? '소리 끔' : '소리 켬', x + TOGGLE.w / 2, y + 3, { size: 9, align: 'center', color: m ? '#b8a8c8' : '#ffffff' });
}
/** 이번 갱신의 누르기 중 버튼 위의 것이 있으면 소리를 켜고 끄고 true. */
export function tapSoundToggle(app, x, y) {
  const hit = app.input.taps.some((t) => t.x >= x - 4 && t.x <= x + TOGGLE.w + 4 && t.y >= y - 4 && t.y <= y + TOGGLE.h + 4);
  if (hit) { app.audio.toggleMuted(); sfx(app, 'select'); }
  return hit;
}
export const SOUND_TOGGLE_W = TOGGLE.w;
