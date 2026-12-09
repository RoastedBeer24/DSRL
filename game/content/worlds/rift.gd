# 최종 구역: 균열의 근원 (임시). final 세계는 구역 무작위 뽑기에 들어가지 않고 마지막에만 나온다.
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const Fantasy = preload("res://game/content/worlds/fantasy.gd")
const Scifi = preload("res://game/content/worlds/scifi.gd")

var id := "rift"
var name := "균열의 근원"
var final := true
var music := "boss-nihil"     # 웨이브 없이 바로 보스라 처음부터 보스 곡
var line := "여기가 하늘이 찢어진 곳… 좋아, 꼼꼼하게 꿰매 줄게!"
var face := "smile"
var bg := ["14081c", "221030", "341848", "e0b0ff"]
var enemies := {}

# 균열: 선을 따라 조각이 맺혔다가 양옆으로 갈라져 나간다
static func crack(g, n: int, kind: String) -> void:
	var o := Vector2(30.0 + g.rng.randf() * (g.W - 60.0), 40.0 + g.rng.randf() * 150.0)
	var a: float = g.rng.randf() * PI
	for i in n:
		var d: float = (i - (n - 1) / 2.0) * 13.0
		var q := o + Vector2(cos(a), sin(a)) * d
		if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 4.0: continue
		for s in [-1.0, 1.0]:
			g.shoot(q.x, q.y, a + s * PI / 2, 5.0, kind, {"acc": 2.6, "max": 132.0})

var boss := {
	"id": "nihil", "name": "니힐", "title": "균열의 소녀", "color": "b47aff", "music": "boss-nihil",
	"hp": 4600.0, "r": 20.0, "score": 30000,
	"phase_names": ["균열", "공허", "섞이는 세계", "종막 · 조용한 하늘"],
	"phases": [
		# 1) 하늘에 금이 가고 조각이 쏟아진다 + 느린 공허 고리
		func(g, e):
			if P.tick(g, e, "c", 1.5):
				g.boss_attack(e)
				crack(g, 9, "shard:violet")
			if P.tick(g, e, "r", 2.2): P.ring(g, e, 12, 52.0, e.t, "void:violet"),
		# 2) 큰 공허 구체가 다가와 터진다 + 두 갈래 조각 나선
		func(g, e):
			if P.tick(g, e, "v", 2.1):
				g.boss_attack(e)
				g.shoot(e.x, e.y, P.aim(g, e), 58.0, "voidbig:violet", {"fuse": 1.9, "on_fuse": func(g2, b):
					P.ring_at(g2, b.x, b.y, 14, 86.0, g2.rng.randf() * TAU, "void:violet")})
			if P.tick(g, e, "s", 0.12):
				e.v.a = e.v.get("a", 0.0) + 0.27
				g.shoot(e.x, e.y, e.v.a, 84.0, "shard:white", {"av": 0.2})
				g.shoot(e.x, e.y, e.v.a + PI, 84.0, "shard:violet", {"av": 0.2}),
		# 3) 지나온 세계의 탄이 차례로 섞여 든다: 검은 부적 → 별과 물약 → 광선과 미사일
		func(g, e):
			var k: int = int(e.pt / 3.2) % 3
			if k == 0:
				if P.tick(g, e, "a", 0.34):
					g.boss_attack(e)
					P.fan(g, e, P.aim(g, e), 7, 1.2, 126.0, "ofuda:dark")
				if P.tick(g, e, "a2", 1.6): P.ring(g, e, 10, 62.0, e.t, "flame:red")
			elif k == 1:
				if P.tick(g, e, "b", 0.9):
					g.boss_attack(e)
					P.ring(g, e, 14, 44.0, e.t, "star:gold", {"acc": 0.9, "max": 124.0})
				if P.tick(g, e, "b2", 1.6): Fantasy.potion(g, e, 10)
			else:
				if P.tick(g, e, "c", 1.5):
					g.boss_attack(e)
					g.beam(e.x, e.y, P.aim(g, e), {"warn": 0.8, "life": 0.45, "width": 9.0, "color": "b47aff"})
				if P.tick(g, e, "c2", 1.6): Scifi.missiles(g, e, 2)
			if P.tick(g, e, "v", 1.9): P.ring(g, e, 8, 50.0, e.t * 0.7, "void:violet"),
		# 4) 서로 반대로 감기는 세 갈래 나선 + 균열 + 가로지르는 광선
		func(g, e):
			if P.tick(g, e, "s", 0.13):
				e.v.a = e.v.get("a", 0.0) + 0.29
				g.shoot(e.x, e.y, e.v.a, 86.0, "shard:violet", {"av": 0.2})
				g.shoot(e.x, e.y, -e.v.a, 86.0, "shard:white", {"av": -0.2})
				g.shoot(e.x, e.y, e.v.a + PI, 86.0, "void:violet", {"av": 0.2})
			if P.tick(g, e, "c", 2.3):
				g.boss_attack(e)
				crack(g, 7, "shard:white")
			if P.tick(g, e, "l", 3.4):
				var y: float = 200.0 + g.rng.randf() * 220.0
				g.beam(-4.0, y, 0.0, {"warn": 1.1, "life": 0.5, "width": 10.0, "color": "b47aff"}),
	],
}
