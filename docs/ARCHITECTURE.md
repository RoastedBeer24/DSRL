# 코드 구조

Godot 4(GDScript) 프로젝트다. 게임 화면은 노드를 쌓지 않고 **270×480 한 장에 코드로 직접 그린다**(즉시 그리기). 장면은 Godot 씬 파일이 아니라 `update(dt)`·`draw(c)` 를 가진 스크립트 객체다.

## 층

| 층 | 폴더 | 아는 것 |
|---|---|---|
| 시작 | `boot/` | 자동 업데이트만. 게임 본체를 모른다 |
| 뼈대 | `game/main.gd`, `game/core/` | 화면 배치, 입력, 소리, 저장, 그리기 도구, 통신. 게임 내용을 모른다 |
| 규칙 | `game/run/` | 런 한 판: 구역 진행, 플레이어, 적, 탄, 피격, 강화, 코옵 동기화 |
| 내용 | `game/content/` | 캐릭터, 구역(적·보스 패턴), 강화, 대사. `g`(런)의 기능만 쓴다 |
| 화면 | `game/scenes/` | 제목, 플레이·HUD, 대화, 강화, 결과, 일시정지, 설정, 로비, 보스 도감, 상점, 버스트 컷인 |

규칙:
- `class_name` 과 autoload 를 쓰지 않는다. 스크립트는 `const X = preload("res://…")` 로 잇는다 (업데이트 묶음으로 스크립트를 바꿔 끼우기 위해서다).
- 람다(`func(…): …`)를 든 객체를 `static var` 에 담아 둔 채 끝내지 않는다. 엔진이 스크립트를 먼저 치운 뒤 람다를 지우다 메모리 오류로 죽는다(종료 코드 134). 구역·캐릭터 객체는 `Content.release()` 가 비운다: 게임은 `main.gd` 의 `_exit_tree` 에서, `index.gd` 를 쓰는 개발 스크립트는 `quit()` 바로 앞에서 부른다.
- 수치는 `game/core/cfg.gd` 와 콘텐츠 파일에만 둔다.
- 게임 로직의 무작위는 `g.rng` 만 쓴다.

## 화면이 그려지는 길

```
main.gd (Control, 창 전체)
 ├ SubViewport 540×960 (cfg DENSITY 2: 아래 세 층을 2배로 키워 270×480 좌표 그대로 그린다)
 │   ├ under_layer (layer.gd, z -2)  바탕색 + ui.under (전장 배경)
 │   ├ glow_layer  (layer.gd, z -1)  ui.glow 를 더하기 합성으로: 빛 번짐(블룸)
 │   └ screen.gd   (z 0)  draw_game(): 장면 스택을 아래부터 차례로 draw(c)
 ├ TextureRect  위 화면을 정수 배율(또는 화면 맞춤)로 확대
 └ overlay.gd   창 해상도로 그리는 것: 초상화(256 원본 그대로), 터치 버튼
```

- `main.layout()` 이 창 크기에 맞춰 배율과 위치를 정한다. PC 는 가운데, 모바일은 위쪽에 붙이고 남는 아래 공간에 터치 버튼을 둔다.
- 초상화는 `ui.portrait()` 로 그린다. 틀은 게임 화면에, 그림은 `ui.hires` 에 쌓였다가 overlay 가 창 해상도로 그린다.
- 고정 간격 갱신(1/60초): `main._process` → `_step()` → 맨 위 장면의 `update()`.
- **2배 밀도 그림:** 게임 화면은 2배 밀도로 그려지므로 반 픽셀까지 보인다. 시트 `.json` 에 `"density": 2` 를 적으면 그 그림을 절반 크기로 그려 세부가 산다(같은 화면 크기, 두 배 해상도). 캐릭터는 `frameWidth/frameHeight` 칸을 가운데 맞춰 그리므로 칸이 32×48(×밀도)보다 커도 된다(기울임·버스트 여유). 그리는 자리·칸은 `assets.gd` 의 `char_src`·`char_dst`·`boss_src`·`boss_size` 로만 구한다. 그림 한 장은 가로·세로 `C.TEX_MAX`(8192) 안에 둔다(그보다 큰 텍스처를 못 쓰는 안드로이드 기기가 있다): 넘는 보스 시트는 `scripts/fold-sheet.py` 가 여러 줄로 접고 json 에 `cols` 를 적으며, 빛 번짐 그림(`make-glow.py`)도 같은 규칙으로 줄을 바꾼다. 도감처럼 몸에 맞춰 키울 때는 `boss_body`(대기 첫 칸의 실제 그림 범위). 밀도가 없는 시트는 예전처럼 1배로 그린다.
- 장면 스택은 아래부터 다 그린다. 화면을 다 덮는 장면은 `var opaque := true` 를 두면 그 아래 장면을 건너뛴다(도감 목록·패턴 미리보기).

## 런 (`game/run/run.gd`)

런 객체 `g` 하나가 한 판의 상태를 전부 가진다. 콘텐츠는 아래만 쓴다.

| 기능 | 설명 |
|---|---|
| `g.shoot(x, y, ang, sp, "모양:색", o)` | 적 탄. o: `av` 휘기, `acc`·`max` 가속, `home`·`home_t` 유도, `bounce` 튕김, `fuse`·`on_fuse` 터짐, `tag` 이름(아래 `morph` 로 한꺼번에 바꾼다), `ghost` 초 — 생긴 뒤 그동안은 흐리고 판정(맞음·스침)이 없다. **가만히 생기는 탄(결정 격자 등)은 반드시 `ghost` 로 예고한다. 경고 없는 즉발 탄은 두지 않는다** (확정). 안전장치: 기체 `C.SPAWN_SAFE` 안에 생기는 탄은 `ghost` 를 정하지 않았거나 더 짧게 정했어도 적어도 `C.SPAWN_GHOST` 초 동안 흐리게 맺힌다(표식 자리에서 터지는 파편에 바로 맞지 않게). 날아가 자리를 잡는 탄(주머니·별자리 별)도 이동하는 동안은 `ghost` 로 둔다 |
| `g.morph(tag, o)` | 이름이 붙은 탄을 한꺼번에 둔갑시킨다(게스트에도 알린다). o: `blink` 깜빡임만(예고), `kind`, `sp`, `aim`, `ang`, `dang`, `av`, `wa`, `acc`·`max`, `stop`, `ntag` 새 이름, `split`·`spread` 갈라지기, `wx` 바람만 바꾸기(그 탄의 멈춤·방향은 그대로. 리베타 난기류가 이름 `Rw` 탄 전부에 옆바람을 넣었다 뺀다) |
| `g.announce(글, 색, 초)` | 화면 가운데 큰 글자 알림. 게스트에도 알린다. **보스 패턴의 예고 글자(윷 결과, 계절 이름 등)로는 쓰지 않는다** (사용자 결정) |
| `g.floor_y()` | 플레이어가 내려갈 수 있는 가장 아래 (용암이 차오르면 올라간다) |
| `g.beam(x, y, ang, o)` | 예고 뒤 나가는 광선. o: `warn`, `life`, `width`, `color`, `len` 길이(선분 광선), `vx` 옆으로 움직임(조여 오는 벽), `style` `"vine"`·`"fire"`(덩굴·불의 벽 그림). 예고 띠는 속을 옅게, 테두리를 또렷하게 그려 실제 광선(흰 심지)과 구분한다. 폭 30 넘는 띠(문·벽)는 속을 더 옅게 해 안의 탄과 기체를 가리지 않는다. 폭이 `C.BEAM_WIDE` 넘는 광선은 켜졌을 때도 속을 비치게 하고 흰빛은 테두리에만 둔다. 예고가 `C.BEAM_MANY` 개 이상 겹치면 먼저 켜질 것만 강조한다. 깜빡임은 초당 3번을 넘기지 않는다. 판정 폭과 그림 폭은 `g.beam_w(b)` 하나로 같이 구한다(광선은 끝으로 갈수록 가늘어지고, 불·덩굴벽은 켜질 때 벌어진다). `"water"` 물의 문은 반투명. `"x-…"` 로 시작하는 모양은 `draw.gd` 가 그리지 않는다(보스의 `"draw"` 훅이 이 광선을 보고 직접 그린다): `life` 0 이면 판정 없는 '그림 운반 표시', `life` 가 있으면 그 자리가 판정이다(스칼렛 `x-galleon`·`x-sloop`·`x-parrot`. 마이트 석판 `x-mt-tab:<기호>:<판결 시각>`·봉인 `x-mt-seal`·수수께끼 `x-mt-rid:<문제>:<보기>:<답 칸>:<공개>:<판결>`·천칭 `x-mt-scale:<기운 쪽>:<양쪽 무게>` 은 그림 운반, 낙인 `x-mt-stamp` 만 `life` 0.12 로 판정이 있다. 메아리 잔상 `x-meari-echo`, 스카디 조준경 `x-scope`·잠긴 표적 `x-lock` 은 그림 운반. 아우렐리아 거울 금화 `x-au-mir`·금화 더미 윤곽 `x-au-heap`·숨결 부채꼴 `x-au-breath`·동전 떨어질 자리 `x-au-toss` 는 그림 운반. 아스모 검열 띠 `x-asmo-censor` 와 웅덩이 판정 토막 `x-asmo-hit`(가운데에서 0·45·90·135도 토막 넷이 둥근 판정을 이룬다. 그리지 않는다)은 `life` 가 있어 판정이 있고, 떨어질 자리 `x-asmo-land`·웅덩이 `x-asmo-pool`·새끼 예고 `x-asmo-bud`·책장 `x-asmo-page`·책갈피 `x-asmo-mark` 는 그림 운반. 멜리사 벌집판 테두리 `x-ml-comb:<열>:<줄>:<칸 반지름>:<굳는 때>` 는 그림 운반(첫 칸 자리가 광선 자리), 독침 창 `x-ml-lance` 는 `life` 0.22 로 판정이 있다). 광선이라 게스트에게 그대로 가고 버스트로 지워지지 않으며 봇도 위험으로 본다. 예고(`warn`)가 0 인 광선은 나갈 때 번쩍임이 붙지 않는다 |
| `g.add_shot({...})` | 플레이어 탄. `owner`(플레이어 번호)와 `draw` 필수 |
| `g.hurt(e, dmg, owner, src)` / `g.nearest(x, y)` | 적에게 피해(호스트만. `src` 는 `"main"`·`"sub"`·`"burst"`·`"dash"`, 공용 강화가 갈래를 가린다) / 가장 가까운 적(적 정의에 `nohome` 이 있는 돌진형 졸개·덫은 건너뛴다) |
| `g.summon_ok()` | 보스가 졸개를 새로 불러도 되는가(호스트): 부른 졸개(move `"hold"`, `nohome` 아님)가 하나도 없고 마지막 졸개가 사라진 지 `C.SUMMON.gap` 초가 지났다. 졸개를 부르는 패턴은 모두 이것으로 막는다 |
| `g.stun(e, t)`, `g.slow(e, t, k)`, `g.vuln(e, t, k)` | 적 상태(호스트만, 게스트에 `fs` 로 알림): 묶음(멈추고 공격 안 함. 보스는 안 묶임), 느림(보스는 `C.FOE_ST.boss_slow` 까지), 취약(받는 피해 +k) |
| `g.slow_bullets(t, k)` | 화면의 적 탄을 잠시 느리게 |
| `g.add_decoy(x, y, t)` | 미끼(적 탄이 조준하는 대상). 돌려받은 사전의 `x`·`y`·`t` 를 콘텐츠가 고친다 |
| `g.block_bullet(b)` | 캐릭터가 탄을 막을 때 (양쪽에서 동작) |
| `g.hold_bullets(list, t, cap)` | 정한 탄들만 t 초 동안 cap(초당 거리)보다 빨리 못 가게 붙든다. 0 이면 멈춤. 게스트에도 같은 탄을 같은 자리로 알린다(상제의 뜰·구름). 오래 붙들려면 조금씩 되풀이해 부른다 |
| `g.clear_bullet(b)`, `g.clear_ring(...)`, `g.drop_bullets(list)` | 탄 지우기. `drop_bullets` 는 정한 탄만 점수·터짐 없이(파순의 시드는 꽃잎) |
| `g.add_fx("이름", x, y)` | 이펙트 (`assets/fx/`) |
| `g.spawn_enemy(key, x, y, move, 구역 id)` | 보스가 졸개를 부를 때. `move` "hold" 면 웨이브에 안 섞이고 보스가 쓰러질 때 같이 사라진다. 점수·하트·처치 게이지를 주지 않는다(`kill`). 수 제한은 콘텐츠가 센다(순찰 안드로이드 드론, 츠즈라 새끼 거미, 홍란 주머니, 그슨대 분신, 문어 마법서, 불사조 새끼, 꼬마 버섯, 스칼렛 미믹 상자, 리베타 낙하산 병사·윙맨 드론, 엔쥬 저승사자, 스카디 흰 늑대, 멜리사 일벌 근위병). 적 정의는 구역 파일(`temple.gd` 의 `mimic`, `clockwork.gd` 의 `paratrooper`·`wingdrone`, `underworld.gd` 의 `saja`), 움직임·사격은 보스 파일(`scarlet.gd`·`rivetta.gd`·`enju.gd`). 스카디 흰 늑대(`aurora.gd` 의 `skadiwolf`)는 가장자리에서 예고한 길로 화면을 가로질러 돌진하므로 적 `fire` 대신 보스 페이즈가 매 걸음 직접 움직인다(`skadi.gd` 의 `_wolf_step`: in → aim → run → rest …, `f.v.life = 0` 이면 다음 걸음에 사라진다). 스카디 덫(`skaditrap`)도 졸개다: 쏴서 부술 수 있고, 정의의 `"nocontact": true` 라 몸에 닿아도 맞지 않는다(`run.gd` 의 몸 충돌이 이 표시를 본다). 닫힘은 `_trap_step`. 늑대 적 그림 `assets/enemies/skadiwolf.png` 는 투명한 2×2 자리표이고, 실제 그림(이펙트 `skadi-wolf`)은 보스 `"draw"` 훅이 늑대 자리에 그린다(`bank`·`bank_x` 로 방향, `flash` 로 맞은 번쩍임). 멜리사 일벌 근위병(`forest.gd` 의 `mlbee`)도 같은 방식이다(움직임은 `melissa.gd` 의 `_bee_step`: in → aim → run, 정찰 scout, 빠짐 out. `f.v.life = 0` 이면 사라진다). 적 그림은 투명한 자리표 `skadiwolf` 를 같이 쓰고, 실제 그림(이펙트 `melissa-bee`, 앞모습)은 보스 `"draw"` 훅이 일벌 자리에 그린다(위치 변화로 방향을 구해 게스트도 같게. 빨리 날 때 그림의 아래가 앞). 잡히면 정의의 `death` 가 `melissa-beepop`. 적의 `fire` 는 `e.y` 가 8 보다 크고 `H * 0.68` 보다 작을 때만 불리므로 화면 위에서 스스로 내려오는 졸개는 y 8 아래에서 시작하지 않는다 |
| `g.boss_attack(e, 모션)` | 보스 공격 모션. 모션 이름을 주면 페이즈와 상관없이 그 모션(패턴마다 다른 모션). 안 주면 시트에 `attack2`·`attack3`… 이 있으면 그 페이즈의 공격 모션을 쓴다. 또 `shift`(페이즈 전환 동안 반복), `down`(쓰러질 때 한 번, 물러날 때도 마지막 칸)이 있으면 자동으로 쓴다 (`run.gd` 의 `boss_anim`·`boss_frame`). 캐릭터 시트의 `burst` 는 버스트를 쓸 때 한 번 (`burst_anim`) |
| `g.on("사건", fn)` | kill, bossSpawn, bossShift, bossDown, bossGone, zoneStart, zoneClear, playerHit, ward(수호 결계가 막음), burst, dash, upgrade, bulletCleared … |
| `g.target_for(x, y)` | 가장 가까운 플레이어 |

