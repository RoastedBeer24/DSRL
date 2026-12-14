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
## 바닥(체력 12% 아래) · 구미호의 여우불: 맺혔다 퍼지는 여우불 고리가 번갈아 돌고, 쫓아오는 부적이 섞인다
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)   # 이펙트를 맞춰 붙이는 데만 쓴다
	e.v.pos = Vector2(g.W / 2, 90.0)
	if P.tick(g, e, "fz", 0.95):
		g.boss_attack(e)
		e.v.fk = e.v.get("fk", 0) + 1
		var rot: float = TAU / 40.0 if e.v.fk % 2 else 0.0
		P.charged_ring(g, e.x, e.y, 20, 92.0, rot, "flame:red", 0.6, {"av": 0.25 if e.v.fk % 2 else -0.25})
		# 이펙트: 맺힌 여우불이 풀려나는 순간 불꽃 화환이 퍼진다 (번갈아 붉은빛·보랏빛)
		var ff: String = "efx-youkai-foxfire-ring" if e.v.fk % 2 else "efx-youkai-foxfire-ring-violet"
		P.later(g, e, 0.6, func(g2, e2): g2.efx(ff, 0.0, 0.0, {"follow": e2.id, "sc": 1.2}))
	if P.tick(g, e, "fh", 2.6):
		g.efx("efx-youkai-seal", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 쫓아오는 부적을 띄우는 먹 인장
		for i in 3:
			g.shoot(e.x + (i - 1) * 16.0, e.y - 6.0, -PI / 2 + (i - 1) * 0.6, 110.0, "ofuda:dark", {"home": 3.0, "home_t": 1.0, "target": g.target_for(e.x, e.y).idx})
	return true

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
				var a: float = P.aim(g, e)
				P.fan(g, e, a, 7, 1.1, 128.0, "ofuda:dark")
				g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.3})   # 이펙트: 먹 붓질 한 획
			if P.tick(g, e, "r", 2.0):
				e.v.a = e.v.get("a", 0.0) + 0.4
				P.ring(g, e, 10, 60.0, e.v.a, "flame:red")
				g.efx("efx-youkai-foxfire-ring", e.x, e.y),   # 이펙트: 여우불 화환
		# 2) 두 갈래로 감기는 여우불 나선 + 노리는 부적 세 장
		func(g, e):
			if P.tick(g, e, "s", 0.09):
				e.v.a = e.v.get("a", 0.0) + 0.31
				for i in 2: g.shoot(e.x, e.y, e.v.a + i * PI, 78.0, "flame:violet", {"av": 0.3})
			if P.tick(g, e, "f", 1.7):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				P.fan(g, e, a, 3, 0.3, 150.0, "ofuda:dark")
				# 이펙트: 먹 붓질 + 나선을 감는 보랏빛 여우불이 한 번 일렁인다
				g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.3})
				g.efx("efx-youkai-foxfire-ring-violet", 0.0, 0.0, {"follow": e.id, "sc": 0.8, "a": 0.7}),
		# 3) 아홉 꼬리: 아홉 갈래 불줄기가 좌우로 쓸고, 잠깐 쫓아오는 부적이 섞인다
		func(g, e):
			if finale(g, e): return
			if P.tick(g, e, "s", 0.28):
				P.fan(g, e, P.DOWN + sin(e.pt * 0.8) * 0.45, 9, 2.5, 104.0, "flame:red")
			if P.tick(g, e, "h", 2.4):
				g.boss_attack(e)
				g.efx("efx-youkai-seal", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 쫓아오는 부적을 띄우는 먹 인장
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
			var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.6
			P.fan(g, e, a, 9, 1.8, 118.0, "ofuda:dark", {"halt": 0.55, "hold": 0.5, "halt_aim": true})
			g.efx("efx-youkai-ofuda-fan", e.x, e.y, {"rot": a, "sc": 1.2})   # 이펙트: 먹 붓질 한 획
		if P.tick(g, e, "d2", 1.7):
			P.ring(g, e, 14, 58.0, e.t * 0.8, "flame:violet", {"av": 0.35})
			g.efx("efx-youkai-foxfire-ring-violet", e.x, e.y),   # 이펙트: 보랏빛 여우불 화환
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 가라카사 소녀: 우산이 도는 쪽으로 빗방울을 털고, 내려앉은 자리에서 물결이 퍼진다
static func karakasa_1(g, e) -> void:
	P.run_later(g, e)
	_umbrella(g, e, e.x, e.y, 1.9)
	if P.tick(g, e, "w", 2.6): _ripple(g, e)

static func karakasa_2(g, e) -> void:
	P.run_later(g, e)
	# 두 우산: 양옆 두 곳에서 번갈아 빗방울
	e.v.pos = Vector2(g.W / 2, 80.0)
	_umbrella(g, e, e.x - 44.0, e.y + 6.0, 2.2, "a")
	_umbrella(g, e, e.x + 44.0, e.y + 6.0, 2.2, "b", 1.1)
	if P.tick(g, e, "w", 3.2): _ripple(g, e)

## 빗방울: 우산이 가리키는 방향이 천천히 돌고, 그쪽으로 맺혔다 날아가는 부채꼴
static func _umbrella(g, e, x: float, y: float, iv: float, k := "u", off := 0.0) -> void:
	if not e.cd.has(k): e.cd[k] = iv * 0.6 + off
	if not P.tick(g, e, k, iv): return
	g.boss_attack(e)
	var a: float = P.DOWN + sin(e.pt * 0.8 + off) * 0.7
	for i in 9: P.charged(g, x, y, a + (float(i) / 8.0 - 0.5) * 1.2, 80.0 + (i % 3) * 16.0, "rice:blue", 0.5, {"no_fx": true})
	# 이펙트: 맺힌 빗방울이 날아가는 순간 우산을 휙 털어 물보라가 튄다
	P.later(g, e, 0.5, func(g2, _e2): g2.efx("efx-youkai-rain-flick", x, y, {"rot": a}))

## 물결: 기체가 있던 자리에 표식 → 느린 물방울 고리
static func _ripple(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	# 이펙트: 빗방울이 떨어져 잔물결이 번지다가(efx-youkai-drip), 터지는 순간 물보라(efx-youkai-splash)
	g.efx("efx-youkai-drip", tp.x, tp.y)
	P.mark(g, tp.x, tp.y, 1.0, "bubble:cyan", func(g2, x, y):
		g2.efx("efx-youkai-splash", x, y)
		P.ring_at(g2, x, y, 12, 40.0, 0.0, "bubble:cyan"), false)

# 뇌수 수인: 깜빡이는 표식 위로 번개가 떨어진다
static func raijuu_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 1.8):
		g.boss_attack(e)
		g.efx("efx-youkai-spark", 0.0, 0.0, {"follow": e.id})   # 이펙트: 번개를 부르며 몸에서 전기가 튄다
		var tp = g.target_for(e.x, e.y)
		_bolt(g, e, clamp(tp.x, 10.0, g.W - 10.0), tp.y)
		_bolt(g, e, clamp(tp.x + (60.0 if g.rng.randf() < 0.5 else -60.0), 10.0, g.W - 10.0), tp.y)
	if P.tick(g, e, "f", 1.2): P.fan(g, e, P.aim(g, e), 3, 0.35, 120.0, "bolt:cyan")
	if P.tick(g, e, "r", 1.7): P.ring(g, e, 10, 54.0, e.t, "orb:cyan")

static func raijuu_2(g, e) -> void:
	P.run_later(g, e)
	# 번개 격자: 세로 세 줄 + 가로 한 줄. 사이의 칸이 안전하다
	if P.tick(g, e, "g", 3.0):
		g.boss_attack(e)
		g.efx("efx-youkai-spark", 0.0, 0.0, {"follow": e.id})
		var x0: float = 30.0 + g.rng.randf() * 50.0
		for i in 3:
			g.beam(x0 + i * 90.0, -10.0, P.DOWN, {"warn": 1.1, "life": 0.3, "width": 12.0, "color": "ffe04a", "len": 520.0})
		var tp = g.target_for(e.x, e.y)
		var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 80.0, 160.0, g.H - 30.0)
		g.beam(-10.0, y, 0.0, {"warn": 1.1, "life": 0.3, "width": 12.0, "color": "ffe04a", "len": 300.0})
		# 이펙트: 격자가 내리꽂히는 순간 세로 줄마다 낙뢰가 가로줄 높이에 꽂히고, 줄을 따라 전기가 튄다
		P.later(g, e, 1.1, func(g2, _e2):
			for i in 3:
				var bx: float = x0 + i * 90.0
				g2.efx("efx-youkai-thunder", bx, y)
				for sy in [70.0, 250.0, 430.0]:
					if absf(sy - y) > 60.0: g2.efx("efx-youkai-spark", bx, sy, {"sc": 0.8})
			for sx in [45.0, 135.0, 225.0]: g2.efx("efx-youkai-spark", sx, y, {"sc": 0.8}))
	if P.tick(g, e, "r", 1.5): P.ring(g, e, 12, 64.0, e.t, "bolt:cyan")

