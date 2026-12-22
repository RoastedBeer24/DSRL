# 히든 구역: 꽃이 지지 않는 뜰. 보스 러시 전용 히든 보스 아홉꼬리의 대무녀 와카모.
# 풍류의 세계의 전 무녀. 차원을 들여다보다 균열에 침식되어, 흠 없이 완벽한 강함만 좇는다. 코하쿠의 어머니 (docs/STORY.md 와카모 항목).
# 보스 러시에서만 나온다: 러시의 마지막 갈림길에서 근원 대신 고르는 카드 (index.gd hidden_open 의 rush_only). 일반 판·코옵 일반 판에는 없다.
# 그림말: **흠 없는 손길.** 늘 웃는 얼굴로 꽃을 꽂듯 탄을 꽂고, 자르고, 속인다. 모든 패턴은 좌우가 꼭 맞는다(속임수 페이즈만 빼고).
# 1 이케바나: 침봉 바늘이 좌우 대칭 격자로 꽂혔다가 매화로 피어 흩어진다 + 금 가위로 친 가지(비스듬한 탄 줄, 좌우 대칭)
# 2 여우불 기만: 여우불 아홉 가운데 몇만 진짜(그림자가 있다). 가짜는 닿기 전에 흩어진다. 분신 둘과 자리를 바꾸고, 그림자가 있는 것만 진짜다
# 3 아홉 꼬리: 꼬리 아홉이 부채꼴 광선으로 내리친다. 빠진 두 줄기(틈)가 차례로 돈다 + 꼬리 끝 여우불 고리
# 4 흠 없는 강함: 무녀의 기술을 완벽하게 — 부적 줄(멈췄다가 하나씩 노린다), 결계(기체를 둘러싸고 조여 든다, 한쪽이 열려 있다), 방울(고리 둘)
# 바닥: 들여다본 것(머리 위 차원의 틈에서 다른 차원 조각이 맞도는 나선으로 쏟아진다 + 침봉)
# 색은 은백·금·옅은 남·청백 여우불·보라. 수치는 모두 임시값.
# 그림: 침봉(wakamo-kenzan)·동백(wakamo-camellia)은 PixelLab 도트(assets/bosses). 이펙트는 전용 pixelfx(wk-*: fx/dsrl)와 공용(efx-*).
# 코옵: 분신 자리는 보스 x 로, 여우불 진짜/가짜·침봉은 탄 이름(tag)으로 그리므로 게스트도 같은 그림을 그린다.
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

var id := "wakamo_garden"
var name := "꽃이 지지 않는 뜰"
var final := true
## rush_only: 보스 러시의 마지막 갈림길에서만 (조건 없음). 일반 판에는 나오지 않는다
var hidden := {"rush_only": true}
var music := "boss-wakamo"
var bg := ["0a0818", "1a1838", "3a3a6a", "e8c060"]
var enemies := {}

var fork := {"name": "꽃이 지지 않는 뜰", "col": "c8d0ff", "orbs": ["eef6ff", "9fd8ff"],
	"hint": "시뮬레이션의 끝자락에 기록에 없는 뜰이 있다. 꽃이 지지 않는다.",
	"hint_known": "은백 꼬리 아홉의 무녀가 꽃을 꽂고 있다. 웃는 얼굴로 손님을 기다린다."}

const SIL := "f4f0ff"     # 은백 (머리·꼬리·옷)
const GOLD := "e8c060"    # 금 (자수·가위·비녀)
const IND := "6a74c0"     # 옅은 남 (하카마)
const FOX := "9fd8ff"     # 청백 여우불 (보스 색)
const VIO := "b08cff"     # 꼬리 끝 보라

