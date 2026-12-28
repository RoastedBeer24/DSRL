# 요괴 세계 (임시: 세계 목록, 적 구성, 수치 모두 미정)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const TZ = preload("res://game/content/worlds/tsuzura.gd")

var id := "youkai"
var name := "요괴의 산 하늘"
var final := false
var music := "world-youkai"
# 배경 색: [바탕, 먼 구름, 가까운 구름, 흩날리는 입자]
var bg := ["1a1028", "2a1838", "3a2048", "ff9ac8"]
# 일반 적: spr 그림(assets/enemies), hp 체력, r 판정 반지름, score 점수, fire(g, e) 매 갱신마다, death(g, e) 쓰러질 때
var enemies := {
	"a": {"spr": "wisp", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.9 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 90.0, "orb:pink")},
	"b": {"spr": "lantern", "hp": 44.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 1.6):
			e.v.a = e.v.get("a", 0.0) + 0.2
			P.ring(g, e, 6 + 2 * g.zone, 68.0, e.v.a, "rice:orange")},
	"c": {"spr": "kasa", "hp": 16.0, "r": 7.0, "score": 200, "fire": func(g, e):
		if P.tick(g, e, "a", 1.3): P.fan(g, e, P.DOWN, 3, 0.5, 96.0, "rice:pink")},
	# 츠즈라가 은실로 내려보내는 새끼 거미 (보스가 부르는 졸개. 패턴은 tsuzura.gd 의 spiderling)
	"spiderling": {"spr": "spiderling", "hp": 18.0, "r": 7.0, "score": 150, "fire": func(g, e): TZ.spiderling(g, e),
		"death": func(g, e): g.efx("efx-tsuzura-burst", e.x, e.y, {"sc": 0.6})},
}

