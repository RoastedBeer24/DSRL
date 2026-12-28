# 태엽 공중 도시: 증기와 톱니가 떠 있는 비행선 도시. 보스는 태엽 박사 엘리제 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const C = preload("res://game/core/cfg.gd")
const RV = preload("res://game/content/worlds/rivetta.gd")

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
	# 리베타가 부르는 졸개 (보스가 부르는 졸개. 패턴은 rivetta.gd): 낙하산 병사(폭격 때 상자째 떨어진다), 윙맨 드론(겹 1)
	"paratrooper": {"spr": "paratrooper", "hp": 16.0, "r": 7.0, "score": 150, "fire": func(g, e): RV.paratrooper(g, e),
		"death": func(g, e): g.efx("rivetta-puff", e.x, e.y, {"sc": 1.2, "a": 0.8})},
	"wingdrone": {"spr": "wingdrone", "hp": 16.0, "r": 8.0, "score": 150, "fire": func(g, e): RV.wingdrone(g, e),
		"death": func(g, e): g.efx("rivetta-boom", e.x, e.y, {"sc": 0.5})},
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

# ══ 구역에 따른 패턴 겹 (보스 정의 "layers"). 깊은 구역에서 페이즈 패턴 위에 덧붙는다 (수치는 초안)
# 겹은 페이즈의 큰 공격(주 박자) 사이 쉬는 박자에 쏜다. 주 박자: 페이즈마다 큰 공격의 간격(초)
const ELISE_BEAT := [2.0, 2.5, 2.0]

## 겹 박자: 페이즈 주 박자 iv 의 배수(4초 이상) 주기로, 주 박자 사이 한가운데에서 true. slot 1 은 slot 0 과 반 주기 엇갈린다
static func _lbeat(g, e, k: String, slot: int, mains: Array) -> bool:
	var iv: float = mains[mini(e.phase, mains.size() - 1)]
	var m: int = maxi(2, ceili(4.0 / iv))
	var t: float = e.pt - (iv * 0.6 + iv * 0.5 + float(m / 2) * iv * slot)
	if t < 0.0: return false
	var n := int(t / (iv * m))
	if n == e.cd.get(k, -1): return false
	e.cd[k] = n
	return true

## 시간 정지와 겹: 시간이 멈춘 동안(물결이 덮고 걷히는 사이 포함)과 다시 흐른 뒤 EL_LREST 초는 겹이 쉰다.
## 겹이 멈춘 시간 속에서 예고·되감기를 깔아 두면 풀리는 순간 바늘과 한꺼번에 몰리기 때문
const EL_LREST := 1.2   # 시간이 다시 흐른 뒤 겹이 더 쉬는 초 (바늘이 다 날아들고 숨 돌릴 틈)
static func _ts_rest(g, e) -> bool:
	return g.frozen or not g.tstop.is_empty() or e.v.get("lrest", 0.0) > 0.0

## 겹 전용 예약: 겹 시계(e.v.lclk)는 겹이 쉬는 동안(멈춘 시간 + 풀린 뒤 EL_LREST 초) 서 있다. 그래서 되감기·예고선 같은
## 겹의 다음 단계가 멈춘 시간 속에서 미리 일어나거나 풀리는 순간 바늘과 겹치지 않고, 쉼이 끝난 뒤 남은 만큼 이어진다
static func _llater(e, t: float, fn: Callable) -> void:
	if not e.v.has("_lq"): e.v["_lq"] = []
	e.v["_lq"].append([e.v.get("lclk", 0.0) + t, fn])

## 겹 쉼·시계를 돌리고 때가 된 겹 예약을 부른다. 겹 함수 둘이 같은 걸음에 부르므로 걸음마다 한 번만 간다
static func _lrun(g, e) -> void:
	if e.v.get("lstep", -1.0) == e.pt: return
	e.v.lstep = e.pt
	if g.frozen or not g.tstop.is_empty():
		e.v.lrest = EL_LREST
		return
	if e.v.get("lrest", 0.0) > 0.0:
		e.v.lrest -= g.dt
		return
	e.v.lclk = e.v.get("lclk", 0.0) + g.dt
	var q = e.v.get("_lq")
	if q == null: return
	for i in range(q.size() - 1, -1, -1):
		if e.v.lclk >= q[i][0]:
			var f: Callable = q[i][1]
			q.remove_at(i)
			f.call(g, e)

