# 게임 전체 수치. 확정 사양과 임시값을 구분해 둔다. 다른 스크립트는 preload 해서 쓴다.
extends RefCounted

# ── 확정 (CLAUDE.md)
const W := 270
const H := 480
const SPRITE_W := 32
## 그림 한 장의 최대 가로·세로 (px). 안드로이드 기기 중에는 8192 를 넘는 텍스처를 못 쓰는 것이 있어, 넘는 시트는 여러 줄로 접는다
const TEX_MAX := 8192
const SPRITE_H := 48
# 게임 화면을 그리는 밀도. 2 면 270×480 좌표 그대로 540×960 에 그려, 2배 밀도 그림(시트 json 의 density: 2)이 세부까지 보인다
const DENSITY := 2
const STEP := 1.0 / 60.0
const PORTRAIT_SRC := 256          # 초상화 원본 한 변
const PORTRAIT := 128              # 게임 화면 안에서 차지하는 한 변 (화면에는 원본 해상도로 그린다)

# ── 임시 (정해지면 여기만 고친다)
const ZONES := 3
const WAVES_PER_ZONE := 7
# 강화: 구역마다 두 번 고른다 (확정). mid_after 번째 웨이브가 끝나 화면이 비면 한 번, 보스를 쓰러뜨린 뒤 한 번.
# 한 번에 uniq 장(캐릭터 고유)과 common 장(공용)을 보여 준다. 공격 카드는 1장 이상, 수비 카드는 def_max 장까지 (임시값)
const PICK := {"mid_after": 4, "uniq": 2, "common": 1, "def_max": 1}
# 적 상태 (강화가 건다). 보스는 묶이지 않고, 느려짐은 boss_slow 까지만 (임시값)
const FOE_ST := {"boss_slow": 0.15}
const INTRO_TIME := 3.0
const ZONE_HP_SCALE := 0.35
const BOSS_HP_SCALE := 0.3
# 보스 체력 = 페이즈별 버티는 시간(보스의 phase_t) × 이 화력 × 구역 배율. 첫 보스 때 강화 1장 + 버스트를 더한 기대 화력 (임시값)
const BOSS_REF_DPS := 85.0
const DIFF_SCALE := 0.3
const MAX_BULLETS := 700
# 기체에서 이 거리 안에 생기는 탄은 적어도 SPAWN_GHOST 초 동안 흐리게 맺힌 채 판정이 없다.
# 표식 자리에서 터지는 파편처럼 짧은 예고(0.03~0.2초)를 직접 정한 탄도 이만큼은 보장한다 (임시값)
const SPAWN_SAFE := 40.0
const SPAWN_GHOST := 0.35
# 광선 그리기 (임시값): 예고가 이만큼 겹치면 먼저 켜질 것만 강조, 이 폭보다 넓은 광선은 속을 비치게, 음양에서 지나가는 탄의 짙기
const BEAM_MANY := 3
const BEAM_WIDE := 34.0
const POLAR_PASS_A := 0.42
# 보스 패턴 이펙트 (run.gd 의 efx). a 기본 불투명도(탄이 늘 더 또렷하게), max 화면에 동시에 두는 수,
# same 같은 이펙트를 이 거리·시간 안에 또 부르면 건너뛴다(탄 여럿에 한꺼번에 붙여도 하나만) (임시값)
const EFX := {"a": 0.85, "max": 48, "same_r": 6.0, "same_t": 0.06}
# 시간 정지 (run.gd time_stop): 물결이 화면을 덮는 시간 in, 색이 돌아오는 시간 out, 물결 띠 두께(px), 브금이 늘어지는 정도 (임시값)
const TSTOP := {"in": 0.5, "out": 0.4, "band": 14.0, "pitch": 0.35}
# 적 탄 뒤에 까는 어두운 테두리: 크기 배율과 진하기 (임시값)
const BULLET_RIM := 1.4
const BULLET_RIM_A := 0.6
const INV_TIME := 2.6
const HIT_CLEAR_RADIUS := 90.0
const GRAZE_RADIUS := 14.0
# 하트: 일반 적 처치 때 chance 확률로 떨어진다 (구역당 1개 안팎, 임시값). pop 처음 튀어 오르는 속도, fall 최대 낙하 속도,
# magnet 이 거리 안이면 플레이어에게 끌려가고 pick 안이면 줍는다. 체력이 가득이면 score 점
const HEART := {"chance": 0.015, "pop": 70.0, "fall": 45.0, "magnet": 34.0, "pick": 10.0, "score": 5000}
# 대시로 피한 탄: 기체에서 탄 반지름 + r 안을 지나간 탄 하나가 스치기 n 번 몫의 게이지(per_graze × n). 강화하면 r_up 만큼 넓고 n_up.
# 대시 한 번에 cap 개까지만 센다. 보스전에서 대시로 적극적으로 피하면 버스트를 2~3번 쓸 수 있게 잡은 임시값
# (보스 밑에서 피해·스침만으로 약 1분에 1번. 탄 사이로 대시할 때마다 2~4개를 피하면 1분에 1~1.5번 더)
const DODGE := {"r": 12.0, "r_up": 8.0, "n": 2, "n_up": 3, "cap": 6}
const GAUGE := {"start": 100.0, "per_damage": 0.022, "per_kill": 1.1, "per_graze": 0.8, "on_hit": 12.0}
const SCORE := {"graze": 20, "clear": 10}
# 해금 가격 (차원석). 해금이 필요한 캐릭터의 기본값이다 (캐릭터 스크립트의 price 로 따로 정할 수 있다)
const UNLOCK_PRICE := 100
# 보스였던 캐릭터(쿠로하·노엘·FA-00)의 해금 가격: 다른 캐릭터의 3배 (확정). 그 보스를 한 번 쓰러뜨려야 살 수 있다
const BOSS_UNLOCK_PRICE := 300
# 카드 상점: 공용·전용 카드 값 (임시값)
const CARD_SHOP := {"common": 150, "own": 100}
# 상점 공용 카드의 조건 (upgrades.gd extras): 근접전이 걸리는 거리 [가득, 끝], 남은 열기 초, 무결이 세는 웨이브 수 (임시값)
const COND := {"near": [90.0, 240.0], "heat": 8.0, "flaw": 3}
# 두 번째 전투 방식: 그 캐릭터로 서로 다른 최종보스(니힐·히든 보스)를 need 종 쓰러뜨린 뒤 차원석 price (확정: 사용자 결정)
const FORM := {"need": 2, "price": 300}
# 상점 (game/content/shop.gd 가 상품 목록을 가진다). 스킨 한 벌 가격(확정 300)과 세트 할인율(확정 15%)
const SKIN_PRICE := 300
const BUNDLE_OFF := 0.15
const STONES := {"per_zone": 10, "per_score": 1.0 / 2000.0, "clear": 30}
# 더 깊은 균열: 최종보스 뒤로 이어지는 층. waves 층마다 웨이브 수, final 이 층마다 최종보스, hp 층마다 적·보스 체력(마지막 일반 구역·최종 구역 값에 더하는 비율),
# bspd 층마다 적 탄 속도(+bspd_max 까지, 심도와 더해 +bspd_cap 까지), twist 구역 보스 패턴 강화 1·2 가 켜지는 층, stones 층마다 차원석(심도 배율이 붙는다). 모두 임시값
const DEEPER := {"waves": 4, "final": 3, "hp": 0.12, "bspd": 0.02, "bspd_max": 0.2, "bspd_cap": 0.4, "twist": [2, 5], "stones": 10}
const HEIR_CARD := 6.0   # 최종보스 카드를 받았다는 쪽지를 띄워 두는 시간
# 보스 러시: 웨이브 없이 보스만 잇는 모드. 니힐을 한 번 쓰러뜨리면 열린다. 차원석은 일반 모드의 이 비율 (임시값). 도감·해금 조건에는 적지 않는다
# final 이어 갈 때 이 단계마다 히든 보스, hp 이어 간 단계마다 보스 체력(DEEPER.hp 대신), deep_stones 이어 간 단계마다 차원석. 탄 속도·패턴 강화는 DEEPER 를 같이 쓴다
const RUSH := {"stones": 0.4, "final": 4, "hp": 0.09, "deep_stones": 6}
# 대시: 짧게 순간 이동. 그동안 무적이고 직접 쏘는 공격은 멈춘다. inv_after 는 끝난 뒤 짧은 무적, contact_after 는 끝난 뒤 적 몸에 닿아도 맞지 않는 시간 (임시값).
const DASH := {"dist": 58.0, "time": 0.16, "cd": 1.1, "inv_after": 0.08, "contact_after": 0.6}
# 대시 이동 방식별 걸리는 시간(초). 거리는 모두 DASH.dist 로 같다 (임시값).
# teleport 그 자리에서 사라졌다가 도착점에 나타남, charge 그 거리를 빠르게 지나감, leap 뛰어올라 내려앉음
const DASH_KIND := {"teleport": 0.16, "charge": 0.2, "leap": 0.26}
const LEAP_H := 12.0   # 도약할 때 그림이 떠오르는 높이 (그림만. 판정 위치는 그대로)
# 모바일: 빠르게 쓸면 대시. speed 는 게임 픽셀/초, dist 는 그 동안 움직인 최소 거리
# 모바일 쓸기 대시. start: 화면에 손가락을 댄 뒤 이 시간 안에 쓸어야 대시다.
# 그보다 오래 누르고 있다가 움직이면 홀드 이동으로 보고 대시하지 않는다 (임시값)
const FLICK := {"speed": 620.0, "dist": 22.0, "window": 0.08, "start": 0.2}
const DOUBLE_TAP := {"time": 0.3, "dist": 36.0}
# 떠오르는 조이스틱: r 끝까지 기울이는 데 필요한 거리(게임 픽셀), dead 가운데 무시하는 비율 (임시값)
# 단추 배치 화면: 단추 크기 배율의 끝값, 단추 진하기의 끝값, 단추 사이에 두는 틈(게임 좌표) (임시값)
const PAD_EDIT := {"min": 0.7, "max": 1.5, "a_min": 0.3, "a_max": 1.5, "gap": 2.0}
const STICK := {"r": 32.0, "dead": 0.12}   # r: 기본 반지름(게임 좌표). 설정의 조이스틱 크기를 곱한다
# 보스 연출 시간(초)
# 얼음 바닥(보스의 ice 페이즈): 원하는 속도를 따라가는 빠르기. 낮을수록 더 미끄럽다 (임시값)
const ICE := {"grip": 3.2, "grip_focus": 9.0}
# 서리 누적(보스의 frost 페이즈, 로키): 멈춰 있으면 fill 초에 가득 쌓이고 melt 초에 다 녹는다. still 보다 느리면 멈춘 것으로 본다(px/초).
# 가득 쌓이면 slow 만큼 느려진다. 대시하는 동안에는 초당 dash 만큼 털린다 (임시값)
const FROST := {"fill": 2.2, "melt": 0.9, "still": 22.0, "slow": 0.5, "dash": 5.0}
# 중간보스: 구역마다 mid_after 번째 웨이브가 끝나 화면이 비면 그 세계의 둘 중 하나가 나온다 (최종 구역은 없음).
# hp_k 구역 보스와 같은 식(phase_t × 기준 화력 × 구역 배율)에 곱하는 값, warn 나오기 전 경고 시간(초),
# card 나올 때 이름표(초상화·이름)가 떠 있는 시간(초) (임시값)
const MIDBOSS := {"hp_k": 0.8, "warn": 1.4, "card": 2.8}
# 구역에 따라 보스 패턴에 더하는 겹 (보스 정의의 "layers"). 구역 보스는 구역 1·2·3 에서 0·1·2 겹, 중간보스는 3구역에서만 1겹 (확정)
const LAYERS := {"zone": [0, 1, 2], "mid": [0, 0, 1]}
# 심도에 따라 구역 보스의 패턴을 한 번씩 비트는 단계: 이 심도에 닿으면 강화 1, 강화 2 (보스 파일이 g.deep(e) 로 묻는다. 임시값)
const DEEP := [5, 8]
const BOSS := {"enter": 1.6, "shift": 2.4, "down": 1.0, "leave": 1.4, "attack_anim_gap": 0.5}
# 보스가 부르는 졸개: 부른 졸개가 모두 쓰러진 뒤 gap 초가 지나야 다시 부른다 (유도 공격이 졸개에 빨려 보스를 못 치는 일을 막는다) (임시값)
const SUMMON := {"gap": 4.0}
const STORY_DELAY := 1.1
const ZONE_TALK_DELAY := 0.9   # 구역 이름이 뜬 뒤 입장 대화까지 (임시값)
const BANNER := {"base": 1.6, "per_char": 0.055}   # 페이즈 전환 한마디 한 줄이 떠 있는 시간: 기본 + 글자당 (임시값)
const REACT := {"burst": 1.5}   # 보스의 반응: 버스트를 쓴 지 이만큼(초) 안에 페이즈가 넘어가면 버스트로 끝낸 것으로 친다 (임시값)
const SKIN_BURST := {"n": 16, "t": 0.9, "r": 120.0, "a": 0.6}   # 스킨 버스트 때 흩날리는 소품: 수, 시간(초), 퍼지는 거리, 불투명도 (보기용, 임시값)
# 코옵 (LAN, 2인)
# 시험장 (임시값): 허수아비 체력(비율로 듣는 카드의 기준, 1구역 보스 정도)·자리·흔들림[빠르기, 폭], 재는 구간(초), 목숨,
# 버스트를 쓴 뒤 자동으로 가득 차기까지(refill), 탄 간격·빠르기, 졸개 간격·다시 나오기까지
const LAB := {"hp": 5000.0, "y": 130.0, "sway": [0.8, 70.0], "win": 5.0, "lives": 3, "refill": 6.0, "fan_iv": 1.6, "ring_iv": 3.4, "sp": 75.0, "mob_dx": 78.0, "mob_gap": 1.5, "loot": 8}
## 결과 화면 기록. step: 딜량 그래프 한 칸(초)
const STATS := {"step": 5.0}
# 보스 맡기 (content/duel.gd). 모두 임시값. zone 난이도(구역 번호), hp 보스 체력, time 제한 시간, skill 기술 하나가 이어지는 초, wind 이름이 뜨고 시작할 때까지,
# cd 쓴 기술의 대기, gap 기술 사이, first·haz_first 처음 쓸 수 있을 때까지, haz 기믹 간격, third 셋째 기술이 열리는 체력 비율, fire_slow 쏘는 동안 이동 배율, shot_iv·shot_iv2 겨눈 탄 간격(평소, 기술 중), bot_react 봇이 방향을 바꾸는 간격
const DUEL := {"lives": 3, "cards": 4, "time": 120.0, "zone": 2, "hp": 9500.0, "skill": 8.0, "wind": 0.7, "cd": 12.0, "gap": 2.0, "first": 2.0, "haz": 15.0, "haz_first": 6.0,
	"third": 0.5, "sp": 110.0, "edge": 34.0, "fire_slow": 0.5, "shot_iv": 0.55, "shot_iv2": 1.1, "shot_sp": 128.0, "bot_react": 0.12}
