# 니힐의 4페이즈 '공허 개화': 하늘이 버티지 못하고 차원이 turn 초마다 계속 바뀐다. 열리는 곳은 히든 보스들의 하늘이고,
# 그때마다 배경이 그 하늘로 물들며 니힐 뒤에 그 보스의 그림자가 서서 제 패턴을 한 번 쓴다 (사용자 확정).
# 바닥(체력 12% 아래) '종막'에서는 그 위로, 2·3페이즈에 열었던 차원의 보스 하나가 옆 균열에서 무작위로 함께 나온다 (사용자 확정).
# 순서는 일곱을 섞은 주머니에서 하나씩 (한 바퀴 돌기 전에는 되풀이하지 않고, 바퀴가 바뀔 때도 바로 이어 나오지 않는다).
# 패턴은 히든 보스 파일의 함수를 그대로 부른다. 수치도 그쪽 K 를 따른다. 여기 F 는 박자뿐이다 (전부 임시값).
# 지금 열린 하늘은 보이지 않는 표시 광선 "x-nhdim"(len = SRC 순번), 옆 균열의 메아리는 "x-nhecho:<세계>:<보스>"(len = 좌우 번호)로 나른다:
# 배경(dim_now)·그림자를 호스트·게스트가 같은 광선을 보고 정한다.
# 새 히든 보스를 넣으면 SRC 와 _cast 에도 넣는다 (scripts/check-nihil-echo.gd 가 빠진 보스를 찾는다).
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const RY = preload("res://game/content/worlds/rift_youkai.gd")
const RS = preload("res://game/content/worlds/rift_scifi.gd")
const RD = preload("res://game/content/worlds/rift_dragon.gd")
const RF = preload("res://game/content/worlds/rift_forest.gd")
const HS = preload("res://game/content/worlds/high_shelf.gd")
const WG = preload("res://game/content/worlds/wakamo_garden.gd")
const DS = preload("res://game/content/worlds/desire_sky.gd")
const INDEX := "res://game/content/index.gd"

# [세계 id, 히든 보스 id]
const SRC := [
	["rift_youkai", "kohaku_rift"], ["rift_scifi", "cyan_rift"], ["rift_dragon", "ouroboros_rift"],
	["rift_forest", "vedrfolnir_rift"], ["high_shelf", "siferbia"], ["wakamo_garden", "wakamo"],
	["desire_sky", "pasun"],
]

# calm 첫 차원이 열리기 전의 고요(페이즈 시작, 종막 시작), turn 한 차원의 길이, cast 열린 뒤 패턴이 나오기까지,
# 니힐 자신의 두 갈래 공허 나선: va_from~va_to 동안만 sp_iv(페이즈 시작 → 체력 0) 간격으로,
# 종막의 옆 균열: ec_show 균열이 벌어지기 시작, ec_at 기술을 쓰는 때, ec_life 닫히기까지
const F := {"calm": [0.4, 1.3], "turn": 4.0, "cast": 0.5, "va_from": 1.0, "va_to": 3.5, "sp_iv": [0.30, 0.22], "sp_rot": 0.23, "sp": 72.0,
	"ec_show": 0.4, "ec_at": 1.2, "ec_life": 1.6}
const LOW := 0.12