## 겹 1 · 되감기: 기체 위쪽에 작은 시계판이 돌고(0.6초 맺힘) 톱니 고리가 퍼지다 멈춘다. 깜빡인 뒤 시간이 되감겨
## 왔던 길로 돌아와 중심을 지나 반대편으로 빨라지며 빠져나간다 (지나갈 길은 퍼질 때 이미 보였다)
static func elise_l1(g, e) -> void:
	_lrun(g, e)
	var due: bool = _lbeat(g, e, "L1", 0, ELISE_BEAT)   # 쉬는 동안 지나간 박자는 버린다 (풀리자마자 밀린 박자가 한꺼번에 나오지 않게)
	if _ts_rest(g, e) or e.hp / e.mx < 0.12 or not due: return
	e.v.L1n = e.v.get("L1n", 0) + 1
	var side: float = 1.0 if e.v.L1n % 2 else -1.0
	var tp = g.target_for(e.x, e.y)
	var x: float = clamp(tp.x + side * 70.0, 40.0, g.W - 40.0)
	var y: float = clamp(tp.y - 140.0, 150.0, 260.0)
	var tag: String = "L1rw%d_%d" % [e.id, e.v.L1n]
	g.efx("efx-clockwork-rewind", x, y, {"sc": 1.0, "a": 0.95})
	var off: float = g.rng.randf() * TAU
	_llater(e, 0.6, func(g2, _e2):
		g2.efx("efx-gather-gold", x, y, {"sp": 2.0, "sc": 0.8})
		P.ring_at(g2, x, y, 10, 96.0, off, "rice:gold", {"ghost": 0.2, "acc": -1.9, "max": 0.0, "tag": tag}))
	_llater(e, 1.9, func(g2, _e2):
		g2.morph(tag, {"blink": 0.6})
		g2.efx("efx-clockwork-rewind", x, y, {"sc": 1.3, "a": 0.9, "flip": true}))
	_llater(e, 2.5, func(g2, _e2): g2.morph(tag, {"dang": PI, "sp": 22.0, "acc": 1.4, "max": 120.0}))

## 겹 2 · 시한 태엽: 기체 곁에 작은 시계가 째깍이고(1.5초), 마지막 0.8초에 네 갈래 예고선이 비친 뒤
## 종이 울리며 그 줄로 탄이 뻗는다. 십자(+)와 엇십자(×)가 번갈아
static func elise_l2(g, e) -> void:
	_lrun(g, e)
	var due: bool = _lbeat(g, e, "L2", 1, ELISE_BEAT)
	if _ts_rest(g, e) or e.hp / e.mx < 0.12 or not due: return
	e.v.L2n = e.v.get("L2n", 0) + 1
	var diag: bool = e.v.L2n % 2 == 0
	var tp = g.target_for(e.x, e.y)
	var x: float = clamp(tp.x + (g.rng.randf() - 0.5) * 90.0, 30.0, g.W - 30.0)
	var y: float = clamp(tp.y - 60.0 + (g.rng.randf() - 0.5) * 40.0, 150.0, g.H - 70.0)
	var a0: float = PI / 4.0 if diag else 0.0
	var tag: String = "L2mk%d_%d" % [e.id, e.v.L2n]
	g.efx("efx-clockwork-dial", x, y, {"sc": 0.6, "sp": 1.35 / 1.5, "a": 0.95})
	# 째깍이는 시계 자리 표시 (흐린 톱니, 맞지 않음). 겹 시계로 1.5초를 세므로 시간 정지·쉼 동안에는 터지지 않고 기다린다
	g.efx("efx-gather-" + g.efx_col("gear:gold"), x, y, {"sp": 0.4})
	g.shoot(x, y, P.DOWN, 0.0, "gear:gold", {"ghost": 999.0, "tag": tag})
	_llater(e, 0.7, func(g2, e2): _l2_fire(g2, e2, x, y, a0, tag))

