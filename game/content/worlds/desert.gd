# 태양의 사막: 모래 폭풍 속 황금 신전. 보스는 우제트의 대신관 네페르 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const MT = preload("res://game/content/worlds/maite.gd")   # 두 번째 구역 보스 스핑크스 판관 마이트 (네페르와 번갈아)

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

# ══ 구역에 따른 패턴 겹 (보스 정의 "layers"). 깊은 구역에서 페이즈 패턴 위에 덧붙는다 (수치는 초안)
# 겹은 페이즈의 큰 공격(주 박자) 사이 쉬는 박자에 쏜다. 주 박자: 페이즈마다 큰 공격의 간격(초)
const NEFER_BEAT := [2.4, 1.7, 2.2]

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

## 벽에 튕기는 탄의 길(벽 n 번)을 마디로 나눠 돌려준다: [[x, y, 각도, 길이], …] (run.gd 의 튕김: x 4 와 W-4 에서 꺾인다)
static func _bounce_path(g, x: float, y: float, a: float, n: int) -> Array:
	var out := []
	var px := x
	var py := y
	var ang := a
	for i in n + 1:
		var dx: float = cos(ang)
		var len := 700.0
		if dx > 0.001: len = (g.W - 4.0 - px) / dx
		elif dx < -0.001: len = (4.0 - px) / dx
		out.append([px, py, ang, len])
		px += dx * len
		py += sin(ang) * len
		if py > g.H + 10.0: break
		ang = PI - ang
	return out

