# 가라앉은 신전: 바다 위로 솟은 폐신전의 하늘. 보스는 세이렌 아이돌 리라 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "temple"
var name := "가라앉은 신전의 하늘"
var final := false
var music := "world-temple"
var bg := ["0a1a2a", "10304a", "18486a", "9af0ff"]
var enemies := {
	"a": {"spr": "fish", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 124.0, "orb:cyan")},
	"b": {"spr": "jelly", "hp": 50.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.0): P.ring(g, e, 8 + 2 * g.zone, 36.0, e.t, "bubble:cyan", {"acc": 1.0, "max": 120.0})},
	"c": {"spr": "conch", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.5, 96.0, "note:pink", {"wa": 0.35, "wf": 5.0}),
		"death": func(g, e): P.ring(g, e, 6, 76.0, 0.2, "orb:cyan")},
}

# 거품 감옥: 플레이어 둘레에 거품이 맺혀 안쪽으로 조여 오다 멈추고, 잠시 뒤 터져 작은 탄이 된다
# 이펙트: 기체 둘레 바닥에 물 소용돌이가 조여 들고(efx-temple-whirl), 거품이 깨질 때 물보라(efx-temple-splash, 둘 중 하나만).
# dim 이면 니힐 차원의 보라색
static func prison(g, e, n: int, rad: float, dim := false) -> void:
	var tp = g.target_for(e.x, e.y)
	g.efx("efx-temple-dim-whirl" if dim else "efx-temple-whirl", tp.x, tp.y, {"under": true, "sc": rad / 40.0, "a": 0.95})
	var sfx: String = "efx-temple-dim-splash" if dim else "efx-temple-splash"
	for i in n:
		var a: float = float(i) / n * TAU + g.rng.randf() * 0.2
		var x: float = clamp(tp.x + cos(a) * rad, 6.0, g.W - 6.0)
		var y: float = clamp(tp.y + sin(a) * rad, 6.0, g.H - 6.0)
		# 화면 끝에 밀려 기체에 너무 붙는 거품은 만들지 않는다 (그쪽이 빠져나갈 틈이 된다)
		if Vector2(x - tp.x, y - tp.y).length() < rad * 0.7: continue
		# 처음 0.6초는 흐리게 맺히기만 한다 (예고)
		var spl: bool = i % 2 == 0
		g.shoot(x, y, a + PI, 46.0, "bubble:cyan", {"ghost": 0.6, "acc": -1.3, "max": 0.0, "fuse": 2.2 + (i % 2) * 0.15, "on_fuse": func(g2, b):
			if spl: g2.efx(sfx, b.x, b.y, {"sc": 0.8})
			g2.shoot(b.x, b.y, b.ang, 70.0, "orb:cyan")
			g2.shoot(b.x, b.y, b.ang + PI, 70.0, "orb:cyan")})

## 바닥(체력 12% 아래) · 커튼콜: 양옆에서 음표 줄기가 들어오고, 그 사이의 틈이 위아래로 굽이친다 + 거품 부채
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 76.0)
	# 커튼콜에 들어서는 순간: 크게 한 소절
	if not e.v.has("fin"):
		e.v.fin = true
		g.efx("efx-temple-song", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 2.6, "a": 0.9})
	if P.tick(g, e, "fc", 0.7):
		e.v.fk = e.v.get("fk", 0) + 1
		var left: bool = e.v.fk % 2 == 0
		var gy: float = 310.0 + sin(e.pt * 0.6) * 100.0
		var y := 130.0
		while y < g.H - 8.0:
			if abs(y - gy) > 34.0:
				g.shoot(-4.0 if left else g.W + 4.0, y, 0.0 if left else PI, 72.0, "note:pink" if left else "note:violet")
			y += 24.0
	if P.tick(g, e, "fb", 2.2):
		g.boss_attack(e)
		g.efx("efx-temple-song", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.8})
		P.fan(g, e, P.aim(g, e), 5, 0.7, 90.0, "bubble:cyan")
	return true

