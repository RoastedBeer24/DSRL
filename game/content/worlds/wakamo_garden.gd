# 히든 구역: 꽃이 지지 않는 뜰. 보스 러시 전용 히든 보스 아홉꼬리의 대무녀 와카모.
# 풍류의 세계의 전 무녀. 차원을 들여다보다 균열에 침식되어, 흠 없이 완벽한 강함만 좇는다. 코하쿠의 어머니 (docs/STORY.md 7.5).
# 보스 러시에서만 나온다: 러시의 마지막 갈림길에서 근원 대신 고르는 카드 (index.gd hidden_open 의 rush_only). 일반 판에는 없다.
# 그림말: **흠 없는 손길.** 늘 웃는 얼굴로 꽃을 꽂듯 탄을 꽂고, 자르고, 속인다.
# 1 이케바나: 한 박자씩 — 침봉 바늘이 기체 둘레 꽃 모양(또는 위쪽 한 줄)으로 꽂히고, 금 가위가 그 가운데를 가르며 매화 가지가 뻗는다.
#   가지는 도중에 잘려 꽃잎으로, 바늘은 바깥으로 매화 두 송이씩 핀다. 두 박자마다 동백이 통째로 떨어져 바닥 가까이서 흩어진다
# 2 여우불 기만: 여우의 시집가기 — 화면이 어두워지고 양옆 초롱 행렬에서 여우불이 줄지어 날아온다(셋에 하나만 진짜).
#   여우불 아홉이 둘레에 멈췄다가 차례로 노리고(진짜 셋), 분신 둘과 자리를 바꾸며 세 몸이 부채를 쏜다(분신 탄은 가짜).
#   진짜만 그림자가 있고, 가짜는 기체 코앞까지 와서야 흩어진다 — 그림자를 읽어야 피한다
# 3 아홉 꼬리: 꼬리 광선이 한 줄기씩 차례로 내리치며 부채꼴을 쓴다. 빠진 두 줄기(틈)는 금빛 예고선으로 먼저 보이고, 쓸 때마다 옮겨 가며 방향이 바뀐다.
#   광선이 지면 그 자리에 꼬리털이 흩날린다 + 여우불 고리
# 4 흠 없는 강함: 6초 박자 — 시메나와 결계(기체를 둘러싸고 조여 든다, 한쪽이 열림) → 부적 줄(멈췄다가 결계의 열린 쪽을 노린다) → 금 방울 세 번
# 바닥: 들여다본 것(머리 위 차원의 틈에서 다른 차원 조각이 맞도는 나선 + 침봉 꽃 + 가짜 섞인 여우불)
# 탄은 와카모 전용(침봉 바늘·매화·매화 꽃잎·동백·매화 가지·청백 여우불·부적·금 방울·시메나와 매듭·꼬리털: scripts/make-sprites.py).
#   바닥의 차원 조각만 다른 세계의 탄을 섞는다 (들여다본 차원들이 쏟아진다는 뜻)
# 연출: 몸 둘레를 도는 여우불 아홉, 흩날리는 꽃잎, 페이즈마다 자라는 발치의 꽃꽂이와 뜰의 빛깔, 시집가기 초롱 행렬, 전환 때 화면을 가로지르는 금 가위의 '싹둑', 바닥에서 광기 어린 빛.
# 색은 은백·금·옅은 남·청백 여우불·보라. 수치는 모두 임시값.
# 그림: 시트는 사용자 제공 그림을 줄여 몸이 니힐 크기(화면 약 58×66). 침봉(wakamo-kenzan)·동백(wakamo-camellia)은 PixelLab. 이펙트는 pixelfx(wk-*: fx/dsrl)와 공용(efx-*).
# 코옵: 분신 자리는 보스 x 로, 여우불 진짜/가짜·침봉은 탄 이름(tag)으로, 전환 연출은 e.st 로 그리므로 게스트도 같은 그림을 그린다.
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

