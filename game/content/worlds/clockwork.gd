# 태엽 공중 도시: 증기와 톱니가 떠 있는 비행선 도시. 보스는 태엽 박사 엘리제 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "clockwork"
var name := "태엽 공중 도시의 하늘"
var final := false
var music := "world-clockwork"
var bg := ["1a1410", "2c2018", "40301e", "ffd89a"]
var enemies := {
	"a": {"spr": "cogbot", "hp": 9.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.9 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 118.0, "gear:gold")},
	"b": {"spr": "blimp", "hp": 54.0, "r": 11.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.2):
			P.fan(g, e, P.DOWN, 5 + g.zone, 0.9, 92.0, "orb:orange")
			P.fan(g, e, P.aim(g, e), 2, 0.2, 130.0, "rice:gold")},
	"c": {"spr": "spring", "hp": 16.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 2.0):
				var a: float = P.aim(g, e)
				for s in [140.0, 124.0, 108.0]: g.shoot(e.x, e.y, a, s, "rice:gold"),
		"death": func(g, e): P.ring(g, e, 8, 74.0, 0.3, "gear:orange")},
}

## 시간 정지 시계판: 탄이 퍼진 뒤 멈추는 순간과 다시 흐르는 순간에 맞춰 보스 둘레에 시계판이 서고 바늘이 멈췄다가 흩어진다.
## 시트는 멈춤 0.55초 + 정지 0.8초(합 1.35초)에 맞춰 그렸고, 다른 길이면 재생 속도로 맞춘다
static func _dial(g, e, halt: float, hold: float, fx := "efx-clockwork-dial", sc := 1.25) -> void:
	g.efx(fx, 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.35 / (halt + hold), "sc": sc, "a": 1.0})

## 바닥(체력 12% 아래) · 자정의 종: 시계 눈금마다 광선(돌아가며 비껴 선다), 아래쪽 두 칸은 매번 다른 곳이 빈다 + 시간 정지 톱니
## 광선이 나가는 순간 자정의 종이 울린다(efx-clockwork-bell)
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 84.0)
	if P.tick(g, e, "fb", 2.6):
		g.boss_attack(e)
		var n := 16
		e.v.fo = 0.5 - e.v.get("fo", 0.0)     # 매번 반 칸씩 비껴 서서, 서 있던 자리가 다음 광선 자리가 된다
		var skip: int = 2 + g.rng.randi() % 4     # 아래쪽 반원 가운데서 빈 칸
		for i in n:
			if i == skip or i == skip + 1: continue
			g.beam(e.x, e.y, (float(i) + e.v.get("fo", 0.0)) / n * TAU, {"warn": 1.2, "life": 0.4, "width": 8.0, "color": "ffc860"})
		P.later(g, e, 1.2, func(g2, e2): g2.efx("efx-clockwork-bell", 0.0, 0.0, {"follow": e2.id, "under": true, "sc": 1.8, "a": 0.9}))
	if P.tick(g, e, "fg", 3.1):
		_dial(g, e, 0.55, 0.8)
		P.ring(g, e, 14, 100.0, g.rng.randf() * TAU, "gear:gold", {"halt": 0.55, "hold": 0.8, "halt_aim": true, "target": g.target_for(e.x, e.y).idx})
	return true

