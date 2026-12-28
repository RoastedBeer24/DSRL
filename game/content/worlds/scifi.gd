# SF 폐허 세계 (임시)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

var id := "scifi"
var name := "폐허 도시의 하늘"
var final := false
var music := "world-scifi"
var bg := ["0c1a1c", "12282a", "1a383a", "8affc0"]
var enemies := {
	"a": {"spr": "drone", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 2.0 / g.diff):
			var a: float = P.aim(g, e)
			for s in [150.0, 134.0, 118.0]: g.shoot(e.x, e.y, a, s, "rice:green")},
	"b": {"spr": "turret", "hp": 52.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1):
			var a: float = P.aim(g, e)
			P.fan(g, e, a, 3, 0.34, 128.0, "rice:cyan")
			P.fan(g, e, a, 1 + g.zone, 0.34, 104.0, "rice:cyan")},
	"c": {"spr": "mine", "hp": 16.0, "r": 7.0, "score": 200, "death": func(g, e): P.ring(g, e, 8, 74.0, 0.2, "orb:green")},
	# FA-00 이 부르는 포대 드론
	"bit": {"spr": "bit", "hp": 70.0, "r": 7.0, "score": 300, "fire": func(g, e):
		if P.tick(g, e, "a", 1.5): P.fan(g, e, P.aim(g, e), 2, 0.16, 150.0, "bolt:cyan")},
	# 순찰 안드로이드가 부르는 경비 드론 (patrolbot_2). 쏴서 잡을 수 있고, 수명이 다하면 전송되어 사라진다
	"pdrone": {"spr": "drone", "hp": 20.0, "r": 7.0, "score": 150, "fire": func(g, e): patrol_drone(g, e)},
}

# FA-00 심도 강화 (g.deep. 임시값). 강화 1: 2페이즈의 세로 광선 격자가 바둑판과 사선 격자로 번갈아 선다.
#   gr_warn 예고, ck_x·ck_y 바둑판의 줄 간격, dg 사선 격자의 가로 간격(줄 사이 폭은 이것의 0.7배), gr_top 가로줄이 서는 가장 높은 자리. 줄 사이는 기본 격자(67)보다 넓다
# 강화 2: 유도 미사일이 ms_fly 초 날다 멈춰 ms_stop 초 점멸하고, 그 순간의 기체를 다시 노린다
const FD := {"gr_warn": 1.2, "ck_x": 90.0, "ck_y": 92.0, "dg": 150.0, "gr_top": 150.0, "ms_fly": 1.3, "ms_stop": 0.75}

## 강화 1 의 격자. odd 면 바둑판(세로 + 가로), 아니면 사선(두 방향). 자리는 매번 밀린다
static func _grid(g, k: int) -> void:
	var o := {"warn": FD.gr_warn, "life": 0.5, "width": 12.0}
	if k % 2 == 1:
		var ox: float = 45.0 if k % 4 == 1 else 0.0
		for i in 4:
			var x: float = ox + i * FD.ck_x
			if x > 8.0 and x < g.W - 8.0: g.beam(x, -4.0, P.DOWN, o)
		var y: float = FD.gr_top + (FD.ck_y / 2.0 if k % 4 == 1 else 0.0)
		while y < g.H - 10.0:
			g.beam(-4.0, y, 0.0, o)
			y += FD.ck_y
		return
	# 사선: 오른쪽 아래로 가는 줄은 위·왼쪽 변에서, 왼쪽 아래로 가는 줄은 위·오른쪽 변에서 시작한다
	var s: float = -g.H + (FD.dg / 2.0 if k % 4 == 0 else 0.0)
	while s < g.W - 20.0:
		var q := Vector2(s, -4.0) if s >= 0.0 else Vector2(-4.0, -s)
		if q.y < g.H - 60.0:
			g.beam(q.x, q.y, PI / 4.0, o)
			g.beam(g.W - q.x, q.y, PI * 0.75, o)
		s += FD.dg

## 강화 2: 이 미사일들이 멈춘 순간 점멸하고, 노리는 기체에 조준 고정 표시가 조여 든다 (페이즈가 매 걸음 P.run_later 를 부른다)
static func _missile_stop(g, e, tag: String) -> void:
	P.later(g, e, FD.ms_fly, func(g2, e2):
		var live := false
		for b in g2.bul:
			if not b.dead and b.tag == tag: live = true
		if not live: return
		g2.morph(tag, {"blink": FD.ms_stop})
		_lock(g2, e2, FD.ms_stop))

