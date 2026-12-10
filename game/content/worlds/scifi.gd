# SF 폐허 세계 (임시)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "scifi"
var name := "폐허 도시의 하늘"
var final := false
var music := "world-scifi"
var bg := ["0c1a1c", "12282a", "1a383a", "8affc0"]
var enemies := {
	"a": {"spr": "drone", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 2.0 / g.diff):
			var a: float = P.aim(g, e)
			for s in [150.0, 134.0, 118.0]: g.shoot(e.x, e.y, a, s, "rice:green")},
	"b": {"spr": "turret", "hp": 52.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1):
			var a: float = P.aim(g, e)
			P.fan(g, e, a, 3, 0.34, 128.0, "rice:cyan")
			P.fan(g, e, a, 1 + g.zone, 0.34, 104.0, "rice:cyan")},
	"c": {"spr": "mine", "hp": 16.0, "r": 7.0, "score": 200, "death": func(g, e): P.ring(g, e, 8, 74.0, 0.2, "orb:green")},
	# FA-00 이 부르는 포대 드론
	"bit": {"spr": "bit", "hp": 70.0, "r": 7.0, "score": 300, "fire": func(g, e):
		if P.tick(g, e, "a", 1.5): P.fan(g, e, P.aim(g, e), 2, 0.16, 150.0, "bolt:cyan")},
}

static func missiles(g, e, n: int) -> void:
	for i in n:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		g.shoot(e.x + side * 16.0, e.y, -PI / 2 + side * (0.9 + 0.3 * (i / 2)), 80.0, "missile:red",
			{"home": 2.6, "home_t": 1.5, "acc": 0.9, "max": 185.0, "target": g.target_for(e.x, e.y).idx})

var boss := {
	"id": "fa00", "name": "FA-00", "title": "군사용 안드로이드", "color": "5ff0ff", "music": "boss-fa00",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["정밀 사격", "미사일 포화", "전탄 발사"],
	"phases": [
		# 1) 좌우 포구의 교차 사격 + 예고 뒤 나가는 조준 광선
		func(g, e):
			if P.tick(g, e, "s", 0.12):
				var a: float = sin(e.pt * 1.5) * 0.95
				g.shoot(e.x - 14.0, e.y + 10.0, P.DOWN + a, 150.0, "bolt:cyan")
				g.shoot(e.x + 14.0, e.y + 10.0, P.DOWN - a, 150.0, "bolt:cyan")
			if P.tick(g, e, "l", 2.6):
				g.boss_attack(e)
				g.beam(e.x, e.y, P.aim(g, e), {"warn": 0.85, "life": 0.45, "width": 9.0}),
		# 2) 유도 미사일 일제 발사 + 세로 광선 격자
		func(g, e):
			if P.tick(g, e, "m", 2.7):
				g.boss_attack(e)
				missiles(g, e, 4)
			if P.tick(g, e, "g", 3.3):
				e.v.k = e.v.get("k", 0) + 1
				for i in 4: g.beam(34.0 + i * 67.0 + (33.0 if e.v.k % 2 else 0.0), -4.0, P.DOWN, {"warn": 1.0, "life": 0.5, "width": 12.0})
			if P.tick(g, e, "c", 0.5): P.rain(g, 104.0, "orb:cyan"),
		# 3) 포대 드론 호출 + 부채꼴 광선 + 고속 탄 고리
		func(g, e):
			if not e.v.has("bits"):
				e.v.bits = true
				for sx in [-1.0, 1.0]:
					var f = g.spawn_enemy("bit", g.W / 2 + sx * 96.0, 150.0, "hold", "scifi")
					f.v = {"by": 150.0, "life": 26.0}
			if P.tick(g, e, "l", 3.0):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				for i in 5: g.beam(e.x, e.y, a + (i - 2) * 0.34, {"warn": 0.8 + abs(i - 2) * 0.12, "life": 0.4, "width": 8.0})
			if P.tick(g, e, "r", 1.5): P.ring(g, e, 18, 140.0, e.t, "bolt:cyan")
			if P.tick(g, e, "m", 4.2): missiles(g, e, 2),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "폐허 도시",
	"phase": func(g, e):
		# 공허 포격: 화면 위 아무 데서나 기체를 노린 광선 + 따라오는 미사일
		if P.tick(g, e, "d1", 1.35):
			g.boss_attack(e)
			var tp = g.target_for(e.x, e.y)
			var x0: float = 20.0 + g.rng.randf() * (g.W - 40.0)
			g.beam(x0, -4.0, atan2(tp.y + 4.0, tp.x - x0), {"warn": 0.85, "life": 0.4, "width": 8.0, "color": "5ff0ff"})
		if P.tick(g, e, "d2", 2.2): missiles(g, e, 2)
		if P.tick(g, e, "d3", 0.5): P.fan(g, e, P.aim(g, e), 3, 0.3, 140.0, "bolt:cyan"),
}
