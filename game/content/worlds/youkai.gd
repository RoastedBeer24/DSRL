# 요괴 세계 (임시: 세계 목록, 적 구성, 수치 모두 미정)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "youkai"
var name := "요괴의 하늘"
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
}

# 구역 끝의 보스. 그림은 assets/bosses/<id>-*, 대화는 story/<캐릭터>.json 의 <id>.
# phases 는 체력 구간마다 하나씩, 매 갱신마다 불리는 패턴이다. 구간이 바뀔 때 보스는 잠시 무적이 된다.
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
				P.fan(g, e, P.aim(g, e), 7, 1.1, 128.0, "ofuda:dark")
			if P.tick(g, e, "r", 2.0):
				e.v.a = e.v.get("a", 0.0) + 0.4
				P.ring(g, e, 10, 60.0, e.v.a, "flame:red"),
		# 2) 두 갈래로 감기는 여우불 나선 + 노리는 부적 세 장
		func(g, e):
			if P.tick(g, e, "s", 0.09):
				e.v.a = e.v.get("a", 0.0) + 0.31
				for i in 2: g.shoot(e.x, e.y, e.v.a + i * PI, 78.0, "flame:violet", {"av": 0.3})
			if P.tick(g, e, "f", 1.7):
				g.boss_attack(e)
				P.fan(g, e, P.aim(g, e), 3, 0.3, 150.0, "ofuda:dark"),
		# 3) 아홉 꼬리: 아홉 갈래 불줄기가 좌우로 쓸고, 잠깐 쫓아오는 부적이 섞인다
		func(g, e):
			if P.tick(g, e, "s", 0.24):
				P.fan(g, e, P.DOWN + sin(e.pt * 0.8) * 0.45, 9, 2.5, 104.0, "flame:red")
			if P.tick(g, e, "h", 2.4):
				g.boss_attack(e)
				for i in 5:
					g.shoot(e.x + (i - 2) * 14.0, e.y - 6.0, -PI / 2 + (i - 2) * 0.5, 120.0, "ofuda:dark", {"home": 3.2, "home_t": 1.1, "target": g.target_for(e.x, e.y).idx}),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "요괴",
	"phase": func(g, e):
		# 검은 부적이 부채꼴로 날아가다 허공에 멈추고, 다시 나를 노려 내리꽂힌다 + 보랏빛 여우불 고리
		if P.tick(g, e, "d1", 1.2):
			g.boss_attack(e)
			P.fan(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.6, 9, 1.8, 118.0, "ofuda:dark", {"halt": 0.55, "hold": 0.5, "halt_aim": true})
		if P.tick(g, e, "d2", 1.7): P.ring(g, e, 14, 58.0, e.t * 0.8, "flame:violet", {"av": 0.35}),
}
