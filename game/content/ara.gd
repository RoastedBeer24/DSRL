# 아라 — 해태 수호 소녀. 홍란의 장터를 지키던 고지식한 문지기 (GDD 3.6). 해금 캐릭터. 전투 수치는 초안·임시다.
# 앞을 막는 방패와 돌진이 같은 '배'에 탄을 삼킨다. 배가 차면 방패가 닫히고 돌진도 더 삼키지 못한다.
# 저속 중에는 방패를 내리고, 삼킨 탄을 화염탄으로 한 발씩 토해 배를 비운다. 토한 뒤에는 잠깐 있다가 방패가 다시 선다.
# 버스트는 화면의 탄을 모두 삼켰다가 삼킨 만큼 센 불길로 토해 낸다 (배도 함께 빈다).
# 코옵: 배의 칸 수와 토하기는 자기 기체에서 정하고 상대에게 알린다 (on_kit). 저절로 회복되지 않아 따로 세면 어긋난 채 남기 때문이다.
# 이펙트: fx/dsrl/ara-orb.js (pixelfx → assets/fx/). 방패와 불길은 코드로 그린다.
extends RefCounted

const D = preload("res://game/run/draw.gd")
const UP := -PI / 2.0
const JADE := Color("7ee8c8")
const FIRE := Color("ff7a3a")