## 겹 1 · 케프리의 태양 공: 위 모서리에서 쇠똥구리 신의 황금 공이 벽에 두 번 튕기며 비스듬히 굴러 내려온다.
## 굴러갈 길 전체가 먼저 비치고(1초), 지나간 자리에 모래알이 떨어져 천천히 흩어진다. 좌우 번갈아
static func nefer_l1(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12 or not _lbeat(g, e, "L1", 0, NEFER_BEAT): return
	e.v.L1n = e.v.get("L1n", 0) + 1
	var left: bool = e.v.L1n % 2 == 1
	var x0: float = 10.0 if left else g.W - 10.0
	var y0 := 120.0
	var a: float = P.DOWN - 0.95 if left else P.DOWN + 0.95
	var path := _bounce_path(g, x0, y0, a, 2)
	for sg in path: P.warn_line(g, sg[0], sg[1], sg[2], 1.0, 7.0, "e8b860", sg[3])
	g.efx("efx-desert-sun", x0, y0, {"sp": 0.82 / 1.0, "sc": 0.6, "a": 0.9})
	var sp := 112.0
	P.later(g, e, 1.0, func(g2, _e2):
		g2.efx("efx-desert-dust", x0, y0, {"sc": 1.0, "a": 0.8})
		g2.shoot(x0, y0, a, sp, "big:gold", {"bounce": 2}))
	# 지나간 자리의 모래: 길을 따라 0.3초마다 (공 뒤 12px). 튕긴 자리에서는 모래 먼지
	var d := 0.0
	var tt := 0.0
	for sg in path:
		var dd := 0.0
		while dd < sg[3]:
			var px: float = sg[0] + cos(sg[2]) * dd
			var py: float = sg[1] + sin(sg[2]) * dd
			if py > g.H: break
			if d > 30.0:
				P.later(g, e, 1.0 + (d + 12.0) / sp, func(g2, _e2):
					g2.shoot(px, py, P.DOWN + (g2.rng.randf() - 0.5) * 1.2, 22.0, "grain:gold", {"ghost": 0.25, "acc": 0.5, "max": 46.0}))
			dd += sp * 0.3
			d += sp * 0.3
		var ex: float = sg[0] + cos(sg[2]) * sg[3]
		var ey: float = sg[1] + sin(sg[2]) * sg[3]
		tt += sg[3] / sp
		if ey < g.H - 10.0:
			P.later(g, e, 1.0 + tt, func(g2, _e2): g2.efx("efx-desert-dust", ex, ey, {"sc": 0.9, "a": 0.8}))

## 겹 2 · 태양의 배: 하늘 위를 작은 태양이 한쪽 끝에서 다른 쪽 끝으로 건너가며, 0.3초마다 자기 아래로 세로 햇살을 내린다.
## 햇살마다 0.9초 예고, 줄 간격은 지난번과 반 칸 엇갈린다 (가만히 서 있으면 다음 행진에 맞는다)
static func nefer_l2(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12 or not _lbeat(g, e, "L2", 1, NEFER_BEAT): return
	e.v.L2n = e.v.get("L2n", 0) + 1
	var left: bool = e.v.L2n % 2 == 1
	var n := 6
	var gap: float = (g.W - 40.0) / (n - 1)
	var shift: float = gap * 0.5 if (e.v.L2n / 2) % 2 == 1 else 0.0
	for i in n:
		var x: float = 20.0 + shift + gap * (i if left else n - 1 - i)
		if x > g.W - 8.0: continue
		P.later(g, e, i * 0.3, func(g2, _e2):
			g2.efx("efx-desert-sun", x, 8.0, {"sp": 0.82 / 0.9, "sc": 0.55, "a": 0.9})
			g2.beam(x, -4.0, P.DOWN, {"warn": 0.9, "life": 0.3, "width": 12.0, "color": "ffe08a"}))

# 모래 폭풍(2페이즈): 바람 세기(초당 밀리는 거리), 방향이 바뀌는 주기(초), 바뀌기 전 예고(초) (임시값)
const NF := {"wind": 42.0, "flip": 4.0, "turn_warn": 0.8}

## 네페르가 직접 그리는 것 (양쪽): 모래 폭풍 페이즈에 지금 바람 방향으로 쓸려 가는 모래 줄기.
## 바람이 바뀌기 직전(turn_warn)에는 줄기가 느려지며 소용돌이로 말려, 곧 방향이 바뀐다는 것을 보인다
static func nefer_draw(c, g, e) -> void:
	if e.state == "fight" and not e.dead:
		var dp: int = g.deep(e)
		if dp >= 1 and e.phase == 0: draw_eye(c, g, e)
		if dp >= 2 and e.phase == 2: draw_corona(c, g, e)
	if e.state != "fight" or e.dead or e.phase != 1: return
	var tm: float = e.pt if g.auth else e.st
	var dir: float = 1.0 if int(tm / NF.flip) % 2 == 0 else -1.0
	var left: float = NF.flip - fmod(tm, NF.flip)
	var turn: float = clampf(1.0 - left / NF.turn_warn, 0.0, 1.0)
	var sand := Color("ffd890")
	for i in 36:
		var sp: float = 150.0 + float(i * 37 % 80)
		var y: float = fposmod(i * 113.0 + sin(tm * 1.1 + i) * 10.0, g.H)
		var x: float = fposmod(i * 61.0 + dir * tm * sp * (1.0 - 0.7 * turn), g.W + 40.0) - 20.0
		var ln: float = (6.0 + float(i % 4) * 3.0) * (1.0 - 0.6 * turn)
		var p0 := Vector2(x, y)
		D.streak(c, p0 - Vector2(dir * ln, -ln * 0.1), p0, sand, (0.35 + float(i % 3) * 0.15) * (1.0 - 0.5 * turn), 1.0)
	if turn > 0.0:
		# 소용돌이: 화면 몇 곳에서 모래가 말린다
		for j in 3:
			var q := Vector2(g.W * (0.2 + 0.3 * j), 150.0 + 90.0 * j)
			var a0: float = tm * 8.0 * -dir + j
			D.ring(c, q, 10.0 + 6.0 * turn, sand, 0.6 * turn, a0, a0 + 2.4, 1.2)
			D.ring(c, q, 5.0 + 3.0 * turn, sand, 0.5 * turn, a0 + PI, a0 + PI + 2.0, 1.0)

# 3페이즈 '일식' 수치: 코로나(수·반지름·맺힘 초·멈춤 초·퍼지는 빠르기·휘기), 두 갈래 나선(간격·각도 걸음·빠르기)
# 바닥(태양 강림)은 여섯 갈래 광선이라 광선 수로 더 세다
const NE3 := {"co_n": 14, "co_r": 60.0, "co_ghost": 0.9, "co_hold": 1.2, "co_sp": 58.0, "co_av": 0.3,
	"sp_iv": 0.16, "sp_step": 0.37, "sp_v": 92.0}

# 심도 강화 (g.deep. 임시값). 강화 1(태양의 눈): 광선 셋이 gap 초 간격으로 차례로 돌며 나간 뒤, 눈이 감겼다(shut 초부터) 뜨며(open 초)
# 앞 광선들의 사이로 반대로 돌며 셋이 더 나간다. 두 바퀴가 한 묶음이라 주기 iv 를 두 배로 늦춘다.
# 강화 2(일식): 코로나 모래알이 맺힌 채 turn_t 초 동안 slots 칸을 돌고 나서 퍼진다 (맺힌 동안 돌 길이 보인다)
const NED := {"iv": 4.8, "first": 1.3, "gap": 0.22, "warn": 0.85, "shut": 1.35, "open": 2.0,
	"slots": 1.5, "turn_t": 0.7, "eye_y": -34.0}

## 심도 강화 1: 한쪽으로 돌고, 눈을 감았다 뜨며 반대로 돈다
static func eye_rays(g, e) -> void:
	e.v.ek = e.v.get("ek", 0) + 1
	var s: float = 1.0 if e.v.ek % 2 else -1.0
	var a: float = P.aim(g, e)
	for k in 2:
		var t0: float = 0.0 if k == 0 else NED.open
		P.later(g, e, t0, func(g2, e2):
			g2.boss_attack(e2)
			sun(g2, e2, NED.warn))
		for i in 3:
			var aa: float = a + s * (i - 1) * 0.55 if k == 0 else a + s * ((1 - i) * 0.55 + 0.275)
			P.later(g, e, t0 + i * NED.gap, func(g2, e2):
				g2.beam(e2.x, e2.y, aa, {"warn": NED.warn, "life": 0.45, "width": 9.0, "color": "ffd24a"}))

## 태양의 눈 (양쪽, 심도 강화 1): 네페르 머리 위의 호루스의 눈. 광선이 도는 쪽으로 눈동자가 쏠리고, 두 바퀴 사이에 감겼다 뜬다
static func draw_eye(c, g, e) -> void:
	var tm: float = e.pt if g.auth else e.st
	if tm < NED.first - 0.3: return
	var t: float = fposmod(tm - NED.first, NED.iv)
	var nk: int = int(floor((tm - NED.first) / NED.iv)) + 1
	var s: float = -1.0 if nk % 2 else 1.0     # 각도가 커지면 화면에서는 왼쪽으로 돈다
	# 눈 뜬 정도: 평소 1, 감기(shut) 0, 다시 뜨기(open), 쉬는 동안은 반쯤
	var o: float = 1.0 - smoothstep(NED.shut, NED.shut + 0.2, t) + smoothstep(NED.open - 0.15, NED.open + 0.15, t)
	o *= 1.0 - 0.65 * smoothstep(3.7, 4.0, t) * (1.0 - smoothstep(4.5, 4.8, t))
	var look: float = s * lerpf(-1.0, 1.0, clampf(t / 1.2, 0.0, 1.0)) if t < NED.shut + 0.2 else -s * lerpf(-1.0, 1.0, clampf((t - NED.open) / 1.2, 0.0, 1.0))
	var q := Vector2(e.x, maxf(e.y + NED.eye_y, 51.0))   # 체력 막대에 가리지 않게
	var gold := Color("ffd24a")
	var hw := 15.0
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	for i in 13:
		var u: float = i / 12.0 * 2.0 - 1.0
		var h: float = (1.0 - u * u)
		up.append(q + Vector2(u * hw, -8.0 * h * o + 1.5 * h * (1.0 - o)))
		dn.append(q + Vector2(u * hw, 6.5 * h * o + 2.0 * h * (1.0 - o)))
	if o > 0.25:
		var back := dn.duplicate()
		back.reverse()
		back.remove_at(12)
		back.remove_at(0)
		c.draw_colored_polygon(up + back, Color(0.16, 0.07, 0.02, 0.85))
		var iq: Vector2 = q + Vector2(look * 6.0, -0.5)
		c.draw_circle(iq, 4.6 * minf(1.0, o), Color("ff8a2a"), true, -1.0, true)
		c.draw_circle(iq, 2.2 * minf(1.0, o), Color("fff6d0"), true, -1.0, true)
	c.draw_polyline(up, Color(0.3, 0.14, 0.02, 0.9), 3.6, true)
	c.draw_polyline(dn, Color(0.3, 0.14, 0.02, 0.9), 3.0, true)
	c.draw_polyline(up, gold, 2.0, true)
	c.draw_polyline(dn, gold, 1.4, true)
	# 눈꼬리와 눈물 선
	D.streak(c, q + Vector2(hw + 7.0, -2.0), q + Vector2(hw - 1.0, 0.0), gold, 0.9, 1.4)
	D.streak(c, q + Vector2(-5.0, 15.0), q + Vector2(-2.0, 6.5 * o + 2.0), gold, 0.9, 1.4)
	D.light(g, q, 20.0, Color("ff9a3c"), 0.25 + 0.45 * o)
	# 다시 뜨는 순간: 빛 고리
	var f: float = clampf((t - NED.open + 0.1) / 0.45, 0.0, 1.0)
	if f > 0.0 and f < 1.0: D.ring(c, q, 12.0 + 20.0 * f, Color("fff0b0"), 1.0 - f)

## 심도 강화 2: 맺힌 코로나가 도는 쪽으로 slots 칸을 돌고 나서 퍼진다. s 는 도는 쪽
static func corona_turn(g, e, off: float, s: float) -> void:
	e.v.ck = e.v.get("ck", 0) + 1
	var tag := "NcR" if s > 0.0 else "NcL"
	var arc: float = NED.slots * TAU / NE3.co_n
	for i in NE3.co_n:
		var a: float = off + float(i) / NE3.co_n * TAU
		g.shoot(e.x + cos(a) * NE3.co_r, e.y + sin(a) * NE3.co_r, a + s * PI / 2.0, NE3.co_sp, "grain:gold",
			{"halt": 0.001, "hold": 99.0, "ghost": NE3.co_ghost, "tag": tag})
	var w: float = arc / NED.turn_t
	P.later(g, e, NE3.co_hold, func(g2, _e2):
		g2.morph(tag, {"sp": w * NE3.co_r, "av": s * w * 1.18, "ntag": tag + "t"}))   # 휘기는 저절로 줄어들어 조금 크게 준다
	P.later(g, e, NE3.co_hold + NED.turn_t, func(g2, _e2):
		g2.morph(tag + "t", {"dang": -s * PI / 2.0, "sp": NE3.co_sp, "av": NE3.co_av * s * 0.6, "ntag": ""}))

## 코로나가 돌 길 (양쪽): 맺힌 모래알마다 도는 쪽으로 호가 자라고, 끝에 도착할 자리 점
static func draw_corona(c, g, e) -> void:
	var arc: float = NED.slots * TAU / NE3.co_n
	for b in g.bul:
		if b.dead or b.halt <= 0.0 or not (b.tag == "NcR" or b.tag == "NcL"): continue
		var s: float = 1.0 if b.tag == "NcR" else -1.0
		var k: float = clampf((b.t - 0.25) / 0.6, 0.0, 1.0)
		if k <= 0.0: continue
		var a0: float = b.ang - s * PI / 2.0
		var ctr: Vector2 = Vector2(b.x, b.y) - Vector2.from_angle(a0) * NE3.co_r
		var a1: float = a0 + s * arc * k
		var as0: float = a1 - s * minf(arc * k, 0.62 * TAU / NE3.co_n)   # 호가 한 칸을 넘지 않게 해 도는 쪽이 보인다
		D.ring(c, ctr, NE3.co_r, Color("ffb860"), 0.6, minf(as0, a1), maxf(as0, a1), 1.4)
		var q: Vector2 = ctr + Vector2.from_angle(a1) * NE3.co_r
		var tan := Vector2.from_angle(a1 + s * PI / 2.0)
		D.streak(c, q - tan * 6.0, q, Color("fff0c0"), 0.9 * k, 2.0)

var boss := {
	"id": "nefer", "name": "네페르", "title": "우제트의 대신관", "color": "ffd24a", "music": "boss-nefer",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 16.0, "score": 5000,
	"phase_names": ["태양의 눈", "모래 폭풍", "일식"],
	"draw": func(c, g, e): nefer_draw(c, g, e),
	# 구역 겹: 2구역 케프리의 태양 공, 3구역 + 태양의 배
	"layers": [func(g, e): nefer_l1(g, e), func(g, e): nefer_l2(g, e)],
	"sand": [1],     # 이 페이즈에서는 모래 폭풍이 분다 (탄이 바람에 밀린다)
	"dark": [2],     # 일식: 이 페이즈에서는 화면이 어두워진다 (사용자 확정)
	"dark_light": "boss",   # 일식의 빛은 네페르만 비춘다 (사용자 확정)
	"phases": [
		# 1) 태양 원반에서 갈래 광선 + 금빛 고리
		func(g, e):
			if g.deep(e) >= 1:   # 심도 강화 1: 광선이 차례로 돌고, 눈을 감았다 뜨며 반대로 돈다
				P.run_later(g, e)
				if not e.cd.has("ey"): e.cd["ey"] = NED.first
				if P.tick(g, e, "ey", NED.iv): eye_rays(g, e)
			elif P.tick(g, e, "l", 2.4):
				g.boss_attack(e)
				var a: float = P.aim(g, e)
				sun(g, e, 0.85)
				for i in 3: g.beam(e.x, e.y, a + (i - 1) * 0.55, {"warn": 0.85, "life": 0.45, "width": 9.0, "color": "ffd24a"})
			if P.tick(g, e, "r", 0.9): P.ring(g, e, 14, 76.0, e.t, "orb:gold"),
		# 2) 모래 폭풍: 바람에 밀리는 모래알이 쏟아지고, 스카라베가 갈라진다. 바람은 4초마다 방향을 바꾼다
		func(g, e):
			var wind: float = NF.wind if int(e.pt / NF.flip) % 2 == 0 else -NF.wind
			if P.tick(g, e, "s", 0.11): g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN, 80.0 + g.rng.randf() * 30.0, "grain:gold", {"wx": wind})
			if P.tick(g, e, "c", 1.7):
				g.boss_attack(e)
				for i in 3: scarab(g, e, P.aim(g, e) + (i - 1) * 0.45, 110.0),
		# 3) 일식: 화면이 어두워지고(dark), 가운데 선 무녀를 축으로 네 갈래 광선이 돌아간다. 광선마다 둘레에 모래알 코로나가
		#    맺혔다 퍼지고, 금·주황 두 갈래 모래 나선이 서로 반대로 돈다. 스카라베
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			e.v.pos = Vector2(g.W / 2, 96.0)
			if P.tick(g, e, "l", 2.2):
				g.boss_attack(e)
				e.v.r = e.v.get("r", 0.3) + 0.42
				sun(g, e, 1.0, "efx-desert-eclipse", 1.5)
				for i in 4: g.beam(e.x, e.y, e.v.r + i * PI / 2, {"warn": 1.0, "life": 0.5, "width": 10.0, "color": "ff9a3c"})
				# 코로나: 광선 예고 동안 둘레에 흐리게 맺혀(ghost) 멈춰 있다가, 광선이 나간 뒤 살짝 돌며 바깥으로 퍼진다
				e.v.cs = -e.v.get("cs", 1.0)
				var off: float = g.rng.randf() * TAU
				var turn: bool = g.deep(e) >= 2
				if turn: corona_turn(g, e, off, e.v.cs)
				for i in (0 if turn else int(NE3.co_n)):
					var a: float = off + float(i) / NE3.co_n * TAU
					g.shoot(e.x + cos(a) * NE3.co_r, e.y + sin(a) * NE3.co_r, a, NE3.co_sp, "grain:gold",
						{"halt": 0.001, "hold": NE3.co_hold, "ghost": NE3.co_ghost, "av": NE3.co_av * e.v.cs})
			if P.tick(g, e, "s", NE3.sp_iv):
				e.v.a = e.v.get("a", 0.0) + NE3.sp_step
				g.shoot(e.x, e.y, e.v.a, NE3.sp_v, "grain:gold")
				g.shoot(e.x, e.y, -e.v.a + PI, NE3.sp_v, "grain:orange")
			if P.tick(g, e, "c", 2.9): scarab(g, e, P.aim(g, e), 120.0),
	],
}

var more_bosses := [MT.new().boss]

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
			# 웅덩이 그림을 실어 두는 탄 (그림만. 판정 없음)
			g2.shoot(mx, my, P.DOWN, 0.0, "potion:green", {"ghost": 99.0, "tag": "pool", "fuse": SS.pool_t, "nopop": true})
			for i in 6:
				var a: float = float(i) / 6.0 * TAU
				g2.shoot(mx + cos(a) * 10.0, my + sin(a) * 10.0, a, SS.pool_sp, "potion:green", {"ghost": 0.15, "fuse": SS.pool_t}), false)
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