갱신 순서: 구역 진행 → 플레이어 → 탄 지우는 고리 → 적 → 플레이어 탄 → 적 탄 → 광선 → 이펙트.

보스 상태: `enter`(등장, 무적) → `fight` ⇄ `shift`(페이즈 전환, 무적) → `down`(쓰러짐. 격파 대화가 끝날 때까지 남는다) → `leave`(물러남).
`fight` 중이어도 화면 밖에 나가 있으면 무적이다(`boss_invuln(e)` = `e.state != "fight" or foe_away(e) or e.v.dodge > e.t` — 뒤의 것은 보스의 회피: 패턴이 `e.v.dodge` 에 무적이 끝날 시각(`e.t` 기준)을 적는다. 균열의 시안이 쓴다(`rift_scifi.gd` `dodge_step`). 게스트는 `e.v` 를 모르므로 체력 막대의 무적 색은 호스트 화면에만 나오고, 잔상·윤곽은 표시 광선 `"x-dodge"` 를 보고 양쪽이 그린다, 아래 '화면 밖으로 나가는 보스'). `down` 상태의 보스가 화면 밖·가장자리에 있었으면 화면 안(x 40~W-40, y 50~H/2)으로 끌려 들어와 쓰러지는 모습이 보인다.

## 심도·저주·배지·연습·판 기록

- **심도:** `Run.new(..., opt)` 의 `opt.depth`. `Run.depth_rules(d)` 가 `cfg.gd` DEPTH 표를 모아 `g.dep` 로 둔다 — 탄 속도(`shoot`), 보스·중간보스 체력(`spawn_boss`), 하트(`kill`), 일반 적 쏘는 빠르기(`_update_foes` 에서 fire 를 부를 때만 dt 를 늘린다), 버스트 충전(`gain`), 시작 목숨, 다시 뽑기, 강화 장 수(upgrade.gd). 코옵은 호스트가 시작 신호에 실어 보내 양쪽이 같은 값으로 만든다. 열기는 play.gd `_finish`.
- **심도의 보스 패턴 강화:** 구역 보스 패턴이 `g.deep(e)`(0 없음, 1 심도 5 이상, 2 심도 8 이상. `cfg.gd` DEEP)로 묻고 자기 패턴을 한 번 비튼다. 중간보스·히든 보스·니힐은 늘 0. 심도는 두 기기가 같으므로 게스트의 그리기 코드도 같은 값을 얻는다. 규칙: 0 일 때의 동작은 그대로, 탄 수·빠르기를 늘리지 않는다, 예고와 빈틈을 줄이지 않고 비튼 부분에도 예고를 붙인다. 보스마다의 내용은 `docs/GDD.md` 5.3 표. 시험: `call:deep1`·`deep2`(`deep-` 는 심도대로), 콘솔 `/tb 보스 [구역] [심도 N]`, 난이도 비교 `scripts/deep-sim.gd -- <보스 id>`.
- **강화 고르기의 특수 id** (`apply_upgrade`, 코옵 "up" 으로 그대로 오간다): `pre:<id>` 강화는 적용하되 아직 고르는 중(갈림길이 남음), `ev:rest` 쉼터(호스트가 목숨 +1), `ev:deal:<저주>` 저주(`add_curse`, 받을 저주는 `deal_curse` 가 시드로 정해 양쪽이 같다), `ev:cleanse:<저주>` 정화(`lift_curse`), `ev:supply` 보급, `ev:trade` 교환소의 값(목숨 -1, 바로 뒤에 보스 카드 id), `ev:done` 마침. 대장간은 그 카드의 id 를 그대로 보낸다. 갈림길의 후보와 조건은 `upgrade.gd` 의 `WAYS`·`_way_ok`. 저주 배율은 `p.mods` 가 아니라 `p.cm` 에 있다(카드의 `apply` 가 `mods` 를 `=` 로 덮어쓰기 때문. `_curse_mods` 가 가진 저주로 다시 셈한다). 다시 뽑기·제외는 자기 화면에서만 (`roll_upgrades` 의 salt, `p.banned`).
- **배지:** play.gd 가 보스가 나올 때 `bf` 를 비우고 내 기체의 피격·결계·버스트·대시 사건을 적어 두었다가 `bossDown` 에서 `save.d.badges[보스][캐릭터][배지] = 심도` 로 남긴다.
- **보스 연습:** `opt.practice` = { boss, phase, zone, depth, ups(0 없음·1 무작위·2 직접), cards }. 직접 고른 카드는 `Lab.give` 가 단다(고르는 화면은 `lab.gd` 를 `only` 로 연 것). 심도는 `opt.depth` 가 아니라 여기 것을 쓴다. `_setup_practice` 가 `setup_test_battle` 을 쓰고(호스트), 시작 페이즈는 `spawn_boss` 가 체력을 그 페이즈 경계로 깎아 시작한다. 게스트는 `test_tb` 만 켠다. 끝나면 practice.gd(코옵은 방)로 돌아간다.
- **보스 맡기:** `opt.duel` 이 있으면 `content/duel.gd` 의 `Duel.setup` 이 판을 세우고, `g.duel` 이 비어 있지 않은 동안 보스의 싸움은 `_update_boss` 대신 `Duel.step` 이 맡는다(기술 = 페이즈 패턴을 8초 부른다. 페이즈 전환·패턴 겹·자동 기믹 없음). 장면은 `scenes/duel.gd`(고르기·교대·결과)와 `play.gd` 를 그대로 쓴다. LAN 에서 보스를 맡은 사람의 기체는 `gone`. 게스트가 보스면 자리·쏘기는 `guest_state` 끝의 두 칸, 기술·기믹은 요청 `dc`. 호스트는 상태를 사건 `du` 로, 결과는 `e` 의 다섯째 칸으로 보낸다. 둘째 판은 게스트가 `duel_in` 을 보낸 뒤 방장이 `dstart`(시드)로 연다. 기믹은 `Envs._make` 의 `at` 으로 놓는다. 측정은 `scripts/duel-sim.gd`.
- **타이틀 화면의 창:** `scenes/menu.gd`(출격 "go", 기록실 "log"). 줄은 `ROWS` 표. 배경은 `Content.home(id)`(`index.gd`)의 구역.
- **내 공격 진하기:** 설정 `display.mine`. 100% 가 아니면 `run/draw.gd` 의 `_mine` 이 내 탄·이펙트 그리기를 `D.mine` 에 모으고, `main.gd draw_mine` 이 흐린 층에 한꺼번에 그린다.
- **시험장:** `opt.practice` = { lab: true, cards: {카드 id: 단계}, move, shots, mobs, burst }. `_setup_practice` 가 `content/lab.gd` 의 `Lab.setup` 을 부르고, `g.lab` 이 비어 있지 않으면 시험장이다. `hurt` 가 허수아비(`def.dummy`)의 피해를 `Lab.hit` 으로 재고 체력을 1 아래로 내리지 않는다. 고르는 화면은 `scenes/lab.gd`(고른 것은 `static var memo`), 피해 판은 `hud.gd` `_lab`. 허수아비 그림은 `scripts/make-dummy.py`.
- **적마다 붙이는 표식을 돌며 `g.hurt` 를 부를 때:** 그 피해로 적이 쓰러지면 'kill' 이 표식 목록을 바꿀 수 있다. `for eid in k.burn.keys():` 안에서 `if not k.burn.has(eid): continue` 를 먼저 둔다.
- **판 기록:** play.gd `_history`. `save.d.history` 앞에 넣고 20개까지.

## 진화·전리품·유물

- **진화 카드:** 강화 카드에 `evo: [재료 id, 재료 id]`. 두 재료가 모두 최대 단계일 때만 고를 수 있고(`can_pick`, `_up_def`), 그때는 `roll_upgrades` 가 제시에 반드시 넣는다(여럿이면 하나를 무작위로). 공용 진화 6종은 `upgrades.gd`(갈래 "진화"), 캐릭터 진화는 캐릭터 파일의 `upgrades` 에 같은 형식으로 둔다.
- **출발 카드:** `Play` 가 첫 구역 앞에서 `g.ended = "start"` 로 멈추고 upgrade.gd 를 `start` 로 연다(카드는 `g.roll_start`). 모두 고르면 호스트가 `resume_start` → 사건 `sc`.
- **다음 구역 고르기:** `scenes/zonepick.gd`. 강화를 고른 뒤 `upgrade.gd _wait` 가 연다(호스트만). 후보는 `g.roll_zones(2)`, 고른 곳은 `next_zone("", 세계 id)`. 시험 호출 `zonepick`.
- **보스 카드(전리품):** `game/content/loot.gd` 의 `T`(구역 보스 id → [이름, 설명, 효과] 셋). 카드 id 는 `loot_<보스 id>`, `loot_<보스 id>_2`, `_3`, 카드에 `loot: 보스 id`. `roll_upgrades(p, n, salt, loot)` 는 일반 n 장 뒤에 그 보스의 카드 하나를 **한 장 더** 붙이고, `salt` 가 바뀌면 다음 카드로 넘어간다. upgrade.gd `_loot()` 가 구역 보스 뒤에만 넘긴다. 넉 장이면 배치는 `CARD4`.
- **보스 카드의 고유 기술:** 효과가 문자열이면 `game/content/bossfx.gd`(유물 kind "bx"). 수치는 `N` 한 곳에 있고 설명의 `{이름}` 이 그 값으로 바뀐다. 기술은 장면(act) 몇 가지를 엮어 만든다: hit(예고 뒤 원 피해)·line(예고 뒤 줄 피해)·pool(웅덩이)·body(지나가는 몸)·zone(탄 막는 원). 장면은 양쪽에서 돌고 피해·상태·탄 지우기만 호스트가 한다. 무작위는 `_rnd()`(시드에서 정해져 양쪽이 같다). 맞힘·처치처럼 **호스트만 아는 일**로 시작하는 장면은 `_tell()` 로 연다(사건 `rl` = [기체, 유물 차례, 내용] → `Relics.on_net`). 처치 조건은 보스에게 `BOSS_KILL`×구역 배율만큼 줄 때마다 한 번으로 친다.
- **진화 안내·보유 카드:** `game/scenes/owned.gd`. 강화 화면의 안내 줄(`evo_line`), 일시정지와 `host_paused` 화면의 보유 카드 상자, 누르면 여는 창은 `cardlist.gd`(`own` 에 기체를 넘기면 지금 단계의 효과만).
- **유물(지속 효과):** `game/content/relics.gd`. 카드의 `apply` 에서 `R.add(p, {kind, ...})` 로 `p.relics` 에 붙인다. run.gd 가 `Relics.update`(매 프레임, 양쪽), `Relics.after_hurt`(호스트, 적이 맞을 때), `Relics.dash_end` 를 부르고, `Relics.init` 이 처치·대시·버스트·피격·결계 사건을 잇는다. 그리기는 draw.gd 의 `Relics.draw`. 피해와 적에게 거는 상태는 `g.auth` 일 때만 계산하고, 탄은 플레이어 탄이라 양쪽이 같은 규칙으로 쏜다. 피해 출처는 "relic". 종류: orbit·volley·drone·onhit·chain·killburst·killshard·heartkill·dashtrail·dashnova·dashshot·graze·hitguard·mark·execute·aura·mine·refund·vulnsub·hunt·counter·gust·bx(보스 카드의 고유 기술). `after_hurt` 는 들어간 피해(dmg)와 배율 전 피해(base)를 받는다. 바닥에 까는 그림은 `draw_under` 가 적 아래에 그린다.
- 측정: `balance-sim.gd -- <캐릭터> 1 relic [카드 id 일부,...]` 이 보스 카드·진화를 하나씩(진화는 재료 최대 포함) 고른 화력과 제시 여부를 찍는다. 전부 재면 오래 걸리니 카드를 나눠 돌린다.

## 카드 구성·상점 카드

- `content/deck.gd` 가 규칙이다. 구성은 **바꿈표** `{기본 카드 id: 끼운 상점 카드 id}` 라 카드 수와 갈래 비율이 저절로 지켜진다. 저장은 `save.d.decks[캐릭터 id, 둘째 방식은 id#2]`, 산 카드는 `save.d.cards_own`.
- 상점 카드의 정의: 전용은 캐릭터 스크립트의 `extras()`, 공용은 `content/upgrades.gd` 의 `extras()`. **id 는 온 게임에서 하나뿐**이어야 한다(산 카드를 id 로 적는다).
- 판에 나올 카드는 `Run._init` 이 `Deck.pool` 로 고른다. 코옵은 시작 신호의 `decks`(두 사람의 바꿈표), 시험장은 모두, 보스 맡기는 기본. `p.up` 에는 안 나오는 카드도 0 으로 들어 있다.
- 공용 조건 카드의 배율은 `p.mods` 에 두고 `run.gd` `_cond()` 가 피해에 곱한다. 무결은 `_flaw()`, 두 걸음은 `dash_wait()`.
- 화면: 상점 `scenes/shop_cards.gd`, 구성 `scenes/deck.gd`. 목록 넘기기는 `core/scroller.gd`.
- 점검: `scripts/deck-check.gd`(자리·갈래·id·공용 조건, 상점 카드를 다 달고 굴리기), 화력은 `balance-sim … dps1 <손놀림> <카드 id>`.

## 더 깊은 균열

- `play.gd` `_finish()` 가 후일담 뒤 `_settle()`(정산. 한 번만)을 하고 `scenes/deeper.gd` 를 연다. 마치면 `close_run()` 이 결과 화면으로 간다. 코옵에서 마침은 사건 `dq`.
- 내려가면 `run.gd` `deep_on` 이 켜지고 `next_zone()` 이 `deep_n` 을 올린다. `zone` 은 마지막 일반 구역 값(최종보스 층은 최종 구역 값)에 머문다. 체력은 `deep_hp()`, 탄 속도는 `_deep_layer()` 가 `dep.bspd` 에 얹고, 패턴 강화는 `deep()` 이 정한다. 게스트는 `z` 사건의 다섯째 값으로 층을 안다.
- 층을 돌파할 때마다 `_deep_gain()` 이 차원석과 `save.d.deep` 을 바로 적는다.
- **최종보스 카드:** `loot.gd` 의 `FT`·`finals()`(카드에 `heir: true`). `_heir()` 가 `next_zone` 첫머리(호스트)와 `z` 사건(게스트)에서 각자 준다. 줄 카드는 `heir_of(p)` 가 정하고, 화면 쪽지는 사건 `heir` 로 hud.gd `_heir` 가 띄운다.
- **러시 이어 가기:** 같은 길을 `g.rush` 로 간다. 최종 단계 간격은 `C.RUSH.final`, 상대는 `_rush_final()`(히든 보스만. `final_used`), 구역 고르기와 저주는 없다. 기록은 `rush_rec` 의 `deep`.
- **노히트 보상:** play.gd `bonus`(남은 수)를 upgrade.gd 가 보여 준다. 다시 뽑기·제외처럼 자기 화면의 값이라 통신은 없다.
- 난이도 재기: `scripts/deeper-sim.gd -- <캐릭터> <씨앗 수>`.

