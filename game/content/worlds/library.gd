# 별의 도서관: 별자리 책장이 떠 있는 하늘 도서관. 보스는 별의 사서 아스트레아 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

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
	# 문어 수인이 펼쳐 띄우는 마법서 (졸개. 잡을 수 있다). 웨이브에는 나오지 않는다
	"book": {"spr": "flybook", "hp": 60.0, "r": 8.0, "score": 150, "fire": func(g, e): book_tick(g, e)},
}

const COL := "a98bff"

# ── 글줄: 위에서 한 줄씩 내려오는 글자. 줄마다 빈칸이 있고, 다음 줄로 갈수록 빈칸이 옮겨 간다.
#    내려오다 쉼표처럼 잠깐 멈췄다 다시 내려온다
static func text_row(g, gaps: Array, gap_w: float, kind: String, sp: float, pause: float, step := 15.0) -> void:
	var x := 7.0
	while x < g.W - 4.0:
		var open := false
		for gx in gaps:
			if abs(x - gx) < gap_w / 2.0: open = true
		if not open: g.shoot(x, -4.0, P.DOWN, sp, kind, {"halt": pause, "hold": 0.4})
		x += step
	# 이펙트: 보이지 않는 깃펜이 화면 위를 그으며 글자 획을 남긴다 (낭독)
	g.efx("efx-library-quill", 0.0, 34.0, {"a": 0.75})

## 빈칸 위치를 화면 안에서 접는다 (오른쪽 끝을 넘으면 왼쪽부터)
static func fold_x(g, x: float) -> float:
	var w: float = g.W - 50.0
	return 25.0 + fposmod(x - 25.0, w)

# ── 책장 넘기기: 화면 위 모서리를 축으로 한 장씩 넘기듯 글자 줄기가 쓸고 지나간다
static func page_flip(g, e, from_left: bool, t: float, dur: float) -> void:
	if t < g.dt * 1.5: g.boss_attack(e, "attack2")   # 모션: 책장을 넘기며 글자가 원을 그린다
	if P.tick(g, e, "pg", 0.11):
		var k: float = clamp(t / dur, 0.0, 1.0)
		var px: float = 0.0 if from_left else g.W
		var a: float = (0.15 + k * 1.3) if from_left else (PI - 0.15 - k * 1.3)
		# 이펙트: 책장이 넘어가는 자리를 따라 금빛 글자 획이 쓸려 나간다 (넘기기 처음과 중간에 한 번씩)
		if t < 0.11 or absf(t - dur * 0.5) < 0.055: g.efx("efx-library-quill-gold", px, 2.0, {"rot": a, "a": 0.8})
		# 한 번에 세 줄기 (가장 느린 54px/s 줄은 화면에 너무 오래 남아 별자리와 겹쳐서 뺐다)
		for i in 3: g.shoot(px, 2.0, a, 78.0 + i * 24.0, "glyph:gold")

# ── 별자리: 별이 자리를 잡는 동안 별과 별 사이에 점선 예고 → 선분 광선
## burst: 별 하나가 흩어질 때 뿌리는 탄 수, bk: 그 탄. 같은 페이즈의 다른 탄과 모양·색이 겹치지 않게 고른다
##   (2페이즈는 금빛 책장 글자 사이라 보라 글자, 3페이즈는 보라 글줄 사이라 금빛 별)
static func constellation(g, e, pts: Array, loop: bool, warn: float, burst := 5, bk := "glyph:violet") -> void:
	g.boss_attack(e, "attack3")   # 모션: 두 책을 펼치고 별자리를 긋는다
	for p in pts:
		var d := Vector2(p.x - e.x, p.y - e.y)
		# 0.8초에 자리를 잡고, 광선이 끝나면 작게 흩어진다
		# 이펙트: 별이 박힐 자리에 별빛이 맺혔다가 0.8초에 번쩍인다
		g.efx("efx-library-star", p.x, p.y)
		g.shoot(e.x, e.y, d.angle(), d.length() / 0.8, "star:gold", {"halt": 0.8, "hold": 9.0, "ghost": 0.8,
			"fuse": warn + 0.55, "on_fuse": func(g2, b):
				g2.efx("efx-pop-violet", b.x, b.y)   # 이펙트: 별이 흩어진다
				P.ring_at(g2, b.x, b.y, burst, 56.0, g2.rng.randf() * TAU, bk, {"ghost": 0.15})})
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
	constellation(g, e, pts, true, 1.3, AS.net_burst, "star:gold")

