# 최종 구역: 균열의 근원. final 세계는 구역 무작위 뽑기에 들어가지 않고 마지막에만 나온다.
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "rift"
var name := "균열의 근원"
var final := true
var music := "boss-nihil"     # 웨이브 없이 바로 보스라 처음부터 보스 곡
var bg := ["14081c", "221030", "341848", "e0b0ff"]
var enemies := {}

# 균열: 선을 따라 조각이 맺혔다가 양옆으로 갈라져 나간다
static func crack(g, n: int, kind: String) -> void:
	var o := Vector2(30.0 + g.rng.randf() * (g.W - 60.0), 40.0 + g.rng.randf() * 150.0)
	var a: float = g.rng.randf() * PI
	g.efx("efx-rift-tear", o.x, o.y, {"rot": a, "sc": n / 9.0, "sp": 1.6, "a": 0.95})   # 이펙트: 하늘에 금이 가 벌어진다
	for i in n:
		var d: float = (i - (n - 1) / 2.0) * 13.0
		var q := o + Vector2(cos(a), sin(a)) * d
		if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 4.0: continue
		for s in [-1.0, 1.0]:
			g.shoot(q.x, q.y, a + s * PI / 2, 5.0, kind, {"acc": 2.6, "max": 132.0})

# 1페이즈 '들이쉼': 화면 가장자리에서 공허 구체가 니힐에게 빨려 들고, 잠시 뒤 하얀 조각으로 내쉰다
static func inhale(g, e, n: int) -> void:
	for i in n:
		var a: float = float(i) / n * TAU + g.rng.randf() * 0.15
		var x: float = e.x + cos(a) * 190.0
		var y: float = e.y + sin(a) * 190.0
		if y < -10.0: continue
		g.shoot(x, y, a + PI, 26.0, "void:violet", {"acc": 1.1, "max": 104.0, "fuse": 2.3})
	e.v.exhale = e.pt + 2.4
	g.efx("efx-rift-inhale", 0.0, 0.0, {"follow": e.id, "under": true, "a": 0.95})   # 이펙트: 공허를 들이쉬는 소용돌이

## 열린 차원의 힘: 이 페이즈에 연 세계의 패턴. 세계 파일의 nihil.phase 를 부른다
static func dim(g, e) -> void:
	var w = g.dim_world(e)
	if w and w.get("nihil"):
		# 이펙트: 차원이 열린 직후 한 번, 그 세계의 빛깔로 공허의 꽃이 핀다
		if not e.v.has("dim_fx"):
			e.v.dim_fx = true
			g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.3, "col": w.bg[3]})
		w.nihil.phase.call(g, e)

# 1페이즈 '찢김': 기체 근처를 지나는 비스듬한 금이 하늘을 가로질러 벌어진다 (예고 띠 → 공허의 광선)
static func tear(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(clamp(tp.x + (g.rng.randf() - 0.5) * 90.0, 20.0, g.W - 20.0), tp.y - 20.0 - g.rng.randf() * 60.0)
	var a: float = PI / 2 + (g.rng.randf() - 0.5) * 1.6
	var d := Vector2(cos(a), sin(a))
	var s0: Vector2 = q - d * 600.0
	g.beam(s0.x, s0.y, a, {"warn": 1.1, "life": 0.35, "width": 9.0, "color": "b47aff", "len": 1200.0})
	# 이펙트: 예고 띠 한가운데에서 하늘이 찢어져 벌어지다가, 광선이 지나간 뒤 닫힌다 (가장 넓을 때가 광선이 나갈 때)
	g.efx("efx-rift-tear", q.x, q.y, {"rot": a, "sc": 1.4, "sp": 0.6})

# 종막의 바닥(체력 12% 아래) · 공허 개화: 세 갈래 공허 나선 + 하늘의 균열 + 기체를 감싸는 조각 고리(한 곳이 빈다)
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 100.0)
	if not e.v.has("bloom_fx"):   # 이펙트: 바닥에 들어서는 순간 공허의 꽃이 크게 핀다
		e.v.bloom_fx = true
		g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.6})
	if P.tick(g, e, "fs", 0.2):
		e.v.fa = e.v.get("fa", 0.0) + 0.21
		for k in 3: g.shoot(e.x, e.y, e.v.fa + k * TAU / 3.0, 78.0, "void:violet")
	if P.tick(g, e, "fc", 3.0):
		crack(g, 7, "shard:white")
	if P.tick(g, e, "fp", 4.2):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var gap: float = g.rng.randf() * TAU
		# 이펙트: 기체를 감싼 공허 고리(빈자리 쪽이 열려 깜빡인다) + 니힐 밑에 공허의 꽃
		g.efx("efx-rift-cage", tp.x, tp.y, {"rot": gap, "a": 0.9})
		g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "under": true})
		for i in 22:
			var a: float = float(i) / 22.0 * TAU
			if abs(angle_difference(a, gap)) < 0.5: continue
			var x: float = tp.x + cos(a) * 88.0
			var y: float = tp.y + sin(a) * 88.0
			if x < 4.0 or x > g.W - 4.0 or y < 4.0 or y > g.H - 4.0: continue
			P.charged(g, x, y, a + PI, 46.0, "shard:violet", 1.0, {"no_fx": true})
	return true

