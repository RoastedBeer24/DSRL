# 히든 구역: 삼켜진 갈래의 틈 (용의 둥지가 흔들린 갈래). 히든 보스 균열의 우로보로스.
# 원래의 우로보로스는 균열과 상관없이 순수하게 강한 용왕(서열 1위)이고 느긋한 한량이다.
# 이 갈래의 우로보로스는 균열에 침식되어 반쯤 미쳤고, 모든 것을 집어삼켜 무(無)로 되돌리려 한다 (docs/STORY.md 7.2).
# 갈림길(game/scenes/fork.gd)에서 균열의 근원 대신 고르는 마지막 구역. 조건은 아래 hidden (index.gd hidden_open): 니힐을 8번 쓰러뜨린 뒤부터.
# 패턴은 '제 꼬리를 문 뱀 + 삼키는 검은 구멍':
# 1 꼬리를 문 고리(기체를 둘러싼 뱀 고리가 소용돌이치며 조여 온다, 마주 보는 틈 둘) · 2 삼키기(검은 구멍으로 빨려 드는 세 갈래 소용돌이 벽 + 트림) ·
# 3 되뱉기(삼킨 것을 다른 자리에 열린 구멍에서 기체 쪽으로 뱉는다 + 조이는 고리) · 4 무(無)로(화면 양옆과 아래가 지워져 좁아진다 + 소용돌이 + 고리) ·
# 바닥: 제 꼬리를 삼킨다(무가 한 번 더 조이고, 고리와 되뱉기가 빨라진다).
# 대시로 다 풀리지 않게 하는 장치 셋:
#   삼킨 자리: 대시가 끝나는 자리에 검은 표식이 맺히고 늦게 숨결이 터진다(대시마다, 사람마다 dp_cd 초에 한 번).
#   빨아들임: 삼키기 페이즈 내내 구멍이 기체를 끌어당기고, 구멍 둘레는 대시 봉인 구역이다.
#   대시 봉인: 무(無) 페이즈부터 gp_iv 초마다 용왕이 크게 숨을 들이켜 화면 전체에서 대시를 봉인하고 입 쪽으로 끌어당긴다(예고 gp_warn 초).
#   조이는 고리는 두 겹으로 와서 대시 한 번으로 넘을 수 없다.
# 모든 공격은 먼저 보인다(고리 자리와 틈, 구멍이 열리는 테, 무가 번지는 띠, 맺혔다 나가는 숨결).
# 색은 검정·보라(균열)·바랜 금. 수치는 모두 임시값.
# 그림은 보스가 직접 그린다: "x-" 모양 광선(x-coil 고리 예고, x-hole 구멍, x-void 무)을 보고 그리므로 게스트도 같은 그림을 그린다 (ARCHITECTURE '코옵').
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

var id := "rift_dragon"
var name := "삼켜진 갈래의 틈"
var final := true
# 히든 세계: after 보스를 after_n 번 쓰러뜨렸고, 이번 판에 sway 세계를 지나오지 않았으면 갈림길에 나온다 (코옵은 조건 없이)
var hidden := {"after": "nihil", "after_n": 8, "sway": "dragon"}
var music := "boss-ouroboros_rift"   # 웨이브 없이 바로 보스라 처음부터 보스 곡
var bg := ["050308", "0e0716", "1c0e2a", "b47aff"]
var enemies := {}
# 갈림길 카드 글 (아직 만나지 않았으면 hint, 만난 뒤에는 hint_known). orbs: 틈 둘레를 도는 두 빛의 색
var fork := {"name": "삼켜진 갈래의 틈", "col": "b47aff", "orbs": ["b47aff", "c8a24a"],
	"hint": "지나오지 않은 둥지 하나가 흔들린다. 틈 너머에는 하늘이 없다. 무언가가 먹어 치운 자리만 있다.",
	"hint_known": "제 꼬리까지 삼킨 용왕이 빈 하늘 한가운데에서 웃고 있다. 아직 삼키지 않은 것이 남았다면서."}

const VIO := "b47aff"     # 균열 보라 (보스 색)
const GOLD := "c8a24a"    # 바랜 금
const INK := Color(0.02, 0.0, 0.05)
# 탄 색으로 하는 일을 나눈다: 보라 = 고리(조여 오는 뱀 고리·트림·균열 조각), 푸른색 = 구멍으로 빨려 드는 소용돌이, 금색 = 기체를 겨눈 숨결
const SHOT := "flame:gold"