var id := "wakamo_garden"
var name := "꽃이 지지 않는 뜰"
var final := true
## rush_only: 보스 러시의 마지막 갈림길에서만. 일반 판에는 나오지 않는다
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
	"y": 92.0, "bob": 3.0, "sway": 22.0,
	# 이케바나: 한 박자 = 침봉 꽂기 → 가위 → 잘린 자리에서 매화가 핀다
	"ik_first": 1.2, "ik_iv": 3.7, "kz_sp": 260.0, "kf_r1": 30.0, "kf_r2": 54.0, "row_n": 9, "row_dy": -70.0,
	"ik_cut": 1.15, "ik_snip": 0.45, "bl_sp": 40.0, "bl_spread": 0.5,
	"br_n": 7, "br_sp0": 92.0, "br_dsp": 16.0, "br_split": 0.95,
	"ts_every": 2, "ts_sp": 40.0, "ts_acc": 150.0, "ts_max": 170.0, "ts_fall": 1.1, "ts_n": 6, "ts_bsp": 58.0,
	# 여우불 기만: 여우의 시집가기
	"pr_iv": 0.3, "pr_sp": 86.0, "pr_real": 2,                 # 행렬 초롱에서: 둘 중 하나가 진짜
	"ff_first": 1.6, "ff_iv": 2.8, "ff_r": 40.0, "ff_real": 4, "ff_wait": 0.85, "ff_step": 0.09, "ff_sp": 142.0,
	"near": 30.0,                                              # 가짜가 흩어지는 거리 (기체에서)
	"cl_first": 2.6, "cl_iv": 3.1, "cl_n": 9, "cl_spread": 1.0, "cl_sp": 112.0,
	# 아홉 꼬리
	"tl_first": 1.4, "tl_iv": 2.6, "tl_spread": 0.62, "tl_w": 22.0, "tl_warn": 0.75, "tl_life": 0.4, "tl_step": 0.12,
	"fu_n": 4, "fu_sp": 30.0,                                  # 광선이 지면 꼬리털이 흩날린다
	"kr_iv": 1.9, "kr_n": 16, "kr_sp": 70.0,                   # 여우불 고리
	"kr1_iv": 3.0, "ff3_iv": 6.5, "ff4_iv": 5.0,               # 다른 페이즈에 겹치는 것: 1페이즈 여우불 고리, 3·4페이즈 여우불 아홉
	# 흠 없는 강함: cy_iv 초 박자
	"cy_iv": 5.4, "cy_first": 1.0,
	"ba_r": 92.0, "ba_n": 28, "ba_gap": 5, "ba_sp": 32.0, "ba_ghost": 0.75,
	"ta_at": 1.2, "ta_n": 9, "ta_y": 150.0, "ta_sp": 150.0, "ta_hold": 0.9, "ta_step": 0.1,
	"be_at": [3.3, 3.75, 4.2], "be_n": 18, "be_sp": 74.0,
	# 들여다본 것
	"lo_iv": 0.19, "lo_rot": 0.27, "lo_arms": 3, "lo_sp": 64.0, "lo_kz": 4.6, "lo_ff": 4.2,
}
const RIFT_DY := -30.0   # 틈은 머리 위
const PH_TINT := [Color(0, 0, 0, 0.0), Color(0.02, 0.03, 0.1, 0.38), Color(0.55, 0.3, 0.95, 0.08), Color(0.95, 0.78, 0.35, 0.05)]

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
	return Vector2(e.x - 14.0, e.y + 8.0)

static func hover(g, e) -> void:
	e.v.pos = Vector2(g.W / 2 + sin(e.t * 0.4) * K.sway, K.y + sin(e.t * 1.1) * K.bob)
	e.v.move_k = 2.0

## 기체 쪽 자리 (화면 안으로)
static func _aim_pt(g, e) -> Vector2:
	var tp = g.target_for(e.x, e.y)
	return Vector2(clampf(tp.x, 50.0, g.W - 50.0), clampf(tp.y, 200.0, g.H - 50.0))

## 보스에서 to 로 날아가 꽂히는 바늘 (날아가는 동안은 맞지 않는다). 핀 뒤 흩어질 방향 out 을 b.ang 에 남긴다
static func _needle(g, e, to: Vector2, tag: String) -> void:
	var d: Vector2 = to - Vector2(e.x, e.y)
	var t0: float = d.length() / K.kz_sp
	g.shoot(e.x, e.y, d.angle(), K.kz_sp, "wkpin:gold", {"halt": t0, "hold": 99.0, "tag": tag, "ghost": t0})

## 가짜 여우불(fff…)이 기체 코앞에 오면 흩어진다 (호스트만)
static func fakes(g) -> void:
	if not g.auth: return
	var gone: Array = []
	for b in g.bul:
		if b.dead or not b.tag.begins_with("fff") or gone.has(b.tag): continue
		var tp = g.target_for(b.x, b.y)
		if Vector2(tp.x - b.x, tp.y - b.y).length() < K.near:
			gone.append(b.tag)
			g.efx("efx-pop-blue", b.x, b.y, {"sc": 0.7})
	for t in gone: g.morph(t, {"split": 0})

static func _fake_tag(e) -> String:
	e.v.fk = int(e.v.get("fk", 0)) + 1
	return "fff%d" % e.v.fk