# 구역 끝의 보스. 그림은 assets/bosses/<id>-*, 대화는 story/<캐릭터>.json 의 <id>.
# phases 는 체력 구간마다 하나씩, 매 갱신마다 불리는 패턴이다. 구간이 바뀔 때 보스는 잠시 무적이 된다.
## 바닥(체력 12% 아래) · 구미호의 여우불: 맺혔다 퍼지는 여우불 고리가 번갈아 돌고, 쫓아오는 부적이 섞인다
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)   # 이펙트를 맞춰 붙이는 데만 쓴다
	e.v.pos = Vector2(g.W / 2, 90.0)
	if P.tick(g, e, "fz", 0.95):
		g.boss_attack(e)
		e.v.fk = e.v.get("fk", 0) + 1
		var rot: float = TAU / 40.0 if e.v.fk % 2 else 0.0
		P.charged_ring(g, e.x, e.y, 20, 92.0, rot, "flame:red", 0.6, {"av": 0.25 if e.v.fk % 2 else -0.25})
		# 이펙트: 맺힌 여우불이 풀려나는 순간 불꽃 화환이 퍼진다 (번갈아 붉은빛·보랏빛)
		var ff: String = "efx-youkai-foxfire-ring" if e.v.fk % 2 else "efx-youkai-foxfire-ring-violet"
		P.later(g, e, 0.6, func(g2, e2): g2.efx(ff, 0.0, 0.0, {"follow": e2.id, "sc": 1.2}))
	if P.tick(g, e, "fh", 2.6):
		g.efx("efx-youkai-seal", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 쫓아오는 부적을 띄우는 먹 인장
		for i in 3:
			g.shoot(e.x + (i - 1) * 16.0, e.y - 6.0, -PI / 2 + (i - 1) * 0.6, 110.0, "ofuda:dark", {"home": 3.0, "home_t": 1.0, "target": g.target_for(e.x, e.y).idx})
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
## 쿠로하 겹: 1 균열 꿰매기(2구역부터) · 2 여우의 혼례 행렬(3구역)
const KL := {
	"st_iv": 3.8, "st_first": 1.6, "st_n": 7, "st_gap": 38.0, "st_t": 1.1, "st_sp": 50.0, "st_tilt": 0.32,
	"pr_iv": 6.0, "pr_first": 3.6, "pr_n": 7, "pr_gap": 40.0, "pr_sp": 58.0, "pr_warn": 1.2,
}

## 겹은 바닥 패턴(체력 12% 아래) 동안 쉰다
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 균열 꿰매기: 기체 가까이에 비스듬한 균열이 벌어지고, 검은 부적이 균열을 따라 한 줄로 꽂힌다(흐림).
## 다 꽂히면 부적이 균열과 수직으로 번갈아 양쪽으로 튀어 나간다 (같은 쪽으로 가는 부적 사이가 넓게 빈다)
static func kuroha_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1_st"): e.cd["L1_st"] = KL.st_first
	if not P.tick(g, e, "L1_st", KL.st_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var tilt: float = KL.st_tilt * e.v.L1s + (g.rng.randf() - 0.5) * 0.12
	var c := Vector2(g.W / 2 + (g.rng.randf() - 0.5) * 50.0, clamp(tp.y + (g.rng.randf() - 0.5) * 70.0, 150.0, g.H - 60.0))
	var d := Vector2(cos(tilt), sin(tilt))
	var nrm := Vector2(-d.y, d.x)
	var n: int = KL.st_n
	var half: float = (n - 1) / 2.0 * KL.st_gap + 24.0
	var t: float = KL.st_t
	# 예고: 균열이 벌어지는 붉은 실금 + 균열을 꿰매는 이펙트(부적이 꽂히는 박자에 맞춘다)
	P.warn_line(g, c.x - d.x * half, c.y - d.y * half, tilt, t, 3.0, "ff4a6a", half * 2.0)
	g.efx("efx-layer-kuroha-stitch", c.x, c.y, {"rot": tilt, "sp": 1.0 / t})
	g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": atan2(c.y - e.y, c.x - e.x), "sc": 0.9, "a": 0.7})
	var flip: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for i in n:
		var q: Vector2 = c + d * (i - (n - 1) / 2.0) * KL.st_gap
		if q.x < 6.0 or q.x > g.W - 6.0: continue
		var s: float = flip if i % 2 == 0 else -flip
		var a: float = atan2(nrm.y * s, nrm.x * s)
		P.charged(g, q.x, q.y, a, KL.st_sp, "ofuda:dark", t + i * 0.03, {"no_fx": true, "acc": 0.6, "max": 104.0})

## 겹 2 · 여우의 혼례 행렬: 화면 옆에서 여우불 등롱 행렬이 가로로 천천히 지나간다.
## 먼저 그 높이에 가로 예고 띠와 등롱 불씨가 보이고, 등롱 사이는 넉넉히 비어 있다. 좌우를 번갈아 들어온다
static func kuroha_l2(g, e) -> void:
	if _lrest(e): return
	P.run_later(g, e)
	if not e.cd.has("L2_pr"): e.cd["L2_pr"] = KL.pr_first
	if not P.tick(g, e, "L2_pr", KL.pr_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L2s = -e.v.get("L2s", 1.0)
	var sd: float = e.v.L2s
	var y: float = clamp(tp.y + (g.rng.randf() - 0.7) * 60.0, 160.0, g.H - 50.0)
	var x0: float = -6.0 if sd > 0 else g.W + 6.0
	var a: float = 0.0 if sd > 0 else PI
	P.warn_line(g, x0, y, a, KL.pr_warn, 12.0, "ff9a5a", g.W + 12.0)
	# 이펙트: 들어오는 쪽 끝에 여우불 등롱이 켜진다
	g.efx("efx-layer-kuroha-lantern", x0 + sd * 10.0, y, {"sp": 1.0 / KL.pr_warn})
	for i in KL.pr_n:
		P.later(g, e, KL.pr_warn + i * KL.pr_gap / KL.pr_sp, func(g2, _e2):
			var kind: String = "flame:violet" if i % 2 else "flame:orange"
			g2.shoot(x0, y, a, KL.pr_sp, kind, {"wa": 0.32, "wf": 2.6}))


# ══ 쿠로하 연출 (보기용. 호스트·게스트가 각자 그린다. 시각은 호스트 e.pt, 게스트 e.st — 페이즈가 시작될 때 둘 다 0)
## fd: 2페이즈 여우불 무희(반지름, 도는 빠르기 rad/초, 탄 간격). tl: 3페이즈 꼬리(길이, 부채 폭, 흔들림)
const KB := {"fd_r": 20.0, "fd_w": 3.44, "fd_iv": 0.09,
	"tl_len": 50.0, "tl_spread": 2.5, "tl_sway": 0.45, "tl_sw": 0.8}
# 심도 강화 (g.deep. 임시값). 강화 1: 도는 여우불이 flip 초마다 번쩍인 뒤(tell 초) 도는 방향을 바꾼다.
# 강화 2: 꼬리가 every 초마다 숨을 고르며 번쩍이고(tell 초, 이때는 쏘지 않는다) go 초 동안 한쪽 끝까지 훑고, 그 길을 back 초 동안 되돌아 훑는다. wide 훑는 폭
const KD := {"flip": 4.0, "tell": 0.7, "every": 7.0, "go": 1.5, "back": 1.5, "wide": 0.95}

## 도는 여우불의 각도. 강화 1 이면 flip 초마다 되돌아 돈다 (오가는 톱니라 이어진다)
static func fd_ang(tm: float, dp: int) -> float:
	return (pingpong(tm, KD.flip) if dp >= 1 else tm) * KB.fd_w

## 방향을 바꾸기 직전 번쩍임 0~1 (강화 1)
static func fd_tell(tm: float, dp: int) -> float:
	return clampf((fmod(tm, KD.flip) - KD.flip + KD.tell) / KD.tell, 0.0, 1.0) if dp >= 1 else 0.0

## 꼬리 훑기(강화 2)의 때: 0 평소, 1 숨 고르기(쏘지 않는다), 2 훑고 되돌아 훑는 중. [때, 그 안에서 0~1]
static func tail_sweep(tm: float, dp: int) -> Array:
	if dp < 2: return [0, 0.0]
	var t: float = fmod(tm, KD.every) - (KD.every - KD.tell - KD.go - KD.back)
	if t < 0.0: return [0, 0.0]
	if t < KD.tell: return [1, t / KD.tell]
	return [2, (t - KD.tell) / (KD.go + KD.back)]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

## 3페이즈 꼬리 i(0~8)의 불줄기 방향: 예전 아홉 갈래 부채 그대로 (아래로, 좌우로 흔들림)
static func tail_shot(i: int, tm: float, dp := 0) -> float:
	var sway: float = sin(tm * KB.tl_sw) * KB.tl_sway
	var sw := tail_sweep(tm, dp)
	if sw[0] > 0:
		# 훑기: 평소 흔들림에서 왼쪽 끝으로 당겼다가(숨 고르기), 오른쪽 끝까지 갔다가 그대로 되돌아온다
		var u: float = sw[1]
		var side: float = -1.0 if int(tm / KD.every) % 2 == 0 else 1.0
		if sw[0] == 1: sway = lerpf(sway, KD.wide * side, smoothstep(0.0, 1.0, u))
		else: sway = lerpf(KD.wide * cos(u * TAU) * side, sway, smoothstep(0.93, 1.0, u))
	return P.DOWN + sway + (i / 8.0 - 0.5) * KB.tl_spread

## 꼬리 i 의 한 점 (u 0 뿌리 ~ 1 끝). 꼬리는 불줄기 방향을 위로 비춘 쪽으로 부채처럼 펼쳐지고, 끝이 살랑인다
static func tail_pt(e, i: int, tm: float, u: float, dp := 0) -> Vector2:
	var a: float = -P.DOWN - (tail_shot(i, tm, dp) - P.DOWN) * 0.95
	var bend: float = 0.4 * sin(tm * 1.7 + i * 0.9) * u * u
	var base := Vector2(e.x, e.y + 10.0)
	return base + Vector2.from_angle(a + bend) * KB.tl_len * (0.25 + 0.75 * u)

static func tail_tip(e, i: int, tm: float, dp := 0) -> Vector2:
	return tail_pt(e, i, tm, 1.0, dp)

static func kuroha_draw_back(c: CanvasItem, g, e) -> void:
	if e.phase != 2 or not (e.state == "fight" or e.state == "down"): return
	var tm: float = _tm(g, e)
	var k: float = clampf(tm / 0.8, 0.0, 1.0) if e.state == "fight" else 1.0
	var rim := Color("ff4a6a")
	var dp: int = g.deep(e)
	var sw := tail_sweep(tm, dp)
	var tell: float = sin(sw[1] * PI) if sw[0] == 1 else 0.0   # 훑기 전 번쩍임
	rim = rim.lerp(Color("fff0c8"), tell)
	# 아홉 꼬리: 붉은 테두리 → 먹빛 속 (반투명 그림자). 바깥 꼬리부터
	for pass_ in 2:
		for j in 9:
			var i: int = [0, 8, 1, 7, 2, 6, 3, 5, 4][j]
			for s in 9:
				var u: float = s / 8.0 * k
				var q: Vector2 = tail_pt(e, i, tm, u, dp)
				var r: float = 2.4 + 4.6 * sin(PI * minf(u * 1.1, 1.0)) * (1.0 - 0.3 * u)
				if pass_ == 0: c.draw_circle(q, r + 1.0, Color(rim, 0.8))
				else: c.draw_circle(q, r, Color(0.16, 0.06, 0.2).lerp(Color(0.45, 0.1, 0.25), u * u))
	# 꼬리 끝의 여우불 (불줄기가 나오는 자리). 위로 일렁인다
	for i in 9:
		var q: Vector2 = tail_pt(e, i, tm, k, dp)
		flame(c, g, q, "flame:red", 1.3 + 0.9 * tell + 0.2 * sin(g.time * 11.0 + i), P.DOWN + 0.25 * sin(g.time * 7.0 + i * 1.3), k)

## 여우불 하나 (탄 그림을 키워 그린다, 빛 번짐 포함). ang 은 불꽃 머리가 향하는 쪽
static func flame(c: CanvasItem, g, q: Vector2, kind: String, sc: float, ang: float, a: float) -> void:
	var d: Dictionary = g.A.bullets[kind]
	var t: Texture2D = d.tex
	var half := Vector2(t.get_width() / 2.0, t.get_height() / 2.0)
	var pos: Vector2 = q + D.off
	c.draw_set_transform(pos, ang, Vector2(sc, sc))
	c.draw_texture(t, -half, Color(1, 1, 1, a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	if d.glow: D.glow.append([d.glow, Rect2(Vector2.ZERO, d.glow.get_size()), Rect2(-half - Vector2(D.PAD, D.PAD), d.glow.get_size()), Transform2D(ang, Vector2(sc, sc), 0.0, pos), Color(a, a, a)])

static func kuroha_draw(c: CanvasItem, g, e) -> void:
	if e.phase != 1 or e.state != "fight": return
	var tm: float = _tm(g, e)
	var k: float = clampf(tm / 0.6, 0.0, 1.0)
	var cp := Vector2(e.x, e.y)
	# 윤무의 자취 (옅은 고리) + 바깥을 반대로 도는 작은 여우불 넷
	D.ring(c, cp, KB.fd_r, Color("b47aff"), 0.35 * k, 0.0, TAU, 1.0)
	for j in 4:
		var a2: float = -tm * 1.3 + j * TAU / 4.0
		var q2: Vector2 = cp + Vector2.from_angle(a2) * (KB.fd_r + 13.0)
		flame(c, g, q2, "flame:violet", 1.0 + 0.15 * sin(g.time * 9.0 + j), P.DOWN, 0.55 * k)
	# 강화 1: 방향을 바꾸기 직전, 흰 고리가 여우불의 길로 조여들고 여우불이 부푼다
	var dp: int = g.deep(e)
	var tell: float = fd_tell(tm, dp)
	var dir: float = -1.0 if dp >= 1 and int(tm / KD.flip) % 2 == 1 else 1.0
	if tell > 0.0: D.ring(c, cp, lerpf(KB.fd_r + 22.0, KB.fd_r, tell), Color("fff0ff"), 0.9 * tell, 0.0, TAU, 1.5)
	# 두 무희: 나선 탄이 나오는 여우불 (꼬리처럼 빛 자국을 끈다)
	for i in 2:
		var a: float = fd_ang(tm, dp) + i * PI
		var q: Vector2 = cp + Vector2.from_angle(a) * KB.fd_r
		var qb: Vector2 = cp + Vector2.from_angle(a - 0.7 * dir) * KB.fd_r
		D.streak(c, qb, q, Color("c890ff"), 0.8 * k, 2.0)
		flame(c, g, q, "flame:violet", 2.2 + 0.8 * tell + 0.25 * sin(g.time * 12.0 + i * 3.0), a + PI / 2.0 * dir, k)
		D.ring(c, q, 4.0 + sin(g.time * 10.0 + i) * 0.8, Color("e0c0ff"), 0.7 * k, 0.0, TAU, 1.0)

var boss := {
	"id": "kuroha", "name": "쿠로하", "title": "검은 여우 무녀", "color": "ff6a7a", "music": "boss-kuroha",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["흑부 · 먹물 부채", "여우불 윤무", "구미의 그림자"],
	"phases": [
		# 1) 검은 부적 부채를 세 번 연달아, 사이사이 붉은 여우불 고리
		func(g, e):
			var w: float = fmod(e.pt, 2.6)
			if w < 0.9 and P.tick(g, e, "f", 0.3):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				P.fan(g, e, a, 7, 1.1, 128.0, "ofuda:dark")
				g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.3})   # 이펙트: 먹 붓질 한 획
			if P.tick(g, e, "r", 2.0):
				e.v.a = e.v.get("a", 0.0) + 0.4
				P.ring(g, e, 10, 60.0, e.v.a, "flame:red")
				g.efx("efx-youkai-foxfire-ring", e.x, e.y),   # 이펙트: 여우불 화환
		# 2) 여우불 윤무: 쿠로하 둘레를 도는 두 여우불이 나선을 흘리고(여우불에서 탄이 나온다), 노리는 부적 세 장
		func(g, e):
			# 심도 강화 1: 여우불이 번쩍인 뒤 도는 방향을 바꾼다 (탄이 휘는 쪽도 함께)
			var dp: int = g.deep(e)
			var turn := int(e.pt / KD.flip) if dp >= 1 else 0
			if turn != int(e.v.get("fd_turn", 0)):
				e.v.fd_turn = turn
				g.efx("efx-youkai-foxfire-ring-violet", e.x, e.y, {"sc": 0.8})
			if P.tick(g, e, "s", KB.fd_iv):
				for i in 2:
					var a: float = fd_ang(e.pt, dp) + i * PI
					g.shoot(e.x + cos(a) * KB.fd_r, e.y + sin(a) * KB.fd_r, a, 78.0, "flame:violet", {"av": 0.3 if turn % 2 == 0 else -0.3})
			if P.tick(g, e, "f", 1.7):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				P.fan(g, e, a, 3, 0.3, 150.0, "ofuda:dark")
				# 이펙트: 먹 붓질 + 나선을 감는 보랏빛 여우불이 한 번 일렁인다
				g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.3})
				g.efx("efx-youkai-foxfire-ring-violet", 0.0, 0.0, {"follow": e.id, "sc": 0.8, "a": 0.7}),
		# 3) 아홉 꼬리: 아홉 갈래 불줄기가 좌우로 쓸고, 잠깐 쫓아오는 부적이 섞인다
		func(g, e):
			if finale(g, e): return
			# 아홉 그림자 꼬리 끝에서 불줄기가 나간다 (꼬리는 draw_back 이 그린다. 방향은 예전 부채와 같다)
			# 심도 강화 2: 이따금 꼬리가 번쩍이며 숨을 고르고, 한쪽 끝까지 훑은 뒤 그 길을 되돌아 훑는다
			var dp: int = g.deep(e)
			var sw := tail_sweep(e.pt, dp)
			if P.tick(g, e, "s", 0.28) and sw[0] != 1:
				for i in 9:
					var q: Vector2 = tail_tip(e, i, e.pt, dp)
					g.shoot(q.x, q.y, tail_shot(i, e.pt, dp), 104.0, "flame:red")
			if P.tick(g, e, "h", 2.4):
				g.boss_attack(e)
				g.efx("efx-youkai-seal", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 쫓아오는 부적을 띄우는 먹 인장
				for i in 5:
					g.shoot(e.x + (i - 2) * 14.0, e.y - 6.0, -PI / 2 + (i - 2) * 0.5, 120.0, "ofuda:dark", {"home": 3.2, "home_t": 1.1, "target": g.target_for(e.x, e.y).idx}),
	],
	# 구역에 따른 겹: 2구역 균열 꿰매기, 3구역 + 여우의 혼례 행렬
	"layers": [func(g, e): kuroha_l1(g, e), func(g, e): kuroha_l2(g, e)],
	# 보기용: 2페이즈 여우불 무희, 3페이즈 아홉 그림자 꼬리 (몸 뒤)
	"draw": func(c, g, e): kuroha_draw(c, g, e),
	"draw_back": func(c, g, e): kuroha_draw_back(c, g, e),
}

# 요괴 세계의 다른 구역 보스: 츠즈라 (구역마다 쿠로하와 무작위로 고른다). 정의는 tsuzura.gd
var more_bosses := [preload("res://game/content/worlds/tsuzura.gd").new().boss]

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "요괴의 산",
	"phase": func(g, e):
		# 검은 부적이 부채꼴로 날아가다 허공에 멈추고, 다시 나를 노려 내리꽂힌다 + 보랏빛 여우불 고리
		if P.tick(g, e, "d1", 1.2):
			g.boss_attack(e)
			var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.6
			P.fan(g, e, a, 9, 1.8, 118.0, "ofuda:dark", {"halt": 0.55, "hold": 0.5, "halt_aim": true})
			g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.2})   # 이펙트: 먹 붓질 한 획
		if P.tick(g, e, "d2", 1.7):
			P.ring(g, e, 14, 58.0, e.t * 0.8, "flame:violet", {"av": 0.35})
			g.efx("efx-youkai-foxfire-ring-violet", e.x, e.y),   # 이펙트: 보랏빛 여우불 화환
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
## 가라카사 연출 수치 (임시값): 물결 시작 반지름·흐림, 두 우산 자리(보스에서 가로·세로), 우산 그림 배율
const KR := {"rp_r0": 10.0, "rp_ghost": 0.3, "um_dx": 44.0, "um_dy": 6.0, "um_sc": 1.5}

