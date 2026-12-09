/**
 * 소리: 효과음과 반복 음악 (Web Audio). 게임 내용을 모른다 — 이름과 주소만 받는다.
 * 브라우저는 첫 입력 전에는 소리를 막으므로, 첫 키·터치 때 자동으로 풀린다.
 */
export function createAudio({ save, xfade = 1.2 } = {}) {
  const AC = window.AudioContext || window.webkitAudioContext;
  const ctx = AC ? new AC() : null;
  const buffers = {}, lastAt = {}, lazy = {}, loading = {};
  let muted = !!save?.get('muted', false);
  let master, sfxBus, musicBus, track = null, want = null, wantVol = 1, held = false;
  if (ctx) {
    master = ctx.createGain(); master.gain.value = muted ? 0 : 1; master.connect(ctx.destination);
    sfxBus = ctx.createGain(); sfxBus.connect(master);
    musicBus = ctx.createGain(); musicBus.connect(master);
    const unlock = () => { if (!held && ctx.state !== 'running') ctx.resume().catch(() => {}); };
    addEventListener('pointerdown', unlock, true);
    addEventListener('keydown', unlock, true);
  }
  function startSource(tr, at, fadeIn) {
    const buf = buffers[tr.name], src = ctx.createBufferSource(), g = ctx.createGain();
    src.buffer = buf; src.connect(g); g.connect(tr.gain);
    const end = at + buf.duration;
    if (fadeIn) { g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(1, at + xfade); }
    g.gain.setValueAtTime(1, end - xfade); g.gain.linearRampToValueAtTime(0, end);
    src.start(at);
    tr.sources.push(src);
    tr.nextAt = end - xfade;   // 다음 반복은 끝부분과 겹쳐서 시작한다
  }
  function stopTrack(tr, fade) {
    const t = ctx.currentTime;
    tr.gain.gain.cancelScheduledValues(t);
    tr.gain.gain.setValueAtTime(tr.gain.gain.value, t);
    tr.gain.gain.linearRampToValueAtTime(0, t + fade);
    for (const s of tr.sources) { try { s.stop(t + fade + 0.05); } catch (e) { /* 이미 멈춤 */ } }
  }
  return {
    get ok() { return !!ctx; },
    get muted() { return muted; },
    setMuted(v) { muted = !!v; save?.set('muted', muted); if (ctx) master.gain.value = muted ? 0 : 1; },
    toggleMuted() { this.setMuted(!muted); return muted; },
    /** { 이름: 주소 } 를 불러와 둔다. 실패한 소리는 조용히 건너뛴다. */
    async load(map) {
      if (!ctx) return;
      await Promise.all(Object.entries(map).map(async ([name, url]) => {
        try {
          const data = await (await fetch(url)).arrayBuffer();
          buffers[name] = await new Promise((res, rej) => ctx.decodeAudioData(data, res, rej));
        } catch (e) { console.warn('소리를 불러오지 못했습니다: ' + name); }
      }));
    },
    /** { 이름: 주소 } 를 등록만 해 두고, 처음 쓰일 때(music) 불러온다. 큰 음악 파일용. */
    lazy(map) { Object.assign(lazy, map); },
    /** 효과음. minGap초 안에 같은 소리가 또 오면 건너뛴다 (겹쳐서 시끄러워지는 것을 막는다). */
    play(name, { volume = 1, minGap = 0.04, rate = 1 } = {}) {
      const buf = buffers[name];
      if (!ctx || !buf || ctx.state !== 'running') return;
      const t = ctx.currentTime;
      if (t - (lastAt[name] ?? -9) < minGap) return;
      lastAt[name] = t;
      const src = ctx.createBufferSource(), g = ctx.createGain();
      src.buffer = buf; src.playbackRate.value = rate; g.gain.value = volume;
      src.connect(g); g.connect(sfxBus); src.start();
    },
    /** 음악을 바꾼다 (null이면 끈다). 같은 곡이면 그대로 둔다. 실제 전환은 update에서 일어난다. */
    music(name, { volume = 1 } = {}) {
      want = name; wantVol = volume;
      if (name && !buffers[name] && lazy[name] && !loading[name]) { loading[name] = true; this.load({ [name]: lazy[name] }); }
    },
    /** 곧 쓸 음악을 미리 불러 둔다. */
    preload(name) { if (name && !buffers[name] && lazy[name] && !loading[name]) { loading[name] = true; this.load({ [name]: lazy[name] }); } },
    /** 매 갱신마다 부른다. 곡 전환과 반복 재생을 처리한다. */
    update() {
      if (!ctx || ctx.state !== 'running') return;
      const t = ctx.currentTime;
      if ((track?.name ?? null) !== (want && buffers[want] ? want : null)) {
        if (track) stopTrack(track, 0.6);
        track = null;
        if (want && buffers[want]) {
          track = { name: want, gain: ctx.createGain(), sources: [], nextAt: 0 };
          track.gain.gain.value = wantVol;
          track.gain.connect(musicBus);
          startSource(track, t + 0.05, false);
        }
      }
      if (track && t > track.nextAt - 0.25) { startSource(track, track.nextAt, true); if (track.sources.length > 3) track.sources.shift(); }
    },
    /** 음악만 잠시 줄인다 (일시정지 화면 등). */
    duck(on) { if (ctx) musicBus.gain.setTargetAtTime(on ? 0.3 : 1, ctx.currentTime, 0.08); },
    /** 화면이 가려지면 전부 멈추고, 돌아오면 잇는다. */
    hold(on) { if (!ctx) return; held = on; if (on) ctx.suspend().catch(() => {}); else ctx.resume().catch(() => {}); },
  };
}