# 아스트레아 패턴 수치. 1페이즈 낭독은 1구역(강화 없음)에서도 평균 탄 50 안팎이 되게 잡았다 (임시값)
const AS := {
	"read_iv": 1.6,     # 낭독 글줄 주기(초). 1.05 는 화면에 글줄이 5~6줄 겹쳐 쉴 틈이 없었다
	"read_gap": 50.0,   # 글줄 빈칸 폭(px). 36 은 기체(판정)를 꿰기에 너무 좁았다
	"read_step": 18.0,  # 글줄 안 글자 간격(px)
	"read_sp": 70.0,    # 글줄이 내려오는 빠르기(px/s)
	"read_move": 24.0,  # 다음 줄 빈칸이 옮겨 가는 거리(px)
	"read_aim": 2.4,    # 책갈피 조준탄 주기(초)
	"net_burst": 4,     # 3페이즈 그물의 별 하나가 터질 때 뿌리는 별 조각 수
	"seal_iv": 2.2,     # 3페이즈 느린 글줄 주기(초)
	"seal_gap": 42.0,   # 3페이즈 글줄 빈칸 폭(px, 빈칸 둘). 34 는 그물과 겹칠 때 빈칸이 안 읽혔다
}

var boss := {
	"id": "astrea", "name": "아스트레아", "title": "별의 사서", "color": COL, "music": "boss-astrea",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 28], "r": 15.0, "score": 5000,
	"phase_names": ["낭독", "별자리 색인", "금서 개봉"],
	# 구역 겹 (2구역 +1, 3구역 +2): 취소선, 반짝이는 각주
	"layers": [func(g, e): astrea_strike(g, e), func(g, e): astrea_twinkle(g, e)],
	"phases": [
		# 1) 낭독: 빈칸이 옮겨 가는 글줄이 쉼표마다 멈춘다 + 책갈피 조준탄
		func(g, e):
			if P.tick(g, e, "r", AS.read_iv):
				# 빈칸은 한쪽으로 옮겨 가다 화면 가장자리에 닿으면 되돌아온다 (예전처럼 반대편으로 접히면 한 줄 사이에 화면을 가로질러야 했다)
				e.v.dir = e.v.get("dir", 1.0)
				var nx: float = e.v.get("gx", g.W / 2) + AS.read_move * e.v.dir
				if nx < 40.0 or nx > g.W - 40.0:
					e.v.dir = -e.v.dir
					nx = e.v.get("gx", g.W / 2) + AS.read_move * e.v.dir
				e.v.gx = nx
				e.v.k = e.v.get("k", 0) + 1
				text_row(g, [e.v.gx], AS.read_gap, "glyph:violet" if e.v.k % 2 else "glyph:blue", AS.read_sp, 1.1, AS.read_step)
			if P.tick(g, e, "b", AS.read_aim):
				g.boss_attack(e, "attack")   # 모션: 책에서 글자가 흘러나온다 (낭독)
				# 조준은 빈칸이 옮겨 가는 쪽의 반대쪽으로 조금 비껴 쏜다: 다음 빈칸으로 건너가는 길에 조준탄이 겹치지 않게
				var tp = g.target_for(e.x, e.y)
				var ax: float = tp.x - 14.0 * e.v.get("dir", 1.0)
				P.fan(g, e, atan2(tp.y - e.y, ax - e.x), 3, 0.24, 132.0, "rice:gold"),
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
				constellation(g, e, pts, false, 1.4, 6),
		# 3) 금서 개봉: 기체를 두르는 별자리 그물 + 느린 글줄. 체력이 바닥나면 글자가 모였다 한꺼번에 덮친다
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			if P.tick(g, e, "n", 3.4):
				e.v.rot = e.v.get("rot", 0.0) + 0.5
				net(g, e, 5 if not low else 4, 62.0, e.v.rot)
			if not low and P.tick(g, e, "r", AS.seal_iv):
				e.v.gx = fold_x(g, e.v.get("gx", g.W / 2) + 70.0)
				text_row(g, [e.v.gx, fold_x(g, e.v.gx + g.W / 2.0)], AS.seal_gap, "glyph:violet", 64.0, 1.4)
			if low and P.tick(g, e, "g", 2.6):
				g.boss_attack(e, "attack2")
				g.efx("efx-library-sigil", 0.0, 0.0, {"follow": e.id, "sc": 1.6, "sp": 1.3})   # 이펙트: 금서의 마법진
				# 고리로 퍼졌다 멈추고, 다시 출발할 때 기체를 노린다
				P.ring(g, e, 22, 90.0, e.t, "glyph:gold", {"halt": 0.6, "hold": 0.8, "halt_aim": true}),
	],
}