static func missiles(g, e, n: int, dp := 0) -> void:
	var o2 := {}
	if dp >= 2:
		e.v.msk = e.v.get("msk", 0) + 1
		o2 = {"halt": FD.ms_fly, "hold": FD.ms_stop, "halt_aim": true, "tag": "Fms%d" % e.v.msk}
		_missile_stop(g, e, o2.tag)
	# 이펙트: 양쪽 발사관에서 화염과 배기 연기 (같은 자리는 한 번만 그려진다)
	for sd in [-1.0, 1.0]: g.efx("efx-scifi-launch", e.x + sd * 16.0, e.y, {"rot": -PI / 2 + sd * 0.9})
	for i in n:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		g.shoot(e.x + side * 16.0, e.y, -PI / 2 + side * (0.9 + 0.3 * (i / 2)), 80.0, "missile:red",
			{"home": 2.6, "home_t": 1.5, "acc": 0.9, "max": 185.0, "target": g.target_for(e.x, e.y).idx}.merged(o2))

## 바닥(체력 12% 아래) · 전 화력 개방: 예고선이 레이더처럼 차례로 쓸고 지나간다(빗살 사이가 안전) + 미사일
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 70.0)
	if P.tick(g, e, "fw", 0.24):
		if not e.v.has("fs"):
			e.v.fs = 0
			e.v.fd = 1
			e.v.fo = g.rng.randf() * 0.12
		g.beam(e.x, e.y, PI * 0.2 + e.v.fo + e.v.fs * 0.125, {"warn": 1.0, "life": 0.3, "width": 8.0})
		e.v.fs += e.v.fd
		# 끝에 닿으면 방향을 바꾸고, 빗살 자리를 살짝 옮긴다
		if e.v.fs >= 15 or e.v.fs < 0:
			e.v.fd = -e.v.fd
			e.v.fs += e.v.fd
			e.v.fo = g.rng.randf() * 0.12
			g.boss_attack(e)
			g.efx("efx-scifi-pulse", e.x, e.y)   # 이펙트: 레이더가 방향을 바꿀 때 육각 충격파
	var dp: int = g.deep(e)
	if dp >= 2: P.run_later(g, e)
	if P.tick(g, e, "fm", 4.0): missiles(g, e, 2, dp)
	if P.tick(g, e, "fr", 1.3):
		P.ring(g, e, 16, 72.0, e.t, "rice:pink")
		g.efx("efx-scifi-pulse", e.x, e.y, {"sc": 0.7, "a": 0.7})
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
## FA-00 겹: 1 순항 미사일 낙하(2구역부터) · 2 측면 레일건(3구역)
const FL := {
	"cm_iv": 4.0, "cm_first": 2.0, "cm_t": 1.15, "cm_lag": 0.35, "cm_off": 66.0, "cm_sp": 320.0, "cm_frag": 6, "cm_frag_sp": 64.0,
	"rg_iv": 5.4, "rg_first": 3.6, "rg_t": 1.15, "rg_lag": 0.45, "rg_gap": 54.0,
}