## 번개 하나: 세로 예고 띠 → 낙뢰. 떨어진 높이에 불꽃이 남는다
static func _bolt(g, e, x: float, y: float) -> void:
	g.beam(x, -10.0, P.DOWN, {"warn": 0.9, "life": 0.22, "width": 12.0, "color": "ffe04a", "len": 520.0})
	P.later(g, e, 0.9, func(g2, _e2): g2.efx("efx-youkai-thunder", x, y))   # 이펙트: 떨어진 높이에 낙뢰가 꽂힌다
	P.later(g, e, 0.95, func(g2, _e2):
		for s in [-1.0, 1.0]: g2.shoot(x, y, P.DOWN + s * 1.3, 52.0, "bolt:cyan", {"fuse": 1.2, "ghost": 0.4}))

var midbosses := [
	{"id": "karakasa", "name": "가라카사 소녀", "title": "빗속의 우산 요괴", "color": "6ab0ff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["우산 빗방울", "두 우산"],
		"phases": [func(g, e): karakasa_1(g, e), func(g, e): karakasa_2(g, e)]},
	{"id": "raijuu", "name": "뇌수 수인", "title": "번개를 타는 짐승", "color": "ffe04a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["낙뢰", "번개 격자"],
		"phases": [func(g, e): raijuu_1(g, e), func(g, e): raijuu_2(g, e)]},
]
