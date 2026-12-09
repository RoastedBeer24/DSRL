# DSRL 코드 구조

코드는 세 층으로 나뉜다. 아래 층은 위 층을 모른다.

```
src/
  main.js        진입점. 엔진 부품을 조립하고 첫 장면을 올린다
  engine/        범용 엔진. 이 게임의 내용(무녀, 요괴, 버스트 등)을 전혀 모른다
  game/          이 게임의 규칙과 시스템
  content/       데이터: 캐릭터, 세계, 적, 탄막 패턴, 강화
fx/dsrl/         pixelfx 이펙트 원본 (scripts/bake-fx.sh 가 assets/fx/ 로 굽는다)
assets/          그림, 이펙트 시트, 글꼴
```

의존 방향은 `content → game → engine` 한쪽뿐이다. 예외로 `game/`은 `content/index.js`(등록 목록)를 읽는다.

## engine/ — 범용 엔진

| 파일 | 하는 일 |
|---|---|
| `loop.js` | 고정 간격(1/60초) 갱신 루프. `advance(ms)`로 수동 진행(플레이테스트용) |
| `display.js` | 내부 해상도를 기기 픽셀 기준 정수 배율로 확대 |
| `input.js` | 키보드, 포인터(터치·마우스), 드래그 이동량, 화면 버튼 |
| `scenes.js` | 장면 스택. 맨 위만 갱신하고 아래부터 전부 그린다 |
| `events.js` | 이벤트 버스 |
| `assets.js` | 이미지·글꼴 로더, pixelfx 시트 재생, 시트를 방향별로 돌려 그리기(`drawFxRot`) |
| `audio.js` | 효과음과 반복 음악 (Web Audio). 첫 입력 때 풀림, 음소거 저장 |
| `pixel.js` | 코드로 도트를 그리는 도구 (외곽선, 회전 탄, 흰 실루엣) |
| `ui.js` | 도트 글꼴 글자, 패널 |
| `save.js` | 브라우저 저장소 래퍼 |
| `util.js` | 수학, 시드 난수 |

## game/ — 규칙과 시스템

| 파일 | 하는 일 |
|---|---|
| `config.js` | **모든 수치.** 확정 사양과 임시값을 나눠 적는다. 밸런스는 여기와 콘텐츠 파일만 고친다 |
| `controls.js` | 키 배치와 화면 버튼. 입력을 게임 동작으로 바꾸는 유일한 곳 |
| `assets.js` | 에셋 로딩. `assets/fx/`와 콘텐츠가 가리키는 그림을 자동으로 읽는다 |
| `sound.js` | 소리 배치. `assets/audio/*.mp3`를 자동으로 읽고, 런의 이벤트에 효과음·브금을 붙인다 |
| `sprites.js` | 공용 코드 도트: 적 탄 모양·색, UI 아이콘 |
| `run.js` | **런 한 판의 상태와 콘텐츠용 기능(`g`).** 갱신·그리기 순서도 여기서 정한다 |
| `systems/director.js` | 구역 진행: 시작 연출 → 웨이브 → 보스 → 돌파 |
| `systems/player.js` | 이동, 저속, 버스트 발동, 스프라이트 애니메이션 |
| `systems/shots.js` | 플레이어 탄 (유도, 관통, 탄 지우기 등을 필드로 지정) |
| `systems/foes.js` | 적·보스 등장과 움직임 종류(`MOVES`) |
| `systems/bullets.js` | 적 탄 이동, 피격·스침 판정 |
| `systems/background.js` | 세계별 배경 |
| `systems/hud.js` | 체력, 점수, 게이지, 보스 체력, 구역 연출, 터치 버튼 |
| `scenes/` | `title` 제목, `play` 플레이, `dialogue` 보스 대화, `upgrade` 강화 선택, `result` 결과 |

### `g` — 콘텐츠가 쓰는 기능 (`game/run.js`)

캐릭터·세계·강화 코드는 런 객체를 `g`로 받아 아래 것만 쓴다. 시스템 내부를 직접 건드리지 않는다.