# ══ 이케바나
## 한 박자: 침봉이 꽂힌다(홀수: 기체 둘레 다섯 잎 꽃, 짝수: 기체 위쪽 한 줄) → 금 가위가 그 가운데를 가르며 매화 가지가 뻗는다
## → 가지는 도중에 잘려 꽃잎으로, 꽂힌 바늘은 바깥으로 매화 두 송이씩 핀다. 두 박자마다 동백이 통째로 떨어진다
static func ikebana(g, e) -> void:
	g.boss_attack(e)
	e.v.kn = int(e.v.get("kn", 0)) + 1
	var tag: String = "kz%d" % e.v.kn
	var c: Vector2 = _aim_pt(g, e)
	var flower: bool = e.v.kn % 2 == 1
	if flower:
		var r0: float = g.rng.randf() * TAU
		for i in 5:
			var th: float = r0 + TAU * i / 5.0
			for r in [K.kf_r1, K.kf_r2]: _needle(g, e, c + Vector2.from_angle(th) * r, tag)
	else:
		var y: float = clampf(c.y + K.row_dy, 170.0, g.H - 120.0)
		for i in K.row_n:
			var u: float = float(i) / (K.row_n - 1) - 0.5
			_needle(g, e, Vector2(g.W / 2.0 + u * (g.W - 50.0), y + absf(u) * 26.0), tag)
	g.sfx("tick", 0.08, 0.4, true)
	# 가위: 꽂힌 자리 한가운데로 예고선 → 가지가 뻗는다
	var o := Vector2(e.x, e.y + 6.0)
	var aim: float = (c - o).angle() if flower else (Vector2(c.x, c.y) - o).angle()
	P.later(g, e, K.ik_cut - 0.5, func(g2, e2):
		P.warn_line(g2, e2.x, e2.y + 6.0, aim, 0.5, 5.0, GOLD, 300.0)
		g2.efx("wk-snip", scissors(e2).x - e2.x, scissors(e2).y - e2.y, {"follow": e2.id, "sc": 1.0}))
	var btag: String = "br%d" % e.v.kn
	P.later(g, e, K.ik_cut, func(g2, e2):
		g2.sfx("dash", 0.1, 0.35, true)
		for i in K.br_n:
			g2.shoot(e2.x, e2.y + 6.0, aim, K.br_sp0 + K.br_dsp * i, "branch:plum", {"tag": btag}))
	# 싹둑: 가지는 꽃잎 둘로, 바늘은 바깥으로 매화가 핀다
	P.later(g, e, K.ik_cut + K.br_split, func(g2, _e2):
		g2.sfx("pop", 0.08, 0.45, true)
		g2.morph(btag, {"split": 2, "spread": 1.2, "kind": "umep:pink", "sp": K.br_sp0 * 0.6, "ntag": ""})
		for b in g2.bul:
			if not b.dead and b.tag == tag:
				var out: float = (Vector2(b.x, b.y) - c).angle() if flower else P.DOWN
				b.ang = out
				g2.efx("wk-bloom", b.x, b.y)
		g2.morph(tag, {"split": 2, "spread": K.bl_spread, "kind": "ume:pink", "sp": K.bl_sp, "ntag": ""}))
	# 동백: 통째로 떨어져 바닥 가까이서 흩어진다
	if e.v.kn % K.ts_every == 0:
		P.later(g, e, K.ik_cut + 0.3, func(g2, e2):
			var tp = g2.target_for(e2.x, e2.y)
			var a: float = atan2(tp.y - e2.y, tp.x - e2.x)
			g2.shoot(e2.x, e2.y + 10.0, a, K.ts_sp, "tsubaki:red", {"acc": K.ts_acc, "max": K.ts_max, "tag": "tsb%d" % e2.v.kn}))
		var tt: String = "tsb%d" % e.v.kn
		P.later(g, e, K.ik_cut + 0.3 + K.ts_fall, func(g2, _e2):
			for b in g2.bul:
				if not b.dead and b.tag == tt: g2.efx("wk-bloom", b.x, b.y, {"sc": 1.4})
			g2.morph(tt, {"split": K.ts_n, "spread": TAU * (K.ts_n - 1) / K.ts_n, "kind": "umep:pink", "sp": K.ts_bsp, "ntag": ""}))

# ══ 여우불 기만
## 여우의 시집가기: 양옆 초롱 행렬에서 여우불이 줄지어 날아온다. 셋에 하나만 진짜(그림자), 가짜는 코앞에서 흩어진다
static func procession(g, e) -> void:
	e.v.pn = int(e.v.get("pn", 0)) + 1
	var sd: float = -1.0 if e.v.pn % 2 else 1.0
	var x: float = g.W / 2.0 + sd * (g.W / 2.0 - 12.0)
	var y: float = lantern_y(g, e.v.pn)
	var tp = g.target_for(x, y)
	var a: float = atan2(tp.y - y, tp.x - x) + g.rng.randf_range(-0.12, 0.12)
	var real: bool = g.rng.randi() % K.pr_real == 0
	g.shoot(x, y, a, K.pr_sp, "kitsune:blue", {"tag": "ffs" if real else _fake_tag(e)})

static func lantern_y(g, n: int) -> float:
	return 150.0 + fposmod(float(n) * 37.0, g.H - 230.0)