## 편의·연출 (play.gd 중심)

- **첫 플레이 안내:** `game/scenes/tutorial.gd`. 혼자 하는 일반 판(러시·연습·`/tb` 아님)에서 `save.d.tut_done` 이 거짓이면 play.gd 가 만든다. 이동 → 저속 → 대시 → 공격 → 버스트 → 강화 순서, 안내 중에는 웨이브 시간(`g.pt`)을 붙잡는다. 설정 > 기타 '첫 플레이 안내 다시 보기'.
- **카드 도감:** `cards.gd`(묶음 목록) → `cardlist.gd`(`seen` 을 주면 얻지 않은 카드는 ???). 얻은 카드는 upgrade.gd `_send` 가 `save.d.cards` 에 적는다.
- **통계:** `stats.gd`(기록 화면 STATS). play.gd `_stats` 가 1구역 이상 돌파한 판만 `save.d.stats[캐릭터]` 에 쌓는다(판 수·완주·구역·시간·고른 카드·보스별 걸린 시간). 러시는 판·완주는 세지 않고 보스 시간만.
- **러시 기록:** `save.d.rush_rec["캐릭터:심도"]` = 최고 점수·가장 빠른 완주 시간(`_rush_rec`). 일반 최고 점수와 따로.
- **빠른 재시작:** 결과 화면 '다시 하기', 일시정지 '다시 시작'(두 번 확인). `play.gd` 의 `restart`·`can_restart`(혼자 하는 일반·러시만).
- **격파 연출:** 보스 `bossDown` 때 `C.FINISH`(시간·배율) 만큼 느리게(갱신 dt 와 `snd.tempo`), `_draw_fin` 의 고리·흰 테두리. 중간보스는 절반.
- **위험 신호:** 목숨이 1이 되면 `danger` 효과음과 붉은 테두리(`_draw_danger`), 모바일 진동(`C.DANGER`, 설정 > 조작 '진동').
- **자동 일시정지:** main.gd `_notification` — 모바일에서 앱이 내려가거나 초점을 잃으면 일시정지를 연다(코옵 게스트 제외).
- **게임패드:** `inp.gd` 의 `PAD`. 십자키·왼쪽 스틱 이동, A 대시·확인, B 버스트·뒤로, X 버스트, LB·LT 저속, RB·RT 대시, Start 일시정지, Y 는 제목·코옵 방의 무작위 캐릭터(`inp.random_hit()`, 고르기는 `index.gd random_char`). 키 설정 화면에서는 바꾸지 않는다.
- **설명 강조:** `ui.text(..., {"rich": true})` 가 줄을 조각으로 나눠 그린다. 낱말 표는 `game/content/keywords.gd`(갈래별 색, main 이 `ui.kw` 로 넘김), 수치는 숫자만(부호·% 포함, 단위 글자는 빼고) 하늘색, '→' 뒤 다음 단계 수치는 초록. 설정 > 화면 '설명 강조'(`display.kw`, 기본 켬)로 끈다. 쓰는 곳: 강화 고르기 카드·갈림길, 카드 목록(도감·캐릭터 정보).
- **강화 비교:** upgrade.gd `_cmp` 가 설명의 숫자를 지금 단계와 다음 단계로 견줘 '지금→다음' 으로 보인다. 진화 재료는 '★ 진화 재료'.

## 빛 번짐 (VFX)

탄·이펙트는 망점 없는 매끈한 그림(흰 심지 → 밝은 색 → 본색 → 옅어지는 테)이고, 둘레의 빛은 게임이 더한다.

- `screen` 이 그리는 동안 `D.glow`(= `ui.glow`)에 번짐 항목을 쌓고, 그 뒤 `glow_layer` 가 더하기 합성으로 그린다. 항목은 `[텍스처, 원본 Rect2, 그릴 Rect2, Transform2D, 색]` 또는 `Callable(c)`.
- 이펙트·적 탄의 번짐 그림은 `scripts/make-glow.py` 가 굽는다 (`assets/fx/glow/`, `assets/bullets/glow/`, 둘레 여백 8 = `assets.gd GLOW_PAD` = `draw.gd PAD`). `bake-fx.sh` 가 끝에 같이 돌린다. 탄 그림을 바꾸면 `make-sprites.py` 다음에 직접 돌린다.
- `D.fx_frame`·`D.fx_rot`·적 탄은 번짐을 알아서 붙인다. 코드로 그리는 빛은 `D.ring`(고리·호), `D.streak`(빛줄기), `D.dot`(작은 표시)을 쓴다.
- **2배 밀도 이펙트:** pixelfx 원본의 `meta` 에 `density: 2` 를 적고 `size`·`origin` 을 화면 크기의 두 배로 잡는다. `bake-fx.sh` 가 시트 `.json` 에 밀도를 옮기고, `D.fx_frame`·`D.fx_rot`·`efx` 가 절반으로 줄여 그린다. 새 이펙트는 이 밀도로 만든다. 화면 크기(1배) 좌표로 짠 원본은 `meta` 의 `size`·`origin` 을 두 배로 적고 `draw` 첫 줄에 `p = hd(p)`(`fx/dsrl/lib/hd.js`)를 넣으면 고치지 않고 두 배로 곱게 구워진다. 큰 전면 그림 등 스물세 종만 메모리 때문에 1배로 남겨 두었다. 날아가는 물건처럼 윤곽이 또렷해야 하는 그림은 `fx/dsrl/lib/sdf.js` 의 `fillPoly`(다각형을 매끈하게 채우고 테두리를 두른다)를 쓴다.
- **시트 여백 자르기:** `bake-fx.sh` 가 끝에 `scripts/trim-fx.py` 로 프레임마다 빈 여백을 잘라 다시 담는다(모든 이펙트 시트가 시작할 때 메모리에 올라가므로 화소를 줄인다). 프레임마다 중심이 달라지므로 시트를 직접 그리는 코드는 `s.pivot` 이 아니라 **`s.pv[프레임]`** 을 쓰고 `s.d` 로 나눈다. 한쪽으로만 늘이거나 돌린 뒤 눌러야 하면 `D.fx_mat`. 이어 붙이는 그림(`strip-*` 등)은 자르지 않는다(`trim-fx.py` 의 `KEEP`).
- **띠 그림(`strip-*`):** 한 장짜리이고 가로로 끝이 이어진다. `D.strip` 이 흘려 움직이고, 번짐은 `make-glow.py` 가 굽지 않으니 `D.halo` 로 붙인다. 광선은 `D.beam`(몸·심지·번짐·뿌리 섬광을 한 번에), 벽은 광선의 `style`(`strip-<style>`: vine·fire·water·sun), 휘는 꼬리는 `D.trail`, 둥근 빛은 `D.light`, 조명 기둥은 `D.cone`, **광선·돌진 예고 띠는 `D.lane`**(쏘는 쪽으로 흐르는 화살촉. 속이 비쳐 실제 광선과 구분된다). 웅덩이는 `strip-pool`, 빛 구슬은 `strip-orb`, 번개 줄기는 `strip-bolt`, 검은 구멍은 `strip-hole` 에 색을 곱해 쓰고, 화면을 어둡게 덮고 기체 둘레만 비우는 것(`g.dark`)은 `strip-dark`. 넓은 면을 `draw_rect`·`draw_circle` 로 칠하지 말고 이 도구를 먼저 쓴다. 보이는 폭은 판정 폭에 맞춘다. 길을 따라 휘는 천·끈은 `D.ribbon`(점마다 폭과 색, 무늬는 `strip-silk`).
- 배경 구름은 `strip-clouds`(여섯 송이, 회색 농담)에 세계의 `bg` 색을 곱해 그린다(`bg.gd`). 탄이 묻히지 않게 농담 차이를 작게 둔다.
- **구역 배경 지도:** `assets/bg/<구역 id>-a.png`(들어설 때)·`-b.png`(중간보스 뒤). 540×1920 도트(화면 270×960, 2배 밀도)이고 위아래가 이어진다. 원본은 `fx/bg/<구역 id>.js`(공용 도구 `lib.js`: 화면 y = 땅 y − 높이로 상자·원기둥·둥근 덩어리·높이 함수를 그리고 해 그림자·등불·안개를 입힌다), 굽기는 `scripts/bake-bg.sh [구역...]`. 틈 네 곳과 높은 서가는 원래 구역 그림을 `bake.mjs` 의 `variant` 로 바꿔 굽는다. 시간대는 `bg.gd` 의 `follow(phase)` 가 단계만 보고 넘기므로 코옵 게스트도 같다. 지도가 없는 구역은 아래 구름 배경이 나온다. 새 구역을 넣으면 지도도 같이 만든다. 업데이트 묶음은 `bg-<구역>` 으로 나뉜다.
- **구역 보스 맵:** `assets/bg/boss-<보스 id>-a.png`. 원본은 `fx/bg/boss/<구역>.js`(보스마다 함수 하나, 공용 소품 `parts.js`)이고, `scripts/bake-bg.sh boss-<보스 id>` 로 굽는다. 구역 파일은 `globalThis.BOSS` 가 있으면 소품 없이 바닥만 그리고 `kit` 으로 소품 함수를 넘겨준다. **바닥과 길이 구역 맵과 같은 자리에 있어야** 같은 위치로 겹쳤을 때 이어진다. 보스 문양은 y 480·1440(도트)에 둔다. 전환은 `bg.gd` 의 `follow`(단계가 warn·boss 가 되면 시작)와 `_flow`(지형이 흐른 거리)가 맡고, 맵은 `play.gd` 가 구역에 들어설 때 `set_boss` 로 알려 둔다. 그림 파일이 없는 보스는 구역 맵 그대로다.
- 화면 흔들림은 `D.off` 로 번짐에도 똑같이 준다.
- 적 탄은 뒤에 조금 크게 그린 검은 그림자(`C.BULLET_RIM`·`C.BULLET_RIM_A`)를 깔아, 밝은 배경(사막·용암)에서도 윤곽이 보이게 한다. 몸이 어두워 배경에 묻히는 보스는 정의에 `"rim": "<색>"` 을 주면 1픽셀 윤곽을 두른다.
- pixelfx 이펙트를 새로 만들 때: 반투명은 진짜 알파로 칠하고(`out.a<1`·알파 있는 `p.dot` 은 망점이 된다), `p.glow` 같은 바깥 번짐은 넣지 않는다.

## 초상화 그리기

초상화는 선명하게 보이도록 게임 화면과 따로 창 해상도로 그린다(`ui.hires` → `core/overlay.gd`). 단 맨 위 장면의 초상화만 그렇게 그리고, 아래 깔린 장면의 초상화는 게임 화면 안에 그린다(`ui.top`, `main.draw_game`). 그래야 일시정지·설정·정보창이 초상화를 덮는다.

## 스킨·상점·컷인

- **상품 목록:** `game/content/shop.gd` 의 `ITEMS`. 종류 `skin`(캐릭터 `char`, 그림 앞부분 `asset`), `bundle`(묶은 상품 `items`, 할인율 `off`, 배너 `art`). 가격·소유·살 수 없는 까닭·사기·장착은 모두 이 파일의 함수(`price`·`cost`·`owned`·`reason`·`buy`·`grant`·`equip`·`look`)로 한다. 스킨 가격 `C.SKIN_PRICE`, 세트 할인 `C.BUNDLE_OFF`. 세트를 일부 가졌으면 '세트 가격 − 가진 것의 정가'만 낸다(`cost`).
- **저장:** `save.d.owned`(산 상품 id. 세트는 묶은 상품으로 풀어 적는다), `save.d.skin`(캐릭터 id → 장착한 스킨 id). 진행 초기화가 둘 다 지운다. 장착은 가진 스킨일 때만 통한다(`Shop.equipped`).
- **모습(look):** 그림은 `assets.chars[모습 id]` 에서 꺼낸다. 모습 id 는 캐릭터 id 이거나 스킨 id. `main.gd` 가 캐릭터 그림을 부른 뒤 `Shop.load_art` → `assets.load_skin()` 으로 스킨마다 `chars[스킨 id]` 를 만든다. **스킨 그림이 없으면 그 자리는 기본 그림**(시트가 없으면 기본 시트, 초상화가 하나도 없으면 기본 초상화, 컷인이 없으면 기본 컷인)이라 그림이 늦게 들어와도 게임이 돈다. 표정은 기본과 이름이 같고, 캐릭터의 `face_alias` 가 스킨에도 그대로 통한다(그래도 없는 표정은 스킨의 base).
- **런:** 플레이어마다 `p.look`(`Run.new` 의 `looks`, 없으면 이 기기의 장착 스킨). 캐릭터 그림을 쓰는 곳은 모두 `A.chars[p.look]` 을 쓴다 — 기체(`draw.gd _player`), 모션(`run.gd`), 분신·잔상(코하쿠·사하·FA-00·시오리·엘리제·네페르 신기루·시그리 돌진), 미라벨 거울 분신, HUD·강화·대화·결과의 초상화. 런 밖(제목·정보창)은 `Shop.look(save.d, 캐릭터 id)`. **캐릭터 그림을 새로 쓰는 코드는 `A.chars[p.def.id]` 가 아니라 `A.chars[p.look]` 을 쓴다.**
- **코옵:** 게스트는 참여 요청(`net._ask` 의 `pchar` 에 `캐릭터 id|모습 id`, 옛 빌드와 인자 수가 어긋나지 않게 한 칸에)에 자기 모습 id 를 싣고, 호스트는 시작 신호 `start` 에 두 사람의 `looks` 를 넣는다. 받은 값은 `Shop.valid_look` 으로 그 캐릭터의 스킨인지 보고 아니면 캐릭터 id 로 되돌린다. 상대 기기에 그 스킨 그림이 없으면 위의 대체 규칙대로 기본 그림.
- **상점 화면:** `game/scenes/shop.gd`. 세트는 맨 위 큰 배너(`assets/ui/shop/<art>.png` + `.json {density}`, 없으면 묶은 스킨들의 대기 모습), 그 아래 상품 카드(초상화 + 뒷모습 대기 모션 + 이름·소개·가격·단추). 카드가 늘면 스크롤(도감처럼 카드가 통째로 보이게 맞춘다). 구매는 두 번 눌러 확정, 산 스킨은 '장착'/'장착 중'(누르면 해제).
- **스킨 이펙트:** 표는 `game/content/skinfx.gd` 의 `TABLE`(스킨마다 `map` 색상 범위 → 어두운·중간·밝은 세 색, `only` 이펙트별 예외, `main` 공용 이펙트의 세 색, `fx` 생김새가 다른 그림으로 바꿔 끼우기, `burst` 버스트 때 흩날릴 소품, `show` 미리 보기 목록)과 `USE`(캐릭터마다 다시 칠할 이펙트). 판이 시작될 때 `core/recolor.gd` 가 셰이더로 그림을 한 화면에 몇 장씩 다시 칠한다(그동안은 원래 그림). 결과는 `assets.skin_fx` 에 마지막 셋만 남긴다. 새로 구운 그림은 `fx/dsrl/skin-item.js`(변형 목록 `variants-skins.json`) → `assets/fx/skin-*`.
  - **캐릭터 코드의 규칙:** 이펙트는 `g.A.fx` 가 아니라 **`p.fx`** 에서 꺼내고, `g.add_fx(이름, x, y, p.fx)` 로 넘긴다. 코드로 그리는 색은 **`D.tc(색)`** 으로 감싼다(`draw.gd` 의 halo·trail·light·beam 등은 안에서 이미 감싼다). 새 이펙트를 쓰면 `USE` 에 이름을 더한다. `python3 scripts/skin-sheet.py check` 가 빠진 것을 찾고, `skin-sheet.py <그림.png> <캐릭터,…>` 가 앞뒤 비교표를 그린다.