## 2페이즈 두 우산 (보기용): 양옆에 떠 있는 우산 요괴가 빗방울을 털 방향으로 기울어 돈다. 털기 직전(맺힐 때) 크게 흔들린다
static func karakasa_draw(c: CanvasItem, g, e) -> void:
	if e.phase != 1 or e.state != "fight": return
	var tm: float = _tm(g, e)
	var k: float = clampf(tm / 0.6, 0.0, 1.0)
	var s: Dictionary = g.A.enemies["kasa"]
	var t: Texture2D = s.tex
	for i in 2:
		var off: float = 0.0 if i == 0 else 1.1
		var sd: float = -1.0 if i == 0 else 1.0
		var q := Vector2(e.x + sd * KR.um_dx * k, e.y + KR.um_dy + sin(tm * 2.2 + i * 2.0) * 2.0)
		var tilt: float = sin(tm * 0.8 + off) * 0.7 + sin(tm * 14.0) * 0.06
		c.draw_set_transform(q + D.off, tilt, Vector2(KR.um_sc, KR.um_sc) * k)
		c.draw_texture(t, -t.get_size() / 2.0)
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)

# 가라카사 소녀: 우산이 도는 쪽으로 빗방울을 털고, 내려앉은 자리에서 물결이 퍼진다
static func karakasa_1(g, e) -> void:
	P.run_later(g, e)
	_umbrella(g, e, e.x, e.y, 1.9)
	if P.tick(g, e, "w", 2.6): _ripple(g, e)

