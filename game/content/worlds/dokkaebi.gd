# 도깨비 달밤 장터: 보름달 아래 도깨비불이 떠다니는 밤 장터. 보스는 도깨비 상인 홍란 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "dokkaebi"
var name := "도깨비 달밤 장터의 하늘"
var final := false
var music := "world-dokkaebi"
var bg := ["120a1e", "24123a", "3a1a4a", "ffd98a"]
var enemies := {
	"a": {"spr": "dokkaebibul", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 118.0, "soul:blue")},
	"b": {"spr": "coinpouch", "hp": 52.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 38.0, e.t, "coin:gold", {"acc": 1.0, "max": 120.0})},
	"c": {"spr": "talmask", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 3, 0.4, 116.0, "coin:silver"),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.3, "coin:gold")},
}

# ── 윷놀이: 윷을 던져 나온 결과에 따라 공격이 달라진다 (도 < 개 < 걸 < 윷 < 모, 높을수록 드물고 세다)
const YUT := [
	{"name": "도", "w": 25, "color": "e8e0c8"},
	{"name": "개", "w": 30, "color": "e8e0c8"},
	{"name": "걸", "w": 24, "color": "ffd24a"},
	{"name": "윷", "w": 14, "color": "ff9a3c"},
	{"name": "모", "w": 7, "color": "ff4a4a"},
]

static func roll(g) -> int:
	var t: int = g.rng.randi() % 100
	for i in YUT.size():
		t -= YUT[i].w
		if t < 0: return i
	return 0

## 조준한 방향으로 한 줄 (속도를 달리해 줄이 길게 늘어진다)
static func line(g, e, a: float, n: int, kind: String) -> void:
	for i in n: g.shoot(e.x, e.y, a, 84.0 + i * 13.0, kind)

static func throw_result(g, e, r: int) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	match r:
		0: line(g, e, a, 6, "coin:silver")                                   # 도: 한 줄
		1: for s in [-0.22, 0.22]: line(g, e, a + s, 5, "coin:silver")      # 개: 두 줄 (가운데가 빈다)
		2: for s in [-0.42, 0.0, 0.42]: line(g, e, a + s, 5, "coin:gold")   # 걸: 세 갈래
		3:                                                                   # 윷: 엇갈린 고리 네 겹
			for k in 4: P.ring(g, e, 14, 52.0 + k * 14.0, (k % 2) * PI / 14.0, "coin:gold")
		4:                                                                   # 모: 엽전 폭포 (빈 자리 한 곳)
			var gap: float = 30.0 + g.rng.randf() * (g.W - 60.0)
			for row in 3:
				var x: float = 6.0 + row * 7.0
				while x < g.W - 4.0:
					if abs(x - gap) > 20.0: g.shoot(x, -6.0 - row * 26.0 + 20.0, P.DOWN, 72.0, "coin:red")
					x += 21.0

# ── 나와라 뚝딱: 주머니를 던져 놓으면 깜빡이다 터진다. 금 주머니는 느린 고리, 은 주머니는 빠른 조준탄
static func pouch(g, e, gold: bool, tx: float, ty: float) -> void:
	var d := Vector2(tx - e.x, ty - e.y)
	var pop: Callable
	if gold:
		pop = func(g2, b): P.ring_at(g2, b.x, b.y, 12, 52.0, g2.rng.randf() * TAU, "coin:gold")
	else:
		pop = func(g2, b):
			var p = g2.target_for(b.x, b.y)
			var a: float = atan2(p.y - b.y, p.x - b.x)
			for k in 3: g2.shoot(b.x, b.y, a + (k - 1) * 0.16, 132.0, "coin:silver")
	# 1.0초 동안 감속하며 날아가 자리에 멈춘다
	g.shoot(e.x, e.y, d.angle(), d.length() * 1.7, "big:gold" if gold else "big:blue",
		{"acc": -1.7, "max": 0.0, "tag": "pouch", "fuse": 1.7, "on_fuse": pop})

## 도깨비불이 기체 둘레에 맺혔다가 한꺼번에 덮쳐 온다 (둘레에 빈틈이 한 곳)
static func wisps(g, e, n: int) -> void:
	var tp = g.target_for(e.x, e.y)
	var skip: int = g.rng.randi() % n
	for i in n:
		if i == skip: continue
		var a: float = float(i) / n * TAU
		var x: float = clamp(tp.x + cos(a) * 78.0, 6.0, g.W - 6.0)
		var y: float = clamp(tp.y + sin(a) * 78.0, 6.0, g.H - 6.0)
		g.shoot(x, y, a + PI, 92.0, "soul:blue", {"halt": 0.001, "hold": 1.15, "halt_aim": true})