## echo_src·solo·trail·echo·echo_at 은 rift.gd 의 메아리 목록과 함수 (서로 preload 할 수 없어 받아 쓴다)
static func step(g, e, echo_src: Dictionary, solo: Array, trail: Callable, echo: Callable, echo_at: Callable) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 100.0)
	RY.trail_rec(g, e)         # 구미 추격이 되짚을 길
	RF.watch(g, e, false)      # 베드르폴니르가 읽을 빠르기
	trail.call(g, e)           # 메아리 발자국이 되짚을 길
	var low: bool = e.hp / e.mx < LOW
	if not e.v.has("fl0") or (low and not e.v.has("fl_low")):
		e.v.fl0 = e.pt
		e.v.nh_n = -1
		e.v["_q"] = []
		if low: e.v.fl_low = true
		g.boss_attack(e)
		if low: g.clear_ring(e.x, e.y, 320.0, 1.7)   # 공허가 피며 화면의 탄을 거둔다
		g.efx("efx-rift-bloom", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 2.0})
		g.efx("efx-mirabel-crack", e.x, e.y, {"sc": 2.4, "col": "e0b0ff", "under": true})   # 이펙트: 하늘이 거울처럼 금 간다
		g.efx("efx-rift-exhale", e.x, e.y, {"sc": 1.6})
	var ft: float = e.pt - e.v.fl0 - F.calm[1 if low else 0]
	if ft < 0.0: return
	var n: int = int(ft / F.turn)
	if int(e.v.get("nh_n", -1)) != n:
		e.v.nh_n = n
		_open(g, e, _next(g, e))
		if low: _side(g, e, n, echo_src, solo, echo, echo_at)
	var u: float = ft - n * F.turn
	if u < F.va_from or u > F.va_to: return
	var mk: Array = g.phase_marks(e.def)
	var hk: float = clampf(1.0 - e.hp / e.mx / (1.0 - mk[3]), 0.0, 1.0)
	if P.tick(g, e, "nh_s", lerpf(F.sp_iv[0], F.sp_iv[1], hk)):
		e.v.nh_a = float(e.v.get("nh_a", 0.0)) + F.sp_rot * (1.0 if n % 2 == 0 else -1.0)
		for k in 2: g.shoot(e.x, e.y, e.v.nh_a + k * PI, F.sp, "void:violet")

## 종막: 앞서 연 차원의 보스 하나가 옆 균열에서 함께 나온다. 안전한 자리가 몇 곳뿐인 기술(solo)은 히든 보스와 겹치면 피할 길이 없어 뺀다
static func _side(g, e, n: int, echo_src: Dictionary, solo: Array, echo: Callable, echo_at: Callable) -> void:
	var ds: Array = e.dims.filter(func(w): return echo_src.has(w))
	if ds.is_empty(): return
	var wid: String = ds[g.rng.randi() % ds.size()]
	var ids: Array = echo_src[wid].filter(func(b): return not solo.has(b) and b != e.v.get("ec_last", ""))
	if ids.is_empty(): return
	var bid: String = ids[g.rng.randi() % ids.size()]
	e.v.ec_last = bid
	P.later(g, e, F.ec_show, func(g2, _e2):
		g2.beam(-40.0, -40.0, 0.0, {"warn": F.ec_at - F.ec_show + F.ec_life, "life": 0.0, "width": 1.0, "len": float(n % 2), "style": "x-nhecho:%s:%s" % [wid, bid], "noflash": true}))
	P.later(g, e, F.ec_at, func(g2, e2): echo.call(g2, e2, [wid, bid], echo_at.call(g2, n)))

## 주머니에서 다음 히든 보스를 꺼낸다 (시험·검사는 e.v.fforce 로 하나만)
static func _next(g, e) -> int:
	if e.v.has("fforce"): return e.v.fforce
	if not e.v.has("bag") and e.get("dims"):   # 처음은 페이즈가 바뀔 때 이미 열린 하늘 (dims 맨 끝)
		for i in SRC.size():
			if SRC[i][0] == e.dims[-1]:
				var rest: Array = range(SRC.size()).filter(func(x): return x != i)
				_shuffle(g, rest)
				e.v.bag = rest
				e.v.flast = i
				return i
	var bag: Array = e.v.get("bag", [])
	if bag.is_empty():
		bag = range(SRC.size())
		_shuffle(g, bag)
		if bag[0] == int(e.v.get("flast", -1)): bag.append(bag.pop_front())
	var k: int = bag.pop_front()
	e.v.bag = bag
	e.v.flast = k
	return k