## 시한 태엽 예고선(0.8초) → 터짐. 예고선이 뜬 사이 시간 정지로 쉬었다면(예고선이 이미 사라짐) 예고선을 다시 띄우고 0.8초 뒤 터진다
static func _l2_fire(g, e, x: float, y: float, a0: float, tag: String) -> void:
	for d in 4: P.warn_line(g, x, y, a0 + d * PI / 2.0, 0.8, 5.0, "ffc860", 260.0)
	var tw: float = g.time
	_llater(e, 0.8, func(g2, e2):
		if g2.time - tw > 0.85:
			_l2_fire(g2, e2, x, y, a0, tag)
			return
		g2.morph(tag, {"split": 0})   # 자리 표시 톱니를 거둔다 (split 0 = 새 탄 없이 지운다)
		g2.efx("efx-pop-" + g2.efx_col("gear:gold"), x, y)
		g2.efx("efx-clockwork-bell", x, y, {"sc": 0.9, "a": 0.95})
		for d in 4:
			for j in 3: g2.shoot(x, y, a0 + d * PI / 2.0, 62.0 + j * 24.0, "rice:orange", {"ghost": 0.1}))

# 시간 정지 (3페이즈). 수치는 임시값
const EL := {
	"ts_iv": 5.2,      # 시간을 멈추는 간격(초)
	"ts_hold": 1.9,    # 멈춰 있는 시간
	"ts_first": 0.25,  # 멈춘 뒤 첫 바늘까지
	"ts_gap": 0.5,     # 바늘 묶음 사이
	"ts_n": 3,         # 바늘 묶음 수
	"kn_n": 12,        # 묶음 하나의 바늘 수 (그중 둘은 비운다 = 빠져나갈 길)
	"kn_r": 66.0,      # 기체에서 떨어진 거리
	"kn_sp": 92.0,     # 시간이 흐를 때 날아드는 빠르기
}
# 심도 강화 (g.deep. 임시값). 강화 1: 꽂힌 바늘 가운데 every 개마다 하나(붉게 달아오른 것)는 late 초 늦게 날아온다.
# 강화 2: 시간이 다시 흐르고 gap 초 뒤(tell 초 전에 시계판이 먼저 돈다) 한 번 더 멈춘다. 바늘 묶음은 n1(첫째, hold1 초)과 n2(둘째, hold2 초)로 나눈다
const ELD := {"every": 3, "late": 0.45, "gap": 1.0, "tell": 0.7, "hold1": 1.5, "hold2": 1.0, "n1": 2, "n2": 1}

## 멈춘 시간 속의 엘리제: 기체 둘레에 바늘을 꽂는다. 바늘은 멈춰 있다가(흐릿, 맞지 않음) 시간이 흐르면 그때 기체가 있던 자리로 날아든다.
## 묶음마다 비는 곳이 돌아간다. 바늘이 꽂히는 자리에 금빛이 반짝인다(멈춘 시간에도 도는 이펙트)
static func _stopped(g, e) -> void:
	e.v.zk = e.v.get("zk", 0.0) - g.dt
	if e.v.zk > 0.0 or e.v.get("zn", 0) >= e.v.get("zmax", EL.ts_n): return
	var late: bool = g.deep(e) >= 1
	var nth := 0
	e.v.zk = EL.ts_gap
	e.v.zn = e.v.get("zn", 0) + 1
	g.boss_attack(e)
	var p = g.target_for(e.x, e.y)
	var n: int = EL.kn_n
	var gap: int = g.rng.randi() % n
	var off: float = g.rng.randf() * TAU
	for i in n:
		if i == gap or i == (gap + 1) % n: continue
		var a: float = off + float(i) / n * TAU
		var x: float = p.x + cos(a) * EL.kn_r
		var y: float = p.y + sin(a) * EL.kn_r
		if x < -6.0 or x > g.W + 6.0 or y < -6.0 or y > g.H + 6.0: continue
		nth += 1
		if late and nth % ELD.every == 0:   # 심도 강화 1: 늦게 오는 바늘 (elise_draw 가 붉게 달군다)
			g.shoot(x, y, a + PI, EL.kn_sp, "pin:gold", {"ghost": 0.12, "halt": 0.001, "hold": ELD.late, "tag": "ElT"})
			g.efx("efx-flash-red", x, y, {"sc": 0.7, "rot": a + PI, "live": true, "a": 1.0})
			continue
		g.shoot(x, y, a + PI, EL.kn_sp, "pin:gold", {"ghost": 0.12})
		g.efx("efx-flash-gold", x, y, {"sc": 0.6, "rot": a + PI, "live": true, "a": 0.9})

