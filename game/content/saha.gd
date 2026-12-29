# 사하 — 자칼 귀 도적. 네페르와 함께 자란 보물 사냥꾼 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 휜 칼날을 던지면 앞으로 날아갔다가 사하에게 돌아온다. 가고 올 때 모두 적을 벤다.
# 저속(집중) 중에는 칼날을 던지지 않고 쥐고 있다가, 대시할 때 함께 휘두른다: 대시 피해가 커지고 길 위의 탄을 벤다.
# 휘두른 칼날은 도착한 자리에 남아 적만 갈다가 돌아온다. 돌아올 때까지 칼날을 쓸 수 없다 (대시는 된다).
# 대시는 모래바람을 일으키는 돌진이다. 지나가며 닿은 적을 벤다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/saha-*.js → assets/fx/. 대시 모래바람은 saha-sand).
extends RefCounted

const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const UP := -PI / 2.0

var id := "saha"
var name := "사하"
var title := "자칼 귀 도적"
var asset := "saha"
var color := Color("ffc24a")
var unlock := true          # 차원석으로 해금
# 대시: 모래바람 돌진 (run.gd 의 대시 방식 틀). 피해는 dash_tick
var dash := {"kind": "charge"}
# 돌진하며 닿은 적 하나당 피해(대시 한 번에 한 번)와 닿는 반지름 (기본 공격 약 1초치, 임시값)
const DASH_DMG := 45.0
const DASH_R := 12.0
# 칼날 대시: 대시 피해에 dmg 를 더하고 닿는 반지름 r. 대시하는 동안 둘레 clear 안의 탄을 벤다.
# 도착한 자리에 t 초 남아 중심에서 off 떨어져 돌며 하나가 초당 dps (탄은 지우지 않는다). 돌아오며 한 번 더 벤다(back) (임시값)
const DBLADE := {"dmg": 28.0, "r": 20.0, "clear": 24.0, "t": 1.5, "off": 9.0, "dps": 22.0, "hit": 9.0, "back": 4.0, "side": 14.0}
# 단검 한 자루의 피해 (한 번에 1·2·3자루일 때). 자루가 늘면 한 자루는 조금 약해진다
const DAGGER := [10.5, 9.5, 9.0]
# 돌아오는 칼날 한 번 벨 때의 피해. 가까이 붙었을 때의 덤이라 멀리서 쏘는 단검보다 작게 잡는다 (scripts/balance-sim.gd 의 dps 로 맞춘다)
const BLADE_DMG := 2.0
const DAGGER_GAP := 0.16
const BLADE_GAP := 0.32
# 강화 수치 (임시값)
const MARK := {"n": 3, "t": 4.0, "dmg": 12.0, "dagger": 9.0, "coin": 10}
const PICK := {"r": 28.0, "coin": 10}
const PREY := {"frenzy": 1.0}
const ORBIT := {"t": 0.8, "r": 50.0, "stay": 16.0, "hit": 16.0}                 # stay·hit: 남은 칼날이 도는 반지름과 닿는 반지름
const SAW := {"t": 1.2, "dps": 50.0, "gap": 0.6, "max": 4, "stay_t": 1.0, "stay_k": 1.5}   # stay_*: 남은 칼날의 시간(더함)과 피해 배율
const CATCH := {"cd": 0.6, "r": 22.0}
const THIEF := {"max": 4, "per_s": 2, "dmg": 12.0}
const MIRAGE := {"t": 4.0, "dx": 40.0, "k": 0.8}
const PIT := {"t": 4.0, "r": 40.0, "pull": 30.0, "dps": 200.0}
const PLUNDER := {"gauge": 0.3, "gauge_max": 30.0, "per": 5, "max": 12, "dmg": 15.0, "coin": 10}
const SHADOW := {"cd": 0.15, "chain": 3, "dmg": 38.0}
const TRAIL := {"t": 2.0, "w": 10.0, "push": 80.0, "k": 1.4}
# ── 상점 카드 (extras)
# 실 감은 칼날: 저속을 누르면 나가던 칼날이 그 자리에서 t 초까지 돌며 하나가 초당 dps, 닿는 반지름 r
const STRING := {"t": 1.6, "dps": 24.0, "r": 10.0}
# 빈손 놀림: 돌진한 칼날이 돌아올 때까지 단검을 k 만큼 빨리(단계별)
const EMPTY := [0.35, 0.6]
# 진화 '도적의 칼춤'(표식 단검 + 받아 던지기): 표식이 터지면 그 적에게서 칼날이 튀어나와 사하에게 돌아오며 벤다(피해 dmg).
# 표식 덤 피해도 k 배 (임시값)
const DANCE := {"dmg": 4.0, "k": 1.2}
var stats := {"speed": 166.0, "focus_speed": 76.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"보물은 내 거~ 아, 네페르 몫도 조금은 남겨 둘게.\"", "lose": "\"쳇, 오늘은 운이 없네. 다음엔 털어 간다?\""}
var info := {
	"world": "태양의 사막 하늘",
	"intro": "자칼 귀의 도적을 자칭하는 사막의 모험가. 허리에 휜 단검 두 자루를 차고 옛 유적을 누비며 보물을 찾는다. 함께 자란 네페르가 '두 번째 해'에 홀리자 그를 구하러 나섰다. 처음 보는 하늘이 궁금하기도 하고.",
	"trait": "칼날이 가고 오며 두 번 벤다. 저속으로 칼날을 쥐었다가 돌진하면 길 위의 적과 탄을 함께 베고 지나간다.",
	"skills": [
		["기본 공격", "던지는 단검. 쉬지 않고 날아가 멀리 있는 적까지 따라가 꽂힌다."],
		["보조", "돌아오는 칼날. 앞으로 날아갔다가 사하에게 돌아오며, 가고 올 때 모두 적을 꿰뚫는다. 저속 중에는 던지지 않고 쥐고 있는다."],
		["버스트", "모래 회오리. 거대한 회오리가 위로 나아가며 탄을 휘감아 지우고 적을 갈아 낸다."],
		["대시", "모래바람 돌진. 모래바람을 일으키며 빠르게 지나가고, 닿은 적을 벤다. 저속 중에 돌진하면 칼날도 함께 휘둘러 더 크게 베고 길 위의 탄을 지운다. 칼날은 도착한 자리에 잠시 남아 적을 갈다가 돌아오고, 그때까지는 칼날을 쓸 수 없다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "mark", "branch": "기본 · 변형", "cat": "atk", "name": "표식 단검", "max": 1,
			"desc": func(_lv): return "단검이 꽂힐 때마다 표식. 셋이 모이면 터져 덤 피해 %d와 금화. 단검 한 자루 피해는 조금 준다." % MARK.dmg},
		{"id": "pickpocket", "branch": "기본 · 변형", "cat": "util", "name": "소매치기", "max": 1,
			"desc": func(_lv): return "단검으로 적을 쓰러뜨리면 그 둘레의 적 탄을 금화로 훔친다."},
		{"id": "prey", "branch": "기본", "cat": "atk", "name": "사냥꾼의 촉", "max": 2,
			"desc": func(lv): return "단검이 체력이 가장 적은 적을 노리고, 쓰러뜨리면 단검 한 자루가 바로 더 날아간다." + (" 그리고 1초 동안 단검을 두 배로 빨리 던진다." if lv >= 2 else "")},
		{"id": "orbit_blade", "branch": "보조 · 변형", "cat": "atk", "name": "휘도는 칼날", "max": 1, "excl": ["sand_saw", "saha_string"],
			"desc": func(_lv): return "칼날이 곧게 왕복하지 않고 좌우로 크게 원을 그리며 휩쓸고 돌아온다. 돌진 자리에 남은 칼날도 더 넓게 돈다."},
		{"id": "sand_saw", "branch": "보조 · 변형", "cat": "atk", "name": "모래 칼날", "max": 1, "excl": ["orbit_blade", "saha_string"],
			"desc": func(_lv): return "칼날이 돌아오지 않고 멀리 박혀 1.2초 동안 갈아 낸다. 던지는 간격은 길어진다. 돌진 자리의 칼날은 %d초 더 남고 피해 +%d%%." % [SAW.stay_t, roundi((SAW.stay_k - 1.0) * 100.0)]},
		{"id": "catch_throw", "branch": "보조", "cat": "atk", "name": "받아 던지기", "max": 2,
			"desc": func(lv): return "돌아온 칼날을 받자마자 단검을 날린다." + (" 받는 순간 둘레의 적 탄도 베어 지운다." if lv >= 2 else "")},
		{"id": "thief_hand", "branch": "특성", "cat": "atk", "name": "도둑의 손", "max": 1,
			"desc": func(_lv): return "스친 탄을 훔쳐 쥐었다가(최대 4발) 다음 칼날이나 칼날 돌진과 함께 금빛 탄으로 되던진다(피해 %d)." % THIEF.dmg},
		{"id": "mirage", "branch": "버스트 · 변형", "cat": "def", "name": "신기루", "max": 1, "excl": ["sand_pit"],
			"desc": func(_lv): return "회오리 대신 4초 동안 신기루 분신 둘이 양옆에서 단검을 던지고, 적의 조준을 끌어간다."},
		{"id": "sand_pit", "branch": "버스트 · 변형", "cat": "atk", "name": "모래 지옥", "max": 1, "excl": ["mirage"],
			"desc": func(_lv): return "회오리 대신 적이 몰린 곳에 모래 지옥을 4초 판다. 일반 적을 끌어들이고 안의 적과 탄을 갈아 낸다."},
		{"id": "plunder", "branch": "버스트", "cat": "util", "name": "약탈", "max": 2,
			"desc": func(lv): return "버스트로 지운 탄이 금화가 되고 버스트 게이지를 조금 되돌려 준다." + (" 끝날 때 금화 탄을 쏟아 던진다." if lv >= 2 else "")},
		{"id": "shadow_step", "branch": "대시 · 변형", "cat": "atk", "name": "그림자 밟기", "max": 1,
			"desc": func(_lv): return "돌진으로 적을 베면 곧바로 다시 돌진할 수 있다(연속 세 번까지). 남겨 둔 칼날도 따라온다. 돌진 피해는 조금 준다."},
		{"id": "sand_trail", "branch": "대시", "cat": "util", "name": "모래 발자국", "max": 2,
			"desc": func(lv): return "돌진한 길에 모래바람이 2초 남아 적 탄을 옆으로 밀어낸다." + (" 모래바람을 지난 단검·칼날은 피해 +40%." if lv >= 2 else "")},
		# 진화: 표식 단검과 받아 던지기를 모두 최대로 모으면 나온다
		{"id": "evo_saha", "branch": "진화", "cat": "atk", "name": "도적의 칼춤", "max": 1, "evo": ["mark", "catch_throw"],
			"desc": func(_lv): return "표식이 터지면 그 적에게서 칼날이 튀어나와 사하에게 돌아오며 벤다(%d). 표식 피해 +%d%%." % [DANCE.dmg, roundi((DANCE.k - 1.0) * 100.0)]},
	]

## 상점에서 사서 카드 구성에 끼우는 카드 (deck.gd). 수치는 임시
func extras() -> Array:
	return [
		{"id": "saha_string", "branch": "보조 · 변형", "cat": "atk", "name": "실 감은 칼날", "max": 1, "excl": ["orbit_blade", "sand_saw"],
			"desc": func(_lv): return "저속을 누르면 나가던 칼날이 그 자리에 멈춰 돌며 적을 갈아 낸다(초당 %d, 최대 %.1f초). 놓으면 돌아온다." % [STRING.dps, STRING.t]},
		{"id": "saha_empty", "branch": "기본", "cat": "atk", "name": "빈손 놀림", "max": 2,
			"desc": func(lv): return "칼날과 함께 돌진한 뒤, 칼날이 돌아올 때까지 단검을 %d%% 빨리 던진다." % roundi(EMPTY[lv - 1] * 100.0)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "coin_cd": 0.0, "n": 0, "blades": [], "storms": [], "dash_hit": {}, "sand_n": 0,
		"marks": {}, "frenzy": 0.0, "catch_cd": 0.0, "held": 0, "steal_t": 0.0, "steal_n": 0, "mirage": 0.0, "decoys": [],
		"pit": {}, "plunder_t": 0.0, "plunder_n": 0, "chain": 0, "trails": [], "hold": false, "db": []}
	var k: Dictionary = p.kit
	var fxs: Dictionary = p.fx
	k.draw_blade = func(c, s): D.fx_frame(c, fxs["saha-blade"], D.loop_frame(g, fxs["saha-blade"], s.seed), s.x, s.y, s.get("sc", 1.0))
	k.draw_dagger = func(c, s):
		D.fx_rot(c, fxs["saha-dagger"], D.loop_frame(g, fxs["saha-dagger"], s.seed), s.ang, s.x, s.y, s.get("mod", Color.WHITE), s.get("sc", 1.0))
	# 모래 칼날: 처음 맞은 적 자리에 박힌다
	k.saw_hit = func(s, _e):
		if not s.get("stuck", false):
			s.t = s.out
			s.life = s.out + SAW.t
	k.dagger_hit = func(s, e):
		if s.get("gold", false): return
		if p.up.mark > 0:
			var m: Dictionary = k.marks.get(e.id, {"n": 0, "t": 0.0})
			m.n += 1
			m.t = MARK.t
			if m.n >= MARK.n:
				m.n = 0
				var dance: bool = p.up.get("evo_saha", 0) > 0
				g.hurt(e, MARK.dmg * (DANCE.k if dance else 1.0), p.idx, "main")
				g.add_fx("hit", e.x, e.y, p.fx)
				if g.auth: g.score += MARK.coin
				if dance: _dance_blade(g, p, e)
			k.marks[e.id] = m
		# 마무리 판정 (호스트 기준. 게스트는 피해를 주지 않으므로 같은 일을 해도 탄 지우기·처치는 호스트가 정한다)
		if e.hp - s.dmg <= 0.0 and not e.boss:
			if p.up.pickpocket > 0 and g.auth:
				for b in g.bul:
					if not b.dead and Vector2(b.x - e.x, b.y - e.y).length() < PICK.r + b.b.r:
						g.clear_bullet(b)
						g.score += PICK.coin
			if p.up.prey > 0:
				g.add_shot(_dagger(g, p, p.x, p.y - 8.0, UP, 0))
				if p.up.prey >= 2: k.frenzy = PREY.frenzy
	g.on("graze", func(q, b):
		# 도둑의 손: 스친 탄을 쥔다 (1초에 2발까지)
		if q != p or p.up.thief_hand <= 0 or k.held >= THIEF.max or k.steal_n >= THIEF.per_s: return
		k.held += 1
		k.steal_n += 1
		if g.auth and b and not b.dead: g.clear_bullet(b))

func _dagger(g, p, x: float, y: float, ang: float, n: int, o := {}) -> Dictionary:
	var k: Dictionary = p.kit
	k.n += 1
	var dmg: float = MARK.dagger if p.up.mark > 0 else DAGGER[n]
	var s := {"x": x, "y": y, "ang": ang, "sp": 420.0, "dmg": dmg, "r": 3.5, "turn": 4.0, "range": 420.0, "seed": k.n % 4,
		"owner": p.idx, "src": "main", "draw": k.draw_dagger, "on_hit": k.dagger_hit}
	# 사냥꾼의 촉: 사거리 안에서 체력이 가장 적은 적을 노린다
	if p.up.prey > 0:
		var best = null
		for e in g.foes:
			if e.dead or e.y < -4.0 or Vector2(e.x - x, e.y - y).length() > 420.0: continue
			if best == null or e.hp < best.hp: best = e
		if best: s.lock = best.id
	s.merge(o, true)
	return s

## 칼날 하나를 던진다. 칼날은 run 의 탄(shots)으로 넣고, 가고 오는 방향은 여기서 매 갱신 바꾼다.
func _throw(g, p, ang: float, side: float) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	var s := {"x": p.x, "y": p.y - 10.0, "ang": ang, "sp": 380.0, "dmg": BLADE_DMG, "r": 5.5, "pen": 99, "sc": 1.0, "seed": k.n % 6,
		"owner": p.idx, "src": "sub", "draw": k.draw_blade, "out": 0.55, "back": false, "life": 3.0, "side": side}
	if p.up.orbit_blade > 0:
		s.sp = 0.0
		s.orbit = ORBIT.r
		s.life = ORBIT.t
	elif p.up.sand_saw > 0:
		s.out *= 1.8
		s.life = s.out + SAW.t
		s.on_hit = k.saw_hit
	g.add_shot(s)
	k.blades.append(s)

## 도둑의 손: 쥔 탄을 금빛 탄으로 되던진다
func _throw_held(g, p) -> void:
	var k: Dictionary = p.kit
	for i in k.held:
		g.add_shot(_dagger(g, p, p.x, p.y - 8.0, UP + (i - (k.held - 1) / 2.0) * 0.4, 0,
			{"dmg": THIEF.dmg, "gold": true, "sc": 1.3, "mod": Color(1.4, 1.2, 0.5)}))
	k.held = 0

## 칼날 돌진 시작: 칼날 둘이 몸 양옆에 붙어 함께 나간다 (이미 남아 있으면 그 칼날이 따라온다)
func _dash_blades(g, p) -> void:
	var k: Dictionary = p.kit
	if k.db.is_empty():
		for i in 2:
			k.n += 1
			var s := {"x": p.x, "y": p.y, "ang": UP, "sp": 0.0, "dmg": 0.0, "r": -999.0, "sc": 1.35, "seed": k.n % 6, "owner": p.idx, "src": "sub",
				"draw": k.draw_blade, "side": -1.0 if i == 0 else 1.0}
			g.add_shot(s)
			k.db.append(s)
	for s in k.db:
		s.st = "dash"
		s.r = -999.0
		s.sp = 0.0

## 도착: 그 자리에 남아 적만 간다
func _stay_blades(p) -> void:
	var k: Dictionary = p.kit
	var saw: bool = p.up.sand_saw > 0
	for s in k.db:
		s.st = "stay"
		s.at = p.dash_to
		s.left = DBLADE.t + (SAW.stay_t if saw else 0.0)
		s.off = ORBIT.stay if p.up.orbit_blade > 0 else DBLADE.off
		s.r = ORBIT.hit if p.up.orbit_blade > 0 else DBLADE.hit
		s.pierce = true
		s.erase("sanded")
		s.sc = 1.35 if p.up.orbit_blade <= 0 else 1.9
		s.dmg = DBLADE.dps * (SAW.stay_k if saw else 1.0)

func _update_dash_blades(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	if k.db.is_empty(): return
	for s in k.db:
		match s.st:
			"dash":
				var nr: Vector2 = (p.dash_to - p.dash_from).normalized().orthogonal() * s.side * DBLADE.side
				s.x = p.x + nr.x
				s.y = p.y + nr.y
			"stay":
				var th: float = g.time * 11.0 + (PI if s.side > 0.0 else 0.0)
				s.x = s.at.x + cos(th) * s.off
				s.y = s.at.y + sin(th) * s.off
				s.left -= dt
				if s.left <= 0.0:
					s.st = "back"
					s.pierce = false
					s.pen = 99
					s.skip = {}
					s.dmg = DBLADE.back
					s.v = 120.0
					s.r = 5.5
			"back":
				# 직접 옮긴다: 장면이 바뀌며 탄 목록이 비워져도 반드시 돌아와 다시 쓸 수 있게
				s.v = minf(560.0, s.v + 1100.0 * dt)
				var np: Vector2 = Vector2(s.x, s.y).move_toward(Vector2(p.x, p.y), s.v * dt)
				s.x = np.x
				s.y = np.y
				if np.distance_to(Vector2(p.x, p.y)) < 12.0:
					s.dead = true
					_catch(g, p)
	k.db = k.db.filter(func(s): return not s.dead)

## 도적의 칼춤: 표식이 터진 적에게서 칼날 하나가 돌아오는 길로 튀어나온다 (받으면 받아 던지기가 걸린다)
func _dance_blade(g, p, e) -> void:
	var k: Dictionary = p.kit
	if k.blades.size() >= 12: return    # 화면이 칼날로 덮이지 않게
	k.n += 1
	var s := {"x": e.x, "y": e.y, "ang": atan2(p.y - e.y, p.x - e.x), "sp": 160.0, "dmg": DANCE.dmg, "r": 5.5, "pen": 99, "sc": 1.0, "seed": k.n % 6,
		"owner": p.idx, "src": "sub", "draw": k.draw_blade, "out": 0.0, "back": true, "life": 3.0, "side": 1.0, "skip": {}}
	g.add_shot(s)
	k.blades.append(s)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	k.frenzy = max(0.0, k.frenzy - dt)
	k.catch_cd -= dt
	k.steal_t += dt
	if k.steal_t >= 1.0: k.steal_t = 0.0; k.steal_n = 0
	for id in k.marks.keys():
		k.marks[id].t -= dt
		if k.marks[id].t <= 0.0: k.marks.erase(id)
	# 보조: 돌아오는 칼날 (변형: 휘도는 칼날, 모래 칼날)
	# 저속 중에는 쥐고 있고, 대시 자리에 남긴 칼날이 돌아올 때까지 던질 칼날이 없다. 대시하는 동안에는 focus_in 이 꺼지므로 대시 전의 상태를 이어 간다
	if p.dash_t <= 0.0: k.hold = p.focus_in
	_update_dash_blades(g, p, dt)
	k.fire_cd -= dt
	if not p.firing or k.hold or not k.db.is_empty(): k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += SAW.gap if p.up.sand_saw > 0 else BLADE_GAP
		var fan := 0.42
		var stuck: int = k.blades.filter(func(s): return s.get("stuck", false)).size()
		if p.up.sand_saw <= 0 or stuck <= SAW.max - 2:
			for i in 2:
				var o: float = -1.0 if i == 0 else 1.0
				_throw(g, p, UP + o * fan * 0.5, o)
		_throw_held(g, p)
	for s in k.blades:
		if s.dead: continue
		if s.has("orbit"):
			# 휘도는 칼날: 사하 위쪽을 중심으로 한 바퀴. 반 바퀴(꼭대기)에서 같은 적을 한 번 더 벤다
			var th: float = TAU * clamp(s.t / ORBIT.t, 0.0, 1.0)
			s.x = p.x + s.side * s.orbit * sin(th)
			s.y = p.y - 10.0 - s.orbit + s.orbit * cos(th)
			if th >= PI and not s.back:
				s.back = true
				s.skip = {}
			continue
		if p.up.saha_string > 0 and not s.back and _string(p, s, dt): continue
		if not s.back:
			s.sp = max(60.0, s.sp - 520.0 * dt)
			if s.t >= s.out:
				if p.up.sand_saw > 0:
					# 모래 칼날: 그 자리에 박혀 돈다 (닿은 적에게 초당 피해)
					if not s.get("stuck", false):
						s.stuck = true
						s.sp = 0.0
						s.pierce = true
						s.dmg = SAW.dps
						s.r = 8.0
				else:
					s.back = true
					s.skip = {}   # 돌아올 때 같은 적을 한 번 더 벤다
		else:
			var a: float = atan2(p.y - s.y, p.x - s.x)
			s.ang = a
			s.sp = min(520.0, s.sp + 900.0 * dt)
			if Vector2(p.x - s.x, p.y - s.y).length() < 10.0:
				s.dead = true
				_catch(g, p)
	k.blades = k.blades.filter(func(s): return not s.dead)
	# 기본 공격: 던지는 단검. 유도형 장거리 탄이라 쉬지 않고 나간다
	k.coin_cd -= dt * (2.0 if k.frenzy > 0.0 else 1.0) * (1.0 + EMPTY[p.up.saha_empty - 1] if p.up.saha_empty > 0 and not k.db.is_empty() else 1.0)
	if not p.firing: k.coin_cd = max(k.coin_cd, 0.0)
	elif k.coin_cd <= 0.0:
		k.coin_cd += DAGGER_GAP * p.mods.rate
		g.add_shot(_dagger(g, p, p.x, p.y - 8.0, UP, 0))
		# 신기루 분신도 같이 던진다
		for dc in k.decoys:
			g.add_shot(_dagger(g, p, dc.x, dc.y - 8.0, UP, 0, {"dmg": DAGGER[0] * MIRAGE.k, "mod": Color(1, 0.9, 0.6, 0.6)}))
	_update_burst(g, p, dt)
	_update_trails(g, p, dt)

## 실 감은 칼날: 저속인 동안 칼날을 그 자리에 붙든다. 놓거나 시간이 다 되면 돌아온다. 붙들고 있으면 true
func _string(p, s: Dictionary, dt: float) -> bool:
	if not s.has("tied"):
		if not p.focus_in: return false
		s.tied = STRING.t
		s.sp = 0.0
		s.pierce = true
		s.dmg = STRING.dps
		s.r = STRING.r
		s.sc *= 1.3
	s.tied -= dt
	if p.focus_in and s.tied > 0.0: return true
	s.back = true
	s.pierce = false
	s.dmg = BLADE_DMG
	s.r = 5.5
	s.skip = {}
	return false

## 돌아온 칼날을 받았다: 받아 던지기
func _catch(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.catch_throw <= 0 or k.catch_cd > 0.0 or not p.firing: return
	k.catch_cd = CATCH.cd
	g.add_shot(_dagger(g, p, p.x, p.y - 8.0, UP, 0))
	if p.up.catch_throw >= 2:
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < CATCH.r + b.b.r: g.block_bullet(b)
		g.add_fx("hit", p.x, p.y - 6.0, p.fx)

func _update_burst(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 모래 회오리
	for st in k.storms:
		st.t += dt
		st.y -= 70.0 * dt
		if g.auth:
			for b in g.bul:
				if not b.dead and abs(b.x - st.x) < 30.0 and b.y > st.y - 62.0 and b.y < st.y + 24.0: g.clear_bullet(b)
		for e in g.foes:
			if not e.dead and abs(e.x - st.x) < 28.0 + e.r and e.y > st.y - 62.0 - e.r and e.y < st.y + 24.0 + e.r:
				g.hurt(e, 260.0 * dt, p.idx, "burst")
	k.storms = k.storms.filter(func(st): return st.t < k.storm_t and st.y > -40.0) if k.has("storm_t") else k.storms.filter(func(st): return st.t < 3.0 and st.y > -40.0)
	# 신기루: 분신은 사하 양옆을 따라다니고 미끼가 된다
	k.mirage = max(0.0, k.mirage - dt)
	if k.mirage > 0.0:
		for i in k.decoys.size():
			var dc: Dictionary = k.decoys[i]
			dc.x = clamp(p.x + (-1.0 if i == 0 else 1.0) * MIRAGE.dx, 6.0, g.W - 6.0)
			dc.y = p.y
			dc.t = k.mirage
	else:
		k.decoys = []
	# 모래 지옥
	var pit: Dictionary = k.pit
	if not pit.is_empty():
		pit.t -= dt
		for e in g.foes:
			if e.dead: continue
			var d := Vector2(pit.x - e.x, pit.y - e.y)
			if d.length() > PIT.r + e.r: continue
			g.hurt(e, PIT.dps * dt, p.idx, "burst")
			if g.auth and not e.boss and d.length() > 2.0:
				var mv: Vector2 = d.normalized() * PIT.pull * dt
				e.x += mv.x; e.y += mv.y
		for b in g.bul:
			if not b.dead and Vector2(b.x - pit.x, b.y - pit.y).length() < PIT.r: g.block_bullet(b)
		if pit.t <= 0.0: k.pit = {}
	# 약탈 2단계: 버스트가 끝날 때 금화 탄
	if k.plunder_t > 0.0:
		k.plunder_t -= dt
		if k.plunder_t <= 0.0:
			var n: int = mini(PLUNDER.max, k.plunder_n / PLUNDER.per)
			for i in n:
				g.add_shot(_dagger(g, p, p.x, p.y - 8.0, UP + (i - (n - 1) / 2.0) * 0.25, 0,
					{"dmg": PLUNDER.dmg, "gold": true, "sc": 1.3, "mod": Color(1.4, 1.2, 0.5), "src": "burst"}))

## 모래 발자국: 돌진한 길에 남은 모래바람이 탄을 옆으로 밀고, 2단계는 지나간 내 탄을 강화한다
func _update_trails(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	for tr in k.trails:
		tr.t -= dt
		var ab: Vector2 = tr.b - tr.a
		var nrm := Vector2(-ab.y, ab.x).normalized()
		if g.auth:
			for b in g.bul:
				if b.dead: continue
				var q := Vector2(b.x, b.y)
				var cp: Vector2 = Geometry2D.get_closest_point_to_segment(q, tr.a, tr.b)
				if cp.distance_to(q) < TRAIL.w:
					var sg: float = 1.0 if (q - cp).dot(nrm) >= 0.0 else -1.0
					b.x += nrm.x * sg * TRAIL.push * dt
					b.y += nrm.y * sg * TRAIL.push * dt
		if p.up.sand_trail >= 2:
			for s in g.shots:
				if s.dead or s.owner != p.idx or s.get("sanded", false) or not s.has("draw"): continue
				if s.draw != k.draw_dagger and s.draw != k.draw_blade: continue
				var q2 := Vector2(s.x, s.y)
				if Geometry2D.get_closest_point_to_segment(q2, tr.a, tr.b).distance_to(q2) < TRAIL.w:
					s.sanded = true
					s.dmg *= TRAIL.k
					s.sc = s.get("sc", 1.0) * 1.3
	k.trails = k.trails.filter(func(tr): return tr.t > 0.0)

## 버스트: 모래 회오리. 사하 앞에서 일어난 회오리가 천천히 위로 나아가며 탄을 휘감아 지우고 적을 갈아 낸다.
## 변형: 신기루(분신·미끼), 모래 지옥
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	if p.up.plunder > 0:
		var n := 0
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < 420.0 * 0.4: n += 1
		if g.auth: g.score += n * PLUNDER.coin
		g.gain(p, min(PLUNDER.gauge_max, n * PLUNDER.gauge))
		if p.up.plunder >= 2:
			k.plunder_n = n
			k.plunder_t = 3.0 * p.mods.bdur
	g.add_fx("burst", p.x, p.y, p.fx)
	g.clear_ring(p.x, p.y, 420.0, 0.4)
	g.shake = 0.3
	if p.up.mirage > 0:
		k.mirage = MIRAGE.t * p.mods.bdur
		k.decoys = [g.add_decoy(p.x - MIRAGE.dx, p.y, k.mirage), g.add_decoy(p.x + MIRAGE.dx, p.y, k.mirage)]
		return
	if p.up.sand_pit > 0:
		# 화면 위쪽 절반에서 적이 가장 많이 몰린 자리 (없으면 사하 위 150)
		var at := Vector2(p.x, max(40.0, p.y - 150.0))
		var best := 0
		for e in g.foes:
			if e.dead or e.y > g.H * 0.5 or e.y < 0.0: continue
			var n2 := 0
			for f in g.foes:
				if not f.dead and Vector2(f.x - e.x, f.y - e.y).length() < PIT.r * 1.5: n2 += 1
			if e.boss: n2 += 2
			if n2 > best: best = n2; at = Vector2(e.x, e.y)
		k.pit = {"x": at.x, "y": at.y, "t": PIT.t * p.mods.bdur}
		return
	k.storm_t = 3.0 * p.mods.bdur
	k.storms.append({"x": p.x, "y": p.y - 20.0, "t": 0.0})

func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_hit = {}
	k.sand_n = 0
	# 칼날 돌진: 저속 중이고 칼날을 쥐고 있을 때. 그림자 밟기로 이어 달리면 남은 칼날도 따라온다.
	# 저속 여부는 상대 화면에서 한 박자 늦을 수 있어, 자기 기체에서 정하고 상대에게 알린다
	if not p.local: return
	if (k.hold and k.db.is_empty()) or (k.chain > 0 and not k.db.is_empty() and k.db.all(func(s): return s.st == "stay")):
		_dash_blades(g, p)
		g.kit_tell(p, ["db"])

func on_kit(g, p, d: Array) -> void:
	if d[0] != "db": return
	_dash_blades(g, p)
	if p.dash_t <= 0.0: _stay_blades(p)     # 늦게 도착했다: 대시가 이미 끝났으면 바로 남긴다

## 돌진 중 매 프레임: 지나간 길에 모래바람을 남기고, 닿은 적을 한 번씩 벤다 (피해는 g.hurt 가 호스트에서만 준다)
func dash_tick(g, p, k: float) -> void:
	var kit: Dictionary = p.kit
	var want: int = int(k * 5.0) + 1      # 돌진 한 번에 모래바람 다섯 개쯤
	while kit.sand_n < mini(want, 5):
		kit.sand_n += 1
		var q: Vector2 = p.dash_from.lerp(p.dash_to, (kit.sand_n - 0.5) / 5.0)
		g.add_fx("saha-sand", q.x, q.y, p.fx)
	var bl: bool = _blading(kit)
	if bl:
		for b in g.bul:
			if not b.dead and Vector2(b.x - p.x, b.y - p.y).length() < DBLADE.clear + b.b.r:
				g.dash_dodge(p, b)      # 벤 탄도 대시로 피한 탄처럼 게이지가 된다
				g.block_bullet(b)
	for e in g.foes:
		if e.dead or kit.dash_hit.has(e.id): continue
		if Vector2(e.x - p.x, e.y - p.y).length() < (DBLADE.r if bl else DASH_R) + e.r:
			kit.dash_hit[e.id] = true
			g.hurt(e, (SHADOW.dmg if p.up.shadow_step > 0 else DASH_DMG) + (DBLADE.dmg if bl else 0.0), p.idx, "dash")

## 지금 칼날이 대시와 함께 나가고 있는가
func _blading(k: Dictionary) -> bool:
	return not k.db.is_empty() and k.db[0].st == "dash"

func on_dash_end(g, p) -> void:
	var k: Dictionary = p.kit
	if _blading(k):
		_stay_blades(p)
		_throw_held(g, p)
	if p.up.sand_trail > 0: k.trails.append({"a": p.dash_from, "b": p.dash_to, "t": TRAIL.t})
	# 그림자 밟기: 벤 적이 있으면 곧바로 다시 (연속 세 번까지)
	if p.up.shadow_step > 0:
		if not k.dash_hit.is_empty() and k.chain < SHADOW.chain - 1:
			k.chain += 1
			p.dash_cd = SHADOW.cd
		else:
			k.chain = 0

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var tw: Dictionary = p.fx["saha-tornado"]
	var st_t: float = k.get("storm_t", 3.0)
	for st in k.storms:
		var a: float = clamp(st.t * 4.0, 0.0, 1.0) * clamp((st_t - st.t) * 2.0, 0.0, 1.0)
		D.fx_frame(c, tw, D.loop_frame(g, tw), st.x, st.y, 1.0, Color(1, 1, 1, a))
	# 모래 지옥: 회오리 시트를 크게, 바닥에 고리
	if not k.pit.is_empty():
		var pit: Dictionary = k.pit
		var a2: float = clamp(pit.t * 2.0, 0.0, 1.0)
		for j in 3:
			var a0: float = -g.time * 5.0 + j * TAU / 3.0
			D.ring(c, Vector2(pit.x, pit.y), PIT.r * (0.4 + 0.3 * j), Color("ffc24a"), 0.6 * a2, a0, a0 + 2.4, 2.0)
		D.ring(c, Vector2(pit.x, pit.y), PIT.r, Color("c89040"), 0.5 * a2, 0.0, TAU, 1.0)
	# 모래 발자국
	var sd: Dictionary = p.fx["saha-sand"]
	for tr in k.trails:
		for j in 4:
			var q: Vector2 = tr.a.lerp(tr.b, (j + 0.5) / 4.0)
			D.fx_frame(c, sd, D.loop_frame(g, sd, j), q.x, q.y, 1.0, Color(1, 1, 1, 0.45 * clamp(tr.t, 0.0, 1.0)))
	# 표식: 적 위 작은 금빛 점 (표식 수만큼)
	for id in k.marks:
		var e = g._foe_by_id.get(id)
		if e == null or e.dead: continue
		for j in k.marks[id].n:
			D.dot(c, Rect2(roundf(e.x) - 3.0 + j * 3.0, roundf(e.y - e.r) - 5.0, 2, 2), Color("ffd060"), 1.0)
	# 신기루 분신: 반투명 금빛 사하 (본체 그림을 빌려 쓴다)
	if not k.decoys.is_empty():
		var sheet: Dictionary = g.A.chars[p.look].sheet
		var src: Rect2 = g.A.char_src(sheet, g.player_frame(p))
		for dc in k.decoys:
			var wob: float = roundf(sin(g.time * 9.0 + dc.x) * 1.0)
			var a: float = 0.45 * clamp(k.mirage * 2.0, 0.0, 1.0)
			c.draw_texture_rect_region(sheet.tex, g.A.char_dst(sheet, dc.x + wob, dc.y), src, D.tc(Color(1.0, 0.85, 0.45, a)))
	# 저속 중: 두 손에 쥔 칼날. 다음 돌진이 칼날 돌진이라는 표시
	if k.hold and k.db.is_empty():
		var bs: Dictionary = p.fx["saha-blade"]
		for sg in [-1.0, 1.0]: D.fx_frame(c, bs, D.loop_frame(g, bs, 0 if sg < 0.0 else 3), p.x + sg * 15.0, p.y + 1.0, 0.9, Color(1, 1, 1, 1.0 if k.blades.is_empty() else 0.45))
	# 칼날 돌진이 베는 자리
	if _blading(k):
		var dd: float = (p.dash_to - p.dash_from).angle()
		D.ring(c, Vector2(p.x, p.y), DBLADE.clear, Color("ffd060"), 0.8, dd - 1.4, dd + 1.4, 2.0)
	# 도둑의 손: 허리춤 금빛 점 / 그림자 밟기: 짙은 그림자
	for i in k.held:
		D.dot(c, Rect2(roundf(p.x) - 4.0 + i * 2.0, roundf(p.y) + 4.0, 1, 1), Color("ffd060"), 1.0)
	if p.up.shadow_step > 0 and k.chain > 0:
		D.ring(c, Vector2(p.x, p.y + 12.0), 6.0, Color(0, 0, 0), 0.5, 0.0, TAU, 2.0)