static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 순항 미사일 낙하: FA-00 이 미사일 둘을 하늘로 쏘아 올리고, 기체 자리와 그 옆에 조준 고정 표시 + 세로 예고선.
## 예고가 끝나면 미사일이 그 줄을 따라 내리꽂혀 표시 자리에서 터지고 파편이 둥글게 퍼진다 (두 발은 박자를 어긋나게)
static func fa00_l1(g, e) -> void:
	if _lrest(e): return
	P.run_later(g, e)
	if not e.cd.has("L1_cm"): e.cd["L1_cm"] = FL.cm_first
	if not P.tick(g, e, "L1_cm", FL.cm_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var spots: Array = [Vector2(tp.x, tp.y), Vector2(tp.x + e.v.L1s * FL.cm_off, tp.y - 30.0)]
	# 이펙트: 등의 발사관에서 미사일이 하늘로 솟는다
	for sd in [-1.0, 1.0]: g.efx("efx-scifi-launch", e.x + sd * 10.0, e.y - 8.0, {"rot": -PI / 2 + sd * 0.15, "sc": 0.8})
	for k in spots.size():
		var q: Vector2 = spots[k]
		q.x = clamp(q.x, 12.0, g.W - 12.0)
		q.y = clamp(q.y, 150.0, g.H - 20.0)
		var t: float = FL.cm_t + k * FL.cm_lag
		P.warn_line(g, q.x, -6.0, P.DOWN, t, 7.0, "ff4a5a", q.y + 6.0)
		g.efx("efx-scifi-lockon", q.x, q.y, {"sp": 1.0 / t})
		P.later(g, e, t, func(g2, _e2):
			g2.shoot(q.x, -6.0, P.DOWN, FL.cm_sp, "missile:red", {"fuse": (q.y + 6.0) / FL.cm_sp, "on_fuse": func(g3, b):
				g3.efx("efx-scifi-pulse", b.x, b.y, {"sc": 0.8})
				g3.efx("efx-pop-red", b.x, b.y)
				P.ring_at(g3, b.x, b.y, FL.cm_frag, FL.cm_frag_sp, g3.rng.randf() * TAU, "rice:pink", {"ghost": 0.15})}))

## 겹 2 · 측면 레일건: 화면 옆 가장자리에 포대가 전송되어 기체 높이 근처를 가로로 두 번 쏜다(위아래로 벌린 두 줄, 박자 어긋남).
## 예고선이 먼저 보이고, 두 줄 사이와 바깥은 비어 있다. 좌우를 번갈아 나온다
static func fa00_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2_rg"): e.cd["L2_rg"] = FL.rg_first
	if not P.tick(g, e, "L2_rg", FL.rg_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L2s = -e.v.get("L2s", 1.0)
	var sd: float = e.v.L2s
	var x0: float = 4.0 if sd > 0 else g.W - 4.0
	var y1: float = clamp(tp.y + (g.rng.randf() - 0.5) * 30.0, 150.0, g.H - 30.0)
	var y2: float = y1 - FL.rg_gap if y1 + FL.rg_gap > g.H - 30.0 or g.rng.randf() < 0.5 else y1 + FL.rg_gap
	for k in 2:
		var y: float = y1 if k == 0 else y2
		var t: float = FL.rg_t + k * FL.rg_lag
		g.beam(x0, y, 0.0 if sd > 0 else PI, {"warn": t, "life": 0.28, "width": 9.0, "color": "5ff0ff", "len": g.W})
		g.efx("efx-scifi-warp", x0 + sd * 4.0, y, {"sc": 0.6, "sp": 0.85 / t})   # 이펙트: 레일건 포대가 전송된다
		g.efx("efx-layer-fa00-rail", x0, y, {"rot": 0.0 if sd > 0 else PI, "sp": 1.0 / t})   # 이펙트: 포신에 전하가 모인다

# 3페이즈 '전탄 발사' 수치: 부채 광선 주기, 그 뒤 탄창 비우기(시작 시각·길이·간격·예고), 두 겹 고리(수·빠르기·주기), 미사일(수·주기)
const F3 := {"beam_iv": 3.0, "dump_at": 1.45, "dump_t": 1.2, "dump_iv": 0.16, "dump_warn": 0.35,
	"ring_n": 18, "ring_sp": [110.0, 75.0], "ring_iv": 1.5, "mis_n": 4, "mis_iv": 3.4}

var boss := {
	"id": "fa00", "name": "FA-00", "title": "군사용 안드로이드", "color": "5ff0ff", "music": "boss-fa00",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["정밀 사격", "미사일 포화", "전탄 발사"],
	"phases": [
		# 1) 좌우 포구의 교차 사격 + 예고 뒤 나가는 조준 광선
		func(g, e):
			if P.tick(g, e, "s", 0.12):
				var a: float = sin(e.pt * 1.5) * 0.95
				g.shoot(e.x - 14.0, e.y + 10.0, P.DOWN + a, 150.0, "rice:pink")
				g.shoot(e.x + 14.0, e.y + 10.0, P.DOWN - a, 150.0, "rice:pink")
			if P.tick(g, e, "l", 2.6):
				g.boss_attack(e)
				g.beam(e.x, e.y, P.aim(g, e), {"warn": 0.85, "life": 0.45, "width": 9.0})
				_lock(g, e),
		# 2) 유도 미사일 일제 발사 + 세로 광선 격자
		func(g, e):
			var dp: int = g.deep(e)
			if dp >= 2: P.run_later(g, e)
			if P.tick(g, e, "m", 2.7):
				g.boss_attack(e)
				missiles(g, e, 4, dp)
			if P.tick(g, e, "g", 3.3):
				e.v.k = e.v.get("k", 0) + 1
				if dp >= 1: _grid(g, e.v.k)
				else: for i in 4: g.beam(34.0 + i * 67.0 + (33.0 if e.v.k % 2 else 0.0), -4.0, P.DOWN, {"warn": 1.0, "life": 0.5, "width": 12.0})
			if P.tick(g, e, "c", 0.3): P.rain(g, 104.0, "orb:pink")
			if P.tick(g, e, "q", 1.8):
				var a: float = P.aim(g, e)
				P.fan(g, e, a, 5, 0.8, 120.0, "rice:pink")
				g.efx("efx-scifi-muzzle-red", e.x, e.y, {"rot": a}),   # 이펙트: 총구 섬광
		# 3) 전탄 발사: 포대 드론 호출 + 부채꼴 광선 → 탄창 비우기(1페이즈 교차 사격) + 두 겹 고리 + 미사일 넷
		func(g, e):
			if finale(g, e): return
			var dp: int = g.deep(e)
			if dp >= 2: P.run_later(g, e)
			if not e.v.has("bits"):
				e.v.bits = true
				for sx in [-1.0, 1.0]:
					var f = g.spawn_enemy("bit", g.W / 2 + sx * 96.0, 150.0, "hold", "scifi")
					f.v = {"by": 150.0, "life": 26.0}
					g.efx("efx-scifi-warp", g.W / 2 + sx * 96.0, 150.0, {"sp": 1.6})   # 이펙트: 포대 드론이 전송되어 나타난다
			if P.tick(g, e, "l", F3.beam_iv):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				for i in 5: g.beam(e.x, e.y, a + (i - 2) * 0.34, {"warn": 0.8 + abs(i - 2) * 0.12, "life": 0.4, "width": 8.0})
				_lock(g, e, 0.8)
				# 부채 광선이 다 나간 뒤 탄창 비우기 (가장 늦은 바깥 광선 예고 1.04 + 수명 0.4 뒤)
				e.v.dump = e.pt + F3.dump_at
			# 탄창 비우기: 1페이즈 교차 사격을 dump_t 동안 퍼붓는다. 시작 때 양 포구에 섬광(예고)
			var dt0: float = e.pt - e.v.get("dump", -99.0)
			if dt0 >= -F3.dump_warn and dt0 < 0.0 and not e.v.get("dump_fx", false):
				e.v.dump_fx = true
				for sd in [-1.0, 1.0]: g.efx("efx-scifi-muzzle-red", e.x + sd * 14.0, e.y + 10.0, {"rot": P.DOWN})
			if dt0 >= 0.0 and dt0 < F3.dump_t:
				e.v.dump_fx = false
				if P.tick(g, e, "s", F3.dump_iv):
					var a: float = sin(e.pt * 1.5) * 0.95
					g.shoot(e.x - 14.0, e.y + 10.0, P.DOWN + a, 150.0, "rice:pink")
					g.shoot(e.x + 14.0, e.y + 10.0, P.DOWN - a, 150.0, "rice:pink")
			# 두 겹 고리: 빠른 겹과 느린 겹이 반 칸 어긋난다. 충격파 두 번
			if P.tick(g, e, "r", F3.ring_iv):
				var off: float = e.t
				P.ring(g, e, F3.ring_n, F3.ring_sp[0], off, "rice:pink")
				P.ring(g, e, F3.ring_n, F3.ring_sp[1], off + PI / F3.ring_n, "orb:pink")
				g.efx("efx-scifi-pulse", e.x, e.y, {"sc": 0.8})   # 이펙트: 두 겹 고리와 함께 육각 충격파 두 번
				g.efx("efx-scifi-pulse", e.x, e.y, {"sc": 0.55, "a": 0.7})
			if P.tick(g, e, "m", F3.mis_iv): missiles(g, e, F3.mis_n, dp),
	],
	# 구역에 따른 겹: 2구역 순항 미사일 낙하, 3구역 + 측면 레일건
	"layers": [func(g, e): fa00_l1(g, e), func(g, e): fa00_l2(g, e)],
}

# 두 번째 구역 보스: 해커 소녀 시안 (game/content/worlds/cyan.gd). 구역마다 FA-00 과 둘 중 하나가 무작위로 나온다
var more_bosses := [preload("res://game/content/worlds/cyan.gd").new().boss]

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "폐허 도시",
	"phase": func(g, e):
		# 공허 포격: 화면 위 아무 데서나 기체를 노린 광선 + 따라오는 미사일
		if P.tick(g, e, "d1", 1.35):
			g.boss_attack(e)
			var tp = g.target_for(e.x, e.y)
			var x0: float = 20.0 + g.rng.randf() * (g.W - 40.0)
			g.beam(x0, -4.0, atan2(tp.y + 4.0, tp.x - x0), {"warn": 0.85, "life": 0.4, "width": 8.0, "color": "5ff0ff"})
			# 이펙트: 하늘 끝에 포대가 전송되고, 노리는 자리에 조준 고정
			g.efx("efx-scifi-warp", x0, 12.0, {"sc": 0.8, "sp": 0.8 / 0.85})
			g.efx("efx-scifi-lockon-cyan", tp.x, tp.y)
		if P.tick(g, e, "d2", 2.2): missiles(g, e, 2)
		if P.tick(g, e, "d3", 0.5): P.fan(g, e, P.aim(g, e), 3, 0.3, 140.0, "rice:pink"),
}

## 이펙트: 노리는 기체 자리에 조준 고정 표시 (광선 예고 시간 t 에 맞춰 조여 든다)
static func _lock(g, e, t := 0.85) -> void:
	var tp = g.target_for(e.x, e.y)
	g.efx("efx-scifi-lockon", tp.x, tp.y, {"sp": 0.85 / t})

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 순찰 안드로이드: 탐조등이 훑고 지나간 자리로 탄이 쏟아진다. 진압봉 벽에는 틈이 있다
static func patrolbot_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "l", 3.2): _search(g, e)
	if P.tick(g, e, "w", 2.4):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 80.0, 30.0, g.W - 30.0)
		P.row_gap(g, e.y + 12.0, P.DOWN, 64.0, 18, gx, 46.0, "orb:cyan")
		g.efx("efx-scifi-pulse", e.x, e.y + 12.0, {"sc": 0.8})   # 이펙트: 진압봉 벽을 내리는 충격파