- **버스트 컷인:** `game/scenes/cutin.gd`. `play.gd` 가 `burst` 사건에서 **`p.local` 일 때만** `Cutin.make` 로 만들고(코옵: 자기 화면에서 자기 버스트만), 시간은 `tick` 이 세고 그릴 때 `app.acc`(고정 간격의 남은 조각)를 더해 화면 주사율로 부드럽게 움직인다. 게임은 멈추지 않는다. HUD 위에 그린다(시간 정지 중에는 `ui.post`). 그림은 `assets.chars[look].cutin`: 기본 캐릭터 `assets/characters/<asset>-cutin.png`, 스킨 `assets/characters/skins/<asset>-cutin.png`, 선택 `.json` `{density, frameWidth, frameHeight, fps, frames, eye:[x,y], cols}` (`assets.load_cutin`·`cutin_src`). 그림은 한 번만 재생하고 마지막 칸에서 멈춘다(`cutin_frame`). 더 다듬으려면 `.json` 에 `seq`([[칸, 초]…] 재생 차례)·`hold`(되풀이할 끝 칸 수)·`hit`(번쩍이는 순간)·`close: "slash"`(띠가 베여 갈라지며 닫힘)·`u`·`name`(그림과 글자 자리)·`fade`(왼쪽 끝 흐림 폭)를 쓴다. 그림이 없으면 컷인 없이 버스트만. 띠 색은 스킨 데이터의 `cutin`(없으면 캐릭터 색), 버스트 이름은 캐릭터 스크립트의 `burst_name`(없으면 정보창 '버스트' 설명의 첫 마디). 그림은 띠(평행사변형)와 겹치는 부분만 UV 를 맞춰 잘라 세운 채 그린다(`_art`). 수치 `C.CUTIN`, 설정 `save.d.display.cutin`, 소리 `assets/audio/cutin.mp3`.

## 코옵 (LAN)

- `game/core/net.gd`: 방 알림(UDP 방송, 포트 47271), 연결(ENet, 포트 47270), 참여 요청·승인·거절 잠금, 메시지 전달.
- **호스트가 계산하는 것**(`g.auth`): 구역 진행, 적 움직임과 발사, 피해와 처치, 점수, 체력, 게이지.
- **각자 계산하는 것**: 자기 기체의 이동·대시, 자기 기체의 피격·스침 판정(맞으면 호스트에 알린다), 탄의 이동(발사 순간의 값으로 양쪽이 똑같이 굴린다), 플레이어 탄의 모습(피해는 호스트만 준다).
- 호스트 → 게스트
  - 사건 `g.out` (순서 보장): 탄 발사 `b`, 광선 `l`, 탄 지움 `x`, 적 등장 `f`·`B`, 처치 `k`, 보스 상태 `bs`·`bp`·`ba`·`bd`·`bg`, 구역 `z`·`w`·`mw`·`c`·`e`, 피격 `ph`, 버스트 `u`, 대시 `d`, 강화 `up`, 패턴 효과음 `S`(`g.sfx` 의 `net` 참). 처리는 `apply_event()`. 수호 결계가 막으면 `ph` 대신 `pw`(맞은 사람, 남은 결계 수, 결계 주인. 결계는 공용이라 동료 것이 막을 수 있다).
  - 상태 `snapshot()` (초당 30회): 점수, 체력, 진행 단계, 플레이어 위치·게이지·스침 횟수, 적 위치·체력.
- 게스트 → 호스트: 요청 `g.req` (피격 `hit`, 버스트 `burst`, 대시 `dash`, 강화 `up`, 캐릭터 고유 사건 `kv` — `g.kit_tell`), 상태 `guest_state()` (위치, 저속, 스침 횟수).
- **캐릭터**: 각자 타이틀 화면에서 고른 캐릭터 id(와 장착한 스킨의 모습 id)를 참여 요청에 실어 보내고, 호스트가 시작 신호에 두 사람의 id(`chars`)와 모습(`looks`)을 넣는다(위 '스킨·상점·컷인'). 캐릭터 스크립트의 `update()` 는 양쪽에서 모든 플레이어에 대해 돈다(모습은 각자, 피해는 호스트). 상대의 스침도 `graze` 사건으로 오므로 스침에 반응하는 능력(FA-01 충전)이 양쪽에서 맞는다. 캐릭터가 탄을 막을 때는 `g.block_bullet()` 을 쓴다(호스트는 지우고 알리고, 게스트는 자기 화면에서 먼저 치운다).
- **끊김과 종료**: `net.lost` 는 다음 프레임에 알린다(멀티플레이 신호를 처리하는 도중에 peer 를 닫으면 엔진이 죽는다). 런이 끝나도 연결은 끊지 않는다: 결과 화면의 '방으로'가 `lobby.gd` 를 방 모드(`new(app, true)`)로 열고, 양쪽이 `room` → `room2` 로 서로 방에 왔음을 확인해야 방장의 시작 단추가 켜진다. 방에서는 서로 `char`(캐릭터·모습)와 `busy`(정보·상점·도감·설정을 여는 중, 그동안 방장은 시작 못 함)를 알린다. 시작할 때 `net` 의 지난 판 버퍼(`in_events`·`in_reqs`·`snap`·`gstate`)를 비운다. 플레이 장면을 떠날 때는 `play.leave()` 로 신호와 런의 사건 연결을 끊는다.
- **음양·끌어당김**: `g.polar`(기체의 음양, 균열의 코하쿠)는 `set_polar()` 로 바꾸고 `pl` 사건으로 알린다. 탄의 `pol`(종류 이름이 `:white`·`:dark` 로 끝나면 1·-1)이 같으면 맞지 않는다. 광선 구역 `deny: "pull"` 은 `to` 쪽으로 `push` 만큼 끌고, `nodash: true` 는 어떤 구역이든 대시를 막는다.
- **일시정지**: 방장의 `pause.gd` 는 런을 멈추고 `pause` 메시지(참/거짓)를 보낸다. 게스트의 `play.host_paused` 가 참이면 `tick` 이 아무것도 하지 않고 '방장이 게임을 멈췄습니다'를 그리며, 열려 있던 게스트 메뉴는 닫힌다.
- **기록**(결과 화면): 사람마다 `p.st`(보스·일반 적 피해, 맞은 수, 결계로 막은 수, 지운 탄, 대시, 버스트)와 `p.tl`(`C.STATS.step` 초마다 누적 피해)을 호스트가 센다. 지운 탄은 `clear_bullet(b, who)` 의 `who` 로 가린다(-1 이면 지금 움직이는 캐릭터 `_clr_who`, -2 는 피격으로 지워져 세지 않음). 끝날 때 `e` 사건에 `stats()` 를 실어 게스트도 같은 기록을 본다.
- **적 등장 알림**: 위치를 다 정한 뒤 `announce_enemy()` 로 보낸다. 보스 등장 `B` 에는 최대 체력이 실린다(게스트의 체력 막대용).
- **상대가 나간 뒤**: 새로 나오는 적과 보스의 체력은 혼자 할 때 기준이다(`_present()`).
- **새 규칙을 넣을 때**: 호스트에서만 일어나야 하면 `if not g.auth: return` 을 두고, 게스트가 보아야 하면 사건을 하나 추가해 `apply_event()` 에서 받는다. 탄의 새 성질은 `shoot()` 의 `o` 에 넣으면 그대로 전해진다(함수는 못 보낸다. `on_fuse` 처럼 호스트만 실행한다).

## 대사와 더빙

- 대본: `game/content/story/<캐릭터>.json`. 보스 id 아래 `meet`, `shift`(페이즈 전환 순서대로), `defeat`. 중간보스도 같은 자리에 id 로 두고 `meet`·`defeat` 만 쓴다.
  - `_zones`: 구역 id → 줄 배열(구역 입장 대화. `who` 는 `me` 또는 인물 id).
  - **만난 판 나누기:** 이번 판에 어떤 보스를 먼저 쓰러뜨렸으면 다른 말을 할 수 있다. 줄 하나는 그 줄에 `met: {<먼저 쓰러뜨린 보스>: {face, text}}`(id 뒤에 `-met-<보스>`), 장면을 통째로 바꾸려면 `_met: {<먼저 쓰러뜨린 보스>: {<보스>: {meet, shift, defeat}}}`. 여러 명을 쓰러뜨렸으면 앞에 적은 쪽. `Story.lines`·`Story.ending` 이 쓰러뜨린 보스 목록(`play.gd` 의 `_downs()`)을 받아 고른다.
  - **후일담:** `_endings: {<마지막 보스>: [장면…]}`. 장면은 `{id, at 구역, map 보스 맵, late 늦은 시간대, cap 작은 글, when, unless, lines}`. `when`·`unless` 의 보스를 쓰러뜨렸는지로 장면을 고르고, 남은 장면이 차례로 나온다(`Dialogue.staged` 가 장면마다 배경·곡을 바꾼다). 히든 보스 전용이 없으면 `nihil` 것을 쓴다. 회상록에는 장면마다 한 줄.
  - 초안은 줄 형식으로 쓰고 `scripts/story-build.py <초안> <캐릭터 id>`(일부만 바꿀 때는 `--add`)로 만든다. 검사는 `scripts/check-story.py`. 보스·구역 id 목록은 `scripts/story-ids.json`(보스나 구역을 추가하면 다시 뽑는다).
- 나오는 곳 (`scenes/play.gd`, 코옵에서는 전부 나오지 않는다):
  - 구역 입장: `_on_zone` 이 `Story.zone_lines` 를 예약한다(`C.ZONE_TALK_DELAY` 뒤). 줄 배열이 아니라 옛 형식(`{face, text}`)이면 HUD 가 한마디 상자로 그린다.
  - 조우·격파: `bossSpawn`·`bossDown` 에서 `_queue_story`. 중간보스도 같다(이름표는 대화가 뜨면 거둔다).
  - 페이즈 전환: 싸움을 멈추지 않고 HUD 위쪽에 한 줄씩 지나간다(`banner`, `_banner_next`, 한 줄 시간은 `C.BANNER`). 내 캐릭터의 줄이면 내 초상화가 나온다.
  - 후일담: `_finish` 에서, 혼자 끝까지 간 판이면(러시 제외) `Story.ending(캐릭터, 마지막 보스, 쓰러뜨린 보스들)` 의 장면을 결과 화면 앞에 튼다.
- 말하는 이: `dialogue.gd` 의 `speakers()` 가(플레이와 회상록이 함께 쓴다) 줄마다 `sp`({id, name, color})를 붙인다. `who` 가 `boss` 면 그 장면의 보스, 그 밖의 id 면 `Index.find_boss`·`Index.character` 로 찾는다. `dialogue.gd` 는 오른쪽에 가장 최근에 말한 상대를 세운다.
- `game/core/story.gd` 가 줄마다 id(`<캐릭터>-<보스>-<장면>-<번호>`, 구역 입장은 `<캐릭터>-zone-<구역>-<번호>`, 후일담은 `<캐릭터>-ending-<번호>`)와 음성 경로(`assets/voice/<id>.mp3`)를 붙인다.
- `scenes/dialogue.gd` 는 음성 파일이 있으면 튼다. 넘기면 끊고, 자동 진행은 음성이 끝나기를 기다린다. 음량은 Voice 버스.
  - 싸움 중 보스의 반응: `story/reacts.json` 의 `{보스: {"_" 또는 캐릭터: {clean·last·burst}}}` 를 `Story.react` 가 읽는다. 언제 말할지는 `play.gd` 의 `bossShift`·`playerHit` 이 보스전 기록 `bf`(`ph_hit`, `burst_t`, `said`)로 정하고, `_react` → `_say` 가 `banner` 에 잇는다. 시험 호출 `react-clean`·`react-last`·`react-burst`.
- `scripts/voice-lines.py` 가 녹음 목록(`docs/voice-lines.csv`)을 만든다: id, 화자, 표정, 대사, 파일 유무.

## 자동 업데이트와 빌드

- `tools/build_packs.gd` 가 내용을 묶음으로 잘게 나눈다(한 파일만 바뀌어도 그 묶음을 통째로 받으므로): `code`(game/ 전부), 캐릭터·스킨·보스는 한 명씩(`char-<id>`·`skin-<id>`·`boss-<id>`), 이펙트는 이름 첫 마디별(`fx-<보스·캐릭터 id>`, 공용은 `fx-efx-<종류>`), 브금은 곡마다, 나머지는 폴더별(`bullets`·`enemies`·`ui`·`font`·`voice`·`sfx`·`misc`). 새 파일은 규칙대로 알아서 묶이므로 캐릭터·보스를 늘려도 도구는 고치지 않는다. 묶음의 원본 해시가 지난 배포와 같으면 다시 만들지 않고 지난 주소를 그대로 쓴다(그래서 지난 Releases 를 지우면 안 된다). 묶음 이름을 바꾸면 그 묶음은 처음 한 번 새로 받는다.
- `boot/boot.gd` 가 실행할 때 `manifest.json` 을 받아, 실행 파일에 든 것(`boot/build.json`)보다 새 묶음만 내려받고 `load_resource_pack` 으로 덮어씌운다.
- `.github/workflows/build.yml` 이 exe·apk·묶음을 만들고, `main` 푸시 때 배포 레포의 Releases 에 올린다. 절차는 `docs/RELEASE.md`.

## 무엇을 고치려면 어디를 보나