## 여우불 아홉: 보스 둘레에 멈췄다가 하나씩 차례로 기체를 노린다. 진짜 셋만 그림자가 있다
static func foxfires(g, e) -> void:
	g.boss_attack(e)
	var real: Array = []
	while real.size() < K.ff_real:
		var r: int = g.rng.randi() % 9
		if not real.has(r): real.append(r)
	var tags: Array = []
	for i in 9:
		var th: float = PI * 0.1 + PI * 0.8 * i / 8.0
		var to := Vector2(e.x, e.y) + Vector2(cos(th) * 1.25, sin(th) * 0.75) * K.ff_r * (1.0 + 0.25 * (i % 2))
		var d: Vector2 = to - Vector2(e.x, e.y)
		var tag: String = ("ffr%d_%d" % [int(e.v.get("fk", 0)), i]) if real.has(i) else _fake_tag(e)
		tags.append(tag)
		g.shoot(e.x, e.y, d.angle(), 160.0, "kitsune:blue", {"halt": d.length() / 160.0, "hold": 99.0, "tag": tag, "ghost": 0.3})
	g.sfx("warn", 0.2, 0.3, true)
	for k in 9:
		var i: int = (k * 4) % 9   # 좌우를 오가며 차례로
		var tag: String = tags[i]
		var is_real: bool = real.has(i)
		P.later(g, e, K.ff_wait + k * K.ff_step, func(g2, _e2):
			g2.morph(tag, {"aim": true, "sp": K.ff_sp, "ntag": "ffs" if is_real else tag}))

## 분신 자리: 세 자리 가운데 보스가 있지 않은 두 곳 (보스 x 로 정하므로 게스트도 같다)
static func slots(g) -> Array:
	return [g.W * 0.2, g.W * 0.5, g.W * 0.8]

static func clone_xs(g, e) -> Array:
	var r: Array = []
	var best := 0
	var s: Array = slots(g)
	for i in 3:
		if absf(s[i] - e.x) < absf(s[best] - e.x): best = i
	for i in 3:
		if i != best: r.append(s[i])
	return r

## 자리 바꾸기 + 부채: 세 몸이 똑같이 쏘지만 분신의 탄은 가짜(코앞에서 흩어진다)
static func clones(g, e) -> void:
	var s: Array = slots(g)
	var cur := 0
	for i in 3:
		if absf(s[i] - e.x) < absf(s[cur] - e.x): cur = i
	e.v.slot = (cur + 1 + g.rng.randi() % 2) % 3
	g.efx("efx-dokkaebi-poof-blue", 0.0, 0.0, {"follow": e.id, "sc": 0.9})
	P.later(g, e, 0.7, func(g2, e2):
		g2.boss_attack(e2)
		var all: Array = [Vector2(e2.x, e2.y + 4.0)]
		for cx in clone_xs(g2, e2): all.append(Vector2(cx, e2.y + 4.0))
		for k in all.size():
			var o: Vector2 = all[k]
			var tp = g2.target_for(o.x, o.y)
			var a: float = atan2(tp.y - o.y, tp.x - o.x)
			for j in K.cl_n:
				var aa: float = a + (float(j) / (K.cl_n - 1) - 0.5) * K.cl_spread
				g2.shoot(o.x, o.y, aa, K.cl_sp, "kitsune:blue", {"tag": "" if k == 0 else _fake_tag(e2)}))

static func move_slot(g, e) -> void:
	var s: Array = slots(g)
	var i: int = int(e.v.get("slot", 1))
	e.v.pos = Vector2(s[i], K.y + sin(e.t * 1.1) * K.bob)
	e.v.move_k = 4.0

# ══ 아홉 꼬리
## 꼬리 아홉이 한 줄기씩 차례로 내리치며 부채꼴을 쓴다. 빠진 두 줄기(틈)는 금빛 예고로 먼저 보이고, 쓸 때마다 옮겨 가며 방향이 바뀐다.
## 광선이 지면 그 자리에 꼬리털이 흩날린다
static func tails(g, e) -> void:
	g.boss_attack(e)
	e.v.tn = int(e.v.get("tn", 0)) + 1
	var seq := [1, 4, 6, 2, 5, 0, 7, 3]
	var gp: int = seq[e.v.tn % seq.size()]
	var dir: int = 1 if e.v.tn % 2 else -1
	var ga: float = P.DOWN + ((float(gp) + 0.5) / 8.0 - 0.5) * 2.0 * K.tl_spread
	P.warn_line(g, e.x, e.y + 12.0, ga, K.tl_warn + 9 * K.tl_step, 3.0, GOLD, 520.0)
	g.sfx("warn", 0.2, 0.3, true)
	for k in 9:
		var i: int = k if dir > 0 else 8 - k
		if i == gp or i == gp + 1: continue
		P.later(g, e, k * K.tl_step, func(g2, e2):
			var a: float = P.DOWN + (float(i) / 8.0 - 0.5) * 2.0 * K.tl_spread
			var o := Vector2(e2.x, e2.y + 12.0)
			g2.beam(o.x, o.y, a, {"warn": K.tl_warn, "life": K.tl_life, "width": K.tl_w, "len": 640.0, "color": SIL if i % 2 else VIO})
			P.later(g2, e2, K.tl_warn, func(g3, e3):
				g3.efx("wk-foxfire", cos(a) * 40.0, 12.0 + sin(a) * 40.0, {"follow": e3.id, "dur": K.tl_life})
				if i % 3 == 0: g3.sfx("dash", 0.06, 0.3, true))
			P.later(g2, e2, K.tl_warn + K.tl_life, func(g3, _e3):
				for j in K.fu_n:
					var p: Vector2 = o + Vector2.from_angle(a) * (120.0 + 95.0 * j)
					var sd: float = 1.0 if (i + j) % 2 else -1.0
					g3.shoot(p.x, p.y, a + sd * PI / 2.0, K.fu_sp, "fur:violet", {"wa": 0.3, "wf": 2.0})))