static func patrolbot_2(g, e) -> void:
	P.run_later(g, e)
	# 경보 모드: 빨간 경광이 깜빡인 뒤(예고) 탐조등 둘이 양 끝에서 동시에 엇갈려 훑는다
	if P.tick(g, e, "l", 3.6): _search(g, e, true)
	# 진압봉 벽과 드론 호출이 번갈아 나온다 (1페이즈의 벽을 남긴다)
	if not e.cd.has("x"): e.cd["x"] = ML.dr_first
	if P.tick(g, e, "x", ML.p2_alt):
		e.v.alt = e.v.get("alt", 0) + 1
		if e.v.alt % 2 == 0 or not _call_drones(g, e): _riot_wall(g, e)

## 진압봉 벽: 틈이 하나 있는 탄 줄이 보스 앞에서 천천히 내려온다 (보스 앞 충격파가 예고)
static func _riot_wall(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 80.0, 30.0, g.W - 30.0)
	g.efx("efx-scifi-pulse", e.x, e.y + 12.0, {"sc": 0.8})   # 이펙트: 진압봉 벽을 내리는 충격파
	P.row_gap(g, e.y + 12.0, P.DOWN, 64.0, 18, gx, 46.0, "orb:cyan", {"ghost": 0.25})

## 드론 호출: 보스가 신호를 보내면 양옆에 경비 드론이 실제로 전송되어 온다 (쏴서 잡을 수 있다. 살아 있는 수는 ML.dr_cap 까지).
## 전송되는 동안(dr_warp)은 맞지 않는다. 부를 자리가 없으면 거짓을 돌려준다
static func _call_drones(g, e) -> bool:
	var alive := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "pdrone": alive += 1
	var n: int = mini(2, ML.dr_cap - alive)
	if n <= 0 or not g.summon_ok(): return false
	g.boss_attack(e)
	g.efx("efx-scifi-pulse", e.x, e.y, {"sc": 0.6, "a": 0.8})   # 이펙트: 호출 신호
	e.v.ds = -e.v.get("ds", 1.0)
	for k in n:
		var sx: float = e.v.ds * (1.0 if k == 0 else -1.0)
		var x: float = g.W / 2 + sx * (70.0 + g.rng.randf() * 40.0)
		var y: float = 110.0 + g.rng.randf() * 60.0
		# 이펙트: 드론이 홀로그램으로 전송되어 나타난다. 전송되는 동안(dr_warp) 쏘지 않고 맞지도 않는다
		g.efx("efx-scifi-warp", x, y, {"sp": 1.2})
		var f = g.spawn_enemy("pdrone", x, y, "hold", "scifi")
		var w: float = ML.dr_warp + k * 0.4
		f.v = {"by": y, "bx": x, "life": ML.dr_life, "ph": g.rng.randf() * TAU, "hp0": f.hp, "warp": w}
		f.hp = ML.dr_shield   # 전송 중 무적 (patrol_drone 이 전송이 끝나면 원래 체력으로 돌린다)
		f.cd["a"] = w
	return true

