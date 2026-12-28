# 세계수의 숲의 두 번째 구역 보스: 꿀벌 여왕 멜리사 (GDD 3.8). forest.gd 의 more_bosses 로 이어진다.
# 악역 영애: "오~호호호" 웃음 박자에 맞춰 공격한다. 웃음의 첫 "오~" 가 예고, 뒤따르는 "호·호·호" 세 박에 하나씩 터진다.
#   벌집: 기체 둘레에 벌집판이 내려앉고 위 칸부터 박자마다 꿀이 차오른다(흐린 동안 맞지 않음). 빈 칸이 안전하다. 찬 칸은 굳었다가 터져 꿀이 흘러내린다.
#   일벌 근위대: 잡을 수 있는 일벌 졸개가 대형(열병·쐐기·협공)으로 날아와 자리를 잡고, 박자마다 예고한 길로 돌격한다.
#   꿀 함정과 독침: 꿀 덩이가 떨어질 자리를 보이며 날아가 웅덩이가 되고(밟으면 맞는다), 홀 끝 독침이 조준선 뒤 길게 찌른다.
# 색은 꿀 금·검정·호박. 이펙트는 fx/dsrl/melissa-*.js
#   일벌 melissa-bee(앞모습, 그림은 보스 그리기가 일벌 졸개 자리에), 웃음 박자 melissa-ho(니힐 메아리 -nihil), 꿀 튐 melissa-splash(-nihil),
#   독침 찌르기 melissa-thrust, 일벌이 떨어짐 melissa-beepop, 여왕의 위광 melissa-crown.
# 탄 모양: cell(꿀 칸, gold·violet), honey(꿀 방울, gold·amber), sting(독침, gold·violet), pool(꿀 웅덩이, gold).
# 벌집판의 테두리(x-ml-comb)·독침 창(x-ml-lance)·웅덩이 떨어질 자리·일벌은 보스 그리기(draw_fx)가 직접 그린다. 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "ffc23a"     # 꿀 금 (보스 색, 벌집 테)
const AMBER := "ff9a1a"   # 호박 (독침 조준선)
const INK := "2a1808"     # 검정 줄무늬

# 웃음 박자: "오~"(0) 뒤 "호" 세 번 (초, 웃음 시작에서)
const HO := [0.0, 0.42, 0.72, 1.02]

const K := {
	# 1) 벌집 궁정: 웃음과 함께 기체 둘레에 벌집판(cb_cols × cb_rows, 칸 반지름 cb_R)이 보이고, 위 띠부터 "호" 박자마다 꿀이 차오른다(흐림).
	#    cb_T 초에 꿀이 굳어 맞기 시작하고 cb_hold 초 뒤 터진다. 빈 칸(cb_empty 비율, 기체 가까이에 둘 이상)이 안전하다. 기체가 선 칸은 늘 찬다.
	#    터질 때 cb_drip 칸마다 하나 꿀 방울이 흘러내린다. 터진 뒤 홀 끝에서 독침 부채(st_*)와 꿀 고리
	"cb_iv": 5.4, "cb_first": 0.8, "cb_cols": 15, "cb_rows": 6, "cb_R": 7.4, "cb_empty": 0.3, "cb_T": 1.6, "cb_hold": 0.8, "cb_drip": 3,
	# 깨진 벌집 칸에서 꿀벌: 플레이어가 칸을 지우면 bz_t 초 뒤 그 자리에서 bz_hold 초 맺혔다가 bz_sp 로 기체 쪽. 벌집판 하나에 bz_max 마리까지
	"bz_t": 1.0, "bz_hold": 0.35, "bz_sp": 92.0, "bz_max": 8,
	"st_n": 5, "st_spread": 0.75, "st_sp": 128.0, "st_t": 0.45, "h1_n": 12, "h1_sp": 46.0,
	# 2) 일벌 근위대: 홀을 들면 일벌 bw_n 마리가 위(협공은 양옆)에서 날아와 대형 자리에 선다(bw_in). 웃음 "오~" 뒤 "호" 박자마다
	#    정해진 일벌이 돌격로를 예고(폭 bw_w 띠 bw_aim 초)한 뒤 그 길로 곧게 돌격(bw_sp)해 화면 밖으로 나간다. 잡을 수 있다(forest.gd 의 mlbee).
	#    대형: 열병(위 한 줄 → 곧게 아래로, 바깥부터 짝지어) · 쐐기(기체를 겨눈 V, 마지막 박자에 나란히) · 협공(양옆에서 가로로)
	"bw_iv": 6.6, "bw_first": 0.6, "bw_n": 5, "bw_in": 0.7, "bw_laugh": 1.3, "bw_aim": 0.75, "bw_sp": 280.0, "bw_w": 16.0,
	"h2_iv": 3.3, "h2_n": 10, "h2_sp": 50.0,
	# 3) 꿀 함정과 독침: 꿀 덩이 pd_n 개가 기체 둘레(pd_dist) 세 자리로 날아가(흐림, 떨어질 자리에 점선 고리) 웅덩이가 된다(pd_land 뒤 맞음).
	#    웅덩이는 pd_life 초 남고, 사라지기 pd_warn 초 전에 깜빡인 뒤 꿀 방울 고리(pd_rn)로 터진다.
	#    독침 창: 홀 끝에서 기체로 조준선(ln_t) → 독침 창이 길게 찔렀다 빠진다(ln_life, 폭 ln_w)
	"pd_iv": 5.6, "pd_first": 0.6, "pd_n": 3, "pd_dist": 54.0, "pd_land": 1.1, "pd_life": 3.8, "pd_warn": 0.6, "pd_rn": 6, "pd_rsp": 42.0, "pd_k": 2.6,
	"ln_iv": 2.9, "ln_first": 2.6, "ln_t": 0.75, "ln_life": 0.22, "ln_w": 7.0,
	"h3_iv": 3.8, "h3_n": 10, "h3_sp": 44.0,
	# 바닥(12% 아래) 여왕의 무도회: fc_iv 마다 작은 벌집판(fc_cols × fc_rows) → fc_lance 초 뒤 웃음 세 박에 맞춰 독침 창 셋(따로 조준). 느린 꿀 고리
	"fc_iv": 6.2, "fc_cols": 11, "fc_rows": 5, "fc_lance": 3.1, "fc_gap": 0.32, "fr_iv": 3.2, "fr_n": 10, "fr_sp": 40.0,
	# 겹 1 정찰 일벌(2구역부터): 일벌 하나가 기체 위 L1_dy 를 가로지르며(가로 예고선 L1_t) L1_drop 초마다 독침을 떨군다(맺힘 L1_ghost)
	"L1_iv": 6.4, "L1_first": 3.0, "L1_dy": 86.0, "L1_t": 0.8, "L1_sp": 112.0, "L1_drop": 0.3, "L1_ghost": 0.3, "L1_dsp": 150.0,
	# 겹 2 로열 젤리(3구역): 젤리 덩이가 기체 위쪽으로 떠가 멈추고 깜빡인 뒤 육각형 그대로 벌어지는 꿀 방울 고리(변마다 L2_side 개)로 터진다
	"L2_iv": 7.4, "L2_first": 4.4, "L2_fly": 1.5, "L2_side": 4, "L2_sp": 44.0,
}

