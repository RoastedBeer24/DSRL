// 구역 진행: 시작 연출 → 웨이브 → 보스 예고 → 보스 → 돌파. 끝나면 g.ended에 결과를 남긴다.
import { ZONES, WAVES_PER_ZONE, INTRO_TIME, DIFF_SCALE } from '../config.js';
import { WORLDS, FINAL } from '../../content/index.js';
import { pickWaves } from '../../content/waves.js';
import { spawnEnemy, spawnBoss } from './foes.js';

export function beginZone(g) {
  g.isFinal = g.zone >= ZONES;
  g.zones = ZONES;
  g.diff = 1 + g.zone * DIFF_SCALE;
  // 구역마다 등장 세계를 그때그때 무작위로 뽑는다 (확정 사양)
  g.world = g.isFinal ? FINAL : WORLDS[Math.floor(g.rng() * WORLDS.length)];
  g.queue = g.isFinal ? [] : pickWaves(g.rng, g.zone, WAVES_PER_ZONE, g.world.waves);
  g.spawner = null; g.waveT = 0.5; g.phase = 'intro'; g.pt = 0;
  g.events.emit('zoneStart', g.world);
}

export function updateDirector(g, dt) {
  g.pt += dt;
  if (g.p.dead && g.phase !== 'dying') { g.phase = 'dying'; g.pt = 0; }
  if (!g.boss && g.phase === 'boss') { g.phase = 'clear'; g.pt = 0; g.events.emit('zoneClear'); }

  if (g.phase === 'intro' && g.pt > INTRO_TIME) {
    if (g.queue.length) g.phase = 'waves';
    else { spawnBoss(g, g.world.boss); g.phase = 'boss'; }
    g.pt = 0;
  } else if (g.phase === 'waves') {
    if (g.spawner) {
      const s = g.spawner;
      s.t -= dt;
      if (s.t <= 0) { spawnEnemy(g, s.w, s.i++, s); s.t += s.w.gap; }
      if (s.i >= s.w.n) { g.spawner = null; g.waveT = 4.2; }
    } else {
      g.waveT -= dt;
      // 화면이 비면 다음 웨이브를 당겨 온다
      if (g.waveT <= 0 || (g.foes.length === 0 && g.waveT < 3.4)) {
        if (g.queue.length) g.spawner = { w: g.queue.shift(), i: 0, t: 0, baseX: 36 + g.rng() * (g.W - 72) };
        else if (g.foes.length === 0 || g.waveT < -5) { g.phase = 'warn'; g.pt = 0; g.events.emit('bossWarn'); }
      }
    }
  } else if (g.phase === 'warn' && g.pt > 1.8) {
    spawnBoss(g, g.world.boss); g.phase = 'boss'; g.pt = 0;
  } else if (g.phase === 'clear' && g.pt > 2.4) {
    g.ended = g.isFinal ? 'won' : 'zoneClear';
  } else if (g.phase === 'dying' && g.pt > 1.5) {
    g.ended = 'lost';
  }
}