var boss := {
	"id": "elise", "name": "엘리제", "title": "태엽 박사", "color": "ffb347", "music": "boss-elise",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 16.0, "score": 5000,
	"phase_names": ["태엽 감기", "증기 기관", "시간 정지"],
	"phases": [
		# 1) 등의 태엽 팔 넷이 돌며 톱니를 뿌린다 + 렌치로 조준 사격
		func(g, e):
			e.v.a = e.v.get("a", 0.0) + g.dt * 1.25
			if P.tick(g, e, "s", 0.18):
				for i in 4: g.shoot(e.x, e.y, e.v.a + i * PI / 2, 92.0, "gear:gold")
			if P.tick(g, e, "f", 2.0):
				g.boss_attack(e)
				# 태엽이 한 번 크게 감기고(톱니바퀴), 렌치 끝에서 쇳불티가 튄다
				var fa: float = P.aim(g, e)
				g.efx("efx-clockwork-gear", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.8, "a": 0.75})
				g.efx("efx-clockwork-sparks", e.x + cos(fa) * 10.0, e.y + sin(fa) * 10.0, {"rot": fa})
				P.fan(g, e, fa, 5, 0.5, 150.0, "rice:orange"),
		# 2) 증기 기둥이 하늘에서 내리꽂히고, 톱니가 쏟아진다. 기둥이 꽂히는 순간 위 배관 끝과 기체 높이에서 증기가 터진다
		func(g, e):
			P.run_later(g, e)
			if P.tick(g, e, "v", 2.5):
				g.boss_attack(e)
				var tp = g.target_for(e.x, e.y)
				var ty: float = tp.y
				for i in 3:
					var x: float = clamp(tp.x + (i - 1) * 58.0 + (g.rng.randf() - 0.5) * 20.0, 12.0, g.W - 12.0)
					g.beam(x, -4.0, P.DOWN, {"warn": 0.9 + i * 0.1, "life": 0.55, "width": 14.0, "color": "ffd89a"})
					P.later(g, e, 0.9 + i * 0.1, func(g2, _e2):
						g2.efx("efx-clockwork-steam", x, 14.0, {"a": 0.75})
						g2.efx("efx-clockwork-steam", x, ty, {"sc": 0.9, "a": 0.6}))
			if P.tick(g, e, "r", 0.32): P.rain(g, 88.0, "gear:orange")
			if P.tick(g, e, "c", 1.7): P.ring(g, e, 12, 70.0, e.t, "orb:orange"),
		# 3) 시간 정지: 고리로 퍼진 탄이 멈췄다가 일제히 플레이어를 노린다 + 시곗바늘처럼 도는 줄기
		func(g, e):
			P.run_later(g, e)
			if finale(g, e): return
			e.v.h = e.v.get("h", 0.0) + g.dt * 0.8
			if P.tick(g, e, "h", 0.09):
				g.shoot(e.x, e.y, e.v.h, 120.0, "rice:gold")
				g.shoot(e.x, e.y, -e.v.h * 0.5 + PI, 100.0, "rice:orange")
			if P.tick(g, e, "t", 2.0):
				g.boss_attack(e)
				var tgt: int = g.target_for(e.x, e.y).idx
				_dial(g, e, 0.55, 0.8)
				P.ring(g, e, 18, 110.0, g.rng.randf() * TAU, "gear:gold", {"halt": 0.55, "hold": 0.8, "halt_aim": true, "target": tgt}),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "태엽 공중 도시",
	"phase": func(g, e):
		# 멈춘 시간: 톱니 고리가 퍼지다 한꺼번에 멈추고, 다시 흐를 때 기체를 노린다 + 반대로 도는 톱니 나선
		if P.tick(g, e, "d1", 2.4):
			g.boss_attack(e)
			_dial(g, e, 0.7, 0.9, "efx-clockwork-dim-dial", 1.6)
			P.ring(g, e, 18, 90.0, e.t, "gear:gold", {"halt": 0.7, "hold": 0.9, "halt_aim": true})
		if P.tick(g, e, "d2", 0.16):
			e.v.dg = e.v.get("dg", 0.0) + 0.33
			g.shoot(e.x, e.y, e.v.dg, 80.0, "gear:orange", {"av": -0.25}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 종지기 소녀: 종이 흔들려(맺힘) 울리면 고리가 퍼진다. 시곗바늘 탄줄이 돈다
static func bellringer_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "b", 2.0):
		g.boss_attack(e)
		P.charged_ring(g, e.x, e.y, 18, 62.0, g.rng.randf() * TAU, "note:pink", 0.5, {"no_fx": true})
		_bell(g, e, 1.2)
	_hand(g, e, 0.45, 1)

static func bellringer_2(g, e) -> void:
	P.run_later(g, e)
	# 겹종: 빠르기가 다른 두 고리 + 바늘 두 개
	if P.tick(g, e, "b", 2.4):
		g.boss_attack(e)
		var off: float = g.rng.randf() * TAU
		P.charged_ring(g, e.x, e.y, 16, 54.0, off, "note:pink", 0.5, {"no_fx": true})
		P.charged_ring(g, e.x, e.y, 16, 78.0, off + PI / 16.0, "note:violet", 0.5, {"no_fx": true})
		_bell(g, e, 1.5)
	_hand(g, e, 0.55, 2)

## 종소리: 맺힌 음표가 날아가는 순간(0.5초 뒤) 종이 울려 금빛 고리가 퍼진다 (이펙트만)
static func _bell(g, e, sc: float) -> void:
	P.later(g, e, 0.5, func(g2, e2): g2.efx("efx-clockwork-bell", 0.0, 0.0, {"follow": e2.id, "under": true, "sc": sc, "a": 0.9}))

## 시곗바늘: 천천히 도는 방향으로 짧은 간격의 탄줄 (n 개면 반대편에도)
static func _hand(g, e, sp: float, n: int) -> void:
	if not P.tick(g, e, "h", 0.12): return
	e.v.ha = e.v.get("ha", P.DOWN) + sp * 0.12
	for i in n: g.shoot(e.x, e.y, e.v.ha + i * PI, 96.0, "rice:gold")

# 톱니 기관사: 깜빡이는 궤도를 따라 톱니가 굴러오고, 던진 렌치가 되돌아온다
static func gearwright_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "t", 2.4): _track(g, e)
	if P.tick(g, e, "w", 2.0):
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		# 렌치는 멈칫한 뒤 왔던 길로 되돌아온다. 던질 때와 되돌아설 때 쇳불티
		g.efx("efx-clockwork-sparks", e.x + cos(a) * 10.0, e.y + sin(a) * 10.0, {"rot": a})
		g.shoot(e.x, e.y, a, 150.0, "big:orange", {"acc": -1.8, "max": 20.0, "fuse": 1.1, "on_fuse": func(g2, b):
			g2.efx("efx-clockwork-sparks", b.x, b.y, {"rot": a + PI, "sc": 0.9})
			g2.shoot(b.x, b.y, a + PI, 40.0, "big:orange", {"acc": 2.0, "max": 160.0})})
	# 작은 톱니가 느리게 흩어진다 (빈 화면을 채우는 바탕 탄)
	if P.tick(g, e, "g", 1.3): P.ring(g, e, 9, 58.0, e.t * 0.7, "gear:orange", {"av": 0.3})

