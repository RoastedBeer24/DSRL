# 욕망을 부리는 하늘 — 히든 보스 '파순'(천마). 차원의 균열에서 온 것이 아니라 이 차원(차원-42)의 존재다.
# 그림말: 금지하지 않는다. 권할 뿐이다. 화려하고 달콤한 것에는 늘 대가가 있고, 수수한 자리가 안전하다(1페이즈부터 바닥까지 바뀌지 않는다).
# 색: 분홍 = 천천히 흐르는 꽃잎, 진홍 = 칼날(빠르고 곧다), 검정 = 가시, 금 = 감로와 거둬 가는 것.
# 1) 세 환영: 마라의 세 딸이 차례로(뒤에는 둘씩) 나선다. 갈애(쫓다 시드는 꽃잎 → 움직인다), 혐오(둘레에 맺혀 바깥으로 튕기는 가시 → 가만히),
#    탐욕(흩어졌다가 환영에게 되돌아가는 금 방울 → 길을 비킨다). 갈애와 혐오는 함께 나오지 않는다
# 2) 꽃비: 느린 꽃비가 모두 멈추고, 가는 선으로 방향을 보인 뒤 진홍 칼날이 되어 난다. 사이사이 기체 자리에 검은 꽃
# 3) 타화자재: 아래쪽 세 칸의 금잔·꽃·가시 가운데 하나를 고른다. 고른 물건이 다음 공격의 빽빽함을 정한다
# 4) 욕망을 부리는 하늘: 두 갈래 나선 + 환희(온 화면). 빛나는 자리는 함정, 아무 장식 없는 맨땅만 안전하다
# 바닥(체력 12% 아래) 모두 허락한다: 조여 드는 가시 조각 여섯 + 꽃비 칼날 + 감로 잔 셋씩
# 감로: cup_iv 초마다 잔이 떠오른다. 마시면 버스트 게이지가 차는 대신 취함이 하나 쌓여(최대 3) 꽃잎 고리와 부채가 빽빽해진다. 안 마셔도 불이익은 없다
# 코옵: 잔·취함·칸은 g.foe_var 로, 칸·가시·환희·자리는 "x-ps-" 광선으로 게스트에도 같은 자리에 보인다. 게이지는 마신 사람만, 취함은 둘이 함께.
# 그림: assets/bosses/pasun-*.png (2배 밀도), 이펙트 fx/dsrl/ps-*.js. 수치는 K 에 모았다(전부 임시값)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const FONT = preload("res://assets/ui/fonts/Galmuri9.ttf")

var id := "desire_sky"
var name := "욕망을 부리는 하늘"
var final := true
var hidden := {"after": ["enju", "nihil"], "sway": "underworld"}
var music := "boss-pasun"
var bg := ["160712", "2e0f22", "57203a", "ff9cc4"]
var enemies := {}
var fork := {"name": "욕망을 부리는 하늘", "col": "ff9cc4", "orbs": ["ffcf4a", "e02a5a"],
	"hint": "지나오지 않은 저승의 하늘에서 단내가 난다. 누가 잔을 채워 놓고 기다린다.",
	"hint_known": "가시관을 쓴 천마가 꽃밭에 누워 있다. 무엇이든 해도 좋다고 한다."}

const PINK := "ff9cc4"
const RED := "e02a5a"
const GOLD := "ffcf4a"

const K := {
	"y": 90.0, "bob": 3.0, "sway": 10.0,
	# 감로: 첫 잔 cup_first 초, 그 뒤 cup_iv 초마다. cup_life 초 뒤 엎질러진다. 마시면 게이지 cup_g, 취함 하나. 취함은 sober 초마다 하나씩 깬다
	"cup_first": 5.0, "cup_iv": 9.0, "cup_life": 5.0, "cup_r": 15.0, "cup_g": 25.0, "drunk_max": 3, "sober": 10.0,
	"d_ring": 4, "d_fan": 1,   # 취함 하나마다 고리·부채에 더해지는 발 수
	# 꽃잎 고리·칼날 부채 (모든 페이즈의 바탕)
	"ring_n": 20, "ring_sp": 52.0, "fan_n": 5, "fan_spread": 0.8, "fan_sp": 118.0,
	# 1) 환영: dz_iv 초마다. dz_warn 초 밝아진 뒤 시작. dz_two 번째부터 둘씩
	"dz_first": 1.0, "dz_iv": 2.9, "dz_warn": 0.9, "dz_two": 2, "r1_iv": 1.6, "f1_iv": 1.6,
	"cr_n": 5, "cr_v": 3, "cr_gap": 0.32, "cr_sp": 92.0, "cr_home": 2.1, "cr_t": 1.6,        # 갈애
	"av_n": 8, "av_r": 34.0, "av_ghost": 0.95, "av_sp": 96.0, "av_v": 2, "av_gap": 0.55,       # 혐오
	"gr_n": 20, "gr_fly": 0.85, "gr_hold": 0.8, "gr_sp": 128.0, "gr_safe": 44.0,               # 탐욕
	# 2) 꽃비: rn_dur 초 동안 rn_iv 마다 한 장 → rn_stop 초 멈춤(방향선) → 칼날 bl_sp
	"rn_dur": 2.5, "rn_iv": 0.06, "rn_sp": 52.0, "rn_stop": 0.75, "rn_rest": 0.4, "bl_sp": 165.0, "rn_near": 26.0,
	"bk_t": 0.95, "bk_n": 5, "bk_sp": 58.0, "bk_sp2": 80.0,
	# 3) 타화자재: 고르는 시간 ce_pick, 가시가 돋는 예고 ce_warn, 이어지는 공격 ce_dur, 쉬는 시간 ce_rest
	"ce_first": 1.0, "ce_pick": 2.0, "ce_warn": 0.5, "ce_dur": 3.5, "ce_rest": 0.6, "ce_top": 190.0, "ce_gate": 7.0,
	"ce_g": [20.0, 8.0, 0.0], "ce_iv": [0.36, 0.5, 0.75], "ce_gap": [2, 3, 4], "ce_sp": 82.0, "ce_fan": [1.2, 2.0, 0.0], "r3_iv": 1.9, "bk3_iv": 3.4,
	# 4) 나선 + 환희
	"sp_iv": 0.085, "sp_rot": 0.21, "sp_sp": 58.0, "jy_first": 3.0, "jy_iv": 5.4, "jy_warn": 1.8, "jy_life": 0.45, "jy_r": 23.0, "jy_quiet": 1.0,
	"lure_n": 14, "lure_sp": 66.0, "r4_iv": 2.1, "f4_iv": 2.6,
	# 바닥: 가시 조각 fr_n 개(조각마다 fr_k 개)가 기체 둘레 fr_r 에서 비스듬히 조여 든다
	"lo_iv": 3.9, "fr_at": 2.3, "fr_n": 6, "fr_k": 3, "fr_r": 88.0, "fr_sp": 40.0, "fr_skew": 0.3, "fr_ghost": 0.8, "lo_rn_iv": 0.08,
}
# 칸에 놓이는 물건 (K.ce_* 배열의 차례)
const CUP := 0
const FLOWER := 1
const THORN := 2
# 세 환영: 색을 입히는 곱과 빛 (갈애·혐오·탐욕)
const DAU := [
	{"x": 48.0, "y": 120.0, "mod": Color(1.25, 0.72, 0.95), "col": "ff9cc4", "name": "갈애"},
	{"x": 222.0, "y": 120.0, "mod": Color(0.42, 0.34, 0.46), "col": "e02a5a", "name": "혐오"},
	{"x": 135.0, "y": 142.0, "mod": Color(1.35, 1.1, 0.5), "col": "ffcf4a", "name": "탐욕"},
]