static func karakasa_2(g, e) -> void:
	P.run_later(g, e)
	# 두 우산: 양옆 두 곳에서 번갈아 빗방울
	e.v.pos = Vector2(g.W / 2, 80.0)
	_umbrella(g, e, e.x - KR.um_dx, e.y + KR.um_dy, 2.2, "a")
	_umbrella(g, e, e.x + KR.um_dx, e.y + KR.um_dy, 2.2, "b", 1.1)
	if P.tick(g, e, "w", 3.2): _ripple(g, e)

## 빗방울: 우산이 가리키는 방향이 천천히 돌고, 그쪽으로 맺혔다 날아가는 부채꼴
static func _umbrella(g, e, x: float, y: float, iv: float, k := "u", off := 0.0) -> void:
	if not e.cd.has(k): e.cd[k] = iv * 0.6 + off
	if not P.tick(g, e, k, iv): return
	g.boss_attack(e)
	var a: float = P.DOWN + sin(e.pt * 0.8 + off) * 0.7
	for i in 9: P.charged(g, x, y, a + (float(i) / 8.0 - 0.5) * 1.2, 80.0 + (i % 3) * 16.0, "rice:blue", 0.5, {"no_fx": true})
	# 이펙트: 맺힌 빗방울이 날아가는 순간 우산을 휙 털어 물보라가 튄다
	P.later(g, e, 0.5, func(g2, _e2): g2.efx("efx-youkai-rain-flick", x, y, {"rot": a}))

