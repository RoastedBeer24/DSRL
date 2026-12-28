# 용암 용의 둥지: 화산 속 용의 둥지 하늘. 보스는 화룡 이그나 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

var id := "dragon"
var name := "용암 용의 둥지 하늘"
var final := false
var music := "world-dragon"
var bg := ["1e0806", "3a100a", "5a1c0e", "ffb050"]
var enemies := {
	"a": {"spr": "salamander", "hp": 9.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 122.0, "flame:orange")},
	"b": {"spr": "magma", "hp": 58.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.2): P.ring(g, e, 10 + 2 * g.zone, 36.0, e.t, "big:orange", {"acc": 1.0, "max": 110.0})},
	"c": {"spr": "scaleknight", "hp": 20.0, "r": 8.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.5, 108.0, "rice:red", {"bounce": 1}),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.4, "flame:orange")},
	# 불사조 수인이 날개에서 떨궈 내는 불사조 새끼 (졸개. 잡을 수 있다). 웨이브에는 나오지 않는다
	# 크림힐트가 기체 곁에 박는 말뚝 (웨이브에는 안 나온다. 부수면 사슬이 풀린다). 그림은 크림힐트 그리기 (kriemhild.gd _draw_stake). 체력은 임시값
	"kr_stake": {"spr": "skadiwolf", "hp": 60.0, "r": 10.0, "score": 80, "nocontact": true},
	"chick": {"spr": "firechick", "hp": 24.0, "r": 7.0, "score": 150, "fire": func(g, e): chick_tick(g, e)},
}

const COL := "ff7a2e"

# ── 화염 숨결: 고개를 한쪽에서 반대쪽으로 돌리며 불길을 내뿜는다. 내뿜는 쪽이 번갈아 바뀌고 사이에 숨을 고른다
static func breath(g, e, dur: float, rest: float, arc: float, iv: float, sp: float, kind: String) -> void:
	var cyc: float = dur + rest
	var k: int = int(e.pt / cyc)
	var t: float = fmod(e.pt, cyc)
	if t > dur: return
	if t < g.dt * 1.5:
		g.boss_attack(e)
		# 이펙트: 내뿜는 동안 입가에서 불길이 일렁인다 (보스를 따라간다)
		g.efx("efx-dragon-maw", 0.0, 6.0, {"follow": e.id, "dur": dur, "a": 0.9, "sc": 1.3})
	if P.tick(g, e, "br", iv):
		var s: float = -1.0 if k % 2 == 0 else 1.0
		var a: float = P.DOWN + s * arc * (1.0 - 2.0 * t / dur)
		g.shoot(e.x, e.y + 6.0, a, sp, kind)

# ── 심도 강화 (g.deep. 임시값)
# 강화 1 잔불: 숨결이 한 번 쓸 때마다 em_u 의 때에(숨결 진행 0~1) 그 줄기가 기체 높이 근처의 바닥에 불씨를 떨구고, 불씨는 em_t 초 뒤 em_h 높이로 솟는다. br_iv: 그만큼 성기게 한 숨결 간격
# 강화 2 되도는 불꽃: 외로운 불꽃이 포효(turn0 초부터 turn 초마다) 때마다 도는 방향을 바꾼다. tell 초 전부터 번쩍인다
const GD := {"br_iv": 0.084, "em_u": [0.28, 0.41, 0.5, 0.59, 0.72], "em_t": 1.0, "em_h": 66.0, "em_w": 14.0, "em_life": 0.4, "em_y": [26.0, -14.0, 34.0, -20.0, 20.0],
	"turn0": 3.0, "turn": 5.0, "tell": 0.8}

## 잔불 (강화 1): 숨결 줄기가 지나간 바닥에 불씨가 남아 타다가(예고 띠), 짧은 불기둥으로 솟는다
static func breath_embers(g, e, dur: float, rest: float, arc: float, sp: float) -> void:
	P.run_later(g, e)
	var cyc: float = dur + rest
	var t: float = fmod(e.pt, cyc)
	if t < g.dt * 1.5: e.v.em = 0
	var i: int = e.v.get("em", 0)
	if t > dur or i >= GD.em_u.size() or t < GD.em_u[i] * dur: return
	e.v.em = i + 1
	var s: float = -1.0 if int(e.pt / cyc) % 2 == 0 else 1.0
	var a: float = P.DOWN + s * arc * (1.0 - 2.0 * GD.em_u[i])
	var tp = g.target_for(e.x, e.y)
	var y: float = clampf(tp.y + GD.em_y[i], 210.0, g.H - 14.0)
	var d: float = (y - 24.0 - e.y - 6.0) / sin(a)
	var x: float = e.x + cos(a) * d
	if x < 10.0 or x > g.W - 10.0: return
	P.later(g, e, minf(d / sp, 2.2), func(g2, _e2):   # 불길이 그 자리를 지날 때 불씨가 떨어진다
		g2.efx("efx-dragon-ash", x, y - 2.0, {"a": 0.9})
		g2.shoot(x, y - 4.0, -P.DOWN, 0.0, "flame:orange", {"ghost": 99.0, "fuse": GD.em_t, "nopop": true})
		g2.beam(x, y, -P.DOWN, {"warn": GD.em_t, "life": GD.em_life, "width": GD.em_w, "len": GD.em_h, "color": COL, "style": "fire"}))
	P.later(g, e, minf(d / sp, 2.2) + GD.em_t, func(g2, _e2): g2.efx("efx-dragon-erupt", x, y, {"sc": 0.8}))