const COOP := {"players": 2, "lives": 3, "foe_hp": 1.7, "boss_hp": 1.8, "reject_lock": 60.0,
	"port": 47270, "beacon_port": 47271, "snap_hz": 30.0}
const SFX_VOL := {"pop": 0.3, "danger": 0.6, "hurt": 0.7, "burst": 0.7, "boom": 0.7, "select": 0.4, "powerup": 0.5, "warn": 0.6, "clear": 0.6, "ready": 0.45, "dash": 0.5, "shift": 0.7, "timestop": 0.8, "timeresume": 0.75, "tick": 0.45, "cutin": 0.6,
	"ouro-gulp": 0.45, "ouro-snap": 0.8, "ouro-roar": 0.65,
	"mumyeong-cry": 0.6, "mumyeong-gust": 0.5, "mumyeong-thunder": 0.55, "mumyeong-storm": 0.7}

# 버스트 컷인 (game/scenes/cutin.gd). 게임은 멈추지 않는다. time 전체 길이(초), open·close 띠가 열리고 닫히는 시간,
# y 띠 가운데 높이(게임 좌표), h 띠 두께, tilt 기울기(라디안, 오른쪽이 올라간다), a 띠 바탕 불투명도, flash 시작 번쩍임 세기 (임시값)
const CUTIN := {"time": 1.0, "open": 0.13, "close": 0.15, "slash": 0.28, "y": 150.0, "h": 96.0, "tilt": -0.17, "a": 0.8, "flash": 0.22}