## 경비 드론: 좌우로 천천히 순찰하며, 조준 고정 표시(efx-scifi-lockon)를 띄우고 맺힌 세 발을 쏜다. 수명이 끝나면 전송되어 떠난다
static func patrol_drone(g, e) -> void:
	if e.v.has("hp0") and e.t >= e.v.get("warp", 0.0):
		e.hp = e.v.hp0
		e.v.erase("hp0")
	e.x = clamp(e.v.get("bx", e.x) + sin(e.t * 1.1 + e.v.get("ph", 0.0)) * 22.0, 12.0, g.W - 12.0)
	if e.t > e.v.get("life", 9.0) - 0.35 and not e.v.has("wo"):
		e.v.wo = true
		g.efx("efx-scifi-warp", e.x, e.y, {"sc": 0.8, "sp": 1.6})
		return
	if e.v.has("wo"): return
	if P.tick(g, e, "a", ML.dr_fire):
		var tp = g.target_for(e.x, e.y)
		var a: float = atan2(tp.y - e.y, tp.x - e.x)
		g.efx("efx-scifi-lockon", tp.x, tp.y, {"sc": 0.6, "sp": 0.85 / ML.dr_t})
		P.charged_fan(g, e, a, 3, 0.3, 118.0, "orb:orange", ML.dr_t)

