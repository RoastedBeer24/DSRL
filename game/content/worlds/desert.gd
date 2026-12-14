# 태양의 사막: 모래 폭풍 속 황금 신전. 보스는 태양신의 무녀 네페르 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "desert"
var name := "태양의 사막 하늘"
var final := false
var music := "world-desert"
var bg := ["2a1608", "4a2a10", "6a4018", "ffe0a0"]
var enemies := {
	"a": {"spr": "beetle", "hp": 9.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.9 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 126.0, "scarab:gold")},
	"b": {"spr": "obelisk", "hp": 56.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 40.0, e.t, "grain:gold", {"acc": 1.0, "max": 130.0})},
	"c": {"spr": "cobra", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 5, 0.7, 112.0, "rice:orange"),
		"death": func(g, e): P.ring(g, e, 6, 74.0, 0.1, "grain:orange")},
}

# 갈라지는 스카라베: 날아가다 셋으로 갈라진다. 갈라질 때 딱지 조각과 모래가 튄다(efx-desert-scarab)
static func scarab(g, e, a: float, sp: float) -> void:
	g.shoot(e.x, e.y, a, sp, "scarab:gold", {"fuse": 0.9, "on_fuse": func(g2, b):
		g2.efx("efx-desert-scarab", b.x, b.y, {"rot": b.ang + PI / 2.0})
		for d in [-0.5, 0.0, 0.5]: g2.shoot(b.x, b.y, b.ang + d, sp * 0.9, "grain:orange")})

## 태양 원반: 광선 예고 동안 보스 둘레에 빛줄기가 돋아 돌고, 광선이 나가는 순간 번쩍인다.
## 시트(1초)의 번쩍임은 0.82초 지점이라 예고 시간 warn 에 맞춰 재생 속도를 바꾼다. fx 로 일식·검은 태양을 고른다
static func sun(g, e, warn: float, fx := "efx-desert-sun", sc := 1.4) -> void:
	g.efx(fx, 0.0, 0.0, {"follow": e.id, "under": true, "sp": 0.82 / warn, "sc": sc, "a": 0.9})

## 바닥(체력 12% 아래) · 태양 강림: 도는 여섯 갈래 광선 + 모래 쌍나선 + 스카라베
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 96.0)
	if P.tick(g, e, "fl", 2.1):
		g.boss_attack(e)
		e.v.fr = e.v.get("fr", 0.2) + 0.3
		sun(g, e, 1.0, "efx-desert-sun", 1.7)
		for i in 6: g.beam(e.x, e.y, e.v.fr + i * TAU / 6.0, {"warn": 1.0, "life": 0.45, "width": 10.0, "color": "ff9a3c"})
	if P.tick(g, e, "fs", 0.13):
		e.v.fa = e.v.get("fa", 0.0) + 0.29
		g.shoot(e.x, e.y, e.v.fa, 86.0, "grain:gold")
		g.shoot(e.x, e.y, -e.v.fa, 86.0, "grain:orange")
	if P.tick(g, e, "fc", 3.4): scarab(g, e, P.aim(g, e), 110.0)
	return true

