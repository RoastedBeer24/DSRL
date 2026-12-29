# 무명객 — 이름 없는 수리, 익인. 바람과 폭풍을 다룬다. 머리 위에는 작은 새 베드르폴니르가 앉아 있다.
# 키트: 바람깃(베드르폴니르가 날갯짓할 때마다 흰 깃이 양옆으로 번갈아 날아가 적을 쫓는다) /
#       칼바람(무명객의 날갯짓이 초승달 바람 칼날 한 쌍을 위로 던진다. 적을 꿰뚫고, 가까울수록 세다) /
#       고유 구조 '예지'(대시가 끝난 직후 잠깐 동안, 탄에 맞게 되면 베드르폴니르가 먼저 보고 안전한 쪽으로 한 번 더 대시시켜 준다.
#       대시 한 번에 한 번. 자동 대시는 대시 대기 시간을 쓰지 않는다. 예지가 켜져 있는 동안 바람 모습의 베드르폴니르가 기체 둘레를 돈다) /
#       순풍 도약(순풍을 타고 뛰어오른다. 떠난 자리에 돌풍이 일고 깃이 흩어져 적을 쫓는다) /
#       버스트 '폭풍의 눈'(이름은 임시. 기체를 눈으로 삼은 폭풍이 화면을 덮는다: 화면의 적 모두가 바람에 깎이고, 벼락이 차례로 내리꽂힌다.
#       눈 안은 고요해서 눈벽에 닿는 적 탄은 날려 지운다. 끝나면 눈이 닫히며 큰 돌풍이 둘레의 탄과 적을 친다).
# 전투 수치는 전부 임시값이다 (scripts/balance-sim.gd 의 dps 로 맞춘다). 회피 이점이 있어 화력은 동료보다 살짝 낮게 잡았다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/mumyeong-*.js, 벼락·회오리는 variants-mumyeong.json 의 색 변형).
# 캐릭터 update 는 양쪽 화면에서 돈다: 모습은 각자 그리고 피해·느림은 g.hurt·g.slow 가 호스트에서만 준다. 탄을 지우는 것은 g.block_bullet.
# 예지는 자기 기체에서만 정해진다(피격은 각자 판정한다): 엔진의 on_hit 훅에서 g.extra_dash 로 대시하고, g.kit_tell 로 상대 화면에도 알린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0
const WIND := Color("7fe0b8")        # 바람 본색 (옥빛)
const PALE := Color("d2fbe4")        # 밝은 바람
const DEEP := Color("2f9480")        # 짙은 바람
const BOLT := Color("a8b4ff")        # 벼락

var id := "mumyeong"
var name := "무명객"
var title := "이름 없는 수리"
var asset := "mumyeong"        # assets/characters/mumyeong-sheet.png (없으면 임시 실루엣)
var color := Color("8fe0c0")
var unlock := true
# 예지의 대가: 버스트 게이지는 평소 방법으로는 차지 않고, 예지가 발동(자동 추가 대시)할 때마다 FORE_GAIN 만큼만 찬다 (임시값: 다섯 번에 한 번)
var gauge_kit_only := true
const FORE_GAIN := 20.0
var unlock_all := ["silva", "melissa", "beetle", "mushroom"]   # 세계수의 숲 보스 전부를 각 한 번 이상 쓰러뜨리면 해금 (index.gd 의 unlock_left)
var burst_name := "폭풍의 눈"   # 임시 이름
# 대시: 순풍 도약 (거리·시간은 cfg.gd 의 DASH·DASH_KIND)
var dash := {"kind": "leap"}

# ── 기본: 바람깃. gap 초마다 머리 위(head)의 베드르폴니르에게서 양옆으로 번갈아 하나씩. sp0 으로 바깥으로 뜨다 hot 초 뒤 acc 로 sp 까지,
#    turn0 → turn 으로 쫓는다. 처음 방향은 위에서 바깥으로 kick(저속이면 focus) (임시값)
const FEATHER := {"gap": 0.2, "dmg": 6.3, "sp0": 190.0, "sp": 470.0, "acc": 1500.0, "turn0": 2.0, "turn": 7.5, "hot": 0.1,
	"kick": 0.5, "focus": 0.12, "range": 340.0, "life": 2.0, "r": 3.6, "head": 22.0, "sc": 0.75}
# ── 보조: 칼바람. gap 초마다 양 날개(dx)에서 초승달 바람 칼날 한 쌍이 sp 로 곧게 올라간다(저속이면 모이고, 아니면 spread 만큼 벌어진다).
#    곧게 가되 가까운 적(range) 쪽으로 turn 만큼 살짝 휜다. 적 pen+1 명을 꿰뚫는다(적마다 한 번). 피해는 날아간 거리 d0 까지 near, d1 부터 near × far (가까울수록 셈) (임시값)
const BLADE := {"gap": 0.5, "near": 10.8, "far": 0.7, "d0": 90.0, "d1": 260.0, "sp": 340.0, "r": 9.5, "life": 1.3, "pen": 2,
	"dx": 9.0, "dy": -8.0, "spread": 0.02, "turn": 0.5, "range": 320.0, "sc": 0.75}
# ── 고유 구조 '예지'. 대시(직접 누른 것)가 끝나면 win 초 동안 켜진다. 그동안 탄에 맞게 되면 피해 대신 자동으로 한 번 더 대시한다(대시 한 번에 n 번).
#    방향은 둘레 dirs 방향 중 도착할 자리가 가장 안전한 쪽(탄·광선·적의 몸·벽에 막혀 짧아지는 쪽을 따진다). ghost 는 맞을 뻔한 자리에 남는 잔상 시간 (임시값)
const FORE := {"win": 0.8, "n": 1, "dirs": 16, "ghost": 0.55}
# ── 대시: 순풍 도약. 떠나는 자리에서 깃 n 개가 부채꼴(fan)로 흩어져 적을 쫓는다 (대시 자체의 공격이라 대시 중 규칙의 예외. 임시값)
const SCAT := {"n": 3, "dmg": 7.0, "fan": 1.0}
# ── 버스트 '폭풍의 눈' (전부 임시값)
#   기체를 눈으로 삼은 폭풍이 dur 초 동안 화면을 덮는다. 화면의 적 모두에게 초당 wind (tick 초마다).
#   벼락 bolts 번이 고르게 나뉘어 떨어진다: 맞은 적에게 bolt, 그 둘레 bolt_r 안의 다른 적에게 bolt × bolt_k.
#   눈(반지름 eye)은 고요하다: 눈벽 안으로 들어온 적 탄은 날려 지운다. 끝나면 눈이 닫히며 둘레 end_r 안의 탄을 지우고 적에게 end.
#   inv 는 끝난 뒤의 무적 여유
const STORM := {"dur": 3.4, "eye": 30.0, "wind": 30.0, "tick": 0.2, "bolts": 6, "bolt": 45.0, "bolt_r": 26.0, "bolt_k": 0.5,
	"end_r": 84.0, "end": 40.0, "inv": 0.5, "in": 0.35, "out": 0.45}