## 탐조등 그림 (보기용): 훑고 있는 예고 띠(판정 없는 청록 광선)마다 순찰기의 머리 등에서 빛 원뿔을 드리운다. 게스트도 광선을 받으니 같이 보인다
static func patrolbot_draw(c: CanvasItem, g, e) -> void:
	if e.state != "fight": return
	var lamp := Vector2(e.x, e.y + 4.0)
	for b in g.beams:
		if b.dead or b.vx == 0.0 or b.life > 0.0 or b.t > b.warn: continue
		var k: float = sin(PI * clampf(b.t / b.warn, 0.0, 1.0))
		var w: float = b.width * 1.6
		var col: Color = b.col
		D.lane(c, g, Vector2(b.x, 0.0), PI / 2.0, g.H, b.width, col, 0.65 * k, b.t)
		D.cone(g, lamp, Vector2(b.x, g.H + 60.0), 5.0, w * 2.6, col, 1.5 * k)
		D.cone(g, lamp, Vector2(b.x, g.H + 60.0), 2.0, w * 1.1, col.lerp(Color.WHITE, 0.5), 0.8 * k)
		D.light(g, lamp, 14.0, col.lerp(Color.WHITE, 0.4), 0.8 * k)
		D.ring(c, lamp, 3.0, Color.WHITE, 0.9 * k, 0.0, TAU, 1.5)

## 탐조등: 빛줄기(맞지 않는 예고 띠)가 한쪽 끝에서 반대쪽으로 천천히 훑고, 빛이 지나간 자리 위에서 탄이 떨어진다.
## alarm(2페이즈 경보 모드): 양 끝 위에서 빨간 경광이 먼저 깜빡이고(ML.al_warn), 청록 빛줄기 둘이 동시에 엇갈려 훑으며 각자 빨간 탄을 떨군다. 빛줄기는 맞지 않으니 탄과 다른 색으로 옅게 그린다
static func _search(g, e, alarm := false) -> void:
	g.boss_attack(e)
	if not alarm:
		var sx: float = -1.0 if g.rng.randf() < 0.5 else 1.0
		_sweep(g, e, sx, "5ff0ff", "rice:cyan", "efx-flash-cyan")
		return
	g.sfx("warn", 0.2, 0.45, true)
	for sx in [-1.0, 1.0]:
		var x0: float = g.W / 2 - sx * 110.0
		g.efx("efx-gather-red", x0, 6.0, {"sp": 0.5 / ML.al_warn})   # 이펙트: 경광이 모인다 (예고)
		P.warn_line(g, x0, -10.0, P.DOWN, ML.al_warn, 4.0, "ff4a5a", 60.0)
	P.later(g, e, ML.al_warn, func(g2, e2):
		for sx in [-1.0, 1.0]: _sweep(g2, e2, sx, "5ff0ff", "rice:red", "efx-flash-red", ML.al_drops))