# 용암 분화(2페이즈) 수치: 운석이 기체 x 에서 비끼는 최소·추가 폭, 용암 수면에서 띄울 높이
const IG2 := {"mx_min": 30.0, "mx_add": 45.0, "my_floor": 80.0, "ring": 8, "m_iv": 1.8}   # m_iv: 운석 간격(용암이 차 공간이 좁다). ring: 운석 불꽃 수 (바닥에 붙은 기체가 빠질 틈)

# ── 운석: 하늘에서 떨어져 내려 정한 자리에서 터진다. 떨어지는 동안은 하늘 위라 맞지 않고(흐림),
#    떨어질 자리에 불빛이 모여 어디서 터질지 알려 준다. 맞는 것은 터지며 퍼지는 불꽃뿐
static func meteor(g, tx: float, ty: float, n: int) -> void:
	var t := 1.3
	g.efx("efx-gather-orange", tx, ty, {"sp": 0.5 / t, "sc": 1.2})   # 이펙트: 떨어질 자리 (예고)
	g.shoot(tx, -6.0, P.DOWN, (ty + 6.0) / t, "big:orange", {"ghost": t, "fuse": t, "on_fuse": func(g2, b):
		g2.efx("efx-dragon-blast", b.x, b.y)   # 이펙트: 운석이 터진다
		g2.shake = maxf(g2.shake, 0.12)
		P.ring_at(g2, b.x, b.y, n, 64.0, g2.rng.randf() * TAU, "flame:orange", {"ghost": 0.12})})

## 용암에서 솟는 불기둥 (용암 수면에서 위로)
static func pillar(g, x: float) -> void:
	g.beam(x, g.floor_y() + 6.0, -P.DOWN, {"warn": 0.85, "life": 0.45, "width": 12.0, "len": 230.0, "color": COL, "style": "fire"})

## 양옆에서 조여 오는 불의 벽
static func walls(g, sp: float, life: float, style := "fire", col := COL) -> void:
	for sx in [-1.0, 1.0]:
		var x: float = 6.0 if sx < 0 else g.W - 6.0
		g.beam(x, -10.0, P.DOWN, {"warn": 0.8, "life": life, "width": 14.0, "len": 520.0, "vx": -sx * sp, "color": col, "style": style})