const K := {
	"y": 96.0, "bob": 3.0, "sway": 18.0,
	# 이케바나: 침봉 (5칸·6칸 번갈아, 세 줄)
	"kz_first": 1.4, "kz_iv": 4.6, "kz_dx": 44.0, "kz_rows": [168.0, 208.0], "kz_sp": 240.0, "kz_bloom": 1.5, "kz_n": 5, "kz_bsp": 44.0,
	# 가지 치기
	"ct_first": 3.2, "ct_iv": 3.4, "ct_warn": 0.55, "ct_n": 11, "ct_sp0": 52.0, "ct_dsp": 11.0,
	# 여우불 기만
	"ff_first": 1.2, "ff_iv": 3.6, "ff_r": 52.0, "ff_real": 3, "ff_wait": 1.0, "ff_sp": 112.0, "ff_vanish": 0.42,
	"cl_iv": 2.3, "cl_n": 7, "cl_spread": 0.9, "cl_sp": 92.0, "cl_vanish": 0.5,
	# 아홉 꼬리
	"tl_first": 1.6, "tl_iv": 2.6, "tl_spread": 0.6, "tl_w": 24.0, "tl_warn": 1.0, "tl_life": 0.6,
	"tr_iv": 1.7, "tr_n": 20, "tr_sp": 58.0,
	# 흠 없는 강함
	"ta_first": 1.0, "ta_iv": 4.2, "ta_n": 9, "ta_y": 150.0, "ta_sp": 150.0, "ta_hold": 0.5, "ta_step": 0.12,
	"ba_first": 3.0, "ba_iv": 5.2, "ba_r": 96.0, "ba_n": 30, "ba_gap": 5, "ba_sp": 30.0, "ba_ghost": 0.75,
	"be_first": 2.2, "be_iv": 3.1, "be_n": 22, "be_sp": 66.0,
	# 들여다본 것
	"lo_iv": 0.2, "lo_rot": 0.27, "lo_arms": 3, "lo_sp": 64.0, "lo_kz": 5.0,
}
const RIFT_DY := -40.0   # 틈은 머리 위

## PixelLab 그림 (처음 쓸 때 읽는다)
static var _tx := {}
static func _tex(n: String) -> Texture2D:
	if not _tx.has(n):
		var f := "res://assets/bosses/wakamo-%s.png" % n
		_tx[n] = load(f) if ResourceLoader.exists(f) else null
	return _tx[n]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

static func scissors(e) -> Vector2:   # 오른손(화면 왼쪽)의 금 가위
	return Vector2(e.x - 26.0, e.y + 14.0)

static func hover(g, e) -> void:
	e.v.pos = Vector2(g.W / 2 + sin(e.t * 0.4) * K.sway, K.y + sin(e.t * 1.1) * K.bob)
	e.v.move_k = 2.0

# ══ 이케바나
## 침봉: 보스에서 바늘이 날아가 좌우 대칭 격자에 꽂히고, 잠시 뒤 매화로 피어 흩어진다
static func kenzan(g, e) -> void:
	g.boss_attack(e)
	e.v.kn = int(e.v.get("kn", 0)) + 1
	var tag: String = "kz%d" % e.v.kn
	var xs: Array = [0.0, -K.kz_dx, K.kz_dx, -2.0 * K.kz_dx, 2.0 * K.kz_dx] if e.v.kn % 2 else [-0.5 * K.kz_dx, 0.5 * K.kz_dx, -1.5 * K.kz_dx, 1.5 * K.kz_dx, -2.5 * K.kz_dx, 2.5 * K.kz_dx]
	for ry in K.kz_rows:
		for dx in xs:
			var to := Vector2(g.W / 2.0 + dx, ry)
			var d: Vector2 = to - Vector2(e.x, e.y)
			g.shoot(e.x, e.y, d.angle(), K.kz_sp, "pin:gold", {"halt": d.length() / K.kz_sp, "hold": 99.0, "tag": tag})
	g.sfx("tick", 0.08, 0.4, true)
	P.later(g, e, K.kz_bloom, func(g2, _e2):
		g2.sfx("pop", 0.08, 0.45, true)
		for b in g2.bul:
			if not b.dead and b.tag == tag: g2.efx("wk-bloom", b.x, b.y)
		g2.morph(tag, {"split": K.kz_n, "spread": TAU * (K.kz_n - 1) / K.kz_n, "kind": "petal:pink", "sp": K.kz_bsp, "ntag": ""}))

