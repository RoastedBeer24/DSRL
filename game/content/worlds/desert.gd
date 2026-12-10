# 태양의 사막: 모래 폭풍 속 황금 신전. 보스는 태양신의 무녀 네페르 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "desert"
var name := "태양의 사막 하늘"
var final := false
var music := "world-desert"
var bg := ["2a1608", "4a2a10", "6a4018", "ffe0a0"]
var enemies := {
	"a": {"spr": "beetle", "hp": 9.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.9 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 126.0, "scarab:gold")},
	"b": {"spr": "obelisk", "hp": 56.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 40.0, e.t, "grain:gold", {"acc": 1.0, "max": 130.0})},
	"c": {"spr": "cobra", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 5, 0.7, 112.0, "rice:orange"),
		"death": func(g, e): P.ring(g, e, 6, 74.0, 0.1, "grain:orange")},
}

# 갈라지는 스카라베: 날아가다 셋으로 갈라진다
static func scarab(g, e, a: float, sp: float) -> void:
	g.shoot(e.x, e.y, a, sp, "scarab:gold", {"fuse": 0.9, "on_fuse": func(g2, b):
		for d in [-0.5, 0.0, 0.5]: g2.shoot(b.x, b.y, b.ang + d, sp * 0.9, "grain:orange")})

var boss := {
	"id": "nefer", "name": "네페르", "title": "태양신의 무녀", "color": "ffd24a", "music": "boss-nefer",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 16.0, "score": 5000,
	"phase_names": ["태양의 눈", "모래 폭풍", "일식"],
	"sand": [1],     # 이 페이즈에서는 모래 폭풍이 분다 (탄이 바람에 밀린다)
	"phases": [
		# 1) 태양 원반에서 갈래 광선 + 금빛 고리
		func(g, e):
			if P.tick(g, e, "l", 2.4):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				for i in 3: g.beam(e.x, e.y, a + (i - 1) * 0.55, {"warn": 0.85, "life": 0.45, "width": 9.0, "color": "ffd24a"})
			if P.tick(g, e, "r", 0.9): P.ring(g, e, 14, 76.0, e.t, "orb:gold"),
		# 2) 모래 폭풍: 바람에 밀리는 모래알이 쏟아지고, 스카라베가 갈라진다. 바람은 4초마다 방향을 바꾼다
		func(g, e):
			var wind: float = 42.0 if int(e.pt / 4.0) % 2 == 0 else -42.0
			if P.tick(g, e, "s", 0.11): g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN, 80.0 + g.rng.randf() * 30.0, "grain:gold", {"wx": wind})
			if P.tick(g, e, "c", 1.7):
				g.boss_attack(e)
				for i in 3: scarab(g, e, P.aim(g, e) + (i - 1) * 0.45, 110.0),
		# 3) 일식: 가운데 선 무녀를 축으로 네 갈래 광선이 돌아가고, 모래 나선과 스카라베
		func(g, e):
			e.v.pos = Vector2(g.W / 2, 96.0)
			if P.tick(g, e, "l", 2.2):
				g.boss_attack(e)
				e.v.r = e.v.get("r", 0.3) + 0.42
				for i in 4: g.beam(e.x, e.y, e.v.r + i * PI / 2, {"warn": 1.0, "life": 0.5, "width": 10.0, "color": "ff9a3c"})
			if P.tick(g, e, "s", 0.1):
				e.v.a = e.v.get("a", 0.0) + 0.31
				g.shoot(e.x, e.y, e.v.a, 92.0, "grain:gold")
			if P.tick(g, e, "c", 2.9): scarab(g, e, P.aim(g, e), 120.0),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "태양의 사막",
	"phase": func(g, e):
		# 검은 태양: 니힐 둘레를 도는 광선 둘 + 갈라지는 스카라베
		if P.tick(g, e, "d1", 2.6):
			g.boss_attack(e)
			var a0: float = g.rng.randf() * TAU
			for k in 2: g.beam(e.x, e.y, a0 + k * PI, {"warn": 0.9, "life": 0.6, "width": 9.0, "color": "ffd24a"})
		if P.tick(g, e, "d2", 0.9): scarab(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.8, 100.0)
		if P.tick(g, e, "d3", 1.3): P.ring(g, e, 16, 62.0, e.t, "grain:gold", {"av": 0.3}),
}