## 여우불 고리 (도는 방향이 번갈아 바뀐다)
static func fox_ring(g, e) -> void:
	e.v.rn = int(e.v.get("rn", 0)) + 1
	P.ring(g, e, K.kr_n, K.kr_sp, float(e.v.rn) * 0.37, "kitsune:blue")

# ══ 흠 없는 강함
## 결계: 기체를 둘러싼 시메나와 매듭이 맺혔다가(맞지 않음) 안으로 조여 든다. 한쪽(다섯 칸)이 열려 있다. 열린 쪽을 e.v 에 남긴다
static func barrier(g, e) -> void:
	var c: Vector2 = _aim_pt(g, e)
	var off: float = g.rng.randf() * TAU
	for i in K.ba_n:
		if i < K.ba_gap: continue
		var th: float = off + TAU * i / K.ba_n
		var p: Vector2 = c + Vector2.from_angle(th) * K.ba_r
		g.shoot(p.x, p.y, th + PI, K.ba_sp, "nawa:gold", {"ghost": K.ba_ghost})
	var gth: float = off + TAU * (K.ba_gap - 1) / 2.0 / K.ba_n
	e.v.gap = c + Vector2.from_angle(gth) * (K.ba_r + 26.0)
	g.efx("wk-barrier", c.x, c.y, {"sc": 2.0})
	g.sfx("warn", 0.2, 0.3, true)

## 부적 줄: 위쪽 한 줄에 멈춰 서고, 가운데부터 차례로 결계의 열린 쪽을 노린다 (빠져나오는 길을 막는다)
static func talismans(g, e) -> void:
	g.boss_attack(e)
	var gp: Vector2 = e.v.get("gap", Vector2(g.W / 2.0, g.H * 0.7))
	for i in K.ta_n:
		var u: float = float(i) / (K.ta_n - 1) - 0.5
		var to := Vector2(g.W / 2.0 + u * (g.W - 40.0), K.ta_y + absf(u) * 30.0)
		var d: Vector2 = to - Vector2(e.x, e.y)
		var t0: float = d.length() / K.ta_sp
		var tag: String = "wta%d" % i
		g.shoot(e.x, e.y, d.angle(), K.ta_sp, "wkfuda:gold", {"halt": t0, "hold": 99.0, "tag": tag})
		P.later(g, e, t0 + K.ta_hold + absf(u) * 2.0 * K.ta_step * 4.0, func(g2, _e2):
			g2.morph(tag, {"ang": (gp - to).angle(), "sp": K.ta_sp, "ntag": ""}))
	g.efx("efx-youkai-ofuda-fan", 0.0, 0.0, {"follow": e.id, "sc": 1.0})
	g.sfx("tick", 0.08, 0.4, true)

## 방울: 금 방울 고리 (울릴 때마다 반 칸씩 비껴)
static func bell(g, e) -> void:
	g.efx("efx-clockwork-bell", 0.0, 6.0, {"follow": e.id, "sc": 0.8})
	g.sfx("tick", 0.08, 0.5, true)
	e.v.bn = int(e.v.get("bn", 0)) + 1
	P.ring(g, e, K.be_n, K.be_sp, float(e.v.bn) * PI / K.be_n, "suzu:gold")

## 6초 박자: 결계 → 부적 줄 → 방울 세 번
static func perfect(g, e) -> void:
	if not e.cd.has("cy"): e.cd["cy"] = K.cy_first
	if not P.tick(g, e, "cy", K.cy_iv): return
	barrier(g, e)
	P.later(g, e, K.ta_at, func(g2, e2): talismans(g2, e2))
	for t in K.be_at:
		P.later(g, e, t, func(g2, e2): bell(g2, e2))