## 심도 강화 2: 시간이 다시 흐른 뒤 잠깐 사이를 두고 한 번 더 멈춘다 (짧고, 바늘도 적다). 멈추기 전에 시계판이 먼저 돈다
static func _stop_again(g, e) -> void:
	var z0: float = e.v.get("z2", 0.0)
	if z0 <= 0.0: return
	e.v.z2 = z0 - g.dt
	if z0 > ELD.tell and e.v.z2 <= ELD.tell:
		g.efx("efx-clockwork-dial", 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.35 / (ELD.tell + C.TSTOP.in + ELD.hold2), "sc": 1.6, "a": 1.0, "live": true})
		g.efx("efx-gather-gold", 0.0, 0.0, {"follow": e.id, "sp": 0.5 / ELD.tell, "sc": 1.6})
	if e.v.z2 <= 0.0:
		g.boss_attack(e)
		e.v.zn = 0; e.v.zk = EL.ts_first; e.v.zmax = ELD.n2
		g.time_stop(e, ELD.hold2)

## 엘리제가 직접 그리는 것 (양쪽): 늦게 날아올 바늘(심도 강화 1)을 붉게 달군다
static func elise_draw(c, g, _e) -> void:
	for b in g.bul:
		if b.dead or b.tag != "ElT": continue
		var d := Vector2.from_angle(b.ang)
		var q := Vector2(b.x, b.y)
		var wait: bool = b.halt > 0.0
		D.streak(c, q - d * 9.0, q + d * 8.0, Color("ff3a2a"), 1.0, 2.6)
		D.light(g, q, 11.0, Color("ff3a20"), 0.8 + (0.25 * sin(g.time * 12.0) if wait else 0.0))

# 두 번째 구역 보스: 에이스 파일럿 리베타 (game/content/worlds/rivetta.gd). 구역마다 엘리제와 둘 중 하나가 무작위로 나온다
var more_bosses := [RV.new().boss, preload("res://game/content/worlds/valerie.gd").new().boss]