# 두 번째 구역 보스: 금서의 악마 아스모 (구역마다 아스트레아와 번갈아). 정의는 asmo.gd
var more_bosses := [preload("res://game/content/worlds/asmo.gd").new().boss]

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
# 문어 수인: 촉수로 마법서를 펼쳐 둘레에 띄운다. 책은 실제 졸개(잡을 수 있다)라 저마다 마법진을 띄우고 제 탄을 쏜다.
# 문어가 다시 촉수를 휘두르면 떠 있는 책이 한꺼번에 읽히고(일제 사격), 빈자리에는 새 책이 펼쳐진다
const BOOK := {"life": 15.0, "iv": 2.4, "warn": 0.7, "call": 4.2, "r": 58.0}   # 책 졸개: 수명·사격 간격·마법진 예고·펼치기 간격·자리 반지름 (임시값. 체력은 enemies.book)

# 문어가 직접 쓰는 패턴 수치 (임시값)
#   swing: 촉수 휘두르기 주기(1·2페이즈), sw_warn: 촉수 끝 먹빛이 모이는 예고, sw_n: 촉수 하나가 뿜는 먹 줄기 탄 수,
#   sw_gap: 줄기 안 탄 간격, sw_lag: 촉수끼리 차례 간격, sw_sp: 줄기 빠르기, sw_av: 줄기가 휘어 도는 각속도
#   ink_fuse: 큰 먹탄이 터지기까지, ink_drop: 터질 때 작은 먹방울 수, ink_iv: 먹물 주기(1·2페이즈)
const OCTO := {"swing": [4.0, 4.4], "sw_warn": 0.6, "sw_n": 5, "sw_gap": 0.08, "sw_lag": 0.22, "sw_sp": 92.0, "sw_av": 0.45,
	"ink_fuse": 1.4, "ink_drop": 4, "ink_iv": [2.2, 2.4]}

static func octopus_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", BOOK.call): _books(g, e, 3)
	if P.tick(g, e, "i", OCTO.ink_iv[0]): _ink(g, e)
	if P.tick(g, e, "w", OCTO.swing[0]): _tentacle(g, e, 4)

static func octopus_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", BOOK.call - 0.4): _books(g, e, 4)
	if P.tick(g, e, "i", OCTO.ink_iv[1]): _ink(g, e)
	if P.tick(g, e, "w", OCTO.swing[1]): _tentacle(g, e, 4 if int(e.pt / OCTO.swing[1]) % 2 == 0 else 5)

## 촉수 끝 i (n 개 중): 문어 아래쪽 반원
static func _tip(e, i: int, n: int) -> Vector2:
	var a: float = PI * (0.12 + 0.76 * float(i) / (n - 1))
	return Vector2(e.x + cos(a) * 20.0, e.y + 6.0 + sin(a) * 14.0)

## 촉수 휘두르기: 촉수 끝마다 먹빛이 모였다가(예고) 차례로 휘어 도는 먹 줄기를 흩뿌린다.
## 휘두를 때마다 떠 있는 책이 한꺼번에 읽힌다 (마법진 예고 → 일제 사격)
static func _tentacle(g, e, n: int) -> void:
	g.boss_attack(e)
	var cw: bool = g.rng.randf() < 0.5   # 줄기가 휘는 쪽 (휘두를 때마다 무작위)
	for i in n:
		var q := _tip(e, i, n)
		var a0: float = atan2(q.y - e.y, q.x - e.x)
		var k: int = i if cw else n - 1 - i
		var t0: float = OCTO.sw_warn + k * OCTO.sw_lag
		g.efx("efx-gather-pink", q.x, q.y, {"sp": clampf(0.5 / t0, 0.4, 2.0)})   # 이펙트: 촉수 끝에 먹빛이 모인다 (예고)
		for j in OCTO.sw_n:
			# 첫 탄은 촉수 끝에서 흐리게 맺혀(맞지 않음) 줄기가 나갈 자리와 방향을 보여 준다
			P.later(g, e, t0 + j * OCTO.sw_gap, func(g2, e2):
				var p := _tip(e2, i, n)
				g2.shoot(p.x, p.y, a0 + (j - (OCTO.sw_n - 1) * 0.5) * 0.06 * (1.0 if cw else -1.0), OCTO.sw_sp, "rice:pink",
					{"av": OCTO.sw_av * (1.0 if cw else -1.0), "ghost": 0.12}))
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "book" and f.t >= 0.8: _book_warn(g, f)