# ══ 들여다본 것
## 바닥: 머리 위 차원의 틈에서 다른 차원 조각(다른 세계의 탄이 섞여 있다)이 맞도는 나선으로 쏟아진다 + 침봉 꽃 + 가짜 섞인 여우불
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	hover(g, e)
	fakes(g)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		g.efx("efx-flash-violet", 0.0, 0.0, {"follow": e.id, "sc": 2.0})
		g.efx("efx-rift-tear", 0.0, RIFT_DY, {"follow": e.id, "sc": 1.2})
		g.efx("wk-rift", 0.0, RIFT_DY, {"follow": e.id, "sc": 1.0, "a": 0.9, "under": true, "dur": 600.0})
		g.sfx("boom", 0.3, 0.4, true)
		e.cd["ik"] = 2.0
		e.cd["ff"] = 3.2
	if P.tick(g, e, "lo", K.lo_iv):
		e.v.la = float(e.v.get("la", 0.0)) + K.lo_rot
		var o := Vector2(e.x, e.y + RIFT_DY)
		var kinds := ["shard:violet", "shard:cyan", "star:pink"]
		for i in K.lo_arms:
			var th: float = e.v.la + TAU * i / K.lo_arms
			var th2: float = -e.v.la + TAU * (i + 0.5) / K.lo_arms
			if sin(th) > -0.4: g.shoot(o.x, o.y, th, K.lo_sp, kinds[i % 3])
			if sin(th2) > -0.4: g.shoot(o.x, o.y, th2, K.lo_sp * 0.85, "umep:pink")
	if P.tick(g, e, "ik", K.lo_kz):
		e.v.kn = int(e.v.get("kn", 0)) / 2 * 2   # 다음이 홀수 → 꽃 모양
		ikebana(g, e)
	if P.tick(g, e, "ff", K.lo_ff): foxfires(g, e)
	return true

var boss := {
	"id": "wakamo", "name": "와카모", "title": "아홉꼬리의 대무녀", "color": FOX, "music": "boss-wakamo",
	"music_phase": {2: "boss-wakamo-2"},   # 아홉 꼬리부터 두 번째 곡
	# 페이즈별 체력: 다른 히든 보스와 같은 급 (임시값)
	"phase_t": [20, 22, 24, 26], "r": 13.0, "score": 30000,
	"phase_names": ["이케바나", "여우불 기만", "아홉 꼬리", "흠 없는 강함"],
	"phases": [
		# 1) 이케바나: 침봉 → 가위 → 매화의 한 박자 + 두 박자마다 동백
		func(g, e):
			P.run_later(g, e)
			hover(g, e)
			if not e.cd.has("ik"): e.cd["ik"] = K.ik_first
			if P.tick(g, e, "ik", K.ik_iv): ikebana(g, e)
			if P.tick(g, e, "kr", K.kr1_iv): fox_ring(g, e),
		# 2) 여우불 기만: 여우의 시집가기 행렬 + 여우불 아홉 + 분신과 자리 바꾸기. 가짜는 코앞에서 흩어진다
		func(g, e):
			P.run_later(g, e)
			move_slot(g, e)
			fakes(g)
			if P.tick(g, e, "pr", K.pr_iv): procession(g, e)
			if not e.cd.has("ff"): e.cd["ff"] = K.ff_first
			if P.tick(g, e, "ff", K.ff_iv): foxfires(g, e)
			if not e.cd.has("cl"): e.cd["cl"] = K.cl_first
			if P.tick(g, e, "cl", K.cl_iv): clones(g, e),
		# 3) 아홉 꼬리: 차례로 쓰는 꼬리 광선(틈이 옮겨 간다) → 꼬리털 + 여우불 고리
		func(g, e):
			P.run_later(g, e)
			hover(g, e)
			if not e.cd.has("tl"): e.cd["tl"] = K.tl_first
			if P.tick(g, e, "tl", K.tl_iv): tails(g, e)
			if not e.cd.has("kr"): e.cd["kr"] = 1.6
			if P.tick(g, e, "kr", K.kr_iv): fox_ring(g, e)
			fakes(g)
			if P.tick(g, e, "ff", K.ff3_iv): foxfires(g, e),
		# 4) 흠 없는 강함: 결계 → 부적 줄 → 방울의 박자 + 가끔 꼬리. 바닥은 들여다본 것
		func(g, e):
			if finale(g, e): return
			P.run_later(g, e)
			hover(g, e)
			perfect(g, e)
			if not e.cd.has("tl"): e.cd["tl"] = 7.5
			if P.tick(g, e, "tl", K.cy_iv * 2.0): tails(g, e)
			fakes(g)
			if P.tick(g, e, "ff", K.ff4_iv): foxfires(g, e),
	],
	"draw_back": func(c, g, e): draw_back(c, g, e),
	"draw": func(c, g, e): draw_fx(c, g, e),
	"shift_step": func(g, e): shift_fx(g, e),
}