# 모래 정령 소녀: 모래 흐름(예고선)을 따라 회오리가 가로지르며 느린 모래알을 남긴다.
# 2페이즈 모래폭풍 (사용자: 쌍둥이 회오리가 과해 베드르폴니르 돌풍을 응용해 바꿈): 예고 뒤 화면 전체에 옆바람이 불어
# 기체를 옆으로 밀고, 바람을 타는 모래알("sw")이 그쪽으로 흐른다. 바람이 불어오는 가장자리에서 모래알이 실려 온다. 수치는 임시값
const SST := {
	"o_iv": 1.6,   # 1페이즈 도는 모래 구슬 간격 (1.2 → 1.6)
	"st_iv": 7.0, "st_first": 1.0, "st_warn": 1.2, "st_life": 3.0, "st_push": 28.0, "st_wx": 34.0,   # 모래폭풍 (돌풍 38·40 보다 약하게)
	"sf_iv": 0.3, "sf_sp": 96.0,   # 폭풍 동안 실려 오는 모래알
	"w_iv": 3.2,   # 폭풍 사이 회오리 (폭풍 예고·부는 동안은 쉰다)
	"f_iv": 2.0, "f_n": 5, "f_sp": 84.0,   # 조준 모래 부채 (1.4 → 2.0, 바람을 탄다)
}
const SAND_WIND := "b08a5a"   # 모래폭풍의 탁한 황토 (탄의 금빛 모래알과 헷갈리지 않게 반투명 줄무늬로만 그린다)
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