## 책 자리 i (n 권 중): 문어 아래쪽 반원
static func _book_slot(g, e, i: int, n: int) -> Vector2:
	var a: float = PI + float(i + 1) / (n + 1) * PI
	return Vector2(clamp(e.x + cos(a) * BOOK.r * (1.0 + n * 0.08), 14.0, g.W - 14.0), e.y + 34.0 - sin(a) * 30.0)

## 마법서 펼치기: 이미 떠 있는 책은 곧바로 읽히고(마법진 → 사격), 빈자리에는 새 책이 문어에게서 날아가 펼쳐진다
static func _books(g, e, n: int) -> void:
	g.boss_attack(e)
	var have := {}
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "book": have[int(f.v.get("slot", -1))] = f
	var can: bool = g.summon_ok()   # 새 책은 떠 있던 책이 다 덮이고 잠시 뒤에만 (C.SUMMON)
	for i in n:
		if have.has(i):
			_book_warn(g, have[i])
			continue
		if not can: continue
		var to := _book_slot(g, e, i, n)
		var f = g.spawn_enemy("book", e.x, e.y + 10.0, "hold", "library")
		f.v = {"by": e.y + 10.0, "life": BOOK.life, "to": to, "slot": i, "kind": (i + e.v.get("bk", 0)) % 3}
		# 도착(0.8초)하자마자 첫 사격을 한다. 펼쳐질 자리에 뜨는 마법진이 그 예고다 (늦게 쏘면 유도 기본 공격에 먼저 잡혀 패턴이 안 보였다)
		f.v.fz = 0.8
		f.cd["f"] = BOOK.iv
		g.efx("efx-library-sigil", to.x, to.y, {"sp": 1.4, "a": 0.8})   # 이펙트: 책이 펼쳐질 자리에 마법진 (첫 사격 예고)
	e.v.bk = e.v.get("bk", 0) + 1

## 책 졸개의 한 걸음 (호스트): 제자리로 날아가 떠 있다가, 마법진을 띄운 뒤 제 탄을 쏜다
static func book_tick(g, e) -> void:
	var to: Vector2 = e.v.get("to", Vector2(e.x, e.v.by))
	e.x = lerp(e.x, to.x, min(1.0, g.dt * 4.0))
	e.v.by = lerp(float(e.v.by), to.y, min(1.0, g.dt * 4.0))
	if e.t < 0.8: return
	if P.tick(g, e, "f", BOOK.iv): _book_warn(g, e)
	if e.v.has("fz") and e.t >= e.v.fz:
		e.v.erase("fz")
		_book_fire(g, e.x, e.y, e.v.kind)
	if e.t > e.v.life - 0.35 and not e.v.has("bye"):
		e.v.bye = true
		g.efx("efx-pop-violet", e.x, e.y)   # 이펙트: 다 읽힌 책이 덮이며 사라진다

static func _book_warn(g, f) -> void:
	if f.v.has("fz"): return
	f.v.fz = f.t + BOOK.warn
	f.cd["f"] = BOOK.iv
	g.efx("efx-library-sigil", 0.0, 0.0, {"follow": f.id, "sp": 0.8 / BOOK.warn, "sc": 0.8})   # 이펙트: 책 위에 마법진 (예고)

static func _book_fire(g, x: float, y: float, kind: int) -> void:
	if kind == 0:
		for j in 5: g.shoot(x, y, P.DOWN + (j - 2) * 0.22, 90.0, "glyph:violet")
	elif kind == 1:
		P.ring_at(g, x, y, 6, 60.0, 0.3, "glyph:gold")
	else:
		var tp = g.target_for(x, y)
		for j in 3: g.shoot(x, y, atan2(tp.y - y, tp.x - x), 100.0 + j * 20.0, "glyph:blue")