static var _tx := {}
static func _tex(n: String) -> Texture2D:
	if not _tx.has(n):
		var f := "res://assets/bosses/pasun-%s.png" % n
		_tx[n] = load(f) if ResourceLoader.exists(f) else null
	return _tx[n]

static func _tm(g, e) -> float:
	return e.pt if g.auth else e.st

static func hand(e) -> Vector2:   # 내민 손 (화면 왼쪽)
	return Vector2(e.x - 18.0, e.y - 4.0)

static func hover(g, e) -> void:
	e.v.pos = Vector2(g.W / 2 + sin(e.t * 0.45) * K.sway, K.y + sin(e.t * 1.0) * K.bob)
	e.v.move_k = 2.0

static func drunk(e) -> int:
	return int(e.v.get("drunk", 0))

static func _marker(g, x: float, y: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, P.DOWN, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": PINK, "style": style, "noflash": true}.merged(o, true))

# ══ 바탕: 꽃잎 고리와 칼날 부채 (취할수록 빽빽하다)
static func petal_ring(g, e, n := 0, sp := 0.0) -> void:
	var m: int = (n if n > 0 else int(K.ring_n)) + K.d_ring * drunk(e)
	P.ring(g, e, m, sp if sp > 0.0 else K.ring_sp, g.rng.randf() * TAU, "pspetal:pink")

static func blade_fan(g, e) -> void:
	var o: Vector2 = hand(e)
	var tp = g.target_for(o.x, o.y)
	var a: float = atan2(tp.y - o.y, tp.x - o.x)
	var n: int = K.fan_n + K.d_fan * drunk(e)
	for i in n: P.charged(g, o.x, o.y, a + (float(i) / (n - 1) - 0.5) * (K.fan_spread + 0.12 * drunk(e)), K.fan_sp, "psblade:red", 0.35, {"no_fx": i > 0})

# ══ 감로와 취함
static func _start(g, e) -> void:   # 페이즈가 시작할 때 한 번 (게스트의 지난 값도 지운다)
	if e.v.has("drunk"): return
	g.foe_var(e, "drunk", 0)
	g.foe_var(e, "cups", [])
	g.foe_var(e, "cells", {})
	g.foe_var(e, "dz", [])
	e.v.cup_n = 0
	e.v.cup_at = e.pt + K.cup_first

## 잔을 n 개 띄운다. 기체에서 조금 떨어진 아래쪽 자리
static func pour(g, e, n: int) -> void:
	var cups: Array = e.v.cups.duplicate(true)
	for i in n:
		var q := Vector2.ZERO
		for k in 12:
			q = Vector2(24.0 + g.rng.randf() * (g.W - 48.0), 250.0 + g.rng.randf() * 160.0)
			var ok := true
			for p in g.players: if not p.gone and Vector2(p.x, p.y).distance_to(q) < 58.0: ok = false
			for c in cups: if Vector2(c[1], c[2]).distance_to(q) < 52.0: ok = false
			if ok: break
		e.v.cup_n += 1
		cups.append([e.v.cup_n, q.x, q.y, e.pt])
		g.efx("efx-gather-gold", q.x, q.y, {"sc": 0.9})
	g.foe_var(e, "cups", cups)
	g.sfx("tick", 0.1, 0.3, true)

static func get_drunk(g, e) -> void:
	e.v.sip = e.pt
	if drunk(e) < K.drunk_max: g.foe_var(e, "drunk", drunk(e) + 1)

static func nectar(g, e, n := 1) -> void:
	if e.pt >= e.v.cup_at:
		e.v.cup_at = e.pt + K.cup_iv
		pour(g, e, n)
	var keep: Array = []
	for c in e.v.cups:
		var who = null
		for p in g.players:
			if not p.gone and Vector2(p.x - c[1], p.y - c[2]).length() < K.cup_r: who = p
		if who:
			g.gain(who, K.cup_g)
			get_drunk(g, e)
			g.efx("ps-nectar", c[1], c[2])
			g.sfx("powerup", 0.1, 0.35, true)
		elif e.pt - c[3] >= K.cup_life: _marker(g, c[1], c[2], 0.7, "x-ps-spill")
		else: keep.append(c)
	if keep.size() != e.v.cups.size(): g.foe_var(e, "cups", keep)
	if drunk(e) > 0 and e.pt - float(e.v.get("sip", 0.0)) >= K.sober:
		e.v.sip = e.pt
		g.foe_var(e, "drunk", drunk(e) - 1)

# ══ 1) 세 환영
static func craving(g, e, o: Vector2) -> void:   # 갈애: 쫓아오다 시든다
	for v in K.cr_v:
		P.later(g, e, v * K.cr_gap, func(g2, _e2):
			var tp = g2.target_for(o.x, o.y)
			var a: float = atan2(tp.y - o.y, tp.x - o.x)
			for i in K.cr_n:
				g2.shoot(o.x, o.y, a + (i - (K.cr_n - 1) / 2.0) * 0.5, K.cr_sp, "pspetal:pink", {"home": K.cr_home, "home_t": K.cr_t, "acc": -0.12, "max": 60.0,
					"fuse": K.cr_t + 0.45, "nopop": true, "on_fuse": func(g3, b): g3.efx("ps-wither", b.x, b.y)}))

static func aversion(g, e) -> void:   # 혐오: 기체 둘레에 맺혀 바깥으로 튕긴다
	for v in K.av_v:
		P.later(g, e, v * K.av_gap, func(g2, _e2):
			for p in g2.players:
				if p.gone: continue
				var off: float = v * PI / K.av_n
				for i in K.av_n:
					var th: float = off + TAU * i / K.av_n
					P.charged(g2, p.x + cos(th) * K.av_r, p.y + sin(th) * K.av_r, th, K.av_sp, "psthorn:dark", K.av_ghost, {"no_fx": i % 4 > 0})
			g2.sfx("warn", 0.2, 0.25, true))

static func greed(g, e, o: Vector2) -> void:   # 탐욕: 흩어져 멈췄다가 환영에게 되돌아간다
	e.v.gn = int(e.v.get("gn", 0)) + 1
	var tag: String = "psg%d" % e.v.gn
	for i in K.gr_n:
		var q := Vector2.ZERO
		for k in 10:
			q = Vector2(12.0 + (g.W - 24.0) * (i + g.rng.randf()) / K.gr_n, 190.0 + g.rng.randf() * (g.H - 230.0))
			var ok := true
			for p in g.players: if not p.gone and Vector2(p.x, p.y).distance_to(q) < K.gr_safe: ok = false
			if ok: break
		var d: Vector2 = q - o
		g.shoot(o.x, o.y, d.angle(), d.length() / K.gr_fly, "psgold:gold", {"halt": K.gr_fly, "hold": 99.0, "ghost": K.gr_fly, "tag": tag})
	P.later(g, e, K.gr_fly + K.gr_hold, func(g2, _e2):
		g2.sfx("dash", 0.1, 0.35, true)
		g2.morph(tag, {"dang": PI, "sp": K.gr_sp, "ntag": ""}))

## 나설 환영을 밝힌다. who: DAU 번호들
static func call_daughters(g, e, who: Array) -> void:
	g.boss_attack(e)
	var dz: Array = []
	for w in who: dz.append([w, e.pt])
	g.foe_var(e, "dz", dz)
	for w in who:
		var d: Dictionary = DAU[w]
		g.efx("efx-gather-" + ["pink", "red", "gold"][w], d.x, d.y, {"sc": 1.8, "sp": 0.6})
		if w == 1: e.v.still = e.pt + K.dz_warn + K.av_ghost + K.av_gap   # 가만히 있어야 하는 동안에는 노리는 부채를 쏘지 않는다
	g.sfx("warn", 0.2, 0.3, true)
	P.later(g, e, K.dz_warn, func(g2, e2):
		for w in who:
			var o := Vector2(DAU[w].x, DAU[w].y)
			if w == 0: craving(g2, e2, o)
			elif w == 1: aversion(g2, e2)
			else: greed(g2, e2, o))

# ══ 2) 꽃비
## 꽃비 한 차례. mode: 0 아래로, 1 기체 쪽, 2 좌우로 벌어짐. 화면을 세로 여섯 줄로 나눠 이름(psr번호_줄)을 붙인다
const COLS := 6
static func petal_rain(g, e, mode: int, dur: float, iv: float) -> void:
	e.v.rk = int(e.v.get("rk", 0)) + 1
	var rk: int = e.v.rk
	var n: int = int(dur / iv)
	for i in n:
		P.later(g, e, i * iv, func(g2, _e2):
			var c: int = (i * 5 + rk) % COLS   # 줄을 고르게 돈다
			var x: float = (c + 0.1 + 0.8 * g2.rng.randf()) * g2.W / COLS
			g2.shoot(x, -6.0, P.DOWN, K.rn_sp * (0.85 + 0.75 * (1.0 - float(i) / n)), "pspetal:pink", {"wa": 0.42, "wf": 2.0 + g2.rng.randf(), "tag": "psr%d_%d" % [rk, c]}))
	P.later(g, e, dur, func(g2, _e2):
		var near: Array = []
		for b in g2.bul:
			if b.dead or not b.tag.begins_with("psr%d_" % rk): continue
			for p in g2.players:
				if not p.gone and Vector2(p.x - b.x, p.y - b.y).length() < K.rn_near:
					near.append(b)
					g2.efx("ps-wither", b.x, b.y)
					break
		g2.drop_bullets(near)
		for c in COLS:
			var o := {"stop": true, "wa": 0.0, "ntag": "psb%d_%d" % [rk, c]}
			if mode == 1: o["aim"] = true
			else: o["ang"] = P.DOWN - (((c + 0.5) / COLS - 0.5) * 1.5 if mode == 2 else 0.0)
			g2.morph("psr%d_%d" % [rk, c], o)
		g2.sfx("warn", 0.2, 0.3, true))
	P.later(g, e, dur + K.rn_stop, func(g2, _e2):
		g2.sfx("dash", 0.1, 0.45, true)
		for c in COLS: g2.morph("psb%d_%d" % [rk, c], {"kind": "psblade:red", "sp": K.bl_sp, "ntag": ""}))

## 검은 꽃: 기체 자리에 피었다가 꽃잎 다섯 장으로 터진다
static func black_flower(g, e) -> void:
	for p in g.players:
		if p.gone: continue
		var q := Vector2(p.x, p.y)
		_marker(g, q.x, q.y, K.bk_t, "x-ps-black")
		P.later(g, e, K.bk_t, func(g2, _e2):
			g2.efx("ps-black-bloom", q.x, q.y)
			g2.sfx("pop", 0.08, 0.35, true)
			var a: float = -PI / 2.0 + g2.rng.randf_range(-0.3, 0.3)
			P.ring_at(g2, q.x, q.y, K.bk_n, K.bk_sp, a, "pspetal:dark")
			P.ring_at(g2, q.x, q.y, K.bk_n, K.bk_sp2, a + PI / K.bk_n, "pspetal:dark"))

# ══ 3) 타화자재
static func _cw(g) -> float:
	return g.W / 3.0

static func _cell_of(g, p) -> int:
	return clampi(int(p.x / _cw(g)), 0, 2)

## 칸 하나를 고른 값: 게이지와 취함
static func _pay(g, e, p, kind: int) -> void:
	if K.ce_g[kind] > 0.0: g.gain(p, K.ce_g[kind])
	if kind == CUP: get_drunk(g, e)
	if kind != THORN: g.efx("ps-nectar" if kind == CUP else "efx-pop-pink", p.x, p.y - 4.0)

static func offer(g, e) -> void:   # 물건을 늘어놓는다. 자리는 매번 바뀐다
	g.boss_attack(e)
	var k := [CUP, FLOWER, THORN]
	for i in range(2, 0, -1):
		var j: int = g.rng.randi() % (i + 1)
		var t = k[i]; k[i] = k[j]; k[j] = t
	if k == e.v.get("last_k", []): k = [k[1], k[2], k[0]]
	e.v.last_k = k
	g.foe_var(e, "cells", {"t": e.pt, "k": k, "pick": []})
	g.sfx("warn", 0.2, 0.35, true)
	P.later(g, e, K.ce_pick, func(g2, e2): choose(g2, e2))

static func choose(g, e) -> void:   # 기체가 선 칸을 고른 것으로 친다
	var ce: Dictionary = e.v.cells.duplicate(true)
	for p in g.players:
		if p.gone: continue
		var c: int = _cell_of(g, p)
		if not ce.pick.has(c): ce.pick.append(c)
		_pay(g, e, p, ce.k[c])
	g.foe_var(e, "cells", ce)
	var cw: float = _cw(g)
	var ln: float = g.H - K.ce_top + 8.0
	for c in 3:
		if ce.pick.has(c): continue
		var x: float = (c + 0.5) * cw
		g.beam(x, K.ce_top, P.DOWN, {"warn": K.ce_warn, "life": 0.55, "width": cw - 2.0, "len": ln, "color": RED, "style": "x-ps-briar", "noflash": true})
		P.later(g, e, K.ce_warn, func(g2, _e2):
			g2.efx("ps-briar", x, g2.H - 1.0, {"sc": 1.0}))
	for c in 2:   # 고른 칸과 고르지 않은 칸 사이에는 가시 울타리가 남는다 (대시로만 넘는다)
		if ce.pick.has(c) != ce.pick.has(c + 1):
			g.beam((c + 1) * cw, K.ce_top, P.DOWN, {"warn": K.ce_warn, "life": K.ce_dur, "width": K.ce_gate, "len": ln, "color": RED, "style": "x-ps-gate", "noflash": true})
	g.sfx("boom", 0.2, 0.3, true)
	e.v.ce_on = e.pt + K.ce_warn
	e.v.ce_off = e.pt + K.ce_warn + K.ce_dur - 0.5
	for c in 3:
		e.cd["cl%d" % c] = 0.0
		e.v["cg%d" % c] = 1 + g.rng.randi() % 3

## 고른 물건이 부르는 공격: 고른 칸마다 위에서 줄이 내려온다. 비는 자리는 한 줄에 한 칸씩만 옮겨 간다
static func consequence(g, e) -> void:
	if not e.v.has("ce_on") or e.pt < e.v.ce_on or e.pt > e.v.ce_off: return
	var ce: Dictionary = e.v.cells
	for p in g.players:   # 대시로 옆 칸에 넘어가면 그 칸의 대가까지 함께
		if p.gone or p.dash_t > 0.0: continue
		var c: int = _cell_of(g, p)
		if ce.pick.has(c): continue
		ce = ce.duplicate(true)
		ce.pick.append(c)
		_pay(g, e, p, ce.k[c])
		g.foe_var(e, "cells", ce)
	var best := THORN
	for c in ce.pick:
		var kind: int = ce.k[c]
		best = mini(best, kind)
		if not P.tick(g, e, "cl%d" % c, K.ce_iv[kind]): continue
		var gap: int = K.ce_gap[kind]
		var s: int = clampi(int(e.v["cg%d" % c]) + (g.rng.randi() % 3) - 1, 0, 6 - gap)
		e.v["cg%d" % c] = s
		var x0: float = c * _cw(g)
		for i in 6:
			if i >= s and i < s + gap: continue
			g.shoot(x0 + 7.5 + i * 15.0, K.ce_top - 40.0, P.DOWN, K.ce_sp, ["psdew:gold", "pspetal:pink", "psthorn:dark"][kind], {"ghost": 0.35})
	if K.ce_fan[best] > 0.0 and P.tick(g, e, "cf", K.ce_fan[best]): blade_fan(g, e)

# ══ 4) 욕망을 부리는 하늘
static func spiral(g, e) -> void:
	if e.pt < float(e.v.get("quiet", 0.0)): return
	if P.tick(g, e, "sp", K.sp_iv):
		e.v.sa = float(e.v.get("sa", 0.0)) + K.sp_rot
		for i in 2: g.shoot(e.x, e.y, e.v.sa + PI * i, K.sp_sp, "pspetal:pink")

## 환희: 온 화면을 덮는다. 자리 넷이 뜨고, 빛나는 둘은 함정, 맨땅 둘만 안전하다. 하나는 늘 기체 가까이
static func rapture(g, e) -> void:
	g.boss_attack(e)
	var r: float = K.jy_r
	var pts: Array = []   # 앞 둘이 맨땅
	var ps: Array = g.players.filter(func(p): return not p.gone)
	for i in 4:
		var q := Vector2.ZERO
		for k in 40:
			q = Vector2(r + 6.0 + g.rng.randf() * (g.W - 2.0 * r - 12.0), 215.0 + g.rng.randf() * (g.H - 215.0 - r - 14.0))
			if i < 2 and i < ps.size():   # 기체마다 가까운 맨땅 하나 (바로 밑은 아니다)
				var tp = ps[i]
				var a: float = g.rng.randf() * TAU
				var dd: float = 38.0 + g.rng.randf() * 34.0
				q = Vector2(clampf(tp.x + cos(a) * dd, r + 6.0, g.W - r - 6.0), clampf(tp.y + sin(a) * dd, 200.0, g.H - r - 14.0))
			var ok := true
			for o in pts: if absf(o.x - q.x) < 2.0 * r + 8.0 and absf(o.y - q.y) < 2.0 * r + 8.0: ok = false
			if ok: break
		pts.append(q)
	for i in 4: _marker(g, pts[i].x, pts[i].y, K.jy_warn + (K.jy_life if i < 2 else 0.0), "x-ps-bare" if i < 2 else "x-ps-lure", {"width": r * 2.0})
	_cover(g, [Rect2(pts[0] - Vector2(r, r), Vector2(r, r) * 2.0), Rect2(pts[1] - Vector2(r, r), Vector2(r, r) * 2.0)])
	P.later(g, e, K.jy_warn - K.jy_quiet, func(_g2, e2): e2.v.quiet = e2.pt + K.jy_quiet + K.jy_life)   # 자리를 찾는 뒷부분에는 나선이 쉰다
	g.sfx("warn", 0.2, 0.45, true)
	P.later(g, e, K.jy_warn, func(g2, e2):
		g2.clear_ring(e2.x, e2.y, 900.0, 0.6)   # 환희가 꽃잎을 모두 쓸어 간다
		g2.efx("ps-rapture", e2.x, e2.y, {"sc": 2.6, "under": true})
		g2.efx("efx-flash-gold", 0.0, 0.0, {"follow": e2.id, "sc": 2.0})
		g2.sfx("boom", 0.3, 0.45, true))
	P.later(g, e, K.jy_warn + 0.35, func(g2, _e2):
		for i in [2, 3]:
			g2.efx("ps-black-bloom", pts[i].x, pts[i].y, {"sc": 1.2})
			P.ring_at(g2, pts[i].x, pts[i].y, K.lure_n, K.lure_sp, g2.rng.randf() * TAU, "pspetal:dark", {"ghost": 0.15}))

## 안전한 네모 둘을 뺀 온 화면을 세로 띠 광선으로 덮는다 (판정만, 그림은 marks 가 한 장으로 그린다)
static func _cover(g, safe: Array) -> void:
	var xs: Array = [-10.0, g.W + 10.0]
	for s in safe: xs.append_array([s.position.x, s.end.x])
	xs.sort()
	for i in xs.size() - 1:
		var x0: float = xs[i]
		var x1: float = xs[i + 1]
		if x1 - x0 < 1.0: continue
		var cx: float = (x0 + x1) / 2.0
		var y: float = -10.0
		var holes: Array = safe.filter(func(s): return cx > s.position.x and cx < s.end.x)
		holes.sort_custom(func(a, b): return a.position.y < b.position.y)
		for h in holes + [Rect2(0, g.H + 10.0, 1, 1)]:
			if h.position.y - y > 1.0:
				g.beam(cx, y, P.DOWN, {"warn": K.jy_warn, "life": K.jy_life, "width": x1 - x0, "len": h.position.y - y, "color": GOLD, "style": "x-ps-joy", "noflash": true})
			y = maxf(y, h.end.y)

# ══ 바닥: 모두 허락한다
## 부서진 가시 고리: 조각들이 기체 둘레에서 비스듬히 조여 든다. 조각 사이로 빠져나간다
static func fragments(g, e) -> void:
	for p in g.players:
		if p.gone: continue
		var off: float = g.rng.randf() * TAU
		var dir: float = 1.0 if g.rng.randf() < 0.5 else -1.0
		for i in K.fr_n:
			for j in K.fr_k:
				var th: float = off + TAU * i / K.fr_n + (j - (K.fr_k - 1) / 2.0) * 0.15
				P.charged(g, p.x + cos(th) * K.fr_r, p.y + sin(th) * K.fr_r, th + PI + dir * K.fr_skew, K.fr_sp, "psthorn:dark", K.fr_ghost, {"no_fx": j != 1})
	g.sfx("warn", 0.2, 0.35, true)

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	hover(g, e)
	if not e.v.has("down"):
		e.v.down = true
		e.v["_q"] = []
		g.boss_attack(e)
		g.clear_ring(e.x, e.y, 320.0, 1.7)
		g.efx("ps-rapture", 0.0, 0.0, {"follow": e.id, "sc": 2.4, "under": true})
		g.efx("ps-black-bloom", 0.0, 0.0, {"follow": e.id, "sc": 2.2})
		g.sfx("boom", 0.3, 0.5, true)
		e.v.cup_at = e.pt + 1.2
		e.cd["lo"] = 1.0
		e.v.lk = 0
	nectar(g, e, 3)
	if P.tick(g, e, "lo", K.lo_iv):
		e.v.lk += 1
		petal_rain(g, e, e.v.lk % 3, K.rn_dur, K.lo_rn_iv)
		P.later(g, e, K.rn_dur + K.rn_stop + 0.25, func(g2, e2): fragments(g2, e2))
		for t in [0.6, 2.2]: P.later(g, e, t, func(g2, e2): petal_ring(g2, e2))
	return true

var boss := {
	"id": "pasun", "name": "파순", "title": "욕망을 부리는 하늘의 천마", "color": PINK, "music": "boss-pasun",
	"music_phase": {2: "boss-pasun-2"},   # 타화자재부터 두 번째 곡
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초 (균열의 우로보로스와 같은 급, 임시값)
	"phase_t": [20, 22, 24, 26], "r": 15.0, "score": 30000,
	"phase_names": ["세 환영", "꽃비", "타화자재", "욕망을 부리는 하늘"],
	"phases": [
		# 1) 세 환영
		func(g, e):
			_start(g, e)
			P.run_later(g, e)
			hover(g, e)
			nectar(g, e)
			if not e.cd.has("dz"): e.cd["dz"] = K.dz_first
			if P.tick(g, e, "dz", K.dz_iv):
				var n: int = int(e.v.get("dn", 0))
				e.v.dn = n + 1
				if n < K.dz_two: call_daughters(g, e, [n % 3])
				else: call_daughters(g, e, [[0, 2], [1, 2]][n % 2])   # 갈애와 혐오는 함께 나오지 않는다
			if P.tick(g, e, "r1", K.r1_iv): petal_ring(g, e)
			if P.tick(g, e, "f1", K.f1_iv) and e.pt > float(e.v.get("still", 0.0)): blade_fan(g, e),
		# 2) 꽃비
		func(g, e):
			_start(g, e)
			P.run_later(g, e)
			hover(g, e)
			nectar(g, e)
			if not e.cd.has("rn"): e.cd["rn"] = 0.4
			if P.tick(g, e, "rn", K.rn_dur + K.rn_stop + K.rn_rest):
				g.boss_attack(e)
				var n: int = int(e.v.get("rm", 0))
				e.v.rm = n + 1
				petal_rain(g, e, n % 3, K.rn_dur, K.rn_iv)
				for t in [0.5, 1.5]: P.later(g, e, t, func(g2, e2): black_flower(g2, e2))
				for t in ([0.9] if n == 0 else [0.9, 2.1]): P.later(g, e, t, func(g2, e2): blade_fan(g2, e2))
				P.later(g, e, K.rn_dur + K.rn_stop + 0.3, func(g2, e2): petal_ring(g2, e2)),
		# 3) 타화자재
		func(g, e):
			_start(g, e)
			P.run_later(g, e)
			hover(g, e)
			nectar(g, e)
			if not e.cd.has("ce"): e.cd["ce"] = K.ce_first
			if P.tick(g, e, "ce", K.ce_pick + K.ce_warn + K.ce_dur + K.ce_rest): offer(g, e)
			consequence(g, e)
			if P.tick(g, e, "r3", K.r3_iv): petal_ring(g, e, 16)
			if P.tick(g, e, "bk", K.bk3_iv): black_flower(g, e),
		# 4) 욕망을 부리는 하늘. 체력 12% 아래는 모두 허락한다
		func(g, e):
			_start(g, e)
			if finale(g, e): return
			P.run_later(g, e)
			hover(g, e)
			nectar(g, e)
			if not e.cd.has("jy"): e.cd["jy"] = K.jy_first
			if P.tick(g, e, "jy", K.jy_iv): rapture(g, e)
			spiral(g, e)
			if P.tick(g, e, "r4", K.r4_iv) and e.pt > float(e.v.get("quiet", 0.0)): petal_ring(g, e, 12, 74.0)
			if P.tick(g, e, "f4", K.f4_iv) and e.pt > float(e.v.get("quiet", 0.0)): blade_fan(g, e),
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
	g.foe_var(e, "cups", [])
	g.foe_var(e, "drunk", 0)
	g.foe_var(e, "cells", {})
	g.foe_var(e, "dz", [])
	g.efx("ps-black-bloom", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
	match e.phase:
		1: g.efx("efx-forest-petals", 0.0, -10.0, {"follow": e.id, "sc": 1.6})
		2:
			g.efx("ps-nectar", 0.0, 14.0, {"follow": e.id, "sc": 1.6})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 1.6})
		3:
			g.efx("ps-rapture", 0.0, 0.0, {"follow": e.id, "sc": 2.0, "under": true})
			g.efx("efx-flash-gold", 0.0, 0.0, {"follow": e.id, "sc": 2.2})
			g.sfx("boom", 0.3, 0.5, true)

# ══ 그리기 (보기용. 호스트·게스트가 각자 그린다)
static func _tex_at(c: CanvasItem, n: String, ctr: Vector2, sc: float, col: Color, rot := 0.0) -> void:
	var tx := _tex(n)
	if tx == null: return
	c.draw_set_transform(ctr + D.off, rot, Vector2(sc, sc))
	c.draw_texture(tx, -tx.get_size() / 2.0, col)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _glow_dot(p: Vector2, col: Color, r: float) -> void:
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(p + D.off, r, col))

static func _label(c: CanvasItem, txt: String, x: float, y: float, col: Color) -> void:
	var tw: float = FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	c.draw_string_outline(FONT, Vector2(roundf(x - tw / 2.0), y) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color(0.08, 0.02, 0.06, col.a))
	c.draw_string(FONT, Vector2(roundf(x - tw / 2.0), y) + D.off, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)

## 칸을 채우는 향 안개: 성운 결(strip-rift)이 천천히 피어오른다. 탄이 잘 보이게 옅게 둔다
static func _mist(c: CanvasItem, g, r: Rect2, col: Color) -> void:
	var s: Dictionary = g.A.fx["strip-rift"]
	c.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	c.draw_texture_rect_region(s.tex, Rect2(r.position + D.off, r.size), Rect2(r.position * s.d + Vector2(g.time * 9.0, g.time * 26.0).posmodv(s.tex.get_size()), r.size * s.d), col)

## 표시 광선 그리기 (니힐의 바닥 nihil_floor.gd 도 부른다)
static func marks(c: CanvasItem, g) -> void:
	var joy = null
	var bare: Array = []
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-ps-joy": joy = b
			"x-ps-bare": bare.append(b)
			"x-ps-briar":
				var r := Rect2(b.x - b.width / 2.0, b.y, b.width, b.len)
				var k: float = clampf(b.t / b.warn, 0.0, 1.0)
				var ba: float = 0.12 + 0.2 * k if b.t < b.warn else 0.5 * (1.0 - (b.t - b.warn) / b.life)
				c.draw_rect(Rect2(r.position + D.off, r.size), Color(0.52, 0.02, 0.13, ba * 0.8))
				_mist(c, g, r, Color(1.0, 0.2, 0.4, ba * 1.1))
			"x-ps-gate": _draw_gate(c, g, b)
			"x-ps-black":
				var k: float = clampf(b.t / b.warn, 0.0, 1.0)
				_tex_at(c, "flower-black", Vector2(b.x, b.y), 0.16 + 0.4 * k, Color(1.5, 1.2, 1.4, 0.45 + 0.5 * k), k * 1.2)
				c.draw_arc(Vector2(b.x, b.y) + D.off, lerpf(26.0, 11.0, k), 0.0, TAU, 24, Color(Color(RED), 0.35 + 0.5 * k), 1.0)
			"x-ps-spill":
				_tex_at(c, "cup-spill", Vector2(b.x, b.y + 3.0), 0.5, Color(1, 1, 1, 1.0 - b.t / b.warn))
	if joy: _draw_joy(c, g, joy, bare)
	for b in g.beams:
		if b.dead: continue
		if b.style == "x-ps-lure": _draw_spot(c, g, b, true)
		elif b.style == "x-ps-bare": _draw_spot(c, g, b, false)

## 가시 울타리: 예고 동안은 붉은 선, 켜지면 검은 줄기에 가시
static func _draw_gate(c: CanvasItem, g, b) -> void:
	var y1: float = b.y + b.len
	if b.t < b.warn:
		c.draw_line(Vector2(b.x, b.y) + D.off, Vector2(b.x, y1) + D.off, Color(Color(RED), 0.4 + 0.5 * absf(sin(b.t * 14.0))), 1.0)
		return
	var a: float = clampf((b.warn + b.life - b.t) / 0.25, 0.0, 1.0)
	var h: float = b.len * clampf((b.t - b.warn) / 0.18, 0.0, 1.0)
	var y: float = y1
	var i := 0
	while y > y1 - h:
		var x: float = b.x + sin(y * 0.12) * 1.6
		var x2: float = b.x + sin((y - 6.0) * 0.12) * 1.6
		c.draw_line(Vector2(x, y) + D.off, Vector2(x2, y - 6.0) + D.off, Color(0.75, 0.12, 0.3, a), 4.0)
		c.draw_line(Vector2(x, y) + D.off, Vector2(x2, y - 6.0) + D.off, Color(0.08, 0.02, 0.06, a), 2.0)
		var s: float = 1.0 if i % 2 else -1.0
		c.draw_line(Vector2(x, y - 3.0) + D.off, Vector2(x + s * 5.0, y - 6.0) + D.off, Color(1.0, 0.3, 0.45, a), 1.0)
		y -= 6.0
		i += 1

## 환희: 예고 동안 하늘이 금빛으로 차오르고, 덮는 순간 온 화면이 금빛과 꽃잎이 된다. 맨땅 자리는 그대로 어둡다
static func _draw_joy(c: CanvasItem, g, b, bare: Array) -> void:
	var on: bool = b.t >= b.warn
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var a: float = 0.05 + 0.13 * k * k if not on else 0.62 * (1.0 - clampf((b.t - b.warn) / b.life, 0.0, 1.0) * 0.7)
	var rs: Array = bare.map(func(q): return Rect2(q.x - q.width / 2.0, q.y - q.width / 2.0, q.width, q.width))
	var col: Color = Color(1.0, 0.8, 0.45, a)
	# 맨땅 둘을 비우고 가로로 나눠 칠한다
	var ys: Array = [0.0, g.H]
	for r in rs: ys.append_array([r.position.y, r.end.y])
	ys.sort()
	for i in ys.size() - 1:
		if ys[i + 1] - ys[i] < 0.5: continue
		var my: float = (ys[i] + ys[i + 1]) / 2.0
		var x := 0.0
		var hs: Array = rs.filter(func(r): return my > r.position.y and my < r.end.y)
		hs.sort_custom(func(p, q): return p.position.x < q.position.x)
		for h in hs:
			if h.position.x > x: c.draw_rect(Rect2(Vector2(x, ys[i]) + D.off, Vector2(h.position.x - x, ys[i + 1] - ys[i])), col)
			x = maxf(x, h.end.x)
		if x < g.W: c.draw_rect(Rect2(Vector2(x, ys[i]) + D.off, Vector2(g.W - x, ys[i + 1] - ys[i])), col)
	if on:
		for i in 60:
			var p := Vector2(fposmod(i * 71.3 + b.t * 130.0, g.W), fposmod(i * 47.9 + b.t * 260.0, g.H))
			if rs.any(func(r): return r.grow(4.0).has_point(p)): continue
			_tex_at(c, "petal", p, 0.4, Color(1, 1, 1, a * 1.4), i + b.t * 6.0)

## 자리: 함정은 꽃과 금빛 고리로 화려하고, 안전한 곳은 아무 장식이 없는 맨땅이다
static func _draw_spot(c: CanvasItem, g, b, lure: bool) -> void:
	var q := Vector2(b.x, b.y)
	var r: float = b.width / 2.0
	var k: float = clampf(b.t / 0.25, 0.0, 1.0)
	if lure:
		c.draw_circle(q + D.off, r, Color(1.0, 0.75, 0.4, 0.22 * k))
		c.draw_arc(q + D.off, r, 0.0, TAU, 32, Color(1.0, 0.85, 0.4, 0.9 * k), 1.5)
		c.draw_arc(q + D.off, r - 4.0, 0.0, TAU, 32, Color(1.0, 0.6, 0.8, 0.7 * k), 1.0)
		for i in 5:
			var th: float = g.time * 0.8 + TAU * i / 5.0
			_tex_at(c, "flower", q + Vector2.from_angle(th) * (r - 2.0), 0.24, Color(1, 1, 1, k), th)
		_tex_at(c, "flower", q, 0.5, Color(1, 1, 1, k), g.time * 0.5)
		_glow_dot(q, Color(0.45, 0.3, 0.15) * k, r)
	else:
		var rr := Rect2(q - Vector2(r, r) + D.off, Vector2(r, r) * 2.0)
		c.draw_rect(rr, Color(0.16, 0.11, 0.1, 0.75 * k))
		c.draw_rect(rr.grow(-0.5), Color(0.62, 0.52, 0.46, 0.85 * k), false, 1.0)
		for i in 5: c.draw_rect(Rect2(q + Vector2(fmod(i * 17.0, 34.0) - 17.0, fmod(i * 23.0 + 5.0, 34.0) - 17.0) + D.off, Vector2(3, 1)), Color(0.45, 0.36, 0.32, 0.8 * k))

## 멈춘 꽃잎의 방향선 (니힐의 바닥도 부른다)
static func marks_fx(c: CanvasItem, g) -> void:
	for b in g.bul:
		if b.dead or b.sp > 1.0 or not b.tag.begins_with("psb"): continue
		var u := Vector2.from_angle(b.ang)
		c.draw_line(Vector2(b.x, b.y) + u * 6.0 + D.off, Vector2(b.x, b.y) + u * 46.0 + D.off, Color(1.0, 0.25, 0.4, 0.55), 1.0)

## 환영 하나: 파순의 시트에 색을 입힌다. 쉬는 동안은 옅고, 나설 때 밝아진다
static func _draw_daughters(c: CanvasItem, g, e, a: float) -> void:
	var B: Dictionary = g.A.bosses[e.def.id].sheet
	var src: Rect2 = g.A.boss_src(B, g.boss_frame(e))
	var ds: Vector2 = g.A.boss_size(B) * 0.78
	var tm: float = _tm(g, e)
	var lit := {}
	for z in e.v.get("dz", []):
		var u: float = tm - z[1]
		if u < 2.6: lit[z[0]] = clampf(u / K.dz_warn, 0.0, 1.0) * clampf((2.6 - u) / 0.5, 0.0, 1.0)
	for i in 3:
		var d: Dictionary = DAU[i]
		var k: float = lit.get(i, 0.0)
		var y: float = d.y + sin(g.time * 1.3 + i * 2.0) * 2.0
		var col: Color = d.mod
		if k > 0.0: _glow_dot(Vector2(d.x, y), Color(d.col) * (0.3 * k * a), 20.0)
		if i == 1:   # 혐오는 어두워서 붉은 테로 윤곽을 세운다
			for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1)]:
				c.draw_texture_rect_region(B.white, Rect2((Vector2(d.x, y) - ds / 2.0 + o).round() + D.off, ds), src, Color(0.9, 0.15, 0.35, (0.16 + 0.6 * k) * a))
		c.draw_texture_rect_region(B.tex, Rect2((Vector2(d.x, y) - ds / 2.0).round() + D.off, ds), src, Color(col.r, col.g, col.b, (0.24 + 0.71 * k) * a))
		if k > 0.0: _label(c, d.name, d.x, y + ds.y / 2.0 + 8.0, Color(Color(d.col), k))

