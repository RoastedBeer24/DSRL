# 용암 용의 둥지: 화산 속 용의 둥지 하늘. 보스는 화룡의 딸 이그나 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "dragon"
var name := "용암 용의 둥지 하늘"
var final := false
var music := "world-dragon"
var bg := ["1e0806", "3a100a", "5a1c0e", "ffb050"]
var enemies := {
	"a": {"spr": "salamander", "hp": 9.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 122.0, "flame:orange")},
	"b": {"spr": "magma", "hp": 58.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.2): P.ring(g, e, 10 + 2 * g.zone, 36.0, e.t, "big:orange", {"acc": 1.0, "max": 110.0})},
	"c": {"spr": "scaleknight", "hp": 20.0, "r": 8.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.5, 108.0, "rice:red", {"bounce": 1}),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.4, "flame:orange")},
}

const COL := "ff7a2e"

# ── 화염 숨결: 고개를 한쪽에서 반대쪽으로 돌리며 불길을 내뿜는다. 내뿜는 쪽이 번갈아 바뀌고 사이에 숨을 고른다
static func breath(g, e, dur: float, rest: float, arc: float, iv: float, sp: float, kind: String) -> void:
	var cyc: float = dur + rest
	var k: int = int(e.pt / cyc)
	var t: float = fmod(e.pt, cyc)
	if t > dur: return
	if t < g.dt * 1.5: g.boss_attack(e)
	if P.tick(g, e, "br", iv):
		var s: float = -1.0 if k % 2 == 0 else 1.0
		var a: float = P.DOWN + s * arc * (1.0 - 2.0 * t / dur)
		g.shoot(e.x, e.y + 6.0, a, sp, kind)

# ── 운석: 하늘에서 떨어져 내려 정한 자리에서 터진다 (떨어지는 동안 보이는 것이 예고)
static func meteor(g, tx: float, ty: float, n: int) -> void:
	var t := 1.3
	g.shoot(tx, -6.0, P.DOWN, (ty + 6.0) / t, "big:orange", {"fuse": t, "on_fuse": func(g2, b):
		P.ring_at(g2, b.x, b.y, n, 64.0, g2.rng.randf() * TAU, "flame:orange")})

## 용암에서 솟는 불기둥 (용암 수면에서 위로)
static func pillar(g, x: float) -> void:
	g.beam(x, g.floor_y() + 6.0, -P.DOWN, {"warn": 0.85, "life": 0.45, "width": 12.0, "len": 230.0, "color": COL, "style": "fire"})

## 양옆에서 조여 오는 불의 벽
static func walls(g, sp: float, life: float, style := "fire", col := COL) -> void:
	for sx in [-1.0, 1.0]:
		var x: float = 6.0 if sx < 0 else g.W - 6.0
		g.beam(x, -10.0, P.DOWN, {"warn": 0.8, "life": life, "width": 14.0, "len": 520.0, "vx": -sx * sp, "color": col, "style": style})

var boss := {
	"id": "igna", "name": "이그나", "title": "화룡의 딸", "color": COL, "music": "boss-igna",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 30], "r": 16.0, "score": 5000,
	"phase_names": ["화염 숨결", "용암 분화", "외로운 불꽃"],
	"lava": [1],      # 이 페이즈에서는 아래에서 용암이 차올라 내려갈 수 있는 곳이 줄어든다
	"lava_h": 130.0,
	"phases": [
		# 1) 좌우를 번갈아 쓸어 가는 화염 숨결 + 벽에 한 번 튕기는 비늘
		func(g, e):
			breath(g, e, 1.8, 1.0, 1.05, 0.075, 118.0, "flame:orange")
			if P.tick(g, e, "b", 2.2): P.fan(g, e, P.aim(g, e), 4, 1.3, 92.0, "rice:red", {"bounce": 1}),
		# 2) 용암 분화 (용암이 차오른다): 기체 근처로 떨어지는 운석 + 용암에서 솟는 불기둥
		func(g, e):
			if P.tick(g, e, "m", 1.5):
				g.boss_attack(e)
				var tp = g.target_for(e.x, e.y)
				var tx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 90.0, 20.0, g.W - 20.0)
				meteor(g, tx, clamp(tp.y - 50.0 - g.rng.randf() * 40.0, 130.0, g.floor_y() - 40.0), 10)
			if P.tick(g, e, "p", 2.3):
				var tp2 = g.target_for(e.x, e.y)
				pillar(g, clamp(tp2.x, 10.0, g.W - 10.0))
				pillar(g, clamp(tp2.x + (70.0 if g.rng.randf() < 0.5 else -70.0), 10.0, g.W - 10.0))
			if P.tick(g, e, "r", 1.3): P.ring(g, e, 12, 54.0, e.t, "flame:gold"),
		# 3) 외로운 불꽃: 양옆 불의 벽이 조여 오는 동안 도는 불꽃 나선. 체력이 바닥나면 두 갈래 나선 + 운석
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			e.v.pos = Vector2(g.W / 2, 92.0)
			if low and not e.v.has("sigh"):
				# 혼잣말 (루카 편 격파 대사가 이 문구를 그대로 인용한다)
				e.v.sigh = true
				g.announce("아무도 남지 않는구나", "ffb07a", 1.8)
			if not low and P.tick(g, e, "w", 5.0):
				g.boss_attack(e)
				walls(g, 22.0, 3.0)
			if P.tick(g, e, "s", 0.13 if not low else 0.11):
				e.v.a = e.v.get("a", 0.0) + (0.37 if not low else 0.29)
				g.shoot(e.x, e.y, e.v.a, 76.0, "flame:gold")
				if low: g.shoot(e.x, e.y, e.v.a + PI, 76.0, "flame:orange")
			if low and P.tick(g, e, "m", 2.2):
				var tp = g.target_for(e.x, e.y)
				meteor(g, clamp(tp.x, 20.0, g.W - 20.0), clamp(tp.y - 70.0, 140.0, 380.0), 8),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "용암 용의 둥지",
	"phase": func(g, e):
		# 기체 둘레로 쏟아지는 운석
		if P.tick(g, e, "d1", 1.2):
			var tp = g.target_for(e.x, e.y)
			meteor(g, clamp(tp.x + (g.rng.randf() - 0.5) * 120.0, 20.0, g.W - 20.0), clamp(tp.y - 40.0 - g.rng.randf() * 60.0, 130.0, 400.0), 9),
}