static func _sweep(g, e, sx: float, col: String, kind: String, flash: String, drops := 7) -> void:
	var x0: float = g.W / 2 - sx * 110.0
	g.beam(x0, -10.0, P.DOWN, {"warn": 1.7, "life": 0.0, "width": 14.0, "color": col, "len": 520.0, "vx": sx * 130.0, "style": "x-search"})
	g.efx(flash, x0, 2.0, {"rot": P.DOWN})   # 이펙트: 탐조등이 켜지는 섬광
	var gap: float = 1.32 / (drops - 1)   # 빛줄기가 훑는 1.32초 동안 고르게 떨군다
	for k in drops:
		P.later(g, e, 0.3 + k * gap, func(g2, _e2):
			var x: float = x0 + sx * 130.0 * (k * gap)
			g2.shoot(x, 30.0, P.DOWN, 60.0, kind, {"halt": 0.5, "hold": 0.5, "halt_aim": true}))

# 와이어 개조병: 느슨한 줄(예고선)이 팽팽해지면 그 줄을 따라 탄이 흐른다
static func wirewalker_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "w", 1.6):
		g.boss_attack(e)
		_wire(g, e, e.x, e.y, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.3, 8)
	if P.tick(g, e, "r", 1.8): P.ring(g, e, 10, 58.0, e.t * 0.5, "orb:cyan")

static func wirewalker_2(g, e) -> void:
	P.run_later(g, e)
	# 교차 와이어: 화면 위 두 모서리에서 기체 쪽으로 엇갈린 줄
	if P.tick(g, e, "x", 2.4):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		for sx in [-1.0, 1.0]:
			var x: float = 0.0 if sx < 0 else g.W
			_wire(g, e, x, 30.0, atan2(tp.y - 30.0, tp.x - x) + sx * 0.12, 10)
	if P.tick(g, e, "f", 1.4):
		var a: float = P.aim(g, e)
		P.fan(g, e, a, 4, 0.7, 96.0, "rice:cyan")
		g.efx("efx-scifi-muzzle", e.x, e.y, {"rot": a})   # 이펙트: 총구 섬광

## 줄 하나: 예고선 0.7초 → 같은 방향으로 속도가 다른 탄 n 발이 줄지어 흐른다
static func _wire(g, e, x: float, y: float, a: float, n: int) -> void:
	P.warn_line(g, x, y, a, 0.7, 4.0, "c0c8d8")
	P.later(g, e, 0.7, func(g2, _e2):
		g2.efx("efx-scifi-wire-snap", x, y, {"rot": a, "a": 0.95})   # 이펙트: 줄이 '팅' 하고 팽팽해진다
		for j in n: g2.shoot(x, y, a, 90.0 + j * 14.0, "rice:cyan"))

# ── 중간보스 겹 (3구역에서만 붙는다. 수치는 임시값)
# p2_alt: 2페이즈 벽·드론이 번갈아 나오는 간격, dr_shield: 전송 중 무적을 위한 임시 체력, al_warn: 경보 모드 경광 예고(초)
const ML := {"dr_iv": 3.0, "dr_first": 1.2, "p2_alt": 2.2, "al_drops": 5, "dr_shield": 1.0e6, "al_warn": 0.6, "dr_cap": 3, "dr_life": 9.0, "dr_warp": 0.9, "dr_fire": 1.8, "dr_t": 0.45,
	"mn_iv": 4.6, "mn_first": 2.2, "mn_n": 3, "mn_r": 64.0, "mn_drop": 0.8, "mn_life": 2.3, "mn_blink": 0.7, "mn_frag": 5,
	"rc_iv": 4.2, "rc_first": 1.9, "rc_t": 0.95, "rc_n": 4, "rc_sp": 130.0}