const K := {
	# 조이는 고리(꼬리를 문 뱀): 기체 둘레(가운데는 화면 안으로 당겨 잡는다) 반지름 co_r 에 예고 고리와 틈이 co_warn 초 보인 뒤,
	#    뱀 비늘 탄 co_n 발(마주 보는 틈 둘, 각 co_gap 발은 비움)이 소용돌이치며(co_swirl) co_sp 로 조여 온다. 가운데를 스쳐 지난 뒤 co_past 초면 사라진다
	"co_iv": 3.9, "co_first": 1.2, "co_warn": 1.0, "co_r": 116.0, "co_n": 40, "co_gap": 6, "co_sp": 40.0, "co_swirl": 0.14, "co_past": 0.8, "co_r2": 34.0,
	# 삼킨 자리: 대시가 끝나는 자리에 dp_warn 초 표식 → 그 자리에 dp_hold 초 머무는 검은 덩이 + 숨결 고리 dp_n 발
	"dp_cd": 1.0, "dp_warn": 0.55, "dp_hold": 0.5, "dp_n": 12, "dp_sp": 62.0,
	# 빨아들임(삼키기): 구멍 쪽으로 초당 pl_push, 구멍 둘레 pl_nd 크기 네모는 대시 봉인
	"pl_push": 30.0, "pl_nd": 120.0,
	# 대시 봉인(무 페이즈·바닥): gp_iv 초마다 gp_warn 초 예고 → gp_life 초 동안 화면 전체 대시 봉인 + 입 쪽으로 gp_push
	"gp_iv": 7.0, "gp_first": 3.0, "gp_warn": 1.2, "gp_life": 2.8, "gp_push": 34.0,
	# 숨결: 맺혔다 나가는 보라 불꽃 부채(기체 쪽) + 맺혔다 퍼지는 균열 조각 고리
	"br_iv": 1.8, "br_first": 0.6, "br_n": 7, "br_spread": 0.62, "br_sp": 96.0, "br_t": 0.45,
	"rg_iv": 2.4, "rg_n": 12, "rg_sp": 50.0, "rg_t": 0.45,
	# 2) 삼키기: 검은 구멍(hole)으로 화면 가장자리에서 탄이 빨려 든다. ar_n 갈래가 ar_rot(rad/s)로 돌고, ar_turn 초마다 잠깐 쉬었다(ar_rest) 반대로 돈다.
	#    쉬는 동안 구멍이 번쩍이고 트림한다(bl_n 발 고리, bl_sp). 탄은 구멍에 닿으면 사라진다
	"hole": Vector2(135.0, 206.0), "hole_r": 15.0, "ar_iv": 0.14, "ar_n": 4, "ar_rot": 0.36, "ar_sp": 70.0, "ar_turn": 6.5, "ar_rest": 1.0,
	"bl_n": 14, "bl_sp": 58.0, "ar_first": 1.4,
	"sh_iv": 2.2, "sh_n": 5, "sh_spread": 0.5, "sh_sp": 88.0,
	# 3) 되뱉기: 뱉는 구멍이 sp_spots 중 기체에서 적당히 먼 자리에 sp_warn 초 열렸다가, 기체 쪽으로 부채(sp_n 발)를 sp_k 번 뱉고(sp_gap) 고리(sp_rn)
	"sp_iv": 2.8, "sp_first": 0.9, "sp_warn": 1.0, "sp_n": 6, "sp_spread": 1.0, "sp_sp": 84.0, "sp_k": 3, "sp_gap": 0.24, "sp_rn": 10, "sp_rsp": 46.0,
	"sp_near": 78.0, "co3_iv": 5.4, "co3_first": 2.2,
	# 4) 무(無)로: 화면 양옆 vd_w, 아래 vd_h 가 vd_warn 초 번지다 지워진다(닿으면 피해). 보스 가슴의 구멍으로 두 갈래 소용돌이, 숨결, 고리
	"vd_w": 44.0, "vd_h": 58.0, "vd_warn": 1.7, "ar4_n": 2, "ar4_rot": 0.36, "br4_iv": 2.2, "co4_iv": 5.0, "co4_first": 3.0, "co4_r": 102.0,
	# 바닥(체력 12% 아래): 무가 한 번 더 조인다(vf_w·vf_h). 고리와 되뱉기가 alt_iv 초마다 번갈아 나온다(겹치지 않게)
	"vf_w": 60.0, "vf_h": 84.0, "alt_iv": 2.4,
}
# 뱉는 구멍이 열리는 자리 (기체에서 가장 먼 순으로 고르되, 직전 자리는 피한다)
const SPOTS := [Vector2(42.0, 300.0), Vector2(228.0, 300.0), Vector2(42.0, 176.0), Vector2(228.0, 176.0), Vector2(135.0, 400.0)]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

## 보이기만 하는 표시 광선 (맞지 않는다. 보스 그리기가 모양을 보고 그린다)
static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": VIO, "style": style}.merged(o, true))

## 가슴의 구멍(무 페이즈의 소용돌이가 빨려 드는 곳)과 입(숨결이 나가는 곳). 그림(ouroboros_rift-sheet)에 맞춘 자리
const MAW_Y := -17.0
const MOUTH_Y := -31.0
static func maw(e) -> Vector2:
	return Vector2(e.x, e.y + MAW_Y)

