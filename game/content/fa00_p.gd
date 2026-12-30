# FA-00 — 군사용 안드로이드 (보스였던 캐릭터, GDD 3.4·3.8). 해금 캐릭터. 전투 수치는 초안·임시다.
# 어깨 발사관에서 소형 미사일을 쉬지 않고 쏘아 올린다(유도). 저속 중에는 붉은 예고선을 먼저 긋고 그 선을 따라 정밀 빔을 쏜다.
# 대시는 잔상을 남기는 고속 돌진: 초록·자홍 색수차 잔상이 길게 남는다(탄은 느려지지 않는다). 거리는 그 순간의 이동 빠르기에 비례한다.
# 버스트는 드론 편대: 여섯 대가 날아가 V자로 서서 조준선으로 표적을 찍고 일제히 빔을 쏜 뒤, 표적을 둘러싼 고리로 돌며 미사일을 퍼붓는다.
# 동생 기체 FA-01(충전 빔·펄스탄)과 겹치지 않게: 기본이 미사일, 빔은 저속 중의 정밀 사격이다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/fa00p-*.js → assets/fx/). 코옵: update·burst·on_dash 는 양쪽에서 돌고, 피해는 g.hurt 가 호스트에서만 준다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const AS = preload("res://game/core/assets.gd")
const UP := -PI / 2.0
const CYAN := Color("5ff0ff")
const ICE := Color("c8fbff")
const WARN := Color("ff4a6a")        # 예고선·조준선 (적 광선 예고와 구분되는 붉은 실선)
const GREEN := Color("3dff8a")       # 돌진 잔상
const MAG := Color("ff3df0")
const SANDE_HUES := [Color("3dff8a"), Color("3dffd8"), Color("6aa8ff"), Color("b46aff"), Color("ff3df0")]

var id := "fa00"
var name := "FA-00"
var title := "군사용 안드로이드"
var asset := "fa00"                  # assets/characters/fa00-sheet.png (없으면 임시 실루엣), 초상화는 보스 것을 쓴다
var color := Color("5ff0ff")
var unlock := true                   # 해금 캐릭터: FA-00 을 한 번 쓰러뜨린 뒤 차원석 300 (cfg.BOSS_UNLOCK_PRICE)
var unlock_boss := "fa00"
var boss_of := "fa00"                # 혼자 할 때는 보스 FA-00 이 나오지 않는다
# 보스 초상화는 base·damaged 둘뿐이다. 감정이 옅은 기체라 웃음·놀람 등은 base, 아픔·눈물은 damaged 로 잇는다
var face_alias := {"smile": "base", "laugh": "base", "grin": "base", "smug": "base", "smirk": "base", "soft": "base",
	"serious": "base", "resolute": "base", "pout": "base", "flustered": "base", "surprised": "base", "angry": "base",
	"sad": "damaged", "teary": "damaged", "cry": "damaged", "shock": "damaged"}
# 대시: 잔상 돌진 (거리·시간은 cfg.gd 의 DASH·DASH_KIND). 거리는 빠르기 비례: 기본 거리 × (지금 빠르기 ÷ 평소 빠르기), lo~hi 배로 묶는다 (임시값)
var dash := {"kind": "charge"}
const DASH_SP := {"base": 160.0, "lo": 0.5, "hi": 1.8}

# ── 기본 공격: 소형 미사일 (임시값. scripts/balance-sim.gd 의 dps 로 맞춘다)
# gap 발사 간격(좌우 번갈아 한 발), dmg 한 발, sp0 튀어나오는 속도 → ignite 초 뒤 점화해 acc 로 max 까지, turn0 점화 전·turn 점화 뒤 유도, kick 바깥으로 튀는 각
const MSL := {"gap": 0.1, "dmg": 6.4, "sp0": 100.0, "acc": 1500.0, "max": 400.0, "turn0": 1.0, "turn": 9.0, "ignite": 0.1, "kick": 0.8, "range": 420.0, "life": 2.2}
# ── 보조: 정밀 빔 (저속 중에만). aim 예고선을 긋는 시간 → fire 동안 빔 → cool 쉼. dps 빔의 초당 피해, w 굵기, cone 조준 범위(위에서 ±라디안)
# 한 바퀴 약 1.07초에 한 줄 28 → 저속 중 화력 약 +26 (임시값)
const SNIPE := {"aim": 0.42, "fire": 0.2, "cool": 0.45, "dps": 140.0, "w": 6.0, "cone": 0.62, "len": 560.0, "track": 7.0}
# ── 대시: 잔상 간격(대시 진행도), 잔상이 남는 시간, 화면 색수차 섬광 시간
const SANDE := {"step": 0.14, "life": 0.75, "flash": 0.2}
# ── 버스트: 드론 편대 (임시값). 단계별 시간(초). beam·storm 은 버스트 지속 배율(bdur)을 받는다
# 빔: 드론마다 초당 beam_dps, 폭 beam_w. 폭풍: 드론마다 msl_gap 초에 한 발(피해 msl_dmg). 고리 반지름 ring_r
const DRONE := {"n": 6, "deploy": 0.5, "lock": 0.6, "beam": 0.5, "reform": 0.45, "storm": 0.8, "recall": 0.4,
	"beam_dps": 100.0, "beam_w": 5.0, "msl_gap": 0.1, "msl_dmg": 8.5, "ring_r": 46.0, "clear_r": 9.0}

# ── 고유 강화 수치 (전부 임시값)
const CLUSTER := {"r": 18.0, "dmg": 1.7}                          # 확산 탄두: 맞으면 둘레 r 안의 적 모두에게 dmg
const HEAVY := {"gap": 0.36, "dmg": 25.0, "r": 22.0, "blast": 7.0}   # 중탄두: gap 초마다 큰 미사일, 둘레 폭발 blast
const TAG := {"max": 16, "keep": 3.0, "per": 0.05, "strike": 36.0}     # 표적 지정: 표지 최대·유지, 빔 피해 표지당 +per, 2단계 포격 피해
const RAPID := {"aim": 0.28, "cool": 0.3, "k2": 0.6}                # 빠른 조준: 2단계 두 줄(줄마다 피해 k2 배)
const SWEEP := {"w": 3.0}                                           # 소거 빔: 굵기 +w, 빔 길의 탄을 지운다
const OVERC := {"max": 3, "k": 0.25, "w": 2.0}                     # 과충전: 연속 사격마다 피해 +k·굵기 +w (최대 max 겹)
const BURN := {"t": 2.5, "dps": [6.0, 9.0], "msl": 1.2}           # 잔열: 빔에 맞은 적이 t 초 탄다. 2단계 타는 적에게 미사일 피해 배율
const RECYCLE := {"max": 40, "dmg": 6.0}                            # 탄 회수: 버스트가 지운 탄이 미사일로
const WING := {"t": 7.0, "gap": 0.3, "beam_dps": 60.0}               # 호위 편대: 드론 넷이 t 초 따라다니며 쏜다
const ESCORT := {"t": 10.0, "gap": 0.35, "block": 1.2, "dive": 90.0} # 잔류 드론: 버스트 뒤 곁에 남는다
const GHOST := {"every": 2, "dmg": 7.0}                             # 잔상 사격: 잔상 every 개마다 미사일 한 발
const ACCEL := {"cd": 0.8, "r": 8.0, "t": 1.5, "rate": 0.6}          # 가속 회로
const EVO := {"need": 8, "r": 30.0, "k": 0.5, "msl": 1.08}         # 진화 '소이 표지': 표지 need 개면 불이 붙고(이 불에는 잔열 2단계 미사일 배율 대신 msl), 포격이 둘레 r 에 k 배로 번진다