var boss := {
	"id": "elise", "name": "엘리제", "title": "태엽 박사", "color": "ffb347", "music": "boss-elise",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 16.0, "score": 5000,
	"phase_names": ["태엽 감기", "증기 기관", "시간 정지"],
	# 구역 겹: 2구역 되감기, 3구역 + 시한 태엽
	"layers": [func(g, e): elise_l1(g, e), func(g, e): elise_l2(g, e)],
	"draw": func(c, g, e): elise_draw(c, g, e),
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
		# 3) 시간 정지: 엘리제가 정말로 시간을 멈춘다(run.time_stop). 세상이 잿빛으로 멈춘 사이 엘리제만 움직여
		#    기체 둘레에 바늘을 꽂아 두고(한 곳은 비어 있다), 시간이 다시 흐르면 바늘이 한꺼번에 날아든다.
		#    시간이 흐르는 동안은 시곗바늘 줄기 + 멈췄다 노리는 톱니 고리
		func(g, e):
			P.run_later(g, e)
			if finale(g, e): return
			if g.frozen:
				_stopped(g, e)
				return
			if not g.tstop.is_empty(): return   # 물결이 덮거나 걷히는 짧은 사이는 쉰다
			e.v.h = e.v.get("h", 0.0) + g.dt * 0.8
			if P.tick(g, e, "h", 0.11):   # 두 갈래 나선 간격 (0.09 → 0.11: 3구역 겹과 겹칠 때 최대 탄을 줄인다)
				g.shoot(e.x, e.y, e.v.h, 120.0, "rice:gold")
				g.shoot(e.x, e.y, -e.v.h * 0.5 + PI, 100.0, "rice:orange")
			if P.tick(g, e, "z", EL.ts_iv):
				g.boss_attack(e)
				e.v.zn = 0; e.v.zk = EL.ts_first
				var ho: float = EL.ts_hold
				if g.deep(e) >= 2:   # 심도 강화 2: 바늘을 두 번에 나눠 꽂는다
					ho = ELD.hold1
					e.v.zmax = ELD.n1
					e.v.z2 = ELD.gap
				g.efx("efx-clockwork-dial", 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.35 / (C.TSTOP.in + ho), "sc": 1.6, "a": 1.0, "live": true})
				g.time_stop(e, ho)
			elif e.v.get("z2", 0.0) > 0.0: _stop_again(g, e)
			elif P.tick(g, e, "t", EL.ts_iv * 0.5) and e.cd.get("z", 0.0) > 1.2:
				var tgt: int = g.target_for(e.x, e.y).idx
				_dial(g, e, 0.55, 0.8)
				# 멈췄다 노리는 톱니 고리 (18 → 14발: 3구역 겹이 붙을 때 최대 탄을 100 안팎으로)
				P.ring(g, e, 14, 110.0, g.rng.randf() * TAU, "gear:gold", {"halt": 0.55, "hold": 0.8, "halt_aim": true, "target": tgt}),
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
	if P.tick(g, e, "b", BR.bell[0]):
		g.boss_attack(e)
		P.charged_ring(g, e.x, e.y, 18, 62.0, g.rng.randf() * TAU, "note:pink", 0.5, {"no_fx": true})
		_bell(g, e, 1.2)
	_hand(g, e, BR.sp[0], BR.n[0])

static func bellringer_2(g, e) -> void:
	P.run_later(g, e)
	# 겹종: 빠르기가 다른 두 고리 + 바늘 두 개
	if P.tick(g, e, "b", BR.bell[1]):
		g.boss_attack(e)
		var off: float = g.rng.randf() * TAU
		P.charged_ring(g, e.x, e.y, 16, 54.0, off, "note:pink", 0.5, {"no_fx": true})
		P.charged_ring(g, e.x, e.y, 16, 78.0, off + PI / 16.0, "note:violet", 0.5, {"no_fx": true})
		_bell(g, e, 1.5)
	_hand(g, e, BR.sp[1], BR.n[1])

## 종소리: 맺힌 음표가 날아가는 순간(0.5초 뒤) 종이 울려 금빛 고리가 퍼진다 (이펙트만)
static func _bell(g, e, sc: float) -> void:
	P.later(g, e, 0.5, func(g2, e2): g2.efx("efx-clockwork-bell", 0.0, 0.0, {"follow": e2.id, "under": true, "sc": sc, "a": 0.9}))

## 시곗바늘: 천천히 도는 방향으로 짧은 간격의 탄줄 (n 개면 반대편에도)
## 바늘 각도는 페이즈 시간의 식이라, 시계판 그림(양쪽)이 탄줄과 똑같이 돈다
static func _hand(g, e, sp: float, n: int) -> void:
	if not P.tick(g, e, "h", 0.12): return
	var ha: float = P.DOWN + sp * e.pt
	for i in n: g.shoot(e.x + cos(ha + i * PI) * BR.hand, e.y + sin(ha + i * PI) * BR.hand, ha + i * PI, 96.0, "rice:gold")

# 종지기 시계판 그림 (보기용): 판 반지름, 바늘 길이(탄줄이 바늘 끝에서 나온다), 페이즈별 바늘 빠르기·수, 종 주기 (임시값)
const BR := {"face": 30.0, "hand": 34.0, "sp": [0.45, 0.55], "n": [1, 2], "bell": [2.0, 2.4]}

