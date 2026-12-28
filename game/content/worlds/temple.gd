# 가라앉은 신전: 바다 위로 솟은 폐신전의 하늘. 보스는 세이렌 아이돌 리라 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const SC = preload("res://game/content/worlds/scarlet.gd")   # 두 번째 구역 보스 스칼렛 (미믹 상자도 그쪽 패턴)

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
	# 스칼렛이 부르는 미믹 상자 (scarlet.gd 의 mimic). 쏴서 잡을 수 있고, 수명이 다하면 가라앉는다
	"mimic": {"spr": "mimic", "hp": 36.0, "r": 9.0, "score": 150, "fire": func(g, e): SC.mimic(g, e)},
}

# 거품 감옥: 플레이어 둘레에 거품이 맺혀 안쪽으로 조여 오다 멈추고, 잠시 뒤 터져 작은 탄이 된다
# 이펙트: 기체 둘레 바닥에 물 소용돌이가 조여 들고(efx-temple-whirl), 거품이 깨질 때 물보라(efx-temple-splash, 둘 중 하나만).
# dim 이면 니힐 차원의 보라색. exit_a 쪽의 이웃한 거품 둘은 늘 비워 둔다(출구): 갇혀도 빠져나갈 문이 보인다
const PRISON := {
	"ghost": 0.9,     # 흐리게 맺히기만 하는 시간 (예고). 0.6 은 링을 건너는 반응 시험이라 늘렸다
	"sp": 46.0,       # 처음 조여 드는 빠르기
	"acc": -2.0,      # 감속 (빠르기가 sp/|acc| 만큼 가서 멈춘다: 반지름 74 → 약 51. -1.3 이면 39 까지 조여 설 곳이 없었다)
	"fuse": 2.2,      # 맺힌 뒤 터지기까지
	"bsp": 70.0,      # 터진 작은 탄 빠르기
	"in_ghost": 0.3,  # 안쪽으로 가는 작은 탄의 맺힘 (기체 곁이라 길게)
}

static func prison(g, e, n: int, rad: float, dim := false, exit_a := INF) -> void:
	var tp = g.target_for(e.x, e.y)
	g.efx("efx-temple-dim-whirl" if dim else "efx-temple-whirl", tp.x, tp.y, {"under": true, "sc": rad / 40.0, "a": 0.95})
	var sfx: String = "efx-temple-dim-splash" if dim else "efx-temple-splash"
	if exit_a == INF: exit_a = atan2(tp.y - e.y, tp.x - e.x)   # 따로 정하지 않으면 보스 반대쪽
	var step: float = TAU / n
	var gate: int = int(floor(fposmod(exit_a, TAU) / step))   # 이 거품과 다음 거품 사이가 exit_a
	for i in n:
		if i == gate or i == (gate + 1) % n: continue
		var a: float = float(i) / n * TAU + g.rng.randf() * 0.2
		var x: float = clamp(tp.x + cos(a) * rad, 6.0, g.W - 6.0)
		var y: float = clamp(tp.y + sin(a) * rad, 6.0, g.H - 6.0)
		# 화면 끝에 밀려 기체에 너무 붙는 거품은 만들지 않는다 (그쪽이 빠져나갈 틈이 된다)
		if Vector2(x - tp.x, y - tp.y).length() < rad * 0.7: continue
		# 처음 PRISON.ghost 초는 흐리게 맺히기만 한다 (예고)
		var spl: bool = i % 2 == 0
		g.shoot(x, y, a + PI, PRISON.sp, "bubble:cyan", {"ghost": PRISON.ghost, "acc": PRISON.acc, "max": 0.0, "fuse": PRISON.fuse + (i % 2) * 0.15, "on_fuse": func(g2, b):
			if spl: g2.efx(sfx, b.x, b.y, {"sc": 0.8})
			# 기체 곁에서 터지므로 잠깐 흐리게 맺혔다 날아간다
			g2.shoot(b.x, b.y, b.ang, PRISON.bsp, "orb:cyan", {"ghost": PRISON.in_ghost})
			g2.shoot(b.x, b.y, b.ang + PI, PRISON.bsp, "orb:cyan", {"ghost": 0.18})})