## 먹물: 느리게 퍼지는 커다란 먹 구름. 1.4초 뒤 깜빡이고 작은 먹방울로 터진다
static func _ink(g, e) -> void:
	g.efx("efx-library-ink", e.x, e.y + 6.0, {"rot": P.aim(g, e)})   # 이펙트: 먹물을 뿜는다
	P.fan(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.6, 3, 1.0, 38.0, "voidbig:violet", {"tag": "oki", "fuse": OCTO.ink_fuse,
		"on_fuse": func(g2, b):
			g2.efx("efx-pop-violet", b.x, b.y)   # 이펙트: 먹 구름이 터진다
			# 터지는 자리에서 흐리게 번져 나온다 (곁에 붙어 있어도 바로 맞지 않게)
			P.ring_at(g2, b.x, b.y, OCTO.ink_drop, 70.0, g2.rng.randf() * TAU, "void:violet", {"ghost": 0.25})})
	P.later(g, e, OCTO.ink_fuse - 0.6, func(g2, _e2): g2.morph("oki", {"blink": 0.6}))   # 예고: 터지기 전 깜빡임

# 뱀 수인: 몸을 감은 두 마리 비늘 뱀(그림)이 보스 둘레를 돌며 머리에서 비늘 탄을 뱉어 감기는 나선이 되고, 낮게 휩쓰는 꼬리
#   2페이즈는 두 뱀이 서로 반대로 돌아 나선이 엇갈린다. 뱀의 자리는 페이즈 시간으로만 정해 게스트도 같은 그림을 그린다
const COIL := {"r": 22.0, "w1": 2.0, "w2": 1.875, "seg": 10}   # 머리 반지름·각속도(1·2페이즈)·마디 수 (임시값)

static func coil_head(e, tm: float, i: int) -> Vector2:
	var a: float = coil_a(e, tm, i)
	return Vector2(e.x, e.y) + Vector2(cos(a), sin(a)) * COIL.r

static func coil_a(e, tm: float, i: int) -> float:
	if e.phase == 0: return tm * COIL.w1 + i * PI
	return tm * COIL.w2 * (1.0 if i == 0 else -1.0)

static func serpent_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 0.14):
		for i in 2:
			var q := coil_head(e, e.pt, i)
			g.shoot(q.x, q.y, coil_a(e, e.pt, i), 74.0, "rice:green", {"av": 0.5})
	if P.tick(g, e, "t", 3.0) and e.pt >= e.v.get("L1k_end", -1.0): _tail(g, e)

static func serpent_2(g, e) -> void:
	P.run_later(g, e)
	# 엇갈린 나선
	if P.tick(g, e, "s", 0.16):
		for i in 2:
			var q := coil_head(e, e.pt, i)
			g.shoot(q.x, q.y, coil_a(e, e.pt, i), 72.0, "rice:green" if i == 0 else "rice:gold", {"av": 0.5 if i == 0 else -0.5})
	# 허물(겹)이 기체 높이까지 내려오는 동안은 꼬리를 쉰다: 위아래로 피하는 꼬리와 틈을 맞추는 허물이 겹쳐 조여지지 않게
	if P.tick(g, e, "t", 3.4) and e.pt >= e.v.get("L1k_end", -1.0): _tail(g, e)

## 그리기 (보기용): 보스를 감고 도는 두 마리 비늘 뱀. 머리에서 탄이 나온다
static func serpent_draw(c: CanvasItem, g, e) -> void:
	if e.state != "fight" or e.dead: return
	var tm: float = e.pt if g.auth else e.st
	var ctr := Vector2(e.x, e.y)
	for i in 2:
		var a0: float = coil_a(e, tm, i)
		var dir: float = 1.0 if e.phase == 0 or i == 0 else -1.0
		var body := Color("3aa070") if i == 0 or e.phase == 0 else Color("b09a3a")
		var belly := Color("b8f0a0") if i == 0 or e.phase == 0 else Color("ffe48a")
		for j in range(COIL.seg, -1, -1):
			var a: float = a0 - dir * j * 0.24
			var r: float = COIL.r - j * 0.9 + sin(tm * 6.0 - j * 0.9) * 1.2
			var q: Vector2 = ctr + Vector2(cos(a), sin(a)) * r
			var sz: float = 3.2 - j * 0.17
			c.draw_circle(q, sz + 0.8, Color(0.05, 0.12, 0.08, 0.85))
			c.draw_circle(q, sz, body)
			c.draw_circle(q + Vector2(-0.6, -0.6), sz * 0.45, belly)
		var h: Vector2 = coil_head(e, tm, i)
		D.dot(c, Rect2(h - Vector2(1, 1), Vector2(2, 2)), Color("ffe46a"), 0.7)