static func sandspirit_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "w", 2.8): _whirl(g, e)
	# 도는 모래 구슬
	if P.tick(g, e, "o", SST.o_iv):
		e.v.k = e.v.get("k", 0) + 1
		P.ring(g, e, 8, 56.0, e.t, "grain:gold", {"av": 1.2 if e.v.k % 2 else -1.2})

static func sandspirit_2(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("st"): e.cd["st"] = SST.st_first
	if P.tick(g, e, "st", SST.st_iv): _storm(g, e)
	var t0: float = e.v.get("st_at", -99.0)
	var storm: bool = e.t > t0 - 0.3 and e.t < t0 + SST.st_warn + SST.st_life
	var blowing: bool = e.t >= t0 + SST.st_warn and e.t < t0 + SST.st_warn + SST.st_life - 0.4
	if blowing and P.tick(g, e, "sf", SST.sf_iv): _storm_grain(g, e)
	if not storm and P.tick(g, e, "w", SST.w_iv): _whirl(g, e)
	if P.tick(g, e, "f", SST.f_iv): P.fan(g, e, P.aim(g, e), SST.f_n, 0.8, SST.f_sp, "grain:gold", {"tag": "sw", "wx": e.v.get("wx", 0.0)})

## 모래폭풍: 화면 전체 바람 구역(판정 없음, deny "wind"). 예고 뒤 부는 동안 기체를 밀고 "sw" 모래알을 흘린다. 방향은 번갈아
static func _storm(g, e) -> void:
	g.boss_attack(e)
	e.v.st_at = e.t
	e.v.sk = int(e.v.get("sk", g.rng.randi() % 2)) + 1
	var right: bool = e.v.sk % 2 == 0
	e.v.sright = right
	g.beam(-10.0, g.H / 2.0, 0.0, {"warn": SST.st_warn, "life": SST.st_life, "width": g.H + 20.0, "len": g.W + 20.0, "color": SAND_WIND,
		"style": "x-sandstorm", "noflash": true, "deny": "wind", "push": SST.st_push, "pa": 0.0 if right else PI})
	g.sfx("warn", 0.2, 0.35, true)
	var wx: float = SST.st_wx if right else -SST.st_wx
	P.later(g, e, SST.st_warn, func(g2, e2):
		e2.v.wx = wx
		g2.morph("sw", {"wx": wx}))
	P.later(g, e, SST.st_warn + SST.st_life, func(g2, e2):
		e2.v.wx = 0.0
		g2.morph("sw", {"wx": 0.0}))

## 폭풍이 부는 동안 바람이 불어오는 가장자리에서 모래알이 실려 온다 (높이는 줄을 나눠 고르게)
static func _storm_grain(g, e) -> void:
	e.v.sfi = (int(e.v.get("sfi", 0)) + 5) % 12
	var y: float = 108.0 + (e.v.sfi + g.rng.randf()) * (g.H - 120.0) / 12.0
	var right: bool = e.v.get("sright", true)
	g.shoot(-8.0 if right else g.W + 8.0, y, (0.0 if right else PI) + g.rng.randf_range(-0.06, 0.06), SST.sf_sp, "grain:orange")

## 모래폭풍 그림 (몸 뒤): 예고 동안은 옅고 느린 황토 줄무늬 + 흐르는 화살표와 '곧 모래폭풍', 부는 동안은 진하고 빠르게
static func sandspirit_back(c, g, _e) -> void:
	for b in g.beams:
		if b.dead or b.style != "x-sandstorm": continue
		var right: bool = cos(b.pa) > 0.0
		var sgn: float = 1.0 if right else -1.0
		var on: bool = b.t >= b.warn
		var a: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.4, 0.0, 1.0)
		var col := Color(SAND_WIND)
		c.draw_rect(Rect2(D.off, Vector2(g.W, g.H)), Color(col, (0.1 if on else 0.04) * a))
		var sp: float = 260.0 if on else 70.0
		for i in 26:
			var y: float = 100.0 + fposmod(i * 37.0, g.H - 100.0)
			var ln: float = 18.0 + fposmod(i * 13.0, 26.0)
			var x: float = fposmod(i * 71.0 + g.time * sp * sgn, g.W + ln) - ln * 0.5
			c.draw_line(Vector2(x, y) + D.off, Vector2(x + ln * sgn, y + sin(g.time * 3.0 + i) * 1.5) + D.off, Color(col, (0.4 if on else 0.2) * a), 1.0)
		var ka: float = (0.9 if not on else 0.45) * a
		for j in 3:
			var u: float = fposmod(g.time * (0.9 if not on else 1.8) + j * 0.33, 1.0)
			var ax: float = (g.W * 0.5) + sgn * (u - 0.5) * 120.0
			for yy in [150.0, 330.0]:
				var tip := Vector2(ax + 6.0 * sgn, yy)
				var fa: float = ka * (1.0 - absf(u - 0.5) * 2.0)
				c.draw_line(tip + Vector2(-8.0 * sgn, -8.0) + D.off, tip + D.off, Color(Color("e0c090"), fa), 2.0)
				c.draw_line(tip + Vector2(-8.0 * sgn, 8.0) + D.off, tip + D.off, Color(Color("e0c090"), fa), 2.0)
		var txt: String = ("곧 모래폭풍 ▶" if not on else "모래폭풍 ▶") if right else ("◀ 곧 모래폭풍" if not on else "◀ 모래폭풍")
		var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var ta: float = a * (1.0 if on or int(b.t * 8.0) % 2 == 0 else 0.5)
		c.draw_string(FONT, Vector2(g.W / 2.0 - tw / 2.0, 240.0) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(Color("e0c090"), 0.9 * ta))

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
		# 회오리 몸통을 실어 나르는 탄 (그림만. 판정 없음): 보스 그리기가 이 자리에 회오리를 세운다
		g2.shoot(x, y, a, SS.tw_sp, "grain:gold", {"ghost": 99.0, "tag": "twister", "fuse": (g2.W + 30.0) / SS.tw_sp, "nopop": true})
		for j in 10:
			g2.shoot(x, y + (j % 2) * 8.0 - 4.0, a, 80.0 + j * 4.0, "grain:orange", {"wa": 0.35, "wf": 6.0})
		for j in 6:
			g2.shoot(x, y, a, 60.0 + j * 30.0, "grain:gold", {"halt": 1.0 + j * 0.15, "hold": 1.2, "halt_aim": true}))