static func _shuffle(g, a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j: int = g.rng.randi() % (i + 1)
		var t = a[i]; a[i] = a[j]; a[j] = t

## 차원이 바뀐다: 앞 차원의 남은 예약과 탄을 거두고, 그 하늘의 빛으로 균열이 터진 뒤 패턴이 나온다
static func _open(g, e, k: int) -> void:
	e.v["_q"] = []
	var col: String = load(INDEX).world(SRC[k][0]).bg[3]
	g.beam(-40.0, -40.0, 0.0, {"warn": F.turn + 0.05, "life": 0.0, "width": 1.0, "len": float(k), "style": "x-nhdim", "noflash": true})
	g.clear_ring(e.x, e.y, 620.0, 0.9)
	g.efx("efx-rift-tear", e.x, e.y + 6.0, {"rot": PI / 2, "sc": 2.4, "sp": 1.1, "col": col})
	g.efx("efx-rift-bloom-white", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.7, "col": col})
	g.efx("efx-rift-exhale", e.x, e.y + 6.0, {"sc": 1.8, "col": col})
	g.sfx("warn", 0.3, 0.35, true)
	g.shake = maxf(g.shake, 0.35)
	var alt: bool = e.v.falt if e.v.has("falt") else g.rng.randf() < 0.5
	P.later(g, e, F.cast, func(g2, e2): _cast(g2, e2, SRC[k][1], alt))

## 히든 보스의 패턴 한 토막 (alt 는 두 갈래 중 하나). 광선은 모두 turn 안에 끝나게 짠다
static func _cast(g, e, bid: String, alt: bool) -> void:
	g.boss_attack(e)
	match bid:
		"kohaku_rift":   # 구미 추격 + 갈래 부적 / 아홉 꼬리 여우불 + 갈래 부적
			if alt:
				RY.nine_tails(g, e)
				P.later(g, e, 1.5, func(g2, e2): RY.nine_tails(g2, e2))
			else: RY.tails(g, e)
			P.later(g, e, 0.9, func(g2, e2): RY.split_charm(g2, e2))
		"cyan_rift":   # 삭제 두 번 + 드론 포착 / 드래그 앤 드롭 + 드론 포착
			if alt:
				RS.drag_block(g, e)
				P.later(g, e, 0.5, func(g2, e2): RS.drag_block(g2, e2))
			else:
				e.v.ek = [-1, 1][g.rng.randi() % 2]
				RS.erase(g, e)
				P.later(g, e, 1.6, func(g2, e2): RS.erase(g2, e2))
			for t in [0.7, 1.9]: P.later(g, e, t, func(g2, e2): RS.lock(g2, e2))
		"ouroboros_rift":   # 꼬리를 문 고리 + 숨결 / 되뱉기 + 숨결
			if alt:
				for t in [0.0, 1.1]: P.later(g, e, t, func(g2, e2): RD.spit(g2, e2))
				P.later(g, e, 0.7, func(g2, e2): RD.breath(g2, e2))
			else:
				RD.coil(g, e, RD.K.co_r)
				for t in [1.4, 2.4]: P.later(g, e, t, func(g2, e2): RD.breath(g2, e2))
		"vedrfolnir_rift":   # 모든 미래(세로) + 본다 / 실뜨기 → 모든 미래(가로)
			if alt:
				RF.cradle(g, e, 2)   # 뒤이어 한 줄만 안전한 띠가 오므로 실은 성기게
				P.later(g, e, 1.6, func(g2, e2): RF.all_futures(g2, e2, true))
			else:
				RF.all_futures(g, e, false)
				P.later(g, e, 1.9, func(g2, e2): RF.foresee(g2, e2, true))
		"siferbia":   # 손바닥 + 눈길 / 손가락 하나(이슬 셋) + 갈라지는 별
			if alt:
				for i in 3: P.later(g, e, i * 0.4, func(g2, e2): HS.flick(g2, e2, (i - 1) * 0.35))
				P.later(g, e, 1.6, func(g2, e2): HS.stars(g2, e2))
			else:
				HS.palm(g, e)
				P.later(g, e, 1.9, func(g2, e2): HS.gaze(g2, e2))
				P.later(g, e, 2.4, func(g2, e2): HS.stars(g2, e2))
		"wakamo":   # 이케바나 + 여우불 고리 / 아홉 꼬리 + 여우불 고리
			if alt:
				WG.tails(g, e)
				P.later(g, e, 1.9, func(g2, e2): WG.fox_ring(g2, e2))
			else:
				e.v.kn = int(e.v.get("kn", 0)) / 2 * 2   # 다음이 홀수 → 꽃 모양
				WG.ikebana(g, e)
				P.later(g, e, 1.7, func(g2, e2): WG.fox_ring(g2, e2))
		"pasun":   # 꽃비가 멈췄다 칼날로 / 환희 (빛나는 자리는 함정, 맨땅만 안전)
			if alt: DS.rapture(g, e)
			else:
				DS.petal_rain(g, e, 1 + g.rng.randi() % 2, 1.6, 0.11)
				P.later(g, e, 0.6, func(g2, e2): DS.black_flower(g2, e2))

