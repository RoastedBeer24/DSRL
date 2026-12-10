# 사하 — 자칼 귀 도적. 네페르와 함께 자란 보물 사냥꾼 (GDD 3.5). 해금 캐릭터. 전투 수치는 초안·임시다.
# 휜 단검을 던지면 앞으로 날아갔다가 사하에게 돌아온다. 가고 올 때 모두 적을 벤다. 저속 중에는 더 멀리 곧게 던진다.
# 대시는 모래바람을 일으키는 돌진이다. 지나가며 닿은 적을 벤다.
# 이펙트는 pixelfx 로 구운 시트다 (fx/dsrl/saha-*.js → assets/fx/. 대시 모래바람은 saha-sand).
extends RefCounted

const D = preload("res://game/run/draw.gd")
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
# 단검 한 자루의 피해 (한 번에 1·2·3자루일 때). 자루가 늘면 한 자루는 조금 약해진다
const DAGGER := [10.5, 9.5, 9.0]
# 돌아오는 칼날 한 번 벨 때의 피해. 가까이 붙었을 때의 덤이라 멀리서 쏘는 단검보다 작게 잡는다 (scripts/balance-sim.gd 의 dps 로 맞춘다)
const BLADE_DMG := 2.0
var stats := {"speed": 166.0, "focus_speed": 76.0, "max_hp": 3, "hit_r": 1.6}
var quotes := {"win": "\"보물은 내 거~ 아, 네페르 몫도 조금은 남겨 둘게.\"", "lose": "\"쳇, 오늘은 운이 없네. 다음엔 털어 간다?\""}
var info := {
	"world": "태양의 사막 하늘",
	"intro": "능글맞은 보물 사냥꾼. 허리에 휜 단검 두 자루를 차고 다닌다. 어릴 적부터 함께 자란 네페르가 태양신의 힘에 홀리자 신전으로 숨어들었다.",
	"trait": "칼날이 가고 오며 두 번 벤다. 적과 사하 사이에 서면 왕복으로 갈아 낸다. 모래바람 돌진으로 적을 뚫고 지나가며 벤다.",
	"skills": [
		["메인 샷", "돌아오는 칼날. 앞으로 날아갔다가 사하에게 돌아오며, 가고 올 때 모두 적을 꿰뚫는다."],
		["서브웨폰", "던지는 단검. 쉬지 않고 날아가 멀리 있는 적까지 따라가 꽂힌다."],
		["버스트", "모래 회오리. 거대한 회오리가 위로 나아가며 탄을 휘감아 지우고 적을 갈아 낸다."],
		["대시", "모래바람 돌진. 모래바람을 일으키며 빠르게 지나가고, 닿은 적을 벤다. 대시 중에는 무적이다."],
	],
}

func upgrades() -> Array:
	return [
		{"id": "blade", "branch": "칼날", "name": "칼날 한 자루 더", "max": 1,
			"desc": func(lv): return "한 번에 칼날 %d자루." % (2 + lv)},
		{"id": "edge", "branch": "칼날", "name": "벼린 날", "max": 3,
			"desc": func(lv): return "칼날 피해 +%d%%." % (10 * lv)},
		{"id": "far", "branch": "칼날", "name": "긴 비행", "max": 2,
			"desc": func(lv): return "칼날이 %d%% 더 멀리 날아간다." % (25 * lv)},
		{"id": "big", "branch": "칼날", "name": "큰 칼날", "max": 1,
			"desc": func(_lv): return "칼날이 커져 더 넓게 벤다."},
		{"id": "catch", "branch": "칼날", "name": "받아치기", "max": 1,
			"desc": func(_lv): return "돌아온 칼날을 받으면 다음 칼날을 더 빨리 던진다."},
		{"id": "coin", "branch": "단검", "name": "단검 한 자루 더", "max": 2,
			"desc": func(lv): return "한 번에 단검 %d자루. 한 자루의 피해는 조금 줄어든다." % (1 + lv)},
		{"id": "luck", "branch": "단검", "name": "행운의 단검", "max": 2,
			"desc": func(lv): return "단검으로 적을 쓰러뜨리면 버스트 게이지 +%d." % (4 * lv)},
		{"id": "graze", "branch": "스침", "name": "날렵한 몸놀림", "max": 2,
			"desc": func(lv): return "탄에 스치면 다음 칼날이 %d%% 빨리 나간다." % (25 * lv)},
		{"id": "charge", "branch": "버스트", "name": "빠른 충전", "max": 2,
			"desc": func(lv): return "버스트 게이지가 %d%% 더 빨리 찬다." % (40 * lv),
			"apply": func(_g, p, lv): p.mods.charge = 1.0 + 0.4 * lv},
		{"id": "twin", "branch": "버스트", "name": "쌍회오리", "max": 1,
			"desc": func(_lv): return "모래 회오리 두 개가 양옆으로 갈라져 나아간다."},
		{"id": "slash", "branch": "대시", "name": "지나가며 베기", "max": 2,
			"desc": func(lv): return "대시한 길을 따라 칼날 %d자루가 남아 돈다." % (2 * lv)},
	]