# 상점 카드 (deck.gd). '관성 미사일': 미사일 피해가 쏘는 순간 기체의 빠르기에 따라 lo 배(멈춤)에서 hi 배(보통 이동 빠르기)까지.
# '급제동': 저속으로 대시하면 멈추는 순간 life 초짜리 정밀 빔 (모두 맞으면 피해 dmg) (임시값)
const INERTIA := {"lo": 0.85, "hi": 1.3, "ease": 8.0}
const BRAKE := {"dmg": [20.0, 32.0], "life": 0.2, "w": 6.0}

var stats := {"speed": 160.0, "focus_speed": 72.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"임무 완료. 피해 경미. ……다음 지시는, 본 기체가 정합니다.\"", "lose": "\"기능 저하. 재기동까지 대기합니다.\""}
# 타이틀 화면의 캐릭터 정보창에 나오는 글
var info := {
	"world": "폐허 도시의 하늘",
	"intro": "폐허 도시의 영공을 지키던 FA 시리즈 0호기. 감정 모듈이 없어 감정이 없고, 보고하듯 말한다. 스스로 판단할 수 있지만 하지 않던 기체가, 침식에서 벗어난 뒤 처음으로 스스로 판단해, FA-01을 따라 균열을 막으러 나섰다. FA-01이 '언니'라고 부른다.",
	"trait": "미사일이 알아서 적을 쫓는다. 저속 중에는 예고선을 그은 뒤 정밀 빔으로 줄지은 적을 꿰뚫는다.",
	"skills": [
		["기본 공격", "소형 미사일. 어깨 발사관에서 좌우로 번갈아 튀어나와 점화한 뒤 적을 쫓는다."],
		["보조", "정밀 빔. 저속 중에 붉은 예고선을 먼저 긋고, 그 선을 따라 꿰뚫는 빔을 쏜다."],
		["버스트", "드론 편대. 여섯 대가 V자로 서서 표적을 찍고 일제히 빔을 쏜 뒤, 표적을 둘러싸고 돌며 미사일을 퍼붓는다. 쓰는 순간 화면의 탄을 지운다."],
		["대시", "잔상을 남기며 고속으로 돌진한다. 그 순간의 이동 빠르기에 비례해 저속이면 짧게, 빨라진 상태면 멀리 간다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "cluster", "branch": "기본 · 변형", "cat": "atk", "name": "확산 탄두", "max": 1, "excl": ["heavy", "fa00_inertia"],
			"desc": func(_lv): return "미사일이 터지며 둘레(반지름 %d)의 적 모두에게 %.1f 피해를 더 준다." % [CLUSTER.r, CLUSTER.dmg]},
		{"id": "heavy", "branch": "기본 · 변형", "cat": "atk", "name": "중탄두", "max": 1, "excl": ["cluster", "fa00_inertia"],
			"desc": func(_lv): return "미사일 대신 %.2f초마다 큰 미사일(피해 %d). 맞으면 크게 터진다(둘레 %d)." % [HEAVY.gap, HEAVY.dmg, HEAVY.blast]},
		{"id": "tagging", "branch": "기본", "cat": "atk", "name": "표적 지정", "max": 2,
			"desc": func(lv): return "미사일이 맞은 적에 표지가 쌓인다(최대 %d). 정밀 빔이 표지 하나마다 +%d%% 세진다." % [TAG.max, roundi(TAG.per * 100.0)] if lv == 1 \
				else "표지가 %d개 차면 하늘에서 포격이 떨어진다(피해 %d)." % [TAG.max, TAG.strike]},
		{"id": "rapidlock", "branch": "보조", "cat": "atk", "name": "빠른 조준", "max": 2,
			"desc": func(lv): return "예고선이 %.2f초 만에 그어지고 쉬는 시간도 짧아진다." % RAPID.aim if lv == 1 \
				else "정밀 빔이 두 줄: 가까운 적 둘을 노린다(줄마다 피해 %.1f배)." % RAPID.k2},
		{"id": "sweep", "branch": "보조 · 변형", "cat": "util", "name": "소거 빔", "max": 1, "excl": ["overcharge"],
			"desc": func(_lv): return "정밀 빔이 굵어지고(+%d) 지나는 길의 적 탄을 지운다." % SWEEP.w},
		{"id": "overcharge", "branch": "보조 · 변형", "cat": "atk", "name": "과충전", "max": 1, "excl": ["sweep"],
			"desc": func(_lv): return "저속을 풀지 않고 이어 쏠 때마다 빔 피해 +%d%%·굵기 +%d (최대 %d겹)." % [roundi(OVERC.k * 100.0), OVERC.w, OVERC.max]},
		{"id": "afterburn", "branch": "보조", "cat": "atk", "name": "잔열", "max": 2,
			"desc": func(lv): return "정밀 빔에 맞은 적이 %.1f초 동안 탄다(초당 %d)." % [BURN.t, BURN.dps[0]] if lv == 1 \
				else "초당 %d. 타는 적에게 미사일 피해 %.2f배." % [BURN.dps[1], BURN.msl]},
		{"id": "recycle", "branch": "버스트 · 변형", "cat": "atk", "name": "탄 회수", "max": 1, "excl": ["wingmen"],
			"desc": func(_lv): return "버스트로 지운 탄(최대 %d발)이 미사일이 되어 적에게 날아간다." % RECYCLE.max},
		{"id": "wingmen", "branch": "버스트 · 변형", "cat": "atk", "name": "호위 편대", "max": 1, "excl": ["recycle"],
			"desc": func(_lv): return "버스트가 %d초 호위가 된다: 드론 넷이 곁을 따르며 미사일을 쏘고, 정밀 빔을 함께 쏜다." % WING.t},
		{"id": "escort", "branch": "버스트", "cat": "atk", "name": "잔류 드론", "max": 2,
			"desc": func(lv): return "버스트 뒤 드론 하나가 %d초 곁에 남아 미사일을 쏘고 탄을 막는다." % ESCORT.t if lv == 1 \
				else "드론 둘. 끝나면 적에게 돌진해 터진다(피해 %d)." % ESCORT.dive},
		{"id": "ghostfire", "branch": "대시 · 변형", "cat": "atk", "name": "잔상 사격", "max": 1,
			"desc": func(_lv): return "대시 잔상 %d개마다 미사일 한 발이 나간다(피해 %d)." % [GHOST.every, GHOST.dmg]},
		{"id": "accel", "branch": "대시", "cat": "util", "name": "가속 회로", "max": 2,
			"apply": func(_g, p, lv): if lv == 1: p.mods.dash_cd *= ACCEL.cd,
			"desc": func(lv): return "대시 대기 시간 -%d%%. 돌진하는 길의 탄을 지운다." % roundi((1.0 - ACCEL.cd) * 100.0) if lv == 1 \
				else "대시가 끝난 뒤 %.1f초 동안 미사일이 %.1f배 빨리 나간다." % [ACCEL.t, 1.0 / ACCEL.rate]},
		{"id": "evo_fa00", "branch": "진화", "cat": "atk", "name": "소이 표지", "max": 1, "evo": ["tagging", "afterburn"],
			"desc": func(_lv): return "표지가 %d개 쌓인 적은 미사일만으로도 불이 붙는다(잔열). 포격이 둘레 적에게도 번진다(%d%%)." % [EVO.need, roundi(EVO.k * 100.0)]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "fa00_inertia", "branch": "기본 · 변형", "cat": "atk", "name": "관성 미사일", "max": 1, "excl": ["cluster", "heavy"],
			"desc": func(_lv): return "미사일이 쏘는 순간의 이동 빠르기를 물려받는다. 빠르게 움직이면 피해 +%d%%, 멈춰 있으면 -%d%%." % [roundi((INERTIA.hi - 1.0) * 100.0), roundi((1.0 - INERTIA.lo) * 100.0)]},
		{"id": "fa00_brake", "branch": "대시", "cat": "atk", "name": "급제동", "max": 2,
			"desc": func(lv): return "저속으로 대시하면 멈추는 순간 예고선 없이 정밀 빔이 나간다(피해 %d)." % BRAKE.dmg[lv - 1]},
	]

## 런 시작 때 한 번. 상태는 전부 p.kit 에 둔다 (같은 캐릭터를 둘이 골라도 섞이지 않게)
func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "side": 1.0, "shot_n": 0, "msls": [], "sn": _sniper(), "sn2": _sniper(), "oc": 0, "tags": {}, "burns": {}, "strikes": [],
		"ghosts": [], "gk": 0.0, "gn": 0, "cab": 0.0, "bands": [], "accel_t": 0.0, "bst": {}, "ret": 0, "wing_t": 0.0, "wing_cd": 0.0,
		"wing_i": 0, "esc": [], "esc_n": 0, "rays": [], "brk": false, "brake": false,
		"mv": 0.0, "at": Vector2(p.x, p.y)}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_msl = func(c, s):
		var tr: Array = s.get("trail", [])
		# 꼬리 빛줄은 짧게 (점화 뒤에만): 미사일이 실처럼 이어 보이지 않게
		if tr.size() > 1 and s.t > s.get("ignite", MSL.ignite): D.streak(c, tr[min(tr.size() - 1, 2 if s.get("big", false) else 1)], Vector2(s.x, s.y), CYAN, 0.6 if s.get("big", false) else 0.45, 2.0 if s.get("big", false) else 1.0)
		D.fx_rot(c, fxs["fa00p-missile"], D.loop_frame(g, fxs["fa00p-missile"], s.seed), s.ang, s.x, s.y, Color.WHITE, s.get("sc", 1.25))
	k.msl_hit = func(s, e): _msl_hit(g, p, s, e)
	# 탄 회수: 버스트가 지운 탄이 미사일이 된다 (양쪽에서 같은 사건이 온다)
	g.on("bulletCleared", func(b, _b2):
		if k.ret <= 0: return
		k.ret -= 1
		_missile(g, p, b.x, b.y, UP + ((k.ret % 5) - 2) * 0.25, {"dmg": RECYCLE.dmg, "src": "burst", "sp0": 200.0}))