# ══ 그리기 (보기용. 호스트·게스트가 각자 표시 광선을 보고)
## 지금 열린 하늘의 표시 광선 (없으면 null)
static func _now(g):
	var r = null
	for b in g.beams:
		if not b.dead and b.style == "x-nhdim" and (r == null or b.t < r.t): r = b
	return r

## 지금 열린 하늘의 세계 id. 없으면 "" (run.gd 가 배경으로 쓴다)
static func dim_now(g, _e) -> String:
	var b = _now(g)
	return "" if b == null else SRC[clampi(int(b.len), 0, SRC.size() - 1)][0]

## 몸 뒤: 큰 균열과 그 너머 히든 보스의 그림자 (열리며 떠오르고, 닫히기 전에 스러진다). lens·ghost 는 rift.gd 의 그리기 함수
static func draw_back(c: CanvasItem, g, e, lens: Callable, ghost: Callable) -> void:
	HS.marks(c, g)
	RD.marks(c, g)
	RF.marks(c, g)
	DS.marks(c, g)
	var b = _now(g)
	if b == null: return
	var s: Array = SRC[clampi(int(b.len), 0, SRC.size() - 1)]
	var w = load(INDEX).world(s[0])
	if w == null: return
	var k: float = clampf(b.t / 0.3, 0.0, 1.0) * clampf((F.turn - b.t) / 0.35, 0.0, 1.0)
	if k <= 0.0: return
	# 하늘 전체가 그 차원의 빛으로 번쩍 물들었다가 옅게 남는다
	c.draw_rect(Rect2(D.off, Vector2(g.W, g.H)), Color(Color(w.bg[3]), (0.07 + 0.3 * pow(maxf(0.0, 1.0 - b.t / 0.7), 2.0)) * k))
	var q := Vector2(e.x, e.y + 8.0)
	lens.call(c, g, q, 78.0 * k, 46.0 * k, w.bg, k)
	# 그림자는 니힐보다 크고 옅게, 조금 위에 선다 (니힐이 묻히지 않게)
	ghost.call(c, g, s[1], q - Vector2(0.0, 14.0), 0.5 * k, Color(w.bg[3]), b.t - F.cast, 1.55)

## 몸 앞: 히든 보스들의 예고 그림 (x- 표시 광선), 종막의 옆 균열. draw_echo·echo_at 은 rift.gd 의 것
static func draw_fx(c: CanvasItem, g, draw_echo: Callable, echo_at: Callable) -> void:
	for b in g.beams:
		if b.dead or not b.style.begins_with("x-nhecho:"): continue
		var w = load(INDEX).world(b.style.get_slice(":", 1))
		if w: draw_echo.call(c, g, w.bg, b.style.get_slice(":", 2), echo_at.call(g, int(b.len)), b.t + F.ec_show - F.ec_at)
	HS.marks_fx(c, g)
	RF.marks_fx(c, g)
	DS.marks_fx(c, g)
	var lit: Dictionary = RS.marks(c, g)
	for i in RS.DRONES.size():   # 포착 중인 드론만 비친다
		var k: float = lit.get(RS.DRONES[i], 0.0)
		if k > 0.0: RS._drone(c, g, RS.drone_at(g, i), k, minf(1.0, k * 4.0))