## 물결: 기체가 있던 자리에 표식 → 느린 물방울 고리
static func _ripple(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	# 이펙트: 빗방울이 떨어져 잔물결이 번지다가(efx-youkai-drip), 터지는 순간 물보라(efx-youkai-splash)
	g.efx("efx-youkai-drip", tp.x, tp.y)
	P.mark(g, tp.x, tp.y, 1.0, "bubble:cyan", func(g2, x, y):
		g2.efx("efx-youkai-splash", x, y)
		# 물결은 표식 둘레(반지름 KR.rp_r0)에서 흐리게 일어나 바깥으로 번진다 (가운데에 서 있어도 몸 위에서 생기지 않는다)
		for i in 12:
			var a: float = i * TAU / 12.0
			g2.shoot(x + cos(a) * KR.rp_r0, y + sin(a) * KR.rp_r0, a, 40.0, "bubble:cyan", {"ghost": KR.rp_ghost}), false)

# 뇌수 수인: 깜빡이는 표식 위로 번개가 떨어진다
static func raijuu_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 1.8):
		g.boss_attack(e)
		g.efx("efx-youkai-spark", 0.0, 0.0, {"follow": e.id})   # 이펙트: 번개를 부르며 몸에서 전기가 튄다
		var tp = g.target_for(e.x, e.y)
		_bolt(g, e, clamp(tp.x, 10.0, g.W - 10.0), tp.y)
		_bolt(g, e, clamp(tp.x + (60.0 if g.rng.randf() < 0.5 else -60.0), 10.0, g.W - 10.0), tp.y)
	if P.tick(g, e, "f", 1.2): P.fan(g, e, P.aim(g, e), 3, 0.35, 120.0, "bolt:cyan")
	if P.tick(g, e, "r", 1.7): P.ring(g, e, 10, 54.0, e.t, "orb:cyan")