## 가지 치기: 금 가위가 닫히면 비스듬한 가지(탄 줄)가 좌우 대칭으로 뻗는다. 줄의 끝일수록 빠르다
static func cut(g, e) -> void:
	e.v.cn = int(e.v.get("cn", 0)) + 1
	var a0: float = [0.42, 0.68, 0.94][e.v.cn % 3]
	var o := Vector2(e.x, e.y + 10.0)
	for sd in [-1.0, 1.0]:
		P.warn_line(g, o.x, o.y, P.DOWN + sd * a0, K.ct_warn, 4.0, GOLD, 260.0)
	g.efx("wk-snip", scissors(e).x - e.x, scissors(e).y - e.y, {"follow": e.id, "sc": 1.2})
	P.later(g, e, K.ct_warn, func(g2, e2):
		g2.sfx("dash", 0.1, 0.35, true)
		var o2 := Vector2(e2.x, e2.y + 10.0)
		for sd in [-1.0, 1.0]:
			for i in K.ct_n:
				g2.shoot(o2.x, o2.y, P.DOWN + sd * a0, K.ct_sp0 + K.ct_dsp * i, "rice:gold" if i % 3 else "petal:gold"))

# ══ 여우불 기만
## 여우불 아홉: 보스 둘레 부채꼴에 멈춰 서고, 함께 기체를 노린다. 진짜(ffr)만 그림자가 있고, 가짜(fff)는 곧 흩어진다
static func foxfires(g, e) -> void:
	g.boss_attack(e)
	e.v.fx = int(e.v.get("fx", 0)) + 1
	var tr: String = "ffr%d" % e.v.fx
	var tf: String = "fff%d" % e.v.fx
	var real: Array = []
	while real.size() < K.ff_real:
		var r: int = g.rng.randi() % 9
		if not real.has(r): real.append(r)
	for i in 9:
		var th: float = PI * 0.12 + PI * 0.76 * i / 8.0
		var to := Vector2(e.x, e.y) + Vector2(cos(th), sin(th) * 0.8) * K.ff_r * (1.0 + 0.2 * (i % 2))
		var d: Vector2 = to - Vector2(e.x, e.y)
		g.shoot(e.x, e.y, d.angle(), 160.0, "flame:white", {"halt": d.length() / 160.0, "hold": 99.0, "tag": tr if real.has(i) else tf, "ghost": 0.3})
	g.sfx("warn", 0.2, 0.3, true)
	P.later(g, e, K.ff_wait, func(g2, _e2):
		g2.morph(tr, {"aim": true, "sp": K.ff_sp, "ntag": "ffs"})
		g2.morph(tf, {"aim": true, "sp": K.ff_sp}))
	P.later(g, e, K.ff_wait + K.ff_vanish, func(g2, _e2):
		for b in g2.bul:
			if not b.dead and b.tag == tf: g2.efx("efx-pop-blue", b.x, b.y, {"sc": 0.7})
		g2.morph(tf, {"split": 0}))

## 분신 자리: 세 자리 가운데 보스가 있지 않은 두 곳 (보스 x 로 정하므로 게스트도 같다)
static func slots(g) -> Array:
	return [g.W * 0.22, g.W * 0.5, g.W * 0.78]

static func clone_xs(g, e) -> Array:
	var r: Array = []
	var best := 0
	var s: Array = slots(g)
	for i in 3:
		if absf(s[i] - e.x) < absf(s[best] - e.x): best = i
	for i in 3:
		if i != best: r.append(s[i])
	return r

## 자리 바꾸기 + 부채: 진짜는 진짜 탄, 분신은 곧 흩어지는 탄(fff)을 똑같이 쏜다
static func clones(g, e) -> void:
	var s: Array = slots(g)
	var cur := 0
	for i in 3:
		if absf(s[i] - e.x) < absf(s[cur] - e.x): cur = i
	var nx: int = (cur + 1 + g.rng.randi() % 2) % 3
	e.v.slot = nx
	g.efx("efx-dokkaebi-poof-blue", 0.0, 0.0, {"follow": e.id, "sc": 1.2})
	P.later(g, e, 0.7, func(g2, e2):
		g2.boss_attack(e2)
		var all: Array = [Vector2(e2.x, e2.y + 6.0)]
		for cx in clone_xs(g2, e2): all.append(Vector2(cx, e2.y + 6.0))
		for k in all.size():
			var o: Vector2 = all[k]
			var tp = g2.target_for(o.x, o.y)
			var a: float = (Vector2(tp.x, tp.y) - o).angle()
			P.fan(g2, {"x": o.x, "y": o.y}, a, K.cl_n, K.cl_spread, K.cl_sp, "soul:blue", {} if k == 0 else {"tag": "fffc"})
		P.later(g2, e2, K.cl_vanish, func(g3, _e3):
			for b in g3.bul:
				if not b.dead and b.tag == "fffc": g3.efx("efx-pop-blue", b.x, b.y, {"sc": 0.6})
			g3.morph("fffc", {"split": 0})))