# 그림(보기용) 수치: 회오리가 가로지르는 빠르기, 독 웅덩이가 남는 시간·번지는 빠르기 (임시값)
const SS := {"tw_sp": 98.0, "pool_t": 2.6, "pool_sp": 8.0}

## 모래 회오리 한 줄기: 감아 도는 깔때기 그림(saha-tornado, 발밑이 y+14) + 흔들림 + 발밑 먼지빛
static func _twister(c, g, x: float, y: float, t: float, k: float) -> void:
	var s: Dictionary = g.A.fx["saha-tornado"]
	var sc: float = 0.82 * k
	D.light(g, Vector2(x, y + 8.0), 24.0 * k, Color("f0d090"), 0.35)
	D.fx_rot(c, s, D.loop_frame(g, s, int(x * 0.02)), 0.07 * sin(t * 5.0), x, y + 14.0 - 27.0 * sc, Color(1, 1, 1, 0.92 * k), sc)

## 모래 정령 소녀가 직접 그리는 것 (양쪽): 가로지르는 회오리
static func sandspirit_draw(c, g, _e) -> void:
	for b in g.bul:
		if b.dead or b.tag != "twister": continue
		var k: float = clampf(b.t / 0.25, 0.0, 1.0) * clampf((b.fuse - b.t) / 0.3, 0.0, 1.0)
		_twister(c, g, b.x, b.y, b.t, k)