## 종지기 소녀가 직접 그리는 것 (양쪽): 몸 뒤 시계판과 도는 바늘(탄줄이 바늘 끝에서 흘러나온다), 머리 위에서 흔들리다 울리는 종
static func bell_draw(c, g, e) -> void:
	if e.state != "fight" or e.dead: return
	var tm: float = e.pt if g.auth else e.st
	var ph: int = mini(e.phase, 1)
	var q := Vector2(e.x, e.y)
	var gold := Color("f0c060")
	# 시계판: 금빛 테와 열두 눈금 (bell-dial)
	# (보스 그림 위에 그려지므로 판은 속을 칠하지 않고 테만)
	D.fx_frame(c, g.A.fx["bell-dial"], 0, q.x, q.y, BR.face / 30.0, Color(1, 1, 1, 0.8))
	# 바늘: 탄줄 방향과 같다 (둘이면 반대편에도)
	var ha: float = P.DOWN + BR.sp[ph] * tm
	for i in BR.n[ph]:
		var d2 := Vector2(cos(ha + i * PI), sin(ha + i * PI))
		D.streak(c, q, q + d2 * BR.hand, gold, 1.0, 2.0)
		D.light(g, q + d2 * BR.hand, 7.0, gold, 0.8)
		c.draw_circle(q + d2 * BR.hand, 2.0, Color(1, 0.95, 0.7, 0.9), true, -1.0, true)
	# 짧은 시침은 천천히
	D.streak(c, q, q + Vector2(cos(ha * 0.083 - PI / 2.0), sin(ha * 0.083 - PI / 2.0)) * 16.0, gold, 0.7, 2.5)
	c.draw_circle(q, 2.5, Color(1, 0.95, 0.75))
	# 종: 울리기 0.5초 전부터 크게 흔들리고(음표가 맺히는 동안), 울리는 순간 번쩍
	var iv: float = BR.bell[ph]
	var k: float = fposmod(tm - iv * 0.6, iv)
	var sw: float = sin(tm * 9.0) * (0.55 if k < 0.5 else 0.12)
	var bp := q + Vector2(0, -36.0)
	var flash: float = clampf(1.0 - absf(k - 0.5) / 0.12, 0.0, 1.0)
	_bell_shape(c, g, bp, sw, flash)
	if flash > 0.0: D.ring(c, bp + Vector2(0, 4), 8.0 + (1.0 - flash) * 10.0, gold, flash)

## 작은 종 하나 (bell-gold): 위 고리에 매달려 sw 라디안 흔들린다. fl 은 울리는 순간의 번쩍임
static func _bell_shape(c, g, p: Vector2, sw: float, fl: float) -> void:
	D.fx_rot(c, g.A.fx["bell-gold"], 0, sw, p.x, p.y, Color(1.0 + fl, 1.0 + fl, 1.0 + fl * 0.8), 0.8)
	D.light(g, p + Vector2(0, 6), 12.0 + 10.0 * fl, Color(1.0, 0.8, 0.35), 0.3 + 0.6 * fl)

# 톱니 기관사: 깜빡이는 궤도를 따라 톱니가 굴러오고, 던진 렌치가 되돌아온다
static func gearwright_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "t", 2.4): _track(g, e)
	if P.tick(g, e, "w", 2.0):
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		# 렌치는 멈칫한 뒤 왔던 길로 되돌아온다. 던질 때와 되돌아설 때 쇳불티
		g.efx("efx-clockwork-sparks", e.x + cos(a) * 10.0, e.y + sin(a) * 10.0, {"rot": a})
		g.shoot(e.x, e.y, a, 150.0, "big:orange", {"acc": -1.8, "max": 20.0, "fuse": 1.1, "tag": "wrench", "on_fuse": func(g2, b):
			g2.efx("efx-clockwork-sparks", b.x, b.y, {"rot": a + PI, "sc": 0.9})
			g2.shoot(b.x, b.y, a + PI, 40.0, "big:orange", {"acc": 2.0, "max": 160.0, "tag": "wrench"})})
	# 작은 톱니가 느리게 흩어진다 (빈 화면을 채우는 바탕 탄)
	if P.tick(g, e, "g", 1.3): P.ring(g, e, 9, 58.0, e.t * 0.7, "gear:orange", {"av": 0.3})