# 심도 강화 (g.deep. 임시값)
# 강화 1 뒤바뀌는 벌집: 벌집판이 터지자마자 빈 칸과 찬 칸이 뒤바뀌어 한 번 더 차오른다(웃음과 함께 T 초 흐리게 차고, 굳어 hold 초 뒤 터진다). 처음 빈 칸은 emp 비율로 넉넉히, 주기는 cb_iv 로 늦춘다
# 강화 2 쉬지 않는 근위대: 첫 대형이 돌격하는 동안 gap 초 뒤의 다음 대형이 날아와 이어 돌격한다. 그만큼 주기는 bw_iv 로 늦춘다
const MD := {"T": 1.35, "hold": 0.55, "emp": 0.42, "cb_iv": 7.0, "gap": 1.9, "bw_iv": 10.6}

## 홀 끝 (보스 그림의 금 홀: 몸 왼쪽 위)
static func _scep(e) -> Vector2:
	return Vector2(e.x - 15.0, e.y - 8.0)

static func _low(e) -> bool:
	return e.hp / e.mx < 0.12

## 웃음 "오~호호호": t0 초 뒤 입가에서 "오~"(크게), 이어 HO 박자마다 "호" (금빛 육각 고리가 탁 벌어진다).
## n 은 "호" 개수. nihil 이면 보랏빛 (니힐 메아리, at 자리)
static func _laugh(g, e, t0: float, n := 3) -> void:
	P.later(g, e, t0, func(g2, e2):
		g2.boss_attack(e2)
		g2.sfx("warn", 0.2, 0.35, true)
		g2.efx("melissa-ho", 6.0, -22.0, {"follow": e2.id, "sc": 1.5, "a": 1.0}))
	for i in n:
		P.later(g, e, t0 + HO[i + 1], func(g2, e2):
			g2.efx("melissa-ho", 10.0 + i * 7.0, -26.0 - i * 5.0, {"follow": e2.id, "sc": 0.9 + i * 0.1, "a": 1.0}))