var boss := {
	"id": "igna", "name": "이그나", "title": "화룡", "color": COL, "music": "boss-igna",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 30], "r": 16.0, "score": 5000,
	"phase_names": ["화염 숨결", "용암 분화", "외로운 불꽃"],
	# 구역 겹 (2구역 +1, 3구역 +2): 용의 발톱, 화룡의 그림자
	"layers": [func(g, e): igna_claw(g, e), func(g, e): igna_flyover(g, e)],
	"lava": [1],      # 이 페이즈에서는 아래에서 용암이 차올라 내려갈 수 있는 곳이 줄어든다
	"lava_h": 130.0,
	"phases": [
		# 1) 좌우를 번갈아 쓸어 가는 화염 숨결 + 벽에 한 번 튕기는 비늘
		func(g, e):
			var dp: int = g.deep(e)
			breath(g, e, 1.8, 1.0, 1.05, 0.075 if dp < 1 else GD.br_iv, 118.0, "flame:orange")
			if dp >= 1: breath_embers(g, e, 1.8, 1.0, 1.05, 118.0)   # 심도 강화 1: 쓸고 간 자리의 잔불이 솟는다
			if P.tick(g, e, "b", 2.2): P.fan(g, e, P.aim(g, e), 4, 1.3, 92.0, "rice:red", {"bounce": 1}),
		# 2) 용암 분화 (용암이 차오른다): 기체 근처로 떨어지는 운석 + 용암에서 솟는 불기둥
		func(g, e):
			if P.tick(g, e, "m", IG2.m_iv):
				g.boss_attack(e)
				var tp = g.target_for(e.x, e.y)
				# 운석은 기체 x 에서 IG2.mx_min 이상 비껴, 용암 위 IG2.my_floor 보다 높은 곳에서 터진다
				# (바닥에 붙은 기체 바로 위에서 터져 피할 곳이 없던 일을 막는다)
				var side: float = 1.0 if g.rng.randf() < 0.5 else -1.0
				var tx: float = tp.x + side * (IG2.mx_min + g.rng.randf() * IG2.mx_add)
				if tx < 20.0 or tx > g.W - 20.0: tx = tp.x - side * (IG2.mx_min + g.rng.randf() * IG2.mx_add)
				tx = clamp(tx, 20.0, g.W - 20.0)
				meteor(g, tx, clamp(tp.y - 50.0 - g.rng.randf() * 40.0, 130.0, g.floor_y() - IG2.my_floor), IG2.ring)
			if P.tick(g, e, "p", 2.3):
				var tp2 = g.target_for(e.x, e.y)
				var x1: float = clamp(tp2.x, 10.0, g.W - 10.0)
				var x2: float = clamp(tp2.x + (70.0 if g.rng.randf() < 0.5 else -70.0), 10.0, g.W - 10.0)
				pillar(g, x1)
				pillar(g, x2)
				e.v.pe = e.pt + 0.85      # 이펙트: 불기둥이 솟는 순간 용암이 분출한다
				e.v.px = [x1, x2]
			if e.v.has("pe") and e.pt >= e.v.pe:
				e.v.erase("pe")
				for x in e.v.px: g.efx("efx-dragon-erupt", x, g.floor_y() - 4.0, {"sc": 1.4})
			if P.tick(g, e, "r", 1.3): P.ring(g, e, 12, 54.0, e.t, "flame:gold"),
		# 3) 외로운 불꽃: 이그나 둘레를 혼자 도는 불꽃 하나(그림)가 지나가며 불씨를 흩뿌려 나선이 된다.
		#    양옆 불의 벽이 조여 올 때마다 날개를 펴고 포효한다. 체력이 바닥나면 불꽃이 둘로 갈라지고 운석이 떨어진다
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			e.v.pos = Vector2(g.W / 2, 92.0)
			if not low and P.tick(g, e, "w", 5.0):
				g.boss_attack(e)
				g.efx("efx-dragon-wings", 0.0, 0.0, {"follow": e.id, "sc": 1.4})   # 이펙트: 날개를 펴고 포효하면 벽이 솟는다
				g.shake = maxf(g.shake, 0.25)
				walls(g, LONE.wall_sp, LONE.wall_life)
				# 포효의 불꽃 고리: 이그나 둘레에 맺혔다가(예고) 퍼진다
				g.efx("efx-gather-red", e.x, e.y, {"sp": 0.5 / LONE.roar_t, "sc": 1.4})
				P.charged_ring(g, e.x, e.y, LONE.roar_n, LONE.roar_sp, e.pt * 0.7, "flame:red", LONE.roar_t, {"no_fx": true})
				e.v.ww = e.pt
			lone_sparks(g, e)
			var dp: int = g.deep(e)   # 심도 강화 2: 포효할 때마다 불꽃이 반대로 돈다
			if low and not e.v.has("split"):
				e.v.split = true
				g.boss_attack(e)
				g.efx("efx-dragon-blast", e.x, e.y, {"sc": 1.3})   # 이펙트: 외로운 불꽃이 둘로 갈라진다
			# 두 겹 나선: 한 불꽃에서 빠르기가 다른 두 발이 같은 각도로 나가 두 줄로 벌어진다
			if P.tick(g, e, "s", LONE.iv if not low else LONE.iv_low):
				for k in (2 if low else 1):
					var q: Vector2 = lone_flame(e, e.pt, low, k, dp)
					var a: float = atan2(q.y - e.y, q.x - e.x)
					g.shoot(q.x, q.y, a, LONE.sp1, "flame:gold" if k == 0 else "flame:orange")
					g.shoot(q.x, q.y, a, LONE.sp2, "flame:gold" if k == 0 else "flame:orange")
			lone_embers(g, e, low)
			if low and P.tick(g, e, "m", 2.2):
				var tp = g.target_for(e.x, e.y)
				meteor(g, clamp(tp.x, 20.0, g.W - 20.0), clamp(tp.y - 70.0, 140.0, 380.0), 8),
	],
	"draw": func(c, g, e): igna_draw(c, g, e),
}

