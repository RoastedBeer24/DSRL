# 별의 도서관: 별자리 책장이 떠 있는 하늘 도서관. 보스는 별의 사서 아스트레아 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "library"
var name := "별의 도서관 하늘"
var final := false
var music := "world-library"
var bg := ["0a0a22", "16163e", "24245a", "d8c8ff"]
var enemies := {
	"a": {"spr": "flybook", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 118.0, "glyph:violet")},
	"b": {"spr": "candlegolem", "hp": 56.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 38.0, e.t, "glyph:gold", {"acc": 1.0, "max": 116.0})},
	"c": {"spr": "inkfairy", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 3, 0.36, 112.0, "glyph:blue"),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.1, "glyph:violet")},
}

const COL := "a98bff"

# ── 글줄: 위에서 한 줄씩 내려오는 글자. 줄마다 빈칸이 있고, 다음 줄로 갈수록 빈칸이 옮겨 간다.
#    내려오다 쉼표처럼 잠깐 멈췄다 다시 내려온다
static func text_row(g, gaps: Array, gap_w: float, kind: String, sp: float, pause: float) -> void:
	var x := 7.0
	while x < g.W - 4.0:
		var open := false
		for gx in gaps:
			if abs(x - gx) < gap_w / 2.0: open = true
		if not open: g.shoot(x, -4.0, P.DOWN, sp, kind, {"halt": pause, "hold": 0.4})
		x += 15.0
	# 이펙트: 보이지 않는 깃펜이 화면 위를 그으며 글자 획을 남긴다 (낭독)
	g.efx("efx-library-quill", 0.0, 34.0, {"a": 0.75})

## 빈칸 위치를 화면 안에서 접는다 (오른쪽 끝을 넘으면 왼쪽부터)
static func fold_x(g, x: float) -> float:
	var w: float = g.W - 50.0
	return 25.0 + fposmod(x - 25.0, w)

# ── 책장 넘기기: 화면 위 모서리를 축으로 한 장씩 넘기듯 글자 줄기가 쓸고 지나간다
static func page_flip(g, e, from_left: bool, t: float, dur: float) -> void:
	if P.tick(g, e, "pg", 0.11):
		var k: float = clamp(t / dur, 0.0, 1.0)
		var px: float = 0.0 if from_left else g.W
		var a: float = (0.15 + k * 1.3) if from_left else (PI - 0.15 - k * 1.3)
		# 이펙트: 책장이 넘어가는 자리를 따라 금빛 글자 획이 쓸려 나간다 (넘기기 처음과 중간에 한 번씩)
		if t < 0.11 or absf(t - dur * 0.5) < 0.055: g.efx("efx-library-quill-gold", px, 2.0, {"rot": a, "a": 0.8})
		for i in 4: g.shoot(px, 2.0, a, 54.0 + i * 24.0, "glyph:gold")