## 페이즈 전환(무적) 연출 (한 번씩). 화면을 가로지르는 '싹둑'은 draw_fx 가 e.st 로 그린다
static func shift_fx(g, e) -> void:
	var key: String = "shf%d" % e.phase
	if e.v.has(key) or e.st < 0.15: return
	e.v[key] = true
	g.efx("wk-snip", 0.0, 0.0, {"follow": e.id, "sc": 2.6})
	g.sfx("dash", 0.1, 0.5, true)
	match e.phase:
		1:   # 여우불 기만: 둘레에 여우불이 켜진다
			for i in 6:
				var th: float = TAU * i / 6.0
				g.efx("wk-foxfire", cos(th) * 30.0, sin(th) * 22.0, {"follow": e.id, "dur": 1.2})
			g.efx("efx-youkai-foxfire-ring", 0.0, 0.0, {"follow": e.id, "sc": 1.1})
		2:   # 아홉 꼬리: 꼬리가 펼쳐지며 보랏빛이 터진다
			g.efx("efx-fantasy-star-burst-pink", 0.0, 12.0, {"follow": e.id, "sc": 1.3})
			g.efx("efx-youkai-foxfire-ring-violet", 0.0, 6.0, {"follow": e.id, "sc": 1.4})
		3:   # 흠 없는 강함: 결계가 맺히고 금빛이 번쩍인다
			g.efx("wk-barrier", 0.0, 0.0, {"follow": e.id, "sc": 1.3})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 1.4})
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

static func _glow_dot(p: Vector2, col: Color, r: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(p + D.off, r, col))

## 작은 여우불 하나 (코드 그림: 둥근 아래 + 흔들리는 끝)
static func _flame(c: CanvasItem, p: Vector2, s: float, a: float, t: float) -> void:
	var tip := p + Vector2(sin(t * 6.0) * 1.2 * s, -4.5 * s)
	c.draw_circle(p + D.off, 2.2 * s, Color(0.45, 0.75, 1.0, 0.75 * a))
	c.draw_line(p + D.off, tip + D.off, Color(0.6, 0.85, 1.0, 0.7 * a), 1.6 * s)
	c.draw_circle(p + D.off, 1.0 * s, Color(1, 1, 1, 0.9 * a))
	_glow_dot(p, Color(0.15, 0.3, 0.5) * a, 4.0 * s)

## 몸 뒤: 뜰의 빛깔, 흩날리는 꽃잎, 바닥의 틈 둘레 일그러짐, 발치의 꽃꽂이, 몸 둘레 여우불 아홉, 분신(여우불 기만), 진짜 몸의 그림자
static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	var ph: int = clampi(e.phase, 0, 3)
	var low: bool = e.phase == 3 and e.hp / e.mx < 0.12 and e.state == "fight"
	var tint: Color = PH_TINT[ph] if not low else Color(0.35, 0.05, 0.45, 0.12)
	if tint.a > 0.0: c.draw_rect(Rect2(D.off, Vector2(g.W, g.H)), Color(tint, tint.a * a))
	# 흩날리는 꽃잎 (시간으로 자리를 정한다)
	for i in 14:
		var sp: float = 18.0 + fmod(i * 7.3, 14.0)
		var y: float = fposmod(g.time * sp + i * 61.0, g.H + 20.0) - 10.0
		var x: float = fposmod(i * 97.0 + sin(g.time * 0.8 + i) * 18.0 + g.time * 6.0, g.W)
		var col := Color(1.0, 0.78, 0.86, 0.45 * a) if i % 3 else Color(1, 1, 1, 0.4 * a)
		c.draw_rect(Rect2(Vector2(x, y) + D.off, Vector2(2, 1 + (i % 2))), col)
	# 바닥: 틈 둘레로 하늘이 일그러진다 (보랏빛 빛살)
	if low:
		var o := Vector2(e.x, e.y + RIFT_DY)
		for i in 16:
			var th: float = TAU * i / 16.0 + g.time * 0.3
			var ln: float = 60.0 + 30.0 * sin(g.time * 2.0 + i * 1.7)
			c.draw_line(o + Vector2.from_angle(th) * 22.0 + D.off, o + Vector2.from_angle(th) * ln + D.off, Color(0.6, 0.35, 1.0, 0.16 * a), 1.0)
	# 발치의 꽃꽂이: 페이즈마다 자란다
	var ksc: float = [0.2, 0.24, 0.28, 0.32][ph]
	_tex_at(c, "kenzan", Vector2(e.x + 16.0, e.y + 34.0), ksc, Color(1, 1, 1, 0.9 * a))
	# 여우의 시집가기: 양옆으로 초롱 행렬이 내려간다
	if e.phase == 1 and e.state == "fight":
		for sd in [-1.0, 1.0]:
			var x: float = g.W / 2.0 + sd * (g.W / 2.0 - 12.0)
			for k in 10:
				var y: float = fposmod(g.time * 16.0 + k * 52.0 + (26.0 if sd > 0 else 0.0), g.H + 40.0) - 20.0
				var p := Vector2(x + sin(g.time * 1.3 + k) * 2.0, y)
				c.draw_line(p + Vector2(0, -6) + D.off, p + Vector2(0, -3) + D.off, Color(0.5, 0.4, 0.3, 0.7 * a), 1.0)
				c.draw_rect(Rect2(p + Vector2(-2.5, -3.0) + D.off, Vector2(5, 7)), Color(0.95, 0.92, 0.85, 0.75 * a))
				c.draw_rect(Rect2(p + Vector2(-2.5, -3.0) + D.off, Vector2(5, 1)), Color(0.35, 0.2, 0.15, 0.8 * a))
				c.draw_rect(Rect2(p + Vector2(-2.5, 3.0) + D.off, Vector2(5, 1)), Color(0.35, 0.2, 0.15, 0.8 * a))
				_glow_dot(p, Color(0.15, 0.32, 0.55) * a, 7.0)
	# 몸 둘레를 도는 여우불 아홉 (앞쪽 반은 draw_fx 에서)
	for i in 9:
		var th: float = g.time * 0.9 + TAU * i / 9.0
		if sin(th) > 0.0: continue
		_flame(c, Vector2(e.x + cos(th) * 36.0, e.y - 4.0 + sin(th) * 14.0), 0.85, a * 0.8, g.time + i)
	if e.phase == 1 and e.state == "fight":
		var k: float = clampf(_tm(g, e) / 0.8, 0.0, 1.0)
		_shadow(c, Vector2(e.x, e.y + 36.0), 14.0, 0.6 * a * k)
		var B: Dictionary = g.A.bosses[e.def.id].sheet
		var src: Rect2 = g.A.boss_src(B, g.boss_frame(e))
		var ds: Vector2 = g.A.boss_size(B)
		for cx in clone_xs(g, e):
			var fl: float = 0.5 + 0.06 * sin(g.time * 7.0 + cx)
			c.draw_texture_rect_region(B.tex, Rect2(Vector2(roundf(cx - ds.x / 2.0), roundf(e.y - ds.y / 2.0)) + D.off, ds), src, Color(0.75, 0.88, 1.25, fl * a * k))