- 상태: `g.p`(플레이어), `g.foes`, `g.bul`, `g.shots`, `g.up`(강화 단계), `g.mods`(배율), `g.zone`, `g.diff`, `g.world`, `g.rng()`, `g.dt`, `g.time`, `g.kit`(캐릭터 전용 상태)
- 동작: `g.shoot()` 적 탄, `g.addShot()` 플레이어 탄, `g.addFx()` 이펙트, `g.hurt()`, `g.kill()`, `g.gain()` 게이지, `g.clearBullet()`, `g.clearAll()`, `g.clearRing()`, `g.nearest()`, `g.hitPlayer()`
- 이벤트(`g.events.on(이름, 함수)`): `zoneStart`, `bossWarn`, `bossSpawn`, `bossDown`, `zoneClear`, `gaugeFull`, `kill`, `bulletCleared`, `graze`, `playerHit`, `playerDown`, `burst`, `upgrade`

게임 로직의 무작위는 반드시 `g.rng()`를 쓴다. 그래야 같은 시드에서 같은 런이 재현된다.

## content/ — 데이터

`worlds/`와 `characters/`는 **파일을 추가하면 자동 등록된다** (`content/index.js`). 다른 파일을 고칠 필요가 없다.

## 자주 하는 작업

| 하고 싶은 일 | 고칠 곳 |
|---|---|
| 세계 추가 | `content/worlds/새이름.js` 추가 (기존 파일을 복사해 시작) |
| 적 추가·수정 | 그 세계 파일의 `sprites`와 `enemies` |
| 임시 적 그림을 AI 도트로 교체 | 그림을 `assets/enemies/`에 넣고, 세계 파일 `sprites`의 항목을 `{ url: 가져온_이미지 }`로 바꾼다 |
| 보스 패턴 추가·수정 | 세계 파일 `boss.phases`. 도구는 `content/patterns.js` |
| 보스 그림·초상화 교체 | `assets/bosses/`에 `<id>-sheet.png`·`.json`, `<id>-portrait-<표정>.png`. `content/boss-assets.js`가 이름으로 묶는다 |
| 이야기(대화) 추가·수정 | 플레이어 캐릭터 파일의 `story[보스 id].meet / .defeat`. 장면은 `game/scenes/dialogue.js` |
| 브금 교체 | `assets/audio/music-title.mp3`, `music-world-<세계 id>.mp3`, `music-boss-<보스 id>.mp3`. 세계 파일에 `music`을 적으면 그 곡을 쓴다 |
| 탄 모양·색 추가 | `game/sprites.js`의 `BULLET_SHAPES` / `BULLET_COLORS` |
| 적 움직임 종류 추가 | `game/systems/foes.js`의 `MOVES` |
| 웨이브 구성 변경 | `content/waves.js` (세계별로 다르게 하려면 세계 파일에 `waves`) |
| 캐릭터 추가 | `content/characters/새이름.js` 추가. 그림, 능력치, 무기, 버스트, 강화를 그 파일이 전부 가진다 |
| 강화 추가 | 캐릭터 전용은 캐릭터 파일의 `upgrades`, 공용은 `content/upgrades.js` |
| 이펙트 추가 | `fx/dsrl/이름.js` 작성 → `scripts/bake-fx.sh 이름` → 코드에서 `g.addFx('이름', x, y)` |
| 수치 조정 | `game/config.js` (전체 규칙), 콘텐츠 파일 (개별 적·무기) |
| 조작 변경 | `game/controls.js` |
| 화면(장면) 추가 | `game/scenes/`에 장면을 만들고 `app.scenes.push()` 또는 `set()` |
| 효과음·브금 추가·교체 | mp3를 `assets/audio/`에 넣고(브금은 `music-이름.mp3`) `game/sound.js`에서 이벤트에 붙인다. 음량은 `config.js`의 `SOUND` |
| 차원석 획득량 | `config.js`의 `STONES`. 계산은 `scenes/result.js`, 저장 키는 `stones` |
| 방향이 있는 탄 이펙트 | `fx/dsrl/`에 오른쪽을 보게 만들어 굽고, 캐릭터 파일에서 `g.drawFxRot(시트, 프레임, 각도, x, y)` |
| 업적 등 새 시스템 | `g.events`를 구독하는 모듈을 추가한다 (`game/sound.js`가 예). 기존 시스템은 고치지 않는다 |

## 실행

```bash
npm install
npm run dev        # 개발 서버
npm run build      # dist/ 에 배포용 빌드
npm run bake-fx    # 이펙트 시트 다시 굽기
```

주소 뒤에 `?seed=숫자`를 붙이면 첫 런이 항상 같게 나온다. 개발용 훅은 `window.__dsrl` (`advance(ms)`, `state()`, `run`, `app`)이고, `__dsrl.run.god = true`로 무적이 된다.