static func move_slot(g, e) -> void:
	var s: Array = slots(g)
	var i: int = int(e.v.get("slot", 1))
	e.v.pos = Vector2(s[i], K.y + sin(e.t * 1.1) * K.bob)
	e.v.move_k = 4.0

# ══ 아홉 꼬리
## 꼬리 아홉: 부채꼴 광선. 빠진 두 줄기(틈)가 0,2,4,6,7,5,3,1 차례로 돈다
static func tails(g, e) -> void:
	g.boss_attack(e)
	e.v.tn = int(e.v.get("tn", 0)) + 1
	var seq := [0, 2, 4, 6, 7, 5, 3, 1]
	var gp: int = seq[e.v.tn % seq.size()]
	var o := Vector2(e.x, e.y + 22.0)
	for i in 9:
		if i == gp or i == gp + 1: continue
		var a: float = P.DOWN + (float(i) / 8.0 - 0.5) * 2.0 * K.tl_spread
		g.beam(o.x, o.y, a, {"warn": K.tl_warn, "life": K.tl_life, "width": K.tl_w, "len": 640.0, "color": SIL if i % 2 else VIO})
	g.sfx("warn", 0.2, 0.3, true)
	P.later(g, e, K.tl_warn, func(g2, e2):
		g2.efx("efx-flash-violet", 0.0, 22.0, {"follow": e2.id, "sc": 1.2})
		for i in 9:
			var a: float = P.DOWN + (float(i) / 8.0 - 0.5) * 2.0 * K.tl_spread
			g2.efx("wk-foxfire", cos(a) * 60.0, 22.0 + sin(a) * 60.0, {"follow": e2.id, "dur": K.tl_life}))

## 꼬리 끝 여우불 고리: 보스 둘레에서 퍼지는 고리 (도는 방향이 번갈아 바뀐다)
static func tail_ring(g, e) -> void:
	e.v.rn = int(e.v.get("rn", 0)) + 1
	P.ring(g, e, K.tr_n, K.tr_sp, float(e.v.rn) * 0.37, "orb:violet" if e.v.rn % 2 else "soul:blue")

# ══ 흠 없는 강함
## 부적 줄: 위쪽 한 줄에 부적이 좌우 대칭으로 멈춰 서고, 가운데부터 차례로 기체를 노려 날아간다
static func talismans(g, e) -> void:
	g.boss_attack(e)
	for i in K.ta_n:
		var u: float = float(i) / (K.ta_n - 1) - 0.5
		var to := Vector2(g.W / 2.0 + u * (g.W - 40.0), K.ta_y + absf(u) * 30.0)
		var d: Vector2 = to - Vector2(e.x, e.y)
		var t0: float = d.length() / K.ta_sp
		g.shoot(e.x, e.y, d.angle(), K.ta_sp, "ofuda:white" if i % 2 else "tal:gold", {"halt": t0, "hold": K.ta_hold + absf(u) * 2.0 * K.ta_step * (K.ta_n - 1) / 2.0, "halt_aim": true})
	g.efx("efx-youkai-ofuda-fan", 0.0, 0.0, {"follow": e.id, "sc": 1.3})
	g.sfx("tick", 0.08, 0.4, true)

## 결계: 기체를 둘러싼 고리가 맺혔다가(맞지 않음) 안으로 조여 든다. 한쪽(다섯 발)이 열려 있다
static func barrier(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clampf(tp.x, 40.0, g.W - 40.0), clampf(tp.y, 200.0, g.H - 50.0))
	var off: float = g.rng.randf() * TAU
	for i in K.ba_n:
		if i < K.ba_gap: continue
		var th: float = off + TAU * i / K.ba_n
		var p: Vector2 = c + Vector2.from_angle(th) * K.ba_r
		g.shoot(p.x, p.y, th + PI, K.ba_sp, "glyph:gold" if i % 2 else "tal:white", {"ghost": K.ba_ghost})
	g.efx("wk-barrier", c.x, c.y, {"sc": 2.1})
	g.sfx("warn", 0.2, 0.3, true)