# ══ 조이는 고리
## 기체 둘레에 고리가 예고된 뒤 뱀 비늘 탄이 소용돌이치며 조여 온다. r 반지름, vertical 이면 틈을 위아래 쪽으로만 낸다(무가 번진 뒤)
static func coil(g, e, r: float, vertical := false) -> void:
	g.boss_attack(e, "attack")
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clampf(tp.x, 126.0, 144.0), clampf(tp.y, 196.0, 330.0))
	var ga: float = g.rng.randf() * TAU
	if vertical: ga = (PI / 2.0 if g.rng.randf() < 0.5 else -PI / 2.0) + g.rng.randf_range(-0.5, 0.5)
	var half: float = PI * K.co_gap / K.co_n
	_marker(g, c.x, c.y, ga, K.co_warn, "x-coil", {"len": r, "width": half * 100.0})
	e.v.ck = int(e.v.get("ck", 0)) + 1
	var sw: float = K.co_swirl * (1.0 if e.v.ck % 2 == 0 else -1.0)
	P.later(g, e, K.co_warn, func(g2, _e2):
		for i in K.co_n:
			var th: float = TAU * i / K.co_n
			if absf(angle_difference(th, ga)) < half or absf(angle_difference(th, ga + PI)) < half: continue
			var q: Vector2 = c + Vector2.from_angle(th) * r
			if q.x < -14.0 or q.x > g2.W + 14.0 or q.y < -14.0 or q.y > g2.H + 14.0: continue
			g2.shoot(q.x, q.y, th + PI + sw, K.co_sp, "voidbig:violet", {"ghost": 0.3, "tag": "coil", "fuse": r / K.co_sp + K.co_past, "nopop": true})
			# 바깥 겹: 반 칸 어긋나 조금 늦게 조여 온다 (대시 한 번으로 두 겹을 다 넘지 못한다)
			var th2: float = th + PI / K.co_n
			var r2: float = r + K.co_r2
			var q2: Vector2 = c + Vector2.from_angle(th2) * r2
			if q2.x < -14.0 or q2.x > g2.W + 14.0 or q2.y < -14.0 or q2.y > g2.H + 14.0: continue
			g2.shoot(q2.x, q2.y, th2 + PI + sw, K.co_sp, "void:violet", {"ghost": 0.3, "tag": "coil", "fuse": r2 / K.co_sp + K.co_past, "nopop": true}))

# ══ 대시를 노리는 장치
## 호스트: 대시 사건을 한 번만 구독한다. 대시가 끝나는 자리에 표식 → 늦게 터지는 숨결
static func watch_dash(g, e) -> void:
	if e.v.has("dw"): return
	e.v.dw = true
	g.on("dash", func(p, _b):
		if not g.auth or e.dead or e.state != "fight" or p == null: return
		var key: String = "dp%d" % p.idx
		if g.time - float(e.v.get(key, -99.0)) < K.dp_cd: return
		e.v[key] = g.time
		var q: Vector2 = p.dash_to
		P.mark(g, q.x, q.y, K.dp_warn, "voidbig:violet", func(g2, x2, y2):
			g2.shoot(x2, y2, P.DOWN, 0.0, "voidbig:violet", {"fuse": K.dp_hold, "nopop": true})
			var off: float = g2.rng.randf() * TAU
			for i in K.dp_n:
				g2.shoot(x2, y2, off + i * TAU / K.dp_n, K.dp_sp, "flame:violet", {"ghost": 0.08})
			g2.efx("efx-rift-exhale", x2, y2, {"sc": 0.6})))

## 대시 봉인: 크게 숨을 들이켜 화면 전체에서 대시를 봉인하고 입 쪽으로 끌어당긴다
static func gulp(g, e) -> void:
	g.boss_attack(e, "attack2")
	var m: Vector2 = maw(e)
	g.beam(-10.0, g.H / 2.0, 0.0, {"warn": K.gp_warn, "life": K.gp_life, "width": g.H + 20.0, "len": g.W + 20.0, "color": VIO,
		"style": "x-gulp", "noflash": true, "deny": "pull", "push": K.gp_push, "to": m, "nodash": true})
	g.efx("efx-rift-inhale", 0.0, MAW_Y, {"follow": e.id, "sc": 1.4})
	g.sfx("warn", 0.2, 0.35, true)

## 빨아들임: 구멍 h 쪽으로 끌고, 둘레는 대시 봉인 (페이즈가 바뀌면 광선이 지워진다)
static func suction(g, h: Vector2) -> void:
	g.beam(-10.0, g.H / 2.0, 0.0, {"warn": 0.6, "life": 9999.0, "width": g.H + 20.0, "len": g.W + 20.0, "color": VIO,
		"style": "x-pull", "noflash": true, "deny": "pull", "push": K.pl_push, "to": h})
	g.beam(h.x - K.pl_nd / 2.0, h.y, 0.0, {"warn": 0.6, "life": 9999.0, "width": K.pl_nd, "len": K.pl_nd, "color": VIO,
		"style": "x-nodash", "noflash": true, "deny": "dash"})

# ══ 숨결
static func breath(g, e) -> void:
	g.boss_attack(e, "attack2")
	var m := Vector2(e.x, e.y + MOUTH_Y)
	var tp = g.target_for(m.x, m.y)
	var a: float = atan2(tp.y - m.y, tp.x - m.x)
	for i in K.br_n:
		P.charged(g, m.x, m.y, a + (float(i) / (K.br_n - 1) - 0.5) * K.br_spread, K.br_sp, SHOT, K.br_t, {"no_fx": i != K.br_n / 2})

# ══ 삼키기
## 구멍 h 에서 th 쪽으로 뻗은 선이 화면 가장자리(조금 바깥)와 만나는 점
static func _edge(g, h: Vector2, th: float) -> Vector2:
	var d := Vector2.from_angle(th)
	var t := 1e9
	if d.x > 0.001: t = minf(t, (g.W + 12.0 - h.x) / d.x)
	elif d.x < -0.001: t = minf(t, (-12.0 - h.x) / d.x)
	if d.y > 0.001: t = minf(t, (g.H + 12.0 - h.y) / d.y)
	elif d.y < -0.001: t = minf(t, (-12.0 - h.y) / d.y)
	return h + d * t