var boss := {
	"id": "nihil", "name": "니힐", "title": "균열의 소녀", "color": "b47aff", "music": "boss-nihil",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 24, 28], "r": 20.0, "score": 30000,
	# 2페이즈부터 페이즈마다 아직 안 연 세계 하나의 차원을 무작위로 연다 (페이즈가 바뀌는 무적 시간에 연출).
	# 이름은 "열린 차원 · <세계의 nihil.name>". 3페이즈(종막 앞)부터 곡이 바뀐다
	"dims": 3,
	"music_phase": {2: "boss-nihil-2"},
	"phase_names": ["균열", "열린 차원", "열린 차원", "종막"],
	"phases": [
		# 1) 균열: 하늘에 금이 가 조각이 갈라져 나가고, 공허를 들이쉬었다 하얀 조각으로 내쉰다
		func(g, e):
			if P.tick(g, e, "c", 1.6):
				g.boss_attack(e)
				crack(g, 9, "shard:violet")
			if P.tick(g, e, "i", 4.2): inhale(g, e, 20)
			if e.v.has("exhale") and e.pt >= e.v.exhale:
				e.v.erase("exhale")
				P.ring(g, e, 22, 64.0, g.rng.randf() * TAU, "shard:white", {"acc": 0.6, "max": 120.0})
				g.efx("efx-rift-exhale", e.x, e.y)   # 이펙트: 하얀 조각으로 내쉰다
			if P.tick(g, e, "r", 2.6): P.ring(g, e, 10, 46.0, e.t, "void:violet")
			if P.tick(g, e, "t", 3.6): tear(g, e),
		# 2) 첫 번째 차원 + 느린 공허 고리
		func(g, e):
			dim(g, e)
			if P.tick(g, e, "v", 3.4): P.ring(g, e, 10, 44.0, e.t, "void:violet"),
		# 3) 두 번째 차원 + 하늘의 균열
		func(g, e):
			dim(g, e)
			if P.tick(g, e, "c", 3.0): crack(g, 7, "shard:white"),
		# 4) 종막: 세 번째 차원 + 서로 반대로 감기는 조각 나선. 체력이 바닥나면 공허 개화
		func(g, e):
			if finale(g, e): return
			dim(g, e)
			if P.tick(g, e, "s", 0.22):
				e.v.a = e.v.get("a", 0.0) + 0.31
				g.shoot(e.x, e.y, e.v.a, 78.0, "shard:violet", {"av": 0.2})
				g.shoot(e.x, e.y, -e.v.a, 78.0, "shard:white", {"av": -0.2})
			if P.tick(g, e, "c", 3.6): crack(g, 7, "shard:white"),
	],
}