const COL_BG := Color("0c0814")
# 빛 번짐(블룸) 세기. 1 이 기본 (임시값)
# 설정 > 화면 > 빛 번짐: 약하게·보통·강하게. 번짐 층 전체에 곱한다. 눈부시지 않게 보통도 낮게 잡았다 (임시값)
const GLOW_LEVELS := [0.35, 0.6, 0.9]
const GLOW := {"bullet": Color(0.85, 0.85, 0.85)}
const P_COLORS := [Color("ff8ab8"), Color("7fd4ff")]   # 플레이어 1, 2 구분 색

# ── 심도 (니힐 격파 뒤 열리는 단계형 난이도). 단계 lv 이상이면 그 조건이 붙는다 (아래 단계 조건은 모두 포함). 수치는 임시값
# k: bspd 적 탄 속도(더함), mid_hp 중간보스 체력 배율, heart 하트 확률 배율, foe_rate 일반 적 공격 빠르기 배율,
#    boss_hp 보스 체력 배율, charge 버스트 충전 배율, noreroll 다시 뽑기·제외 불가, lives 시작 목숨(더함), cards 강화 선택지 수
const DEPTH := {
	"max": 10,
	"stones": 0.1,      # 차원석 × (1 + stones × 심도)
	"rules": [
		{"lv": 1, "k": "bspd", "v": 0.10, "text": "적 탄 속도 +10%"},
		{"lv": 2, "k": "mid_hp", "v": 1.25, "text": "중간보스 체력 +25%"},
		{"lv": 3, "k": "heart", "v": 0.5, "text": "회복 하트가 절반만 나온다"},
		{"lv": 4, "k": "foe_rate", "v": 1.2, "text": "일반 적이 20% 더 자주 쏜다"},
		{"lv": 5, "k": "boss_hp", "v": 1.2, "text": "보스 체력 +20%, 패턴 강화"},
		{"lv": 6, "k": "charge", "v": 0.75, "text": "버스트 충전 -25%"},
		{"lv": 7, "k": "noreroll", "v": 1, "text": "다시 뽑기·제외를 쓸 수 없다"},
		{"lv": 8, "k": "bspd", "v": 0.10, "text": "적 탄 +10% 더, 보스 패턴 강화"},
		{"lv": 9, "k": "lives", "v": -1, "text": "시작 목숨 -1"},
		{"lv": 10, "k": "cards", "v": 2, "text": "강화 선택지 3장 → 2장"},
	],
}