static func _draw_cells(c: CanvasItem, g, e) -> void:
	var ce: Dictionary = e.v.get("cells", {})
	if ce.is_empty(): return
	var u: float = _tm(g, e) - ce.t
	var all: float = K.ce_pick + K.ce_warn + K.ce_dur
	if u < 0.0 or u > all: return
	var cw: float = _cw(g)
	var picking: bool = ce.pick.is_empty()
	var mc: int = _cell_of(g, g.me)
	for i in 3:
		var kind: int = ce.k[i]
		var x: float = (i + 0.5) * cw
		var on: bool = i == mc if picking else ce.pick.has(i)
		var a: float = clampf(u / 0.3, 0.0, 1.0) * clampf((all - u) / 0.3, 0.0, 1.0)
		if not picking and not on: continue
		var tint: Color = [Color(1.0, 0.8, 0.3), Color(1.0, 0.6, 0.78), Color(0.55, 0.45, 0.5)][kind]
		c.draw_rect(Rect2(Vector2(i * cw + 1.0, K.ce_top) + D.off, Vector2(cw - 2.0, g.H - K.ce_top)), Color(tint, (0.09 if on else 0.04) * a))
		_mist(c, g, Rect2(i * cw + 1.0, K.ce_top, cw - 2.0, g.H - K.ce_top), Color(tint, (0.3 if on else 0.1) * a))
		if picking:
			var y: float = 262.0 + sin(g.time * 2.4 + i) * 2.0
			if kind == CUP: _glow_dot(Vector2(x, y), Color(0.4, 0.3, 0.08) * a, 14.0)
			_tex_at(c, ["cup", "flower", "thorn"][kind], Vector2(x, y), 0.62 if on else 0.5, Color(1, 1, 1, (1.0 if on else 0.75) * a))
			_label(c, ["금잔", "꽃", "가시"][kind], x, y + 30.0, Color(tint.lightened(0.3), a))
			_label(c, ["게이지+20 취함", "게이지+8", "얻는 것 없음"][kind], x, y + 42.0, Color(1, 1, 1, 0.75 * a))
	if picking:   # 남은 시간과 경계
		var k: float = clampf(u / K.ce_pick, 0.0, 1.0)
		for i in 2:
			var x: float = (i + 1) * cw
			c.draw_line(Vector2(x, K.ce_top) + D.off, Vector2(x, g.H) + D.off, Color(1.0, 0.75 - 0.5 * k, 0.6 - 0.3 * k, 0.35 + 0.5 * k), 1.0)
		c.draw_rect(Rect2(Vector2(mc * cw + 6.0, K.ce_top + 6.0) + D.off, Vector2((cw - 12.0) * (1.0 - k), 2.0)), Color(1.0, 0.9, 0.7, 0.9))