var boss := {
	"id": "nefer", "name": "네페르", "title": "태양신의 무녀", "color": "ffd24a", "music": "boss-nefer",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 16.0, "score": 5000,
	"phase_names": ["태양의 눈", "모래 폭풍", "일식"],
	"sand": [1],     # 이 페이즈에서는 모래 폭풍이 분다 (탄이 바람에 밀린다)
	"phases": [
		# 1) 태양 원반에서 갈래 광선 + 금빛 고리
		func(g, e):
			if P.tick(g, e, "l", 2.4):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				sun(g, e, 0.85)
				for i in 3: g.beam(e.x, e.y, a + (i - 1) * 0.55, {"warn": 0.85, "life": 0.45, "width": 9.0, "color": "ffd24a"})
			if P.tick(g, e, "r", 0.9): P.ring(g, e, 14, 76.0, e.t, "orb:gold"),
		# 2) 모래 폭풍: 바람에 밀리는 모래알이 쏟아지고, 스카라베가 갈라진다. 바람은 4초마다 방향을 바꾼다
		func(g, e):
			var wind: float = 42.0 if int(e.pt / 4.0) % 2 == 0 else -42.0
			if P.tick(g, e, "s", 0.11): g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN, 80.0 + g.rng.randf() * 30.0, "grain:gold", {"wx": wind})
			if P.tick(g, e, "c", 1.7):
				g.boss_attack(e)
				for i in 3: scarab(g, e, P.aim(g, e) + (i - 1) * 0.45, 110.0),
		# 3) 일식: 가운데 선 무녀를 축으로 네 갈래 광선이 돌아가고, 모래 나선과 스카라베
		func(g, e):
			if finale(g, e): return
			e.v.pos = Vector2(g.W / 2, 96.0)
			if P.tick(g, e, "l", 2.2):
				g.boss_attack(e)
				e.v.r = e.v.get("r", 0.3) + 0.42
				sun(g, e, 1.0, "efx-desert-eclipse", 1.5)
				for i in 4: g.beam(e.x, e.y, e.v.r + i * PI / 2, {"warn": 1.0, "life": 0.5, "width": 10.0, "color": "ff9a3c"})
			if P.tick(g, e, "s", 0.1):
				e.v.a = e.v.get("a", 0.0) + 0.31
				g.shoot(e.x, e.y, e.v.a, 92.0, "grain:gold")
			if P.tick(g, e, "c", 2.9): scarab(g, e, P.aim(g, e), 120.0),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "태양의 사막",
	"phase": func(g, e):
		# 검은 태양: 니힐 둘레를 도는 광선 둘 + 갈라지는 스카라베
		if P.tick(g, e, "d1", 2.6):
			g.boss_attack(e)
			var a0: float = g.rng.randf() * TAU
			sun(g, e, 0.9, "efx-desert-dim-sun", 1.9)
			for k in 2: g.beam(e.x, e.y, a0 + k * PI, {"warn": 0.9, "life": 0.6, "width": 9.0, "color": "ffd24a"})
		if P.tick(g, e, "d2", 0.9): scarab(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.8, 100.0)
		if P.tick(g, e, "d3", 1.3): P.ring(g, e, 16, 62.0, e.t, "grain:gold", {"av": 0.3}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 전갈 수인 전사: 붉은 조준선 뒤 독침 연사. 모래에 숨었다가 표식 자리에서 솟는다
static func scorpion_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 1.9): _sting(g, e)
	if P.tick(g, e, "d", 5.0): _burrow(g, e)
	# 꼬리로 흩뿌리는 모래 (바탕 탄)
	if P.tick(g, e, "g", 0.9): P.fan(g, e, P.DOWN + sin(e.pt * 0.9) * 0.6, 4, 0.9, 64.0, "grain:gold")

static func scorpion_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 1.7): _sting(g, e)
	# 독 웅덩이: 표식 자리에 잠시 머무는 독 방울
	if P.tick(g, e, "p", 2.2):
		var tp = g.target_for(e.x, e.y)
		var x: float = clamp(tp.x + (g.rng.randf() - 0.5) * 100.0, 16.0, g.W - 16.0)
		var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 60.0, 170.0, g.H - 20.0)
		# 독이 고였다가(공용 gather) 독 물보라와 함께 웅덩이가 된다(efx-desert-venom)
		g.efx("efx-gather-green", x, y, {"sp": 0.5 / 0.9})
		P.mark(g, x, y, 0.9, "potion:green", func(g2, mx, my):
			g2.efx("efx-desert-venom", mx, my, {"sc": 1.2, "a": 0.85})
			for i in 6:
				var a: float = float(i) / 6.0 * TAU
				g2.shoot(mx + cos(a) * 10.0, my + sin(a) * 10.0, a, 8.0, "potion:green", {"fuse": 2.6}), false)
	if P.tick(g, e, "r", 1.6): P.ring(g, e, 10, 58.0, e.t, "scarab:gold")