# ── 외로운 불꽃 (3페이즈): 이그나 둘레를 도는 불꽃. 자리는 페이즈 시간으로만 정해 게스트도 같은 그림을 그린다
const LONE := {"r": 30.0, "w": 2.85, "w_low": 2.64,   # 도는 반지름·각속도 (임시값)
	"iv": 0.15, "iv_low": 0.19, "sp1": 76.0, "sp2": 54.0,   # 두 겹 나선: 쏘는 간격, 빠른 줄·느린 줄 빠르기
	"emb_n": 5, "emb_n_low": 3, "emb_sp": 46.0,            # 기체 쪽을 지날 때 떨구는 불씨 수(갈라진 뒤에는 불꽃마다)·첫 빠르기
	"wall_sp": 22.0, "wall_life": 3.0,                     # 조여 오는 불의 벽
	"roar_n": 14, "roar_sp": 62.0, "roar_t": 0.5,          # 포효의 불꽃 고리: 수·빠르기·맺힘
	"spark_iv": 0.4}                                       # 벽 안쪽 불똥 간격

## 기체 쪽을 지나는 순간 불꽃이 불씨를 떨군다. 불씨는 잠깐 멈췄다가(예고) 기체를 노려 다시 날아간다
static func lone_embers(g, e, low: bool) -> void:
	var tp = g.target_for(e.x, e.y)
	var ap: float = atan2(tp.y - e.y, tp.x - e.x)
	for k in (2 if low else 1):
		var q: Vector2 = lone_flame(e, e.pt, low, k, g.deep(e))
		var d: float = angle_difference(atan2(q.y - e.y, q.x - e.x), ap)
		var key: String = "ed%d" % k
		var prev: float = e.v.get(key, d)
		e.v[key] = d
		if lone_dir(e.pt, low, g.deep(e)) < 0.0:   # 반대로 도는 동안은 거꾸로 센다
			d = -d
			prev = -prev
		# 불꽃이 기체 쪽 각도를 넘어서는 순간 (각속도가 양수라 d 가 음에서 양으로 바뀐다)
		if not (prev < 0.0 and d >= 0.0 and absf(prev) < 1.0): continue
		var n: int = LONE.emb_n if not low else LONE.emb_n_low
		for i in n:
			var a: float = ap + (float(i) / max(1, n - 1) - 0.5) * 1.6
			g.shoot(q.x, q.y, a, LONE.emb_sp, "flame:red", {"halt": 0.4, "hold": 0.4, "halt_aim": true, "ghost": 0.2, "acc": 0.6, "max": 100.0})
		g.efx("efx-dragon-ash", q.x, q.y, {"a": 0.8})   # 이펙트: 불꽃이 손을 뻗듯 불씨를 흩뿌린다

## 조여 오는 불의 벽 안쪽 가장자리에서 안쪽으로 천천히 튀는 불똥 (벽이 켜져 있는 동안만)
static func lone_sparks(g, e) -> void:
	if not e.v.has("ww"): return
	var t: float = e.pt - e.v.ww
	if t > 0.8 + LONE.wall_life - 0.2:
		e.v.erase("ww")
		return
	if t < 0.8 or not P.tick(g, e, "ws", LONE.spark_iv): return
	var y: float = 140.0 + g.rng.randf() * (g.floor_y() - 180.0)
	for sx in [-1.0, 1.0]:
		var wx: float = 6.0 + LONE.wall_sp * t + 11.0   # 벽 가운데 + 반폭 + 조금
		var x: float = wx if sx < 0 else g.W - wx
		var a: float = (0.0 if sx < 0 else PI) + (g.rng.randf() - 0.5) * 0.8
		g.shoot(x, y, a, 30.0 + g.rng.randf() * 10.0, "flame:orange", {"ghost": 0.2})

## 도는 방향 (심도 강화 2: 포효할 때마다 뒤집힌다. 불꽃이 갈라진 뒤에는 포효가 없어 그대로)
static func lone_dir(tm: float, low: bool, dp: int) -> float:
	if dp < 2 or low: return 1.0
	return 1.0 if int((tm + GD.turn - GD.turn0) / GD.turn) % 2 == 0 else -1.0

static func lone_ang(tm: float, low: bool, dp: int) -> float:
	if dp < 2 or low: return tm * (LONE.w_low if low else LONE.w)
	return pingpong(tm + GD.turn - GD.turn0, GD.turn) * LONE.w

static func lone_flame(e, tm: float, low: bool, k: int, dp := 0) -> Vector2:
	var a: float = lone_ang(tm, low, dp) + k * PI
	return Vector2(e.x, e.y) + Vector2(cos(a), sin(a)) * LONE.r