# ── 둔갑 장터: 멈춘 엽전과 떠다니는 엽전이 장단에 맞춰 둔갑한다. 둔갑 반 박자 전에 깜빡인다
static func market(g, e) -> void:
	g.boss_attack(e)
	e.v.k = e.v.get("k", 0) + 1
	# 멈춰 서는 금 엽전 고리 (멈춘 뒤 둔갑하면 기체를 노리고 날아온다)
	P.ring(g, e, 10, 70.0, e.v.k * 0.31, "coin:gold", {"halt": 0.9, "hold": 99.0, "tag": "stay"})
	# 천천히 떠다니는 은 엽전 (둔갑하면 셋으로 갈라진다)
	P.fan(g, e, P.aim(g, e), 4, 1.5, 44.0, "coin:silver", {"tag": "walk"})

## 판돈 몰빵: 탄으로 만든 커다란 엽전이 내려온다. 가운데 네모 구멍으로 빠지거나 옆으로 돌아간다
static func big_coin(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var cx: float = clamp(tp.x, 70.0, g.W - 70.0)
	var cy := 44.0
	var hx: float = (g.rng.randf() - 0.5) * 30.0   # 구멍은 가운데에서 조금 비껴 난다
	var R := 58.0
	var y: float = cy - R
	var row := 0
	while y <= cy + R:
		var x: float = cx - R + (7.0 if row % 2 else 0.0)
		while x <= cx + R:
			var dx: float = x - cx
			var dy: float = y - cy
			if dx * dx + dy * dy <= R * R and not (abs(dx - hx) < 17.0 and abs(dy) < 17.0):
				g.shoot(x, y, P.DOWN, 58.0, "big:gold", {"halt": 0.001, "hold": 1.0})
			x += 14.0
		y += 13.0
		row += 1

var boss := {
	"id": "hongran", "name": "홍란", "title": "달밤 장터의 도깨비 상인", "color": "e0483e", "music": "boss-hongran",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 30], "r": 15.0, "score": 5000,
	"phase_names": ["윷놀이", "나와라 뚝딱", "둔갑 장터"],
	"phases": [
		# 1) 윷을 던지고(결과를 크게 알린다) 반 박자 뒤 그 결과대로 쏜다. 사이사이 느린 은 엽전 고리
		func(g, e):
			if P.tick(g, e, "y", 2.4):
				var r: int = roll(g)
				g.announce(YUT[r].name, YUT[r].color, 0.8)
				e.v.yut = r
				e.v.yt = e.pt + 0.55
			if e.v.has("yt") and e.pt >= e.v.yt:
				e.v.erase("yt")
				throw_result(g, e, e.v.yut)
			if P.tick(g, e, "r", 1.9): P.ring(g, e, 10, 48.0, e.t, "coin:silver"),
		# 2) 나와라 뚝딱: 주머니 셋(금·은 섞어)이 자리 잡고 깜빡이다 터진다 + 도깨비불이 둘러쌌다 덮친다
		func(g, e):
			if P.tick(g, e, "p", 2.6):
				g.boss_attack(e)
				var tp = g.target_for(e.x, e.y)
				var gi: int = g.rng.randi() % 3
				for i in 3:
					var tx: float = clamp(tp.x + (i - 1) * 74.0 + (g.rng.randf() - 0.5) * 20.0, 16.0, g.W - 16.0)
					pouch(g, e, i != gi, tx, clamp(tp.y - 110.0 + g.rng.randf() * 40.0, 120.0, 300.0))
				e.v.bl = e.pt + 1.2
			if e.v.has("bl") and e.pt >= e.v.bl:
				e.v.erase("bl")
				g.morph("pouch", {"blink": 0.5})
			if P.tick(g, e, "w", 4.4): wisps(g, e, 10),
		# 3) 둔갑 장터: 2.4초 장단. 1.9초에 깜빡이고 2.3초에 둔갑. 체력이 바닥나면 판돈 몰빵
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			if P.tick(g, e, "m", 2.4):
				market(g, e)
				e.v.bk = e.pt + 1.9
				e.v.mo = e.pt + 2.3
			if e.v.has("bk") and e.pt >= e.v.bk:
				e.v.erase("bk")
				g.morph("stay", {"blink": 0.4})
				g.morph("walk", {"blink": 0.4})
			if e.v.has("mo") and e.pt >= e.v.mo:
				e.v.erase("mo")
				g.morph("stay", {"aim": true, "sp": 104.0, "kind": "coin:red", "ntag": ""})
				g.morph("walk", {"split": 3, "spread": 0.7, "sp": 70.0, "kind": "coin:red"})
			if low and P.tick(g, e, "B", 5.0): big_coin(g, e),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "도깨비 달밤 장터",
	"phase": func(g, e):
		# 떨어지는 엽전 비가 장단마다 깜빡였다가 기체를 노려 방향을 튼다
		if P.tick(g, e, "d1", 0.3):
			g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN, 58.0, "coin:gold", {"tag": "nm"})
		if P.tick(g, e, "d2", 2.6):
			g.morph("nm", {"blink": 0.45})
			e.v.nm = e.pt + 0.45
		if e.v.has("nm") and e.pt >= e.v.nm:
			e.v.erase("nm")
			g.morph("nm", {"aim": true, "sp": 82.0, "kind": "coin:red", "ntag": ""}),
}