## 구멍 h 로 빨려 드는 소용돌이: n 갈래, 각 갈래의 지금 방향에서 한 발씩. 탄은 구멍 테두리에서 사라진다
static func arms(g, e, h: Vector2, n: int, rot: float) -> void:
	# 도는 방향: ar_turn 초 돌고 ar_rest 초 쉰 뒤 반대로
	var cyc: float = K.ar_turn + K.ar_rest
	var k: int = int(e.pt / cyc)
	var t: float = fmod(e.pt, cyc)
	if t > K.ar_turn:
		if int(e.v.get("belched", -1)) != k:
			e.v.belched = k
			belch(g, e, h)
		return
	e.v.sa = e.v.get("sa", -PI / 2.0) + rot * g.dt * (1.0 if k % 2 == 0 else -1.0)
	if not P.tick(g, e, "ar", K.ar_iv): return
	for i in n:
		var th: float = e.v.sa + TAU * i / n
		var q: Vector2 = _edge(g, h, th)
		var dist: float = q.distance_to(h) - K.hole_r
		g.shoot(q.x, q.y, th + PI, K.ar_sp, "void:blue", {"fuse": dist / K.ar_sp, "nopop": true, "tag": "arm"})

## 트림: 구멍이 번쩍인 뒤(쉬는 시간의 앞쪽) 고리를 뱉는다
static func belch(g, e, h: Vector2) -> void:
	_marker(g, h.x, h.y, 0.0, K.ar_rest * 0.7, "x-belch", {"len": K.hole_r})
	P.later(g, e, K.ar_rest * 0.7, func(g2, _e2):
		P.ring_at(g2, h.x, h.y, K.bl_n, K.bl_sp, g2.rng.randf() * TAU, "big:violet", {"ghost": 0.15})
		g2.efx("efx-rift-exhale", h.x, h.y, {"sc": 0.9}))

# ══ 되뱉기
## 뱉는 구멍이 열렸다가 기체 쪽으로 부채를 뱉고 고리를 남긴다
static func spit(g, e) -> void:
	g.boss_attack(e, "attack3")
	var tp = g.target_for(e.x, e.y)
	var best := -1
	var bd := -1.0
	for i in SPOTS.size():
		if i == int(e.v.get("si", -1)): continue
		var d: float = SPOTS[i].distance_to(Vector2(tp.x, tp.y))
		if d > bd:
			bd = d
			best = i
	e.v.si = best
	var q: Vector2 = SPOTS[best]
	var dur: float = K.sp_warn + K.sp_k * K.sp_gap + 0.3
	_marker(g, q.x, q.y, 0.0, dur, "x-hole", {"len": 13.0, "width": 2.0})
	# 삼킨 것이 넘어간다: 보스 입에서 구멍 쪽으로 빛이 빨려 드는 이펙트
	g.efx("efx-rift-inhale", 0.0, MAW_Y, {"follow": e.id, "sc": 0.8})
	for j in K.sp_k:
		P.later(g, e, K.sp_warn + j * K.sp_gap, func(g2, e2):
			var t2 = g2.target_for(q.x, q.y)
			var a: float = atan2(t2.y - q.y, t2.x - q.x)
			for i in K.sp_n:
				g2.shoot(q.x, q.y, a + (float(i) / (K.sp_n - 1) - 0.5) * K.sp_spread + (0.07 if j % 2 else 0.0), K.sp_sp, SHOT))
	P.later(g, e, K.sp_warn + K.sp_k * K.sp_gap, func(g2, _e2):
		P.ring_at(g2, q.x, q.y, K.sp_rn, K.sp_rsp, g2.rng.randf() * TAU, "void:violet"))

# ══ 무(無)로
## 화면 양옆(폭 w)과 아래(높이 h)가 지워진다. 예고 warn 초 뒤부터 페이즈가 끝날 때까지 판정
static func void_in(g, w: float, h: float, warn: float) -> void:
	var o := {"warn": warn, "life": 9999.0, "color": VIO, "style": "x-void", "noflash": true}
	g.beam(w / 2.0, -20.0, P.DOWN, o.merged({"width": w, "len": g.H + 40.0}))
	g.beam(g.W - w / 2.0, -20.0, P.DOWN, o.merged({"width": w, "len": g.H + 40.0}))
	g.beam(-20.0, g.H - h / 2.0, 0.0, o.merged({"width": h, "len": g.W + 40.0}))
	g.sfx("warn", 0.2, 0.35, true)

## 바닥: 제 꼬리를 삼킨다
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 78.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e, "attack4")
		void_in(g, K.vf_w, K.vf_h, K.vd_warn)
		g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.3})
		g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["alt"] = 1.2
		e.cd["gp"] = 2.5
	arms(g, e, maw(e), K.ar4_n, K.ar4_rot)
	if P.tick(g, e, "gp", K.gp_iv - 1.5): gulp(g, e)
	if P.tick(g, e, "alt", K.alt_iv):
		e.v.fk = int(e.v.get("fk", 0)) + 1
		if e.v.fk % 2: spit_in(g, e)
		else: coil(g, e, K.co4_r, true)
	return true