## 그리기 (보기용): 도는 불꽃 + 지나온 호의 불길
static func igna_draw(c: CanvasItem, g, e) -> void:
	if e.state != "fight" or e.phase != 2 or e.dead: return
	var tm: float = e.pt if g.auth else e.st
	var low: bool = e.hp / e.mx < 0.12
	var dp: int = g.deep(e)
	var dir: float = lone_dir(tm, low, dp)
	# 강화 2: 포효하며 방향을 바꾸기 직전, 불꽃이 부풀고 흰 고리가 불꽃의 길로 조여든다
	var tell: float = clampf((fmod(tm + GD.turn - GD.turn0, GD.turn) - GD.turn + GD.tell) / GD.tell, 0.0, 1.0) if dp >= 2 and not low else 0.0
	if tell > 0.0: D.ring(c, Vector2(e.x, e.y), lerpf(LONE.r + 26.0, LONE.r, tell), Color("fff0c8"), 0.9 * tell, 0.0, TAU, 1.5)
	for k in (2 if low else 1):
		var a: float = lone_ang(tm, low, dp) + k * PI
		var ctr := Vector2(e.x, e.y)
		if dir > 0.0:
			D.ring(c, ctr, LONE.r, Color("ff7a2e"), 0.55, a - 1.4, a - 0.05, 2.5)
			D.ring(c, ctr, LONE.r, Color("ffd070"), 0.8, a - 0.5, a, 1.5)
		else:
			D.ring(c, ctr, LONE.r, Color("ff7a2e"), 0.55, a + 0.05, a + 1.4, 2.5)
			D.ring(c, ctr, LONE.r, Color("ffd070"), 0.8, a, a + 0.5, 1.5)
		var q: Vector2 = lone_flame(e, tm, low, k, dp)
		var fl: float = 0.5 + 0.5 * sin(g.time * 23.0 + k) + 3.0 * tell
		c.draw_circle(q, 5.5 + fl, Color(1.0, 0.48, 0.18, 0.85))
		c.draw_circle(q, 3.5, Color(1.0, 0.85, 0.45))
		D.ring(c, q, 6.0 + fl, Color("ff9a3a"), 0.7, 0.0, TAU, 1.5)
		D.dot(c, Rect2(q - Vector2(1.5, 1.5), Vector2(3, 3)), Color(1, 1, 0.9), 0.8)

# 두 번째·세 번째 구역 보스: 황금룡 아우렐리아 (aurelia.gd), 용살자 크림힐트 (kriemhild.gd). 구역마다 이그나와 함께 무작위로 하나가 나온다
var more_bosses := [preload("res://game/content/worlds/aurelia.gd").new().boss, preload("res://game/content/worlds/kriemhild.gd").new().boss]

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "용암 용의 둥지",
	"phase": func(g, e):
		# 기체 둘레로 쏟아지는 운석
		if P.tick(g, e, "d1", 1.2):
			var tp = g.target_for(e.x, e.y)
			meteor(g, clamp(tp.x + (g.rng.randf() - 0.5) * 120.0, 20.0, g.W - 20.0), clamp(tp.y - 40.0 - g.rng.randf() * 60.0, 130.0, 400.0), 9),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 화산 거북 수인: 연기 표식 자리로 용암이 떨어지고, 몸을 말아 굴러간다
static func turtle_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "m", 2.5):   # 화산탄 간격 1.7 → 2.5 (사용자: 화산탄이 잦아 과함. 임시값)
		g.boss_attack(e)
		g.efx("efx-dragon-erupt", 0.0, -14.0, {"follow": e.id, "sc": 1.1})   # 이펙트: 등의 화산이 화산탄을 뿜어 올린다
		var tp = g.target_for(e.x, e.y)
		for k in 2:
			meteor(g, clamp(tp.x + (g.rng.randf() - 0.5) * 110.0, 20.0, g.W - 20.0), clamp(tp.y - 30.0 - g.rng.randf() * 50.0, 140.0, g.H - 40.0), 8)
	if P.tick(g, e, "r", 5.5): _roll(g, e)

static func turtle_2(g, e) -> void:
	P.run_later(g, e)
	# 연쇄 분화: 기체 쪽으로 한 칸씩 다가오는 분화 표식
	if P.tick(g, e, "c", 3.2):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var a: float = atan2(tp.y - e.y, tp.x - e.x)
		for k in 5:
			var d: float = 70.0 + k * 50.0
			var x: float = clamp(e.x + cos(a) * d, 12.0, g.W - 12.0)
			var y: float = clamp(e.y + sin(a) * d, 100.0, g.H - 12.0)
			P.later(g, e, k * 0.3, func(g2, _e2):
				# 이펙트: 빛이 모였다가 그 자리에서 용암이 분출한다 (기본 터짐 대신)
				g2.efx("efx-gather-orange", x, y, {"sp": 0.5 / 0.8})
				P.mark(g2, x, y, 0.8, "flame:orange", func(g3, mx, my):
					g3.efx("efx-dragon-erupt", mx, my + 6.0, {"sc": 0.8})
					P.ring_at(g3, mx, my, 8, 56.0, k * 0.4, "flame:orange", {"ghost": 0.12}), false))
	if P.tick(g, e, "r", 6.0): _roll(g, e)
	if P.tick(g, e, "f", 1.6): P.fan(g, e, P.aim(g, e), 3, 0.4, 100.0, "big:orange")