## 꼬리 휩쓸기: 아래쪽 가로 띠(예고) → 한쪽에서 낮게 쓸고 지나가는 물결 탄줄
static func _tail(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y, 200.0, g.H - 20.0)
	var left: bool = g.rng.randf() < 0.5
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 26.0, "60c080", 300.0)
	e.v.tail_end = e.pt + 1.5   # 예고(0.9초)와 쓸기 첫머리 동안은 허물(겹)이 새로 맺히지 않는다
	P.later(g, e, 0.9, func(g2, _e2):
		g2.efx("efx-library-scales", x, y, {"rot": a, "a": 0.8})   # 이펙트: 꼬리가 쓸고 간 자리에 비늘 빛
		for j in 8: g2.shoot(x, y - 12.0 + j * 3.4, a, 110.0 - j * 4.0, "rice:green", {"wa": 0.25, "wf": 5.0}))

# ══ 구역에 따른 패턴 겹: 깊은 구역에서 나오면 페이즈 패턴 위에 함께 돈다 (docs/ARCHITECTURE.md '구역에 따른 패턴 겹')
# 겹은 자기 타이머·이름("L…")만 쓰고 e.v.pos 를 건드리지 않는다. 바닥 패턴(체력 12% 아래) 중에는 쉰다
const LY := {"strike": 4.4, "twinkle": 5.2, "blot": 4.8, "shed": 5.6,   # 겹 주기(초, 임시값)
	"strike_warn": [1.4, 1.0]}   # 취소선 예고(초): 1페이즈, 나머지 페이즈

## 아스트레아 겹 1 · 취소선: 기체 높이 근처를 가로지르는 예고선이 1초 깜빡인 뒤, 한쪽 끝에서 가는 보랏빛 광선이 그어진다
static func astrea_strike(g, e) -> void:
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1s", LY.strike): return
	e.v.L1d = -e.v.get("L1d", 1.0)
	var ltr: bool = e.v.L1d > 0.0
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 30.0, 140.0, g.H - 16.0)
	# 1페이즈(낭독)는 내려오는 글줄이 위아래 길을 막아 비켜설 시간이 더 필요하다: 예고를 늘린다
	var w: float = LY.strike_warn[0] if e.phase == 0 else LY.strike_warn[1]
	g.beam(-4.0 if ltr else g.W + 4.0, y, 0.0 if ltr else PI, {"warn": w, "life": 0.35, "width": 6.0, "len": g.W + 8.0, "color": COL})
	# 이펙트: 깃펜이 줄을 그어 지운다 (보기용, 광선이 나가는 순간에 맞춘 재생 속도. 이펙트는 예고 1초 기준)
	g.efx("efx-layer-astrea-strike", g.W / 2.0, y, {"flip": not ltr, "sp": 1.0 / w})

## 아스트레아 겹 2 · 반짝이는 각주: 기체 위쪽 호를 따라 별 다섯이 차례로 반짝이며 맺히고(판정 없음), 맺힘이 끝나는 차례대로 기체를 노려 글자를 쏜다
static func astrea_twinkle(g, e) -> void:
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L2t", LY.twinkle): return
	var tp = g.target_for(e.x, e.y)
	var cx: float = clamp(tp.x, 80.0, g.W - 80.0)
	var cy: float = tp.y
	var rev: bool = g.rng.randf() < 0.5
	for i in 5:
		var k: int = 4 - i if rev else i
		var th: float = -PI * 0.85 + k * PI * 0.175
		var x: float = clamp(cx + cos(th) * 104.0, 10.0, g.W - 10.0)
		var y: float = clamp(cy + sin(th) * 104.0, 104.0, g.H - 10.0)
		var t: float = 0.9 + i * 0.2
		g.efx("efx-library-star", x, y, {"sp": 0.8 / t})   # 이펙트: 별빛이 맺혔다가 번쩍인다
		g.shoot(x, y, P.DOWN, 0.0, "star:pink", {"ghost": t, "fuse": t, "on_fuse": func(g2, b):
			var p = g2.target_for(b.x, b.y)
			g2.shoot(b.x, b.y, atan2(p.y - b.y, p.x - b.x), 150.0, "glyph:gold", {"ghost": 0.15})})