## 몸 뒤: 하늘빛, 깨진 가시 고리, 환영, 칸, 표시 광선, 잔
static func draw_back(c: CanvasItem, g, e) -> void:
	if e.state == "enter" or e.state == "leave": return
	var a: float = 1.0 if e.state != "down" else maxf(0.0, 1.0 - e.st * 0.6)
	if a <= 0.0: return
	var low: bool = e.phase == 3 and e.hp / e.mx < 0.12
	if e.phase == 3: c.draw_rect(Rect2(D.off, Vector2(g.W, g.H)), Color(0.55, 0.3, 0.12, 0.12 * a) if not low else Color(0.4, 0.02, 0.12, 0.16 * a))
	for i in 12 + 6 * e.phase:   # 흩날리는 꽃잎 (배경. 탄과 헷갈리지 않게 작고 옅게)
		var y: float = fposmod(g.time * (14.0 + fmod(i * 7.3, 12.0)) + i * 53.0, g.H + 20.0) - 10.0
		var x: float = fposmod(i * 91.0 + sin(g.time * 0.7 + i) * 16.0, g.W)
		c.draw_rect(Rect2(Vector2(x, y) + D.off, Vector2(2, 1)), Color(0.8, 0.45, 0.6, 0.28 * a))
	# 가시 고리: 페이즈마다 더 벌어진다. 바닥에서는 부서져 사라진다
	if not low:
		var tx := "halo" if e.phase == 0 else "halo-broken"
		_tex_at(c, tx, Vector2(e.x, e.y - 14.0 + sin(g.time * 1.4) * 1.5), 0.62 + 0.09 * e.phase, Color(1.9, 1.2, 1.4, 0.9 * a), sin(g.time * 0.6) * 0.06)
	if e.phase == 0 and e.state == "fight": _draw_daughters(c, g, e, a * clampf(_tm(g, e) / 0.8, 0.0, 1.0))
	if e.state == "fight" and e.phase == 2: _draw_cells(c, g, e)
	marks(c, g)
	if e.state != "fight": return
	for q in e.v.get("cups", []):
		var u: float = _tm(g, e) - q[3]
		var end: float = clampf(K.cup_life - u, 0.0, K.cup_life)
		var ca: float = clampf(u / 0.3, 0.0, 1.0) * (1.0 if end > 1.2 or int(u * 10.0) % 2 == 0 else 0.45)
		var p := Vector2(q[1], q[2] + sin(g.time * 3.0 + q[0]) * 2.0)
		_glow_dot(p, Color(0.4, 0.28, 0.08) * ca, 12.0)
		_tex_at(c, "cup", p, 0.5, Color(1, 1, 1, ca))
		c.draw_arc(p + D.off, 15.0, -PI / 2.0, -PI / 2.0 + TAU * end / K.cup_life, 28, Color(1.0, 0.85, 0.45, 0.6 * ca), 1.0)

## 몸 앞(탄 위): 방향선, 취함을 보여 주는 머리 위 꽃 세 송이
static func draw_fx(c: CanvasItem, g, e) -> void:
	if e.state != "fight": return
	marks_fx(c, g)
	var n: int = drunk(e)
	for i in 3:
		var p := Vector2(e.x + (i - 1) * 13.0, e.y - 43.0 - (2.0 if i == 1 else 0.0))
		if i < n:
			_glow_dot(p, Color(0.4, 0.15, 0.25), 6.0)
			_tex_at(c, "flower", p, 0.26, Color.WHITE, sin(g.time * 2.0 + i) * 0.3)
		else: _tex_at(c, "flower", p, 0.2, Color(0.35, 0.22, 0.3, 0.6))