## 구르기: 반대쪽 끝으로 굴러가며 뒤에 느린 바위를 남긴다 (다음 자리가 표식)
static func _roll(g, e) -> void:
	var x: float = 40.0 if e.x > g.W / 2 else g.W - 40.0
	P.mark(g, x, e.y, 0.8, "big:orange", func(_g2, _x, _y): pass)
	P.later(g, e, 0.8, func(_g2, e2):
		e2.v.pos = Vector2(x, e2.y)
		e2.v.move_k = 2.5)
	for k in 6:
		P.later(g, e, 0.9 + k * 0.22, func(g2, e2):
			g2.efx("efx-dragon-ash", e2.x, e2.y + 10.0, {"a": 0.7})   # 이펙트: 구르며 화산재가 인다
			g2.shoot(e2.x, e2.y + 8.0, P.DOWN + (g2.rng.randf() - 0.5) * 0.6, 44.0, "big:orange"))

# 불사조 수인: 빛나는 깃털이 맺혔다가 부채로, 다시 타오르는 고리
static func phoenix_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "f", 1.8):
		g.boss_attack(e)
		g.efx("efx-dragon-wings", 0.0, 0.0, {"follow": e.id})   # 이펙트: 불꽃 날개를 펼친다 (기본 모임 빛 대신)
		P.charged_fan(g, e, P.aim(g, e), 9, 1.3, 104.0, "flame:gold", 0.5, {"no_fx": true})
	# 재생의 고리: 퍼지다 멈춰 맺힌 뒤 기체를 향해 다시 출발
	if P.tick(g, e, "r", 2.6): P.ring(g, e, 12, 80.0, e.t, "flame:orange", {"halt": 0.7, "hold": 0.6, "halt_aim": true})

static func phoenix_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "ch", CHICK.call): _chicks(g, e)
	# 불꽃 자취: 날아다니며 지나간 자리에 불씨를 남긴다 (잠시 멈췄다 기체를 노린다)
	if P.tick(g, e, "mv", 2.2): e.v.pos = Vector2(40.0 + g.rng.randf() * (g.W - 80.0), 60.0 + g.rng.randf() * 60.0)
	# 불씨는 멈춰 있는 동안 달아올라(acc) 다시 출발할 때는 45 로 날아간다 (20 으로 기어 다니며 화면에 쌓이던 일을 막는다)
	if P.tick(g, e, "t", 0.3): g.shoot(e.x, e.y, P.DOWN, 20.0, "flame:red", {"halt": 0.3, "hold": 1.0, "halt_aim": true, "ghost": 0.3, "acc": 0.9, "max": 45.0})
	if P.tick(g, e, "f", 2.2):
		g.boss_attack(e)
		g.efx("efx-dragon-wings", 0.0, 0.0, {"follow": e.id})   # 이펙트: 불꽃 날개
		P.charged_fan(g, e, P.aim(g, e), 7, 1.0, 110.0, "flame:gold", 0.5, {"no_fx": true})

# 불사조 새끼 (졸개): 불사조 수인이 날개를 털면 불씨에서 깨어나 날아 나온다. 기체 위쪽에서 팔랑이며 날다가
# 빛이 모이면(예고) 기체를 노려 작은 불꽃 셋을 뱉는다. 수명이 다하면 재로 돌아가며 불씨 몇 개를 흩뿌린다
const CHICK := {"call": 4.6, "n": 2, "max": 4, "life": 9.0, "iv": 2.0, "warn": 0.55}   # 임시값 (체력은 enemies.chick)

static func _chicks(g, e) -> void:
	var have := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "chick": have += 1
	var n: int = mini(CHICK.n, CHICK.max - have)
	if n <= 0 or not g.summon_ok(): return
	g.boss_attack(e)
	g.efx("efx-dragon-wings", 0.0, 0.0, {"follow": e.id})   # 이펙트: 날개를 털어 불씨를 떨군다
	for i in n:
		var s: float = -1.0 if i % 2 == 0 else 1.0
		var to := Vector2(clamp(e.x + s * (50.0 + g.rng.randf() * 50.0), 24.0, g.W - 24.0), clamp(e.y + 70.0 + g.rng.randf() * 60.0, 130.0, 230.0))
		var f = g.spawn_enemy("chick", e.x + s * 14.0, e.y + 6.0, "hold", "dragon")
		f.v = {"by": e.y + 6.0, "life": CHICK.life, "to": to, "ph": g.rng.randf() * TAU}
		f.cd["f"] = CHICK.iv * (0.7 + 0.3 * i)
		g.efx("efx-dragon-ash", e.x + s * 14.0, e.y + 6.0, {"a": 0.8})   # 이펙트: 불씨에서 깨어난다