var boss := {
	"id": "lyra", "name": "리라", "title": "심해의 가희", "color": "7fe8ff", "music": "boss-lyra",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["첫 소절", "거품의 무대", "앙코르"],
	"phases": [
		# 1) 물결치며 퍼지는 음표 고리 + 조준한 거품 부채
		func(g, e):
			if P.tick(g, e, "r", 0.95):
				g.boss_attack(e)
				e.v.s = not e.v.get("s", false)
				g.efx("efx-temple-song" if e.v.s else "efx-temple-song-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.6, "a": 1.0})
				P.ring(g, e, 16, 64.0, 0.0 if e.v.s else TAU / 32.0, "note:pink" if e.v.s else "note:violet", {"wa": 0.3 if e.v.s else -0.3, "wf": 5.5})
			if P.tick(g, e, "b", 2.2): P.fan(g, e, P.aim(g, e), 5, 0.6, 100.0, "bubble:cyan"),
		# 2) 거품 감옥 + 좌우로 흔들리며 쏟아지는 음표 줄기
		func(g, e):
			if P.tick(g, e, "p", 3.2):
				g.boss_attack(e)
				prison(g, e, 12, 74.0)
			if P.tick(g, e, "s", 0.16):
				var a: float = P.DOWN + sin(e.pt * 1.4) * 0.9
				g.shoot(e.x, e.y + 6.0, a, 104.0, "note:pink", {"wa": 0.25, "wf": 7.0}),
		# 3) 무대를 오가며 겹겹의 물결 고리, 큰 거품이 다가와 터진다
		func(g, e):
			if finale(g, e): return
			e.v.pos = Vector2(g.W / 2 + sin(e.pt * 0.9) * 80.0, 76.0 + sin(e.pt * 1.8) * 8.0)
			if P.tick(g, e, "r", 0.6):
				e.v.k = e.v.get("k", 0) + 1
				var sg: float = 1.0 if e.v.k % 2 else -1.0
				g.efx("efx-temple-song-violet" if sg > 0 else "efx-temple-song", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.5, "a": 0.7})
				P.ring(g, e, 14, 70.0, e.t * 0.6, "note:violet" if sg > 0 else "note:cyan", {"wa": 0.35 * sg, "wf": 4.5})
			if P.tick(g, e, "B", 2.1):
				g.boss_attack(e)
				g.shoot(e.x, e.y, P.aim(g, e), 62.0, "bubblebig:cyan", {"fuse": 1.6, "on_fuse": func(g2, b):
					g2.efx("efx-temple-splash", b.x, b.y, {"sc": 1.5, "a": 0.9})
					P.ring_at(g2, b.x, b.y, 12, 80.0, g2.rng.randf() * TAU, "bubble:cyan")}),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "가라앉은 신전",
	"phase": func(g, e):
		# 공허의 거품 감옥: 기체 둘레에 거품이 맺혀 조여 오다 터진다 + 물결치는 음표
		if P.tick(g, e, "d1", 2.8):
			g.boss_attack(e)
			prison(g, e, 14, 80.0, true)
		if P.tick(g, e, "d2", 0.2):
			var a: float = P.DOWN + sin(e.pt * 1.2) * 1.0
			g.shoot(e.x, e.y + 6.0, a, 98.0, "note:violet", {"wa": 0.3, "wf": 6.0}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 해파리 수인: 느린 종 모양 물결과, 예고 띠가 비친 뒤 휘두르는 촉수
static func jellyfish_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 1.3):
		_pulse(g, e)
		P.ring(g, e, 14, 44.0, e.t * 0.3, "bubble:cyan", {"wa": 0.3, "wf": 2.5})
	if P.tick(g, e, "t", 2.6): _tentacle(g, e, 1)

static func jellyfish_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 1.6):
		_pulse(g, e)
		P.ring(g, e, 12, 44.0, e.t * 0.3, "bubble:cyan", {"wa": 0.3, "wf": 2.5})
	if P.tick(g, e, "t", 2.4): _tentacle(g, e, 2)
	# 독거품: 천천히 떨어지다 멈추고 기체를 향해 다시 출발
	if P.tick(g, e, "p", 1.1):
		g.shoot(e.x + (g.rng.randf() - 0.5) * 60.0, e.y, P.DOWN + (g.rng.randf() - 0.5) * 1.2, 50.0, "potion:green", {"halt": 1.2, "hold": 0.7, "halt_aim": true})

## 종 물결: 해파리 몸이 오므라들며 내뿜는 보랏빛 물결 (이펙트만)
static func _pulse(g, e) -> void:
	g.efx("efx-temple-song-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.4, "sp": 0.8, "a": 0.7})

## 촉수: 기체 쪽으로 반투명한 띠(예고)가 비친 뒤 그 자리를 휩쓴다. n 은 양옆으로 더 뻗는 수
## 휩쓰는 순간 해파리 몸에서 전기가 튄다(efx-temple-zap)
static func _tentacle(g, e, n: int) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	for i in range(-n + 1, n):
		g.beam(e.x, e.y, a + i * 0.55, {"warn": 1.0, "life": 0.6, "width": 10.0, "color": "c8a0ff", "len": 420.0})
	P.later(g, e, 1.0, func(g2, e2): g2.efx("efx-temple-zap", 0.0, 0.0, {"follow": e2.id, "under": true, "sc": 1.6, "a": 0.95}))

# 수문 게 수인: 양옆 집게 문이 닫히며 가운데 틈만 남긴다
static func crabgate_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "g", 3.0): _gate(g, e, false)
	if P.tick(g, e, "b", 1.2): P.fan(g, e, P.aim(g, e), 5, 1.0, 82.0, "bubble:cyan")

static func crabgate_2(g, e) -> void:
	P.run_later(g, e)
	# 가로 문도 함께 닫힌다 (번갈아)
	if P.tick(g, e, "g", 2.6):
		e.v.k = e.v.get("k", 0) + 1
		_gate(g, e, e.v.k % 2 == 0)
	if P.tick(g, e, "b", 1.0): P.fan(g, e, P.aim(g, e), 6, 1.2, 86.0, "bubblebig:cyan" if e.v.get("k", 0) % 3 == 0 else "bubble:cyan")

## 문: 깜빡이는 예고 뒤 틈을 남기고 양쪽이 닫힌다. flat 이면 가로 문(위·아래가 닫힘)
## 닫히는 순간 두 문의 안쪽 가장자리를 따라 물마루가 틈 쪽으로 부서진다(efx-temple-wave)
static func _gate(g, e, flat: bool) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var o := {"warn": 1.1, "life": 0.5, "color": "ff7a50"}
	if not flat:
		var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 120.0, 40.0, g.W - 40.0)
		var gw := 46.0
		var lw: float = gx - gw / 2.0
		var rw: float = g.W - (gx + gw / 2.0)
		g.beam(lw / 2.0, -10.0, P.DOWN, o.merged({"width": lw, "len": 520.0}))
		g.beam(g.W - rw / 2.0, -10.0, P.DOWN, o.merged({"width": rw, "len": 520.0}))
		P.later(g, e, 1.1, func(g2, _e2):
			for y in [110.0, 230.0, 350.0]:
				g2.efx("efx-temple-wave", lw, y, {"a": 0.8, "over": true})
				g2.efx("efx-temple-wave", g2.W - rw, y, {"rot": PI, "a": 0.8, "over": true}))
	else:
		var gy: float = clamp(tp.y + (g.rng.randf() - 0.5) * 80.0, 200.0, g.H - 50.0)
		var gh := 44.0
		var top: float = gy - gh / 2.0 - 150.0
		var bot: float = g.H - (gy + gh / 2.0)
		g.beam(-10.0, 150.0 + top / 2.0, 0.0, o.merged({"width": top, "len": 300.0}))
		g.beam(-10.0, g.H - bot / 2.0, 0.0, o.merged({"width": bot, "len": 300.0}))
		P.later(g, e, 1.1, func(g2, _e2):
			for x in [50.0, 135.0, 220.0]:
				g2.efx("efx-temple-wave", x, 150.0 + top, {"rot": P.DOWN, "a": 0.8, "over": true})
				g2.efx("efx-temple-wave", x, g2.H - bot, {"rot": -P.DOWN, "a": 0.8, "over": true}))

var midbosses := [
	{"id": "jellyfish", "name": "해파리 수인", "title": "깊은 물의 해파리", "color": "b090ff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["종 물결", "독거품 촉수"],
		"phases": [func(g, e): jellyfish_1(g, e), func(g, e): jellyfish_2(g, e)]},
	{"id": "crabgate", "name": "수문 게 수인", "title": "수문을 지키는 게", "color": "ff7a50",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["집게 수문", "겹친 수문"],
		"phases": [func(g, e): crabgate_1(g, e), func(g, e): crabgate_2(g, e)]},
]