## 무가 번진 뒤의 되뱉기: 구멍은 남은 자리 안쪽(기체 반대편 옆)에만 열린다
static func spit_in(g, e) -> void:
	g.boss_attack(e, "attack3")
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(84.0 if tp.x > g.W / 2 else g.W - 84.0, clampf(tp.y + g.rng.randf_range(-30.0, 30.0), 170.0, 330.0))
	if q.distance_to(Vector2(tp.x, tp.y)) < K.sp_near: q.y = clampf(q.y - 90.0, 150.0, 330.0)
	var dur: float = K.sp_warn + 2 * K.sp_gap + 0.3
	_marker(g, q.x, q.y, 0.0, dur, "x-hole", {"len": 12.0, "width": 2.0})
	for j in 2:
		P.later(g, e, K.sp_warn + j * K.sp_gap, func(g2, _e2):
			var t2 = g2.target_for(q.x, q.y)
			var a: float = atan2(t2.y - q.y, t2.x - q.x)
			for i in 5: g2.shoot(q.x, q.y, a + (float(i) / 4.0 - 0.5) * 0.8 + (0.1 if j % 2 else 0.0), K.sp_sp, SHOT))

var boss := {
	"id": "ouroboros_rift", "name": "균열의 우로보로스", "title": "삼키는 용왕", "color": VIO, "music": "boss-ouroboros_rift",
	"music_phase": {2: "boss-ouroboros_rift-2"},   # 되뱉기부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (니힐·균열의 코하쿠·균열의 시안과 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000, "rim": "b47aff",
	"phase_names": ["꼬리를 문 고리", "삼키기", "되뱉기", "무(無)로"],
	"phases": [
		# 1) 꼬리를 문 고리: 조이는 고리 + 숨결 부채 + 균열 조각 고리
		func(g, e):
			P.run_later(g, e)
			watch_dash(g, e)
			if not e.cd.has("co"): e.cd["co"] = K.co_first
			if P.tick(g, e, "co", K.co_iv): coil(g, e, K.co_r)
			if not e.cd.has("br"): e.cd["br"] = K.br_first
			if P.tick(g, e, "br", K.br_iv): breath(g, e)
			if P.tick(g, e, "r", K.rg_iv):
				e.v.ro = e.v.get("ro", 0.0) + 0.37
				P.charged_ring(g, e.x, e.y, K.rg_n, K.rg_sp, e.v.ro, "shard:violet", K.rg_t),
		# 2) 삼키기: 화면 가운데 검은 구멍으로 빨려 드는 세 갈래 소용돌이 + 트림 + 기체 쪽 세 발
		func(g, e):
			P.run_later(g, e)
			e.v.pos = Vector2(g.W / 2, 74.0)
			var h: Vector2 = K.hole
			watch_dash(g, e)
			if not e.v.has("suck"):
				e.v.suck = true
				suction(g, h)
			if P.tick(g, e, "hm", 3.0) or not e.v.has("hm"):
				e.v.hm = true
				_marker(g, h.x, h.y, 0.0, 3.2, "x-hole", {"len": K.hole_r, "width": 1.0})
			if e.pt < K.ar_first:
				if not e.v.has("inh"):
					e.v.inh = true
					g.boss_attack(e, "attack2")
				return
			arms(g, e, h, K.ar_n, K.ar_rot)
			if P.tick(g, e, "sh", K.sh_iv): P.charged_fan(g, e, P.aim(g, e), K.sh_n, K.sh_spread, K.sh_sp, SHOT, 0.45),
		# 3) 되뱉기: 다른 자리에 열린 구멍에서 기체 쪽으로 뱉는다 + 조이는 고리 + 균열 조각 고리
		func(g, e):
			P.run_later(g, e)
			watch_dash(g, e)
			if not e.cd.has("sp"): e.cd["sp"] = K.sp_first
			if P.tick(g, e, "sp", K.sp_iv): spit(g, e)
			if not e.cd.has("co"): e.cd["co"] = K.co3_first
			if P.tick(g, e, "co", K.co3_iv): coil(g, e, K.co_r)
			if P.tick(g, e, "r", K.rg_iv + 0.6):
				e.v.ro = e.v.get("ro", 0.0) + PI / K.rg_n
				P.charged_ring(g, e.x, e.y, K.rg_n, K.rg_sp, e.v.ro, "shard:violet", K.rg_t),
		# 4) 무(無)로: 화면 양옆과 아래가 지워진다 + 보스 입으로 빨려 드는 소용돌이 + 숨결 + 고리. 바닥은 제 꼬리를 삼킨다
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			e.v.pos = Vector2(g.W / 2, 78.0)
			if not e.v.has("vd"):
				e.v.vd = true
				g.boss_attack(e, "attack4")
				void_in(g, K.vd_w, K.vd_h, K.vd_warn)
				e.cd["co"] = K.co4_first
				e.cd["br"] = K.vd_warn + 0.4
			if e.pt < K.vd_warn: return
			watch_dash(g, e)
			if not e.cd.has("gp"): e.cd["gp"] = K.gp_first
			if P.tick(g, e, "gp", K.gp_iv): gulp(g, e)
			arms(g, e, maw(e), K.ar4_n, K.ar4_rot)
			if P.tick(g, e, "br", K.br4_iv): breath(g, e)
			if P.tick(g, e, "co", K.co4_iv): coil(g, e, K.co4_r, true),
	],
	"draw_back": func(c, g, e): draw_back(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출 (한 번씩)
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
	match e.phase:
		1:   # 삼키기: 숨을 들이쉰다
			g.efx("efx-rift-inhale", 0.0, 0.0, {"follow": e.id, "sc": 1.5})
		2:   # 되뱉기: 내쉰다
			g.efx("efx-rift-exhale", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
			g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.0})
		3:   # 무(無)로: 균열이 찢어진다
			g.efx("efx-rift-tear", e.x, e.y + 30.0, {"rot": 1.2, "sc": 1.6, "sp": 0.5})
			g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "sc": 1.0})

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
static func _disc(c: CanvasItem, q: Vector2, r: float, col: Color) -> void:
	c.draw_circle(q + D.off, r, col)