## 불사조 새끼의 한 걸음 (호스트)
static func chick_tick(g, e) -> void:
	var to: Vector2 = e.v.to
	var wob := Vector2(sin(e.t * 1.7 + e.v.ph) * 26.0, sin(e.t * 2.9 + e.v.ph) * 8.0)
	e.x = lerp(e.x, clamp(to.x + wob.x, 12.0, g.W - 12.0), min(1.0, g.dt * 2.5))
	e.v.by = lerp(float(e.v.by), to.y + wob.y, min(1.0, g.dt * 2.5))
	if e.t < 0.9: return
	if P.tick(g, e, "f", CHICK.iv) and not e.v.has("fz"):
		e.v.fz = e.t + CHICK.warn
		g.efx("efx-gather-orange", 0.0, 0.0, {"follow": e.id, "sp": 0.5 / CHICK.warn, "sc": 0.7})   # 이펙트: 부리에 불이 모인다 (예고)
	if e.v.has("fz") and e.t >= e.v.fz:
		e.v.erase("fz")
		var a: float = P.aim(g, e)
		for j in 3: g.shoot(e.x, e.y + 4.0, a + (j - 1) * 0.22, 96.0, "flame:gold")
	if e.t >= e.v.life - 0.05 and not e.v.has("ash"):
		e.v.ash = true
		g.efx("efx-dragon-ash", e.x, e.y, {"a": 0.9})   # 이펙트: 재로 돌아간다
		P.ring_at(g, e.x, e.y, 4, 40.0, g.rng.randf() * TAU, "flame:red", {"ghost": 0.15})

# ══ 구역에 따른 패턴 겹: 깊은 구역에서 나오면 페이즈 패턴 위에 함께 돈다 (docs/ARCHITECTURE.md '구역에 따른 패턴 겹')
# 겹은 자기 타이머·이름("L…")만 쓰고 e.v.pos 를 건드리지 않는다. 바닥 패턴(체력 12% 아래) 중에는 쉰다
const LY := {"claw": 4.4, "flyover": 6.2, "boulder": 4.8, "rebirth": 5.0}   # 겹 주기(초, 임시값)

## 이그나 겹 1 · 용의 발톱: 기체 곁을 비스듬히 긋는 발톱 자국 셋(34px 간격 예고선) → 가는 불꽃 광선.
## 기체는 처음에 두 자국 사이에 있다. 기울기는 매번 좌우가 바뀐다
static func igna_claw(g, e) -> void:
	if e.hp / e.mx < 0.12: return
	# 용암 분화(2페이즈): 불기둥 예고 중에는 발톱이 기다렸다가, 불기둥이 솟은 직후에 긋는다
	# (불기둥을 피해 옆으로 움직이는 순간 사선 발톱에 걸리던 일을 막는다)
	var lava: bool = e.phase == 1
	if lava and (e.v.has("pe") or e.cd.get("p", 0.0) < 1.0) and e.cd.get("L1c", LY.claw * 0.6) - g.dt <= 0.0: return
	if not P.tick(g, e, "L1c", LY.claw): return
	e.v.L1s = -e.v.get("L1s", 1.0)
	var a: float = P.DOWN + e.v.L1s * (0.62 + g.rng.randf() * 0.25)
	var dir := Vector2.from_angle(a)
	var nrm := Vector2(-dir.y, dir.x)
	var tp = g.target_for(e.x, e.y)
	# 기체는 두 자국 사이(가운데에서 17px 비낌). 용암 페이즈에서는 비낌을 고정해 가만히 있어도 안전 폭이 남는다
	var off: float = 17.0 if lava else 17.0 + (g.rng.randf() - 0.5) * 18.0
	var c: Vector2 = Vector2(tp.x, tp.y) + nrm * off * (1.0 if g.rng.randf() < 0.5 else -1.0)
	for k in 3:
		var m: Vector2 = c + nrm * (k - 1) * 34.0
		var s0: Vector2 = m - dir * 320.0
		g.beam(s0.x, s0.y, a, {"warn": 0.95, "life": 0.3, "width": 7.0, "len": 640.0, "color": "ffb050"})
	# 이펙트: 발톱 자국이 할퀴어지는 자리에 불티 (보기용)
	g.efx("efx-layer-igna-claw", c.x, c.y, {"rot": a, "sp": 1.0})