# ── 별자리: 별이 자리를 잡는 동안 별과 별 사이에 점선 예고 → 선분 광선
static func constellation(g, e, pts: Array, loop: bool, warn: float) -> void:
	g.boss_attack(e)
	for p in pts:
		var d := Vector2(p.x - e.x, p.y - e.y)
		# 0.8초에 자리를 잡고, 광선이 끝나면 작게 흩어진다
		# 이펙트: 별이 박힐 자리에 별빛이 맺혔다가 0.8초에 번쩍인다
		g.efx("efx-library-star", p.x, p.y)
		g.shoot(e.x, e.y, d.angle(), d.length() / 0.8, "star:gold", {"halt": 0.8, "hold": 9.0, "ghost": 0.8,
			"fuse": warn + 0.55, "on_fuse": func(g2, b):
				g2.efx("efx-pop-violet", b.x, b.y)   # 이펙트: 별이 흩어진다
				P.ring_at(g2, b.x, b.y, 6, 56.0, g2.rng.randf() * TAU, "glyph:violet")})
	var n: int = pts.size()
	for i in (n if loop else n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		g.beam(a.x, a.y, (b - a).angle(), {"warn": warn, "life": 0.45, "width": 6.0, "len": (b - a).length(), "color": COL})

## 기체를 둘러싸는 별자리 (도는 그물). 꼭짓점 사이 어딘가로 빠져나간다
static func net(g, e, n: int, rad: float, rot: float) -> void:
	var tp = g.target_for(e.x, e.y)
	# 가운데를 기체에서 조금 비껴 잡는다: 가만히 있으면 변 하나가 기체 가까이 지나간다
	var off := Vector2.from_angle(g.rng.randf() * TAU) * rad * 0.6
	var c := Vector2(clamp(tp.x + off.x, rad + 6.0, g.W - rad - 6.0), clamp(tp.y + off.y, 150.0, g.H - rad - 12.0))
	var pts := []
	for i in n:
		var a: float = rot + float(i) / n * TAU
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	constellation(g, e, pts, true, 1.3)

var boss := {
	"id": "astrea", "name": "아스트레아", "title": "별의 사서", "color": COL, "music": "boss-astrea",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 28], "r": 15.0, "score": 5000,
	"phase_names": ["낭독", "별자리 색인", "금서 개봉"],
	"phases": [
		# 1) 낭독: 빈칸이 옮겨 가는 글줄이 쉼표마다 멈춘다 + 책갈피 조준탄
		func(g, e):
			if P.tick(g, e, "r", 1.05):
				e.v.gx = fold_x(g, e.v.get("gx", g.W / 2) + 46.0 * (1.0 if int(e.pt / 6.0) % 2 == 0 else -1.0))
				e.v.k = e.v.get("k", 0) + 1
				text_row(g, [e.v.gx], 36.0, "glyph:violet" if e.v.k % 2 else "glyph:blue", 78.0, 1.1)
			if P.tick(g, e, "b", 1.8):
				g.boss_attack(e)
				P.fan(g, e, P.aim(g, e), 3, 0.24, 132.0, "rice:gold"),
		# 2) 별자리 색인: 책장 넘기기(좌우 번갈아) 사이에 별자리 선분 광선
		func(g, e):
			var cyc := 5.2
			var t: float = fmod(e.pt, cyc)
			var k: int = int(e.pt / cyc)
			if t < 1.7: page_flip(g, e, k % 2 == 0, t, 1.7)
			if P.tick(g, e, "c", cyc) or (e.pt > 2.4 and not e.v.has("c0")):
				e.v.c0 = true
				var tp = g.target_for(e.x, e.y)
				var pts := []
				var x0: float = clamp(tp.x - 90.0, 20.0, g.W - 200.0)
				for i in 4: pts.append(Vector2(x0 + i * 60.0, clamp(tp.y - 40.0 + (40.0 if i % 2 else -30.0) + (g.rng.randf() - 0.5) * 30.0, 140.0, g.H - 30.0)))
				constellation(g, e, pts, false, 1.4),
		# 3) 금서 개봉: 기체를 두르는 별자리 그물 + 느린 글줄. 체력이 바닥나면 글자가 모였다 한꺼번에 덮친다
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			if P.tick(g, e, "n", 3.4):
				e.v.rot = e.v.get("rot", 0.0) + 0.5
				net(g, e, 5 if not low else 4, 62.0, e.v.rot)
			if not low and P.tick(g, e, "r", 1.6):
				e.v.gx = fold_x(g, e.v.get("gx", g.W / 2) + 70.0)
				text_row(g, [e.v.gx, fold_x(g, e.v.gx + g.W / 2.0)], 34.0, "glyph:violet", 64.0, 1.4)
			if low and P.tick(g, e, "g", 2.6):
				g.boss_attack(e)
				g.efx("efx-library-sigil", 0.0, 0.0, {"follow": e.id, "sc": 1.6, "sp": 1.3})   # 이펙트: 금서의 마법진
				# 고리로 퍼졌다 멈추고, 다시 출발할 때 기체를 노린다
				P.ring(g, e, 22, 90.0, e.t, "glyph:gold", {"halt": 0.6, "hold": 0.8, "halt_aim": true}),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "별의 도서관",
	"phase": func(g, e):
		# 빈칸 둘이 크게 오가는 글줄
		if P.tick(g, e, "d1", 1.15):
			e.v.ng = e.v.get("ng", 0.0) + 1.0
			var gx: float = g.W / 2 + sin(e.v.ng * 0.9) * 90.0
			text_row(g, [gx, fold_x(g, gx + g.W / 2.0)], 34.0, "glyph:violet", 74.0, 1.0),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 문어 수인: 둘레에 펼친 책마다 마법진이 맺히고, 책마다 다른 탄을 쏜다
static func octopus_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 2.4): _books(g, e, 3)
	if P.tick(g, e, "i", 2.0): _ink(g, e)

static func octopus_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 2.2): _books(g, e, 5)
	if P.tick(g, e, "i", 1.7): _ink(g, e)