# 톱니 기관사 2페이즈 (임시값): 맞물린 톱니 고리(한 겹 탄 수, 맺힘, 빠르기, 휘는 정도), 궤도 간격, 두 줄 궤도의 위아래 간격
const GW := {"mesh_n": 10, "mesh_t": 0.45, "mesh_sp": 62.0, "mesh_av": 0.9, "mesh_iv": 1.9, "trk_iv": 3.0, "trk_dy": 34.0}

static func gearwright_2(g, e) -> void:
	P.run_later(g, e)
	# 궤도: 한 줄 ↔ 위아래 두 줄(반대 방향에서 동시에)을 번갈아
	if P.tick(g, e, "t", GW.trk_iv):
		e.v.tk = e.v.get("tk", 0) + 1
		if e.v.tk % 2: _track(g, e)
		else: _track2(g, e)
	# 맞물린 톱니: 두 겹 톱니 고리가 보스 둘레에 맺혔다가(mesh_t) 서로 반대로 휘어 돌며 퍼진다.
	# 두 겹은 반 칸 엇갈려 있어 퍼지는 동안 이가 맞물렸다 벌어진다 (벌어진 사이가 빈틈)
	if P.tick(g, e, "r", GW.mesh_iv):
		g.boss_attack(e)
		var off: float = e.t
		g.efx("efx-clockwork-gear", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.6, "a": 0.8})
		P.charged_ring(g, e.x, e.y, GW.mesh_n, GW.mesh_sp, off, "gear:gold", GW.mesh_t, {"av": GW.mesh_av})
		P.charged_ring(g, e.x, e.y, GW.mesh_n, GW.mesh_sp, off + PI / GW.mesh_n, "gear:orange", GW.mesh_t, {"av": -GW.mesh_av, "no_fx": true})

## 톱니 기관사가 직접 그리는 것 (양쪽): 던진 렌치(탄 "wrench")가 빙글빙글 돌며 날아간다
static func gear_draw(c, g, _e) -> void:
	for b in g.bul:
		if b.dead or b.tag != "wrench": continue
		var a: float = b.t * 14.0
		var d := Vector2(cos(a), sin(a))
		var n := Vector2(-d.y, d.x)
		var q := Vector2(b.x, b.y)
		var steel := Color(0.85, 0.8, 0.72)
		c.draw_line(q - d * 14.0, q + d * 14.0, Color(0.2, 0.14, 0.1, 0.9), 4.5)
		c.draw_line(q - d * 14.0, q + d * 14.0, steel, 2.5)
		# 양 끝의 벌어진 턱
		for sd in [-1.0, 1.0]:
			var tip: Vector2 = q + d * 14.0 * sd
			c.draw_line(tip, tip + (d * sd * 4.0 + n * 4.0), Color(0.2, 0.14, 0.1, 0.9), 4.0)
			c.draw_line(tip, tip + (d * sd * 4.0 - n * 4.0), Color(0.2, 0.14, 0.1, 0.9), 4.0)
			c.draw_line(tip, tip + (d * sd * 4.0 + n * 4.0), steel, 2.0)
			c.draw_line(tip, tip + (d * sd * 4.0 - n * 4.0), steel, 2.0)
		# 도는 자취
		D.ring(c, q, 15.0, Color("ffb060"), 0.35, a - 1.2, a, 1.0)
		D.ring(c, q, 15.0, Color("ffb060"), 0.35, a + PI - 1.2, a + PI, 1.0)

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