# 번개 격자 교차점의 남는 불꽃: 고리 수, 생기는 반지름, 맺힘(초), 빠르기(느리게), 남는 시간(초)
const RJ := {"sp_n": 6, "sp_r0": 7.0, "sp_ghost": 0.3, "sp_v": 30.0, "sp_life": 3.2}

static func raijuu_2(g, e) -> void:
	P.run_later(g, e)
	# 번개 격자: 세로 세 줄 + 가로 한 줄. 사이의 칸이 안전하다
	if P.tick(g, e, "g", 3.0):
		g.boss_attack(e)
		g.efx("efx-youkai-spark", 0.0, 0.0, {"follow": e.id})
		var x0: float = 30.0 + g.rng.randf() * 50.0
		for i in 3:
			g.beam(x0 + i * 90.0, -10.0, P.DOWN, {"warn": 1.1, "life": 0.3, "width": 12.0, "color": "ffe04a", "len": 520.0})
		var tp = g.target_for(e.x, e.y)
		var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 80.0, 160.0, g.H - 30.0)
		g.beam(-10.0, y, 0.0, {"warn": 1.1, "life": 0.3, "width": 12.0, "color": "ffe04a", "len": 300.0})
		# 이펙트: 격자가 내리꽂히는 순간 세로 줄마다 낙뢰가 가로줄 높이에 꽂히고, 줄을 따라 전기가 튄다
		P.later(g, e, 1.1, func(g2, _e2):
			for i in 3:
				var bx: float = x0 + i * 90.0
				g2.efx("efx-youkai-thunder", bx, y)
				for sy in [70.0, 250.0, 430.0]:
					if absf(sy - y) > 60.0: g2.efx("efx-youkai-spark", bx, sy, {"sc": 0.8})
			for sx in [45.0, 135.0, 225.0]: g2.efx("efx-youkai-spark", sx, y, {"sc": 0.8})
			_grid_sparks(g2, x0, y))
	if P.tick(g, e, "r", 1.5): P.ring(g, e, 12, 64.0, e.t, "bolt:gold")

