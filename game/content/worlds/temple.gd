# 가라앉은 신전: 바다 위로 솟은 폐신전의 하늘. 보스는 세이렌 아이돌 리라 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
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
static func stream_exit(g, e, w: float, amp: float, sp: float, ahead := 1.4) -> float:
	var tp = g.target_for(e.x, e.y)
	var fly: float = Vector2(tp.x - e.x, tp.y - e.y).length() / sp
	var sa: float = P.DOWN + sin((e.pt + ahead - fly) * w) * amp
	var sx: float = e.x + (tp.y - e.y) * cos(sa) / maxf(sin(sa), 0.3)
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

var boss := {
	"id": "lyra", "name": "리라", "title": "심해의 가희", "color": "7fe8ff", "music": "boss-lyra",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["첫 소절", "거품의 무대", "앙코르"],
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
			if P.tick(g, e, "p", 3.2):
				g.boss_attack(e)
				prison(g, e, 12, 74.0, false, stream_exit(g, e, LYRA_STREAM.x, LYRA_STREAM.y, LYRA_STREAM_SP))
			if P.tick(g, e, "s", 0.16):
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

# 수문 게 수인: 양옆 집게 문이 닫히며 가운데 틈만 남긴다. 문이 닫힌 동안 틈 가운데로 느린 거품 줄이 내려오고(틈 안에서 비켜야 한다),
# 문이 열리면 두 집게가 엇갈리며 거품 줄기를 쓸어 낸다(집게 가위). 게 거품은 분홍·진홍: 청록 물의 문과 구분된다
const CRAB := {
	"gate_iv": 3.0, "gate2_iv": 2.9,   # 문 주기 (1·2페이즈). 2페이즈 2.6 → 2.9: 가위 줄기가 다음 문 닫힘과 겹치지 않게 (완화)
	"fan_iv": 1.0, "fan_n": 7, "fan_spread": 1.1, "fan_sp": 90.0,   # 1페이즈 조준 부채 (1.2초 5발 82 → 단조로워 늘렸다)
	"fan2_iv": 0.85, "fan2_n": 7, "fan2_spread": 1.2, "fan2_sp": 88.0,   # 2페이즈 조준 부채
	# 틈 거품 줄: 간격, 내려오는 빠르기, 꺼지는 시간 (문 예고 동안 흐리게 맺힌다. 문이 닫힌 뒤부터 센다)
	# 완화 (사용자: "지나치게 빡빡"): 간격 44 → 54, 꺼짐 1.6 → 0.9. 예전엔 문이 열린 뒤에도 1.1초 남아 집게 가위 예고와 겹쳤다
	"col_dy": 54.0, "col_sp": 34.0, "col_fuse": 0.9,
	"sc_at": 1.75, "sc_warn": 0.6, "sc_n": 7, "sc_gap": 0.07, "sc_sp": 112.0,   # 집게 가위: 문 시작 뒤 언제, 예고, 줄기당 발 수·간격·빠르기
	"sc_a0": 0.85, "sc_a1": -0.45,   # 왼 집게가 쓰는 각도 (아래 기준 바깥 0.85 → 안쪽 넘어 -0.45). 오른 집게는 거울
	"claw": Vector2(15.0, 7.0),   # 집게 자리 (보스 가운데에서)
	"rest0": 0.5, "rest1": 1.6,   # 조준 부채를 쉬는 때 (문 시작 뒤 초)
	# 겹 딱총 집게: 문 두 번에 한 번, 문 시작 뒤 L1_at 초에 조준 → 문이 닫힌 동안 날아가 문이 열린 뒤(약 2.2초) 그 자리에서 터진다.
	# 예전엔 겹 박자가 문 닫힘과 겹쳐 틈에 갇힌 기체 발밑에서 고리가 터졌다 (완화)
	"L1_at": 0.0, "L1_warn": 0.8, "L1_sp": 220.0, "L1_n": 8, "L1_rsp": 44.0,
}

static func crabgate_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "g", CRAB.gate_iv): _gate(g, e, false)
	if P.tick(g, e, "b", CRAB.fan_iv) and not _gate_busy(g, e): P.fan(g, e, P.aim(g, e), CRAB.fan_n, CRAB.fan_spread, CRAB.fan_sp, "orb:pink")

static func crabgate_2(g, e) -> void:
	P.run_later(g, e)
	# 가로 문도 함께 닫힌다 (번갈아)
	if P.tick(g, e, "g", CRAB.gate2_iv):
		e.v.k = e.v.get("k", 0) + 1
		_gate(g, e, e.v.k % 2 == 0)
	if P.tick(g, e, "b", CRAB.fan2_iv) and not _gate_busy(g, e): P.fan(g, e, P.aim(g, e), CRAB.fan2_n, CRAB.fan2_spread, CRAB.fan2_sp, "orb:red" if e.v.get("k", 0) % 3 == 0 else "orb:pink")

## 틈 거품 줄: 세로 문 틈 가운데(gx)에 위에서 아래까지 거품이 문 예고 동안 흐리게 맺혔다가, 문이 닫히는 순간 천천히 내려온다
static func _gap_column(g, gx: float, warn: float) -> void:
	var y := 128.0
	while y < g.H - 6.0:
		g.shoot(gx, y, P.DOWN, CRAB.col_sp, "orb:pink", {"ghost": warn, "fuse": warn + CRAB.col_fuse})
		y += CRAB.col_dy