## 독침: 조준선 0.6초 → 그 줄로 빠른 독침 셋. 쏘는 순간 꼬리 끝에서 독침이 찌르듯 뻗는다(efx-desert-sting)
static func _sting(g, e) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	var ex: float = e.x
	var ey: float = e.y
	P.warn_line(g, ex, ey, a, 0.6, 5.0, "ff5040")
	P.later(g, e, 0.6, func(g2, _e2):
		g2.efx("efx-desert-sting", ex + cos(a) * 6.0, ey + sin(a) * 6.0, {"rot": a, "a": 0.95})
		for j in 3: g2.shoot(ex, ey, a + (j - 1) * 0.06, 170.0, "rice:red"))

## 잠행: 다음 자리에 표식 → 그곳으로 옮겨 솟으며 모래 고리. 파고들 때와 솟을 때 모래 먼지(efx-desert-dust)
static func _burrow(g, e) -> void:
	var x: float = 40.0 + g.rng.randf() * (g.W - 80.0)
	var y: float = 70.0 + g.rng.randf() * 50.0
	g.efx("efx-desert-dust", e.x, e.y + 6.0, {"sc": 1.0, "a": 0.8})
	g.efx("efx-gather-orange", x, y, {"sp": 0.5})
	P.mark(g, x, y, 1.0, "grain:orange", func(g2, mx, my):
		g2.efx("efx-desert-dust", mx, my, {"sc": 1.4, "a": 0.9})
		P.ring_at(g2, mx, my, 14, 60.0, 0.0, "grain:orange"), false)
	P.later(g, e, 0.6, func(_g2, e2):
		e2.v.pos = Vector2(x, y)
		e2.v.move_k = 7.0)

# 모래 정령 소녀: 모래 흐름(예고선)을 따라 회오리가 가로지르며 느린 모래알을 남긴다
static func sandspirit_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "w", 2.8): _whirl(g, e)
	# 도는 모래 구슬
	if P.tick(g, e, "o", 1.2):
		e.v.k = e.v.get("k", 0) + 1
		P.ring(g, e, 8, 56.0, e.t, "grain:gold", {"av": 1.2 if e.v.k % 2 else -1.2})

static func sandspirit_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "w", 2.6):
		_whirl(g, e)
		P.later(g, e, 0.9, func(g2, e2): _whirl(g2, e2))
	if P.tick(g, e, "f", 1.4): P.fan(g, e, P.aim(g, e), 5, 0.8, 88.0, "grain:gold")

## 회오리 하나: 가로 예고선 → 물결치며 가로지르는 모래, 지나가며 멈춰 서는 모래알. 들어오는 화면 끝에서 모래 먼지가 인다
static func _whirl(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 100.0, 150.0, g.H - 30.0)
	var left: bool = g.rng.randf() < 0.5
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	P.warn_line(g, x, y, a, 0.9, 20.0, "f0d090", 300.0)
	P.later(g, e, 0.9, func(g2, _e2):
		g2.efx("efx-desert-dust", 6.0 if left else g2.W - 6.0, y, {"sc": 1.3, "a": 0.85})
		for j in 10:
			g2.shoot(x, y + (j % 2) * 8.0 - 4.0, a, 80.0 + j * 4.0, "grain:orange", {"wa": 0.35, "wf": 6.0})
		for j in 6:
			g2.shoot(x, y, a, 60.0 + j * 30.0, "grain:gold", {"halt": 1.0 + j * 0.15, "hold": 1.2, "halt_aim": true}))

var midbosses := [
	{"id": "scorpion", "name": "전갈 수인 전사", "title": "모래 속의 독침", "color": "e8a040",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["독침", "독 웅덩이"],
		"phases": [func(g, e): scorpion_1(g, e), func(g, e): scorpion_2(g, e)]},
	{"id": "sandspirit", "name": "모래 정령 소녀", "title": "흩날리는 모래", "color": "f0d090",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["모래 회오리", "쌍둥이 회오리"],
		"phases": [func(g, e): sandspirit_1(g, e), func(g, e): sandspirit_2(g, e)]},
]
