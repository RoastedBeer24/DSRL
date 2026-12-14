# 저승 등불 거리: 끝없는 등불과 유령의 동양풍 저승. 보스는 사신 시오리 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "underworld"
var name := "저승 등불 거리의 하늘"
var final := false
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

## 바닥(체력 12% 아래) · 혼의 행렬: 양쪽으로 번갈아 휘두르는 낫 + 느린 혼불 고리
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 84.0)
	if P.tick(g, e, "fs", 1.4):
		g.boss_attack(e)
		e.v.fk = e.v.get("fk", 0) + 1
		scythe(g, e, P.aim(g, e) + (0.5 if e.v.fk % 2 else -0.5), 11, "soul:white")
	if P.tick(g, e, "fr", 1.1): P.ring(g, e, 10, 55.0, e.t, "soul:blue", {"wa": 0.25, "wf": 3.0})
	return true

var boss := {
	"id": "shiori", "name": "시오리", "title": "혼을 거두는 사신", "color": "e06a8a", "music": "boss-shiori",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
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
			if finale(g, e): return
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

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "저승 등불 거리",
	"phase": func(g, e):
		# 영혼을 거두는 낫: 조준한 낫의 호 + 천천히 따라오는 하얀 영혼
		if P.tick(g, e, "d1", 1.5):
			g.boss_attack(e)
			scythe(g, e, P.aim(g, e), 13, "soul:white")
		if P.tick(g, e, "d2", 1.1):
			var a: float = g.rng.randf() * TAU
			g.shoot(e.x + cos(a) * 20.0, e.y + sin(a) * 20.0, a, 40.0, "soul:blue", {"home": 1.4, "home_t": 1.8, "acc": 0.5, "max": 90.0, "target": g.target_for(e.x, e.y).idx}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 야차: 철퇴를 내려친다. 예고 띠가 깜빡인 뒤 그 줄로 충격이 지나간다
static func yaksha_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 2.4): _smash(g, e, P.aim(g, e))
	if P.tick(g, e, "f", 1.3): P.fan(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.4, 5, 0.9, 92.0, "orb:red")

static func yaksha_2(g, e) -> void:
	P.run_later(g, e)
	# 야차 난무: 좌우로 벌어진 두 번의 내려치기 + 느린 고리
	if P.tick(g, e, "s", 2.6):
		var a: float = P.aim(g, e)
		_smash(g, e, a - 0.45)
		P.later(g, e, 0.5, func(g2, e2): _smash(g2, e2, a + 0.45))
	if P.tick(g, e, "r", 1.2): P.ring(g, e, 14, 56.0, e.t, "rice:gold")

## 내려치기: 0.8초 예고 띠 → 충격 광선 + 그 줄을 따라 흩어지는 파편
static func _smash(g, e, a: float) -> void:
	g.boss_attack(e)
	var ex: float = e.x
	var ey: float = e.y
	g.beam(ex, ey, a, {"warn": 0.8, "life": 0.25, "width": 16.0, "color": "e0a040", "len": 520.0})
	P.later(g, e, 0.85, func(g2, _e2):
		for i in 5:
			var d: float = 60.0 + i * 60.0
			var x: float = ex + cos(a) * d
			var y: float = ey + sin(a) * d
			g2.shoot(x, y, a + PI / 2.0, 46.0, "rice:gold")
			g2.shoot(x, y, a - PI / 2.0, 46.0, "rice:gold"))

# 나찰: 붉은 손톱 자국이 맺혔다가 날아가고, 피의 연꽃이 핀다
static func rakshasa_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "c", 1.9):
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		for k in 3:
			for j in 4: P.charged(g, e.x, e.y, a + (k - 1) * 0.28, 90.0 + j * 18.0, "rice:red", 0.5)
	if P.tick(g, e, "h", 2.4):
		var tgt: int = g.target_for(e.x, e.y).idx
		for sx in [-1.0, 1.0]: g.shoot(e.x, e.y, P.DOWN + sx * 1.0, 70.0, "soul:white", {"home": 1.4, "home_t": 1.6, "target": tgt})

static func rakshasa_2(g, e) -> void:
	P.run_later(g, e)
	# 피의 연꽃: 엇갈려 도는 꽃잎 고리 + 기체 곁에 표식이 맺힌 뒤 피어나는 꽃
	if P.tick(g, e, "r", 1.0):
		e.v.k = e.v.get("k", 0) + 1
		P.ring(g, e, 12, 62.0, e.t * (0.6 if e.v.k % 2 else -0.6), "petal:pink", {"av": 0.6 if e.v.k % 2 else -0.6})
	if P.tick(g, e, "m", 2.2):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var x: float = clamp(tp.x + (g.rng.randf() - 0.5) * 60.0, 16.0, g.W - 16.0)
		var y: float = clamp(tp.y - 30.0 - g.rng.randf() * 40.0, 140.0, g.H - 40.0)
		P.mark(g, x, y, 1.0, "petal:pink", func(g2, mx, my): P.ring_at(g2, mx, my, 8, 54.0, 0.2, "rice:red"))

var midbosses := [
	{"id": "yaksha", "name": "야차", "title": "철퇴를 든 귀녀", "color": "d8a838",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["철퇴 내려치기", "야차 난무"],
		"phases": [func(g, e): yaksha_1(g, e), func(g, e): yaksha_2(g, e)]},
	{"id": "rakshasa", "name": "나찰", "title": "붉은 손톱의 귀녀", "color": "d8405a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["붉은 손톱", "피의 연꽃"],
		"phases": [func(g, e): rakshasa_1(g, e), func(g, e): rakshasa_2(g, e)]},
]