## 문어 수인 겹 · 먹물 얼룩: 기체 둘레 세 곳에 먹물이 번지고(흐린 맺힘) 큰 먹 얼룩이 잠시 머물다 작은 방울로 터진다
static func octopus_blot(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1i", LY.blot): return
	var tp = g.target_for(e.x, e.y)
	var off: float = g.rng.randf() * TAU
	for i in 3:
		var a: float = off + float(i) / 3.0 * TAU
		var x: float = clamp(tp.x + cos(a) * 58.0, 12.0, g.W - 12.0)
		var y: float = clamp(tp.y + sin(a) * 58.0, 120.0, g.H - 12.0)
		g.efx("efx-library-ink", x, y, {"rot": a, "sc": 0.8})   # 이펙트: 먹물이 번진다
		g.shoot(x, y, P.DOWN, 0.0, "voidbig:violet", {"ghost": 0.9, "fuse": 3.0, "tag": "L1i", "on_fuse": func(g2, b):
			g2.efx("efx-pop-violet", b.x, b.y)
			# 깜빡인 얼룩에서 흐리게 번져 나온다 (곁에 붙어 있어도 바로 맞지 않게)
			P.ring_at(g2, b.x, b.y, 6, 44.0, a, "void:violet", {"ghost": 0.25})})
	P.later(g, e, 2.4, func(g2, _e2): g2.morph("L1i", {"blink": 0.6}))

const SHED := {"sp": 46.0}   # 허물이 내려오는 빠르기 (임시값)

## 뱀 수인 겹 · 허물: 기체 위쪽에 물결 모양 허물(비늘 탄 줄)이 흐리게 맺혔다가 그대로 천천히 내려온다. 기체 근처에 틈 하나
static func serpent_shed(g, e) -> void:
	if e.hp / e.mx < 0.12: return
	if e.pt < e.v.get("tail_end", -1.0): return   # 꼬리 휩쓸기 예고 중에는 미룬다 (둘이 한꺼번에 조여 오지 않게)
	if not P.tick(g, e, "L1k", LY.shed): return
	var tp = g.target_for(e.x, e.y)
	var y0: float = clamp(tp.y - 120.0, 110.0, g.H - 200.0)
	var ph: float = g.rng.randf() * TAU
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 100.0, 30.0, g.W - 30.0)
	var x := 8.0
	while x < g.W - 4.0:
		var y: float = y0 + sin(x * 0.045 + ph) * 18.0
		if abs(x - gx) > 27.0:
			# 허물은 흰 조각: 2페이즈 나선의 금빛 비늘 탄(rice:gold)과 섞이면 틈이 안 읽혀서 모양·색을 달리했다
			g.shoot(x, y, P.DOWN, SHED.sp, "shard:white", {"halt": 0.001, "hold": 0.9, "ghost": 0.9})
		x += 14.0
	# 허물이 기체 높이를 지나갈 때까지 꼬리 휩쓸기를 쉬게 표시한다 (serpent_1·2 가 본다)
	e.v.L1k_end = e.pt + 0.9 + maxf(0.0, tp.y - y0 + 30.0) / SHED.sp
	g.efx("efx-library-scales", 0.0, y0, {"a": 0.7})   # 이펙트: 허물이 벗겨지는 비늘 빛
	g.efx("efx-gather-green", gx, y0, {"sp": 0.55})   # 이펙트: 틈 자리

var midbosses := [
	{"id": "octopus", "name": "문어 수인", "title": "책을 펼친 문어", "color": "d06aa0",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["펼친 마법서", "서가 전부"],
		"layers": [func(g, e): octopus_blot(g, e)],
		"phases": [func(g, e): octopus_1(g, e), func(g, e): octopus_2(g, e)]},
	{"id": "serpent", "name": "뱀 수인", "title": "서고를 감는 뱀", "color": "60c080",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["감기는 나선", "엇갈린 나선"],
		"layers": [func(g, e): serpent_shed(g, e)],
		"phases": [func(g, e): serpent_1(g, e), func(g, e): serpent_2(g, e)],
		"draw": func(c, g, e): serpent_draw(c, g, e)},
]