var id := "ara"
var name := "아라"
var title := "해태 수호 소녀"
var asset := "ara"
var color := Color("7ee8c8")
var unlock := true          # 차원석으로 해금
# 대시: 돌진 (run.gd 의 대시 방식 틀). 삼키기는 dash_tick
var dash := {"kind": "charge"}
# 배: 방패와 돌진이 함께 채우는 칸 수
const BELLY := 4
# 토하기: 저속 중 gap 초마다 한 발(피해 dmg). 토하고 나면 shut 초 동안 방패도 서지 않고 돌진도 삼키지 못한다
# (이 시간이 없으면 토하자마자 돌진으로 다시 채워 끝없이 지운다. 임시값)
const SPIT := {"gap": 0.25, "dmg": 16.0, "shut": 2.5}
# 방패: 반폭 hw, 정면에서 half 라디안 안쪽으로 날아오는 탄만 막는다 (임시값)
const SHIELD := {"hw": 15.0, "half": PI / 3.0}
# 돌진 삼키기: 기체에서 탄 반지름 + GULP_R 안의 탄
const GULP_R := 10.0
# 불꽃 구슬 한 알의 피해 (한 번에 2·3·4알일 때). 알이 늘면 한 알은 조금 약해진다 (임시값, scripts/balance-sim.gd 의 dps 로 맞춘다)
const ORB := [4.6, 3.6, 3.1]
const ORB_GAP := 0.15
# 강화 수치 (임시값)
const JUDGE := {"recent": 2.0, "turn": 5.0, "k": 0.3}
const PILLAR := {"r": 12.0, "t": 0.6, "dps": 40.0, "mul": 0.7}   # mul: 불기둥을 세우는 화염탄의 피해 배율
const BELL := {"every": 5, "dmg": 10.0, "r": 30.0}
const CLOUD := {"r": 18.0, "shut": 3.5}
const GATE := {"dy": 28.0, "hw": 28.0, "hp": 8, "t": 3.0, "cd": 6.0}
const STORE := {"cap": [6, 8], "aura_at": 4, "aura_r": 10.0, "aura_dps": 30.0}
const KARMA := {"delay": 0.5, "dmg": 6.0, "max": 80}
const FORM := {"t": 4.0, "r": 26.0, "k": 1.4}
const CURVE := {"max": 0.52, "rate": 1.05, "n": 12, "dmg": 8.0}
const LONG := {"r": 18.0, "over": 2, "late": 0.5, "late_r": 14.0}   # over: 배가 차도 더 삼켜 바로 내뿜는 수
const TOLL := {"every": 6, "n": 8, "dmg": 9.0}
# ── 상점 카드 (extras)
# 통째 토하기: 배에 든 것을 한 덩이로 토한다. 피해 = 화염탄 × 칸 수 × (가득하면 full, 아니면 k). 방패가 다시 서는 때는 한 발씩 토할 때와 같다
const LUMP := {"full": 1.6, "k": 0.75}
# 입가심: 토한 뒤 방패가 다시 설 때까지 구슬 피해 +k(단계별)
const RINSE := [0.25, 0.4]
# 진화 '업화 기둥'(불기둥 + 불씨 곳간): 불기둥이 t 초 타고 반지름 r 로 커진다. 사라질 때 터져 반지름 blast_r 안의 탄을 지우고 적에게 dmg (임시값)
const HELLFIRE := {"t": 1.0, "r": 16.0, "blast_r": 26.0, "dmg": 15.0}
var stats := {"speed": 148.0, "focus_speed": 68.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"문 앞은 지켰어. 법도대로, 통행세는 안 받아.\"", "lose": "\"문지기가 문을 비우다니. ……다시 선다.\""}
var info := {
	"world": "도깨비 달밤 장터의 하늘",
	"intro": "원래 저승의 파수꾼이었다가, 홍란의 초대로 도깨비 달밤 장터의 문을 지키게 된 해태. 경계심이 강하고 정의로우며, 화가 나면 불같다. 목욕하고 불가에서 몸을 데우는 시간을 가장 좋아한다. 장터 손님들이 하나둘 사라지자, 문을 잠시 맡기고 그렇게 만든 것을 찾아 균열의 하늘로 나섰다.",
	"trait": "앞을 막는 방패가 서 있다. 막은 탄은 배에 차고, 가득 차면 더 막지 못한다. 저속으로 방패를 내리고 토해 내면 화염이 되어 돌아간다. 막을 때와 비울 때를 고른다.",
	"skills": [
		["기본 공격", "불꽃 구슬. 쉬지 않고 날아가 적을 따라간다."],
		["보조", "해태 방패. 정면에서 오는 투사체를 삼켜 배에 담는다(%d칸). 가득 차면 방패가 닫힌다. 저속 중에는 방패를 내리고 삼킨 탄을 화염탄으로 한 발씩 토한다. 토한 뒤 %.1f초 동안은 방패가 서지 않고 돌진으로도 못 삼킨다. 광선은 못 막는다." % [BELLY, SPIT.shut]],
		["버스트", "삼킴. 화면의 탄을 모두 삼켰다가, 삼킨 만큼 센 불길을 위로 토해 낸다. 배도 함께 빈다."],
		["대시", "돌진. 지나가며 닿은 적 탄을 배가 찰 때까지 삼킨다. 배가 가득하거나 막 토한 뒤에는 삼키지 않고 지나간다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "judge", "branch": "기본 · 변형", "cat": "atk", "name": "시비 가리기", "max": 1,
			"desc": func(_lv): return "불꽃 구슬이 방금 탄을 쏜 적을 먼저 노려(화면 어디든) 피해 +30%."},
		{"id": "ember_pillar", "branch": "기본 · 변형", "cat": "atk", "name": "불기둥", "max": 1,
			"desc": func(_lv): return "토해 낸 화염탄이 맞은 자리에 불기둥이 솟아 적을 태우고 탄을 지운다. 화염탄 피해는 조금 준다."},
		{"id": "bell_orb", "branch": "기본", "cat": "atk", "name": "방울 구슬", "max": 2,
			"desc": func(lv): return "다섯 번 쏠 때마다 방울 구슬(피해 %d)이 함께 나가 가는 길의 탄을 지운다." % BELL.dmg + (" 맞으면 방울 소리가 퍼져 둘레 탄을 지운다." if lv >= 2 else "")},
		{"id": "cloud_shield", "branch": "보조 · 변형", "cat": "def", "name": "구름 방패", "max": 1, "excl": ["gate", "ara_lump"],
			"desc": func(_lv): return "방패가 앞만이 아니라 몸 둘레를 둥글게 감싼다. 토한 뒤 다시 서는 데 %.1f초 걸린다." % CLOUD.shut},
		{"id": "gate", "branch": "보조 · 변형", "cat": "util", "name": "문 닫기", "max": 1, "excl": ["cloud_shield", "ara_lump"],
			"desc": func(_lv): return "저속을 시작하면 앞에 넓은 문을 %d초 세워, 토하는 동안 탄 %d발을 막아 준다(%d초마다)." % [GATE.t, GATE.hp, GATE.cd]},
		{"id": "ember_store", "branch": "보조", "cat": "atk", "name": "불씨 곳간", "max": 2,
			"desc": func(lv): return "배가 %d칸이 된다. %d칸 이상 차면 몸에 불이 둘러 닿는 적을 태운다." % [STORE.cap[lv - 1], STORE.aura_at] + (" 가득하면 구슬이 한 알 더." if lv >= 2 else "")},
		{"id": "karma", "branch": "버스트 · 변형", "cat": "atk", "name": "인과응보", "max": 1, "excl": ["haetae_form", "curve_breath"],
			"desc": func(_lv): return "삼킨 탄을 불길 대신 불꽃 구슬로 바꿔 그 탄을 쏜 적에게 되돌려 보낸다."},
		{"id": "haetae_form", "branch": "버스트 · 변형", "cat": "def", "name": "해태 현신", "max": 1, "excl": ["karma", "curve_breath"],
			"desc": func(_lv): return "삼킴 대신 4초 동안 해태가 되어 배가 차도 둘레의 탄을 모두 막고, 구슬이 두 배로 나가며 더 세진다."},
		{"id": "curve_breath", "branch": "버스트", "cat": "atk", "name": "휘어지는 불길", "max": 2, "excl": ["karma", "haetae_form"],
			"desc": func(lv): return "토해 내는 불길이 적이 많은 쪽으로 휘어 따라간다." + (" 끝나면 화염탄 %d발을 부채꼴로 쏟는다." % CURVE.n if lv >= 2 else "")},
		{"id": "hold_gulp", "branch": "대시 · 변형", "cat": "atk", "name": "한입 토하기", "max": 1,
			"desc": func(_lv): return "돌진으로 삼킨 탄을 배에 담지 않고, 돌진이 끝나면 바로 화염탄으로 내뿜는다(배의 칸 수까지)."},
		{"id": "long_gulp", "branch": "대시", "cat": "atk", "name": "끈질긴 삼킴", "max": 2,
			"desc": func(lv): return "돌진하며 더 넓게 삼킨다. 배가 차도 %d발은 더 삼켜 바로 내뿜는다." % LONG.over + (" 끝난 뒤 %.1f초 더 둘레 탄을 삼킨다." % LONG.late if lv >= 2 else "")},
		{"id": "toll", "branch": "특성", "cat": "atk", "name": "통행세", "max": 1,
			"desc": func(_lv): return "방패·돌진으로 삼킨 탄 %d발마다 금빛 불꽃 구슬 %d발을 일제히 쏜다." % [TOLL.every, TOLL.n]},
		# 진화: 불기둥과 불씨 곳간을 모두 최대로 모으면 나온다
		{"id": "evo_ara", "branch": "진화", "cat": "atk", "name": "업화 기둥", "max": 1, "evo": ["ember_pillar", "ember_store"],
			"desc": func(_lv): return "불기둥이 더 크고 %.1f초 동안 탄다. 꺼질 때 터져 둘레 탄을 지우고 적에게 %d." % [HELLFIRE.t, HELLFIRE.dmg]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "ara_lump", "branch": "보조 · 변형", "cat": "atk", "name": "통째 토하기", "max": 1, "excl": ["cloud_shield", "gate"],
			"desc": func(_lv): return "토할 때 배에 든 것을 한 덩이로 뱉는다. 배가 가득하면 화염탄을 모두 합친 것의 %.1f배, 덜 차면 %.2f배." % [LUMP.full, LUMP.k]},
		{"id": "ara_rinse", "branch": "기본", "cat": "atk", "name": "입가심", "max": 2,
			"desc": func(lv): return "토한 뒤 방패가 다시 설 때까지 불꽃 구슬의 피해 +%d%%." % roundi(RINSE[lv - 1] * 100.0)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "n": 0, "belly": 0, "shut": 0.0, "spit_cd": 0.0, "flash": 0.0,
		"gulp": [], "breath": 0.0, "breath_len": 0.0, "power": 0, "puff_cd": 0.0, "eat": 0, "over": 0, "spew": 0.0,
		"volley": 0, "pillars": [], "gate": {}, "gate_cd": 0.0, "was_focus": false, "karma": [], "karma_t": 0.0,
		"form": 0.0, "tilt": 0.0, "late": 0.0, "toll": 0, "seen": {}}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_orb = func(c, s):
		# 나란히 나가는 구슬이 겹쳐 보이지 않게 하나 걸러 조금 뒤에 그린다 (판정은 그대로)
		var bk: Vector2 = Vector2.from_angle(s.ang) * (-7.0 if s.seed % 2 == 1 else 0.0) * minf(s.t * 6.0, 1.0)
		D.fx_rot(c, fxs["ara-orb"], D.loop_frame(g, fxs["ara-orb"], s.seed), s.ang, s.x + bk.x, s.y + bk.y, s.get("mod", Color.WHITE), 0.86 * s.get("sc", 1.0))
	k.draw_bell = func(c, s):
		var q := Vector2(roundf(s.x), roundf(s.y))
		D.dot(c, Rect2(q.x - 2.0, q.y - 2.0, 5, 4), Color("ffd060"), 1.0)
		D.dot(c, Rect2(q.x - 1.0, q.y - 3.0, 3, 1), Color("ffe8a0"), 1.0)
		D.dot(c, Rect2(q.x, q.y + 2.0, 1, 1), Color("a06010"), 1.0)
	k.orb_hit = func(s, e):
		if s.get("sc", 1.0) > 1.0 and g.fx.size() < 60: g.add_fx("hit", s.x, s.y, p.fx)
		# 시비 가리기: 노린 적(방금 쏜 적)에게 더 세게
		if s.has("lock") and s.lock == e.id and s.get("judge", false): s.dmg *= 1.0 + JUDGE.k
		# 불기둥: 화염탄 한 발에 하나
		if s.has("pillar") and not s.pillar.used:
			s.pillar.used = true
			var hf: bool = p.up.get("evo_ara", 0) > 0
			k.pillars.append({"x": e.x, "y": e.y, "t": HELLFIRE.t if hf else PILLAR.t, "life": HELLFIRE.t if hf else PILLAR.t, "r": HELLFIRE.r if hf else PILLAR.r})
	k.bell_hit = func(s, _e):
		if p.up.bell_orb >= 2:
			for b in g.bul:
				if not b.dead and Vector2(b.x - s.x, b.y - s.y).length() < BELL.r + b.b.r: g.block_bullet(b)
			k.bells_ring = {"x": s.x, "y": s.y, "t": 0.3}

## 배의 칸 수
func _cap(p) -> int:
	return STORE.cap[p.up.ember_store - 1] if p.up.ember_store > 0 else BELLY

func _orb(g, p, x: float, y: float, ang: float, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": x, "y": y, "ang": ang, "sp": 400.0, "dmg": 4.0, "r": 4.0, "turn": 3.6, "range": 320.0,
		"seed": k.n % 6, "owner": p.idx, "src": "main", "draw": k.draw_orb, "on_hit": k.orb_hit}
	s.merge(o, true)
	return s

## 시비 가리기: 최근에 탄을 쏜 적 가운데 가장 가까운 적
func _culprit(g, x: float, y: float):
	var best = null
	var bd := 1e9
	for e in g.foes:
		if e.dead or e.y < -4.0 or g.time - e.shot_t > JUDGE.recent: continue
		var d: float = Vector2(e.x - x, e.y - y).length()
		if d < bd: bd = d; best = e
	return best

func _shut(p) -> float:
	return CLOUD.shut if p.up.cloud_shield > 0 else SPIT.shut

## 삼킨 탄 하나를 배에 담는다. 세는 것은 자기 기체 쪽이다.
## 호스트가 게스트의 방패로 먼저 지운 탄은 게스트 화면에서 닿기 전에 사라지므로, 탄 번호를 알려 빠짐없이 세게 한다
func _fill(g, p, id: int) -> void:
	var k: Dictionary = p.kit
	if not p.local:
		if g.auth:
			k.belly = mini(k.belly + 1, _cap(p))   # 답이 올 때까지의 어림. 곧 게스트가 센 값("b")으로 바뀐다
			g.kit_tell(p, ["e", id])
		return
	if g.mode == "guest":
		if k.seen.size() > 60: k.seen.clear()
		k.seen[id] = true
	_count(g, p)

func _count(g, p) -> void:
	var k: Dictionary = p.kit
	var was: int = k.belly
	k.belly = mini(k.belly + 1, _cap(p))
	g.kit_tell(p, ["b", k.belly])
	if k.belly != was and k.belly >= _cap(p): g.sfx("tick", 0.1, 0.9)
	_took(g, p)

## 통행세를 센다
func _took(g, p) -> void:
	if p.up.toll <= 0 or not p.local: return
	var k: Dictionary = p.kit
	k.toll += 1
	if k.toll < TOLL.every: return
	k.toll = 0
	g.kit_tell(p, ["t"])
	_toll(g, p)

func _toll(g, p) -> void:
	for i in TOLL.n:
		var o: float = (i - (TOLL.n - 1) / 2.0) / ((TOLL.n - 1) / 2.0)
		g.add_shot(_orb(g, p, p.x, p.y - 12.0, UP + o * 0.9, {"dmg": TOLL.dmg, "turn": 5.0, "range": 480.0, "clear": 5.0,
			"sc": 1.3, "r": 5.0, "mod": Color(1.3, 1.15, 0.5), "src": "sub"}))

## 방패로 막은 탄 하나
func _block(g, p, b) -> void:
	g.block_bullet(b)
	p.kit.flash = 0.12
	_fill(g, p, b.id)

## 화염탄 n 발을 부채꼴로 내뿜는다 (한 발이면 곧게)
func _flames(g, p, n: int, fan: float, src: String) -> void:
	p.kit.spew = 0.25
	for i in n:
		var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
		var s := _orb(g, p, p.x + o * 6.0, p.y - 12.0, UP + o * fan, {"dmg": SPIT.dmg, "sc": 2.0, "r": 7.0, "sp": 360.0, "turn": 6.0, "range": 480.0, "src": src})
		if p.up.ember_pillar > 0:
			s.dmg *= PILLAR.mul
			s.pillar = {"used": false}
		g.add_shot(s)

## 토하기 한 발
func _spit(g, p) -> void:
	var k: Dictionary = p.kit
	k.shut = _shut(p)
	_flames(g, p, 1, 0.0, "sub")

## 불덩이: 배에 든 n 칸을 한 덩이로 토한다. 한 발씩 토하는 데 걸렸을 시간만큼 방패가 늦게 선다
func _lump(g, p, n: int) -> void:
	var k: Dictionary = p.kit
	k.belly = 0
	k.shut = _shut(p) + SPIT.gap * (n - 1)
	k.spew = 0.25
	var s := _orb(g, p, p.x, p.y - 14.0, UP, {"dmg": SPIT.dmg * n * (LUMP.full if n >= _cap(p) else LUMP.k), "sc": 2.0 + 0.35 * n, "r": 7.0 + n, "sp": 320.0,
		"turn": 6.0, "range": 480.0, "src": "sub"})
	if p.up.ember_pillar > 0:
		s.dmg *= PILLAR.mul
		s.pillar = {"used": false}
	g.add_shot(s)

## 상대 화면의 아라: 배의 칸 수·토하기·내뿜기·통행세를 알려 온 대로 따라 한다
func on_kit(g, p, d: Array) -> void:
	match d[0]:
		"b": p.kit.belly = int(d[1])
		"e":   # 호스트가 내 방패로 지운 탄. 이미 센 것이면 센 값만 다시 알린다
			if p.kit.seen.erase(int(d[1])): g.kit_tell(p, ["b", p.kit.belly])
			else: _count(g, p)
		"s":
			p.kit.belly = int(d[1])
			_spit(g, p)
		"l": _lump(g, p, int(d[1]))
		"f":
			if p.up.hold_gulp > 0: p.kit.shut = _shut(p)
			_flames(g, p, int(d[1]), 0.7, "dash")
		"t": _toll(g, p)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.flash = max(0.0, k.flash - dt)
	k.spew = max(0.0, k.spew - dt)
	k.form = max(0.0, k.form - dt)
	k.gate_cd -= dt
	# 기본 공격: 불꽃 구슬
	k.fire_cd -= dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += ORB_GAP * p.mods.rate
		k.volley += 1
		var n: int = 2
		if p.up.ember_store >= 2 and k.belly >= _cap(p): n += 1
		if k.form > 0.0: n *= 2
		var mul: float = FORM.k if k.form > 0.0 else 1.0
		var rinse: bool = p.up.ara_rinse > 0 and k.shut > 0.0
		if rinse: mul *= 1.0 + RINSE[p.up.ara_rinse - 1]
		var tgt = _culprit(g, p.x, p.y) if p.up.judge > 0 else null
		for i in n:
			var o: float = i - (n - 1) / 2.0
			var s := _orb(g, p, p.x + o * 7.0, p.y - 14.0, UP + o * (0.05 if p.focus_in else 0.16), {"dmg": (ORB[0] if k.form > 0.0 else ORB[mini(n, 4) - 2]) * mul})
			if tgt:
				s.lock = tgt.id; s.turn = JUDGE.turn; s.range = 999.0; s.judge = true
			if rinse: s.mod = Color(1.35, 1.1, 0.8)
			g.add_shot(s)
		if p.up.bell_orb > 0 and k.volley % BELL.every == 0:
			k.n += 1
			g.add_shot({"x": p.x, "y": p.y - 16.0, "ang": UP, "sp": 340.0, "dmg": BELL.dmg, "r": 5.0, "turn": 4.0, "range": 400.0,
				"clear": 6.0, "owner": p.idx, "src": "main", "draw": k.draw_bell, "on_hit": k.bell_hit})
	_update_guard(g, p, dt)
	_update_extras(g, p, dt)
	# 버스트: 삼킨 탄의 불꽃이 아라에게 빨려 든다(그림만)
	for q in k.gulp:
		q.t += dt
		var a: float = clamp(q.t / q.dur, 0.0, 1.0)
		q.x = lerp(q.x0, p.x, a * a)
		q.y = lerp(q.y0, p.y - 8.0, a * a)
	k.gulp = k.gulp.filter(func(q): return q.t < q.dur)
	# 버스트: 토해 내는 불길. 아라 위쪽 기둥(휘어지는 불길이면 기운 띠) 안의 탄을 지우고 적을 태운다
	if k.breath > 0.0:
		k.breath -= dt
		var on: bool = k.breath < k.breath_len
		if on:
			if p.up.curve_breath > 0:
				var want := 0.0
				var cnt := 0.0
				for e in g.foes:
					if e.dead or e.y > p.y: continue
					want += clamp(atan2(e.x - p.x, p.y - e.y), -CURVE.max, CURVE.max)
					cnt += 1.0
				if cnt > 0.0: want /= cnt
				k.tilt = move_toward(k.tilt, want, CURVE.rate * dt)
			var w: float = 22.0
			var dps: float = 300.0 + 8.0 * min(k.power, 60)
			var dir := Vector2(sin(k.tilt), -cos(k.tilt))
			for b in g.bul:
				if b.dead: continue
				var v := Vector2(b.x - p.x, b.y - p.y)
				if v.dot(dir) > 6.0 and absf(v.cross(dir)) < w + b.b.r: g.block_bullet(b)
			for e in g.foes:
				if e.dead: continue
				var v2 := Vector2(e.x - p.x, e.y - p.y)
				if v2.dot(dir) > 0.0 and absf(v2.cross(dir)) < w + e.r: g.hurt(e, dps * dt, p.idx, "burst")
			# 불길 그림: 불꽃 구슬이 굵게 솟구친다 (그림만)
			k.puff_cd -= dt
			while k.puff_cd <= 0.0:
				k.puff_cd += 0.016
				k.n += 1
				var off: float = g.vrng.randf_range(-w * 0.7, w * 0.7)
				g.add_shot({"x": p.x + cos(k.tilt) * off, "y": p.y - 14.0 + sin(k.tilt) * off, "ang": UP + k.tilt + g.vrng.randf_range(-0.06, 0.06),
					"sp": g.vrng.randf_range(420.0, 560.0), "dmg": 0.0, "r": -999.0, "sc": g.vrng.randf_range(1.6, 2.6), "life": 1.0,
					"seed": k.n % 6, "owner": -1, "draw": k.draw_orb})
			if k.breath <= 0.0 and p.up.curve_breath >= 2:
				for i in CURVE.n:
					var o2: float = (i - (CURVE.n - 1) / 2.0) / ((CURVE.n - 1) / 2.0)
					g.add_shot(_orb(g, p, p.x, p.y - 12.0, UP + o2 * 0.8, {"dmg": CURVE.dmg, "sc": 1.4, "r": 5.0, "turn": 6.0, "range": 480.0, "src": "burst"}))

## 방패 (앞 방패, 구름 방패, 해태 현신) 와 문
func _update_guard(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.shut = max(0.0, k.shut - dt)
	k.spit_cd = max(0.0, k.spit_cd - dt)
	# 토하기: 저속 중에 배를 비운다. 자기 기체에서 쏘는 순간을 정하고 상대에게 알린다
	if p.local and p.focus_in and p.firing and k.belly > 0 and k.spit_cd <= 0.0:
		k.spit_cd = SPIT.gap
		if p.up.ara_lump > 0:
			g.kit_tell(p, ["l", k.belly])
			_lump(g, p, k.belly)
		else:
			k.belly -= 1
			g.kit_tell(p, ["s", k.belly])
			_spit(g, p)
	if p.dash_t <= 0.0:
		if k.form > 0.0:
			for b in g.bul:
				if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < FORM.r + b.b.r: _block(g, p, b)
		elif _open(p):
			for b in g.bul:
				if b.dead: continue
				if p.up.cloud_shield > 0:
					if Vector2(b.x - p.x, b.y - p.y).length() > CLOUD.r + b.b.r: continue
				elif abs(b.x - p.x) > SHIELD.hw + b.b.r or b.y > p.y - 10.0 or b.y < p.y - 28.0 - b.b.r: continue
				elif absf(angle_difference(b.ang, PI / 2.0)) > SHIELD.half: continue    # 옆으로 흘러가는 탄은 막지 않는다
				_block(g, p, b)
				if not _open(p): break
	# 문 닫기: 저속을 시작한 순간 앞에 문을 세운다
	if p.up.gate > 0 and p.focus_in and not k.was_focus and k.gate_cd <= 0.0:
		k.gate = {"x": p.x, "y": p.y - GATE.dy, "hp": GATE.hp, "t": GATE.t}
		k.gate_cd = GATE.cd
	k.was_focus = p.focus_in
	var gt: Dictionary = k.gate
	if not gt.is_empty():
		gt.t -= dt
		for b in g.bul:
			if b.dead or gt.hp <= 0: continue
			if abs(b.x - gt.x) < GATE.hw + b.b.r and abs(b.y - gt.y) < 3.0 + b.b.r:
				g.block_bullet(b)
				gt.hp -= 1
		if gt.t <= 0.0 or gt.hp <= 0: k.gate = {}

## 방패가 서 있는가: 저속이 아니고, 배에 자리가 있고, 토한 뒤 시간이 지났다
func _open(p) -> bool:
	var k: Dictionary = p.kit
	return not p.focus_in and k.belly < _cap(p) and k.shut <= 0.0

## 불기둥·불씨 곳간 불·인과응보·끈질긴 삼킴
func _update_extras(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	var hf: bool = p.up.get("evo_ara", 0) > 0
	for pl in k.pillars:
		pl.t -= dt
		for e in g.foes:
			if not e.dead and Vector2(e.x - pl.x, e.y - pl.y).length() < pl.r + e.r: g.hurt(e, PILLAR.dps * dt, p.idx, "main")
		for b in g.bul:
			if not b.dead and Vector2(b.x - pl.x, b.y - pl.y).length() < pl.r + b.b.r: g.block_bullet(b)
		# 업화 기둥: 꺼지는 순간 터진다
		if hf and pl.t <= 0.0:
			g.add_fx("hit", pl.x, pl.y, p.fx)
			for b in g.bul:
				if not b.dead and Vector2(b.x - pl.x, b.y - pl.y).length() < HELLFIRE.blast_r + b.b.r: g.block_bullet(b)
			for e in g.foes:
				if not e.dead and Vector2(e.x - pl.x, e.y - pl.y).length() < HELLFIRE.blast_r + e.r: g.hurt(e, HELLFIRE.dmg, p.idx, "main")
	k.pillars = k.pillars.filter(func(pl): return pl.t > 0.0)
	if k.has("bells_ring"):
		k.bells_ring.t -= dt
		if k.bells_ring.t <= 0.0: k.erase("bells_ring")
	if p.up.ember_store > 0 and k.belly >= STORE.aura_at:
		for e in g.foes:
			if not e.dead and Vector2(e.x - p.x, e.y - p.y).length() < STORE.aura_r + e.r: g.hurt(e, STORE.aura_dps * dt, p.idx, "sub")
	# 인과응보: 삼킨 탄을 쏜 적에게 되돌려 보낸다
	if k.karma_t > 0.0:
		k.karma_t -= dt
		if k.karma_t <= 0.0:
			var n: int = mini(k.karma.size(), KARMA.max)
			for i in n:
				var a: float = TAU * i / max(1, n) + UP
				var s := _orb(g, p, p.x, p.y - 8.0, a, {"dmg": KARMA.dmg, "sp": 300.0, "turn": 6.0, "range": 999.0, "sc": 1.3, "r": 5.0, "src": "burst"})
				var sid: int = k.karma[i]
				if sid > 0 and g._foe_by_id.has(sid): s.lock = sid
				g.add_shot(s)
			k.karma = []
	# 끈질긴 삼킴 2단계: 돌진 뒤 잠시 더 삼킨다
	if k.late > 0.0:
		k.late -= dt
		_gulp(g, p, LONG.late_r)
		if k.late <= 0.0: _dash_out(g, p)

## 버스트: 삼킴. 화면의 탄을 모두 삼키고(지우고) 적에게 피해를 준 뒤, 잠시 뒤 삼킨 만큼 센 불길을 위로 토해 낸다.
## 변형: 인과응보(쏜 적에게 되돌림), 해태 현신(4초 둘레 방패)
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y, p.fx)
	g.shake = 0.3
	if p.up.haetae_form > 0:
		g.clear_ring(p.x, p.y, 480.0, 0.4)
		k.form = FORM.t * p.mods.bdur
		return
	var n := 0
	k.karma = []
	for b in g.bul:
		if b.dead: continue
		n += 1
		if p.up.karma > 0: k.karma.append(b.src)
		if k.gulp.size() < 80:
			k.gulp.append({"x0": b.x, "y0": b.y, "x": b.x, "y": b.y, "t": 0.0, "dur": 0.35 + Vector2(b.x - p.x, b.y - p.y).length() / 900.0})
		g.block_bullet(b)
	g.clear_ring(p.x, p.y, 480.0, 0.4)   # 그 사이에 새로 쏜 탄도 지운다
	for e in g.foes:
		if not e.dead: g.hurt(e, 90.0, p.idx, "burst")
	# 배에 있던 것까지 함께 토한다
	k.power = n + k.belly
	k.belly = 0
	k.shut = 0.0
	if p.up.karma > 0:
		k.karma_t = KARMA.delay
		return
	k.tilt = 0.0
	k.breath_len = 1.4 * p.mods.bdur
	k.breath = k.breath_len + 0.55       # 0.55초 머금었다가 토한다
	k.puff_cd = 0.0

func on_dash(_g, p) -> void:
	p.kit.eat = 0
	p.kit.over = 0

## 돌진 중 매 프레임: 닿은 적 탄을 삼킨다. 호스트는 지우고 알리고, 게스트는 자기 화면에서 먼저 치운다(block_bullet)
func dash_tick(g, p, _k: float) -> void:
	_gulp(g, p, LONG.r if p.up.long_gulp > 0 else GULP_R)

## 반지름 r 안의 탄을 자리가 있는 만큼 삼킨다. 배가 차면 '끈질긴 삼킴'이 더 삼키는 수까지만
## ('한입 토하기'는 배에 담지 않고 따로 배의 칸 수까지 센다)
func _gulp(g, p, r: float) -> void:
	var k: Dictionary = p.kit
	var hold: bool = p.up.hold_gulp > 0
	var over_max: int = LONG.over if p.up.long_gulp > 0 else 0
	for b in g.bul:
		if b.dead or Vector2(b.x - p.x, b.y - p.y).length() > b.b.r + r: continue
		var room: bool = k.shut <= 0.0 and (k.eat < _cap(p) if hold else k.belly < _cap(p))
		if not room and k.over >= over_max: return
		g.block_bullet(b)
		if not room: k.over += 1
		elif hold: k.eat += 1
		if room and not hold: _fill(g, p, b.id)
		else: _took(g, p)
		if k.gulp.size() < 80:
			k.gulp.append({"x0": b.x, "y0": b.y, "x": b.x, "y": b.y, "t": 0.0, "dur": 0.18})

func on_dash_end(g, p) -> void:
	if p.up.long_gulp >= 2: p.kit.late = LONG.late
	else: _dash_out(g, p)

## 배에 담지 않은 탄을 화염탄으로 바로 내뿜는다 (한입 토하기, 끈질긴 삼킴의 넘친 몫)
func _dash_out(g, p) -> void:
	var k: Dictionary = p.kit
	var n: int = k.eat + k.over
	k.eat = 0
	k.over = 0
	if n <= 0 or not p.local: return
	g.kit_tell(p, ["f", n])
	if p.up.hold_gulp > 0: k.shut = _shut(p)
	_flames(g, p, n, 0.7, "dash")

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var orb: Dictionary = p.fx["ara-orb"]
	# 삼켜지는 불꽃
	for q in k.gulp:
		D.fx_rot(c, orb, D.loop_frame(g, orb, int(q.x0) % 6), atan2(p.y - q.y, p.x - q.x), q.x, q.y)
	# 불기둥: 아래에서 솟는 불꽃 기둥
	for pl in k.pillars:
		var a0: float = clamp(pl.t / pl.life, 0.0, 1.0)
		var wk: float = pl.r / PILLAR.r     # 업화 기둥은 넓게
		for j in 4:
			var hy: float = fmod(g.time * 90.0 + j * 7.0, 28.0 * wk)
			D.fx_rot(c, orb, D.loop_frame(g, orb, j), UP, pl.x + (j - 1.5) * 4.0 * wk, pl.y + 6.0 - hy, Color(1, 1, 1, a0), 1.2 * wk)
		D.ring(c, Vector2(pl.x, pl.y + 4.0), pl.r, FIRE, a0 * 0.6, 0.0, TAU, 1.0)
	if k.has("bells_ring"):
		var br: Dictionary = k.bells_ring
		D.ring(c, Vector2(br.x, br.y), lerp(BELL.r, 6.0, br.t / 0.3), Color("ffd060"), br.t / 0.3, 0.0, TAU, 1.0)
	# 문: 붉은 기둥 둘에 옥빛 가로 막대
	if not k.gate.is_empty():
		var gt: Dictionary = k.gate
		var ga: float = clamp(gt.t * 3.0, 0.0, 1.0)
		c.draw_rect(Rect2(roundf(gt.x - GATE.hw), roundf(gt.y - 6.0), 3, 10), D.tc(Color(0.85, 0.2, 0.15, ga)))
		c.draw_rect(Rect2(roundf(gt.x + GATE.hw - 3.0), roundf(gt.y - 6.0), 3, 10), D.tc(Color(0.85, 0.2, 0.15, ga)))
		D.streak(c, Vector2(gt.x - GATE.hw + 3.0, gt.y), Vector2(gt.x + GATE.hw - 3.0, gt.y), JADE, ga * (0.4 + 0.6 * gt.hp / float(GATE.hp)), 2.0)
	# 해태 현신: 둘레 고리와 큰 실루엣 기운
	if k.form > 0.0:
		var fa: float = clamp(k.form * 2.0, 0.0, 1.0)
		D.ring(c, Vector2(p.x, p.y), FORM.r, JADE, fa, 0.0, TAU, 2.0)
		D.ring(c, Vector2(p.x, p.y - 6.0), FORM.r + 6.0 + sin(g.time * 6.0) * 2.0, JADE, fa * 0.35, PI * 1.1, PI * 1.9, 3.0)
	# 불씨 곳간 불: 몸 둘레 불빛
	if p.up.ember_store > 0 and k.belly >= STORE.aura_at:
		D.ring(c, Vector2(p.x, p.y), STORE.aura_r + 2.0, FIRE, 0.4 + 0.2 * sin(g.time * 10.0), 0.0, TAU, 1.0)
	# 돌진 중: 삼킨 만큼 몸에 불빛이 돈다. 끝나고 내뿜을 때: 입가에서 퍼지는 불 고리
	if (p.dash_t > 0.0 and not k.gulp.is_empty()) or k.late > 0.0:
		D.ring(c, Vector2(p.x, p.y - 4.0), 10.0, FIRE, 0.7, 0.0, TAU, 1.5)
	if k.spew > 0.0:
		var sa: float = 1.0 - k.spew / 0.25
		D.ring(c, Vector2(p.x, p.y - 10.0), lerp(6.0, 22.0, sa), FIRE, 1.0 - sa, PI, TAU, 2.0)
	# 머금는 동안: 입가에 모이는 불
	if k.breath > k.breath_len:
		var a: float = 1.0 - (k.breath - k.breath_len) / 0.55
		D.ring(c, Vector2(p.x, p.y - 10.0), lerp(26.0, 6.0, a), FIRE, 0.4 + 0.6 * a, 0.0, TAU, 1.5)
	# 방패: 앞쪽 호(구름 방패면 둘레 고리). 배의 칸 수만큼 나뉘고, 찬 칸은 불빛으로 바뀐다.
	# 가득 차면 붉게 닫히고, 토한 뒤에는 가운데부터 다시 펴진다. 저속 중에는 내린다
	var cap: int = _cap(p)
	if p.dash_t <= 0.0 and k.form <= 0.0 and not p.focus_in:
		var full: bool = k.belly >= cap
		var grow: float = 1.0 - k.shut / _shut(p)
		var kk: float = 1.0 if k.flash > 0.0 else 0.6
		if full: kk = 0.35 + 0.15 * sin(g.time * 9.0)
		elif k.shut > 0.0: kk = 0.25
		var ctr := Vector2(p.x, p.y)
		var rr: float = CLOUD.r
		var sweep: float = PI
		if p.up.cloud_shield <= 0:
			rr = SHIELD.hw + 6.0
			ctr.y += rr - 22.0
			sweep = asin(SHIELD.hw / rr)
		sweep *= grow
		var seg: float = sweep * 2.0 / cap
		for i in cap:
			var a1: float = UP - sweep + seg * i
			D.ring(c, ctr, rr, FIRE if i < k.belly else JADE, kk if i >= k.belly or full else 0.9, a1 + seg * 0.08, a1 + seg * 0.92, 2.0)
	# 배: 발밑의 칸. 찬 칸은 불빛
	for i in cap:
		var px: float = roundf(p.x) - cap * 2 + i * 4 + 1
		if i < k.belly: D.dot(c, Rect2(px, roundf(p.y) + 22, 2, 2), FIRE)
		else: c.draw_rect(Rect2(px, roundf(p.y) + 22, 2, 2), D.tc(Color(0.3, 0.3, 0.4, 0.7)))
	if p.up.toll > 0:
		for i in k.toll:
			D.dot(c, Rect2(roundf(p.x) + 12, roundf(p.y) + 8 - i * 2, 1, 1), Color("ffd060"))