## 순찰 안드로이드 겹 · 진압 지뢰: 기체 둘레 세 곳에 조준 표시가 뜨고 지뢰가 전송되어 흐리게 맺힌다. 내려앉은 지뢰는 잠시 그 자리를 막고,
## 깜빡인 뒤 작은 고리로 터진다
static func patrolbot_l(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("L1_mn"): e.cd["L1_mn"] = ML.mn_first
	if not P.tick(g, e, "L1_mn", ML.mn_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1k = e.v.get("L1k", 0) + 1
	var tag: String = "L1mine%d" % e.v.L1k
	var a0: float = g.rng.randf() * TAU
	for i in ML.mn_n:
		var a: float = a0 + i * TAU / ML.mn_n
		var q := Vector2(clamp(tp.x + cos(a) * ML.mn_r, 14.0, g.W - 14.0), clamp(tp.y + sin(a) * ML.mn_r, 130.0, g.H - 16.0))
		g.shoot(q.x, q.y, P.DOWN, 0.0, "big:red",
			{"ghost": ML.mn_drop, "tag": tag, "fuse": ML.mn_drop + ML.mn_life, "on_fuse": func(g2, b):
				g2.efx("efx-scifi-pulse", b.x, b.y, {"sc": 0.6})
				P.ring_at(g2, b.x, b.y, ML.mn_frag, 58.0, g2.rng.randf() * TAU, "orb:red", {"ghost": 0.12})})
		# 이펙트: 지뢰가 떨어질 자리를 조준하고, 그 자리로 전송된다
		g.efx("efx-scifi-lockon", q.x, q.y, {"sp": 0.85 / ML.mn_drop})
		g.efx("efx-scifi-warp", q.x, q.y, {"sc": 0.55, "sp": 1.2})
	g.efx("efx-scifi-launch", e.x, e.y, {"rot": -PI / 2, "sc": 0.7})
	P.later(g, e, ML.mn_drop + ML.mn_life - ML.mn_blink, func(g2, _e2): g2.morph(tag, {"blink": ML.mn_blink}))

## 와이어 개조병 겹 · 도탄 사격: 옆 벽을 맞고 꺾여 기체로 오는 길이 두 마디 예고선으로 먼저 보인다. 그 길로 탄 넷이 줄지어 튕겨 온다
static func wirewalker_l(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("L1_rc"): e.cd["L1_rc"] = ML.rc_first
	if not P.tick(g, e, "L1_rc", ML.rc_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var wx: float = 4.0 if e.v.L1s < 0 else g.W - 4.0
	# 벽 너머로 비친 기체 자리를 노리면 벽에서 꺾여 기체로 온다
	var mx: float = 2.0 * wx - tp.x
	var a: float = atan2(tp.y - e.y, mx - e.x)
	var k: float = (wx - e.x) / cos(a)
	var hit := Vector2(wx, e.y + sin(a) * k)
	var a2: float = PI - a
	var t: float = ML.rc_t
	P.warn_line(g, e.x, e.y, a, t, 4.0, "c0c8d8", k)
	P.warn_line(g, hit.x, hit.y, a2, t, 4.0, "c0c8d8", 520.0)
	var o := Vector2(e.x, e.y)   # 예고선을 그은 자리에서 쏜다 (그사이 보스가 움직여도 길이 맞게)
	P.later(g, e, t, func(g2, e2):
		g2.efx("efx-scifi-wire-snap", hit.x, hit.y, {"rot": a2, "a": 0.95})   # 이펙트: 벽에 꽂힌 줄이 '팅' 하고 튕긴다
		g2.efx("efx-scifi-muzzle", o.x, o.y, {"rot": a})
		for j in ML.rc_n:
			P.later(g2, e2, j * 0.07, func(g3, _e3): g3.shoot(o.x, o.y, a, ML.rc_sp, "rice:cyan", {"bounce": 1})))

var midbosses := [
	{"id": "patrolbot", "name": "순찰 안드로이드", "title": "폐허의 순찰기", "color": "5ff0ff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["탐조등", "드론 호출"],
		"phases": [func(g, e): patrolbot_1(g, e), func(g, e): patrolbot_2(g, e)],
		"layers": [func(g, e): patrolbot_l(g, e)],
		"draw": func(c, g, e): patrolbot_draw(c, g, e)},
	{"id": "wirewalker", "name": "와이어 개조병", "title": "줄 위의 개조병", "color": "c0c8d8",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["팽팽한 줄", "교차 와이어"],
		"phases": [func(g, e): wirewalker_1(g, e), func(g, e): wirewalker_2(g, e)],
		"layers": [func(g, e): wirewalker_l(g, e)]},
]