func init(g, p) -> void:
	p.kit = {"fire_cd": 0.0, "since": 0.0, "coin_cd": 0.0, "n": 0, "blades": [], "storms": [], "haste": 0.0, "dash_hit": {}, "sand_n": 0}
	var k: Dictionary = p.kit
	var fxs: Dictionary = g.A.fx
	k.draw_blade = func(c, s): D.fx_frame(c, fxs["saha-blade"], D.loop_frame(g, fxs["saha-blade"], s.seed), s.x, s.y, s.get("sc", 1.0))
	k.draw_dagger = func(c, s): D.fx_rot(c, fxs["saha-dagger"], D.loop_frame(g, fxs["saha-dagger"], s.seed), s.ang, s.x, s.y)
	k.coin_kill = func(s, e):
		if p.up.luck > 0 and e.hp - s.dmg <= 0.0 and not e.boss: g.gain(p, 4.0 * p.up.luck)
	g.on("graze", func(q, _b):
		if q == p and p.up.graze > 0: k.haste = min(1.0, k.haste + 0.25 * p.up.graze))

## 칼날 하나를 던진다. 칼날은 run 의 탄(shots)으로 넣고, 가고 오는 방향은 여기서 매 갱신 바꾼다.
func _throw(g, p, ang: float) -> void:
	var k: Dictionary = p.kit
	k.n += 1
	var big: bool = p.up.big > 0
	var s := {"x": p.x, "y": p.y - 10.0, "ang": ang, "sp": 380.0, "dmg": BLADE_DMG * (1.0 + 0.1 * p.up.edge), "r": 8.0 if big else 5.5,
		"pen": 99, "sc": 1.4 if big else 1.0, "seed": k.n % 6, "owner": p.idx, "draw": k.draw_blade,
		"out": 0.55 * (1.0 + 0.25 * p.up.far) * (1.3 if p.focus_in else 1.0), "back": false, "life": 3.0}
	g.add_shot(s)
	k.blades.append(s)

func update(g, p, dt: float) -> void:
	var k: Dictionary = p.kit
	# 메인 샷: 돌아오는 칼날
	k.fire_cd -= dt * (1.0 + k.haste)
	k.since += dt
	if not p.firing: k.fire_cd = max(k.fire_cd, 0.0)
	elif k.fire_cd <= 0.0:
		k.fire_cd += 0.32
		k.since = 0.0
		k.haste = 0.0
		var n: int = 2 + p.up.blade
		var fan: float = 0.12 if p.focus_in else 0.42
		for i in n:
			var o: float = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
			_throw(g, p, UP + o * fan * 0.5)
	# 칼날 왕복: 나가는 동안은 감속, 돌아올 때는 사하를 향해 가속
	for s in k.blades:
		if s.dead: continue
		if not s.back:
			s.sp = max(60.0, s.sp - 520.0 * dt)
			if s.t >= s.out:
				s.back = true
				s.skip = {}   # 돌아올 때 같은 적을 한 번 더 벤다
		else:
			var a: float = atan2(p.y - s.y, p.x - s.x)
			s.ang = a
			s.sp = min(520.0, s.sp + 900.0 * dt)
			if Vector2(p.x - s.x, p.y - s.y).length() < 10.0:
				s.dead = true
				# 받아치기: 받으면 다음 던지기가 당겨진다. 던지는 간격은 0.2초보다 짧아지지 않는다
				# (받을 때마다 따로 던지면 칼날이 끝없이 불어난다)
				if p.up.catch > 0 and p.firing: k.fire_cd = min(k.fire_cd, max(0.0, 0.2 - k.since))
	k.blades = k.blades.filter(func(s): return not s.dead)
	# 서브웨폰: 던지는 단검. 기본 공격 몫의 유도형 장거리 탄이라 쉬지 않고 나간다
	k.coin_cd -= dt
	if not p.firing: k.coin_cd = max(k.coin_cd, 0.0)
	elif k.coin_cd <= 0.0:
		k.coin_cd += 0.16
		var n: int = 1 + p.up.coin
		for i in n:
			k.n += 1
			var o: float = i - (n - 1) / 2.0
			g.add_shot({"x": p.x + o * 5.0, "y": p.y - 8.0, "ang": UP + o * 0.18, "sp": 420.0, "dmg": DAGGER[n - 1], "r": 3.5, "turn": 4.0, "range": 420.0,
				"seed": k.n % 4, "owner": p.idx, "draw": k.draw_dagger, "on_hit": k.coin_kill})
	# 버스트 모래 회오리
	for st in k.storms:
		st.t += dt
		st.y -= 70.0 * dt
		st.x = clamp(st.x + st.vx * dt, 20.0, g.W - 20.0)
		if g.auth:
			for b in g.bul:
				if not b.dead and abs(b.x - st.x) < 30.0 and b.y > st.y - 62.0 and b.y < st.y + 24.0: g.clear_bullet(b)
		for e in g.foes:
			if not e.dead and abs(e.x - st.x) < 28.0 + e.r and e.y > st.y - 62.0 - e.r and e.y < st.y + 24.0 + e.r:
				g.hurt(e, 260.0 * dt, p.idx)
	k.storms = k.storms.filter(func(st): return st.t < 3.0 and st.y > -40.0)