## 두 줄 궤도: 기체 위아래(trk_dy)로 가로 예고선 두 줄 → 위 줄은 한쪽 끝에서, 아래 줄은 반대쪽 끝에서 톱니가 동시에 굴러온다.
## 두 줄 사이에 머물면 맞지 않는다 (사이 폭 약 2·trk_dy - 톱니 크기)
static func _track2(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var yc: float = clamp(tp.y + (g.rng.randf() - 0.5) * 30.0, 150.0 + GW.trk_dy, g.H - 20.0 - GW.trk_dy)
	var left: bool = g.rng.randf() < 0.5
	for k in 2:
		var fl: bool = left if k == 0 else not left
		var y: float = yc + (-GW.trk_dy if k == 0 else GW.trk_dy)
		var x: float = -8.0 if fl else g.W + 8.0
		var a: float = 0.0 if fl else PI
		P.warn_line(g, x, y, a, 0.9, 12.0, "d08040", 300.0)
		P.later(g, e, 0.9, func(g2, _e2):
			var ex: float = 4.0 if fl else g2.W - 4.0
			g2.efx("efx-clockwork-sparks", ex, y, {"rot": a, "sc": 1.2})
			g2.efx("efx-clockwork-steam", ex, y, {"sc": 0.8, "a": 0.6})
			for j in 4: g2.shoot(x, y, a, 70.0 + j * 18.0, "gear:orange"))

# ── 중간보스 겹 (3구역에서만)
const BELL_BEAT := [2.0, 2.4]
const GEAR_BEAT := [2.4, 3.0]

## 종지기 소녀 겹 · 메아리 종: 위쪽 두 모서리의 종이 번갈아 흔들리고(맺힘 0.6초) 울리면 모서리에서 느린 음표 고리
static func bellringer_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, BELL_BEAT): return
	e.v.L1n = e.v.get("L1n", 0) + 1
	var x: float = 18.0 if e.v.L1n % 2 else g.W - 18.0
	var y := 120.0
	P.charged_ring(g, x, y, 16, 48.0, g.rng.randf() * TAU, "note:violet", 0.6, {"acc": 0.4, "max": 70.0})
	P.later(g, e, 0.6, func(g2, _e2): g2.efx("efx-clockwork-bell", x, y, {"sc": 1.1, "a": 0.9}))

## 톱니 기관사 겹 · 튕기는 용수철: 양옆 아래로 꺾여 벽에 두 번 튕길 길이 예고선으로 먼저 보이고(0.9초) 큰 톱니가 그 길을 달린다
static func gearwright_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, GEAR_BEAT): return
	g.efx("efx-clockwork-gear", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.2, "a": 0.8})
	for sd in [-1.0, 1.0]:
		var a: float = P.DOWN + sd * 0.8
		_bounce_warn(g, e.x, e.y, a, 2, 0.9, "d08040")
		P.charged(g, e.x, e.y, a, 104.0, "gear:gold", 0.9, {"bounce": 2})

## 벽에 튕기는 탄의 길(벽 n 번)을 예고선 마디로 보인다 (run.gd 의 튕김: x 4 와 W-4 에서 꺾인다)
static func _bounce_warn(g, x: float, y: float, a: float, n: int, t: float, col: String) -> void:
	var px := x
	var py := y
	var ang := a
	for i in n + 1:
		var dx: float = cos(ang)
		var dy: float = sin(ang)
		var len := 600.0
		if dx > 0.001: len = (g.W - 4.0 - px) / dx
		elif dx < -0.001: len = (4.0 - px) / dx
		P.warn_line(g, px, py, ang, t, 6.0, col, len)
		px += dx * len
		py += dy * len
		if py > g.H + 10.0: return
		ang = PI - ang

var midbosses := [
	{"id": "bellringer", "name": "종지기 소녀", "title": "시계탑의 종지기", "color": "f0c060",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["종소리", "겹종"],
		"phases": [func(g, e): bellringer_1(g, e), func(g, e): bellringer_2(g, e)],
		"draw": func(c, g, e): bell_draw(c, g, e),
		"layers": [func(g, e): bellringer_l1(g, e)]},
	{"id": "gearwright", "name": "톱니 기관사", "title": "태엽 공방의 기관사", "color": "d88a40",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["톱니 궤도", "회전 톱니"],
		"phases": [func(g, e): gearwright_1(g, e), func(g, e): gearwright_2(g, e)],
		"draw": func(c, g, e): gear_draw(c, g, e),
		"layers": [func(g, e): gearwright_l1(g, e)]},
]