## 책 n 권: 보스 둘레 자리에 마법진(표식) → 책마다 부채꼴·고리·조준 중 하나
static func _books(g, e, n: int) -> void:
	g.boss_attack(e)
	for i in n:
		var a: float = PI + float(i + 1) / (n + 1) * PI
		var x: float = e.x + cos(a) * 50.0
		var y: float = e.y + 20.0 + sin(a) * 24.0
		var kind: int = (i + e.v.get("bk", 0)) % 3
		# 이펙트: 책마다 마법진이 그려졌다가 0.8초에 터진다 (기본 모임·터짐 대신)
		g.efx("efx-library-sigil", x, y)
		P.mark(g, x, y, 0.8, "glyph:violet", func(g2, mx, my): _book_fire(g2, mx, my, kind), false)
	e.v.bk = e.v.get("bk", 0) + 1

static func _book_fire(g, x: float, y: float, kind: int) -> void:
	if kind == 0:
		for j in 5: g.shoot(x, y, P.DOWN + (j - 2) * 0.22, 90.0, "glyph:violet")
	elif kind == 1:
		P.ring_at(g, x, y, 8, 60.0, 0.3, "glyph:gold")
	else:
		var tp = g.target_for(x, y)
		for j in 3: g.shoot(x, y, atan2(tp.y - y, tp.x - x), 100.0 + j * 20.0, "glyph:blue")

## 먹물: 느리게 퍼지는 커다란 먹 구름
static func _ink(g, e) -> void:
	g.efx("efx-library-ink", e.x, e.y + 6.0, {"rot": P.aim(g, e)})   # 이펙트: 먹물을 뿜는다
	P.fan(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.6, 3, 1.0, 38.0, "voidbig:violet")

# 뱀 수인: 나선 길(예고)을 따라 감기는 탄줄, 낮게 휩쓰는 꼬리
static func serpent_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 0.14):
		e.v.a = e.v.get("a", 0.0) + 0.28
		for i in 2: g.shoot(e.x, e.y, e.v.a + i * PI, 74.0, "rice:green", {"av": 0.5})
	if P.tick(g, e, "t", 3.0): _tail(g, e)

static func serpent_2(g, e) -> void:
	P.run_later(g, e)
	# 엇갈린 나선
	if P.tick(g, e, "s", 0.16):
		e.v.a = e.v.get("a", 0.0) + 0.3
		g.shoot(e.x, e.y, e.v.a, 72.0, "rice:green", {"av": 0.5})
		g.shoot(e.x, e.y, -e.v.a, 72.0, "rice:gold", {"av": -0.5})
	if P.tick(g, e, "t", 3.4): _tail(g, e)

## 꼬리 휩쓸기: 아래쪽 가로 띠(예고) → 한쪽에서 낮게 쓸고 지나가는 물결 탄줄
static func _tail(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y, 200.0, g.H - 20.0)
	var left: bool = g.rng.randf() < 0.5
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 26.0, "60c080", 300.0)
	P.later(g, e, 0.9, func(g2, _e2):
		g2.efx("efx-library-scales", x, y, {"rot": a, "a": 0.8})   # 이펙트: 꼬리가 쓸고 간 자리에 비늘 빛
		for j in 8: g2.shoot(x, y - 12.0 + j * 3.4, a, 110.0 - j * 4.0, "rice:green", {"wa": 0.25, "wf": 5.0}))

var midbosses := [
	{"id": "octopus", "name": "문어 수인", "title": "책을 펼친 문어", "color": "d06aa0",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["펼친 마법서", "서가 전부"],
		"phases": [func(g, e): octopus_1(g, e), func(g, e): octopus_2(g, e)]},
	{"id": "serpent", "name": "뱀 수인", "title": "서고를 감는 뱀", "color": "60c080",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["감기는 나선", "엇갈린 나선"],
		"phases": [func(g, e): serpent_1(g, e), func(g, e): serpent_2(g, e)]},
]