func _sniper() -> Dictionary:
	return {"st": "idle", "t": 0.0, "ang": UP, "tgt": null, "pt": Vector2.ZERO}

# ══ 기본 공격: 소형 미사일
## 미사일 한 발. o 로 피해·출처·크기 등을 바꾼다. 점화 전에는 느리게 튀어나오고, 점화하면 빨라지며 세게 꺾인다
func _missile(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	var s := {"x": x, "y": y, "ang": ang, "sp": float(o.get("sp0", MSL.sp0)), "dmg": MSL.dmg, "r": 4.0, "turn": MSL.turn0, "range": MSL.range,
		"life": MSL.life, "trail_len": 5, "seed": k.msls.size() % 3, "owner": p.idx, "src": "main",
		"msl": true, "draw": k.draw_msl, "on_hit": k.msl_hit}
	s.merge(o, true)
	g.add_shot(s)
	k.msls.append(s)
	return s

func _msl_hit(g, p, s: Dictionary, e) -> void:
	var k: Dictionary = p.kit
	var big: bool = s.get("big", false)
	# 잔열 2단계: 타는 적에게 더 세다 (on_hit 은 피해보다 먼저 불린다)
	if p.up.afterburn >= 2 and k.burns.has(e.id) and s.get("src", "") == "main": s.dmg *= EVO.msl if k.burns[e.id].get("evo", false) else BURN.msl
	if big:
		if g.fx.size() < 60: g.add_fx("fa00p-blast", s.x, s.y, p.fx)
		g.shake = max(g.shake, 0.06)
		for f in g.foes:
			if f != e and not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < HEAVY.r + f.r: g.hurt(f, HEAVY.blast, p.idx, "main")
	elif g.fx.size() < 60: g.add_fx("fa00p-hit", s.x, s.y, p.fx)
	if p.up.cluster > 0 and s.get("src", "") == "main":
		for f in g.foes:
			if not f.dead and Vector2(f.x - s.x, f.y - s.y).length() < CLUSTER.r + f.r: g.hurt(f, CLUSTER.dmg, p.idx, "main")
	if p.up.tagging > 0 and s.get("src", "") == "main": _tag(g, p, e, 4 if big else 1)

## 미사일 점화: 튀어나온 뒤 ignite 초가 지나면 빨라지고 세게 꺾인다. 죽은 미사일은 목록에서 뺀다
func _update_missiles(_g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for s in k.msls:
		if s.dead: continue
		if s.t >= s.get("ignite", MSL.ignite):
			s.sp = min(s.get("max", MSL.max), s.sp + MSL.acc * dt)
			s.turn = s.get("turn_hot", MSL.turn)
	k.msls = k.msls.filter(func(s): return not s.dead)

func _fire_main(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var rate: float = p.mods.rate * (ACCEL.rate if k.accel_t > 0.0 else 1.0)
	var gap: float = (HEAVY.gap if p.up.heavy > 0 else MSL.gap) * rate
	k.fire_cd -= dt
	if not p.firing:
		k.fire_cd = max(k.fire_cd, 0.0)
		return
	if k.fire_cd > 0.0: return
	k.fire_cd += gap
	k.side = -k.side
	var sd: float = k.side
	# 어깨 발사관: 좌우로 번갈아 바깥·위로 튀어나온다. 저속 중에는 좁게
	var kick: float = MSL.kick * (0.45 if p.focus_in else 1.0)
	if p.up.heavy > 0:
		_missile(g, p, p.x + sd * 8.0, p.y - 8.0, UP + sd * kick * 0.7, {"dmg": HEAVY.dmg, "r": 6.0, "sc": 1.6, "big": true, "sp0": 90.0,
			"max": 330.0, "turn_hot": 6.0, "ignite": 0.14, "trail_len": 6})
	else:
		# 세 발마다 튀는 각을 조금씩 달리해 줄기 두 가닥으로 굳지 않게 한다
		var o := {}
		if p.up.fa00_inertia > 0:
			o = {"dmg": MSL.dmg * lerpf(INERTIA.lo, INERTIA.hi, k.mv), "sc": lerpf(1.1, 1.5, k.mv), "sp0": MSL.sp0 * lerpf(1.0, 1.6, k.mv)}
		_missile(g, p, p.x + sd * 7.0, p.y - 6.0, UP + sd * kick * [0.75, 1.0, 1.2][k.shot_n % 3], o)
		k.shot_n += 1

# ══ 보조: 정밀 빔 (저속 중)
## 예고선이 노릴 적: 위쪽 cone 안에서 가장 가까운 적 (skip 은 빼고)
func _snipe_target(g, p, skip = null):
	var best = null
	var bd := 1e9
	for e in g.foes:
		if e.dead or e.y < -4.0 or e.y > p.y - 8.0 or e == skip: continue
		var a: float = atan2(e.y - (p.y - 18.0), e.x - p.x)
		if absf(angle_difference(a, UP)) > SNIPE.cone: continue
		var d: float = Vector2(e.x - p.x, e.y - p.y).length()
		if d < bd:
			bd = d
			best = e
	return best

func _snipe_times(p) -> Array:
	if p.up.rapidlock > 0: return [RAPID.aim, SNIPE.fire, RAPID.cool]
	return [SNIPE.aim, SNIPE.fire, SNIPE.cool]

func _snipe_w(p) -> float:
	var w: float = SNIPE.w
	if p.up.sweep > 0: w += SWEEP.w
	if p.up.overcharge > 0: w += OVERC.w * p.kit.oc
	return w

func _update_snipe(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var on: bool = p.focus_in and p.firing
	var two: bool = p.up.rapidlock >= 2
	var tm: Array = _snipe_times(p)
	var o := Vector2(p.x, p.y - 18.0)
	for j in (2 if two else 1):
		var sn: Dictionary = k.sn if j == 0 else k.sn2
		match sn.st:
			"idle":
				if on and (j == 0 or k.sn.st != "idle"):
					sn.st = "aim"
					sn.t = 0.0
					if j == 0: sn.ang = UP
					else: sn.ang = k.sn.ang
			"aim":
				if not on:
					sn.st = "idle"
					if j == 0: k.oc = 0
					continue
				sn.t += dt
				var e = _snipe_target(g, p, k.sn.tgt if j == 1 and k.sn.tgt != null and _foe_count(g) > 1 else null)
				sn.tgt = e
				var want: float = UP
				if e: want = atan2(e.y - o.y, e.x - o.x)
				sn.ang = sn.ang + clamp(angle_difference(sn.ang, want), -SNIPE.track * dt, SNIPE.track * dt)
				if sn.t >= tm[0]:
					sn.st = "fire"
					sn.t = 0.0
					sn.pt = Vector2(e.x, e.y) if e else o + Vector2.from_angle(sn.ang) * 200.0
					if j == 0 and p.up.overcharge > 0: k.oc = min(OVERC.max, k.oc + 1)
					_snipe_start(g, p, sn)
			"fire":
				if not p.firing:
					sn.st = "idle"
					continue
				sn.t += dt
				var dps: float = SNIPE.dps * (RAPID.k2 if two else 1.0)
				if p.up.overcharge > 0: dps *= 1.0 + OVERC.k * max(0, k.oc - 1)
				_ray_burn(g, p, o, sn.ang, _snipe_w(p) / 2.0, dps, "sub", sn)
				if p.up.sweep > 0: _ray_clear(g, o, sn.ang, _snipe_w(p) / 2.0)
				if sn.t >= tm[1]:
					sn.st = "cool"
					sn.t = 0.0
			"cool":
				sn.t += dt
				if sn.t >= tm[2]:
					sn.st = "aim" if on else "idle"
					sn.t = 0.0
					if not on and j == 0: k.oc = 0
	if not two: k.sn2.st = "idle"

func _foe_count(g) -> int:
	var n := 0
	for e in g.foes:
		if not e.dead and e.y > -4.0: n += 1
	return n

## 빔이 나가는 순간: 섬광, 흔들림, 표지 소비 (표지만큼 이번 빔이 세다)
func _snipe_start(g, p, sn: Dictionary) -> void:
	var k: Dictionary = p.kit
	g.shake = max(g.shake, 0.05)
	sn.tagk = {}
	if p.up.tagging > 0:
		for e in _ray_foes(g, Vector2(p.x, p.y - 18.0), sn.ang, _snipe_w(p) / 2.0):
			var m = k.tags.get(e.id)
			if m != null:
				sn.tagk[e.id] = 1.0 + TAG.per * m.n
				k.tags.erase(e.id)
	# 호위 편대: 드론들도 같은 점을 향해 빔을 쏜다 (첫 줄에만)
	if k.wing_t > 0.0 and sn == k.sn:
		for i in 4:
			var q: Vector2 = _wing_pos(g, p, i)
			k.rays.append({"o": q, "ang": (sn.pt - q).angle(), "t": 0.0, "life": SNIPE.fire, "w": 3.0, "dps": WING.beam_dps, "src": "sub", "wing": i})

# ══ 빛줄기 판정 도구
## o 에서 ang 방향으로 뻗은 줄(반폭 half)에 걸린 적
func _ray_foes(g, o: Vector2, ang: float, half: float) -> Array:
	var out: Array = []
	var dir := Vector2.from_angle(ang)
	for e in g.foes:
		if e.dead: continue
		var rel := Vector2(e.x, e.y) - o
		if rel.dot(dir) < -e.r: continue
		if absf(rel.cross(dir)) < half + e.r: out.append(e)
	return out

## sn 을 주면 정밀 빔: 표지만큼 세지고, 잔열이면 맞은 적에 불을 붙인다
func _ray_burn(g, p, o: Vector2, ang: float, half: float, dps: float, src: String, sn = null) -> void:
	var k: Dictionary = p.kit
	for e in _ray_foes(g, o, ang, half):
		var mul := 1.0
		if sn != null:
			mul = sn.get("tagk", {}).get(e.id, 1.0)
			if p.up.afterburn > 0: k.burns[e.id] = {"e": e, "t": BURN.t}
		g.hurt(e, dps * mul * g.dt, p.idx, src)

func _ray_clear(g, o: Vector2, ang: float, half: float) -> void:
	var dir := Vector2.from_angle(ang)
	for b in g.bul:
		if b.dead: continue
		var rel := Vector2(b.x, b.y) - o
		if rel.dot(dir) > -4.0 and absf(rel.cross(dir)) < half + b.b.r: g.block_bullet(b)

# ══ 표지·화상·포격
func _tag(g, p, e, n: int) -> void:
	var k: Dictionary = p.kit
	var m: Dictionary = k.tags.get(e.id, {"n": 0, "t": 0.0, "e": e})
	m.n = min(TAG.max, m.n + n)
	m.t = TAG.keep
	k.tags[e.id] = m
	# 진화 소이 표지: 표지가 쌓이면 빔 없이도 불이 붙는다
	if p.up.get("evo_fa00", 0) > 0 and m.n >= EVO.need and not (k.burns.has(e.id) and not k.burns[e.id].get("evo", false)): k.burns[e.id] = {"e": e, "t": BURN.t, "evo": true}
	if p.up.tagging >= 2 and m.n >= TAG.max:
		k.tags.erase(e.id)
		k.strikes.append({"x": e.x, "y": e.y, "t": 0.0})
		g.add_fx("fa00p-blast", e.x, e.y, p.fx)
		g.shake = max(g.shake, 0.1)
		g.hurt(e, TAG.strike, p.idx, "main")
		if p.up.get("evo_fa00", 0) > 0:
			for f in g.foes:
				if f != e and not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < EVO.r + f.r:
					g.hurt(f, TAG.strike * EVO.k, p.idx, "main")
					if not k.burns.has(f.id): k.burns[f.id] = {"e": f, "t": BURN.t, "evo": true}

func _update_marks(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for i in k.tags.keys():
		var m: Dictionary = k.tags[i]
		m.t -= dt
		if m.t <= 0.0 or m.e.dead: k.tags.erase(i)
	for i in k.burns.keys():
		var b: Dictionary = k.burns[i]
		b.t -= dt
		if b.t <= 0.0 or b.e.dead: k.burns.erase(i)
		else: g.hurt(b.e, BURN.dps[max(0, p.up.afterburn - 1)] * dt, p.idx, "sub")
	for s in k.strikes: s.t += dt
	k.strikes = k.strikes.filter(func(s): return s.t < 0.3)

# ══ 매 갱신
func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	p.trail.clear()          # 기본 대시 잔상(푸른 그림자) 대신 아래 돌진 잔상을 그린다
	k.cab = max(0.0, k.cab - dt)
	k.accel_t = max(0.0, k.accel_t - dt)
	for gh in k.ghosts: gh.t += dt
	k.ghosts = k.ghosts.filter(func(gh): return gh.t < SANDE.life)
	_update_missiles(g, p, dt)
	# 관성 미사일: 이동 빠르기 (자리가 바뀐 만큼으로 재서 상대 기체도 같게 센다). 저속 이동은 절반이 안 된다
	var now := Vector2(p.x, p.y)
	k.mv = lerpf(k.mv, clampf(now.distance_to(k.at) / maxf(dt, 0.001) / stats.speed, 0.0, 1.0), minf(1.0, dt * INERTIA.ease))
	k.at = now
	_fire_main(g, p, dt)
	_update_snipe(g, p, dt)
	_update_marks(g, p, dt)
	_update_rays(g, p, dt)
	_update_burst(g, p, dt)
	_update_wing(g, p, dt)
	_update_escort(g, p, dt)

## 드론·호위기가 쏘는 짧은 빛줄기 (원점은 그 순간 자리)
func _update_rays(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for r in k.rays:
		r.t += dt
		if r.has("wing"): r.o = _wing_pos(g, p, r.wing)
		_ray_burn(g, p, r.o, r.ang, r.w / 2.0, r.dps, r.src)
		if r.get("clear", false): _ray_clear(g, r.o, r.ang, r.w / 2.0 + 2.0)
	k.rays = k.rays.filter(func(r): return r.t < r.life)

# ══ 버스트: 드론 편대
## 단계 경계(초). beam·storm 은 버스트 지속 배율을 받는다
func _bst_marks(p) -> Array:
	var bd: float = p.mods.bdur
	var a: float = DRONE.deploy
	var b: float = a + DRONE.lock
	var c2: float = b + DRONE.beam * bd
	var d: float = c2 + DRONE.reform
	var e: float = d + DRONE.storm * bd
	return [a, b, c2, d, e, e + DRONE.recall]

func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 520.0, 0.35)
	g.shake = 0.3
	k.cab = SANDE.flash * 0.6
	if p.up.wingmen > 0:
		k.wing_t = WING.t * p.mods.bdur
		for i in 4: g.add_fx("fa00p-hit", p.x + (-1 if i % 2 == 0 else 1) * 10.0, p.y, p.fx)
		return
	k.ret = RECYCLE.max if p.up.recycle > 0 else 0
	var dr: Array = []
	for i in DRONE.n:
		var sd: float = -1.0 if i < DRONE.n / 2 else 1.0
		dr.append({"x": p.x + sd * 6.0, "y": p.y - 4.0, "ang": UP + sd * 1.2, "sd": sd, "j": i % (DRONE.n / 2), "tgt": null,
			"from": Vector2(p.x + sd * 6.0, p.y - 4.0), "cd": 0.03 * i, "tr": []})
	k.bst = {"t": 0.0, "dr": dr, "rot": 0.0, "c": Vector2(p.x, p.y - 150.0), "main": null, "beamed": false}

## V자 자리 (꼭짓점이 위): 가운데 둘이 가장 높다
func _v_slot(p, d: Dictionary) -> Vector2:
	var j: int = 2 - d.j if d.sd < 0 else d.j
	return Vector2(clamp(p.x + d.sd * (16.0 + j * 22.0), 10.0, C.W - 10.0), max(24.0, p.y - 66.0 + j * 18.0))

## 표적 배정: 보스가 먼저, 그 다음 체력이 많은 적. 드론 i 는 표적 i % 수
func _assign(g, p, bs: Dictionary) -> void:
	var list: Array = g.foes.filter(func(e): return not e.dead and e.y > -4.0 and e.y < p.y)
	list.sort_custom(func(a, b): return (1 if a.boss else 0) > (1 if b.boss else 0) or ((a.boss == b.boss) and a.hp > b.hp))
	if list.size() > 3: list = list.slice(0, 3) if list[0].boss else list.slice(0, DRONE.n)
	for i in bs.dr.size():
		var d: Dictionary = bs.dr[i]
		if d.tgt != null and not d.tgt.dead: continue
		d.tgt = list[i % list.size()] if not list.is_empty() else null
	bs.main = list[0] if not list.is_empty() else null

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.bst.is_empty(): return
	var bs: Dictionary = k.bst
	var mk: Array = _bst_marks(p)
	bs.t += dt
	var t: float = bs.t
	if t >= mk[5]:
		for d in bs.dr: g.add_fx("fa00p-hit", d.x, d.y, p.fx)
		k.bst = {}
		k.ret = 0
		_start_escort(g, p)
		return
	if t < mk[2]: _assign(g, p, bs)
	for i in bs.dr.size():
		var d: Dictionary = bs.dr[i]
		var prev := Vector2(d.x, d.y)
		var pos := prev
		if t < mk[0]:
			# 전개: 발사관에서 바깥으로 크게 휘며 V자 자리로
			var u: float = ease(clamp((t - i * 0.03) / (mk[0] - 0.1), 0.0, 1.0), 0.35)
			var to: Vector2 = _v_slot(p, d)
			var ctrl: Vector2 = d.from + Vector2(d.sd * 46.0, -6.0)
			pos = d.from.lerp(ctrl, u).lerp(ctrl.lerp(to, u), u)
			d.ang = (pos - prev).angle() if pos.distance_to(prev) > 0.3 else d.ang
		elif t < mk[3]:
			# 조준·일제 사격: V자 자리에서 표적을 본다 (조준이 끝나면 각도를 고정)
			var slot: Vector2 = _v_slot(p, d)
			if t >= mk[2]:
				# 다시 짜기: 표적 둘레의 고리 자리로
				var u2: float = ease(clamp((t - mk[2]) / DRONE.reform, 0.0, 1.0), -1.8)
				pos = prev.lerp(_ring_slot(g, p, bs, i), u2 * 0.5 + 0.12)
				d.ang = (_ring_center(g, p, bs) - pos).angle()
			else:
				pos = prev.lerp(slot + Vector2(0, sin(g.time * 5.0 + i) * 1.5), min(1.0, dt * 14.0))
				if t < mk[1]:
					var want: float = UP if d.tgt == null else atan2(d.tgt.y - pos.y, d.tgt.x - pos.x)
					d.ang = d.ang + clamp(angle_difference(d.ang, want), -9.0 * dt, 9.0 * dt)
				else:
					if not bs.beamed:
						bs.beamed = true
						g.shake = max(g.shake, 0.25)
						for di in bs.dr.size():
							var d2: Dictionary = bs.dr[di]
							k.rays.append({"o": Vector2(d2.x, d2.y), "ang": d2.ang, "t": 0.0, "life": mk[2] - mk[1], "w": DRONE.beam_w,
								"dps": DRONE.beam_dps, "src": "burst", "clear": true, "drone": di})
					# 반동: 빔 반대로 조금 밀린다
					pos -= Vector2.from_angle(d.ang) * 3.0 * (1.0 - (t - mk[1]) / (mk[2] - mk[1]))
		elif t < mk[4]:
			# 미사일 폭풍: 고리가 돌며 접선 방향으로 미사일을 쏜다(곧 꺾여 표적으로)
			bs.rot += 2.2 * dt / DRONE.n
			pos = prev.lerp(_ring_slot(g, p, bs, i), min(1.0, dt * 16.0))
			var cc: Vector2 = _ring_center(g, p, bs)
			d.ang = (cc - pos).angle()
			d.cd -= dt
			if d.cd <= 0.0:
				d.cd += DRONE.msl_gap
				_missile(g, p, pos.x, pos.y, d.ang + PI * 0.5 * (1.0 if i % 2 == 0 else -1.0), {"dmg": DRONE.msl_dmg, "src": "burst", "sp0": 150.0, "turn0": 3.0,
					"turn_hot": 11.0, "ignite": 0.06, "life": 1.4})
		else:
			# 귀환: 기체로 돌아와 접힌다
			var u3: float = clamp((t - mk[4]) / DRONE.recall, 0.0, 1.0)
			pos = prev.lerp(Vector2(p.x + d.sd * 6.0, p.y - 4.0), min(1.0, dt * (6.0 + 20.0 * u3)))
			d.ang = (Vector2(p.x, p.y) - pos).angle() + PI
		d.x = pos.x; d.y = pos.y
		d.tr.push_front(pos)
		if d.tr.size() > 5: d.tr.pop_back()
		# 드론 몸에 닿은 탄은 지운다
		for b in g.bul:
			if not b.dead and Vector2(b.x - d.x, b.y - d.y).length() < DRONE.clear_r + b.b.r: g.block_bullet(b)
	# 일제 사격의 빛줄기는 드론을 따라 움직인다
	for r in k.rays:
		if r.has("drone") and r.drone < bs.dr.size(): r.o = Vector2(bs.dr[r.drone].x, bs.dr[r.drone].y)

func _ring_center(g, p, bs: Dictionary) -> Vector2:
	var m = bs.main
	if m != null and not m.dead: bs.c = bs.c.lerp(Vector2(m.x, m.y), min(1.0, g.dt * 8.0))
	elif bs.main != null: bs.main = null
	var c0: Vector2 = bs.c
	return Vector2(clamp(c0.x, 30.0, C.W - 30.0), clamp(c0.y, 40.0, p.y - 50.0))

func _ring_slot(g, p, bs: Dictionary, i: int) -> Vector2:
	var cc: Vector2 = _ring_center(g, p, bs)
	return cc + Vector2.from_angle(bs.rot * TAU + float(i) / DRONE.n * TAU) * DRONE.ring_r

# ══ 호위 편대 (버스트 변형)
func _wing_pos(g, p, i: int) -> Vector2:
	var sd: float = -1.0 if i % 2 == 0 else 1.0
	var row: int = i / 2
	return Vector2(p.x + sd * (18.0 + row * 14.0), p.y + 4.0 + row * 10.0 + sin(g.time * 4.0 + i) * 1.5)

func _update_wing(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.wing_t <= 0.0: return
	k.wing_t -= dt
	k.wing_cd -= dt
	if p.firing and k.wing_cd <= 0.0:
		k.wing_cd += WING.gap / 4.0 * p.mods.rate
		k.wing_i = (k.wing_i + 1) % 4
		var q: Vector2 = _wing_pos(g, p, k.wing_i)
		_missile(g, p, q.x, q.y - 4.0, UP + (-0.4 if k.wing_i % 2 == 0 else 0.4), {"src": "burst"})
	if k.wing_t <= 0.0:
		for i in 4:
			var q2: Vector2 = _wing_pos(g, p, i)
			g.add_fx("fa00p-hit", q2.x, q2.y, p.fx)
		_start_escort(g, p)

# ══ 잔류 드론 (버스트 강화)
func _start_escort(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.escort <= 0: return
	k.esc = []
	for i in p.up.escort: k.esc.append({"x": p.x, "y": p.y, "a": i * PI, "cd": 0.1 * i, "bcd": 0.0, "ang": UP})
	k.esc_t = ESCORT.t

func _update_escort(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.esc.is_empty(): return
	k.esc_t -= dt
	for d in k.esc:
		d.a += 2.0 * dt
		var to: Vector2 = Vector2(p.x, p.y - 6.0) + Vector2(cos(d.a) * 26.0, sin(d.a) * 14.0)
		var pos: Vector2 = Vector2(d.x, d.y).lerp(to, min(1.0, dt * 10.0))
		d.x = pos.x; d.y = pos.y
		var e = g.nearest(d.x, d.y, 400.0)
		d.ang = atan2(e.y - d.y, e.x - d.x) if e else UP
		d.cd -= dt
		d.bcd = max(0.0, d.bcd - dt)
		if p.firing and d.cd <= 0.0:
			d.cd += ESCORT.gap * p.mods.rate
			_missile(g, p, d.x, d.y, d.ang, {"src": "burst", "sp0": 160.0})
		if d.bcd <= 0.0:
			for b in g.bul:
				if not b.dead and Vector2(b.x - d.x, b.y - d.y).length() < b.b.r + 9.0:
					g.block_bullet(b)
					d.bcd = ESCORT.block
					break
	if k.esc_t > 0.0: return
	# 2단계: 끝나면 가까운 적에게 돌진해 터진다
	if p.up.escort >= 2:
		for d in k.esc:
			var e = g.nearest(d.x, d.y)
			g.add_shot({"x": d.x, "y": d.y, "ang": atan2(e.y - d.y, e.x - d.x) if e else UP, "sp": 340.0, "dmg": ESCORT.dive, "r": 8.0, "turn": 8.0,
				"range": 500.0, "life": 1.6, "big": true, "owner": p.idx, "src": "burst", "trail_len": 5, "seed": 0,
				"on_hit": func(s, _e): g.add_fx("fa00p-blast", s.x, s.y, p.fx), "draw": func(c, s): _draw_drone_shot(c, g, p, s)})
	k.esc = []

func _draw_drone_shot(c: CanvasItem, g, p, s: Dictionary) -> void:
	var tr: Array = s.get("trail", [])
	if tr.size() > 1: D.streak(c, tr[tr.size() - 1], Vector2(s.x, s.y), CYAN, 0.7, 2.0)
	var sh: Dictionary = p.fx["fa00p-drone"]
	D.fx_rot(c, sh, D.loop_frame(g, sh), s.ang, s.x, s.y, Color(1.3, 1.3, 1.3))

# ══ 대시: 잔상 돌진
## 도착점: 그 순간의 이동 빠르기에 비례한 거리 (평소 그대로, 저속이면 짧게, 가속 구역·빠르기가 오른 상태면 멀리)
func dash_target(_g, p, to: Vector2) -> Vector2:
	p.kit.brk = p.focus_in
	var sp: float = (p.def.stats.focus_speed if p.focus_in else p.def.stats.speed) * p.zone_sp   # focus_in 은 직전 갱신의 저속 여부
	var k: float = clampf(sp / DASH_SP.base, DASH_SP.lo, DASH_SP.hi)
	return p.dash_from + (to - p.dash_from).normalized() * C.DASH.dist * k if to != p.dash_from else to

## 양쪽 화면에서 불린다. 잔상은 진행도로 찍으므로 상대 화면에서도 같은 길에 남는다
func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.gk = 0.0
	k.gn = 0
	# 급제동: 저속 대시인지는 자기 기체에서만 안다 (dash_target). 상대에게는 kit_tell 로
	k.brake = p.local and k.brk and p.up.fa00_brake > 0
	if k.brake: g.kit_tell(p, ["brk"])
	_ghost(g, p, 0.0)
	g.add_fx("fa00p-glitch", p.dash_from.x, p.dash_from.y, p.fx)
	if p.local:
		k.cab = SANDE.flash
		k.bands = []
		for i in 6: k.bands.append([g.vrng.randf_range(0.0, C.H), g.vrng.randf_range(1.0, 5.0), g.vrng.randf_range(-6.0, 6.0), i % 2])

func dash_tick(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	while k.gk + SANDE.step <= kk:
		k.gk += SANDE.step
		_ghost(g, p, k.gk)
	# 가속 회로: 지나는 길의 탄을 지운다 (대시로 피한 탄으로 센다)
	if p.up.accel > 0:
		var q: Vector2 = g.dash_at(p, kk)
		for b in g.bul:
			if not b.dead and Vector2(b.x - q.x, b.y - q.y).length() < ACCEL.r + b.b.r:
				g.dash_dodge(p, b)
				g.block_bullet(b)

func on_dash_end(g, p) -> void:
	_ghost(g, p, 1.0)
	if p.up.accel >= 2: p.kit.accel_t = ACCEL.t
	if p.kit.brake: _brake(g, p)

## 상대가 알린 일: 저속으로 대시했다
func on_kit(_g, p, d: Array) -> void:
	if d[0] == "brk": p.kit.brake = true

## 급제동: 멈춘 자리에서 곧바로 정밀 빔
func _brake(g, p) -> void:
	var k: Dictionary = p.kit
	k.brake = false
	var o := Vector2(p.dash_to.x, p.dash_to.y - 18.0)
	var e = _snipe_target(g, p)
	k.rays.append({"o": o, "ang": atan2(e.y - o.y, e.x - o.x) if e else UP, "t": 0.0, "life": BRAKE.life, "w": BRAKE.w,
		"dps": BRAKE.dmg[p.up.fa00_brake - 1] / BRAKE.life, "src": "dash", "clear": false})
	g.shake = max(g.shake, 0.08)

func _ghost(g, p, kk: float) -> void:
	var k: Dictionary = p.kit
	var q: Vector2 = g.dash_at(p, kk)
	k.gn += 1
	k.ghosts.append({"x": q.x, "y": q.y, "t": 0.0, "fr": g.player_frame(p), "i": k.gn})
	# 잔상 사격: 잔상 몇 개마다 미사일 (대시에 붙은 공격이라 대시 중에도 나간다)
	if p.up.ghostfire > 0 and k.gn % GHOST.every == 0:
		_missile(g, p, q.x, q.y - 6.0, UP + (0.5 if k.gn % 2 == 0 else -0.5), {"dmg": GHOST.dmg, "src": "dash", "sp0": 180.0})

# ══ 그리기 (플레이어 스프라이트 바로 아래)
func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	_draw_ghosts(c, g, p)
	_draw_marks(c, g, p)
	_draw_snipe(c, g, p)
	for r in k.rays: _draw_ray(c, g, p, r.o, r.ang, r.w, 1.0 - r.t / r.life, r.has("drone"))
	_draw_burst(c, g, p)
	var sh: Dictionary = p.fx["fa00p-drone"]
	if k.wing_t > 0.0:
		var fade: float = clamp(k.wing_t / 0.3, 0.0, 1.0)
		for i in 4:
			var q: Vector2 = _wing_pos(g, p, i)
			D.fx_rot(c, sh, D.loop_frame(g, sh, i * 2), UP, q.x, q.y, Color(1, 1, 1, fade), 0.8)
	for d in k.esc:
		D.fx_rot(c, sh, D.loop_frame(g, sh, 3), d.ang, d.x, d.y, Color.WHITE, 0.8)
		if d.bcd <= 0.0: D.ring(c, Vector2(d.x, d.y), 8.0, CYAN, 0.35, g.time * 3.0, g.time * 3.0 + 4.0, 1.0)
	for s in k.strikes:
		var a: float = 1.0 - s.t / 0.3
		_draw_beam_col(c, g, Vector2(s.x, -8.0), PI / 2.0, 10.0 * a, s.y + 8.0, a)
	_draw_cab(c, g, p)

## 돌진 잔상: 진행도마다 찍힌 그림자가 초록 → 청록 → 파랑 → 보라 → 자홍으로 이어지고, 갓 생긴 것일수록 좌우로 색이 갈라진다.
## 잔상은 흰 실루엣에 색을 입혀 밝게 그리고(어두운 몸 색에 묻히지 않게), 원래 그림을 옅게 겹쳐 형태를 살린다
static var _white := {}
func _silhouette(g, sheet: Dictionary) -> Texture2D:
	if not _white.has(sheet.tex): _white[sheet.tex] = AS.whiten(sheet.tex)
	return _white[sheet.tex]

func _draw_ghosts(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if k.ghosts.is_empty() and p.dash_t <= 0.0: return
	var sheet: Dictionary = g.A.chars[p.look].sheet
	var wt: Texture2D = _silhouette(g, sheet)
	for gh in k.ghosts:
		var u: float = gh.t / SANDE.life
		var a: float = pow(1.0 - u, 1.5)
		var src: Rect2 = g.A.char_src(sheet, gh.fr)
		var col: Color = SANDE_HUES[gh.i % SANDE_HUES.size()]
		var dst: Rect2 = g.A.char_dst(sheet, gh.x, gh.y)
		var sp: float = 1.0 + 4.0 * u
		c.draw_texture_rect_region(wt, Rect2(dst.position + Vector2(-sp, 0), dst.size), src, D.tc(Color(GREEN, a * 0.22)))
		c.draw_texture_rect_region(wt, Rect2(dst.position + Vector2(sp, 0), dst.size), src, D.tc(Color(MAG, a * 0.22)))
		c.draw_texture_rect_region(wt, dst, src, D.tc(Color(col, a * 0.42)))
		c.draw_texture_rect_region(sheet.tex, dst, src, Color(1, 1, 1, a * 0.3))
		D.glow.append([wt, src, dst, Transform2D(0.0, D.off), D.tc(Color(col.r * a * 0.5, col.g * a * 0.5, col.b * a * 0.5))])
	# 대시 중인 몸: 좌우로 갈라진 색 그림자
	if p.dash_t > 0.0:
		var dst2: Rect2 = g.A.char_dst(sheet, p.x, p.y)
		var src2: Rect2 = g.A.char_src(sheet, g.player_frame(p))
		c.draw_texture_rect_region(wt, Rect2(dst2.position + Vector2(-2, 0), dst2.size), src2, D.tc(Color(GREEN, 0.5)))
		c.draw_texture_rect_region(wt, Rect2(dst2.position + Vector2(2, 0), dst2.size), src2, D.tc(Color(MAG, 0.5)))

## 화면 색수차 섬광 (내 기체가 대시할 때만, 설정의 번쩍임이 꺼져 있으면 띠만 옅게)
func _draw_cab(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if k.cab <= 0.0 or not p.local: return
	var a: float = k.cab / SANDE.flash
	var strong: bool = true
	var app = g.app
	if app != null and app.get("save") != null: strong = app.save.d.display.flash
	var w: float = C.W
	var h: float = C.H
	if strong:
		c.draw_rect(Rect2(0, 0, w, h), D.tc(Color(GREEN, 0.05 * a)))
		c.draw_rect(Rect2(0, 0, 3.0 + 4.0 * a, h), D.tc(Color(GREEN, 0.22 * a)))
		c.draw_rect(Rect2(w - 3.0 - 4.0 * a, 0, 3.0 + 4.0 * a, h), D.tc(Color(MAG, 0.22 * a)))
	for bd in k.bands:
		c.draw_rect(Rect2(bd[2] * a, bd[0], w, bd[1]), D.tc(Color(GREEN if bd[3] == 0 else MAG, (0.16 if strong else 0.07) * a)))

## 표지(작은 눈금)와 화상(튀는 불티)
func _draw_marks(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	for i in k.tags:
		var m: Dictionary = k.tags[i]
		var e = m.e
		var r: float = e.r + 5.0
		for j in m.n:
			var a: float = -PI / 2.0 + (j - (TAG.max - 1) / 2.0) * 0.32
			var q: Vector2 = Vector2(e.x, e.y) + Vector2.from_angle(a) * r
			D.dot(c, Rect2(roundf(q.x), roundf(q.y), 1, 1), CYAN if m.n < TAG.max - 1 else Color.WHITE, 0.4)
	for i in k.burns:
		var b: Dictionary = k.burns[i]
		if int(g.time * 20.0 + i) % 3 == 0:
			var e2 = b.e
			D.dot(c, Rect2(roundf(e2.x + sin(g.time * 13.0 + i) * e2.r), roundf(e2.y - e2.r * 0.5 + cos(g.time * 9.0 + i) * 3.0), 1, 1), ICE, 0.5)

## 정밀 빔: 예고선(붉은 실선이 뻗어 나가 고정되면 하얗게 번쩍) → 빔
func _draw_snipe(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var tm: Array = _snipe_times(p)
	var o := Vector2(p.x, p.y - 18.0)
	for j in 2:
		var sn: Dictionary = k.sn if j == 0 else k.sn2
		if sn.st == "aim":
			var u: float = sn.t / tm[0]
			var ln: float = SNIPE.len * ease(min(1.0, sn.t / 0.12), 0.4)
			var end: Vector2 = o + Vector2.from_angle(sn.ang) * ln
			var snap: bool = u > 0.8
			var col: Color = Color.WHITE if snap else WARN
			var fl: float = 0.55 + 0.25 * sin(g.time * 40.0)
			c.draw_line(o, end, D.tc(Color(col, 0.16 if not snap else 0.3)), 3.0)
			c.draw_line(o, end, D.tc(Color(col, fl if not snap else 0.95)), 1.0 if not snap else 1.5)
			var go: Vector2 = o + D.off
			var ge: Vector2 = end + D.off
			var gc := Color(col.r * 0.3, col.g * 0.3, col.b * 0.3)
			D.glow.append(func(c2: CanvasItem):
				c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				c2.draw_line(go, ge, gc, 4.0))
			# 조준 표시: 네 귀퉁이가 조여 든다
			if sn.tgt != null and not sn.tgt.dead:
				var hh: float = lerp(13.0, 6.0, min(1.0, u * 1.4)) + sn.tgt.r * 0.4
				_brackets(c, Vector2(sn.tgt.x, sn.tgt.y), hh, Color.WHITE if snap else WARN, 0.9)
			# 포구에 모이는 빛
			var mz: Dictionary = p.fx["fa00p-muzzle"]
			D.fx_rot(c, mz, D.loop_frame(g, mz), sn.ang, o.x, o.y, Color(1, 1, 1, 0.3 + 0.6 * u), 0.3 + 0.5 * u)
		elif sn.st == "fire":
			var w: float = _snipe_w(p) * (1.0 if sn.t < tm[1] - 0.06 else (tm[1] - sn.t) / 0.06 + 0.2)
			_draw_beam_col(c, g, o, sn.ang, w * 2.0, SNIPE.len, 1.0)
			var mz2: Dictionary = p.fx["fa00p-muzzle"]
			D.fx_rot(c, mz2, D.loop_frame(g, mz2), sn.ang, o.x, o.y, Color.WHITE, 1.0 + 0.15 * k.oc)

func _brackets(c: CanvasItem, q: Vector2, h: float, col: Color, a: float) -> void:
	var arm: float = 3.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var cp := q + Vector2(sx * h, sy * h)
			c.draw_line(cp, cp - Vector2(sx * arm, 0), D.tc(Color(col, a)), 1.0)
			c.draw_line(cp, cp - Vector2(0, sy * arm), D.tc(Color(col, a)), 1.0)

## 빔 기둥: o 에서 ang(화면 각도) 쪽으로 길이 ln, 폭 w. 빛결이 흐르는 띠(D.beam). 포구 섬광은 따로 그린다
func _draw_beam_col(c: CanvasItem, g, o: Vector2, ang: float, w: float, ln: float, a: float) -> void:
	if not D.tint.is_empty():
		# 엘리트 스킨: 가는 빛줄기 두 줄 (두 줄의 바깥 폭은 원래와 같다)
		var off := Vector2.from_angle(ang).orthogonal() * w * 0.29
		for sd in [-1.0, 1.0]: D.beam(c, g, o + off * sd, ang, ln, w * 0.42, Color(0.2, 0.86, 1.0), a, false)
		return
	D.beam(c, g, o, ang, ln, w, Color(0.2, 0.86, 1.0), a, false)

## 드론·호위기 빛줄기 (드론 일제 사격이면 포구 섬광도)
func _draw_ray(c: CanvasItem, g, p, o: Vector2, ang: float, w: float, a: float, muzzle: bool) -> void:
	var ww: float = w * 2.0 * (1.0 if a > 0.25 else a / 0.25)
	_draw_beam_col(c, g, o, ang, ww, SNIPE.len, 1.0)
	if muzzle:
		var mz: Dictionary = p.fx["fa00p-muzzle"]
		D.fx_rot(c, mz, D.loop_frame(g, mz), ang, o.x, o.y, Color.WHITE, 0.9)

## 드론 편대: 조준선·조준 표시·고리 궤도·드론
func _draw_burst(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	if k.bst.is_empty(): return
	var bs: Dictionary = k.bst
	var mk: Array = _bst_marks(p)
	var t: float = bs.t
	var sh: Dictionary = p.fx["fa00p-drone"]
	# 조준: 드론마다 표적까지 붉은 점선, 표적에는 조여 드는 꺾쇠 (같은 표적은 한 번만)
	if t >= mk[0] and t < mk[1]:
		var u: float = (t - mk[0]) / (mk[1] - mk[0])
		var snap: bool = u > 0.82
		var seen := {}
		for d in bs.dr:
			var q := Vector2(d.x, d.y)
			var end: Vector2 = q + Vector2.from_angle(d.ang) * (SNIPE.len * ease(min(1.0, u * 4.0), 0.4))
			var col: Color = Color.WHITE if snap else WARN
			c.draw_dashed_line(q, end, D.tc(Color(col, 0.75 if snap else 0.5 + 0.3 * sin(g.time * 30.0 + d.j))), 1.0, 4.0)
			if d.tgt != null and not d.tgt.dead and not seen.has(d.tgt.id):
				seen[d.tgt.id] = true
				var lk: Dictionary = p.fx["efx-scifi-lockon-cyan" if not snap else "efx-scifi-lockon"]
				D.fx_frame(c, lk, int(u * (lk.n - 1)), d.tgt.x, d.tgt.y, 1.0 + d.tgt.r / 30.0, Color(1, 1, 1, 0.9))
	# 고리 궤도: 표적 둘레의 얇은 원과 도는 눈금 (미사일 폭풍 동안)
	if t >= mk[2] and t < mk[4]:
		var cc: Vector2 = _ring_center(g, p, bs)
		var a2: float = clamp((t - mk[2]) / DRONE.reform, 0.0, 1.0) * clamp((mk[4] - t) / 0.2, 0.0, 1.0)
		D.ring(c, cc, DRONE.ring_r, CYAN, 0.25 * a2, 0.0, TAU, 1.0)
		var r0: float = bs.rot * TAU
		for i in 3: D.ring(c, cc, DRONE.ring_r - 6.0, ICE, 0.45 * a2, -r0 * 2.0 + i * TAU / 3.0, -r0 * 2.0 + i * TAU / 3.0 + 0.7, 1.0)
	# 드론: 꼬리 빛줄 + 몸
	var fade: float = clamp((mk[5] - t) / 0.12, 0.0, 1.0)
	for d in bs.dr:
		if d.tr.size() > 2: D.streak(c, d.tr[d.tr.size() - 1], Vector2(d.x, d.y), CYAN, 0.5 * fade, 1.5)
		D.fx_rot(c, sh, D.loop_frame(g, sh, d.j * 2), d.ang, d.x, d.y, Color(1, 1, 1, fade), 1.2)
