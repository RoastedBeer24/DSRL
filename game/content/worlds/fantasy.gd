# 하이판타지 세계 (임시)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "fantasy"
var name := "마법 왕국의 하늘"
var final := false
var music := "world-fantasy"
var bg := ["0e1830", "182848", "203860", "ffe9a0"]
var enemies := {
	"a": {"spr": "imp", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.7 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 128.0, "orb:blue")},
	"b": {"spr": "tome", "hp": 48.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 1.9): P.ring(g, e, 8 + 2 * g.zone, 34.0, e.t, "orb:gold", {"acc": 1.1, "max": 150.0})},
	"c": {"spr": "crystal", "hp": 20.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8):
				e.v.a = e.v.get("a", 0.0) + 0.4
				P.ring(g, e, 4, 84.0, e.v.a, "rice:blue"),
		"death": func(g, e): P.ring(g, e, 6, 78.0, 0.3, "orb:blue")},
}

# 물약병: 던져서 잠시 뒤 별 고리로 터진다
static func potion(g, e, n: int) -> void:
	var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.5
	g.shoot(e.x, e.y, a, 120.0, "potion:green", {"fuse": 0.85 + g.rng.randf() * 0.3, "on_fuse": func(g2, b):
		# 이펙트: 병이 깨져 물약이 튀고, 별빛 폭죽이 터진다
		g2.efx("efx-fantasy-potion-pop", b.x, b.y)
		g2.efx("efx-fantasy-star-burst-pink", b.x, b.y, {"sc": 0.8, "a": 0.75})
		P.ring_at(g2, b.x, b.y, n, 82.0, g2.rng.randf() * TAU, "star:pink")})

## 바닥(체력 12% 아래) · 대소동 피날레: 가운데에서 두 갈래 별 나선 + 물약병
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 92.0)
	e.v.move_k = 1.5
	if P.tick(g, e, "fs", 0.14):
		e.v.fa = e.v.get("fa", 0.0) + 0.37
		g.shoot(e.x, e.y, e.v.fa, 84.0, "star:gold")
		g.shoot(e.x, e.y, -e.v.fa + PI, 84.0, "star:pink")
	if P.tick(g, e, "fp", 1.7):
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.15})   # 이펙트: 대소동의 마법진
		potion(g, e, 8)
	return true

