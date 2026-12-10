# 저승 등불 거리: 끝없는 등불과 유령의 동양풍 저승. 보스는 사신 시오리 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "underworld"
var name := "저승 등불 거리의 하늘"
var final := false
var wip := true   # 작업 중: 도트·대사·브금이 들어오기 전까지 무작위 구역에서 뺀다 (시험 명령으로는 들어갈 수 있다)
var music := "world-underworld"
var bg := ["0a0a18", "141430", "1e1e44", "9ab8ff"]
var enemies := {
	"a": {"spr": "soulfire", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 116.0, "soul:blue")},
	"b": {"spr": "ghost", "hp": 50.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.0): P.ring(g, e, 10 + 2 * g.zone, 34.0, e.t, "soul:white", {"acc": 1.1, "max": 118.0})},
	"c": {"spr": "oni", "hp": 20.0, "r": 8.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 3, 0.42, 120.0, "orb:red"),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.4, "soul:blue")},
}

# 낫의 호: 조준한 방향으로 초승달 모양 탄 줄. 가운데가 빠르고 끝이 느려 휜 날처럼 퍼진다
static func scythe(g, e, a: float, n: int, kind: String) -> void:
	for i in n:
		var o: float = float(i) / (n - 1) - 0.5
		g.shoot(e.x, e.y, a + o * 2.2, 70.0 + 70.0 * (1.0 - abs(o) * 2.0), kind)

var boss := {
	"id": "shiori", "name": "시오리", "title": "혼을 거두는 사신", "color": "e06a8a", "music": "boss-shiori",
	"hp": 2450.0, "r": 15.0, "score": 5000,
	"phase_names": ["혼 거두기", "낫의 달", "등불 끄기"],
	"dark": [2],     # 이 페이즈에서는 시야가 좁아진다
	"phases": [
		# 1) 퍼졌다가 돌아와 쫓아오는 혼불 + 느린 고리
		func(g, e):
			if P.tick(g, e, "h", 1.4):
				g.boss_attack(e)
				var tgt: int = g.target_for(e.x, e.y).idx
				P.ring(g, e, 6, 90.0, e.t, "soul:blue", {"home": 1.9, "home_t": 1.3, "acc": 0.3, "max": 130.0, "target": tgt})
			if P.tick(g, e, "r", 0.7): P.ring(g, e, 10, 58.0, -e.t * 0.5, "orb:blue"),
		# 2) 낫이 그리는 초승달 + 좌우에서 겹쳐 오는 반대 방향 호
		func(g, e):
			if P.tick(g, e, "s", 1.7):
				g.boss_attack(e)
				e.v.k = e.v.get("k", 0) + 1
				scythe(g, e, P.aim(g, e) + (0.35 if e.v.k % 2 else -0.35), 19, "soul:white")
			if P.tick(g, e, "f", 0.55): P.fan(g, e, P.aim(g, e), 3, 0.3, 130.0, "orb:red"),
		# 3) 등불이 꺼진다: 시야가 좁아진 채 느린 혼불이 사방에서 모여든다
		func(g, e):
			if P.tick(g, e, "r", 0.85):
				P.ring(g, e, 12, 62.0, e.t * 0.8, "soul:blue", {"wa": 0.25, "wf": 3.0})
			if P.tick(g, e, "h", 2.0):
				g.boss_attack(e)
				var tgt2: int = g.target_for(e.x, e.y).idx
				for sx in [-1.0, 1.0]:
					g.shoot(g.W / 2 + sx * 130.0, 40.0, P.DOWN, 60.0, "big:blue", {"home": 1.3, "home_t": 2.5, "target": tgt2})
			if P.tick(g, e, "s", 3.1): scythe(g, e, P.aim(g, e), 13, "soul:white"),
	],
}