## 남는 불꽃: 격자의 세로 줄과 가로 줄이 만나는 세 점에서 노란 번개탄 고리가 흐리게 맺혀 느리게 퍼진다 (칸 가운데는 그대로 안전)
static func _grid_sparks(g, x0: float, y: float) -> void:
	for i in 3:
		var bx: float = x0 + i * 90.0
		if bx > g.W - 4.0: continue
		var off: float = g.rng.randf() * TAU
		for j in RJ.sp_n:
			var a: float = off + j * TAU / RJ.sp_n
			g.shoot(bx + cos(a) * RJ.sp_r0, y + sin(a) * RJ.sp_r0, a, RJ.sp_v, "bolt:gold", {"ghost": RJ.sp_ghost, "fuse": RJ.sp_life})

## 번개 하나: 세로 예고 띠 → 낙뢰. 떨어진 높이에 불꽃이 남는다
static func _bolt(g, e, x: float, y: float) -> void:
	g.beam(x, -10.0, P.DOWN, {"warn": 0.9, "life": 0.22, "width": 12.0, "color": "ffe04a", "len": 520.0})
	P.later(g, e, 0.9, func(g2, _e2): g2.efx("efx-youkai-thunder", x, y))   # 이펙트: 떨어진 높이에 낙뢰가 꽂힌다
	P.later(g, e, 0.95, func(g2, _e2):
		for s in [-1.0, 1.0]: g2.shoot(x, y, P.DOWN + s * 1.3, 52.0, "bolt:cyan", {"fuse": 1.2, "ghost": 0.4}))