# ── 고유 강화 수치 (임시값)
const TWIN := {"k": 0.6, "gap": 6.0}                                    # 쌍깃: 깃을 두 장씩 (한 장 피해 k 배)
const GREAT := {"gap": 2.0, "dmg": 2.3, "pen": 1, "sc": 1.25, "r": 5.5}    # 큰 깃: 느리게, 큰 깃 하나가 꿰뚫는다
const BEAK := {"n": 5, "dmg": [14.0, 21.0], "pen": [0, 2], "sp": 520.0, "r": 6.0}   # 매서운 부리: n 번째 깃마다 베드르폴니르가 직접 쪼러 간다
const LONG := {"size": 1.25, "pen": 1, "gap": 0.87}                     # 긴 날개
const CYC := {"gap": 1.2, "dps": 31.0, "r": 13.0, "sp": 300.0, "drift": 14.0, "stay": 1.5, "life": 1.6, "slow": 0.2, "slow_t": 0.5}   # 회오리: 적에게 닿으면 머물며 휘감는다
const SHEAR := {"sp": 1.6, "far": 0.96, "pen": 2, "sc": 0.8, "r": 0.8}    # 칼날 돌풍: 좁고 빠르고, 멀어도 약해지지 않는다
const WALL := {"eye": 1.5, "dps": 80.0, "band": 9.0, "dur": 1.2}        # 눈벽: 눈이 넓어지고 눈벽에 닿은 적이 깎인다
const THUN := {"bolts": 3, "r": 1.5}                                    # 뇌운: 벼락이 늘고 넓어진다
const BORN := {"t": 6.0, "k": 0.83}                                     # 폭풍을 타고: 폭풍이 걷힌 뒤 예지가 켜진 채로 남는다
const EYE := {"win": 1.3}                                               # 밝은 눈: 예지가 길어지고, 한 번 더 이어진다
const FLURRY := {"n": 3}                                                # 깃보라: 도약의 깃이 늘고, 예지로 피할 때도 뿌린다
const TAIL := {"cd": 0.85}                                              # 순풍: 예지로 피하면 대시가 바로 돌아온다
const REIN := {"k": 1.22, "dx": 8.0}                                    # 바람 고삐(상점): 날아간 칼바람이 기체의 좌우 움직임을 그대로 따른다. k 피해 배율, dx 한 프레임에 따라가는 한도 (임시값)
const DRY := {"dmg": [15.0, 22.0], "range": 340.0, "sc": 0.7}           # 마른벼락(상점): 예지가 쓰이지 않고 끝나면 가까운 적에게 벼락 (임시값)
const GALEBEAK := {"dps": 10.0, "r": 9.0}                                # 진화 질풍 부리: 부리가 쫀 자리에 이는 작은 회오리 (머무는 시간·느림은 CYC, 임시값)