## 전갈 수인 전사가 직접 그리는 것 (양쪽): 독이 떨어진 자리에 남아 번지는 독 웅덩이와 끓는 거품
static func scorpion_draw(c, g, _e) -> void:
	for b in g.bul:
		if b.dead or b.tag != "pool": continue
		var k: float = clampf(b.t / 0.2, 0.0, 1.0) * clampf((SS.pool_t - b.t) / 0.5, 0.0, 1.0)
		var r: float = 10.0 + SS.pool_sp * b.t
		D.fx_mat(c, g.A.fx["strip-pool"], 0, Transform2D(0.0, Vector2(r / 37.0, r * 0.55 / 25.5), 0.0, Vector2(b.x, b.y)), Color(0.55, 1.0, 0.35, 0.85 * k))
		D.light(g, Vector2(b.x, b.y), r * 1.3, Color(0.4, 0.9, 0.2), 0.25 * k)
		for i in 4:
			var q: float = fmod(b.t * 1.6 + i * 0.27, 1.0)
			var bp := Vector2(b.x + cos(i * 2.1 + b.id) * r * 0.55, b.y + sin(i * 1.7 + b.id) * r * 0.28)
			c.draw_arc(bp, 1.0 + q * 2.0, 0.0, TAU, 8, Color(0.8, 1.0, 0.6, (1.0 - q) * k), 1.0, true)