## 검은 구멍: 검은 원 + 도는 테(보라, out 이면 금색) + 빨려 드는(또는 뿜는) 빛줄기
static func _draw_hole(c: CanvasItem, g, q: Vector2, r: float, k: float, out: bool, flash := 0.0) -> void:
	if k <= 0.0: return
	var rr: float = r * k
	var rim: Color = Color(GOLD) if out else Color(VIO)
	rim = rim.lerp(Color.WHITE, flash)
	for i in 8:
		var a: float = i * TAU / 8.0 + g.time * (1.6 if out else -1.6)
		var u: float = fposmod(g.time * 1.3 + i * 0.29, 1.0)
		if not out: u = 1.0 - u
		var d0: float = rr + 3.0 + u * 22.0
		var dir := Vector2.from_angle(a + u * 0.8)
		c.draw_line(q + dir * d0 + D.off, q + dir * (d0 + 6.0) + D.off, Color(rim, 0.5 * k * (1.0 - absf(u - 0.5) * 2.0)), 1.0)
	_disc(c, q, rr + 2.5, Color(rim, 0.35 * k))
	_disc(c, q, rr, Color(INK, 0.96 * k))
	c.draw_arc(q + D.off, rr + 0.5, g.time * 3.0, g.time * 3.0 + PI * 1.3, 20, Color(rim, 0.9 * k), 1.5)
	c.draw_arc(q + D.off, rr + 0.5, g.time * 3.0 + PI, g.time * 3.0 + PI * 1.5, 12, Color(1, 1, 1, 0.7 * k), 0.8)
	var gk: float = (0.4 + flash * 0.6) * k
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_arc(q + D.off, rr + 2.0, 0.0, TAU, 24, Color(rim.r * gk, rim.g * gk, rim.b * gk), 5.0))