## 이그나 겹 2 · 화룡의 그림자: 기체 위로 가로 예고선(날아갈 길)이 깜빡인 뒤, 그 줄을 한쪽 끝에서 다른 끝으로 훑으며 불씨가 떨어진다.
## 떨어지지 않는 틈(54px)이 기체 근처에 하나 있다. 방향은 번갈아 바뀐다
static func igna_flyover(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L2f", LY.flyover): return
	e.v.L2d = -e.v.get("L2d", 1.0)
	var ltr: bool = e.v.L2d > 0.0
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y - 76.0, 130.0, g.floor_y() - 80.0)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 80.0, 30.0, g.W - 30.0)
	P.warn_line(g, -4.0 if ltr else g.W + 4.0, y, 0.0 if ltr else PI, 1.0, 10.0, "ffb050", g.W + 8.0)
	g.efx("efx-gather-gold", gx, y, {"sp": 0.5})   # 이펙트: 틈 자리에 금빛 (불씨가 떨어지지 않는 곳)
	for k in 14:
		var x: float = 10.0 + k * 19.2
		if not ltr: x = g.W - x
		if abs(x - gx) < 27.0: continue
		P.later(g, e, 1.0 + k * 0.07, func(g2, _e2):
			if k % 3 == 0: g2.efx("efx-dragon-ash", x, y, {"a": 0.8})   # 이펙트: 지나간 자리에 재가 흩날린다
			g2.shoot(x, y, P.DOWN, 34.0, "flame:red", {"acc": 1.6, "max": 150.0}))

## 화산 거북 수인 겹 · 튕기는 바위: 양옆 벽을 향한 굴러갈 길(예고 띠) → 벽에 두 번 튕기며 내려오는 바위 둘
static func turtle_boulder(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1b", LY.boulder): return
	var ex: float = e.x
	var ey: float = e.y
	var tilt: float = 0.85 + g.rng.randf() * 0.25
	for s in [-1.0, 1.0]:
		var a: float = P.DOWN + s * tilt
		var ln: float = ((g.W - 4.0 - ex) if s > 0.0 else (ex - 4.0)) / sin(tilt)
		P.warn_line(g, ex, ey, a, 0.8, 14.0, "d86a30", ln)
		P.later(g, e, 0.8, func(g2, _e2):
			g2.efx("efx-dragon-ash", ex, ey + 8.0, {"a": 0.8})   # 이펙트: 바위가 굴러 나가며 재
			g2.shoot(ex, ey, a, 104.0, "big:orange", {"bounce": 2}))

## 불사조 수인 겹 · 재 속의 부활: 기체 위쪽 가로줄에 재 무더기 넷이 쌓이고(맺힘) 1.1초 뒤 불새로 깨어나 기체를 노려 세 갈래
static func phoenix_rebirth(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1r", LY.rebirth): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y - 96.0, 130.0, g.H - 90.0)
	var x0: float = 34.0 + g.rng.randf() * 24.0
	for k in 4:
		var x: float = x0 + k * 66.0
		if Vector2(x - tp.x, y - tp.y).length() < 50.0: continue
		g.efx("efx-dragon-ash", x, y + 4.0, {"a": 0.9})   # 이펙트: 재가 쌓인다
		P.mark(g, x, y, 1.1 + k * 0.12, "flame:red", func(g2, mx, my):
			g2.efx("efx-dragon-wings", mx, my, {"sc": 0.6})   # 이펙트: 재에서 불새가 날개를 편다
			var p = g2.target_for(mx, my)
			var aa: float = atan2(p.y - my, p.x - mx)
			for j in 3: g2.shoot(mx, my, aa + (j - 1) * 0.26, 92.0, "flame:gold", {"ghost": 0.12}), false)

var midbosses := [
	{"id": "turtle", "name": "화산 거북 수인", "title": "등에 화산을 진 거북", "color": "d86a30",
		"phase_t": [20, 24], "r": 13.0, "score": 2000, "phase_names": ["화산탄", "연쇄 분화"],
		"layers": [func(g, e): turtle_boulder(g, e)],
		"phases": [func(g, e): turtle_1(g, e), func(g, e): turtle_2(g, e)]},
	{"id": "phoenix", "name": "불사조 수인", "title": "다시 타오르는 날개", "color": "ff8a40",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["타오르는 깃털", "불꽃 자취"],
		"layers": [func(g, e): phoenix_rebirth(g, e)],
		"phases": [func(g, e): phoenix_1(g, e), func(g, e): phoenix_2(g, e)]},
]