# ══ 벌집 (1페이즈·바닥·니힐 메아리가 같이 쓴다)
## 벌집판: 가운데 c 둘레에 cols × rows 칸(꼭짓점이 양옆인 육각, 반지름 R). 위 띠부터 beats[0..2] 박자에 꿀이 차오르고(흐림) T 초에 굳어
## 맞기 시작한다. hold 초 뒤 터지며 drip 칸마다 하나씩 꿀 방울이 흘러내린다(0 이면 없음). 기체가 선 칸은 늘 차고, 그 둘레에 빈 칸을 둘 이상 남긴다.
## mark 면 벌집판 테두리 표시 광선(보스 그리기가 그린다)
static func comb(g, e, c: Vector2, cols: int, rows: int, R: float, kind: String, beats: Array, T: float, hold: float, drip: int,
		splash: String, mark := true, bees := false, again := 0.0, emp := K.cb_empty) -> void:
	var h: float = sqrt(3.0) * R
	var ox: float = c.x - (cols - 1) * 1.5 * R / 2.0
	var oy: float = c.y - (rows - 1) * h / 2.0 - h / 4.0
	var tp = g.target_for(c.x, c.y)
	var me := Vector2(tp.x, tp.y)
	var cells: Array = []
	var near_i := -1
	var near_d := 1e9
	for col in cols:
		for row in rows:
			var q := Vector2(ox + col * 1.5 * R, oy + row * h + (h / 2.0 if col % 2 == 1 else 0.0))
			if q.x < 5.0 or q.x > g.W - 5.0 or q.y < 100.0 or q.y > g.H - 6.0: continue
			var d: float = q.distance_to(me)
			if d < near_d:
				near_d = d
				near_i = cells.size()
			cells.append({"q": q, "row": row, "full": g.rng.randf() >= emp, "d": d})
	if cells.is_empty(): return
	# 기체 둘레(한두 칸 거리)에 빈 칸이 둘 이상 있게
	var ring: Array = []
	for i in cells.size():
		if i != near_i and cells[i].d > R * 1.2 and cells[i].d < R * 5.2: ring.append(i)
	var empt := 0
	for i in ring:
		if not cells[i].full: empt += 1
	while empt < 2 and not ring.is_empty():
		var j: int = ring.pop_at(g.rng.randi() % ring.size())
		if cells[j].full:
			cells[j].full = false
			empt += 1
	if near_i >= 0 and near_d < R * 1.6: cells[near_i].full = true
	if mark:
		g.beam(ox, oy, 0.0, {"warn": T + hold, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL,
			"style": "x-ml-comb:%d:%d:%.2f:%.2f" % [cols, rows, R, T]})
	var n := 0
	# 깨진 칸에서 꿀벌: 플레이어가 칸을 지우면(버스트·탄 지우기 강화 등) bz_t 초 뒤 그 자리에서 꿀벌 탄. 벌집판 하나에 bz_max 마리까지
	e.v.cbid = e.v.get("cbid", 0) + 1
	var cid: int = e.v.cbid
	var on_clear := func(g3, b):
		if e.dead or e.state != "fight": return
		var cnt: Dictionary = e.v.get("cbee", {})
		if cnt.get(cid, 0) >= K.bz_max: return
		cnt[cid] = cnt.get(cid, 0) + 1
		e.v.cbee = cnt
		var q := Vector2(b.x, b.y)
		P.later(g3, e, K.bz_t, func(g4, e4): _comb_bee(g4, e4, q))
	for cl in cells:
		if not cl.full: continue
		n += 1
		var band: int = mini(2, int(cl.row * 3 / rows))
		var tb: float = beats[band]
		var q: Vector2 = cl.q
		var k: int = n
		P.later(g, e, tb, func(g2, _e2):
			var co := {"ghost": T - tb, "fuse": T - tb + hold, "nopop": true}
			if bees: co["on_clear"] = on_clear
			co["on_fuse"] = func(g3, b):
				if k % 3 == 0: g3.efx(splash, b.x, b.y, {"sc": 0.8, "a": 0.95})
				if drip > 0 and k % drip == 0:
					g3.shoot(b.x, b.y + 4.0, P.DOWN, 18.0, "honey:gold" if kind != "cell:violet" else "sting:violet", {"acc": 2.2, "max": 150.0, "ghost": 0.12})
			g2.shoot(q.x, q.y, P.DOWN, 0.0, kind, co))
	if again <= 0.0: return
	# 심도 강화 1: 터지는 순간 비어 있던 칸이 (위 띠부터) 차오르고, 찼던 칸이 안전한 칸이 된다
	if mark:
		P.later(g, e, T + hold, func(g2, _e2): g2.beam(ox, oy, 0.0, {"warn": again + MD.hold, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL,
			"style": "x-ml-comb:%d:%d:%.2f:%.2f" % [cols, rows, R, again]}))
	for cl in cells:
		if cl.full: continue
		n += 1
		var q: Vector2 = cl.q
		var k: int = n
		var dt0: float = 0.12 * mini(2, int(cl.row * 3 / rows))
		P.later(g, e, T + hold + dt0, func(g2, _e2):
			var co := {"ghost": again - dt0, "fuse": again - dt0 + MD.hold, "nopop": true, "on_fuse": func(g3, b):
				if k % 3 == 0: g3.efx(splash, b.x, b.y, {"sc": 0.8, "a": 0.95})}
			if bees: co["on_clear"] = on_clear
			g2.shoot(q.x, q.y, P.DOWN, 0.0, kind, co))

## 깨진 벌집 칸에서 날아오는 꿀벌: 그 자리에서 날개를 털며 맺혔다가, 좌우로 날갯짓하듯 흔들리며 기체 쪽으로
static func _comb_bee(g, e, q: Vector2) -> void:
	g.efx("melissa-splash", q.x, q.y, {"sc": 0.5, "a": 0.8})
	var tp = g.target_for(q.x, q.y)
	var a: float = atan2(tp.y - q.y, tp.x - q.x)
	P.charged(g, q.x, q.y, a, K.bz_sp, "sting:gold", K.bz_hold, {"no_fx": true, "wa": 0.4, "wf": 9.0})

## 1페이즈 벌집 한 바퀴: 웃음 → 박자마다 꿀이 차오름 → 굳음 → 터짐 → 독침 부채와 꿀 고리
static func _court(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clampf(tp.x, 40.0, g.W - 40.0), clampf(tp.y, 170.0, g.H - 50.0))
	_laugh(g, e, 0.0)
	g.efx("melissa-crown", e.x, e.y, {"sc": 0.6, "a": 0.9})
	var dp: int = g.deep(e)
	var after: float = K.cb_T + K.cb_hold + 0.3
	if dp < 1: comb(g, e, c, K.cb_cols, K.cb_rows, K.cb_R, "cell:gold", [HO[1], HO[2], HO[3]], K.cb_T, K.cb_hold, K.cb_drip, "melissa-splash", true, true)
	else:
		comb(g, e, c, K.cb_cols, K.cb_rows, K.cb_R, "cell:gold", [HO[1], HO[2], HO[3]], K.cb_T, K.cb_hold, K.cb_drip, "melissa-splash", true, true, MD.T, MD.emp)
		_laugh(g, e, K.cb_T + K.cb_hold)
		after += MD.T + MD.hold
	P.later(g, e, after, func(g2, e2): _sting_fan(g2, e2, K.st_n))
	P.later(g, e, after + 0.9, func(g2, e2):
		e2.v.ro = e2.v.get("ro", 0.0) + PI / K.h1_n
		P.charged_ring(g2, e2.x, e2.y, K.h1_n, K.h1_sp, e2.v.ro, "honey:gold", 0.45))