# ── 강화 고르기 편의: 한 판에 다시 뽑기·제외 횟수 (심도 7 이상에서는 없음). 임시값
const REROLL := {"reroll": 2, "banish": 1}

# ── 구역 환경 기믹 (content/envs.gd). 구역마다 이득 하나와 손해 하나가 번갈아 나온다(짝은 envs.gd 의 SIDE).
# first 처음 켜졌을 때 이것이 나올 때까지, every 이것이 나온 뒤 다음 것까지(초), warn 알림. 모두 임시값
const ENV := {
	"wind_bullet": 0.75,   # 옆바람이 탄을 미는 정도 (기체를 미는 빠르기의 몇 배)
	"youkai": {"first": 1.5, "every": 4.5, "sp": 20.0, "touch": 22.0, "lit": 1.6, "clear_sp": 170.0, "clear_t": 0.45},
	"fantasy": {"first": 2.0, "every": 5.5, "touch": 20.0, "time": 5.0, "rate": 0.8, "life": 9.0},
	"scifi": {"first": 1.0, "every": 8.0, "life": 9.0, "r": 30.0, "see": 0.55, "aim": 0.8, "rest": 1.6, "n": 5, "spread": 0.5, "sp": 150.0},
	"temple": {"first": 1.5, "every": 5.0, "sp": 30.0, "touch": 20.0},
	"clockwork": {"first": 1.0, "every": 7.0, "warn": 1.2, "life": 6.0, "w": 54.0, "push": 48.0, "slow": 0.65},
	"underworld": {"first": 1.0, "every": 2.0, "chance": 0.55, "sp": 20.0, "life": 8.0, "magnet": 38.0, "pick": 13.0, "gauge": 5.0, "score": 200},
	"desert": {"first": 2.5, "every": 6.5, "warn": 1.3, "blow": 3.4, "push": 40.0},
	"dokkaebi": {"first": 1.5, "every": 5.0, "sp": 30.0, "gauge": 14.0, "score": 3000, "heart": 0.12},
	"aurora": {"first": 1.5, "every": 7.0, "life": 6.5, "h": 74.0, "slow": 0.55},
	"dragon": {"first": 2.0, "every": 4.6, "warn": 1.3, "life": 0.8, "w": 32.0, "dps": 60.0},
	"library": {"first": 1.0, "every": 5.0, "sp": 24.0, "w": 60.0, "h": 20.0, "n": 16},
	"forest": {"first": 1.5, "every": 5.0, "sp": 26.0, "r": 92.0, "slow": 0.45, "time": 3.5, "dmg": 10.0},
	# 위 12구역의 나머지 반쪽: 새 이득 셋(pad·mirage·updraft), 새 손해 아홉
	"web": {"first": 1.5, "every": 5.0, "life": 7.5, "warn": 0.9, "r": 33.0, "slow": 0.5, "foe": 0.5},
	"rune": {"first": 1.5, "every": 5.5, "wait": 2.4, "touch": 19.0, "gauge": 6.0, "arms": 6, "n": 3, "sp": 92.0, "gap": 24.0, "far": 64.0},
	"pad": {"first": 1.5, "every": 6.0, "life": 9.0, "r": 24.0, "stand": 1.0, "time": 5.0, "rate": 2.0},   # rate: 대시 대기가 줄어드는 빠르기
	"tide": {"first": 2.0, "every": 8.0, "warn": 1.6, "hold": 5.0, "y": 310.0, "slow": 0.6, "bul": 0.6},
	"cog": {"first": 1.5, "every": 7.0, "warn": 1.7, "r": 21.0, "hit": 14.0, "sp": 105.0, "dps": 80.0},
	"wraith": {"first": 2.0, "every": 7.0, "life": 9.0, "sp": 54.0, "touch": 13.0, "drain": 6.0, "cap": 24.0, "cut": 24.0, "bonus": 8.0},
	"mirage": {"first": 2.0, "every": 6.0, "life": 9.0, "touch": 20.0, "time": 4.0},
	"cracker": {"first": 1.5, "every": 5.5, "fuse": 4.2, "sp": 34.0, "n": 14, "bsp": 92.0, "r": 78.0, "up": 46.0, "dmg": 34.0},
	"ice": {"first": 1.5, "every": 7.5, "life": 7.5, "warn": 1.0, "h": 64.0, "ice": 0.85, "fast": 1.25},
	"updraft": {"first": 1.5, "every": 5.0, "life": 7.0, "w": 60.0, "dmg": 1.25},   # dmg: 띠 안에 있는 동안 주는 피해 배율
	"tome": {"first": 1.5, "every": 7.0, "life": 9.0, "warn": 1.0, "r": 84.0, "shot": 1.1, "n": 3, "spread": 0.3, "sp": 84.0, "cut": 28.0},
	"briar": {"first": 1.5, "every": 8.0, "life": 8.0, "warn": 1.2, "grow": 3.0, "w": 44.0, "top": 236.0, "back": 0.6},
	# 최종·히든 구역 (보스전뿐)
	"rift": {"first": 3.0, "every": 15.0, "life": 9.0, "touch": 13.0, "inv": 0.5},
	"rift_youkai": {"first": 3.0, "every": 9.0, "sp": 18.0, "touch": 22.0, "r": 110.0, "lit": 1.2},
	"rift_scifi": {"first": 3.0, "every": 10.0, "w": 116.0, "h": 92.0, "warn": 1.0, "hold": 2.4},
	"rift_dragon": {"first": 3.0, "every": 11.0, "life": 6.0, "r": 18.0, "pr": 72.0, "pull": 36.0},
	"rift_forest": {"first": 3.0, "every": 11.0, "sp": 34.0, "touch": 20.0, "time": 4.0, "ahead": 0.9},
	"high_shelf": {"first": 3.0, "every": 13.0, "life": 8.0, "r": 28.0, "gauge": 5.0, "shot": 1.3, "n": 3, "spread": 0.2, "sp": 130.0},
	"desire_sky": {"first": 3.0, "every": 10.0, "sp": 32.0, "touch": 19.0, "gauge": 12.0, "wait": 1.6, "n": 12, "tsp": 78.0},
	"wakamo_garden": {"first": 3.0, "every": 10.0, "life": 9.0, "touch": 19.0, "r": 22.0, "time": 4.0},
}
# 보스전(중간보스·구역 보스·니힐이 연 차원)에서 달라지는 수치. 나머지는 ENV 그대로
const ENV_BOSS := {
	"youkai": {"first": 3.0, "every": 8.0},
	"fantasy": {"first": 3.0, "every": 9.0},
	"scifi": {"first": 3.0, "every": 11.0, "see": 0.75, "n": 3, "spread": 0.36, "rest": 3.0},
	"temple": {"first": 3.0, "every": 9.0},
	"clockwork": {"first": 3.5, "every": 11.0, "top": 190.0},     # top: 이 높이 위로는 밀어 올리지 않는다 (보스 몸에 닿지 않게)
	"underworld": {"every": 5.0, "chance": 0.2, "part": 0.05, "gauge": 4.0, "life": 7.0},   # part: 최대 체력의 이만큼 깎일 때마다 혼 하나
	"desert": {"first": 4.0, "every": 11.0, "push": 32.0, "blow": 3.0},
	"dokkaebi": {"first": 3.0, "every": 9.0, "gauge": 10.0, "heart": 0.04},
	"aurora": {"first": 3.0, "every": 11.0, "slow": 0.75},
	"dragon": {"first": 4.0, "every": 9.0},
	"library": {"first": 3.0, "every": 9.0, "n": 14},
	"forest": {"first": 3.0, "every": 9.0, "mist_r": 44.0, "mist_t": 4.5, "mist_slow": 0.5},
	"web": {"first": 4.0, "every": 9.0, "r": 28.0},
	"rune": {"first": 4.0, "every": 9.0, "n": 2},
	"pad": {"first": 3.0, "every": 10.0},
	"tide": {"first": 4.0, "every": 11.0, "y": 336.0, "slow": 0.7},
	"cog": {"first": 4.0, "every": 9.0, "sp": 95.0},
	"wraith": {"first": 4.0, "every": 10.0, "sp": 46.0, "cap": 18.0},
	"mirage": {"first": 3.0, "every": 10.0, "time": 3.0},
	"cracker": {"first": 4.0, "every": 9.0, "n": 10, "bsp": 84.0},
	"ice": {"first": 4.0, "every": 11.0, "h": 56.0},
	"updraft": {"first": 3.0, "every": 10.0, "life": 6.0, "dmg": 1.2},
	"tome": {"first": 4.0, "every": 11.0, "r": 72.0, "n": 2},
	"briar": {"first": 4.0, "every": 12.0, "w": 34.0},
}