var boss := {
	"id": "noel", "name": "노엘", "title": "장난꾸러기 고양이 마녀", "color": "8a9aff", "music": "boss-noel",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["별사탕 폭죽", "발자국 산책", "빗자루 대소동"],
	"phases": [
		# 1) 색이 번갈아 바뀌는 별 고리 + 벽에 튕기는 별
		func(g, e):
			if P.tick(g, e, "r", 1.0):
				g.boss_attack(e)
				e.v.s = not e.v.get("s", false)
				P.ring(g, e, 14, 42.0, 0.0 if e.v.s else TAU / 28.0, "star:gold" if e.v.s else "star:blue", {"acc": 0.9, "max": 126.0})
				# 이펙트: 고리 색에 맞춘 별빛 폭죽, 두 번에 한 번 발밑 마법진
				g.efx("efx-fantasy-star-burst" if e.v.s else "efx-fantasy-star-burst-blue", e.x, e.y)
				if e.v.s: g.efx("efx-fantasy-magic-circle", 0.0, 0.0, {"follow": e.id, "under": true})
			if P.tick(g, e, "b", 2.3): P.fan(g, e, P.aim(g, e), 3, 0.7, 134.0, "star:pink", {"bounce": 1}),
		# 2) 좌우로 오가며 찍히는 발자국 줄 + 물약병
		func(g, e):
			if P.tick(g, e, "p", 0.2):
				e.v.n = e.v.get("n", 0) + 1
				var x: float = g.W / 2 + sin(e.pt * 1.6) * 112.0 + (7.0 if e.v.n % 2 else -7.0)
				g.shoot(x, -6.0, P.DOWN, 92.0, "paw:violet")
			if P.tick(g, e, "t", 2.4):
				g.boss_attack(e)
				g.efx("efx-fantasy-magic-circle", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 물약을 부르는 마법진
				potion(g, e, 12),
		# 3) 빗자루를 타고 좌우로 내달리며 별을 흘리고, 물약병을 던진다
		func(g, e):
			if finale(g, e): return
			e.v.side = e.v.get("side", 1.0)
			e.v.pos = Vector2(g.W / 2 + e.v.side * 100.0, 70.0 + sin(e.pt * 3.0) * 10.0)
			e.v.move_k = 2.6
			if abs(e.x - e.v.pos.x) < 14.0 and P.tick(g, e, "turn", 0.5):
				e.v.side = -e.v.side
				g.boss_attack(e)
				g.efx("efx-fantasy-star-burst", e.x, e.y, {"sc": 1.2})   # 이펙트: 빗자루를 홱 틀며 별가루가 튄다
				potion(g, e, 10)
			if P.tick(g, e, "s", 0.1): g.shoot(e.x, e.y + 8.0, P.DOWN + (g.rng.randf() - 0.5) * 0.7, 70.0 + g.rng.randf() * 50.0, "star:gold")
			if P.tick(g, e, "r", 2.6):
				P.ring(g, e, 12, 70.0, e.t, "paw:pink")
				g.efx("efx-fantasy-star-burst-pink", e.x, e.y),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "마법 왕국",
	"phase": func(g, e):
		# 뒤집힌 별사탕: 빙글빙글 돌며 퍼지는 별 + 던진 물약이 공허 고리로 터진다
		if P.tick(g, e, "d1", 0.95):
			g.boss_attack(e)
			e.v.ds = -e.v.get("ds", 1.0)
			P.ring(g, e, 16, 46.0, e.t, "star:pink" if e.v.ds > 0 else "star:blue", {"acc": 0.8, "max": 118.0, "av": 0.5 * e.v.ds})
			g.efx("efx-fantasy-star-burst-pink" if e.v.ds > 0 else "efx-fantasy-star-burst-blue", e.x, e.y)   # 이펙트: 별빛 폭죽
		if P.tick(g, e, "d2", 1.5):
			var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.5
			g.shoot(e.x, e.y, a, 120.0, "potion:green", {"fuse": 0.9, "on_fuse": func(g2, b):
				g2.efx("efx-fantasy-potion-pop-void", b.x, b.y)   # 이펙트: 공허로 물든 물약이 깨진다
				P.ring_at(g2, b.x, b.y, 12, 72.0, g2.rng.randf() * TAU, "void:violet")}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 룬 검기사: 기체 둘레에 룬이 새겨졌다가 십자로 터진다
static func runeknight_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "g", 2.3):
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-blue", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 검기사 발밑 마법진
		var tp = g.target_for(e.x, e.y)
		for k in 3:
			var a: float = g.rng.randf() * TAU
			var x: float = clamp(tp.x + cos(a) * 54.0, 14.0, g.W - 14.0)
			var y: float = clamp(tp.y + sin(a) * 54.0, 120.0, g.H - 14.0)
			# 이펙트: 룬이 한 획씩 새겨지고(efx-fantasy-rune-mark), 터질 때 대각선 빛 칼날(efx-fantasy-rune-cross)
			g.efx("efx-fantasy-rune-mark", x, y)
			P.mark(g, x, y, 1.0, "glyph:blue", func(g2, mx, my):
				g2.efx("efx-fantasy-rune-cross", mx, my)
				P.ring_at(g2, mx, my, 4, 70.0, PI / 4.0, "glyph:blue"), false)
	# 검격: 조준한 호
	if P.tick(g, e, "s", 1.5): _slash(g, e, 7, 1.1, 100.0)

static func runeknight_2(g, e) -> void:
	P.run_later(g, e)
	# 룬 감옥: 기체를 둘러싼 룬 고리가 맺힌 뒤 안쪽으로 천천히 조여 온다 (한쪽은 비어 있다)
	if P.tick(g, e, "p", 3.4):
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 감옥을 여는 마법진
		var tp = g.target_for(e.x, e.y)
		var gap: float = g.rng.randf() * TAU
		for i in 16:
			var a: float = float(i) / 16.0 * TAU
			if abs(angle_difference(a, gap)) < 0.45: continue
			var x: float = tp.x + cos(a) * 78.0
			var y: float = tp.y + sin(a) * 78.0
			P.charged(g, x, y, a + PI, 42.0, "glyph:violet", 0.9, {"no_fx": true})
			g.efx("efx-fantasy-rune-mark", x, y, {"sc": 0.7, "sp": 1.0 / 0.9, "col": "e0c8ff"})   # 이펙트: 고리의 룬마다 새겨진다
	if P.tick(g, e, "s", 1.7): _slash(g, e, 5, 0.8, 110.0)

## 검격: 조준한 호 + 그 방향으로 초승달 검기 이펙트
static func _slash(g, e, n: int, spread: float, sp: float) -> void:
	var a: float = P.aim(g, e)
	P.fan(g, e, a, n, spread, sp, "rice:blue")
	g.efx("efx-fantasy-slash", e.x, e.y, {"rot": a})

# 별창 기사: 예고선을 따라 창을 찌르고, 별이 쏟아진다
static func starlancer_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "l", 2.2):
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		var ex: float = e.x
		var ey: float = e.y
		g.beam(ex, ey, a, {"warn": 0.85, "life": 0.22, "width": 10.0, "color": "ffd86a", "len": 600.0})
		g.efx("efx-fantasy-magic-circle-gold", 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.2})   # 이펙트: 창에 별빛을 모으는 마법진
		# 찌른 끝(화면 가장자리 쪽)에서 별이 흩어진다
		P.later(g, e, 0.9, func(g2, _e2):
			for i in 6:
				var d: float = 80.0 + i * 45.0
				g2.efx("efx-fantasy-star-burst", ex + cos(a) * d, ey + sin(a) * d, {"sc": 0.75, "a": 0.8})   # 이펙트: 창이 지나간 자리의 별빛
				P.ring_at(g2, ex + cos(a) * d, ey + sin(a) * d, 3, 40.0, i * 0.7, "star:gold", {"ghost": 0.45}))
	if P.tick(g, e, "r", 1.4): P.ring(g, e, 10, 60.0, e.t, "star:blue")

static func starlancer_2(g, e) -> void:
	P.run_later(g, e)
	# 유성 돌격: 자리를 옮기며 찌르기 + 위에서 표식이 깜빡인 줄로 별똥별
	if P.tick(g, e, "mv", 3.0): e.v.pos = Vector2(40.0 + g.rng.randf() * (g.W - 80.0), 70.0 + g.rng.randf() * 30.0)
	if P.tick(g, e, "l", 1.8):
		g.boss_attack(e)
		g.beam(e.x, e.y, P.aim(g, e), {"warn": 0.85, "life": 0.22, "width": 10.0, "color": "ffd86a", "len": 600.0})
		g.efx("efx-fantasy-magic-circle-gold", 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.2})
	if P.tick(g, e, "m", 1.3):
		var x: float = 14.0 + g.rng.randf() * (g.W - 28.0)
		P.warn_line(g, x, -10.0, P.DOWN + 0.15, 0.7, 8.0, "ffe8a0")
		P.later(g, e, 0.7, func(g2, _e2):
			g2.efx("efx-fantasy-star-burst", x + 1.0, 6.0, {"sc": 0.9})   # 이펙트: 별똥별이 하늘 끝에서 반짝이며 쏟아진다
			for j in 5: g2.shoot(x, -6.0 - j * 9.0, P.DOWN + 0.15, 170.0, "star:gold"))
	if P.tick(g, e, "r", 1.6): P.ring(g, e, 10, 58.0, e.t, "star:blue")

var midbosses := [
	{"id": "runeknight", "name": "룬 검기사", "title": "룬을 새긴 검", "color": "6a9aff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["룬 새기기", "룬 감옥"],
		"phases": [func(g, e): runeknight_1(g, e), func(g, e): runeknight_2(g, e)]},
	{"id": "starlancer", "name": "별창 기사", "title": "별을 꿰는 창", "color": "ffd86a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["별창 찌르기", "유성 돌격"],
		"phases": [func(g, e): starlancer_1(g, e), func(g, e): starlancer_2(g, e)]},
]