static func gearwright_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "t", 3.0): _track(g, e)
	# 회전 톱니: 휘어 도는 톱니 고리
	if P.tick(g, e, "r", 1.5):
		g.boss_attack(e)
		e.v.k = e.v.get("k", 0) + 1
		g.efx("efx-clockwork-gear", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.6, "a": 0.8})
		P.ring(g, e, 10, 64.0, e.t, "gear:gold", {"av": 0.9 if e.v.k % 2 else -0.9})

## 궤도: 가로 예고선 → 한쪽 끝에서 톱니가 줄지어 굴러온다 (속도가 달라 사이가 벌어진다). 들어서는 순간 화면 끝에서 쇳불티와 증기
static func _track(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 60.0, 150.0, g.H - 20.0)
	var left: bool = g.rng.randf() < 0.5
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 12.0, "d08040", 300.0)
	P.later(g, e, 0.9, func(g2, _e2):
		var ex: float = 4.0 if left else g2.W - 4.0
		g2.efx("efx-clockwork-sparks", ex, y, {"rot": a, "sc": 1.2})
		g2.efx("efx-clockwork-steam", ex, y, {"sc": 0.8, "a": 0.6})
		for j in 5: g2.shoot(x, y, a, 70.0 + j * 18.0, "gear:orange"))

var midbosses := [
	{"id": "bellringer", "name": "종지기 소녀", "title": "시계탑의 종지기", "color": "f0c060",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["종소리", "겹종"],
		"phases": [func(g, e): bellringer_1(g, e), func(g, e): bellringer_2(g, e)]},
	{"id": "gearwright", "name": "톱니 기관사", "title": "태엽 공방의 기관사", "color": "d88a40",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["톱니 궤도", "회전 톱니"],
		"phases": [func(g, e): gearwright_1(g, e), func(g, e): gearwright_2(g, e)]},
]