## 몸 앞(탄 위): 앞쪽 여우불, 침봉 바늘에 맺히는 동백 봉오리, 진짜 여우불의 그림자, 전환의 '싹둑', 바닥의 광기 어린 빛
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	for i in 9:
		var th: float = g.time * 0.9 + TAU * i / 9.0
		if sin(th) <= 0.0: continue
		_flame(c, Vector2(e.x + cos(th) * 36.0, e.y - 4.0 + sin(th) * 14.0), 1.0, a, g.time + i)
	for b in g.bul:
		if b.dead: continue
		if b.tag.begins_with("kz") and b.halt > 0.0 and b.t >= b.halt:
			var k: float = clampf((b.t - b.halt) / maxf((K.ik_cut + K.br_split) - b.halt, 0.1), 0.0, 1.0)
			_tex_at(c, "camellia", Vector2(b.x, b.y), 0.06 + 0.12 * k, Color(1, 1, 1, 0.35 + 0.4 * k))
		elif b.tag.begins_with("ffr") or b.tag == "ffs":
			_shadow(c, Vector2(b.x, b.y + 11.0), 6.0, 0.8)
	# 전환: 금 가위가 화면을 가로로 '싹둑' 자른다
	if e.state == "shift":
		var k: float = clampf((e.st - 0.1) / 0.35, 0.0, 1.0)
		var f: float = clampf((e.st - 0.45) / 0.5, 0.0, 1.0)
		if k > 0.0 and f < 1.0:
			var y: float = e.y + 4.0
			var hw: float = g.W * 0.5 * (k * k * (3.0 - 2.0 * k))
			var cx: float = g.W / 2.0
			var al: float = 1.0 - f
			c.draw_rect(Rect2(Vector2(cx - hw, y - 1.0) + D.off, Vector2(hw * 2.0, 2.0)), Color(1, 1, 1, 0.95 * al))
			c.draw_rect(Rect2(Vector2(cx - hw, y - 3.0) + D.off, Vector2(hw * 2.0, 6.0)), Color(Color(GOLD), 0.35 * al))
			D.glow.append(func(c2: CanvasItem):
				c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				c2.draw_line(Vector2(cx - hw, y) + D.off, Vector2(cx + hw, y) + D.off, Color(0.5, 0.42, 0.18) * al, 6.0))
	# 바닥: 몸에 광기 어린 붉은 보랏빛이 맥박친다
	if e.phase == 3 and e.hp / e.mx < 0.12 and e.state == "fight":
		var B: Dictionary = g.A.bosses[e.def.id].sheet
		var ds: Vector2 = g.A.boss_size(B)
		var pk: float = 0.5 + 0.5 * sin(g.time * 5.0)
		c.draw_texture_rect_region(B.white, Rect2(Vector2(roundf(e.x - ds.x / 2.0), roundf(e.y - ds.y / 2.0)) + D.off, ds), g.A.boss_src(B, g.boss_frame(e)), Color(0.85, 0.2, 0.6, 0.12 + 0.12 * pk))