# ── 중간보스 겹 (3구역에서만 붙는다. 수치는 임시값)
const ML := {"um_iv": 5.0, "um_first": 2.4, "um_t": 1.5, "um_gap": 60.0, "um_n": 12, "um_sp": 80.0,
	"ch_iv": 4.6, "ch_first": 2.2, "ch_t": 1.0}

## 가라카사 겹 · 우산 그늘: 기체 곁에 우산이 펼쳐지고, 잠시 뒤 화면 가득 빗줄기가 한 줄로 쏟아진다.
## 빗방울 사이는 좁고(지날 수는 있다) 우산 아래만 넓게 비가 비켜 간다
static func karakasa_l(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("L1_um"): e.cd["L1_um"] = ML.um_first
	if not P.tick(g, e, "L1_um", ML.um_iv): return
	var tp = g.target_for(e.x, e.y)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 110.0, 34.0, g.W - 34.0)
	var uy: float = clamp(tp.y - 30.0, 160.0, g.H - 60.0)
	var t: float = ML.um_t
	# 예고: 우산이 펼쳐지는 자리(그 아래가 안전)와 빗줄기가 시작될 높이
	g.efx("efx-layer-karakasa-umbrella", gx, uy, {"sp": 2.0 / (t + (tp.y - 118.0) / ML.um_sp + 0.6)})   # 빗줄기가 기체 높이를 지날 때까지 펼쳐 둔다
	P.warn_line(g, -4.0, 118.0, 0.0, t, 4.0, "6ab0ff", g.W + 8.0)
	P.later(g, e, t, func(g2, _e2):
		g2.efx("efx-youkai-rain-flick", e.x, e.y, {"rot": P.DOWN})
		P.row_gap(g2, 118.0, P.DOWN, ML.um_sp, ML.um_n, gx, ML.um_gap, "rice:blue", {"ghost": 0.25}))

## 뇌수 겹 · 연쇄 번개: 화면 양끝을 잇는 지그재그 번개 사슬. 마디가 하나씩 튀고(왼쪽부터 차례로) 예고 띠가 이어진 뒤 한꺼번에 내리친다
static func raijuu_l(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("L1_ch"): e.cd["L1_ch"] = ML.ch_first
	if not P.tick(g, e, "L1_ch", ML.ch_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1z = -e.v.get("L1z", 1.0)
	var pts: Array = []
	for i in 5:
		var x: float = -4.0 + i * (g.W + 8.0) / 4.0
		var y: float = clamp(tp.y + e.v.L1z * (1.0 if i % 2 else -1.0) * (34.0 + g.rng.randf() * 26.0), 140.0, g.H - 24.0)
		pts.append(Vector2(x, y))
	var t: float = ML.ch_t
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		g.beam(a.x, a.y, atan2(b.y - a.y, b.x - a.x), {"warn": t + i * 0.1, "life": 0.22, "width": 8.0, "color": "ffe04a", "len": a.distance_to(b)})
		# 이펙트: 사슬 마디마다 전기가 튄다 (왼쪽부터 차례로)
		P.later(g, e, i * 0.1, func(g2, _e2): g2.efx("efx-youkai-spark", b.x, b.y, {"sc": 0.7}))
	P.later(g, e, t + 0.4, func(g2, _e2):
		for i in range(1, 4):
			var q: Vector2 = pts[i]
			g2.efx("efx-youkai-thunder", q.x, q.y, {"sc": 0.7})
			for s in [-1.0, 1.0]: g2.shoot(q.x, q.y, P.DOWN * s, 46.0, "bolt:cyan", {"fuse": 1.0, "ghost": 0.3}))

var midbosses := [
	{"id": "karakasa", "name": "가라카사 소녀", "title": "빗속의 우산 요괴", "color": "6ab0ff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["우산 빗방울", "두 우산"],
		"phases": [func(g, e): karakasa_1(g, e), func(g, e): karakasa_2(g, e)],
		"layers": [func(g, e): karakasa_l(g, e)],
		"draw": func(c, g, e): karakasa_draw(c, g, e)},
	{"id": "raijuu", "name": "뇌수 수인", "title": "번개를 타는 짐승", "color": "ffe04a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["낙뢰", "번개 격자"],
		"phases": [func(g, e): raijuu_1(g, e), func(g, e): raijuu_2(g, e)],
		"layers": [func(g, e): raijuu_l(g, e)]},
]
