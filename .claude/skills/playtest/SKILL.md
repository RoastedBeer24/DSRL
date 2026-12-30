---
name: playtest
description: DSRL 게임(Godot)을 가상 화면에 띄워 키·터치 입력을 넣고 스크린샷과 오류 로그로 확인한다. 게임 코드를 고친 뒤 실제 화면에서 동작을 확인할 때, 탄막 패턴이나 이펙트가 화면에서 어떻게 보이는지 볼 때, 버그를 재현할 때, 코옵을 두 창으로 시험할 때 쓴다.
---

# playtest — 실제 화면에서 확인하기

## 준비

- Godot 4.7.2 실행 파일이 필요하다. 기본 위치는 `/opt/godot/godot` (다르면 `GODOT=/경로` 로 지정).
  없으면 받는다: `https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`
- 그림·소리를 새로 넣었거나 처음이면 가져오기를 먼저 돌린다: `godot --headless --path . --import`

## 실행

```
scripts/run-test.sh "<단계;단계;…>" [창크기=540x960]
```

단계 (`game/core/tester.gd`):

| 단계 | 뜻 |
|---|---|
| `wait:초` | 기다린다 |
| `key:이름[:초]` | 키를 누른다 (Enter, Escape, Left, Shift, X …). 초를 주면 그동안 누르고 있는다 |
| `tap:x,y` | 게임 좌표(270×480)를 누른다 |
| `type:글자` | 글자를 입력한다 (콘솔·이름 입력. 콜론은 못 쓴다). 예: `key:QuoteLeft;type:/unlock all;key:Enter` |
| `touch` | 터치 기기처럼 동작시킨다 (화면 버튼이 나온다) |
| `flick:dx,dy` | 쓸기 (대시). 판정을 건너뛰고 대시 신호만 넣는다 |
| `swipe:x1,y1,x2,y2,누름,걸림[,손가락]` | 실제 터치 경로로 손가락을 대고 `누름`초 뒤 `걸림`초 동안 옮기고 뗀다 (게임 좌표). 쓸기 대시 판정 시험용 |
| `press:x,y,손가락` / `release:손가락` | 손가락을 대고 있기 / 떼기 |
| `move:x,y,손가락` | 대고 있는 손가락을 그 자리로 옮기기 (조이스틱 시험: `touch` 후 왼쪽 아래를 `press` 하고 `move`) |
| `shot:경로.png` | 창 전체를 저장한다 |
| `state` | 맨 위 장면의 상태를 `STATE {…}` 한 줄로 출력한다 |
| `call:이름` | 장면의 시험용 기능. 플레이: `god` 무적, `boss` 웨이브를 건너뛰고 보스, 세계 id(`youkai`·`dokkaebi`·`forest` 등) 그 세계 보스로 바로, `hurtboss` 보스 체력 30% 깎기, `killboss`, `final` 최종 구역으로, `fill` 게이지 채우기, `allup` 모든 강화 1단계, `fixed` 같은 세계·같은 웨이브로 구역 다시 시작(캐릭터 비교용), `beamhit`·`bullethit` 무적을 풀고 기체 위로 광선·탄 하나, `track` 기체가 보스(없으면 가까운 적) 아래를 따라감, `dash`, `die`, `ph1`·`ph2`·`ph3` 보스 체력을 그 페이즈 시작으로(0부터 센다: `ph1` 이 두 번째 페이즈), `bosshold` 보스가 피해를 안 입음(패턴을 오래 볼 때), `low` 보스 체력 8%(마지막 페이즈 바닥 패턴), `zb-<보스 id>` 그 구역 보스로 바로, `layers0~2` 구역에 따른 패턴 겹 수, `deep0~2` 심도의 보스 패턴 강화 단계, `dims-desert-scifi-youkai` 최종보스가 열 차원 순서 정하기, `zone-<구역 id>` 그 구역을 웨이브부터, `wave-<배치 이름>` 그 배치만(`content/waves.gd`), `weak` 내 공격을 약하게(적의 배치를 오래 볼 때), `envtouch` 구역 환경 물건을 기체에 닿게, `zonepick` 구역을 마친 것처럼 강화 화면, `bonus` 노히트 보상 하나, `won` 최종보스를 쓰러뜨린 것으로, `up-<카드 id>` 카드 달기, `midpick` 구역 중간 강화와 갈림길, `ways-forge+trade+rift` 다음 갈림길에 나올 길 정하기, `curse-<저주>`, `fork` 갈림길 화면 열기, `hidden` 히든 보스 구역으로 바로(`hidden-<세계 id 또는 보스 id>` 로 고른다. 예: `hidden-cyan_rift`, `hidden-ouroboros_rift`, `hidden-vedrfolnir_rift`). 로비: `host`, `browse`, `joinlocal`, `accept`, `reject`, `start` |
| `quit` | 끝낸다 |

예: 타이틀 → 출격 창 → 보통 → 출발 카드 → 보스까지 가서 한 장 찍기
```
scripts/run-test.sh "wait:1;key:Enter;wait:0.4;key:Enter;wait:1.2;key:Enter;wait:0.7;call:god;call:boss;wait:6;key:Backspace;wait:3;shot:/tmp/boss.png;state;quit"
```
(대화 장면은 Backspace 로 건너뛴다. Escape 는 플레이 중 일시정지다.)

## 확인하는 법

- 출력에서 `SCRIPT ERROR` 가 없는지 본다. 끝날 때 나오는 `leaked`, `ObjectDB`, ALSA 관련 줄은 강제 종료 때문이라 무시한다.
- 스크린샷은 **직접 열어서** 본다. 글자 겹침, 초상화 위치, 탄이 보이는지.
- 화면 배치는 창 크기를 바꿔 본다: PC 넓은 창 `1300x960`, 휴대폰 `540x1200` + `touch`.

## 코옵을 한 컴퓨터에서 시험하기

두 개를 따로 띄운다. 저장 폴더가 겹치지 않게 `XDG_DATA_HOME` 을 다르게 준다.

```
XDG_DATA_HOME=/tmp/h scripts/run-test.sh "wait:1;key:Down;key:Enter;wait:0.5;call:host;wait:5;call:accept;wait:1;call:start;wait:9;shot:/tmp/h.png;state;quit" &
XDG_DATA_HOME=/tmp/g scripts/run-test.sh "wait:2;key:Down;key:Enter;wait:0.5;call:browse;wait:2.5;state;call:joinlocal;wait:12;shot:/tmp/g.png;state;quit"
```

판을 시작하면 먼저 출발 카드 화면이 뜬다. `key:Enter` 로 하나 골라야 판이 움직인다(코옵은 두 창 모두).

실제 기기 두 대 사이의 연결(공유기, 방화벽, 안드로이드)은 여기서 확인할 수 없다. 사람이 직접 해 봐야 한다.

## 자동 업데이트 시험하기

`docs/ARCHITECTURE.md` 의 '자동 업데이트와 빌드' 참고. `tools/build_packs.gd` 로 묶음을 만들어 로컬 서버(`python3 -m http.server`)에 두고, `--export-pack` 으로 만든 pck 를 `godot --main-pack 파일.pck -- --manifest=http://127.0.0.1:포트/manifest.json` 으로 실행한다.