## 버스트: 모래 회오리. 사하 앞에서 일어난 회오리가 천천히 위로 나아가며 탄을 휘감아 지우고 적을 갈아 낸다.
func burst(g, p) -> void:
	var k: Dictionary = p.kit
	g.add_fx("burst", p.x, p.y)
	g.clear_ring(p.x, p.y, 420.0, 0.4)
	g.shake = 0.3
	if p.up.twin > 0:
		k.storms.append({"x": p.x, "y": p.y - 20.0, "vx": -40.0, "t": 0.0})
		k.storms.append({"x": p.x, "y": p.y - 20.0, "vx": 40.0, "t": 0.0})
	else:
		k.storms.append({"x": p.x, "y": p.y - 20.0, "vx": 0.0, "t": 0.0})

func on_dash(g, p) -> void:
	var k: Dictionary = p.kit
	k.dash_hit = {}
	k.sand_n = 0
	for i in 2 * p.up.slash:
		var q: Vector2 = p.dash_from.lerp(p.dash_to, (i + 0.5) / (2.0 * p.up.slash))
		k.n += 1
		g.add_shot({"x": q.x, "y": q.y, "ang": UP, "sp": 0.0, "dmg": 60.0, "r": 7.0, "pierce": true, "life": 1.2, "seed": k.n % 6, "owner": p.idx, "draw": k.draw_blade})

## 돌진 중 매 프레임: 지나간 길에 모래바람을 남기고, 닿은 적을 한 번씩 벤다 (피해는 g.hurt 가 호스트에서만 준다)
func dash_tick(g, p, k: float) -> void:
	var kit: Dictionary = p.kit
	var want: int = int(k * 5.0) + 1      # 돌진 한 번에 모래바람 다섯 개쯤
	while kit.sand_n < mini(want, 5):
		kit.sand_n += 1
		var q: Vector2 = p.dash_from.lerp(p.dash_to, (kit.sand_n - 0.5) / 5.0)
		g.add_fx("saha-sand", q.x, q.y)
	for e in g.foes:
		if e.dead or kit.dash_hit.has(e.id): continue
		if Vector2(e.x - p.x, e.y - p.y).length() < DASH_R + e.r:
			kit.dash_hit[e.id] = true
			g.hurt(e, DASH_DMG, p.idx)

func draw_under(c: CanvasItem, g, p) -> void:
	var k: Dictionary = p.kit
	var tw: Dictionary = g.A.fx["saha-tornado"]
	for st in k.storms:
		var a: float = clamp(st.t * 4.0, 0.0, 1.0) * clamp((3.0 - st.t) * 2.0, 0.0, 1.0)
		D.fx_frame(c, tw, D.loop_frame(g, tw), st.x, st.y, 1.0, Color(1, 1, 1, a))