## 감옥 출구 방향: 좌우로 흔들리는 음표 줄기(보스에서 빠르기 sp, 각 DOWN + sin(pt·w)·amp)가 ahead 초 뒤 기체 높이에서 지나갈 자리의 반대쪽.
## 그 높이에 닿는 음표는 날아오는 시간만큼 먼저 쏜 것이라 그만큼 앞의 각을 본다. 그쪽이 벽에 막히면 아래(바닥에 붙어 있으면 위)로 낸다
## dp: 심도 강화. 박자마다 멈추는 줄기는 멈춘 만큼을 뺀 시간(flow)으로, 듀엣은 그 소절을 부르는 쪽의 자리로 구한다
static func stream_exit(g, e, w: float, amp: float, sp: float, ahead := 1.4, dp := 0) -> float:
	var tp = g.target_for(e.x, e.y)
	var fly: float = Vector2(tp.x - e.x, tp.y - e.y).length() / sp
	var sa: float = P.DOWN + sin((e.pt + ahead - fly) * w) * amp
	var ox: float = e.x
	if dp >= 1:
		var u: float = flow(e.pt + ahead) - fly
		sa = P.DOWN + sin(u * w) * amp
		ox = singer_x(g, e, int(maxf(u, 0.0) / (LD.beat - LD.stop)), dp)
	var sx: float = ox + (tp.y - e.y) * cos(sa) / maxf(sin(sa), 0.3)
	var right: bool = sx < tp.x
	if (right and tp.x > g.W - 60.0) or (not right and tp.x < 60.0):
		return P.DOWN if tp.y < g.H - 70.0 else -P.DOWN
	return 0.0 if right else PI

const FIN := {"sw": 0.45, "gap": 40.0, "fb": 2.6}   # 커튼콜: 틈이 굽이치는 빠르기, 틈 반폭(px), 거품 부채 간격(초)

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
		# 틈: 양쪽 줄기는 0.7초 엇갈려 쏘므로 서로의 틈이 어긋난다. 틈이 천천히 움직이고(FIN.sw) 넓어야(FIN.gap) 두 틈이 겹쳐 지나갈 길이 남는다
		var gy: float = 310.0 + sin(e.pt * FIN.sw) * 100.0
		var y := 130.0
		while y < g.H - 8.0:
			if abs(y - gy) > FIN.gap:
				g.shoot(-4.0 if left else g.W + 4.0, y, 0.0 if left else PI, 72.0, "note:pink" if left else "note:violet")
			y += 24.0
	if P.tick(g, e, "fb", FIN.fb):
		g.boss_attack(e)
		g.efx("efx-temple-song", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.8})
		P.fan(g, e, P.aim(g, e), 5, 0.7, 90.0, "bubble:cyan")
	return true

# ══ 구역에 따른 패턴 겹 (보스 정의 "layers"). 깊은 구역에서 페이즈 패턴 위에 덧붙는다 (수치는 초안)
# 겹은 페이즈의 큰 공격(주 박자) 사이 쉬는 박자에 쏜다. 주 박자: 페이즈마다 큰 공격의 간격(초)
const LYRA_BEAT := [2.2, 3.2, 2.1]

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