## 독침 부채: 홀 끝에 n 개가 맺혔다가 기체 쪽으로
static func _sting_fan(g, e, n: int) -> void:
	g.boss_attack(e)
	var o := _scep(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = atan2(tp.y - o.y, tp.x - o.x)
	for i in n:
		P.charged(g, o.x, o.y, a + (float(i) / (n - 1) - 0.5) * K.st_spread, K.st_sp, "sting:gold", K.st_t, {"no_fx": i > 0})

static func phase1(g, e) -> void:
	P.run_later(g, e)
	_bee_step(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 56.0, 74.0 + sin(e.pt * 1.1) * 4.0)
	if not e.cd.has("c"): e.cd["c"] = K.cb_first
	if P.tick(g, e, "c", K.cb_iv if g.deep(e) < 1 else MD.cb_iv): _court(g, e)

# ══ 2) 일벌 근위대
## 일벌 하나를 부른다: s0 에서 s1 으로 날아와 선다. go(일벌이 생긴 뒤 초)에 돌격. o 는 돌격 방향 정보
static func _bee(g, e, s0: Vector2, s1: Vector2, go: float, o := {}) -> void:
	var f = g.spawn_enemy("mlbee", s0.x, s0.y, "hold", "forest")
	f.v = {"by": s0.y, "life": 99.0, "st": "in", "s0": s0, "s1": s1, "go": go, "ph": e.phase}.merged(o, true)

## 근위대 호령: 홀을 들어 일벌 bw_n 마리를 대형으로 부르고, bw_laugh 초 뒤 웃음. 웃음의 "호" 박자에 맞춰 돌격한다
static func _guard(g, e) -> void:
	g.boss_attack(e)
	g.sfx("warn", 0.2, 0.5, true)
	g.efx("melissa-crown", e.x, e.y, {"sc": 0.55, "a": 0.9})
	var fm: int = e.v.get("fm", -1) + 1
	e.v.fm = fm
	var L: float = K.bw_laugh
	_laugh(g, e, L)
	var tp = g.target_for(e.x, e.y)
	var beat := func(i: int) -> float: return L + HO[i]
	match fm % 3:
		0:
			# 열병: 위 한 줄로 서서 곧게 아래로. 바깥 둘 → 그 안 둘 → 가운데
			var order := [1, 2, 3, 2, 1]
			for i in K.bw_n:
				var x: float = 27.0 + i * (g.W - 54.0) / (K.bw_n - 1)
				_bee(g, e, Vector2(x, -16.0), Vector2(x, 128.0 + absf(i - 2) * 6.0), beat.call(order[i]), {"fa": P.DOWN})
		1:
			# 쐐기: 기체를 겨눈 V. 마지막 박자에 다 같이, 꼭짓점에서 기체 쪽 한 방향으로 나란히
			var tip := Vector2(clampf(tp.x, 60.0, g.W - 60.0), 152.0)
			var offs := [Vector2(0, 0), Vector2(-26, -16), Vector2(26, -16), Vector2(-52, -32), Vector2(52, -32)]
			for i in K.bw_n:
				var s1: Vector2 = tip + offs[i]
				_bee(g, e, Vector2(s1.x, -16.0), s1, beat.call(3), {"tip": tip})
		_:
			# 협공: 양옆에서 기체 높이 위아래로 서서 가로로. 왼쪽 위 → 오른쪽 아래 → 나머지 둘(가운데 높이 하나는 쉰다)
			var y0: float = clampf(tp.y, 190.0, g.H - 70.0)
			var spots := [[Vector2(-16, y0 - 30), Vector2(16, y0 - 30), 0.0, 1], [Vector2(g.W + 16, y0 + 30), Vector2(g.W - 16, y0 + 30), PI, 2],
				[Vector2(-16, y0 + 30), Vector2(16, y0 + 30), 0.0, 3], [Vector2(g.W + 16, y0 - 30), Vector2(g.W - 16, y0 - 30), PI, 3]]
			for s in spots: _bee(g, e, s[0], s[1], beat.call(s[3]), {"fa": s[2]})

## 돌격 예고: 돌격로를 띠로 보인다 (bw_aim 초 뒤 돌격)
static func _bee_aim(g, f) -> void:
	var a: float
	if f.v.has("fa"): a = f.v.fa
	elif f.v.has("tip"):
		var tip: Vector2 = f.v.tip
		var tp = g.target_for(tip.x, tip.y)
		a = atan2(tp.y - tip.y, tp.x - tip.x)
	else:
		var tp2 = g.target_for(f.x, f.y)
		a = atan2(tp2.y - f.y, tp2.x - f.x)
	f.v.a = a
	f.v.st = "aim"
	P.warn_line(g, f.x, f.v.by, a, K.bw_aim, K.bw_w, COL, 640.0)

## 일벌 졸개를 움직인다 (호스트, 모든 페이즈·바닥·전환이 매 걸음 부른다): 날아와 서기(in) → 예고(aim) → 돌격(run) → 화면 밖이면 사라짐.
## 정찰(scout, 겹 1)은 가로질러 날며 독침을 떨군다. 페이즈가 바뀌거나 바닥이 되면 서 있던 일벌은 위로 빠져나간다(out)
static func _bee_step(g, e) -> void:
	for f in g.foes:
		if f.dead or f.boss or f.key != "mlbee": continue
		var st: String = f.v.get("st", "out")
		if st != "run" and st != "out" and (f.v.get("ph", -1) != e.phase or e.state != "fight" or (_low(e) and st != "scout")):
			st = "out"
			f.v.st = "out"
		match st:
			"in":
				var k: float = clampf(f.t / K.bw_in, 0.0, 1.0)
				var q: Vector2 = Vector2(f.v.s0).lerp(f.v.s1, 1.0 - (1.0 - k) * (1.0 - k))
				f.x = q.x
				f.v.by = q.y
				if f.t >= f.v.go - K.bw_aim: _bee_aim(g, f)
			"aim":
				if f.t >= f.v.go:
					f.v.st = "run"
			"run":
				f.x += cos(f.v.a) * K.bw_sp * g.dt
				f.v.by += sin(f.v.a) * K.bw_sp * g.dt
				if f.x < -24.0 or f.x > g.W + 24.0 or f.v.by < -24.0 or f.v.by > g.H + 24.0:
					f.v.life = 0.0
					f.x = -999.0
			"scout":
				if f.t < f.v.go: continue
				f.x += f.v.dir * K.L1_sp * g.dt
				if f.t >= f.v.nd and f.x > 6.0 and f.x < g.W - 6.0:
					f.v.nd += K.L1_drop
					P.charged(g, f.x, f.v.by + 8.0, P.DOWN, K.L1_dsp, "sting:gold", K.L1_ghost, {"no_fx": true})
				if f.x < -24.0 or f.x > g.W + 24.0:
					f.v.life = 0.0
					f.x = -999.0
			_:
				f.v.by -= 200.0 * g.dt
				if f.v.by < -24.0:
					f.v.life = 0.0
					f.x = -999.0

static func phase2(g, e) -> void:
	P.run_later(g, e)
	_bee_step(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 44.0, 70.0)
	if not e.cd.has("b"): e.cd["b"] = K.bw_first
	var dp: int = g.deep(e)
	if P.tick(g, e, "b", K.bw_iv if dp < 2 else MD.bw_iv):
		_guard(g, e)
		if dp >= 2: P.later(g, e, MD.gap, func(g2, e2): _guard(g2, e2))   # 심도 강화 2: 다음 대형이 쉬지 않고 잇는다
	if P.tick(g, e, "h", K.h2_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.h2_n
		P.charged_ring(g, e.x, e.y, K.h2_n, K.h2_sp, e.v.ro, "honey:amber", 0.5)

# ══ 3) 꿀 함정과 독침
## 꿀 덩이: 기체 둘레 세 자리(삼각형, 기체에서 pd_dist)로 꿀 덩이가 흐리게 날아가 멈추고(떨어질 자리에 점선 고리), 웅덩이가 된다.
## 웅덩이는 pd_life 초 남다가 깜빡인 뒤 꿀 방울 고리로 터진다
static func _puddles(g, e) -> void:
	g.boss_attack(e)
	_laugh(g, e, 0.0, 1)
	var tp = g.target_for(e.x, e.y)
	var a0: float = g.rng.randf() * TAU
	e.v.pk = e.v.get("pk", 0) + 1
	var tag := "Mp%d" % e.v.pk
	var o := Vector2(e.x + 10.0, e.y + 4.0)
	for i in K.pd_n:
		var a: float = a0 + i * TAU / K.pd_n
		var q := Vector2(clampf(tp.x + cos(a) * K.pd_dist, 14.0, g.W - 14.0), clampf(tp.y + sin(a) * K.pd_dist, 140.0, g.H - 14.0))
		var dv: Vector2 = q - o
		var life: float = K.pd_land + K.pd_life
		g.shoot(o.x, o.y, dv.angle(), dv.length() * K.pd_k, "pool:gold", {"acc": -K.pd_k, "max": 0.0, "ghost": K.pd_land, "tag": tag,
			"fuse": life, "nopop": true, "on_fuse": func(g2, b):
				g2.efx("melissa-splash", b.x, b.y, {"a": 1.0})
				P.ring_at(g2, b.x, b.y, K.pd_rn, K.pd_rsp, g2.rng.randf() * TAU, "honey:gold", {"ghost": 0.12})})
		P.later(g, e, K.pd_land - 0.15, func(g2, _e2): g2.efx("melissa-splash", q.x, q.y, {"sc": 1.2, "a": 1.0}))
	P.later(g, e, K.pd_land + K.pd_life - K.pd_warn, func(g2, _e2): g2.morph(tag, {"blink": K.pd_warn}))

## 독침 창: 홀 끝에서 기체로 조준선(t 초, 창 폭만큼 테두리) → 독침 창이 길게 찔렀다 빠진다 (판정이 있는 광선 x-ml-lance, 그림은 보스 그리기)
static func _lance(g, e, t: float) -> void:
	var o := _scep(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = atan2(tp.y - o.y, tp.x - o.x)
	g.beam(o.x, o.y, a, {"warn": t, "life": K.ln_life, "width": K.ln_w, "len": 560.0, "color": AMBER, "style": "x-ml-lance"})
	g.efx("efx-gather-gold", o.x, o.y, {"sp": clampf(0.5 / t, 0.4, 2.0)})
	g.sfx("tick", 0.05, 0.4, true)
	P.later(g, e, t, func(g2, e2):
		g2.boss_attack(e2)
		g2.efx("melissa-thrust", o.x, o.y, {"rot": a, "a": 1.0})
		g2.sfx("dash", 0.05, 0.6, true))

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	_bee_step(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.45) * 40.0, 72.0)
	if not e.cd.has("p"): e.cd["p"] = K.pd_first
	if P.tick(g, e, "p", K.pd_iv): _puddles(g, e)
	if not e.cd.has("l"): e.cd["l"] = K.ln_first
	if P.tick(g, e, "l", K.ln_iv): _lance(g, e, K.ln_t)
	if P.tick(g, e, "h", K.h3_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.h3_n
		P.charged_ring(g, e.x, e.y, K.h3_n, K.h3_sp, e.v.ro, "honey:gold", 0.5)

# ══ 바닥(체력 12% 아래) · 여왕의 무도회
## 위광과 함께 가운데 높이 선다. 작은 벌집판 → 웃음 세 박에 맞춰 독침 창 셋(박마다 그때의 기체를 겨눈다)을 번갈아. 느린 꿀 고리
static func finale(g, e) -> bool:
	if not _low(e): return false
	P.run_later(g, e)
	_bee_step(g, e)
	e.v.pos = Vector2(g.W / 2.0, 66.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		g.efx("melissa-crown", e.x, e.y, {"sc": 1.4, "a": 1.0})
		g.shake = maxf(g.shake, 0.35)
		g.sfx("warn", 0.2, 0.6, true)
		e.cd["fc"] = 1.3
		e.cd["fr"] = 2.4
	if P.tick(g, e, "fc", K.fc_iv):
		var tp = g.target_for(e.x, e.y)
		var c := Vector2(clampf(tp.x, 40.0, g.W - 40.0), clampf(tp.y, 170.0, g.H - 50.0))
		_laugh(g, e, 0.0)
		comb(g, e, c, K.fc_cols, K.fc_rows, K.cb_R, "cell:gold", [HO[1], HO[2], HO[3]], K.cb_T, K.cb_hold * 0.75, 0, "melissa-splash")
		# 독침 창 셋: 박자마다 하나씩 찌른다 (조준은 찌르기 ln_t 초 전)
		_laugh(g, e, K.fc_lance - HO[1])
		for i in 3:
			P.later(g, e, K.fc_lance - HO[1] + HO[i + 1] - K.ln_t, func(g2, e2): _lance(g2, e2, K.ln_t))
	if P.tick(g, e, "fr", K.fr_iv):
		P.charged_ring(g, e.x, e.y, K.fr_n, K.fr_sp, g.rng.randf() * TAU, "honey:amber", 0.5)
	return true

# ══ 구역에 따른 패턴 겹 (타이머 이름은 "L…", 수치는 임시값)
## 벌집판이 깔려 있거나 일벌 대형이 있으면 겹은 쉰다 (타이머도 멈춘다)
static func _busy(g) -> bool:
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-ml-comb"): return true
	for f in g.foes:
		if not f.dead and f.key == "mlbee": return true
	return false

## 겹 1 · 정찰 일벌: 기체 위 L1_dy 높이에 가로 예고선 → 일벌 하나가 한쪽 끝에서 가로질러 날며 L1_drop 초마다 독침을 떨군다. 잡으면 멈춘다
static func melissa_l1(g, e) -> void:
	if _low(e) or _busy(g): return
	if not e.cd.has("L1s"): e.cd["L1s"] = K.L1_first
	if not P.tick(g, e, "L1s", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clampf(tp.y - K.L1_dy, 130.0, g.H - 130.0)
	var dir: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	var x0: float = -16.0 if dir > 0 else g.W + 16.0
	P.warn_line(g, x0, y, 0.0 if dir > 0 else PI, K.L1_t, 4.0, COL, g.W + 40.0)
	g.sfx("tick", 0.05, 0.4, true)
	var f = g.spawn_enemy("mlbee", x0, y, "hold", "forest")
	f.v = {"by": y, "life": 99.0, "st": "scout", "go": K.L1_t, "dir": dir, "nd": K.L1_t + 0.15, "ph": e.phase}

## 겹 2 · 로열 젤리: 젤리 덩이가 기체 위쪽으로 흐리게 떠가 멈추고, 깜빡인 뒤 육각형 그대로 벌어지는 꿀 방울 고리로 터진다
## (변마다 L2_side 개, 변 사이 꼭짓점은 비어 빠져나갈 틈)
static func melissa_l2(g, e) -> void:
	if _low(e) or _busy(g): return
	if not e.cd.has("L2j"): e.cd["L2j"] = K.L2_first
	if not P.tick(g, e, "L2j", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(clampf(tp.x + (g.rng.randf() - 0.5) * 120.0, 40.0, g.W - 40.0), clampf(tp.y - 110.0, 120.0, g.H - 170.0))
	var o := Vector2(e.x, e.y + 6.0)
	var dv: Vector2 = q - o
	e.v.L2k = e.v.get("L2k", 0) + 1
	var tag := "ML2%d" % e.v.L2k
	var rot: float = g.rng.randf() * PI / 3.0
	g.shoot(o.x, o.y, dv.angle(), dv.length() * 2.6, "big:gold", {"acc": -2.6, "max": 0.0, "ghost": K.L2_fly, "tag": tag, "fuse": K.L2_fly,
		"nopop": true, "on_fuse": func(g2, b):
			g2.efx("melissa-splash", b.x, b.y, {"sc": 1.3, "a": 1.0})
			g2.efx("melissa-ho", b.x, b.y, {"a": 0.9})
			var n: int = K.L2_side
			for s in 6:
				var nrm: float = rot + s * PI / 3.0
				for j in n:
					var u: float = (float(j) + 0.5) / n * 2.0 - 1.0
					var off: float = atan(u * tan(PI / 6.0) * 0.9)
					g2.shoot(b.x, b.y, nrm + off, K.L2_sp / cos(off), "honey:gold", {"ghost": 0.1})})
	P.later(g, e, K.L2_fly - 0.5, func(g2, _e2): g2.morph(tag, {"blink": 0.5}))

# ══ 니힐 메아리 (rift.gd 의 _x_melissa 가 부른다): 보랏빛 벌집판 — 기체 둘레 9 × 4 칸에 웃음 박자마다 보랏빛 꿀이 차오르고, 빈 칸이 안전하다
static func echo(g, e, at: Vector2) -> void:
	g.efx("melissa-ho-nihil", at.x, at.y, {"sc": 1.5, "a": 1.0})
	for i in 3: P.later(g, e, HO[i + 1], func(g2, _e2): g2.efx("melissa-ho-nihil", at.x + (i - 1) * 12.0, at.y + 8.0, {"a": 0.9}))
	var tp = g.target_for(at.x, at.y)
	var c := Vector2(clampf(tp.x, 40.0, g.W - 40.0), clampf(tp.y, 170.0, g.H - 50.0))
	comb(g, e, c, 9, 4, K.cb_R, "cell:violet", [HO[1], HO[2], HO[3]], 1.45, 0.5, 0, "melissa-splash-nihil", false)

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자): 벌집판 테두리, 꿀 웅덩이 자리, 일벌 졸개, 독침 창
static func draw_fx(c, g, e) -> void:
	for b in g.beams:
		if b.dead: continue
		if b.style.begins_with("x-ml-comb"): _draw_comb(c, g, b)
	_draw_fill(c, g)
	_draw_pools(c, g)
	_draw_bees(c, g)
	for b in g.beams:
		if not b.dead and b.style == "x-ml-lance": _draw_lance(c, g, b)

## 벌집판: 칸마다 육각 테(꿀 금). 차오르는 동안 박동하며 진해지고, 굳은 뒤에는 또렷하다. 끝날 때 흐려진다
static func _draw_comb(c, g, b) -> void:
	var s: PackedStringArray = b.style.split(":")
	if s.size() < 5: return
	var cols: int = int(s[1])
	var rows: int = int(s[2])
	var R: float = float(s[3])
	var T: float = float(s[4])
	var h: float = sqrt(3.0) * R
	var born: float = clampf(b.t / 0.25, 0.0, 1.0)
	var end: float = clampf((b.warn - b.t) / 0.2, 0.0, 1.0)
	var solid: bool = b.t >= T
	var pulse: float = 0.5 + 0.5 * sin(g.time * 12.0)
	var a: float = (0.3 + 0.25 * clampf(b.t / T, 0.0, 1.0) + 0.12 * pulse) if not solid else 0.75
	a *= born * end
	var col := Color(COL)
	var dark := Color(INK)
	var pts := PackedVector2Array()
	for i in 7: pts.append(Vector2(cos(i * PI / 3.0), sin(i * PI / 3.0)) * (R - 0.4))
	for cc in cols:
		for r in rows:
			var q := Vector2(b.x + cc * 1.5 * R, b.y + r * h + (h / 2.0 if cc % 2 == 1 else 0.0))
			if q.x < 5.0 or q.x > g.W - 5.0 or q.y < 100.0 or q.y > g.H - 6.0: continue
			var poly := PackedVector2Array()
			for p in pts: poly.append(q + p)
			c.draw_polyline(poly, Color(dark, 0.6 * a), 2.6)
			c.draw_polyline(poly, Color(col.lerp(Color.WHITE, 0.25 if solid else 0.0), a), 1.0)

## 차오르는 꿀 칸 (흐린 동안): 칸 아래에서부터 꿀이 차오르는 높이만큼 육각을 채운다. 다 차면 탄(굳은 꿀 칸)이 그 자리를 덮는다
static func _draw_fill(c, g) -> void:
	var cd = g.A.bullets.get("cell:gold")
	if cd == null: return
	var R: float = K.cb_R - 0.6
	var hh: float = R * sqrt(3.0) / 2.0
	var hexv: Array = []
	for i in 6: hexv.append(Vector2(cos(i * PI / 3.0), sin(i * PI / 3.0)) * R)
	var gold := Color(COL)
	for b in g.bul:
		if b.dead or b.t >= b.ghost or not is_same(b.b, cd): continue
		var k: float = clampf(b.t / maxf(b.ghost, 0.01), 0.0, 1.0)
		var top: float = hh - 2.0 * hh * (0.15 + 0.85 * k)
		# 육각을 y >= top 인 쪽만 남긴다 (반평면 자르기)
		var out := PackedVector2Array()
		for i in 6:
			var p0: Vector2 = hexv[i]
			var p1: Vector2 = hexv[(i + 1) % 6]
			var in0: bool = p0.y >= top
			var in1: bool = p1.y >= top
			if in0: out.append(Vector2(b.x, b.y) + p0)
			if in0 != in1:
				var u: float = (top - p0.y) / (p1.y - p0.y)
				out.append(Vector2(b.x, b.y) + p0.lerp(p1, u))
		if out.size() >= 3: c.draw_colored_polygon(out, Color(gold.darkened(0.25), 0.35 + 0.35 * k))
		# 꿀 수면: 출렁이는 밝은 줄
		var w: float = sqrt(maxf(0.0, R * R - top * top * 1.3))
		if w > 1.0: c.draw_line(Vector2(b.x - w * 0.8, b.y + top + 0.5), Vector2(b.x + w * 0.8, b.y + top + 0.5), Color(1.0, 0.95, 0.7, 0.5 + 0.4 * k), 1.0)

## 꿀 웅덩이: 날아가는 동안 떨어질 자리에 점선 고리가 조여 들고, 내려앉은 웅덩이는 둘레가 끈적하게 출렁인다
static func _draw_pools(c, g) -> void:
	var pd = g.A.bullets.get("pool:gold")
	if pd == null: return
	for b in g.bul:
		if b.dead or not is_same(b.b, pd): continue
		if b.t < b.ghost:
			var k: float = clampf(b.t / maxf(b.ghost, 0.01), 0.0, 1.0)
			var q: Vector2 = Vector2(b.x, b.y) + Vector2.from_angle(b.ang) * (b.sp / maxf(-b.acc, 0.1))
			var r: float = lerpf(20.0, 11.0, 1.0 - (1.0 - k) * (1.0 - k))
			for i in 10:
				var a0: float = g.time * 1.6 + i * TAU / 10.0
				c.draw_arc(q, r, a0, a0 + TAU / 20.0, 4, Color(Color(COL), 0.35 + 0.5 * k), 1.0, true)
			c.draw_line(q + Vector2(-3, -3), q + Vector2(3, 3), Color(1, 1, 1, 0.7), 1.0)
			c.draw_line(q + Vector2(-3, 3), q + Vector2(3, -3), Color(1, 1, 1, 0.7), 1.0)
		else:
			var w: float = sin(g.time * 3.0 + b.x * 0.1)
			D.ring(c, Vector2(b.x, b.y + 1.0), 11.0 + w, Color(AMBER), 0.35)

## 일벌 졸개: 빨리 나는 동안에는 가는 쪽으로(그림의 아래가 앞) 돌리고, 서 있을 때는 기체 쪽을 본다. 그림자, 맞으면 하얗게.
## 방향은 위치 변화로 구해 게스트도 같게 그린다
static func _draw_bees(c, g) -> void:
	var s = g.A.fx.get("melissa-bee")
	for f in g.foes:
		if f.dead or f.boss or f.key != "mlbee": continue
		var q := Vector2(roundf(f.x), roundf(f.y))
		var pv: Vector2 = f.v.get("_dp", q)
		var vel: Vector2 = (q - pv) / maxf(g.dt, 0.001)
		f.v["_dp"] = q
		var want: float
		if vel.length() > 60.0: want = vel.angle() - PI / 2.0
		else:
			var tp = g.target_for(f.x, f.y)
			want = (Vector2(tp.x, tp.y) - q).angle() - PI / 2.0
			want = clampf(wrapf(want, -PI, PI), -0.6, 0.6)
		var rot: float = lerp_angle(float(f.v.get("_dr", want)), want, 0.25)
		f.v["_dr"] = rot
		c.draw_set_transform(q + Vector2(0, 12) + D.off, 0.0, Vector2(1.0, 0.35))
		c.draw_circle(Vector2.ZERO, 8.0, Color(0.05, 0.1, 0.02, 0.35))
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		if s == null:
			c.draw_circle(q, 6.0, Color(COL))
			continue
		var mod := Color(1.8, 1.8, 1.8) if f.flash > 0.0 else Color.WHITE
		D.fx_rot(c, s, D.loop_frame(g, s, f.id * 3), rot, q.x, q.y, mod)

## 독침 창: 예고 동안 홀 끝에서 점선 조준선과 창 폭 테두리, 독침이 뒤로 당겨진다(마지막에 깜빡) →
## 찌르면 금 자루(검은 줄무늬)가 순식간에 뻗고 끝에 검은 독침, 빠질 때 흐려진다
static func _draw_lance(c, g, b) -> void:
	var o := Vector2(b.x, b.y)
	var d := Vector2.from_angle(b.ang)
	var n: Vector2 = d.orthogonal() * (b.width / 2.0)
	var gold := Color(COL)
	if b.t < b.warn:
		var k: float = clampf(b.t / maxf(b.warn, 0.01), 0.0, 1.0)
		var on: bool = k < 0.7 or sin(b.t * 60.0) > -0.2
		var al: float = (0.5 + 0.5 * k) * (1.0 if on else 0.35)
		D.lane(c, g, o, b.ang, b.len, b.width, Color(AMBER), al, b.t * 1.3)
		_stinger(c, o - d * (5.0 * k), d, 0.5 + 0.5 * k)
		return
	var u: float = b.t - b.warn
	var L: float = b.len * clampf(u / 0.05, 0.0, 1.0)
	var fade: float = 1.0 - clampf((u / maxf(b.life, 0.01) - 0.55) / 0.45, 0.0, 1.0)
	var tip: Vector2 = o + d * L
	D.strip(c, g.A.fx["strip-sting"], o, b.ang, L, b.width + 1.5, 0.0, Color(1, 1, 1, fade), false, 1.0)
	D.halo(g, o, b.ang, L, b.width + 16.0, gold, 0.45 * fade)
	_stinger(c, tip, d, fade)

## 독침 머리: p 에서 d 쪽으로 뾰족한 검은 가시, 금 테와 흰 끝
static func _stinger(c, p: Vector2, d: Vector2, a: float) -> void:
	var n: Vector2 = d.orthogonal()
	var pts := PackedVector2Array([p + d * 12.0, p + n * 4.5, p - d * 2.0, p - n * 4.5])
	c.draw_colored_polygon(pts, Color(Color(INK), a))
	var rim := pts.duplicate()
	rim.append(pts[0])
	c.draw_polyline(rim, Color(Color(COL), a), 1.0)
	c.draw_line(p + d * 7.0, p + d * 12.0, Color(1, 1, 1, a), 1.0)
	D.dot(c, Rect2(p + d * 11.0 - Vector2(0.5, 0.5), Vector2(1, 1)), Color(COL), 0.5 * a)

var boss := {
	"id": "melissa", "name": "멜리사", "title": "꿀벌 여왕", "color": COL, "music": "boss-melissa",
	# 페이즈별 체력: 같은 세계의 실바와 비슷하다 (임시값. 2페이즈는 일벌에게 화력이 나뉘어 조금 짧게)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["벌집 궁정", "일벌 근위대", "꿀 함정과 독침"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 정찰 일벌, 3구역 + 로열 젤리
	"layers": [func(g, e): melissa_l1(g, e), func(g, e): melissa_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	# 페이즈 전환(무적) 동안 일벌이 멈춰 서 있지 않고 위로 빠져나가게
	"shift_step": func(g, e): _bee_step(g, e),
}