## 집게 가위: 두 집게에 빛이 모이고 쓸 길(처음·끝)에 예고선 → 바깥에서 안쪽으로 쓸며 엇갈리는 진홍 거품 줄기
static func _scissors(g, e) -> void:
	for sd in [-1.0, 1.0]:
		var cx: float = e.x + sd * CRAB.claw.x
		var cy: float = e.y + CRAB.claw.y
		g.efx("efx-gather-red", cx, cy, {"sp": 0.5 / CRAB.sc_warn})
		for a in [CRAB.sc_a0, CRAB.sc_a1]: P.warn_line(g, cx, cy, P.DOWN - sd * a, CRAB.sc_warn, 3.0, "ff4a64", 220.0)
	P.later(g, e, CRAB.sc_warn, func(g2, e2):
		for i in CRAB.sc_n:
			var u: float = float(i) / (CRAB.sc_n - 1)
			P.later(g2, e2, i * CRAB.sc_gap, func(g3, e3):
				for sd in [-1.0, 1.0]:
					var a: float = P.DOWN - sd * lerpf(CRAB.sc_a0, CRAB.sc_a1, u)
					g3.shoot(e3.x + sd * CRAB.claw.x, e3.y + CRAB.claw.y, a, CRAB.sc_sp, "orb:red", {"ghost": 0.1})))

## 문: 깜빡이는 예고 뒤 틈을 남기고 양쪽이 닫힌다. flat 이면 가로 문(위·아래가 닫힘)
## 닫히는 순간 두 문의 안쪽 가장자리를 따라 물마루가 틈 쪽으로 부서진다(efx-temple-wave)
static func _gate(g, e, flat: bool) -> void:
	g.boss_attack(e)
	e.v.gate_at = e.t
	e.v.gn = e.v.get("gn", 0) + 1
	var tp = g.target_for(e.x, e.y)
	var o := {"warn": 1.1, "life": 0.5, "color": "ff7a50", "style": "water"}   # 물의 문 그림 (draw.gd _wall)
	if not flat:
		var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 120.0, 40.0, g.W - 40.0)
		var gw: float = CRAB_GAP.x
		var lw: float = gx - gw / 2.0
		var rw: float = g.W - (gx + gw / 2.0)
		g.beam(lw / 2.0, -10.0, P.DOWN, o.merged({"width": lw, "len": 520.0}))
		g.beam(g.W - rw / 2.0, -10.0, P.DOWN, o.merged({"width": rw, "len": 520.0}))
		_gap_column(g, gx, o.warn)
		P.later(g, e, 1.1, func(g2, _e2):
			_wash(g2, func(x, _y): return x < lw or x > g2.W - rw)
			for y in [110.0, 230.0, 350.0]:
				g2.efx("efx-temple-wave", lw, y, {"a": 0.8, "over": true})
				g2.efx("efx-temple-wave", g2.W - rw, y, {"rot": PI, "a": 0.8, "over": true}))
	else:
		var gy: float = clamp(tp.y + (g.rng.randf() - 0.5) * 80.0, 200.0, g.H - 50.0)
		var gh: float = CRAB_GAP.y
		var top: float = gy - gh / 2.0 - 150.0
		var bot: float = g.H - (gy + gh / 2.0)
		g.beam(-10.0, 150.0 + top / 2.0, 0.0, o.merged({"width": top, "len": 300.0}))
		g.beam(-10.0, g.H - bot / 2.0, 0.0, o.merged({"width": bot, "len": 300.0}))
		P.later(g, e, 1.1, func(g2, _e2):
			_wash(g2, func(_x, y): return (y > 150.0 and y < 150.0 + top) or y > g2.H - bot)
			for x in [50.0, 135.0, 220.0]:
				g2.efx("efx-temple-wave", x, 150.0 + top, {"rot": P.DOWN, "a": 0.8, "over": true})
				g2.efx("efx-temple-wave", x, g2.H - bot, {"rot": -P.DOWN, "a": 0.8, "over": true}))
	# 문이 다 열린 뒤 집게 가위
	P.later(g, e, CRAB.sc_at, func(g2, e2): _scissors(g2, e2))

## 문 예고가 시작되고 조금 뒤부터 닫혀 있는 동안은 노리는 거품을 쉰다: 틈으로 거품이 몰려 피할 길이 막히지 않게
static func _gate_busy(g, e) -> bool:
	var t0: float = e.v.get("gate_at", -99.0)
	return e.t > t0 + CRAB.rest0 and e.t < t0 + CRAB.rest1

## 문이 닫히는 순간 문(물) 자리에 있던 탄은 물살에 쓸려 사라진다: 틈 밖의 거품이 문이 열린 뒤 그대로 덮치지 않게.
## inside(x, y) 가 참인 자리가 문이다
## 이름(tag) 붙은 탄(겹의 딱총 거품)은 쓸리지 않는다
static func _wash(g, inside: Callable) -> void:
	for b in g.bul:
		if not b.dead and b.tag == "" and inside.call(b.x, b.y): g.clear_bullet(b)

## 문 틈 (세로 문의 가로 폭, 가로 문의 세로 폭). 임시값. 완화: 54×50 → 68×62 (기체 그림 폭 32 가 거품 줄 양옆에 들어가게)
const CRAB_GAP := Vector2(68.0, 62.0)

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
## 문 두 번에 한 번, 문 예고가 비칠 때(L1_at) 노린다: 터지는 때가 문이 열린 뒤라, 틈에 갇힌 동안 발밑에서 터지지 않는다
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
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["집게 수문", "겹친 수문"],
		"phases": [func(g, e): crabgate_1(g, e), func(g, e): crabgate_2(g, e)],
		"layers": [func(g, e): crabgate_l1(g, e)]},
]