# 갈림길 '수수께끼의 틈': 목숨이 나올 확률, 강화와 함께 저주가 나올 확률 (나머지는 강화만. 임시값)
const RIFT := {"life": 0.3, "curse": 0.25}

# ── 저주: 갈림길의 위험한 거래·수수께끼의 틈에서 받는다. 그 판 끝까지(정화의 샘에서 하나 풀 수 있다). 임시값
const CURSES := [
	{"id": "dash_cd", "name": "무거운 발", "text": "대시 대기 시간 +30%", "v": 1.3},
	{"id": "slow", "name": "족쇄", "text": "이동 속도 -10%", "v": 0.9},
	{"id": "noheal", "name": "메마른 손", "text": "하트를 주워도 회복되지 않는다", "v": 0},
	{"id": "charge", "name": "흐린 마음", "text": "버스트 충전 -30%", "v": 0.7},
	{"id": "inv", "name": "얇은 몸", "text": "맞은 뒤 무적 시간 -30%", "v": 0.3},
]

# ── 배지: 보스 하나 × 캐릭터 하나마다. 처음 딸 때 차원석 (임시값)
const BADGES := [
	{"id": "down", "name": "격파", "color": "ffd24a"},
	{"id": "nohit", "name": "노히트", "color": "9affc8"},
	{"id": "noburst", "name": "버스트 없이", "color": "ff9ad8"},
	{"id": "nodash", "name": "대시 없이", "color": "8ad4ff"},
]
const BADGE_STONES := 10

# ── 판 기록: 최근 몇 개까지 (1구역 이상 돌파한 판만)
const HISTORY_MAX := 20

# ── 손맛: 페이즈를 끊을 때 잠깐 멈추는 시간(초), 피해 숫자를 모아 띄우는 간격
const HITSTOP := 0.12
# 보스 격파 연출: 마지막 일격 뒤 time 초 동안 느려졌다가(처음 빠르기 × scale) 돌아온다 (임시값. 중간보스는 절반)
const FINISH := {"time": 0.9, "scale": 0.2}
# 위험 신호: 마지막 목숨일 때 가장자리 붉은 빛 세기, 휴대폰 진동 길이(ms: 맞을 때, 마지막 목숨이 될 때) (임시값)
const DANGER := {"alpha": 0.5, "vib_hit": 60, "vib_last": 250}
const DMGNUM := {"gap": 0.25, "life": 0.7, "rise": 18.0}