## 방울: 두 겹 고리 (반 칸 비껴)
static func bell(g, e) -> void:
	g.efx("efx-clockwork-bell", 0.0, 10.0, {"follow": e.id, "sc": 1.0})
	g.sfx("tick", 0.08, 0.5, true)
	var off: float = g.rng.randf() * TAU
	P.ring(g, e, K.be_n, K.be_sp, off, "orb:gold")
	P.later(g, e, 0.3, func(g2, e2): P.ring(g2, e2, K.be_n, K.be_sp * 0.85, off + PI / K.be_n, "big:cyan"))

# ══ 들여다본 것
## 바닥: 머리 위 차원의 틈에서 다른 차원 조각이 맞도는 나선으로 쏟아진다 + 침봉
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	hover(g, e)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 2.0})
		g.efx("efx-rift-tear", 0.0, RIFT_DY, {"follow": e.id, "sc": 1.4})
		g.efx("wk-rift", 0.0, RIFT_DY, {"follow": e.id, "sc": 1.2, "a": 0.9, "under": true, "dur": 600.0})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["kz"] = 2.0
	if P.tick(g, e, "lo", K.lo_iv):
		e.v.la = float(e.v.get("la", 0.0)) + K.lo_rot
		var o := Vector2(e.x, e.y + RIFT_DY)
		var kinds := ["shard:violet", "shard:cyan", "star:pink"]
		for i in K.lo_arms:
			var th: float = e.v.la + TAU * i / K.lo_arms
			var th2: float = -e.v.la + TAU * (i + 0.5) / K.lo_arms
			if sin(th) > -0.4: g.shoot(o.x, o.y, th, K.lo_sp, kinds[i % 3])
			if sin(th2) > -0.4: g.shoot(o.x, o.y, th2, K.lo_sp * 0.85, "crystal:blue")
	if P.tick(g, e, "kz", K.lo_kz): kenzan(g, e)
	return true