## 겹 1 · 서라운드 앰프: 기체 높이 좌우 벽에 번갈아 큰 거품 앰프가 맺히고(0.8초), 울리면 벽에서 안쪽으로 음표 부채
static func lyra_l1(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12 or not _lbeat(g, e, "L1", 0, LYRA_BEAT): return
	e.v.L1s = not e.v.get("L1s", false)
	var left: bool = e.v.L1s
	var tp = g.target_for(e.x, e.y)
	var x: float = 12.0 if left else g.W - 12.0
	var y: float = clamp(tp.y - 16.0, 170.0, g.H - 50.0)
	# 예고가 벽 끝이라 잘 안 보여서, 맺히는 자리에 빛을 모으고 부채가 나갈 방향으로 짧은 예고선을 긋는다
	g.efx("efx-gather-cyan", x, y, {"sp": 1.3, "sc": 1.1})
	for i in [-2, 0, 2]:
		P.warn_line(g, x, y, (0.0 if left else PI) + i * 0.2, 0.8, 3.0, "6ae0ff", 70.0)
	P.mark(g, x, y, 0.8, "bubblebig:cyan", func(g2, mx, my):
		g2.efx("efx-temple-song", mx, my, {"sc": 1.1, "a": 0.95})
		var a0: float = 0.0 if left else PI
		for i in 5:
			g2.shoot(mx, my, a0 + (i - 2) * 0.2, 76.0, "note:cyan", {"ghost": 0.15, "wa": 0.14 if left else -0.14, "wf": 5.0})
		# 반 박자 늦은 두 번째 음: 첫 부채의 틈으로
		P.later(g2, e, 0.35, func(g3, _e3):
			for i in 4: g3.shoot(mx, my, a0 + (i - 1.5) * 0.2, 64.0, "note:violet", {"ghost": 0.15})))

## 겹 2 · 진주 목걸이: 기체 위에 늘어진 진주 줄이 반짝이다(0.9초) 한쪽 끝부터 끊어져 차례로 떨어진다 (진주 사이가 빈다)
static func lyra_l2(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12 or not _lbeat(g, e, "L2", 1, LYRA_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var cx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 50.0, 84.0, g.W - 84.0)
	var cy: float = clamp(tp.y - 150.0, 130.0, 250.0)
	var left: bool = g.rng.randf() < 0.5
	var n := 9
	g.efx("efx-gather-pink", cx, cy + 20.0, {"sp": 0.55, "sc": 1.3})
	for i in n:
		var u: float = float(i) / (n - 1)
		var x: float = cx - 80.0 + 160.0 * u
		var y: float = cy + 30.0 * sin(PI * u)
		var d: float = 0.9 + 0.07 * (i if left else n - 1 - i)
		g.shoot(x, y, P.DOWN, 10.0, "orb:pink", {"ghost": d, "halt": 0.001, "hold": d, "acc": 1.5, "max": 150.0})
	var ex: float = cx - 80.0 if left else cx + 80.0
	P.later(g, e, 0.9, func(g2, _e2): g2.efx("efx-pop-pink", ex, cy, {"sc": 1.2}))

# 심도 강화 (g.deep. 임시값). 강화 1: 2페이즈의 음표 줄기가 beat 초마다 한 번 멈춰 stop 초 깜빡이다 다시 흐른다 (이미 날고 있는 음표까지 모두).
# 강화 2 · 듀엣: 무대 반대편(가운데 세로줄 건너 side 만큼씩)에 그림자 리라가 서서 한 소절씩 번갈아 줄기를 이어 부른다. 음표 수는 혼자 부를 때와 같다
const LD := {"beat": 2.4, "stop": 0.7, "side": 58.0}

## 줄기가 흐른 시간: 멈춘 동안을 뺀 페이즈 시간
static func flow(tm: float) -> float:
	var n: float = floorf(tm / LD.beat)
	return n * (LD.beat - LD.stop) + minf(tm - n * LD.beat, LD.beat - LD.stop)

## 지금 멈춰 있으면 0~1, 흐르는 중이면 -1
static func pausing(tm: float) -> float:
	var u: float = (fmod(tm, LD.beat) - (LD.beat - LD.stop)) / LD.stop
	return u if u >= 0.0 else -1.0

## m 번째 소절을 부르는 쪽의 가로 자리 (강화 2: 짝수는 리라, 홀수는 그림자)
static func singer_x(g, e, m: int, dp: int) -> float:
	return g.W - e.x if dp >= 2 and m % 2 == 1 else e.x

## 2페이즈 음표 줄기 (심도 강화 1·2)
static func _measured(g, e, dp: int) -> void:
	var m: int = int(e.pt / LD.beat)
	if dp >= 2:
		e.v.pos = Vector2(g.W / 2 - LD.side + sin(e.pt * 0.8) * 8.0, 82.0 + sin(e.pt * 0.9) * 6.0)
	if pausing(e.pt) >= 0.0:
		if e.v.get("rest", -1) == m: return
		e.v.rest = m
		# 쉼표: 날고 있는 음표가 모두 멈춰 깜빡인다
		var list := []
		for b in g.bul:
			if not b.dead and b.tag == "Lst": list.append(b)
		g.hold_bullets(list, LD.stop, 0.0)
		g.morph("Lst", {"blink": LD.stop})
		return
	if P.tick(g, e, "s", 0.16 if dp < 2 else 0.14):
		var a: float = P.DOWN + sin(flow(e.pt) * LYRA_STREAM.x) * LYRA_STREAM.y
		var x: float = singer_x(g, e, m, dp)
		g.shoot(x, e.y + 6.0, a, LYRA_STREAM_SP, "note:pink" if dp < 2 or m % 2 == 0 else "note:violet", {"wa": 0.25, "wf": 7.0, "tag": "Lst"})
	if e.v.get("sing", -1) != m:
		e.v.sing = m
		g.efx("efx-temple-song" if dp < 2 or m % 2 == 0 else "efx-temple-song-violet", singer_x(g, e, m, dp), e.y, {"under": true, "sc": 1.5, "a": 0.9})

## 보기용 (양쪽에서 각자): 쉼표 동안 다음에 부를 쪽으로 빛 고리가 조여 들고, 듀엣의 그림자 리라를 그린다
static func lyra_draw(c: CanvasItem, g, e) -> void:
	var dp: int = g.deep(e)
	if dp < 1 or e.phase != 1 or e.state != "fight": return
	var tm: float = e.pt if g.auth else e.st
	var m: int = int(tm / LD.beat)
	var ps: float = pausing(tm)
	var nm: int = m + 1 if ps >= 0.0 else m
	if dp >= 2:
		var k: float = clampf(tm / 0.7, 0.0, 1.0)
		var on: float = 0.0   # 그림자가 부르는 세기
		if m % 2 == 1: on = 1.0 if ps < 0.0 else 1.0 - ps
		elif ps >= 0.0: on = ps
		var q := Vector2(g.W - e.x, e.y)
		var B: Dictionary = g.A.bosses[e.def.id].sheet
		var src: Rect2 = g.A.boss_src(B, g.boss_frame(e))
		var ds: Vector2 = g.A.boss_size(B)
		var px1: float = 1.0 / g.A.density(B)
		c.draw_set_transform(q.round() + D.off, 0.0, Vector2(-1.0, 1.0))
		var dst := Rect2(-ds / 2.0, ds)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			c.draw_texture_rect_region(B.white, Rect2(dst.position + o * px1, dst.size), src, Color(0.78, 0.55, 1.0, (0.45 + 0.5 * on) * k))
		c.draw_texture_rect_region(B.white, dst, src, Color(0.13, 0.08, 0.3, 0.95 * k))
		c.draw_texture_rect_region(B.tex, dst, src, Color(0.65, 0.5, 1.0, (0.35 + 0.4 * on) * k))
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		D.light(g, q, 34.0, Color("b080ff"), (0.25 + 0.5 * on) * k)
	if ps >= 0.0:
		var qn := Vector2(singer_x(g, e, nm, dp), e.y)
		var col := Color("ff9ad8") if dp < 2 or nm % 2 == 0 else Color("c8a0ff")
		for j in 2: D.ring(c, qn, lerpf(46.0 + j * 14.0, 20.0, smoothstep(0.0, 1.0, ps)), col, (0.9 - 0.4 * j) * sin(PI * minf(ps + 0.15, 1.0)), 0.0, TAU, 1.5)

var boss := {
	"id": "lyra", "name": "리라", "title": "심해의 가희", "color": "7fe8ff", "music": "boss-lyra",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["첫 소절", "거품의 무대", "앙코르"],
	# 보기용: 심도 강화의 쉼표 고리와 그림자 리라
	"draw": func(c, g, e): lyra_draw(c, g, e),
	# 구역 겹: 2구역 서라운드 앰프, 3구역 + 진주 목걸이
	"layers": [func(g, e): lyra_l1(g, e), func(g, e): lyra_l2(g, e)],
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
			var dp: int = g.deep(e)
			if P.tick(g, e, "p", 3.2):
				g.boss_attack(e)
				prison(g, e, 12, 74.0, false, stream_exit(g, e, LYRA_STREAM.x, LYRA_STREAM.y, LYRA_STREAM_SP, 1.4, dp))
			if dp >= 1: _measured(g, e, dp)   # 심도 강화: 박자마다 멈추는 줄기, 듀엣
			elif P.tick(g, e, "s", 0.16):
				var a: float = P.DOWN + sin(e.pt * LYRA_STREAM.x) * LYRA_STREAM.y
				g.shoot(e.x, e.y + 6.0, a, LYRA_STREAM_SP, "note:pink", {"wa": 0.25, "wf": 7.0}),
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

# 음표 줄기의 흔들림 (x: 각속도, y: 폭 라디안). 거품 감옥 출구를 이 줄기 반대쪽에 낸다
const LYRA_STREAM := Vector2(1.4, 0.9)
const NIHIL_STREAM := Vector2(1.2, 1.0)
const LYRA_STREAM_SP := 104.0    # 음표 빠르기
const NIHIL_STREAM_SP := 98.0

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "가라앉은 신전",
	"phase": func(g, e):
		# 공허의 거품 감옥: 기체 둘레에 거품이 맺혀 조여 오다 터진다 + 물결치는 음표
		if P.tick(g, e, "d1", 2.8):
			g.boss_attack(e)
			prison(g, e, 14, 80.0, true, stream_exit(g, e, NIHIL_STREAM.x, NIHIL_STREAM.y, NIHIL_STREAM_SP))
		if P.tick(g, e, "d2", 0.2):
			var a: float = P.DOWN + sin(e.pt * NIHIL_STREAM.x) * NIHIL_STREAM.y
			g.shoot(e.x, e.y + 6.0, a, NIHIL_STREAM_SP, "note:violet", {"wa": 0.3, "wf": 6.0}),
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

# 수문 게 수인 (리메이크, 사용자: "문 닫는 패턴을 게스럽게"): 화면 위를 옆걸음으로 오가며 두 집게로 기체 앞을 X 자로 싹둑 자르고(옆걸음 가위),
# 입에서 큰 거품이 흔들리며 내려온다. 2페이즈는 두 집게가 기체 좌우를 세로로 내려찍는다(틈은 넉넉히 남긴다). 수치는 임시값
const CRAB := {
	# 옆걸음 가위: 주기(1·2페이즈), 옆걸음 폭, 걸음 뒤 예고까지, 예고, 날 폭·켜짐, 교차점 너머로 더 긋는 길이, 교차점에서 튀는 거품
	"sn_iv": 2.6, "sn2_iv": 3.4, "walk": 64.0, "walk_t": 0.4, "sn_warn": 0.9, "sn_w": 8.0, "sn_life": 0.2, "sn_over": 50.0,
	"sn_n": 8, "sn_sp": 48.0,
	"claw": Vector2(15.0, 7.0),   # 집게 자리 (보스 가운데에서)
	# 게 거품: 주기(1·2페이즈), 개수, 빠르기 (가위 예고 동안은 쉰다)
	"fr_iv": 1.6, "fr2_iv": 2.3, "fr_n": 4, "fr_sp": 44.0,
	# 집게 내려찍기 (2페이즈): 주기, 처음, 예고, 집게 띠 폭, 두 띠 사이 틈, 켜짐, 찍은 뒤 바깥으로 튀는 거품 (줄 수·빠르기)
	"sl_iv": 4.4, "sl_first": 1.6, "sl_warn": 0.9, "sl_w": 36.0, "sl_gap": 72.0, "sl_life": 0.35, "sl_rows": 4, "sl_sp": 64.0,
	# 겹 딱총 집게: 가위 두 번에 한 번, 가위 시작 뒤 L1_at 초(가위가 끝난 뒤)에 조준 → 날아가 그 자리에서 터진다
	"L1_at": 1.4, "L1_warn": 0.8, "L1_sp": 220.0, "L1_n": 8, "L1_rsp": 44.0,
}

static func crabgate_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "g", CRAB.sn_iv): _snip(g, e)
	if P.tick(g, e, "b", CRAB.fr_iv) and not _snip_busy(g, e): _froth(g, e)

static func crabgate_2(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("s"): e.cd["s"] = CRAB.sl_first
	if P.tick(g, e, "s", CRAB.sl_iv): _slam(g, e)
	# 내려찍기 예고·찍는 동안은 가위를 미룬다 (두 큰 공격이 겹치지 않게)
	var sl_busy: bool = e.t < e.v.get("sl_at", -99.0) + CRAB.sl_warn + CRAB.sl_life + 0.3
	if not sl_busy and P.tick(g, e, "g", CRAB.sn2_iv): _snip(g, e)
	if P.tick(g, e, "b", CRAB.fr2_iv) and not _snip_busy(g, e) and not sl_busy: _froth(g, e)

## 옆걸음 가위: 기체 쪽으로 옆걸음 한 번 → 두 집게에서 기체 자리로 모이는 예고선 둘(X) → 싹둑. 교차점에서 거품이 튄다
static func _snip(g, e) -> void:
	g.boss_attack(e)
	e.v.gate_at = e.t
	e.v.gn = e.v.get("gn", 0) + 1
	var tp0 = g.target_for(e.x, e.y)
	var sd: float = 1.0 if tp0.x > e.x else -1.0
	e.v.pos = Vector2(clamp(e.x + sd * CRAB.walk, 40.0, g.W - 40.0), e.y)
	e.v.move_k = 5.0
	g.efx("efx-temple-splash", e.x, e.y + 14.0, {"sc": 0.6, "a": 0.7})   # 이펙트: 옆걸음에 물이 튄다
	P.later(g, e, CRAB.walk_t, func(g2, e2):
		var tp = g2.target_for(e2.x, e2.y)
		var at := Vector2(tp.x, tp.y)
		for s in [-1.0, 1.0]:
			var c := Vector2(e2.x + s * CRAB.claw.x, e2.y + CRAB.claw.y)
			var d: Vector2 = at - c
			g2.efx("efx-gather-red", c.x, c.y, {"sp": 0.5 / CRAB.sn_warn})
			g2.beam(c.x, c.y, d.angle(), {"warn": CRAB.sn_warn, "life": CRAB.sn_life, "width": CRAB.sn_w, "color": "ff7a50", "len": d.length() + CRAB.sn_over})
		P.later(g2, e2, CRAB.sn_warn, func(g3, _e3):
			g3.efx("efx-temple-splash", at.x, at.y, {"sc": 1.0, "a": 0.9})   # 이펙트: 싹둑 잘린 자리에서 물보라
			P.ring_at(g3, at.x, at.y, CRAB.sn_n, CRAB.sn_sp, g3.rng.randf() * TAU, "orb:pink", {"ghost": 0.25})))

## 가위 예고부터 자르기까지는 거품을 쉰다 (예고선을 가리지 않게)
static func _snip_busy(g, e) -> bool:
	var t0: float = e.v.get("gate_at", -99.0)
	return e.t > t0 - 0.2 and e.t < t0 + CRAB.walk_t + CRAB.sn_warn + 0.2

## 게 거품: 입에서 큰 거품 몇 개가 흔들리며 느리게 내려온다
static func _froth(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var a0: float = atan2(tp.y - e.y, tp.x - e.x)
	for i in CRAB.fr_n:
		var a: float = a0 + (i - (CRAB.fr_n - 1) / 2.0) * 0.38
		g.shoot(e.x, e.y + 6.0, a, CRAB.fr_sp + i * 3.0, "bubblebig:cyan", {"wa": 0.25, "wf": 3.0 + i})

## 집게 내려찍기: 기체 좌우 위로 집게 띠 둘(사이 틈 sl_gap)이 예고된 뒤 내려찍고, 찍은 띠에서 바깥쪽으로 거품이 튄다
static func _slam(g, e) -> void:
	g.boss_attack(e)
	e.v.sl_at = e.t
	var tp = g.target_for(e.x, e.y)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 40.0, 20.0, g.W - 20.0)
	var off: float = CRAB.sl_gap / 2.0 + CRAB.sl_w / 2.0
	for s in [-1.0, 1.0]:
		var x: float = gx + s * off
		if x < -CRAB.sl_w / 2.0 or x > g.W + CRAB.sl_w / 2.0: continue
		g.beam(x, 100.0, P.DOWN, {"warn": CRAB.sl_warn, "life": CRAB.sl_life, "width": CRAB.sl_w, "color": "ff7a50", "len": g.H})
		g.efx("efx-gather-red", x, 110.0, {"sp": 0.5 / CRAB.sl_warn, "sc": 1.2})
		P.later(g, e, CRAB.sl_warn, func(g2, _e2):
			g2.shake = maxf(g2.shake, 0.25)
			for r in CRAB.sl_rows:
				var y: float = 170.0 + r * (g2.H - 220.0) / (CRAB.sl_rows - 1)
				g2.efx("efx-temple-splash", x, y, {"sc": 0.8, "a": 0.8})   # 이펙트: 집게가 찍은 자리에서 물보라
				g2.shoot(x + s * CRAB.sl_w / 2.0, y, 0.0 if s > 0.0 else PI, CRAB.sl_sp, "orb:pink", {"ghost": 0.15}))

# ── 중간보스 겹 (3구역에서만)
const JELLY_BEAT := [2.6, 2.4]

## 해파리 수인 겹 · 전류 사슬: 기체 높이 양쪽 벽에 전기 거품이 맺히고(1.1초 예고 띠) 그 사이로 가로 전류가 흐른다
static func jellyfish_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, JELLY_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 24.0, 160.0, g.H - 30.0)
	for x in [6.0, g.W - 6.0]: g.efx("efx-gather-violet", x, y, {"sp": 0.5 / 1.1})
	g.beam(-10.0, y, 0.0, {"warn": 1.1, "life": 0.4, "width": 8.0, "color": "c8a0ff", "len": 300.0})
	P.later(g, e, 1.1, func(g2, _e2):
		g2.efx("efx-temple-zap", 8.0, y, {"sc": 0.9, "a": 0.95})
		g2.efx("efx-temple-zap", g2.W - 8.0, y, {"sc": 0.9, "a": 0.95, "flip": true}))

## 수문 게 수인 겹 · 딱총 집게: 조준선(0.8초) 뒤 큰 거품이 쏜살같이 날아가 그 자리에서 꺼지며 느린 거품 고리.
## 가위 두 번에 한 번, 가위가 잘린 뒤(L1_at) 노린다: 가위 교차점과 같은 때 터지지 않게
static func crabgate_l1(g, e) -> void:
	P.run_later(g, e)
	var gn: int = e.v.get("gn", 0)
	if gn % 2 == 0 or gn == e.v.get("L1g", 0) or e.t < e.v.get("gate_at", 0.0) + CRAB.L1_at: return
	e.v.L1g = gn
	var tp = g.target_for(e.x, e.y)
	var ex: float = e.x
	var ey: float = e.y
	var a: float = atan2(tp.y - ey, tp.x - ex)
	var dist: float = clamp(Vector2(tp.x - ex, tp.y - ey).length(), 80.0, 400.0)
	P.warn_line(g, ex, ey, a, CRAB.L1_warn, 7.0, "ff7a50", dist)
	g.efx("efx-gather-cyan", ex + cos(a) * 10.0, ey + sin(a) * 10.0, {"sp": 0.5 / CRAB.L1_warn})
	P.later(g, e, CRAB.L1_warn, func(g2, _e2):
		g2.efx("efx-temple-splash", ex + cos(a) * 10.0, ey + sin(a) * 10.0, {"sc": 0.8, "a": 0.8})
		g2.shoot(ex, ey, a, CRAB.L1_sp, "bubblebig:cyan", {"tag": "Csnap", "fuse": dist / CRAB.L1_sp, "on_fuse": func(g3, b):
			g3.efx("efx-temple-splash", b.x, b.y, {"sc": 1.3, "a": 0.9})
			P.ring_at(g3, b.x, b.y, CRAB.L1_n, CRAB.L1_rsp, b.ang + PI / 8.0, "bubble:cyan", {"ghost": 0.3, "acc": 0.6, "max": 80.0})}))

# 두 번째 구역 보스: 유령선 선장 스칼렛 (scarlet.gd). 리라와 둘 중 하나가 나온다
var more_bosses := [SC.new().boss]

var midbosses := [
	{"id": "jellyfish", "name": "해파리 수인", "title": "깊은 물의 해파리", "color": "b090ff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["종 물결", "독거품 촉수"],
		"phases": [func(g, e): jellyfish_1(g, e), func(g, e): jellyfish_2(g, e)],
		"layers": [func(g, e): jellyfish_l1(g, e)]},
	{"id": "crabgate", "name": "수문 게 수인", "title": "수문을 지키는 게", "color": "ff7a50",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["옆걸음 가위", "집게 내려찍기"],
		"phases": [func(g, e): crabgate_1(g, e), func(g, e): crabgate_2(g, e)],
		"layers": [func(g, e): crabgate_l1(g, e)]},
]