var stats := {"speed": 156.0, "focus_speed": 70.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"끝났네. 가 봐야 안다더니, 와 보니 알겠더라. (삐.) ……얘는 진작 알았대.\"", "lose": "\"……이건 얘도 못 봤대. 잠깐만 앉았다 가자.\""}   # 말투는 docs/STORY.md 10.1
var info := {
	"world": "세계수의 숲 하늘",
	"intro": "세계수 꼭대기에 앉아 온 숲을 내려다보는, 이름 없는 수리. 날개를 가진 익인이고 바람과 폭풍을 다룬다. 머리 위에는 작은 새 베드르폴니르가 늘 앉아 있어, 무명객이 미처 보지 못한 것을 먼저 본다. 새가 균열에서 불길한 앞날을 보았다는데, 무엇인지 말해 주지 않아 도리어 흥미가 동했다.",
	"trait": "예지. 대시가 끝난 직후 잠깐 동안, 탄에 맞게 되면 베드르폴니르가 먼저 보고 안전한 쪽으로 한 번 더 대시시켜 준다(대시 한 번에 한 번). 예지가 켜져 있는 동안 바람 모습의 베드르폴니르가 둘레를 돈다. 대신 버스트는 예지가 발동할 때만 찬다(다섯 번에 한 번).",
	"skills": [
		["기본 공격", "바람깃. 베드르폴니르가 날갯짓할 때마다 흰 깃이 양옆으로 번갈아 날아가 적을 쫓는다."],
		["보조", "칼바람. 날갯짓이 초승달 바람 칼날 한 쌍을 위로 던진다. 적을 꿰뚫고, 가까울수록 세다."],
		# '폭풍의 눈'은 임시 이름이다 (burst_name)
		["버스트", "폭풍의 눈. 기체를 눈으로 삼은 폭풍이 화면을 덮는다. 화면의 적 모두가 바람에 깎이고 벼락이 차례로 내리꽂힌다. 눈 안은 고요해서 눈벽에 닿는 적 탄은 날아가 사라진다. 끝나면 눈이 닫히며 큰 돌풍이 인다."],
		["대시", "순풍 도약. 순풍을 타고 뛰어오른다. 떠난 자리에 돌풍이 일고 깃이 흩어져 적을 쫓는다. 끝난 직후 잠깐 '예지'가 켜진다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "twinfeather", "branch": "기본 · 변형", "name": "쌍깃", "max": 1, "cat": "atk", "excl": ["greatfeather"],
			"desc": func(_lv): return "바람깃이 두 장씩 나간다(한 장 피해 %d%%)." % roundi(TWIN.k * 100.0)},
		{"id": "greatfeather", "branch": "기본 · 변형", "name": "큰 깃", "max": 1, "cat": "atk", "excl": ["twinfeather"],
			"desc": func(_lv): return "바람깃 대신 %.1f초마다 큰 깃 하나(피해 %.1f, 적 %d명 꿰뚫음)가 적을 쫓는다." % [FEATHER.gap * GREAT.gap, FEATHER.dmg * GREAT.dmg, GREAT.pen + 1]},
		{"id": "beak", "branch": "기본", "name": "매서운 부리", "max": 2, "cat": "atk",
			"desc": func(lv): return ("깃 %d번째마다 베드르폴니르가 직접 날아가 쫀다(피해 %d)." % [BEAK.n, BEAK.dmg[0]]) if lv == 1 \
				else "쪼는 피해 %d → %d, 적 %d명을 꿰뚫는다." % [BEAK.dmg[0], BEAK.dmg[1], BEAK.pen[1] + 1]},
		{"id": "longwing", "branch": "보조", "name": "긴 날개", "max": 2, "cat": "atk",
			"desc": func(lv): return ("칼바람이 %d%% 커지고 적을 %d명 더 꿰뚫는다." % [roundi((LONG.size - 1.0) * 100.0), LONG.pen]) if lv == 1 \
				else "날갯짓이 %d%% 잦아진다." % roundi((1.0 / LONG.gap - 1.0) * 100.0)},
		{"id": "cyclone", "branch": "보조 · 변형", "name": "회오리", "max": 1, "cat": "atk", "excl": ["shear", "mumyeong_rein"],
			"desc": func(_lv): return "칼바람 대신 %.1f초마다 회오리를 보낸다. 적에게 닿으면 %.1f초 머물며 휘감아 초당 %d 피해를 주고 느리게 한다. 거리와 상관없이 같다." % [CYC.gap, CYC.stay, CYC.dps]},
		{"id": "shear", "branch": "보조 · 변형", "name": "칼날 돌풍", "max": 1, "cat": "atk", "excl": ["cyclone", "mumyeong_rein"],
			"desc": func(_lv): return "칼바람이 좁고 날카로워진다: %d%% 빠르고, 적을 %d명 더 꿰뚫고, 멀어도 거의 약해지지 않는다(먼 곳 피해 %d%% → %d%%)." % [roundi((SHEAR.sp - 1.0) * 100.0), SHEAR.pen, roundi(BLADE.far * 100.0), roundi(SHEAR.far * 100.0)]},
		{"id": "eyewall", "branch": "버스트 · 변형", "name": "눈벽", "max": 1, "cat": "atk", "excl": ["thunder"],
			"desc": func(_lv): return "폭풍의 눈이 %d%% 넓어지고 %d%% 더 오래 분다. 눈벽에 닿은 적은 초당 %d 피해를 더 받는다." % [roundi((WALL.eye - 1.0) * 100.0), roundi((WALL.dur - 1.0) * 100.0), WALL.dps]},
		{"id": "thunder", "branch": "버스트 · 변형", "name": "뇌운", "max": 1, "cat": "atk", "excl": ["eyewall"],
			"desc": func(_lv): return "벼락이 %d번 더 떨어지고(%d → %d번), 벼락이 번지는 범위가 %d%% 넓어진다." % [THUN.bolts, STORM.bolts, STORM.bolts + THUN.bolts, roundi((THUN.r - 1.0) * 100.0)]},
		{"id": "stormborn", "branch": "버스트", "name": "폭풍을 타고", "max": 2, "cat": "atk",
			"desc": func(lv): return ("폭풍이 걷힌 뒤 %d초 동안 '예지'가 켜져 있다(대시하지 않아도 한 번 피한다)." % BORN.t) if lv == 1 \
				else "그 %d초 동안 바람깃이 %d%% 더 자주 나간다." % [BORN.t, roundi((1.0 / BORN.k - 1.0) * 100.0)]},
		{"id": "brighteye", "branch": "특성", "name": "밝은 눈", "max": 2, "cat": "def",
			"desc": func(lv): return ("'예지'가 켜져 있는 시간 %.1f초 → %.1f초." % [FORE.win, EYE.win]) if lv == 1 \
				else "예지로 피한 뒤에도 예지가 한 번 더 켜진다(대시 한 번에 두 번까지)."},
		{"id": "flurry", "branch": "대시", "name": "깃보라", "max": 2, "cat": "atk",
			"desc": func(lv): return ("도약할 때 흩어지는 깃 %d → %d개." % [SCAT.n, SCAT.n + FLURRY.n]) if lv == 1 \
				else "예지로 피할 때도 깃을 뿌린다."},
		{"id": "tailwind", "branch": "대시", "name": "순풍", "max": 2, "cat": "util",
			"desc": func(lv): return "예지로 피하면 대시 대기 시간이 바로 풀린다." if lv == 1 \
				else "대시 대기 시간 -%d%%." % roundi((1.0 - TAIL.cd) * 100.0),
			"apply": func(_g, p, lv): if lv == 2: p.mods.dash_cd *= TAIL.cd},
		# 진화: 매서운 부리 + 긴 날개를 모두 최대로 모으면 나온다
		{"id": "evo_mumyeong", "branch": "진화", "name": "질풍 부리", "max": 1, "cat": "atk", "evo": ["beak", "longwing"],
			"desc": func(_lv): return "부리가 쫀 자리에 작은 회오리가 일어 %.1f초 머물며 휘감는다(초당 %d, 느리게 함)." % [CYC.stay, GALEBEAK.dps]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "mumyeong_rein", "branch": "보조 · 변형", "name": "바람 고삐", "max": 1, "cat": "atk", "excl": ["cyclone", "shear"],
			"desc": func(_lv): return "날아가는 칼바람이 기체가 좌우로 움직인 만큼 함께 움직인다. 칼바람 피해 +%d%%." % roundi((REIN.k - 1.0) * 100.0)},
		{"id": "mumyeong_drybolt", "branch": "특성", "name": "마른벼락", "max": 2, "cat": "atk",
			"desc": func(lv): return ("대시 뒤의 '예지'가 쓰이지 않고 끝나면 가까운 적에게 벼락이 떨어진다(피해 %d)." % DRY.dmg[0]) if lv == 1 \
				else "마른벼락 피해 %d → %d." % [DRY.dmg[0], DRY.dmg[1]]},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "n": 0, "bl_cd": 0.25, "bn": 0, "flap": 9.0,
		"fore_t": 0.0, "fore_n": 0, "fore_max": FORE.win, "auto": false, "auto_next": false, "saved": {}, "lead": {},
		"gust": {}, "st": {}, "born_t": 0.0, "bolts": [], "gale": {}, "fresh": false, "px": p.x}
	var k: Dictionary = p.kit
	k.draw_feather = func(c, s): _draw_feather(c, g, s)
	k.draw_blade = func(c, s): _draw_blade(c, g, s)
	k.draw_cyc = func(c, s): _draw_cyc(c, g, s)
	k.draw_sheet = func(c, s):
		var sh = g.A.fx.get(s.fx)
		if sh == null: return
		D.fx_frame(c, sh, int(s.t * sh.fps * s.get("spd", 1.0)), s.x, s.y, s.get("sc", 1.0), s.get("mod", Color.WHITE))
	k.feather_hit = func(s, _e): _feather_hit(g, p, s)

## 보기용 이펙트 한 번 (판정 없음)
func _vfx(g, p, fx_name: String, x: float, y: float, sc := 1.0, mod := Color.WHITE, spd := 1.0) -> void:
	var sh = g.A.fx.get(fx_name)
	if sh == null or g.shots.size() > 420: return
	g.add_shot({"x": x, "y": y, "ang": 0.0, "sp": 0.0, "dmg": 0.0, "r": -999.0, "life": sh.n / sh.fps / spd, "owner": -1,
		"fx": fx_name, "sc": sc, "mod": mod, "spd": spd, "draw": p.kit.draw_sheet})

## 효과음 (run.gd 의 sfx 가 있으면. 화면이 없는 측정에서는 아무 일도 없다)
func _sfx(g, n: String, gap := 0.05, vol := 1.0) -> void:
	if g.has_method("sfx"): g.sfx(n, gap, vol)

## 섬광을 써도 되는가 (설정의 번쩍임 끄기를 따른다)
func _flash_ok(g, p) -> bool:
	return p.local and g.app != null and g.app.get("save") != null and g.app.save.d.display.flash

## 베드르폴니르가 앉은 자리 (머리 위)
func _head(p) -> Vector2:
	return Vector2(p.x, p.y - FEATHER.head - p.hop)

# ══ 기본 공격: 바람깃
func _feather(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": FEATHER.sp0, "dmg": FEATHER.dmg, "r": FEATHER.r, "turn": FEATHER.turn0, "range": FEATHER.range,
		"life": FEATHER.life, "seed": k.n % 8, "owner": p.idx, "src": "main", "fe": true, "sc": FEATHER.sc, "draw": k.draw_feather, "on_hit": k.feather_hit}
	s.merge(o, true)
	g.add_shot(s)
	return s

func _feather_hit(g, p, s: Dictionary) -> void:
	var k: Dictionary = p.kit
	var big: bool = s.get("bird", false) or s.get("big", false)
	if (big or k.n % 3 == 0) and g.shots.size() < 320: _vfx(g, p, "mumyeong-puff", s.x, s.y, 1.0 if big else 0.75)
	# 진화 질풍 부리: 쫀 자리에 작은 회오리 (회오리 움직임·느림은 _update_blades 의 cy 가 맡는다)
	if s.get("bird", false) and p.up.get("evo_mumyeong", 0) > 0 and not s.get("whirl", false):
		s.whirl = true   # 꿰뚫어도 회오리는 한 번만
		g.add_shot({"x": s.x, "y": s.y, "ang": s.ang, "sp": CYC.drift, "dmg": GALEBEAK.dps, "r": GALEBEAK.r, "pierce": true, "life": CYC.stay, "turn": 2.5,
			"range": 300.0, "owner": p.idx, "src": "main", "cy": true, "seed": k.n % 8, "draw": k.draw_cyc})

func _fire_main(g, p) -> void:
	var k: Dictionary = p.kit
	k.side = -k.side
	k.flap = 0.0
	var h: Vector2 = _head(p)
	var kick: float = lerp(FEATHER.kick, FEATHER.focus, p.focus)
	var a: float = UP + k.side * kick * [0.8, 1.0, 1.2][k.n % 3]
	# 매서운 부리: n 번째 깃마다 베드르폴니르(바람 모습)가 직접 날아가 쫀다
	if p.up.beak > 0:
		k.bn += 1
		if k.bn % BEAK.n == 0:
			var lv: int = mini(p.up.beak, 2) - 1
			_feather(g, p, h.x, h.y, a, {"dmg": BEAK.dmg[lv], "pen": BEAK.pen[lv], "r": BEAK.r, "spmax": BEAK.sp, "bird": true, "sc": 1.0, "src": "main"})
			_sfx(g, "mumyeong-cry", 0.5, 0.3)
			return
	if p.up.greatfeather > 0:
		_feather(g, p, h.x + k.side * 3.0, h.y, UP + k.side * kick * 0.5, {"dmg": FEATHER.dmg * GREAT.dmg, "pen": GREAT.pen, "r": GREAT.r, "sc": GREAT.sc, "big": true})
	elif p.up.twinfeather > 0:
		for sd in [-1.0, 1.0]:
			_feather(g, p, h.x + sd * TWIN.gap * 0.5, h.y, UP + sd * kick * [0.8, 1.0, 1.2][k.n % 3], {"dmg": FEATHER.dmg * TWIN.k})
	else:
		_feather(g, p, h.x + k.side * 3.0, h.y, a)

func _update_feathers(g, p, dt: float) -> void:
	for s in g.shots:
		if s.dead or not s.get("fe", false) or s.owner != p.idx: continue
		# 바깥으로 뜨다 빨라지며 세게 꺾여 쫓는다
		if s.t >= FEATHER.hot:
			s.sp = min(s.get("spmax", FEATHER.sp), s.sp + FEATHER.acc * dt)
			s.turn = FEATHER.turn

# ══ 보조: 칼바람 (강화 '회오리'면 회오리)
func _update_blades(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 바람 고삐: 날아가는 칼날이 기체의 좌우 움직임을 따른다
	var drag: float = clampf(p.x - k.px, -REIN.dx, REIN.dx) if p.up.mumyeong_rein > 0 else 0.0
	k.px = p.x
	for s in g.shots:
		if s.dead or s.owner != p.idx: continue
		if s.get("wb", false):
			s.x += drag
			# 날아간 거리에 따라 피해가 준다 (가까울수록 셈)
			var d: float = s.t * s.sp
			s.dmg = s.d0 * lerp(1.0, s.far, clamp((d - BLADE.d0) / (BLADE.d1 - BLADE.d0), 0.0, 1.0))
		elif s.get("cy", false):
			# 회오리: 적에게 닿으면 그 자리에 머물며 휘감는다 (느림은 호스트가 건다)
			var on := false
			for e in g.foes:
				if e.dead or Vector2(e.x - s.x, e.y - s.y).length() > e.r + s.r: continue
				on = true
				s.slow_cd = s.get("slow_cd", 0.0) - dt
				if s.slow_cd <= 0.0: g.slow(e, CYC.slow_t, CYC.slow)
			if on and s.get("slow_cd", 0.0) <= 0.0: s.slow_cd = CYC.slow_t * 0.8
			if on and not s.get("stuck", false):
				s.stuck = true
				s.life = s.t + CYC.stay
			if s.get("stuck", false): s.sp = move_toward(s.sp, CYC.drift, 1400.0 * dt)
	k.bl_cd -= dt
	if not p.firing:
		k.bl_cd = max(k.bl_cd, 0.1)
		return
	if k.bl_cd > 0.0: return
	if p.up.cyclone > 0:
		k.bl_cd += CYC.gap * (LONG.gap if p.up.longwing >= 2 else 1.0)
		var cr: float = CYC.r * (LONG.size if p.up.longwing > 0 else 1.0)
		g.add_shot({"x": p.x, "y": p.y - 16.0, "ang": UP, "sp": CYC.sp, "dmg": CYC.dps, "r": cr, "pierce": true, "life": CYC.life, "turn": 2.5, "range": 300.0,
			"owner": p.idx, "src": "sub", "cy": true, "seed": k.n % 8, "draw": k.draw_cyc})
		return
	k.bl_cd += BLADE.gap * (LONG.gap if p.up.longwing >= 2 else 1.0)
	var r: float = BLADE.r * (LONG.size if p.up.longwing > 0 else 1.0)
	var sc: float = BLADE.sc * (LONG.size if p.up.longwing > 0 else 1.0)
	var pen: int = BLADE.pen + (LONG.pen if p.up.longwing > 0 else 0)
	var sp: float = BLADE.sp
	var far: float = BLADE.far
	var thin := false
	var near: float = BLADE.near * (REIN.k if p.up.mumyeong_rein > 0 else 1.0)
	if p.up.shear > 0:
		sp *= SHEAR.sp
		far = SHEAR.far
		pen += SHEAR.pen
		r *= SHEAR.r
		sc *= SHEAR.sc
		thin = true
	var spread: float = BLADE.spread * (1.0 - p.focus)
	for sd in [-1.0, 1.0]:
		g.add_shot({"x": p.x + sd * BLADE.dx, "y": p.y + BLADE.dy, "ang": UP + sd * spread, "sp": sp, "dmg": near, "d0": near, "far": far,
			"r": r, "pen": pen, "turn": BLADE.turn, "range": BLADE.range, "life": BLADE.life * BLADE.sp / sp, "owner": p.idx, "src": "sub", "wb": true, "sc": sc, "thin": thin,
			"seed": (k.n + int(sd)) % 8, "draw": k.draw_blade})

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.flap += dt
	k.born_t = max(0.0, k.born_t - dt)
	if p.dash_t <= 0.0:
		k.fore_t = max(0.0, k.fore_t - dt)
		if k.fresh and k.fore_t <= 0.0:
			k.fresh = false
			if p.up.mumyeong_drybolt > 0: _dry_bolt(g, p)
	# ── 기본: 바람깃
	var rate: float = p.mods.rate * (BORN.k if k.born_t > 0.0 and p.up.stormborn >= 2 else 1.0)
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += FEATHER.gap * rate * (GREAT.gap if p.up.greatfeather > 0 else 1.0)
		_fire_main(g, p)
	_update_feathers(g, p, dt)
	_update_blades(g, p, dt)
	_update_fx(g, p, dt)
	_update_storm(g, p, dt)

## 마른벼락: 쓰이지 않은 예지가 벼락이 되어 가까운 적에게 떨어진다
func _dry_bolt(g, p) -> void:
	var e = g.nearest(p.x, p.y, DRY.range)
	if e == null: return
	p.kit.bolts.append({"x": e.x, "y": e.y, "t": 0.0, "sc": DRY.sc, "flip": int(e.x) % 2 == 0})
	g.hurt(e, DRY.dmg[mini(p.up.mumyeong_drybolt, 2) - 1], p.idx, "kit")
	_sfx(g, "mumyeong-thunder", 0.12, 0.45)

# ══ 대시: 순풍 도약 + 예지
## 깃을 부채꼴로 흩뿌린다 (적을 쫓는다)
func _scatter(g, p, at: Vector2, n: int) -> void:
	for i in n:
		var u: float = (float(i) / max(1, n - 1)) * 2.0 - 1.0 if n > 1 else 0.0
		_feather(g, p, at.x, at.y - 10.0, UP + u * SCAT.fan, {"dmg": SCAT.dmg, "src": "dash", "sp": 260.0})

func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	var at: Vector2 = p.dash_from
	k.auto = k.auto_next
	k.auto_next = false
	k.fore_t = 0.0
	k.fresh = false
	k.gust = {"x": at.x, "y": at.y, "t": 0.0}
	if k.auto:
		# 예지로 피한다: 베드르폴니르가 울고, 맞을 뻔한 자리에 잔상과 예지의 눈이 남고, 바람 모습의 새가 앞장서 난다
		k.saved = {"x": at.x, "y": at.y, "t": 0.0, "fr": g.player_frame(p)}
		k.lead = {"t": 0.0}
		_sfx(g, "mumyeong-cry", 0.1, 1.0)
		if p.local: g.shake = max(g.shake, 0.06)
		if p.up.flurry >= 2: _scatter(g, p, at, SCAT.n + FLURRY.n)
	else:
		k.fore_n = 0
		_scatter(g, p, at, SCAT.n + (FLURRY.n if p.up.flurry > 0 else 0))
	_sfx(g, "mumyeong-gust", 0.1, 0.8 if k.auto else 0.6)

func on_dash_end(_g, p) -> void:
	var k: Dictionary = p.kit
	var win: float = EYE.win if p.up.brighteye > 0 else FORE.win
	if not k.auto:
		# 직접 누른 대시가 끝났다: 예지가 켜진다
		k.fore_n = FORE.n + (1 if p.up.brighteye >= 2 else 0)
		k.fore_t = win
		k.fore_max = win
		k.fresh = true
	elif k.fore_n > 0:
		# 밝은 눈: 예지로 피한 뒤에도 한 번 더
		k.fore_t = win
		k.fore_max = win

## 엔진의 피격 훅 (자기 기체에서만 불린다). 예지가 켜져 있을 때 탄에 맞게 되면, 맞는 대신 안전한 쪽으로 한 번 더 대시한다.
## src 는 맞은 탄이거나 "body"·"beam": 예지는 투사체(탄)만 피한다
func on_hit(g, p, src) -> bool:
	var k: Dictionary = p.kit
	if src is String or src == null: return false
	if k.fore_t <= 0.0 or k.fore_n <= 0 or p.deny_dash: return false
	k.fore_n -= 1
	k.fore_t = 0.0
	k.fresh = false
	k.auto_next = true
	var dir: Vector2 = _safe_dir(g, p, src)
	if g.auth: g.gain(p, FORE_GAIN, true)   # 버스트는 예지가 발동할 때만 찬다 (게스트의 것은 호스트가 on_kit 에서 채운다)
	g.kit_tell(p, ["fore"])        # 상대 화면에서도 이번 대시가 예지인 줄 알게 (대시 사건보다 먼저 간다)
	g.extra_dash(p, dir)
	if p.up.tailwind > 0: p.dash_cd = 0.0
	return true

## 상대 화면: 곧 올 대시가 예지의 자동 대시다
func on_kit(_g, p, data) -> void:
	if data is Array and data.size() > 0 and data[0] == "fore":
		if _g.auth: _g.gain(p, FORE_GAIN, true)
		p.kit.auto_next = true
		p.kit.fresh = false
		p.kit.fore_n = max(0, p.kit.fore_n - 1)

## 자동 대시의 방향: 둘레 방향마다 도착할 자리를 보고, 내려앉을 무렵 그 둘레에 올 탄·켜질 광선·적의 몸이 가장 적은 쪽.
## 벽에 막혀 짧아지는 쪽은 꺼리고, 비슷하면 맞을 뻔한 탄의 길에서 옆으로 비키는 쪽을 고른다
func _safe_dir(g, p, hit) -> Vector2:
	var pos := Vector2(p.x, p.y)
	var T: float = C.DASH_KIND.get("leap", C.DASH.time) + C.DASH.inv_after
	var lo := Vector2(8.0, 20.0)
	var hi := Vector2(g.W - 8.0, g.floor_y() - C.SPRITE_H * 0.45)
	var hv := Vector2.from_angle(hit.ang)
	var best := Vector2.UP
	var bs := 1e18
	for i in FORE.dirs:
		var dir := Vector2.from_angle(i * TAU / FORE.dirs)
		var to: Vector2 = (pos + dir * C.DASH.dist).clamp(lo, hi)
		var sc: float = (C.DASH.dist - to.distance_to(pos)) * 4.0
		for b in g.bul:
			if b.dead: continue
			var bp := Vector2(b.x, b.y)
			if bp.distance_to(to) > 150.0: continue
			var v: Vector2 = Vector2.from_angle(b.ang) * (0.0 if (b.halt > 0.0 and b.t >= b.halt) else b.sp)
			for tt in [0.0, 0.14, 0.32]:
				var d: float = (bp + v * (T + tt)).distance_to(to) - b.b.r
				if d < 5.0: sc += 300.0 / (1.0 + tt * 5.0)
				elif d < 18.0: sc += 36.0 * (18.0 - d) / 13.0 / (1.0 + tt * 5.0)
		for bm in g.beams:
			if bm.dead or bm.deny != "" or bm.life <= 0.0 or bm.t + T + 0.3 < bm.warn: continue
			var bd := Vector2.from_angle(bm.ang)
			var rel: Vector2 = to - Vector2(bm.x + bm.vx * T, bm.y)
			var along: float = rel.dot(bd)
			if along > -4.0 and along < bm.len + 4.0 and absf(rel.cross(bd)) < bm.width * 0.5 + 8.0: sc += 500.0
		for e in g.foes:
			if not e.dead and to.distance_to(Vector2(e.x, e.y)) < e.r + 12.0: sc += 250.0
		sc -= absf(dir.cross(hv)) * 8.0
		if sc < bs:
			bs = sc
			best = dir
	return best

func _update_fx(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for key in ["gust", "saved", "lead", "gale"]:
		var d: Dictionary = k[key]
		if d.is_empty(): continue
		d.t += dt
		if d.t > {"gust": 0.42, "saved": FORE.ghost, "lead": 0.7, "gale": 0.55}[key]: k[key] = {}
	for b in k.bolts: b.t += dt
	k.bolts = k.bolts.filter(func(b): return b.t < 0.5)

# ══ 버스트: 폭풍의 눈
func _eye_r(p) -> float:
	return STORM.eye * (WALL.eye if p.up.eyewall > 0 else 1.0)

func burst(g, p) -> void:
	var k: Dictionary = p.kit
	var dur: float = STORM.dur * p.mods.bdur * (WALL.dur if p.up.eyewall > 0 else 1.0)
	var n: int = STORM.bolts + (THUN.bolts if p.up.thunder > 0 else 0)
	k.st = {"t": 0.0, "dur": dur, "n": n, "i": 0, "tick": 0.0, "done": false, "eye": _eye_r(p)}
	p.inv = max(p.inv, dur + STORM.inv)
	g.shake = max(g.shake, 0.14)
	_sfx(g, "mumyeong-storm", 0.3, 0.9)
	_sfx(g, "mumyeong-cry", 0.2, 0.6)

func _on_screen(e) -> bool:
	return not e.dead and e.x > -10.0 and e.x < C.W + 10.0 and e.y > -10.0 and e.y < C.H + 10.0

## i 번째 벼락이 떨어질 적: 보스가 있으면 두 번에 한 번은 보스, 나머지는 기체에서 가까운 차례로 돌아가며 (양쪽 화면이 같은 적을 고르게 무작위를 쓰지 않는다)
func _bolt_target(g, p, i: int):
	var c: Array = []
	for e in g.foes:
		if _on_screen(e) and not (e.boss and g.boss_invuln(e)): c.append(e)
	if c.is_empty(): return null
	c.sort_custom(func(a, b): return Vector2(a.x - p.x, a.y - p.y).length_squared() < Vector2(b.x - p.x, b.y - p.y).length_squared())
	if i % 2 == 0:
		for e in c:
			if e.boss: return e
	return c[(i / 2) % mini(4, c.size())]

func _update_storm(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var st: Dictionary = k.st
	if st.is_empty(): return
	st.t += dt
	if st.done:
		if st.t > st.dur + STORM.out: k.st = {}
		return
	var ctr := Vector2(p.x, p.y)
	# 눈은 고요하다: 눈벽 안으로 들어온 적 탄을 날려 지운다
	for b in g.bul:
		if b.dead or Vector2(b.x - ctr.x, b.y - ctr.y).length() > st.eye + 4.0 + b.b.r: continue
		if g.shots.size() < 360 and b.id % 2 == 0: _vfx(g, p, "mumyeong-puff", b.x, b.y, 1.0)
		g.block_bullet(b)
	# 바람: 화면의 적 모두를 깎는다. 눈벽(강화)은 닿은 적을 더 깎는다
	st.tick -= dt
	if st.tick <= 0.0:
		st.tick += STORM.tick
		for e in g.foes:
			if not _on_screen(e): continue
			var dmg: float = STORM.wind * STORM.tick
			if p.up.eyewall > 0 and absf(Vector2(e.x - ctr.x, e.y - ctr.y).length() - st.eye) < WALL.band + e.r: dmg += WALL.dps * STORM.tick
			g.hurt(e, dmg, p.idx, "burst")
	# 벼락: 폭풍 동안 고르게 나뉘어 떨어진다
	var lead: float = 0.4
	while st.i < st.n and st.t >= lead + (st.dur - lead - 0.3) * st.i / max(1, st.n - 1):
		var e = _bolt_target(g, p, st.i)
		st.i += 1
		if e == null: continue
		var br: float = STORM.bolt_r * (THUN.r if p.up.thunder > 0 else 1.0)
		k.bolts.append({"x": e.x, "y": e.y, "t": 0.0, "sc": br / STORM.bolt_r, "flip": st.i % 2 == 0})
		g.hurt(e, STORM.bolt, p.idx, "burst")
		for o in g.foes:
			if o != e and not o.dead and Vector2(o.x - e.x, o.y - e.y).length() < br + o.r: g.hurt(o, STORM.bolt * STORM.bolt_k, p.idx, "burst")
		g.shake = max(g.shake, 0.12)
		if _flash_ok(g, p): g.flash = max(g.flash, 0.035)
		_sfx(g, "mumyeong-thunder", 0.12, 0.8)
	if st.t >= st.dur:
		# 눈이 닫힌다: 큰 돌풍이 둘레의 탄을 지우고 적을 친다
		st.done = true
		k.gale = {"x": p.x, "y": p.y, "t": 0.0}
		for b in g.bul:
			if not b.dead and Vector2(b.x - ctr.x, b.y - ctr.y).length() < STORM.end_r + b.b.r: g.block_bullet(b)
		for e in g.foes:
			if not e.dead and Vector2(e.x - ctr.x, e.y - ctr.y).length() < STORM.end_r + e.r: g.hurt(e, STORM.end, p.idx, "burst")
		g.shake = max(g.shake, 0.2)
		_sfx(g, "mumyeong-gust", 0.1, 1.0)
		# 폭풍을 타고: 폭풍이 걷힌 뒤에도 예지가 켜진 채로 남는다
		if p.up.stormborn > 0:
			var bt: float = BORN.t * p.mods.bdur
			k.fore_n = max(k.fore_n, 1)
			k.fore_t = bt
			k.fore_max = bt
			k.fresh = false
			k.born_t = bt

# ══ 그리기
## 예지가 비춘 베드르폴니르의 상 (홀로그램. 오른쪽을 보는 시트를 날아가는 방향으로 돌린다. 왼쪽으로 갈 때는 뒤집어 등이 위로 오게)
func _bird(c: CanvasItem, g, x: float, y: float, ang: float, a: float, sc := 1.0, seed_ := 0) -> void:
	var sh = g.A.fx.get("mumyeong-vedr")
	if sh == null or a <= 0.01: return
	var i: int = D.loop_frame(g, sh, seed_)
	var r: Rect2 = sh.frames[i]
	var flip: float = -1.0 if cos(ang) < 0.0 else 1.0
	var xf := Transform2D(ang, Vector2(sc, sc * flip), 0.0, Vector2(x, y) + D.off)
	c.draw_set_transform_matrix(xf)
	# 홀로그램처럼: 진짜 새는 머리 위에 있고 이것은 예지가 비춘 상이다.
	# 푸른빛으로 물들이고, 가로 주사선(한 줄씩 밝기가 다르고 줄무늬가 흘러내린다), 가끔 한 줄이 옆으로 어긋나는 떨림, 색이 갈라진 겹상, 깜빡임
	var fl: float = a * (0.82 + 0.18 * sin(g.time * 43.0 + seed_))
	var scan: int = int(g.time * 14.0)
	var gl: int = int(g.time * 9.0) + seed_
	c.draw_texture_rect_region(sh.tex, Rect2(-sh.pv[i] + Vector2(1.5, 0.0), r.size), r, Color(1.0, 0.35, 0.9, 0.22 * fl))
	c.draw_texture_rect_region(sh.tex, Rect2(-sh.pv[i] - Vector2(1.5, 0.0), r.size), r, Color(0.3, 0.6, 1.0, 0.3 * fl))
	var rows: int = int(r.size.y)
	for yy in rows:
		var la: float = 1.0 if (yy + scan) % 3 != 0 else 0.4
		var dx: float = 0.0
		if (yy * 7 + gl * 13) % 23 == 0: dx = 2.0 if (yy + gl) % 2 == 0 else -2.0
		c.draw_texture_rect_region(sh.tex, Rect2(-sh.pv[i] + Vector2(dx, yy), Vector2(r.size.x, 1.0)), Rect2(r.position + Vector2(0, yy), Vector2(r.size.x, 1.0)), Color(0.55, 0.95, 1.0, la * fl))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D._glow(sh, i, Rect2(-sh.pv[i], r.size), xf, Color(0.4, 0.85, 1.0, fl), 0.9)

func _draw_feather(c: CanvasItem, g, s: Dictionary) -> void:
	if s.get("bird", false):
		_bird(c, g, s.x, s.y, s.ang, 1.0, 1.0, s.seed)
		return
	var sh = g.A.fx.get("mumyeong-feather")
	if sh == null:
		c.draw_circle(Vector2(s.x, s.y), 2.0, PALE)
		return
	D.fx_rot(c, sh, D.loop_frame(g, sh, s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.0))

func _draw_blade(c: CanvasItem, g, s: Dictionary) -> void:
	var sh = g.A.fx.get("mumyeong-blade")
	var a: float = clamp((s.life - s.t) / 0.15, 0.0, 1.0) * clamp(s.t / 0.05, 0.3, 1.0)
	if sh == null:
		D.ring(c, Vector2(s.x, s.y), s.r, PALE, a, s.ang - 0.8, s.ang + 0.8, 1.5)
		return
	var sc: float = s.get("sc", 1.0)
	# 칼날 돌풍: 앞뒤로 길고 좁게
	var xf := Transform2D(s.ang, Vector2(sc * (1.5 if s.get("thin", false) else 1.0), sc) / float(sh.d), 0.0, Vector2(s.x, s.y) + D.off)
	var i: int = D.loop_frame(g, sh, s.seed)
	var r: Rect2 = sh.frames[i]
	c.draw_set_transform_matrix(xf)
	c.draw_texture_rect_region(sh.tex, Rect2(-sh.pv[i], r.size), r, Color(1, 1, 1, a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	D._glow(sh, i, Rect2(-sh.pv[i], r.size), xf, Color(1, 1, 1, a), 0.8)

func _draw_cyc(c: CanvasItem, g, s: Dictionary) -> void:
	var sh = g.A.fx.get("mumyeong-cyclone")
	if sh == null: return
	var a: float = clamp((s.life - s.t) / 0.25, 0.0, 1.0) * clamp(s.t / 0.08, 0.2, 1.0)
	# 깔때기 그림(64×88)을 반으로 줄여 쓴다: 판정 반지름에 맞춘다
	D.fx_frame(c, sh, D.loop_frame(g, sh, s.seed), s.x, s.y + 6.0, s.r / 26.0, Color(1, 1, 1, 0.9 * a))

## 적 아래: 폭풍 (어두워지는 하늘과 감겨 도는 구름 띠)
func draw_back(c: CanvasItem, g, p) -> void:
	var st: Dictionary = p.kit.st
	if st.is_empty(): return
	var a: float = clamp(st.t / STORM.in, 0.0, 1.0) * (1.0 - clamp((st.t - st.dur) / STORM.out, 0.0, 1.0))
	var va: float = 1.0 if p.local else 0.5      # 코옵: 남의 폭풍은 옅게
	c.draw_rect(Rect2(-8, -8, C.W + 16, C.H + 16), Color(0.02, 0.07, 0.09, 0.42 * a * va))
	# 눈벽(강화)이면 눈이 넓은 그림을 쓴다 (variants-mumyeong.json 의 mumyeong-storm-wide: 눈 반지름 STORM.eye × WALL.eye)
	var sh = g.A.fx.get("mumyeong-storm-wide" if st.eye > STORM.eye + 1.0 else "mumyeong-storm")
	if sh == null: return
	D.fx_frame(c, sh, D.loop_frame(g, sh), p.x, p.y, 1.0, Color(1, 1, 1, a * va))

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var o := Vector2(p.x, p.y - p.hop)
	# 도약 자리의 돌풍
	if not k.gust.is_empty():
		var sh = g.A.fx.get("mumyeong-gust")
		if sh != null: D.fx_frame(c, sh, int(k.gust.t * sh.fps), k.gust.x, k.gust.y + 6.0)
	# 버스트 끝의 큰 돌풍
	if not k.gale.is_empty():
		var sh2 = g.A.fx.get("mumyeong-gale")
		if sh2 != null: D.fx_frame(c, sh2, int(k.gale.t * sh2.fps), k.gale.x, k.gale.y)
	# 벼락
	var bs = g.A.fx.get("mumyeong-bolt")
	if bs != null:
		for b in k.bolts:
			D.fx_frame(c, bs, int(b.t * bs.fps), b.x, b.y, b.sc)
	# 예지로 피한 자리: 맞을 뻔한 모습이 바람빛 잔상으로 남고, 그 위에 예지의 눈이 뜨인다
	if not k.saved.is_empty():
		var sv: Dictionary = k.saved
		var u: float = sv.t / FORE.ghost
		var sheet: Dictionary = g.A.chars[p.look].sheet
		var src: Rect2 = g.A.char_src(sheet, sv.fr)
		var dst: Rect2 = g.A.char_dst(sheet, sv.x, sv.y)
		var ga: float = 0.85 * (1.0 - u) * (1.0 - u)
		c.draw_texture_rect_region(sheet.tex, dst, src, Color(0.7, 1.0, 0.9, ga))
		# 어두운 옷도 바람빛으로 빛나 보이게 번짐 층에 두 번 더한다
		for gi in 2: D.glow.append([sheet.tex, src, dst, Transform2D(0.0, D.off), Color(0.5 * ga, 1.0 * ga, 0.8 * ga)])
		var fs = g.A.fx.get("mumyeong-foresee")
		if fs != null and sv.t * fs.fps < fs.n: D.fx_frame(c, fs, int(sv.t * fs.fps), sv.x, sv.y - 2.0)
	# 예지로 피하는 동안: 바람 모습의 베드르폴니르가 앞장서 날고, 끝나면 머리 위로 돌아온다
	if not k.lead.is_empty():
		var lt: float = k.lead.t
		var dv: Vector2 = p.dash_to - p.dash_from
		var da: float = dv.angle() if dv.length() > 1.0 else UP
		var dt_: float = max(0.01, p.dash_time)
		if lt < dt_:
			var q: Vector2 = g.dash_at(p, clamp(lt / dt_ * 1.15 + 0.1, 0.0, 1.0)) + Vector2.from_angle(da) * 14.0 + Vector2(0, -10.0 - p.hop)
			_bird(c, g, q.x, q.y, da, 1.0, 1.0)
		else:
			var w: float = clamp((lt - dt_) / (0.7 - dt_), 0.0, 1.0)
			var from: Vector2 = p.dash_to + Vector2.from_angle(da) * 14.0 + Vector2(0, -10.0)
			var q2: Vector2 = from.lerp(_head(p), w * w * (3.0 - 2.0 * w)) + Vector2(0, -8.0 * sin(w * PI))
			_bird(c, g, q2.x, q2.y, (_head(p) - from).angle(), 1.0 - w * w, 1.0)
	# 예지가 켜져 있다: 바람 모습의 베드르폴니르가 기체 둘레를 돈다 (남은 시간이 줄면 옅어진다)
	elif k.fore_t > 0.0 and k.fore_n > 0 and p.dash_t <= 0.0 and not g.dead and not p.gone:
		var fa: float = clamp(k.fore_t / 0.25, 0.0, 1.0) * clamp((k.fore_max - k.fore_t) / 0.12, 0.0, 1.0) * (1.0 if p.local else 0.6)
		var oa: float = g.time * 7.0
		var q3: Vector2 = o + Vector2(cos(oa) * 17.0, sin(oa) * 9.0 - 4.0)
		var ta: float = Vector2(-sin(oa) * 17.0, cos(oa) * 9.0).angle()
		# 남은 시간: 발밑의 옅은 고리가 줄어든다
		D.ring(c, o + Vector2(0, 3.0), 13.0, WIND, 0.45 * fa, UP, UP + TAU * clamp(k.fore_t / max(0.01, k.fore_max), 0.0, 1.0), 1.0)
		_bird(c, g, q3.x, q3.y, ta, fa, 0.75)