# ── 중간보스 겹 (3구역에서만)
const SCORPION_BEAT := [1.9, 1.7]
const SAND_BEAT := [2.8, 2.6]

## 전갈 수인 겹 · 모래 속 독침: 기체 발밑 모래에 독이 고이고 위로 예고선(0.9초), 모래에서 독침 넷이 위로 솟는다
static func scorpion_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, SCORPION_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var x: float = tp.x
	var y: float = clamp(tp.y + 24.0, 180.0, g.H - 8.0)
	P.warn_line(g, x, y, -P.DOWN, 0.9, 6.0, "ff5040", 220.0)
	P.mark(g, x, y, 0.9, "potion:green", func(g2, mx, my):
		g2.efx("efx-desert-sting", mx, my, {"rot": -P.DOWN, "a": 0.95})
		g2.efx("efx-desert-dust", mx, my, {"sc": 0.8, "a": 0.8})
		for j in 4: g2.shoot(mx, my, -P.DOWN + (j - 1.5) * 0.05, 120.0 + j * 22.0, "rice:red", {"ghost": 0.1}))

## 모래 정령 소녀 겹 · 모래 장막: 화면 위에 모래 먼지가 일고(0.7초), 틈 하나를 남긴 모래 장막이 천천히 내려오다 빨라진다
static func sandspirit_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, SAND_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 120.0, 36.0, g.W - 36.0)
	for i in 5: g.efx("efx-desert-dust", 27.0 + i * 54.0, 6.0, {"sc": 0.9, "a": 0.7, "rot": P.DOWN})
	g.efx("efx-gather-gold", gx, 14.0, {"sp": 0.5 / 0.7})
	P.later(g, e, 0.7, func(g2, _e2):
		P.row_gap(g2, -4.0, P.DOWN, 50.0, 21, gx, 62.0, "grain:gold", {"ghost": 0.4, "acc": 0.35, "max": 92.0, "wa": 0.06, "wf": 3.0}))

var midbosses := [
	{"id": "scorpion", "name": "전갈 수인 전사", "title": "모래 속의 독침", "color": "e8a040",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["독침", "독 웅덩이"],
		"phases": [func(g, e): scorpion_1(g, e), func(g, e): scorpion_2(g, e)],
		"draw": func(c, g, e): scorpion_draw(c, g, e),
		"layers": [func(g, e): scorpion_l1(g, e)]},
	{"id": "sandspirit", "name": "모래 정령 소녀", "title": "흩날리는 모래", "color": "f0d090",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["모래 회오리", "모래폭풍"],
		"phases": [func(g, e): sandspirit_1(g, e), func(g, e): sandspirit_2(g, e)],
		"draw": func(c, g, e): sandspirit_draw(c, g, e),
		"draw_back": func(c, g, e): sandspirit_back(c, g, e),
		"layers": [func(g, e): sandspirit_l1(g, e)]},
]
