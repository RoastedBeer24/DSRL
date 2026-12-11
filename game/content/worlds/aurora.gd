# 오로라 빙하 성채: 오로라가 흐르는 얼음 성채의 하늘. 보스는 빙하 기사 시그리 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "aurora"
var name := "오로라 빙하 성채의 하늘"
var final := false
var music := "world-aurora"
var bg := ["06121e", "0c2236", "14344e", "9af0d0"]
var enemies := {
	"a": {"spr": "icesprite", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 120.0, "shard:cyan")},
	"b": {"spr": "snowwolf", "hp": 54.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 38.0, e.t, "crystal:cyan", {"acc": 1.0, "max": 118.0})},
	"c": {"spr": "frostcrow", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.7): P.fan(g, e, P.aim(g, e), 4, 0.6, 112.0, "rice:cyan"),
		"death": func(g, e): P.ring(g, e, 6, 70.0, 0.2, "shard:cyan")},
}

const COL := "7fd0f0"

# ── 창 돌격: 기체 위로 옮겨 와 멈추고, 아래로 세로 예고선 → 창 광선. 광선이 지나간 자리에서 얼음 조각이 양옆으로 퍼진다
static func lance_aim(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	e.v.pos = Vector2(clamp(tp.x, 24.0, g.W - 24.0), 70.0)

static func lance(g, e, warn: float) -> void:
	g.boss_attack(e)
	e.v.lock = e.pt + warn + 0.35       # 창을 내지르는 동안은 움직이지 않는다
	e.v.pos = Vector2(e.x, e.y)
	g.beam(e.x, e.y + 8.0, P.DOWN, {"warn": warn, "life": 0.35, "width": 12.0, "color": COL})
	e.v.lx = e.x
	e.v.ly = e.y
	e.v.sh = e.pt + warn + 0.3

## 창이 지나간 줄에서 양옆으로 퍼지는 얼음 조각 (위아래로 엇갈려 틈이 생긴다)
static func lance_shards(g, e) -> void:
	var y: float = e.v.ly + 26.0
	var k := 0
	while y < g.H - 6.0:
		var sx: float = 1.0 if k % 2 == 0 else -1.0
		g.shoot(e.v.lx, y, 0.0 if sx > 0 else PI, 46.0, "shard:cyan", {"acc": 0.8, "max": 110.0})
		g.shoot(e.v.lx, y + 12.0, PI if sx > 0 else 0.0, 46.0, "shard:cyan", {"acc": 0.8, "max": 110.0})
		y += 30.0
		k += 1

# ── 서리 결계: 수정이 화면에 격자로 맺힌다. 잠시 뒤 한꺼번에 깨져 날아가던 방향의 옆으로 조각이 퍼진다
static func lattice(g, e, x0: float, y0: float, cols: int, rows: int, dx: float, dy: float, tag: String) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	for r in rows:
		for c in cols:
			var x: float = x0 + c * dx + (dx * 0.5 if r % 2 else 0.0)
			var y: float = y0 + r * dy
			if x < 6.0 or x > g.W - 6.0 or y > g.H - 10.0: continue
			# 기체 바로 곁에는 맺히지 않는다 (나타나자마자 맞는 일이 없게)
			if Vector2(x - tp.x, y - tp.y).length() < 24.0: continue
			# 맺히는 동안(ghost)은 흐리고 맞지 않는다. 그 뒤에 굳는다
			g.shoot(x, y, P.DOWN, 0.0, "crystal:cyan", {"tag": tag, "ghost": 0.7})

static func shatter(g, tag: String) -> void:
	g.morph(tag, {"split": 2, "spread": PI, "kind": "shard:cyan", "sp": 50.0})

# ── 오로라 띠: 화면 위에서 한 줄씩 내려오는 빛의 띠. 띠마다 빈 자리가 있고, 그 자리가 물결처럼 옮겨 다닌다
static func band(g, e, gap_x: float, gap_w: float, kind: String) -> void:
	var x := 6.0
	while x < g.W - 4.0:
		if abs(x - gap_x) > gap_w / 2.0: g.shoot(x, -4.0, P.DOWN, 66.0, kind)
		x += 15.0

var boss := {
	"id": "sigri", "name": "시그리", "title": "빙하 성채의 기사", "color": COL, "music": "boss-sigri",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 28], "r": 15.0, "score": 5000,
	"phase_names": ["빙창", "서리 결계", "오로라"],
	"ice": [1],      # 이 페이즈에서는 바닥이 얼어 미끄러진다 (cfg ICE)
	"phases": [
		# 1) 기체 위로 와서 창 돌격 (예고선 → 광선 → 양옆 조각) + 얼음 화살 부채
		func(g, e):
			if not e.v.has("lock") or e.pt >= e.v.lock:
				e.v.erase("lock")
				lance_aim(g, e)
			if P.tick(g, e, "l", 2.6): lance(g, e, 0.9)
			if e.v.has("sh") and e.pt >= e.v.sh:
				e.v.erase("sh")
				lance_shards(g, e)
			if P.tick(g, e, "f", 1.5): P.fan(g, e, P.aim(g, e), 5, 0.55, 112.0, "rice:cyan"),
		# 2) 서리 결계 (얼음 바닥): 격자가 맺히고 깜빡인 뒤 깨진다. 미끄러지는 기체로 멈춘 수정 사이를 빠져나간다
		func(g, e):
			e.v.pos = Vector2(g.W / 2, 70.0)
			if P.tick(g, e, "g", 4.2):
				e.v.k = e.v.get("k", 0) + 1
				var off: float = 18.0 if e.v.k % 2 else 0.0
				lattice(g, e, 18.0 + off, 150.0, 7, 5, 38.0, 58.0, "lat")
				e.v.bk = e.pt + 2.2
				e.v.br = e.pt + 2.7
			if e.v.has("bk") and e.pt >= e.v.bk:
				e.v.erase("bk")
				g.morph("lat", {"blink": 0.5})
			if e.v.has("br") and e.pt >= e.v.br:
				e.v.erase("br")
				shatter(g, "lat")
			if P.tick(g, e, "f", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.3, 96.0, "rice:cyan"),
		# 3) 오로라: 빈 자리가 굽이치는 빛의 띠 + 가끔 창 돌격. 체력이 바닥나면 도는 십자 광선
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			if low:
				e.v.pos = Vector2(g.W / 2, 110.0)
				if P.tick(g, e, "x", 1.9):
					g.boss_attack(e)
					e.v.r = e.v.get("r", 0.2) + 0.38
					for i in 4: g.beam(e.x, e.y, e.v.r + i * PI / 2, {"warn": 0.9, "life": 0.5, "width": 10.0, "color": COL})
				if P.tick(g, e, "s", 1.0): P.ring(g, e, 16, 58.0, e.t, "shard:cyan")
				return
			if not e.v.has("lock") or e.pt >= e.v.lock:
				e.v.erase("lock")
				lance_aim(g, e)
			if P.tick(g, e, "b", 0.85):
				e.v.k = e.v.get("k", 0) + 1
				band(g, e, g.W / 2 + sin(e.pt * 0.55) * 92.0, 46.0, "orb:green" if e.v.k % 2 else "orb:cyan")
			if P.tick(g, e, "l", 3.8): lance(g, e, 1.1)
			if e.v.has("sh") and e.pt >= e.v.sh: e.v.erase("sh"),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "오로라 빙하 성채",
	"phase": func(g, e):
		# 기체 둘레에 작은 서리 결계가 맺혔다가 깨진다
		if P.tick(g, e, "d1", 3.6):
			var tp = g.target_for(e.x, e.y)
			lattice(g, e, clamp(tp.x, 70.0, g.W - 70.0) - 60.0, clamp(tp.y - 90.0, 130.0, 260.0), 4, 4, 40.0, 46.0, "nlat")
			e.v.nb = e.pt + 2.0
			e.v.ns = e.pt + 2.5
		if e.v.has("nb") and e.pt >= e.v.nb:
			e.v.erase("nb")
			g.morph("nlat", {"blink": 0.5})
		if e.v.has("ns") and e.pt >= e.v.ns:
			e.v.erase("ns")
			shatter(g, "nlat"),
}
