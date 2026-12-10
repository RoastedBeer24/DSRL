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
		P.ring_at(g2, b.x, b.y, n, 82.0, g2.rng.randf() * TAU, "star:pink")})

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
			if P.tick(g, e, "b", 2.3): P.fan(g, e, P.aim(g, e), 3, 0.7, 134.0, "star:pink", {"bounce": 1}),
		# 2) 좌우로 오가며 찍히는 발자국 줄 + 물약병
		func(g, e):
			if P.tick(g, e, "p", 0.2):
				e.v.n = e.v.get("n", 0) + 1
				var x: float = g.W / 2 + sin(e.pt * 1.6) * 112.0 + (7.0 if e.v.n % 2 else -7.0)
				g.shoot(x, -6.0, P.DOWN, 92.0, "paw:violet")
			if P.tick(g, e, "t", 2.4):
				g.boss_attack(e)
				potion(g, e, 12),
		# 3) 빗자루를 타고 좌우로 내달리며 별을 흘리고, 물약병을 던진다
		func(g, e):
			e.v.side = e.v.get("side", 1.0)
			e.v.pos = Vector2(g.W / 2 + e.v.side * 100.0, 70.0 + sin(e.pt * 3.0) * 10.0)
			e.v.move_k = 2.6
			if abs(e.x - e.v.pos.x) < 14.0 and P.tick(g, e, "turn", 0.5):
				e.v.side = -e.v.side
				g.boss_attack(e)
				potion(g, e, 10)
			if P.tick(g, e, "s", 0.1): g.shoot(e.x, e.y + 8.0, P.DOWN + (g.rng.randf() - 0.5) * 0.7, 70.0 + g.rng.randf() * 50.0, "star:gold")
			if P.tick(g, e, "r", 2.6): P.ring(g, e, 12, 70.0, e.t, "paw:pink"),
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
		if P.tick(g, e, "d2", 1.5):
			var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.5
			g.shoot(e.x, e.y, a, 120.0, "potion:green", {"fuse": 0.9, "on_fuse": func(g2, b):
				P.ring_at(g2, b.x, b.y, 12, 72.0, g2.rng.randf() * TAU, "void:violet")}),
}