var boss := {
	"id": "wakamo", "name": "와카모", "title": "아홉꼬리의 대무녀", "color": FOX, "music": "boss-wakamo",
	"music_phase": {2: "boss-wakamo-2"},   # 아홉 꼬리부터 두 번째 곡
	# 페이즈별 체력: 다른 히든 보스와 같은 급 (임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000,
	"phase_names": ["이케바나", "여우불 기만", "아홉 꼬리", "흠 없는 강함"],
	"phases": [
		# 1) 이케바나: 침봉 + 가지 치기
		func(g, e):
			P.run_later(g, e)
			hover(g, e)
			if not e.cd.has("kz"): e.cd["kz"] = K.kz_first
			if P.tick(g, e, "kz", K.kz_iv): kenzan(g, e)
			if not e.cd.has("ct"): e.cd["ct"] = K.ct_first
			if P.tick(g, e, "ct", K.ct_iv): cut(g, e),
		# 2) 여우불 기만: 여우불 아홉(진짜는 그림자) + 분신과 자리 바꾸기
		func(g, e):
			P.run_later(g, e)
			move_slot(g, e)
			if not e.cd.has("ff"): e.cd["ff"] = K.ff_first
			if P.tick(g, e, "ff", K.ff_iv): foxfires(g, e)
			if not e.cd.has("cl"): e.cd["cl"] = 2.6
			if P.tick(g, e, "cl", K.cl_iv * 1.6): clones(g, e),
		# 3) 아홉 꼬리: 부채꼴 꼬리 광선(틈이 돈다) + 여우불 고리
		func(g, e):
			P.run_later(g, e)
			hover(g, e)
			if not e.cd.has("tl"): e.cd["tl"] = K.tl_first
			if P.tick(g, e, "tl", K.tl_iv): tails(g, e)
			if not e.cd.has("tr"): e.cd["tr"] = 0.8
			if P.tick(g, e, "tr", K.tr_iv): tail_ring(g, e),
		# 4) 흠 없는 강함: 부적 줄 + 결계 + 방울 + 가끔 침봉·꼬리. 바닥은 들여다본 것
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			hover(g, e)
			if not e.cd.has("ta"): e.cd["ta"] = K.ta_first
			if P.tick(g, e, "ta", K.ta_iv): talismans(g, e)
			if not e.cd.has("ba"): e.cd["ba"] = K.ba_first
			if P.tick(g, e, "ba", K.ba_iv): barrier(g, e)
			if not e.cd.has("be"): e.cd["be"] = K.be_first
			if P.tick(g, e, "be", K.be_iv): bell(g, e)
			if not e.cd.has("tl"): e.cd["tl"] = 7.0
			if P.tick(g, e, "tl", K.tl_iv * 3.4): tails(g, e),
	],
	"draw_back": func(c, g, e): draw_back(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출 (한 번씩)
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
	match e.phase:
		1:   # 여우불 기만: 둘레에 여우불이 켜진다
			for i in 6:
				var th: float = TAU * i / 6.0
				g.efx("wk-foxfire", cos(th) * 40.0, sin(th) * 30.0, {"follow": e.id, "dur": 1.2})
			g.efx("efx-youkai-foxfire-ring", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
		2:   # 아홉 꼬리: 꼬리가 펼쳐지며 보랏빛이 터진다
			g.efx("efx-fantasy-star-burst-pink", 0.0, 20.0, {"follow": e.id, "sc": 1.6})
			g.efx("efx-youkai-foxfire-ring-violet", 0.0, 10.0, {"follow": e.id, "sc": 1.8})
		3:   # 흠 없는 강함: 결계가 맺히고 금빛이 번쩍인다
			g.efx("wk-barrier", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 1.8})
			g.sfx("boom", 0.3, 0.5, true)

# ══ 연출 (보기용. 호스트·게스트가 각자 그린다)
static func _tex_at(c: CanvasItem, n: String, ctr: Vector2, sc: float, col: Color) -> void:
	var tx := _tex(n)
	if tx == null: return
	var sz: Vector2 = tx.get_size() * sc
	c.draw_texture_rect(tx, Rect2((ctr - sz / 2.0 + D.off).round(), sz), false, col)

static func _shadow(c: CanvasItem, p: Vector2, rx: float, a: float) -> void:
	var pts := PackedVector2Array()
	for i in 16: pts.append(p + D.off + Vector2(cos(i * TAU / 16.0) * rx, sin(i * TAU / 16.0) * rx * 0.35))
	c.draw_colored_polygon(pts, Color(0.02, 0.02, 0.08, a))

## 몸 뒤: 발치의 침봉(이케바나), 분신(여우불 기만, 그림자 없음), 진짜 몸의 그림자
static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	if e.phase == 0:
		_tex_at(c, "kenzan", Vector2(e.x + 30.0, e.y + 50.0), 0.5, Color(1, 1, 1, 0.9 * a))
	if e.phase == 1 and e.state == "fight":
		var k: float = clampf(_tm(g, e) / 0.8, 0.0, 1.0)
		_shadow(c, Vector2(e.x, e.y + 62.0), 22.0, 0.55 * a * k)
		var B: Dictionary = g.A.bosses[e.def.id].sheet
		var src: Rect2 = g.A.boss_src(B, g.boss_frame(e))
		var ds: Vector2 = g.A.boss_size(B)
		for cx in clone_xs(g, e):
			var fl: float = 0.42 + 0.06 * sin(g.time * 7.0 + cx)
			c.draw_texture_rect_region(B.tex, Rect2(Vector2(roundf(cx - ds.x / 2.0), roundf(e.y - ds.y / 2.0)) + D.off, ds), src, Color(0.7, 0.85, 1.3, fl * a * k))

## 몸 앞(탄 위): 침봉 바늘 둘레에 맺히는 동백 봉오리, 진짜 여우불의 그림자
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	for b in g.bul:
		if b.dead: continue
		if b.tag.begins_with("kz") and b.halt > 0.0 and b.t >= b.halt:
			var k: float = clampf((b.t - b.halt) / maxf(K.kz_bloom - b.halt, 0.1), 0.0, 1.0)
			_tex_at(c, "camellia", Vector2(b.x, b.y), 0.06 + 0.12 * k, Color(1, 1, 1, 0.35 + 0.4 * k))
		elif b.tag.begins_with("ffr") or b.tag == "ffs":
			_shadow(c, Vector2(b.x, b.y + 11.0), 6.0, 0.75)