## 조이는 고리 예고: 반지름 len 의 점선 고리(틈은 밝게 비워 화살표), 안쪽으로 조여 드는 눈금
static func _draw_coil(c: CanvasItem, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var q := Vector2(b.x, b.y)
	var half: float = b.width / 100.0
	var n := 48
	for i in n:
		var th: float = TAU * i / n + g.time * 0.6
		if absf(angle_difference(th, b.ang)) < half or absf(angle_difference(th, b.ang + PI)) < half: continue
		if i % 2 == 0: continue
		var a0: float = th
		var a1: float = th + TAU / n
		c.draw_arc(q + D.off, b.len, a0, a1, 3, Color(Color(VIO), 0.3 + 0.55 * k), 1.5)
	# 틈: 양 끝에 금색 꺾쇠, 가운데에 바깥을 가리키는 흰 점
	for ga in [b.ang, b.ang + PI]:
		for sd in [-1.0, 1.0]:
			var p0: Vector2 = q + Vector2.from_angle(ga + sd * half) * b.len
			var p1: Vector2 = q + Vector2.from_angle(ga + sd * half) * (b.len - 7.0)
			c.draw_line(p0 + D.off, p1 + D.off, Color(Color(GOLD), 0.9), 1.5)
		var gp: Vector2 = q + Vector2.from_angle(ga) * (b.len + sin(g.time * 10.0) * 2.0)
		if int(b.t * 10.0) % 2 == 0: c.draw_rect(Rect2(gp.x - 1.0 + D.off.x, gp.y - 1.0 + D.off.y, 2.0, 2.0), Color(1, 1, 1, 0.9))
	# 조여 들 것을 알리는 안쪽 고리
	c.draw_arc(q + D.off, lerpf(b.len, b.len * 0.72, k), 0.0, TAU, 40, Color(Color(VIO), 0.18 * (1.0 - k) + 0.05), 1.0)

## 대시 봉인 표시: 점선 테 + 빗금 + 가운데 '대시 봉인' (예고 동안은 옅게 깜빡인다)
static func _draw_nodash(c: CanvasItem, g, r: Rect2, b) -> void:
	var on: bool = b.t >= b.warn
	var a: float = 0.75 if on else 0.35 * (1.0 if int(b.t * 8.0) % 2 == 0 else 0.4)
	var red := Color("ff4a7a")
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(red, 0.07 * a / 0.75))
	var step := 12.0
	var x: float = r.position.x - r.size.y + fposmod(g.time * 8.0, step)
	while x < r.end.x:
		var a0 := Vector2(maxf(x, r.position.x), r.position.y + (maxf(x, r.position.x) - x))
		var a1 := Vector2(minf(x + r.size.y, r.end.x), r.position.y + (minf(x + r.size.y, r.end.x) - x))
		c.draw_line(a0 + D.off, a1 + D.off, Color(red, 0.12 * a), 1.0)
		x += step
	c.draw_rect(Rect2(r.position + D.off, r.size), Color(red, 0.6 * a), false, 1.0)
	var txt := "대시 봉인"
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	c.draw_string(FONT, Vector2(r.get_center().x - tw / 2.0, r.end.y - 6.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(red, 0.9 * a))

## 대시 봉인(들숨): 화면 가장자리부터 보라가 번지고, 입 쪽으로 빨려 드는 줄. 위쪽에 '대시 봉인'
static func _draw_gulp(c: CanvasItem, g, b) -> void:
	var on: bool = b.t >= b.warn
	var k: float = clampf(b.t / b.warn, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.3, 0.0, 1.0)
	var red := Color("ff4a7a")
	var bw: float = lerpf(4.0, 10.0, k)
	for r in [Rect2(0, 0, g.W, bw), Rect2(0, g.H - bw, g.W, bw), Rect2(0, 0, bw, g.H), Rect2(g.W - bw, 0, bw, g.H)]:
		c.draw_rect(Rect2(r.position + D.off, r.size), Color(red if on else Color(VIO), (0.35 if on else 0.2) * k))
	var to: Vector2 = b.to
	for i in 14:
		var a: float = i * TAU / 14.0 + g.time * 0.4
		var u: float = fposmod(g.time * (1.6 if on else 0.8) + i * 0.37, 1.0)
		var d0: float = 220.0 * (1.0 - u) + 20.0
		var dir := Vector2.from_angle(a)
		c.draw_line(to + dir * d0 + D.off, to + dir * (d0 + 10.0) + D.off, Color(Color(VIO).lerp(Color.WHITE, 0.3), 0.35 * k * u), 1.0)
	var txt: String = "대시 봉인" if on else "곧 대시 봉인"
	var blink: bool = on or int(b.t * 8.0) % 2 == 0
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	c.draw_string(FONT, Vector2(g.W / 2.0 - tw / 2.0, 150.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(red, (0.95 if blink else 0.5) * k))

## 무: 광선 x-void (가운데 x,y 에서 ang 쪽으로 len, 폭 width). 예고 동안은 가장자리에서 번져 들어오고, 그 뒤는 검게 지워져 있다
static func _draw_void(c: CanvasItem, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var horiz: bool = absf(cos(b.ang)) > 0.5
	var r: Rect2
	var inward: Vector2   # 안쪽(남는 화면 쪽) 방향
	if horiz:
		r = Rect2(0.0, b.y - b.width / 2.0, g.W, b.width)
		inward = Vector2(0, -1)
	else:
		r = Rect2(b.x - b.width / 2.0, 0.0, b.width, g.H)
		inward = Vector2(1, 0) if b.x < g.W / 2 else Vector2(-1, 0)
	var on: bool = b.t >= b.warn
	# 채움: 예고 동안은 바깥 가장자리에서 안쪽으로 차오른다
	var fill: Rect2 = r
	if not on:
		if horiz: fill = Rect2(r.position.x, r.end.y - r.size.y * k, r.size.x, r.size.y * k)
		elif inward.x > 0.0: fill = Rect2(r.position.x, r.position.y, r.size.x * k, r.size.y)
		else: fill = Rect2(r.end.x - r.size.x * k, r.position.y, r.size.x * k, r.size.y)
		c.draw_rect(Rect2(r.position + D.off, r.size), Color(Color(VIO), 0.10 + 0.08 * sin(g.time * 14.0)))
	c.draw_rect(Rect2(fill.position + D.off, fill.size), Color(INK, 0.97 if on else 0.75))
	# 지워진 자리 표시: 옅은 보라 빗금 (배경이 어두워 검은 채움만으로는 안 보인다)
	var hk: float = 0.16 if on else 0.08 + 0.1 * k
	var step := 9.0
	var s0: float = fposmod(g.time * 6.0, step)
	if horiz:
		var x: float = fill.position.x - fill.size.y + s0
		while x < fill.end.x:
			var a0 := Vector2(maxf(x, fill.position.x), fill.end.y - (maxf(x, fill.position.x) - x))
			var a1 := Vector2(minf(x + fill.size.y, fill.end.x), fill.end.y - (minf(x + fill.size.y, fill.end.x) - x))
			c.draw_line(a0 + D.off, a1 + D.off, Color(Color(VIO), hk), 1.0)
			x += step
	else:
		var y: float = fill.position.y - fill.size.x + s0
		while y < fill.end.y:
			var b0 := Vector2(fill.position.x, y)
			var b1 := Vector2(fill.end.x, y + fill.size.x)
			if b1.y > 0.0 and b0.y < g.H: c.draw_line(b0 + D.off, b1 + D.off, Color(Color(VIO), hk), 1.0)
			y += step
	# 안쪽 테: 들쭉날쭉한 보라 선 (천천히 일렁인다)
	var pts := PackedVector2Array()
	var n := 24
	for i in n + 1:
		var u: float = float(i) / n
		var j: float = sin(u * 31.0 + g.time * 2.0) * 2.0 + sin(u * 77.0 - g.time * 3.1) * 1.2
		if horiz: pts.append(Vector2(r.position.x + r.size.x * u, r.position.y + j) + D.off)
		elif inward.x > 0.0: pts.append(Vector2(r.end.x + j, r.position.y + r.size.y * u) + D.off)
		else: pts.append(Vector2(r.position.x + j, r.position.y + r.size.y * u) + D.off)
	var ea: float = 0.9 if on else 0.35 + 0.5 * k
	c.draw_polyline(pts, Color(Color(VIO), ea), 1.5)
	c.draw_polyline(pts, Color(1.0, 0.9, 1.0, ea * 0.5), 0.6)
	var gk: float = 0.3 * ea
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(pts, Color(gk * 0.7, gk * 0.4, gk), 4.0))

## 표시 광선 그리기 (니힐의 바닥 nihil_floor.gd 도 부른다)
static func marks(c: CanvasItem, g) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-void": _draw_void(c, g, b)
			"x-coil": _draw_coil(c, g, b)
			"x-hole":
				var kin: float = clampf(b.t / 0.35, 0.0, 1.0) * clampf((b.warn - b.t) / 0.25, 0.0, 1.0)
				_draw_hole(c, g, Vector2(b.x, b.y), b.len, kin, b.width > 1.5)
			"x-nodash": _draw_nodash(c, g, Rect2(b.x, b.y - b.width / 2.0, b.len, b.width), b)
			"x-gulp": _draw_gulp(c, g, b)
			"x-belch": _draw_hole(c, g, Vector2(b.x, b.y), b.len + 3.0 * (b.t / b.warn), 1.0, false, 0.5 + 0.5 * sin(b.t * 40.0))

## 몸 뒤: 보스를 감싸고 도는 제 꼬리를 문 뱀 고리(비늘 마디), 보라 균열, 구멍과 무
static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	marks(c, g)
	# 뱀 고리: 타원 위를 도는 비늘 마디. 머리가 꼬리를 물고 있다 (페이즈가 오를수록 빨리 돈다)
	var ctr := Vector2(e.x, e.y + 4.0)
	var n := 30
	var spin: float = g.time * (0.5 + 0.25 * e.phase)
	var rx: float = 44.0 + 2.0 * sin(g.time * 1.7)
	var ry := 50.0
	for i in n:
		var u: float = float(i) / n
		var th: float = spin + u * TAU
		var q: Vector2 = ctr + Vector2(cos(th) * rx, sin(th) * ry)
		var sz: float = 2.2 + 1.6 * u   # 꼬리(가늘다) → 머리(굵다)
		var col: Color = Color(0.1, 0.05, 0.16, 0.9 * a) if i % 3 else Color(Color(GOLD), 0.75 * a)
		c.draw_circle(q + D.off, sz, col)
		if i % 3 == 0: c.draw_circle(q + D.off, sz * 0.4, Color(1.0, 0.9, 0.7, 0.5 * a))
	var hq: Vector2 = ctr + Vector2(cos(spin) * rx, sin(spin) * ry)   # 머리 = 꼬리 끝과 맞닿은 자리
	c.draw_circle(hq + D.off, 4.6, Color(0.1, 0.05, 0.16, a))
	c.draw_circle(hq + Vector2.from_angle(spin + PI / 2.0) * 1.5 + D.off, 1.0, Color(Color(VIO).lerp(Color.WHITE, 0.4), a))
	# 보라 균열: 몸 뒤로 세로로 갈라진 금 (페이즈마다 벌어진다)
	var w: float = [1.0, 1.8, 2.8, 4.2][clampi(e.phase, 0, 3)]
	if e.phase == 3 and e.hp / e.mx < 0.12: w = 6.5
	if e.state == "shift": w += sin(e.st * 6.0) * 1.5 + e.st * 1.2
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 11:
		var t: float = -1.0 + 2.0 * i / 10.0
		var jig: float = (3.0 if i % 2 else -3.0) * (0.5 + 0.5 * sin(i * 1.9))
		var hw: float = w * sqrt(maxf(0.0, 1.0 - t * t)) + 0.4
		var base: Vector2 = ctr + Vector2(jig, t * 62.0) + D.off
		left.append(base + Vector2(hw, 0))
		right.append(base - Vector2(hw, 0))
	var poly := left.duplicate()
	for i in range(10, -1, -1): poly.append(right[i])
	c.draw_colored_polygon(poly, Color(INK, 0.85 * a))
	var vc := Color(Color(VIO), (0.6 + 0.15 * sin(g.time * 3.0)) * a)
	c.draw_polyline(left, vc, 1.5)
	c.draw_polyline(right, vc, 1.5)
	var gk: float = 0.35 * a
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_polyline(left, Color(gk * 0.7, gk * 0.4, gk), 5.0)
		c2.draw_polyline(right, Color(gk * 0.7, gk * 0.4, gk), 5.0))

## 몸 앞: 싸우는 동안 입(구멍)으로 빨려 드는 빛 (삼키기·무 페이즈)
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state != "fight": return
	if e.phase == 3:
		var m: Vector2 = maw(e)
		_draw_hole(c, g, m, 7.0, clampf(_tm(g, e) / 0.6, 0.0, 1.0), false)