| 하고 싶은 것 | 볼 곳 |
|---|---|
| 수치(체력, 대시, 코옵 배율 등) | `game/core/cfg.gd` |
| 캐릭터의 공격·강화 | `game/content/kohaku.gd`, `celes.gd`, `fa01.gd`, `marin.gd`, `neji.gd`, `lingling.gd`, `saha.gd`, `ara.gd`, `tobi.gd`, `luka.gd`, `page.gd`, `elly.gd` (`var unlock := true` 면 해금 필요). 그림(시트·초상화·버스트 아이콘)이 아직 없으면 임시 실루엣·빈 초상화·글자 버튼으로 대신한다(`assets.gd` 의 `load_char`) |
| 작업 중인 구역 숨기기 | 구역 파일의 `var wip := true` — 무작위 구역에서 빠지고 시험 명령(`call:<구역 id>`)으로만 들어간다 |
| 보스 페이즈별 어둠·모래바람·얼음·용암 | 보스 정의의 `"dark": [페이즈]`, `"sand"`, `"ice"`(미끄러운 이동, `cfg.gd` 의 `ICE`), `"lava"`(아래에서 차오름, 높이는 `"lava_h"`) → `run.gd` 의 `dark`·`sand`·`ice`·`lava`, 그리기는 `draw.gd` 의 `_env` |
| 탄의 흔들림·멈춤·바람 | 탄 옵션 `wa`/`wf`(좌우 흔들림), `halt`/`hold`/`halt_aim`(멈췄다 다시 조준), `wx`(바람) — `run.gd` 의 `_update_bullets`. `halt`/`hold` 로 멈춰 있는 동안에도 `acc` 가속은 붙는다: 맺혔다 떨어지는 가속 탄의 도착 시각을 셀 때는 맺힌 시간까지 넣는다(`enju.gd` 의 `_fall_t`) |
| 캐릭터 추가 | `game/content/` 에 스크립트를 만들고 `index.gd` 의 `CHAR_SCRIPTS` 에 한 줄. 그림은 `assets/characters/<asset>-sheet.png/.json` 과 `-portrait*.png`, 대사는 `story/<id>.json`. 타이틀 화면의 선택과 코옵은 목록을 그대로 쓴다. 정보창(초상화를 누르면 뜸) 글은 캐릭터 스크립트의 `info` |
| 구역·적·보스 패턴 | `game/content/worlds/*.gd` (추가하면 `index.gd` 의 `WORLD_SCRIPTS` 에 한 줄) |
| 대시로 깨는 것·지워질 때 반응하는 탄 | `run.gd` 의 `dash_through(x, y, r)`(대시 선분이 점을 지나가는 기체), `kill_beams_at(x, y, r)`(시작점이 그 근처인 광선을 끈다, 코옵 "lk"), `foe_var(e, key, val)`(보스 그림이 보는 `e.v` 값을 게스트에도 맞춘다, "fv"), 탄 옵션 `on_clear(g, b)`(플레이어 쪽 효과로 지워질 때 호스트에서. `clear_all` 은 부르지 않는다). 예: 미라벨 거울 깨기, 멜리사 깨진 벌집 칸의 꿀벌 |
| 시간 정지 | `run.gd` 의 `time_stop(caster, hold)` — 시전자만 움직이고 적·탄·내 탄·광선·이펙트(`efx` 의 `live` 빼고)가 멈춘다(`frozen`). 멈춘 동안 쏜 탄은 `vivid`(색 그대로 그림). 코옵은 "Z" 사건. 화면: `play.gd` 가 `ui.gray`(main.gd `gray_rect` 셰이더: 물결 안쪽 잿빛, 물결 띠 반전)와 `ui.post`(그 위 층: `draw.gd` `tstop_post` 시계판·시전자·기체, HUD)를 채운다. 소리: 브금 `snd.tempo`, 효과음 timestop·tick·timeresume. 수치 `C.TSTOP`. **플레이어 시간 정지**(엘리제 버스트): `time_stop_player(p, hold)` — 적 시전자 없이(`tstop.caster` -1) 모든 적·탄·내 탄이 멈추고 기체만 움직인다. `tstop.pc` 에 건 플레이어 번호. 보스가 없어도(웨이브 중) 끝까지 이어진다. 버스트는 양쪽에서 불리므로 "Z" 사건을 보내지 않는다. 공용 시계판(`tstop_post`)은 `pc` 가 있으면 그리지 않는다(캐릭터가 자기 시계판을 그린다). 잿빛 위 층에서도 캐릭터의 `draw_under` 가 불리므로 멈춘 시간에 색 그대로 보일 것은 `draw_under` 에서 그린다. 엔진 이펙트는 멈춤 동안 서 버리므로 멈춘 시간에 움직일 그림(엘리제 시계판·바늘·깨짐)은 캐릭터가 자기 시간으로 직접 그린다 |
| 니힐이 여는 차원 | 구역 파일 끝의 `var nihil := {"name", "phase": func(g, e)}` — 그 구역의 힘을 빌린 니힐 패턴. 새 구역을 넣을 때 **반드시 같이 만든다.** 보스 정의 `"dims": n`(니힐 6) 이면 등장 때 이번 판에 나오지 않은 구역(`run.gd` 의 `run_worlds`) 중 n개를 무작위로 골라 `e.dims` 에 두고("B" 메시지로 게스트에게도), 맨 끝에 `"dim_tail": func(rng)` 가 고른 것(4페이즈에 처음 열릴 히든 보스의 하늘)을 붙인다. 지금 열린 차원은 `"dim_of": func(e, 페이즈가 시작된 뒤 초)` 가 정한다(2·3페이즈마다 셋씩 `NX.turn` 초 간격. 시간으로만 정해져 게스트도 같은 답). 하늘이 바뀔 때 남은 것을 마무리해야 하는 세계는 `nihil` 에 `"end": func(g, e)` 를 둔다(빙하의 굳은 결계). `run.gd` 의 `dim_world(e)`·`portal`(전환 중 0→1)·`dim_id` 로 연출한다. 그리기 `draw.gd` 의 `_portal`, 배경 섞기 `play.gd` 의 `_dim_bg`, 이름 `hud.gd`. 차원 메아리는 `rift.gd` 의 `SRC`(구역마다 보스 id. 수는 구역마다 달라도 된다)와 `_x_<보스 id>`. 누가 나올지는 보스가 나올 때 `g.rng` 로 정한 무작위 수열 `e.eord`(`echo_order`: 짝 번호 × `EN` + 보스 번호의 씨앗. 같은 보스 연속 없음, `echo_src` 가 읽음. 3페이즈에 함께 나오는 둘째는 `echo_pair`. 다른 보스와 겹치면 피할 길이 없는 기술은 `SOLO` 에 넣는다)로 정하고, "B" 사건의 8번째 칸으로 게스트에게도 보낸다. 구역 보스가 늘면 `SRC` 와 `_cast` 에 넣는다. **빠뜨리면 `scripts/check-nihil-echo.gd` 가 배포를 막는다**(신전 `["scarlet", "lyra", "jellyfish"]`, 태엽 `["rivetta", "elise", "bellringer", "valerie"]`, 저승 `["enju", "shiori", "rakshasa"]`, 사막 `["maite", "nefer", "scorpion"]`, 장터 `["meari", "hongran", "gseusae"]`, 빙하 `["skadi", "sigri", "yeti", "loki"]`, 둥지 `["aurelia", "igna", "phoenix"]`, 도서관 `["asmo", "astrea", "octopus"]`, 숲 `["melissa", "silva", "beetle"]` — 빠진 `_x_crabgate`·`_x_gearwright`·`_x_yaksha`·`_x_sandspirit`·`_x_gseundae`·`_x_whale`·`_x_turtle`·`_x_serpent`·`_x_mushroom` 은 남아 있지만 불리지 않는다. 아스모 메아리는 `asmo.gd` 의 `echo`(잉크 웅덩이. 웅덩이 그림은 니힐 `draw_fx` 가 `ASM.draw_marks` 로 그린다), 멜리사·발레리·로키 메아리는 각 보스 파일의 `echo`). **4페이즈** 는 `nihil_floor.gd`: `F.turn` 초마다 `SRC` 의 히든 보스를 주머니에서 하나 꺼내(`_next`) 그 보스 파일의 패턴 함수를 그대로 부른다(`_cast`). 지금 열린 하늘은 보이지 않는 표시 광선 `x-nhdim`(`len` = 순번)으로 나르고, 보스 정의의 `"dim_now": func(g, e)` 가 이를 읽어 `g.dim_id`(배경)를 정하므로 게스트도 같은 화면을 본다. 바닥(체력 12% 아래, 이름은 정의의 `"low_name"`)에서는 `_side` 가 앞서 연 차원의 메아리 하나를 옆 균열에 겹치고, 그 그림은 표시 광선 `x-nhecho:<세계>:<보스>` 로 나른다. 히든 보스의 `x-` 광선 그림은 각 파일의 `marks`·`marks_fx` 를 불러 그린다. 시험은 `call:floor-<보스 id>[-alt]`, `call:echo-<보스 id>` |
| 웨이브 배치 | `game/content/waves.gd` — `COMMON`(공용)·`ZONE`(구역 전용 [앞, 뒤]) 이름 목록과 `units(이름, rng, 구역)` 이 주는 적 목록 `{t, e, x, y, m, v, …}`. 움직임은 `game/run/wavemove.gd` 의 `step`(적이 산 시간 `q` 의 함수). `run.gd` 의 `spawner` 가 시간 순서로 `_spawn_unit` 을 부른다. 움직임은 호스트만 계산하고 게스트는 스냅샷 자리를 받는다. 새 배치는 `units` 에 한 갈래를 넣고 목록에 이름을 적는다. 확인: 시험 호출 `wave-<이름>`, `scripts/wave-sim.gd` |
| 구역 환경 기믹 | `game/content/envs.gd` — 상태 `g.env`, 수치 `C.ENV`(보스전은 `C.ENV_BOSS` 를 덮어쓴다. 켜질 때 `g.env.ks[기믹]` 에 합쳐 둔다). 구역마다 `SIDE` 의 [이득, 손해]가 차례로 나온다(`_turn`). 지금 구역은 `_want` 가 보스 상태·페이즈·`g.dim_id` 로 정한다(양쪽이 같은 답). 손해가 쉬는 때는 `_harm`(`REST` 와 보스 정의의 `sand`·`dark`·`lava`, 보스의 광선). 기체의 움직임을 바꾸는 것(거미줄·밀물·얼음길)은 `ctrl`(각자 자기 기체), 봇이 볼 위험은 `danger`. 끄려면 `g.no_env`(도감 미리보기). 호스트가 물건을 내고(`_new` → 사건 `vs`) 닿음·깨짐을 정한다(`_ev` → 사건 `ve`, `apply` 가 양쪽에서 처리). 물건의 움직임, 옆바람(`g.env_wind`), 탄이 느려지는 자리(`g.env_slow`), 기체를 끄는 자리(`g.env_pull`)는 양쪽이 같은 식으로 계산한다. 쏘아 맞히는 주머니는 적(`FOES`, `"env": true`)이지만 `foes_clear()`·처치 보상에서 빠진다(유도는 웨이브에서만 노린다). 그림은 `env-*`·`strip-draft`·`strip-updraft`·`strip-veil`·`strip-ice`. 시험 호출 `zone-<구역 id>`, `env-<기믹>`(하나를 바로 낸다), `envtouch`. 구역끼리 난이도는 `DSRL_REACT=0.3 scripts/wave-sim.gd`(서툰 봇)로 견준다 |
| 웨이브 측정 | `scripts/wave-sim.gd -- zone <캐릭터> <시드 수> <구역 0~2> [세계 id,…]` 웨이브만 통째로, `-- one …` 배치 하나씩 (체력 합·시간·맞은 수) |
| 코옵 점검 | `scripts/coop-check.gd` — 방장과 게스트의 런을 한 프로그램에서 이어 모든 캐릭터를 양쪽 자리에 앉히고 카드를 다 달아 돌린다. 인자 0~3 으로 네 몫을 동시에 돌리면 30초쯤. "어긋남 0" 이고 스크립트 오류가 없어야 한다 |
| 밸런스 측정 | `scripts/balance-sim.gd` — 화면 없이 런을 끝까지 돌린다 (탄을 피하는 봇, 무작위 강화). `godot --headless --path . -s scripts/balance-sim.gd -- <캐릭터 id,… 또는 all> <시드 수> [dash\|dps\|dpsmax\|dps6\|dps1]`. 인자가 없으면 런을 끝까지 돌려 보스별 시간을 찍는다. `dash` 는 대시로 탄을 뚫고 다녀 게이지를 재고, `dps` 는 강화 없이 보스 밑에서 20초 화력을 잰다(멀리·가까이·좌우로 흔들며). `dpsmax` 는 강화를 다 모은 상태로, `dps6` 은 무작위 6장(한 런 분량)을 고른 상태로, `dps1` 은 공격 카드 하나씩 최대 단계로 기본과 비교한다. 마무리·기세·대시·저속 카드는 이 측정에 잡히지 않는다. 캐릭터마다 사람이 할 법한 자리는 `game/run/bot.gd` 의 `STYLE`. `audit` 는 보스 페이즈마다 회피 봇이 맞은 수·궁지·기습·탄 수를 찍는다 |
| 플레이어 탄의 피해 | `pierce` 는 적과 겹친 동안 **초당** `dmg`, `pen` 은 적마다 한 번씩 `dmg` (꿰뚫는 수). 빠르게 지나가는 꿰뚫는 탄은 `pen` 을 쓴다 |
| 페이즈별 브금 | 보스 정의 `"music_phase": {페이즈: "곡"}` → `play.gd` 의 bossShift |
| 탄 모양 추가 | `scripts/make-sprites.py` 에 그림(그 뒤 `scripts/make-glow.py`), `game/core/assets.gd` 의 `BULLET_SHAPES` 에 성질. 새 구역 보스 탄: 스칼렛 `cannon`(포탄, red·cyan), `chain`(닻 사슬 고리, cyan, 진행 방향으로 돈다), `anchor`(닻, cyan, 닻머리가 진행 방향), `skull`(유령 해골, cyan·red) / 리베타 `tracer`(예광탄, red·gold), `puff`(비행운 뭉게, white·red), `bomb`(폭탄, red) / 엔쥬 `ink`(먹 방울, red·gold), `weight`(저울추, gold), `seal`(도장, red, 돈다), `link`(사슬 고리, gold) / 마이트 `feather`(깃털, gold·blue, 진행 방향으로 눕는다), `slab`(작은 석판 조각, gold·blue, 돈다) / 메아리 `print`(범 발자국, white·gold, 발가락이 진행 방향), `knot`(머리카락 타래, white, 천천히 돈다), `tal`(종이 탈, white·gold) / 스카디 `arrow`(얼음 화살, white·cyan, 진행 방향으로 돈다) / 아우렐리아 `gem`(깎은 보석, red 루비·green 에메랄드·white 다이아몬드·gold 금 조각상, 돈다), `flake`(금박 조각, gold·white, 진행 방향). 금화는 기존 `coin:gold` / 아스모 `drop`(잉크 방울, violet·pink, 진행 방향), `heart`(하트, pink·violet), `abca`…`abcz`(잉크 글자 A~Z, pink·violet, 돌지 않는다), `cbar`(검열 띠 조각, pink. 보이지 않는 판정이고 띠 그림은 보스 그리기 훅이 조각 무리 길이에 맞춰 그린다) / 멜리사 `cell`(꿀 칸, gold·violet, 꼭짓점이 양옆인 육각, 판정 6), `honey`(꿀 방울, gold·amber, 진행 방향), `sting`(독침, gold·violet, 진행 방향), `pool`(꿀 웅덩이, gold, 판정 9). 꿀 방울이 `honey` 인 것은 `drop` 을 아스모 잉크가 쓰고 있어서 |
| 한 구역의 구역 보스 여럿 (태엽·빙하·장터·둥지는 셋) | 구역 파일의 `var more_bosses := [보스 정의, …]` (첫 보스는 `boss`). `index.gd` 의 `zone_bosses(w)`·`boss_def(w, id)`·`find_boss(id)`. 구역을 시작할 때 `run.gd` 의 `pick_zone_boss()` 가 `g.rng` 로 하나를 골라 `g.zone_boss` 에 둔다. 혼자 할 때는 캐릭터 스크립트의 `boss_of`(그 캐릭터였던 보스 id)를 뺀다. 게스트에게는 `z` 의 4번째 값과 `B` 의 7번째 값(보스 id)으로 알린다. 시험 명령 `zb-<보스 id>`. 예: 가라앉은 신전 `temple.gd` 는 `const SC = preload(…scarlet.gd)` 로 `var more_bosses := [SC.new().boss]`(미믹 상자의 `fire` 도 `SC.mimic`), 태엽 `clockwork.gd` 는 `RV`(리베타), 저승 `underworld.gd` 는 `EN`(엔쥬), 사막 `desert.gd` 는 `MT`(마이트), 장터 `dokkaebi.gd` 는 `MR`(메아리)·`BGS`(불가사리), 빙하 `aurora.gd` 는 `var more_bosses := [preload("…/skadi.gd").new().boss]`(스카디), 둥지 `dragon.gd`·도서관 `library.gd`·숲 `forest.gd` 도 같은 방식으로 `aurelia.gd`·`asmo.gd`·`melissa.gd` |
| 구역에 따른 패턴 겹 | 보스 정의의 `"layers": [func(g, e), …]` — 깊은 구역에서 페이즈 패턴과 함께 매 갱신 불린다(전환·등장 중에는 안 불림). 겹 수는 `run.gd` 의 `layer_n(e)`, 표는 `cfg.gd` 의 `LAYERS`(구역 보스 0·1·2, 중간보스 0·0·1). 겹은 자기 타이머 이름(`e.cd` 키, 예 `"L1a"`)을 따로 쓰고 `e.v.pos` 를 바꾸지 않는다. 바닥 패턴 중에 쉬려면 겹 안에서 `e.hp / e.mx < 0.12` 를 본다. 시험 명령 `layers0`~`layers2`(`layers-` 는 구역대로), 도감 미리보기는 구역 버튼대로 |
| 보스였던 캐릭터 | 초상화는 `assets/characters` 에 없으면 `assets/bosses/<asset>-portrait-<표정>.png` 를 쓴다. 없는 표정(smile·laugh·sad 등)은 캐릭터 스크립트의 `var face_alias := {"smile": "smirk"}` 로 대신한다(`assets.gd` 의 `load_char`). 캐릭터 스크립트의 `var boss_of := "<보스 id>"`(혼자 할 때 그 보스가 안 나옴), `var unlock_boss := "<보스 id>"`(그 보스를 한 번 쓰러뜨려야 살 수 있음, `index.gd` 의 `unlock_ready`, 가격 `cfg.gd` 의 `BOSS_UNLOCK_PRICE`) |
| 보스가 직접 그리는 것 | 보스 정의의 `"draw": func(c, g, e)` — `draw.gd` 의 `_foes` 가 보스 몸을 그린 뒤 부른다. 보기용(판정 없음)이고 호스트·게스트가 각자 그린다. 게스트에는 `e.v`·`e.pt` 가 없으니 `e.phase`·`e.state`·`e.st`·플레이어 위치처럼 양쪽에 있는 값으로 그린다(미라벨 분신·거울, 니힐 메아리·포탈 그림자). `draw_set_transform` 을 쓰면 흔들림 `D.off` 를 더하고 끝나면 `draw_set_transform(D.off, 0, ONE)` 으로 돌려 둔다. 몸 뒤에 그릴 것(쿠로하 꼬리)은 `"draw_back"`. 움직이는 사물을 그리려면 판정 없는 '그림 운반 탄'(`ghost` 99 + `tag` + `fuse`)을 쏘고 훅이 그 자리에 그린다(게스트에도 탄으로 전해진다). 스칼렛은 그림 운반 탄 대신 표시 광선(`style` `"x-galleon"`·`"x-sloop"`·`"x-parrot"`)을 보고 갤리온(미끄러져 들어와 포문이 차례로 달아오름)·작은 배·앵무새를 그린다(광선의 `t`·`warn` 으로 진행을 알아 게스트도 같은 때에 그린다). 엔쥬는 맺혀 멈춰 있는 탄(이름 `Eb…`)을 쏜 차례대로 이어 붓 획을 그리고(탄이 풀려 `halt` 가 0 이 되면 획도 사라진다), 저울·도장·그림 운반 탄 `Ewh` 자리의 불 수레바퀴·저승사자 둘 사이의 사슬을 그린다. 마이트는 표시 광선(`x-mt-…`)을 보고 법조문 석판(글자 없는 그림 기호 + 판결까지 남은 시간만큼 줄어드는 금 테두리)·봉인 원·수수께끼 판과 답 칸 셋·천칭을 그린다(게스트도 같은 때에 같은 석판을 본다). '규칙은 거짓말하지 않는다': '멈춰라' 판결 때 봉인 안의 탄은 `g.clear_bullet` 로 지우고, 겹·다른 공격은 '멈춰라' 석판이 곧 나올 때(`_peek_rule`) 기체를 겨누지 않는다. 메아리는 탄 이름으로 그린다 — 발자국 `Mf<번호>p<플레이어>`(이어진 길, 지금 밟히는 자리에 그 기체 그림을 하얗게 바래 가로 띠로 어긋나게 그린 '일그러진 메아리'), 그물 매듭 `Mn<번호>_<x>_<y>`(그물 가운데 둘레 각도 순으로 이어 머리 가닥, 틈은 잇지 않음), 웃음 표식 `Ml`(터지기까지 남은 시간만큼 줄어드는 고리), 흉내 도깨비불 `Mw…`(흐린 동안 둘레 고리: 흉내는 푸른빛, 참은 흰빛). 발자국 길은 호스트가 0.1초마다 플레이어마다 적는 기체 위치 기록(`meari.gd` 의 `_record`)으로 만들고, 코옵이면 두 기체를 번갈아 되짚는다. 스카디는 표시 광선 `x-scope`(가까운 기체를 따라오며 조여 드는 조준경과 점선 조준선)·`x-lock`(잠긴 흰 표적)을 보고 그리고, 덫은 그림 운반 탄(이름 `Ktr…`, `fuse` 가 덫의 수명)을 보고 표시 → 떨어짐 → 걸림 → 닫히기 전 떨림을 그린다(호스트가 기체와의 거리를 재어 `clear_bullet` 하고 닫는다). 흰 늑대 졸개도 이 훅이 그린다. 아우렐리아는 무대 조명과 둘레를 도는 금화를 `"draw_back"` 에, 표시 광선 `x-au-…`(거울 금화와 꺾이는 반사광 길·금화 더미 윤곽·숨결 부채꼴·동전 떨어질 자리)과 보석 목걸이(탄 이름 `An…` 무리를 각도 순으로 금 사슬로 잇는다)를 `"draw"` 에 그린다. 쌓이는 금화(`Ah…`)와 숨결에 굳는 보석(`Ab…`)은 `g.morph` 로 깜빡임·금 조각상(`gem:gold`, 멈춤)·금박 조각 갈라짐을 알린다. 아스모는 표시 광선(`x-asmo-…`, 광선 자리 x = 가운데 − len/2)으로 잉크 웅덩이(물결진 먹빛 테두리·도는 잉크 결·윤기·거품)·떨어질 자리(조여 드는 윤곽과 포물선으로 날아오는 잉크 덩이)·새끼 웅덩이 예고(뻗어 나가는 잉크 줄기)·금서의 책장(마도서에서 날아와 펼쳐짐)·책갈피와 덮일 범위·바닥의 검열 띠(예고 동안 칠해 가는 붓끝, 켜지면 검은 띠에 자홍 테·반짝임·섞인 단어. 글자는 띠마다 고정된 seed 로 그리기 쪽에서 골라 `g.rng` 를 쓰지 않는다)를 그리고, 탄 이름으로 책장 글자 `Ap<번호>`(책장 위에 있는 동안 또렷하게, 같은 낱말 이웃 글자를 잇는 붓 획, 막 쓴 글자에 깃펜), 검열 띠 조각 무리 `Ac…`·`Aq…`(길이에 맞춘 띠 하나), 웅덩이 거품 `Ab…`, 하트 낙인 `Ah<번호>_<x>_<y>`(흐린 동안 하트 탄을 잇는 자홍 선, 맨 위 틈은 잇지 않음)를 그린다. 웅덩이는 `pool_n` 으로 세어 `K.pl_cap` 이면 새끼를 틔우지 않는다. 멜리사는 표시 광선 `x-ml-comb` 로 벌집판의 칸 테두리를, 흐린 꿀 칸 탄(`cell:gold`)마다 아래에서 차오르는 꿀 높이(남은 흐림 시간)를, 날아가는 꿀 웅덩이 탄(`pool:gold`)의 멈출 자리(빠르기 ÷ 감속)에 점선 고리를, `x-ml-lance` 로 조준선·창 폭 테두리와 찌르는 독침 창(금 자루, 검은 줄무늬, 검은 독침)을 그린다. 일벌 졸개도 이 훅이 그린다 |
| 서리 누적 (멈추면 느려지는 구역) | 보스 정의의 `"frost": [페이즈 번호]`. `run.gd` 의 `frost`(켜진 정도)와 기체의 `Player.frost`(0~1). 각자 자기 기체만 따진다(`_frost_step`). 수치는 `cfg.gd` FROST, 그리기는 `draw.gd` `_frost` (로키) |
| 느려지는 구역 | `g.beam` 의 `deny` 구역에 `speed` 를 1보다 작게 준다(`deny:"slow"` 처럼 이름만 붙은 것도 판정 없는 구역이 된다). 겹치면 가장 느린 값 (발레리 서행 칙령) |
| 보스 윤곽색 | 보스 정의의 `"rim": "색"` — 어두운 몸이 배경에 묻힐 때 윤곽을 그 색으로 (츠즈라·미라벨) |
| 화면 밖으로 나가는 보스 | 보스가 자기 위치를 화면 밖으로 옮겨 날아갔다 돌아온다(리베타). 따로 켜는 값은 없고 위치만으로 정한다. `run.gd` 의 `foe_away(e)`: 화면 밖(x < -2, x > W+2, y < -4, y > H+2)이면 참 — 위치만 보므로 게스트도 같은 답을 낸다(알릴 것 없음). 밖에 있는 동안 무적(`boss_invuln`, 체력 막대는 무적 색), 몸에 닿지 않고, `nearest()` 가 건너뛰며 유도탄의 `lock` 도 다시 고른다(화면 밖까지 쫓지 않는다). 게스트: 보스의 목표 위치가 지금 자리에서 150 넘게 떨어져 있고 어느 쪽이 화면 밖이면 보간하지 않고 바로 옮긴다(화면을 가로질러 미끄러지지 않게). 그리기 `draw.gd` 의 `_away_mark`: 싸우는 중에 밖에 있으면 가장 가까운 가장자리에 보스 색 꺾쇠 둘과 흰 점이 깜빡인다(가까울수록 크고 진하다). 밖에 있는 시간도 페이즈 시간에 들어가므로 `phase_t` 를 줄여 맞춘다(리베타 [9, 11, 18]). 시험 명령(`play.gd`): `killboss` 는 무적(화면 밖·전환 중)과 상관없이 `g.kill` 로 쓰러뜨리고, `hurtboss` 는 화면 밖이면 체력을 직접 깎는다 |
| 보스 몸 기울기 | 보스 정의의 `"bank": k` — 가로 빠르기 × k 만큼(±0.55 라디안까지) 몸을 기울여 그린다(`run.gd` Foe 의 `bank`·`bank_x`, 그리기 `draw.gd` 의 `_foe`). 위치로 양쪽이 각자 구한다. 리베타 0.0022 |
| 구역 파일 밖의 보스 정의 | 길면 `worlds/<id>.gd` 에 `var boss := {…}` 로 두고 구역 파일에서 `var more_bosses := [preload("…/<id>.gd").new().boss]` (츠즈라·미라벨·시안·스칼렛·리베타·엔쥬·마이트·메아리·스카디·아우렐리아·크림힐트·아스모·멜리사) |
| 실·물결 광선 | `g.beam` 의 `style: "silk"`(가는 실 그림)·`wave`(물결치는 광선, 츠즈라) |
| 보스가 그리는 판정 칸 | `g.beam` 의 `style: "x-…"` 는 판정은 광선 그대로(직사각형: 폭 `width` × 길이 `len`)이고 그림은 보스 정의의 `"draw"` 가 `g.beams` 를 보고 그린다. 켜지는 순간의 출발점 섬광이 어울리지 않으면 `noflash: true`. 균열의 시안: `x-erase`(삭제 칸), 판정 없는 표시는 `life: 0`(`x-lock` 조준선, `x-drag` 끌기 미리보기). 끌리는 탄 덩어리는 태그(`Rdg…`)가 붙은 탄을 묶어 나이 `b.t` 로 그린다(게스트도 같다) |
| 조작 금지 구역 | `g.beam` 에 `deny: "dash"`(안에서 대시를 시작할 수 없다) 또는 `deny: "focus"`(안에서 저속이 안 된다), `speed`(안에서의 이동 속도 배율)를 주면 그 광선은 **판정이 없는 구역**이 된다(직사각형: 폭 `width` × 길이 `len`, 예고 `warn` 뒤 `life` 초). 광선은 양쪽에 똑같이 있으므로 각자 자기 기체만 따진다(`run.gd` `_ctrl_zone` → `p.deny_dash`·`p.deny_focus`·`p.zone_sp`). 금지된 대시를 누르면 `deny` 사건(짧은 소리)과 HUD 대시 표시가 붉게 깜빡인다. 그림은 보스가 `x-…` 모양으로 직접 그린다(균열의 시안 `x-deny`) |
| 바람 구역 | 같은 틀에 `deny: "wind"`, `push`(초당 미는 거리), `near`(끌어당길 때 중심에서 이만큼 안쪽이면 끌지 않는다. 크림힐트의 말뚝 사슬), `pa`(미는 방향)를 주면 그 구역 안의 기체가 밀린다(`p.zone_push`. 대시 중에는 밀리지 않고, 판정은 없다). 균열의 베드르폴니르의 돌풍(`x-wind`) |
| 사라질 때 터짐 그림 빼기 | `g.shoot` 의 o `nopop` — `fuse` 로 사라질 때 기본 터짐(pop)을 붙이지 않는다. 콘텐츠가 고유 이펙트를 붙일 때(시안 글리치) |
| 캐릭터 그림을 적 아래에 | 캐릭터 스크립트의 `draw_back(c, g, p)` — 적보다 먼저 그린다. 보스를 가리면 안 되는 큰 그림(쿠로하 흑월, 노엘 유성 마법진) |
| 캐릭터 그림을 탄 위에 | 캐릭터 스크립트의 `draw_over(c, g, p)` — `draw.gd` 의 `field` 가 탄·광선·환경 연출까지 다 그린 뒤 부른다(HUD 아래). 화면을 덮는 연출에만 쓴다(우로보로스 버스트 '한입'의 턱·암전·금빛 고리). 코옵에서 남의 것은 옅게 그려 상대 화면을 가리지 않는다. 빛 번짐 층은 그 아래라 불투명한 그림이 가린다 |
| 두 번째 전투 방식 | `game/content/<id>_b.gd` 가 첫 번째 스크립트를 `extends` 로 이어받고 `form = 2`, `form_name` 을 둔다(id 는 같다). `index.gd` 의 `FORM_SCRIPTS` 에 등록한다. 저장은 `forms`(산 캐릭터)·`form`(고른 방식), 판을 열 때는 늘 `Content.formed(저장, 캐릭터)` 를 거친다. 코옵 시작 신호와 측정 스크립트는 `"marin#2"` 처럼 적고 `Content.character` 가 푼다. 새로 생기거나 효과가 바뀐 카드에는 `"form": true` 를 달아야 카드 도감에 따로 나온다. 첫 번째에만 있는 카드 id 는 `init` 에서 `p.up` 에 0 으로 넣는다 |
| 캐릭터 고유 사건 (코옵) | `g.kit_event(p, data)` (run.gd) — 호스트가 정한 캐릭터 사건을 게스트에 알린다(사건 `kv`). 게스트는 캐릭터 스크립트의 `on_kit(g, p, data)` 로 받는다. 노엘 물약(종류·목표·자리)은 호스트만 정한다. 게스트 자신의 기체에서 일어난 사건처럼 어느 쪽에서든 알려야 할 때는 `g.kit_tell(p, data)`: 호스트면 사건 `kv`, 게스트면 요청 `kv` 로 보내고 호스트가 `on_kit` 을 부른다(상대 화면에서만 불린다. 보기용 연출에만 쓴다) |
| 캐릭터가 피격을 가로채기 | 캐릭터 스크립트의 `on_hit(g, p, src) -> bool` (run.gd `_evade`) — 자기 기체가 맞기 직전에 부른다. `src` 는 적 탄(사전), 적의 몸이면 `"body"`, 광선이면 `"beam"`. `true` 를 돌려주면 그 피격은 없던 일이 된다(탄은 지우지 않는다). 피격 판정은 각자 자기 기체만 하므로 호스트·게스트 어느 쪽에서든 자기 화면에서 불린다 |
| 대기 시간 없는 추가 대시 | `g.extra_dash(p, dir)` (run.gd) — 자기 기체를 그 방향으로 한 번 더 대시시킨다(`_start_dash` 의 `free`: 대시 대기 시간을 건드리지 않는다). 무적·`on_dash`·`on_dash_end`·코옵 알림은 보통 대시와 같다 |
| 무명객 (예지) | `game/content/mumyeong_p.gd`. 직접 누른 대시가 끝나면(`on_dash_end`) 예지 창을 열고, 그동안 `on_hit` 에 탄이 오면 `_safe_dir`(둘레 방향마다 도착할 자리의 탄 예측·광선·적의 몸·벽을 감점)로 방향을 골라 `g.extra_dash` 하고 `g.kit_tell(p, ["fore"])` 로 상대 화면에도 연출(잔상·예지의 눈·새 울음)을 낸다. 자동 대시는 `auto_next` 로 가려 예지를 다시 열지 않는다. 버스트의 폭풍·어둠은 `draw_back`(코옵 남의 것은 옅게), 돌풍·벼락·잔상·바람 새는 `draw_under`. 벼락 대상은 무작위 없이 고른다(양쪽 화면이 같다). 피해·느림은 호스트, 탄 지우기는 `g.block_bullet` |
| 보스 캐릭터의 플레이어판 | `game/content/<id>_p.gd` (`kuroha_p`·`noel_p`·`fa00_p`·`lyra_p`·`elise_p`·`shiori_p`·`nefer_p`·`hongran_p`·`sigri_p`·`igna_p`·`astrea_p`·`silva_p`·`cyan_p`·`asmo_p`·`rivetta_p`·`skadi_p`, 보스 패턴 파일과 이름이 겹치지 않게 `_p`). id 는 보스와 같고 `unlock_boss`·`boss_of`·`face_alias` 를 둔다. 이펙트는 `fx/dsrl/<id>p-*.js` → `assets/fx/<id>p-*`. 리라: 음파 고리·콘서트 박자 고리는 코드로 그린 물결 고리(`_wring`)라 판정 반지름과 그림이 맞고, 퍼지는 앞머리가 지나간 적에게 한 번씩 맞는다. 콘서트장(어둠·조명·레이저·응원봉)은 `draw_back`, 꽃가루(보기용 `g.vrng`)·고리·거품·마이크는 `draw_under`. 엘리제: 멈춘 시간에 쏜 톱니는 캐릭터가 직접 미끄러뜨려 세우고(엔진이 내 탄을 멈춰 두므로), 피해는 쌓아 두었다가 다시 흐를 때 주며, 적 탄은 `b.ghost` 를 늘려 흐리게 한다(위 '시간 정지'). 시오리: 베인 자리·일섬 자국·혼 사슬은 코드로 그린다. 코옵: 셋 다 모습은 양쪽, 피해·묶음·취약은 호스트(`g.hurt`·`g.stun`·`g.vuln`·`g.slow`). 게스트에는 kill 사건의 owner 가 없어 처치에 붙는 보기용 그림(시오리 혼 조각 등)이 게스트 화면에 안 보인다. 네페르: 앙크 광선·라의 눈 광선은 코드로 그린 햇살 광선(`_sunbeam`)이라 판정 폭과 그림 폭이 맞고, 앙크 광선 피해는 긋는 순간 한 번, 라의 눈은 광선 이름마다 적당 0.2초에 한 번(`_ray_hit`). 라의 눈(하늘 물듦·광선·눈)은 `draw_back`, 앙크·신기루·태양의 배·순간이동 빛 흐름은 `draw_under`. 신기루 미끼는 `g.add_decoy`. 홍란: 도깨비불은 판정 없는 목록(`p.kit.fires`)으로 양쪽에서 돌고, 쏘는 불덩이는 플레이어 탄(날아간 시간에 따라 피해가 줄어 가까울수록 셈). 둔갑 물결이 닿은 적 탄은 `g.block_bullet` 로 지우고 엽전으로 바꿔 띄운다(거둔 수는 양쪽에서 세고 피해·이자 게이지 환급은 호스트만). 시그리: 오로라 장막·돌격 길·무지개 다리는 `draw_back`, 빛 날개·창·얼음 꽃·표식·돌진 잔상은 `draw_under`. 돌격하는 창은 적장 쪽으로 가로 빠르기를 가속해 휜다(돌격 목표는 각자 고르므로 게스트 화면의 휘는 길이 조금 다를 수 있지만 피해는 호스트 것만 든다). 셋 다 피해·느림·취약은 호스트(`g.hurt`·`g.slow`·`g.vuln`). 이그나: 화룡의 그림자·붉은 하늘·지나간 줄의 불길·불타는 궤적은 `draw_back`(적 아래), 숨결·운석·돌진 날개·타오름·위압 표식·외로운 불꽃은 `draw_under`. 청염은 색 변형 `ignap-breath-blue`(`fx/dsrl/variants-ignap.json`). 숨결이 녹인 탄·그림자와 운석이 지운 탄은 `g.block_bullet`. 아스트레아: 버스트의 밤하늘·별빛 기둥·넘어가는 책장(종이 면·글줄·별자리·말린 가장자리)은 `draw_back`, 금서·별자리 예고 점선·별자리 광선·천구 그물·별 새김·순간이동 별가루는 `draw_under`. 책장 가장자리 높이는 `_page_y`(코사인 가감속). 대시 책장(`astreap-page`)은 나타날 때 거꾸로 그린다(`p.kit.draw_sheet` 의 `rev`). 별자리 목표는 각자 고르므로 게스트 화면의 선이 조금 다를 수 있지만 피해는 호스트 것만 든다. 탄 느림은 `g.slow_bullets`. 실바: 묶음은 공용 `g.stun`(보스는 `g.slow`). 세계수·우듬지·뿌리는 `draw_back`, 덩굴 포탑과 줄기·채찍·묶인 적의 덩굴 감김·포자·장막·꽃잎이 된 탄·개화 물결·나이테는 `draw_under`. 꽃잎이 된 탄은 보기용 목록(`p.kit.petals`, `g.vrng`)이라 양쪽에서 각자 그린다. 포자 터짐은 숲 구역의 `efx-forest-spore`. 셋 다 피해·묶음·느림·취약은 호스트, 탄 지우기는 `g.block_bullet`. 시안: 이펙트는 보스 것(`cyan-window`·`-pink`·`-err`, `cyan-glitch`·`cyan-band`·`cyan-click`·`cyan-crash`, 공용 `efx-pop-cyan`)을 다시 쓰고, 커서·데이터 탄·진행 막대·선택 상자·방화벽 줄은 코드로 그린다. 홀로그램 창은 `cyan-window` 시트의 칸을 열림(0~13)·떠 있음(14~52)·닫힘(53~60)으로 나눠 창 수명에 맞춰 고른다(`_win_frame`). 버스트의 어두운 화면·데이터 비트·오류 창은 `draw_back`, 패킷 창·방화벽·해킹 표식·순간이동 색 분리 잔상(캐릭터 그림을 가로 띠로 잘라 어긋나게)·선택 상자·진행 막대 창(글꼴 Galmuri9)은 `draw_under`. 경직은 공용 `g.stun`(보스는 `g.slow`), 적마다 한 번만 걸어(`seen`) 알림 사건이 넘치지 않게 한다. 해킹 표식의 '느려짐'은 그 적의 시간을 늦추는 `g.slow` 라 쏘기도 느려진다(이미 쏜 탄은 그대로). 아스모: 이펙트를 새로 굽지 않고 보스의 `asmo-ink`·`asmo-brand`·`asmo-kiss`·`asmo-tome` 을 다시 쓰며, 웅덩이 윤곽·검열 띠·작은 하트는 보스 파일(`worlds/asmo.gd`)의 정적 그리기 함수 `_blob`·`_band`·`_mini_heart` 를 `preload` 로 빌려 플레이어 색으로 그린다. 웅덩이·새끼 줄기·버스트의 어스름은 `draw_back`, 날아가는 잉크 덩이·낙인·흩날리는 책장·마도서·검열 띠는 `draw_under`. 웅덩이(`p.kit.pools`)·띠는 무작위 없이(새끼 방향은 가까운 적, 없으면 웅덩이 번호로 돌린 방향) 양쪽이 같은 규칙으로 굴린다. 웅덩이 피해·느림은 0.25초마다 호스트(`g.hurt`·`g.slow`, 알림 사건이 넘치지 않게), 띠·끈적한 잉크의 탄 지우기는 `g.block_bullet`. 리베타·스카디: 별 수·에이스 타임, 표식·늑대·덫은 호스트가 정하고 `g.kit_event` 로 게스트에 알린다(`on_kit`). 동료기 그림은 `assets/characters/rivetta-wing.png`(위를 본다) |
| 중간보스 | 구역 파일의 `var midbosses := [보스 정의, …]`(정의 형식은 구역 보스와 같고 `index.gd` 가 `"mid": true` 를 붙인다). `run.gd` 진행: 웨이브 `C.PICK.mid_after` 개 뒤 화면이 비면 `midwarn`(경고음, 게스트에 `mw`) → `spawn_boss(i)`(i 는 `g.rng`, 게스트에 `B` 의 6번째 값) → `mid` → 물러나면 `_end("midPick")`. 체력은 `C.MIDBOSS.hp_k` 배. `play.gd` 가 `mid` 보스는 이야기·곡 바꾸기를 건너뛰고 이름표(`mid_card`, 그리기 `hud.gd`)를 띄운다. 시험 명령 `mid-<id>`, 측정 `balance-sim.gd -- <캐릭터> 1 mid [id]` |
| 보스 패턴 이펙트 | 패턴에서 `g.efx(이름, x, y, {sc, rot, flip, a, col, under, over, sp, dur, follow})` (`run.gd`). 보기용이라 판정이 없고, 호스트가 부르면 게스트에게 `F` 사건으로 알린다. 시트는 `fx/dsrl/efx-*.js` → `scripts/bake-fx.sh` → `assets/fx/`. 공용 `efx-gather-<색>`(모임)·`efx-pop-<색>`(터짐)·`efx-flash-<색>`(광선 섬광) 10색은 `fx/dsrl/variants.json`, 구역별 색 변형은 `variants-*.json`. 색 이름은 `g.efx_col(탄 이름 또는 색)`. 자동으로 붙는 것: `P.mark` 맺힘·터짐(마지막 인자 `fx` false 로 끔), `P.charged*` 모임(`"no_fx": true`), 광선이 나가는 순간(`_update_beams`, 양쪽에서 각자). 그리기는 `draw.gd` 의 `_efx` — under 는 적 아래, 기본은 적·플레이어 위·광선 아래, over 는 광선 위. 탄은 언제나 맨 위. 보기용 무작위는 `g.vrng`. 수치는 `cfg.gd` 의 `EFX` |
| 콘텐츠 효과음 | `run.gd` 의 `g.sfx(이름, gap, vol, net)` → "sfx" 사건을 `play.gd` 가 받아 `snd.play` 로 튼다(`assets/audio/<이름>.mp3`). 캐릭터 코드는 양쪽에서 돌므로 각자 튼다(`net` 거짓). 보스·적 패턴처럼 호스트에서만 도는 코드는 `net` 참 — 호스트가 "S" 사건으로 게스트에게도 보낸다(스칼렛 포격·경고음 등) |
| 예고 도구 | `patterns.gd`: `later`/`run_later`(t 초 뒤 실행, 페이즈 맨 앞에서 `run_later` 를 부른다), `warn_line`(맞지 않는 예고 띠), `mark`(흐리게 맺혔다 사라지며 콜백), `charged`·`charged_fan`·`charged_ring`(맺혔다 날아가는 탄), `row_gap`(틈 있는 탄 줄) |
| 강화 흐름 | 구역마다 두 번: 웨이브 `C.PICK.mid_after` 개 뒤 화면이 비면 (중간보스를 쓰러뜨린 뒤) `_end("midPick")`(구역 중간), 보스 뒤 구역 끝. 제시는 `run.gd` 의 `roll_upgrades`(고유 `PICK.uniq` + 공용 `PICK.common`, 공격 1장 이상, 수비 `PICK.def_max` 장까지), 적용은 `apply_upgrade`. 코옵에서 둘 다 골랐는지는 `pick_n` 으로 센다 |
| 강화 카드 형식 | `{"id", "branch": "기본·보조·버스트·대시·특성"(변형은 " · 변형"), "cat": "atk\|def\|util", "name", "max", "excl": [함께 못 고르는 id], "desc": func(lv), "apply"?: func(g, p, lv)}`. 캐릭터 고유는 캐릭터 파일의 `upgrades`, 공용 12종은 `game/content/upgrades.gd`. 단계는 `p.up[id]`, 공통 배율은 `p.mods` (`rate` 기본 공격 간격, `bdur` 버스트 지속, `dash_cd` 등) |
| 플레이어 탄 옵션 (강화용) | `lock`(그 적만 따라감), `pen`·`skip`(꿰뚫기·이미 맞힌 적 건너뜀), `pierce`(초당 피해), `clear`(탄 지움), `life`, `turn`(유도 회전), `range`, `on_hit` |
| 누가 쏜 탄인가 | 적 탄의 `b.src` 는 쏜 적의 id, 적의 `shot_t` 는 마지막으로 쏜 시각 (`_update_foes` 가 패턴을 돌리는 동안 `_shooter` 로 잡는다). 되받아치기·'쏜 적에게' 류 강화가 쓴다 |
| 스침에 반응 | `g.on("graze", func(p, b))` — 스친 탄 `b` 를 넘긴다. 게스트가 받은 상대 스침에는 `b` 가 없다(null) |
| 보스 체력 | 보스 정의의 `phase_t` (페이즈별 버틸 초) 합 × `C.BOSS_REF_DPS` × 구역 배율 (`run.gd` 의 보스 생성). 페이즈 경계도 `phase_t` 비율로 나눈다. `hp` 를 직접 주면 그 값 |
| 대사 | `game/content/story/*.json` |
| 하트 드롭·대시 회피 게이지 | `cfg.gd` 의 `HEART`·`DODGE`. 하트는 `run.gd` 의 `_drop_heart`·`_update_hearts`(코옵: 호스트가 `hs` 떨굼·`hp` 주움을 알린다), 대시 회피는 `_update_bullets` 의 대시 중 처리 |
| 캐릭터별 대시 | 캐릭터 파일의 `var dash := {"kind": "teleport\|charge\|leap"}`(시간 기본값은 `cfg.gd` 의 `DASH_KIND`). 훅: `dash_target(g,p,to)`(도착점 바꾸기), `on_dash`(시작, 양쪽), `dash_tick(g,p,k)`(매 프레임, k=진행도 0~1. 도약 높이 `p.hop` 을 바꿀 수 있다), `on_dash_end`. 경로 위치는 `g.dash_at(p,k)`, 대시로 지운 탄을 회피로 셀 때 `g.dash_dodge(p,b)`. 피해는 `g.hurt`(호스트만), 탄 지우기는 `g.block_bullet` |
| 캐릭터가 스스로 거는 이동 속도 | `p.kit_sp`(배율, 기본 1). 캐릭터의 `update` 가 매 갱신 정한다 (리베타 에이스 타임). 저속 중에만 달라지는 동작은 `p.focus_in` 을 보되, 대시하는 동안에는 꺼지므로 `if p.dash_t <= 0.0: k.hold = p.focus_in` 처럼 대시 전의 상태를 이어 간다. 저속을 푸는 순간에 일어나는 일은 자기 기체에서 정하고 `g.kit_tell` 로 알린다 (루카 던지기, 사하 칼날 대시) |
| 모바일 조작 | 조이스틱·쓸기는 `inp.gd`(손가락 역할 stick/swipe/drag/버튼), 버튼 자리는 `main.gd` 의 `layout()`, 그리기는 `overlay.gd` |
| HUD | `game/scenes/hud.gd` |
| UI 틀·아이콘 | 틀은 `assets/ui/frame-*.png` 와 `frames.json`(9칸 분할 여백·늘림), 그리는 곳은 `ui.gd` 의 `nine`·`panel`·`button`. 아이콘은 `assets/ui/<이름>.png` 를 이름으로 불러 쓴다(`assets.icons`). 버스트 버튼 아이콘은 `icon-burst-<캐릭터 id>.png`, 설정 탭은 `tab-*.png` |
| 화면 배치·배율 | `game/main.gd` 의 `layout()` |
| 키 기본값·저장 항목 | `game/core/save.gd` |
| 저장 보호 | `game/core/save.gd`. `flush()` 는 `save.tmp` 에 다 쓰고 확인한 뒤 `save.json` 과 바꿔치기한다. 켤 때와 5분마다 온전한 저장을 `save.bak` 으로 남긴다. 켤 때 `save.json` → `save.tmp` → `save.bak` 차례로 온전한 것을 읽고, 깨진 파일은 `save-broken.json` 으로 남긴다. 되살렸으면 `note` 를 타이틀 화면이 띄운다 |
| 설정 항목 | `game/scenes/settings.gd` 의 `_items()` |
| 회상록 | `game/scenes/memoir.gd`. 본 이야기는 `save.d.seen`(줄 id), 들은 곡은 `save.d.heard`(`sound.gd` 의 `music()` 이 적는다). 구역·보스·곡 목록은 콘텐츠에서 뽑으므로 새로 넣어도 고칠 것이 없다 |
| 스킨 추가 | `game/content/shop.gd` 의 `ITEMS` 에 `{"id", "kind": "skin", "char", "name"(풀네임), "asset", "color", "cutin": [어두운, 중간, 밝은]}` 한 줄. 그림은 `assets/characters/skins/<asset>-sheet.png/.json`(기본 시트와 같은 칸 구성), `-portrait-<표정>.png`(기본과 같은 표정 이름), `-cutin.png`(+ `.json`). 그림이 없어도 기본 그림으로 돈다. 상점·콘솔·장착·코옵은 목록을 그대로 쓴다. 이펙트 색과 생김새는 `game/content/skinfx.gd` 의 `TABLE` 에 한 묶음(없으면 기본 이펙트) |
| 세트·다른 상품 추가 | 세트는 `ITEMS` 에 `{"id", "kind": "bundle", "name", "items": [상품 id…], "off", "art", "color"}` (배너 `assets/ui/shop/<art>.png` + `.json {"density": 2}`). 새 종류(수집품 등)는 `shop.gd` 의 `owned`·`reason`·`grant` 에 그 종류의 규칙을, `scenes/shop.gd` 의 카드에 미리보기를 더한다 |
| 버스트 컷인 | 그림만 넣으면 된다: 기본 캐릭터 `assets/characters/<asset>-cutin.png`, 스킨 `assets/characters/skins/<asset>-cutin.png`. 연출은 `game/scenes/cutin.gd`, 수치 `cfg.gd` 의 `CUTIN`. 버스트 이름을 정보창 글과 다르게 하려면 캐릭터 스크립트에 `var burst_name := "…"` |
| 해금 | 캐릭터 스크립트에 `var unlock := true` (가격은 `price`, 없으면 `cfg.UNLOCK_PRICE`. `unlock_boss`·`unlock_all` 이 있으면 `cfg.BOSS_UNLOCK_PRICE`). 저장은 `save.d.unlocked`, 판정은 `index.gd` 의 `locked()`, 타이틀 화면이 해금 버튼을 보인다 |
| 히든 보스·갈림길 | (새 히든 보스는 니힐의 4페이즈 `nihil_floor.gd` 의 `SRC`·`_cast` 에도 넣는다. 검사가 잡는다) 히든 구역은 구역 파일에 `final := true` 와 `hidden := {"after", "sway"}`(`"after"` 는 보스 id 하나 또는 배열 — 배열이면 모두. `"after_n"` 을 더하면 그 보스를 쓰러뜨린 횟수 조건. 균열의 우로보로스·베드르폴니르는 니힐 8번, 시페르비아는 `["asmo", "nihil"]` 각 1번), 갈림길 카드 글 `fork`(근원 쪽 글은 `rift.gd` 의 `fork`). `index.gd` 의 `hidden_worlds()`·`hidden_open(save, run_worlds, coop, rush)`(코옵·보스 러시는 조건 없이. `hidden := {"rush_only": true}` 인 구역은 보스 러시에서만 — 와카모 `wakamo_garden.gd`)·`final_world()`(히든은 빠진다). 마지막 일반 구역의 강화를 다 고르면 `upgrade.gd` 의 `_wait` 가 열린 히든 구역이 있을 때 `scenes/fork.gd` 를 띄우고, 고르면 `run.next_zone(구역 id)` → `run.route` → `begin_zone` 이 그 구역을 최종 구역으로 연다. 게스트는 "z" 사건의 구역 id 를 따라간다. 도감 종류 `"hidden"`(최종보스 다음, 구역 차례대로). 히든 구역이 여럿 열리면 갈림길 카드가 셋 이상이 되고 `fork.gd` 의 `CARD_MANY` 로 낮춰 화면에 다 넣는다. 틈 둘레를 도는 두 빛의 색은 `fork` 의 `orbs`(없으면 흰·검은 여우불). 히든 구역이 다섯이라 카드가 여섯 장까지 되면 카드가 더 낮아져(62 미만) 글을 위로 붙이고 줄 간격을 줄인다. 지금 히든 보스: 균열의 코하쿠 `rift_youkai.gd`(요괴의 산), 균열의 시안 `rift_scifi.gd`(폐허 도시), 균열의 우로보로스 `rift_dragon.gd`(용의 둥지), 균열의 베드르폴니르 `rift_forest.gd`(세계수의 숲), 오만의 악마 시페르비아 `high_shelf.gd`(별의 도서관. 균열의 갈래가 아니라 차원-42 의 악마). 시험 명령 `fork`(히든 전부), `hidden`(첫 히든), `hidden-<구역 id 또는 보스 id>`(예: `hidden-cyan_rift`). 콘솔 `/tb 균열의 시안` 도 된다 |
| 보스 러시 | `Run.new(..., rush_)` 의 `g.rush`. `_update_director` 의 `intro` 에서 웨이브 없이 `midwarn`(없으면 `warn`)으로 가고 `mid_done = true`, 중간보스를 쓰러뜨리면 `lives = max_lives` 와 사건 `["hl", lives]`(게스트도 같은 값으로) 후 `_end("midPick")` 으로 강화. 이어 구역 보스. `pick_zone_boss` 는 `rush` 면 내 캐릭터였던 보스를 빼지 않는다. 열림은 `index.gd` 의 `rush_open(save)`(니힐 `down >= 1` 또는 `codex_all`). 제목 `title.gd` 의 "rush" 항목, 로비는 호스트가 `rush` 를 골라 시작 신호 `"rush"` 로 보낸다. `play.gd` 는 `g.rush` 면 구역 입장 대화·후일담·배지·최고 점수·심도 진행을 건너뛰고(도감·격파 기록 `_codex()` 는 적는다 — 해금 조건에 들어간다) 차원석에 `C.RUSH.stones` 를 곱한다. 자기 보스 장면은 대본에 보스 id 로 들어 있고(`story-build.py`·`check-story.py` 가 허용) 일반 판에서는 그 보스가 안 나오므로 쓰이지 않는다 |
| 콘솔 명령 | `game/scenes/console.gd`. 명령 목록은 `CMDS` 표 한 곳(이름·사용법·설명·예)이고 `/help`·자동완성이 이것을 본다. 새 명령은 표에 한 줄과 `run()` 의 `match` 분기를 더하고, 인자 후보가 있으면 `_arg_names()` 에 넣는다. Tab 은 `_tab()`(후보 `_cands()`). 켜짐 상태는 `app.dbg`(`god`·`hitbox`, 저장 안 함): `run.hit_player()` 가 `god` 를, `draw._hitbox()` 가 `hitbox` 를 본다. `/fps` 는 설정의 `display.fps`. 실행은 `run()`. 여는 곳은 `main.open_console()` (콘솔 키, 설정의 빌드 글자 다섯 번). `/unlock`·`/lock` 은 `all`·`1`(캐릭터)·`2`(스킨)·풀네임(`_targets()`: 캐릭터 '칭호 이름'과 상점 상품 이름. 띄어쓰기 무시, 일부만 맞으면 후보, 없으면 편집 거리로 '혹시'). `/tb 보스 [구역]` 테스트 전투: `_bosses()`(모든 구역의 구역 보스·중간보스·최종보스)에서 이름을 찾아 저장된 캐릭터로 런을 만들고 `run.setup_test_battle()` 을 부른다. 웨이브 없이 그 보스만 나오고, 그 구역 보스 앞까지 골랐을 강화(구역마다 둘)를 무작위로 받는다. `g.test_tb` 면 끝나도 차원석·도감·격파 기록 없이 타이틀 화면으로 간다(`play.gd` 의 `_finish`·`_codex`) |
| 소리 음량·파일 | `cfg.gd` 의 `SFX_VOL`, `assets/audio/` |
| 브금 반복 지점 | `assets/audio/loops.json` (곡마다 [시작, 끝] 초). 원본 `assets/audio/src/music-*.mp3` 에서 `scripts/bake-music-loop.py` 가 `music-*.ogg` 를 굽는다(끝을 자르고 이음매를 겹쳐 두고, 가져오기 설정의 `loop_offset` 에 시작 지점). 새 곡을 넣으면 원본을 src 에 두고 지점을 고른 뒤 굽는다. `scripts/check-music-loop.py` 가 모든 곡의 반복 설정을 검사하고, 배포 빌드도 이 검사를 통과해야 한다 |
| 보스 도감 | 목록 `game/scenes/codex.gd`(항목은 `index.gd` 의 `codex_entries()`: 구역 차례대로 구역 보스, 중간보스, 맨 끝 최종보스. `wip` 구역은 빠진다. 구역마다 이름 줄과 카드 줄을 두고, 한 줄 카드 수 `COLS`(화면 폭으로 계산)를 넘으면 구역 보스·중간보스로 나눈 뒤 다시 `COLS` 씩 끊는다. 스크롤은 구역 머리줄에 맞춘다 — 구역·보스가 늘어도 그대로 된다), 상세 `codex_entry.gd`, 패턴 미리보기 `codex_preview.gd`. 글(소개·페이즈 설명·바닥 패턴 `"low": "이름: 설명"`, 니힐 차원 `_dims`, 구역 겹 `layers` — 보스 정의의 `layers` 순서, 상세에 '몇 구역부터'가 붙는다)은 `game/content/codex.json` — 보스를 추가하거나 패턴을 바꾸면 같이 고친다. 페이즈 이름은 보스 정의의 `phase_names` |
| 도감 기록 | `save.d.codex[보스 id] = {met, down, by:[캐릭터 id]}` 를 `play.gd` 의 `_codex()` 가 bossSpawn·bossDown 때 적는다(코옵 게스트도 자기 기기에). `save.d.codex_all` 이면 전부 보인다(콘솔 `/unlock all`, `/lock all` 이 끈다). 설정의 진행 초기화가 둘 다 지운다 |
| 글자 넘침 | 칸에 맞는 크기 고르기는 `ui.fit(글, 폭, ["l","m","s"])`, 줄바꿈은 `ui.wrap`. 보스·구역·캐릭터·강화를 추가하거나 화면 배치를 바꾸면 `godot --headless --path . -s scripts/check-text-fit.gd` 로 넘치는 글자를 찾는다(칸 폭은 스크립트에 옮겨 적었으니 배치를 바꾸면 같이 고친다) |
| 회피 봇 | `game/run/bot.gd` 의 `decide(g, p, {style, dash_farm, burst})` — 둘레 여덟 방향을 0.3초 앞까지 내다보고 덜 위험한 쪽으로. 토막 광선(`len`)은 길이 밖(벽의 틈)을 안전하게 보고, 옆으로 움직이는 광선(`vx`)은 조금 앞 자리를 보며, 0.9초 안에 닿을 벽 앞에서는 틈 쪽으로 미리 옮긴다. 밸런스 측정(`balance-sim.gd`)과 패턴 미리보기가 같이 쓴다. 캐릭터마다 서는 자리는 `STYLE` |
| 묶음 나누는 기준 | `tools/build_packs.gd` 의 `GROUPS` |
