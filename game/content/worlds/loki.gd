# 오로라 빙하 성채의 세 번째 구역 보스: 서리 거인 로키 흐베드룽그 (GDD 3.5). aurora.gd 의 more_bosses 로 이어진다.
# 거짓과 끝나지 않는 겨울: 속 빈 가짜 그림자를 섞어 거인의 손으로 내리찍고, 끊어진 사슬을 휘두르고, 겨울을 통째로 쏟아붓는다.
# 색은 서리 청록·남색·검은 사슬. 소품 그림: assets/bosses/loki-hand.png(거인의 손)·loki-berg.png(빙산)·loki-serpent.png(얼음 뱀 머리) — 2배 밀도.
# 이펙트: loki-slam(얼음이 터지는 자리. 니힐 메아리 -nihil). 탄 iceblade:cyan(사슬 끝 칼날)·serp:cyan·serphead:cyan(뱀)·shard:cyan·flake:white·kitsune:blue.
# 광선 모양(그리기가 직접 그린다): x-lk-hand 진짜 손 그림자와 손, x-lk-fake 가짜 그림자, x-lk-clap 양손, x-lk-ice 얼음 금, x-lk-whip 사슬 채찍,
# x-lk-chain 사슬 우리, x-lk-snow 눈사태, x-lk-berg 빙산(그림만), x-lk-wind 바람(미는 구역). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const T_HAND = preload("res://assets/bosses/loki-hand.png")
const T_BERG = preload("res://assets/bosses/loki-berg.png")
const T_CHAIN = preload("res://assets/bullets/chain-cyan.png")

const COL := "5ad8ff"     # 서리 (보스 색)
const DEEP := "1c3a78"    # 깊은 얼음
const VENOM := "9affc8"   # 독 자국 (가짜의 기색)

const K := {
	# 1) 거인의 손: 기체 자리에 진짜 그림자, 옆에 가짜(속이 비고 깜빡인다). 내리찍으면 얼음 조각 고리와 손가락 금 다섯. 세 번째마다 양손 박수
	"hd_iv": 2.35, "hd_first": 0.9, "hd_warn": 1.05, "hd_life": 0.3, "hd_r": 54.0, "hd_n": 12, "hd_sp": 62.0,
	"ck_n": 5, "ck_len": 96.0, "ck_w": 9.0, "ck_warn": 0.6, "ck_life": 0.22,
	"cl_warn": 1.25, "cl_life": 0.28, "cl_w": 46.0, "cl_n": 9, "cl_sp": 70.0,
	"fn_iv": 2.35, "fn_first": 2.0, "fn_n": 5, "fn_spread": 0.9, "fn_sp": 104.0, "fn_t": 0.4,
	# 2) 끊어진 사슬: 채찍이 한쪽 벽에서 기체를 wh_over 만큼 지나친 데까지 훑고, wh_gap 초 뒤 반대쪽에서 되훑는다. 끝에서 칼날이 터진다.
	#    사슬 우리: 기체 둘레를 비켜 사슬 넷이 화면을 가로지른 뒤 그 안으로 칼날 부채
	"wh_iv": 6.4, "wh_first": 1.0, "wh_warn": 0.95, "wh_n": 13, "wh_step": 0.045, "wh_over": 0.24, "wh_gap": 1.25, "wh_w": 11.0, "wh_len": 430.0, "wh_bl": 9, "wh_sp": 78.0,
	"cg_iv": 6.4, "cg_first": 4.0, "cg_warn": 1.0, "cg_life": 1.9, "cg_off": 46.0, "cg_w": 5.0,
	"bl_iv": 1.6, "bl_n": 3, "bl_sp": 112.0,
	# 3) 끝나지 않는 겨울: 서리 누적(cfg.gd FROST) + 옆바람. 빙산 둘이 솟고 눈사태가 화면을 덮는다. 빙산 뒤(아래)만 안전하다
	"av_iv": 8.4, "av_first": 1.6, "av_warn": 2.0, "av_life": 1.1, "av_y": 128.0, "bg_w": 50.0,
	"wd_push": 15.0,
	"sw_iv": 0.2, "sw_sp": 58.0, "sw_av": 0.41, "sh_iv": 2.4, "sh_n": 5, "sh_sp": 100.0,
	# 바닥(12% 아래) 라그나로크 흉내: 손이 빠르게 번갈아 내리찍고 양손 박수와 눈송이 고리
	"fz_iv": 1.5, "fz_first": 1.3, "fz_cl": 5.6, "fz_rg": 2.6, "fz_n": 14, "fz_sp": 56.0,
	# 겹 1 얼음 뱀(2구역부터): 옆에서 들어와 물결치며 가로지른다. 겹 2 도깨비불(3구역): 넷이 둘러싸고 둘은 가짜
	"L1_iv": 7.5, "L1_first": 3.0, "L1_n": 15, "L1_dt": 0.1, "L1_sp": 92.0, "L1_wa": 0.75, "L1_wf": 2.6,
	"L2_iv": 7.0, "L2_first": 4.5, "L2_t": 1.0, "L2_r": 74.0, "L2_sp": 96.0,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 가짜 그림자 하나(끊기지 않은 흰 테두리)가 진짜 손이 찍힌 뒤 beat 초 만에 진짜로 내리찍는다. 조각은 n0·n1 개, 얼음 금은 ck 갈래로 나눈다.
# 강화 2: 빙산 둘 가운데 금이 간 쪽이 눈사태를 hold 초만 막고 무너진다. 눈사태의 예고는 warn 초로 늘리고, 무너질 칸에는 fall 초 전부터 예고가 깔린다
const LD := {"beat": 0.8, "n0": 7, "n1": 6, "ck": 3, "warn": 2.5, "hold": 0.35, "fall": 1.3}

static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": style, "noflash": true}.merged(o, true))

static func _rest(e) -> bool:
	return e.hp / e.mx < 0.12

# ══ 1) 거인의 손
## 진짜 손: 그림자가 짙어지다 warn 뒤에 내리찍는다 (판정은 hd_r 네모)
static func _hand(g, e, q: Vector2, warn: float, n: int = K.hd_n, ck: int = K.ck_n) -> void:
	var r: float = K.hd_r / 2.0
	g.beam(q.x, q.y - r, P.DOWN, {"warn": warn, "life": K.hd_life, "width": K.hd_r, "len": K.hd_r, "color": COL, "style": "x-lk-hand", "noflash": true})
	P.later(g, e, warn, func(g2, e2):
		g2.efx("loki-slam", q.x, q.y + 6.0, {"sc": 1.15})
		g2.sfx("boom", 0.1, 0.5, true)
		g2.shake = maxf(g2.shake, 0.25)
		var o: float = g2.rng.randf() * TAU
		P.ring_at(g2, q.x, q.y, n, K.hd_sp, o, "shard:cyan", {"ghost": 0.35})
		for i in ck:
			g2.beam(q.x, q.y, o + 0.2 + i * TAU / ck, {"warn": K.ck_warn, "life": K.ck_life, "width": K.ck_w, "len": K.ck_len, "color": COL, "style": "x-lk-ice", "noflash": true}))

## 가짜 그림자: 속이 비고 깜빡이다 눈가루로 흩어진다 (맞지 않는다)
static func _fake(g, e, q: Vector2, warn: float) -> void:
	_marker(g, q.x, q.y, P.DOWN, warn, "x-lk-fake")
	P.later(g, e, warn, func(g2, _e2): g2.efx("efx-gather-white", q.x, q.y, {"sc": 1.2, "a": 0.7}))

## 심도 강화 1 · 늦은 손: 가짜인 척 비어 있던 그림자가 진짜 손이 찍힌 뒤 한 박자 만에 차올라 내리찍는다. 테두리가 끊기지 않아 가짜와 구분된다
static func _late(g, e, q: Vector2, warn: float) -> void:
	_marker(g, q.x, q.y, P.DOWN, warn, "x-lk-late")
	P.later(g, e, warn, func(g2, e2): _hand(g2, e2, q, LD.beat, LD.n1, LD.ck))

static func _spot(g, q: Vector2) -> Vector2:
	return Vector2(clampf(q.x, 30.0, g.W - 30.0), clampf(q.y, 165.0, g.H - 34.0))

## 양손 박수: 왼쪽·오른쪽에서 기체 높이로 손이 뻗어 나와 가운데서 맞부딪친다
static func _clap(g, e, y: float) -> void:
	var w: float = K.cl_warn
	for s in [0, 1]:
		g.beam(0.0 if s == 0 else g.W, y, 0.0 if s == 0 else PI, {"warn": w, "life": K.cl_life, "width": K.cl_w, "len": g.W / 2.0, "color": COL, "style": "x-lk-clap", "noflash": true})
	P.later(g, e, w, func(g2, _e2):
		g2.efx("loki-slam", g2.W / 2.0, y, {"sc": 1.3})
		g2.sfx("boom", 0.1, 0.6, true)
		g2.shake = maxf(g2.shake, 0.35)
		for s in [-1.0, 1.0]:
			for i in K.cl_n:
				g2.shoot(g2.W / 2.0, y, s * PI / 2.0 + (float(i) / (K.cl_n - 1) - 0.5) * 2.0, K.cl_sp, "shard:cyan", {"ghost": 0.3}))

static func _hands(g, e, warn: float, fakes: int, late := false) -> void:
	g.boss_attack(e, "attack")
	g.sfx("warn", 0.2, 0.4, true)
	var tp = g.target_for(e.x, e.y)
	var q: Vector2 = _spot(g, Vector2(tp.x, tp.y))
	if late: _hand(g, e, q, warn, LD.n0, LD.ck)
	else: _hand(g, e, q, warn)
	var s: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for i in fakes:
		var f := Vector2(q.x + s * (72.0 + g.rng.randf() * 20.0) * (1.0 if i == 0 else -1.0), q.y + (g.rng.randf() - 0.5) * 70.0)
		if f.x < 26.0 or f.x > g.W - 26.0: f.x = q.x - (f.x - q.x)
		if late and i == 0: _late(g, e, _spot(g, f), warn)
		else: _fake(g, e, _spot(g, f), warn)

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "mv", 2.6): e.v.pos = Vector2(70.0 + g.rng.randf() * 130.0, 80.0 + g.rng.randf() * 16.0)
	if not e.cd.has("h"): e.cd["h"] = K.hd_first
	if P.tick(g, e, "h", K.hd_iv):
		e.v.hn = e.v.get("hn", 0) + 1
		if e.v.hn % 3 == 0:
			g.boss_attack(e, "attack")
			g.sfx("warn", 0.2, 0.45, true)
			_clap(g, e, clampf(g.target_for(e.x, e.y).y, 170.0, g.H - 30.0))
		else: _hands(g, e, K.hd_warn, 2, g.deep(e) >= 1)
	if not e.cd.has("f"): e.cd["f"] = K.fn_first
	if P.tick(g, e, "f", K.fn_iv):
		P.charged_fan(g, e, P.aim(g, e), K.fn_n, K.fn_spread, K.fn_sp, "flake:white", K.fn_t)

# ══ 2) 끊어진 사슬
## 채찍: s 쪽 벽(1 오른쪽, -1 왼쪽)에서 a1 까지 부채꼴을 차례로 훑는다
static func _whip(g, e, s: float, a1: float) -> void:
	g.boss_attack(e, "attack2")
	var a0: float = P.DOWN - s * 1.5
	var x: float = e.v.pos.x
	var y: float = e.v.pos.y
	for i in K.wh_n:
		var a: float = lerpf(a0, a1, float(i) / (K.wh_n - 1))
		g.beam(x, y, a, {"warn": K.wh_warn + i * K.wh_step, "life": 0.1, "width": K.wh_w, "len": K.wh_len, "color": COL, "style": "x-lk-whip", "noflash": true})
	P.later(g, e, K.wh_warn, func(g2, _e2): g2.sfx("boom", 0.1, 0.35, true))
	P.later(g, e, K.wh_warn + K.wh_n * K.wh_step, func(g2, _e2):
		# 사슬이 다 펴진 끝: 칼날이 튄다
		var q: Vector2 = Vector2(x, y) + Vector2.from_angle(a1) * 250.0
		q = Vector2(clampf(q.x, 12.0, g2.W - 12.0), q.y)
		g2.efx("loki-slam", q.x, q.y, {"sc": 0.7})
		P.ring_at(g2, q.x, q.y, K.wh_bl, K.wh_sp, g2.rng.randf() * TAU, "iceblade:cyan", {"ghost": 0.3}))

static func _whips(g, e) -> void:
	e.v.pos = Vector2(g.W / 2.0, 82.0)
	g.sfx("warn", 0.2, 0.45, true)
	var tp = g.target_for(e.x, e.y)
	var a: float = atan2(tp.y - 82.0, tp.x - g.W / 2.0)
	var s: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	e.v.busy = e.pt + K.wh_warn + K.wh_gap + 1.0
	# 각은 아래(DOWN)에서 s 쪽으로 재므로, 기체를 지나친 데는 DOWN + s 쪽이 된다
	_whip(g, e, s, clampf(a + s * K.wh_over, P.DOWN - 0.75, P.DOWN + 0.75))
	P.later(g, e, K.wh_gap, func(g2, e2):
		var t2 = g2.target_for(e2.x, e2.y)
		var b: float = atan2(t2.y - 82.0, t2.x - g2.W / 2.0)
		_whip(g2, e2, -s, clampf(b - s * K.wh_over, P.DOWN - 0.75, P.DOWN + 0.75)))

## 사슬 우리: 기체 둘레 cg_off 떨어진 네 줄이 기울어 화면을 가로지른다
static func _cage(g, e) -> void:
	g.boss_attack(e, "attack2")
	g.sfx("warn", 0.2, 0.45, true)
	var tp = g.target_for(e.x, e.y)
	var o: float = (g.rng.randf() - 0.5) * 0.7
	for i in 4:
		var n: float = o + i * PI / 2.0
		var q: Vector2 = Vector2(tp.x, tp.y) + Vector2.from_angle(n) * (K.cg_off + g.rng.randf() * 10.0)
		var a: float = n + PI / 2.0
		q -= Vector2.from_angle(a) * 560.0
		g.beam(q.x, q.y, a, {"warn": K.cg_warn, "life": K.cg_life, "width": K.cg_w, "len": 1120.0, "color": COL, "style": "x-lk-chain", "noflash": true})

static func phase2(g, e) -> void:
	P.run_later(g, e)
	if not e.v.has("pos"): e.v.pos = Vector2(g.W / 2.0, 82.0)
	if not e.cd.has("w"): e.cd["w"] = K.wh_first
	if P.tick(g, e, "w", K.wh_iv): _whips(g, e)
	if not e.cd.has("c"): e.cd["c"] = K.cg_first
	if P.tick(g, e, "c", K.cg_iv): _cage(g, e)
	var busy: bool = e.pt < e.v.get("busy", -1.0)
	if not busy:
		if P.tick(g, e, "mv", 2.0): e.v.pos = Vector2(80.0 + g.rng.randf() * 110.0, 82.0)
		if P.tick(g, e, "b", K.bl_iv): P.charged_fan(g, e, P.aim(g, e), K.bl_n, 0.44, K.bl_sp, "iceblade:cyan", 0.4)

# ══ 3) 끝나지 않는 겨울
## 눈사태: 빙산 둘이 솟은 뒤 눈이 쏟아진다. 빙산이 막은 세로 칸은 빙산 위까지만 덮인다
static func _avalanche(g, e) -> void:
	g.boss_attack(e, "attack3")
	g.sfx("warn", 0.2, 0.55, true)
	var xs := [48.0 + g.rng.randf() * 56.0, 166.0 + g.rng.randf() * 56.0]
	var ys := [236.0 + g.rng.randf() * 40.0, 236.0 + g.rng.randf() * 40.0]
	var hw: float = K.bg_w / 2.0
	# 심도 강화 2: 한쪽 빙산에 금이 가 있다 (cr 번째, -1 이면 없음)
	var cr: int = g.rng.randi() % 2 if g.deep(e) >= 2 else -1
	var wn: float = LD.warn if cr >= 0 else K.av_warn
	var o := {"warn": wn, "life": K.av_life, "color": COL, "style": "x-lk-snow", "noflash": true}
	var edge := [0.0, xs[0] - hw, xs[0] + hw, xs[1] - hw, xs[1] + hw, g.W]
	for i in 3:
		var l: float = edge[i * 2]
		var r: float = edge[i * 2 + 1]
		g.beam((l + r) / 2.0, K.av_y, P.DOWN, o.merged({"width": r - l, "len": g.H - K.av_y}))
	for i in 2:
		if i == cr:
			# 금 간 빙산: hold 초만 버티다 무너지고, 그 칸도 눈에 덮인다
			_marker(g, xs[i], ys[i], P.DOWN, wn + LD.hold + 0.35, "x-lk-bergc")
			g.beam(xs[i], K.av_y, P.DOWN, o.merged({"width": K.bg_w, "len": ys[i] - 20.0 - K.av_y}))
			P.later(g, e, 0.3, func(g2, _e2): g2.efx("loki-slam", xs[i], ys[i] + 16.0, {"sc": 0.9}))
			P.later(g, e, wn + LD.hold - LD.fall, func(g2, _e2):
				g2.sfx("pop", 0.1, 0.6, true)
				g2.beam(xs[i], ys[i] - 20.0, P.DOWN, o.merged({"warn": LD.fall, "life": K.av_life - LD.hold, "width": K.bg_w, "len": g2.H - ys[i] + 20.0}, true)))
			P.later(g, e, wn + LD.hold, func(g2, _e2):
				g2.efx("loki-slam", xs[i], ys[i], {"sc": 1.3})
				g2.sfx("boom", 0.08, 0.6, true))
			continue
		_marker(g, xs[i], ys[i], P.DOWN, wn + K.av_life + 0.5, "x-lk-berg")
		g.beam(xs[i], K.av_y, P.DOWN, o.merged({"width": K.bg_w, "len": ys[i] - 20.0 - K.av_y}))
		P.later(g, e, 0.3, func(g2, _e2): g2.efx("loki-slam", xs[i], ys[i] + 16.0, {"sc": 0.9}))
	P.later(g, e, wn, func(g2, _e2):
		g2.sfx("boom", 0.1, 0.7, true)
		g2.shake = maxf(g2.shake, 0.45))
	e.v.busy = e.pt + wn + K.av_life

static func phase3(g, e) -> void:
	P.run_later(g, e)
	if finale(g, e): return
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 40.0, 82.0)
	if not e.cd.has("a"): e.cd["a"] = K.av_first
	if P.tick(g, e, "a", K.av_iv): _avalanche(g, e)
	# 옆바람: 방향이 바뀐다
	if P.tick(g, e, "wd", 5.0):
		e.v.wd = -e.v.get("wd", 1.0)
		g.beam(g.W / 2.0, 0.0, P.DOWN, {"warn": 0.8, "life": 4.0, "width": g.W, "len": g.H, "color": COL, "style": "x-lk-wind", "deny": "wind", "push": K.wd_push, "pa": 0.0 if e.v.wd > 0.0 else PI, "noflash": true})
	var busy: bool = e.pt < e.v.get("busy", -1.0)
	if not busy:
		if P.tick(g, e, "s", K.sw_iv):
			e.v.sa = e.v.get("sa", 0.0) + K.sw_av
			for i in 2: g.shoot(e.x, e.y, e.v.sa + i * PI, K.sw_sp, "flake:white")
		if P.tick(g, e, "h", K.sh_iv): P.charged_fan(g, e, P.aim(g, e), K.sh_n, 0.8, K.sh_sp, "shard:cyan", 0.4)

# ══ 바닥(체력 12% 아래) · 거짓말의 끝: 손이 빠르게 번갈아 내리찍고 양손 박수, 눈송이 고리
static func finale(g, e) -> bool:
	if not _rest(e) or e.phase != 2: return false
	e.v.pos = Vector2(g.W / 2.0, 80.0)
	e.v.move_k = 4.0
	if not e.v.has("down"):
		e.v.down = true
		g.efx("loki-slam", e.x, e.y, {"sc": 1.7})
		g.shake = maxf(g.shake, 0.35)
		e.cd["fh"] = K.fz_first
		e.cd["fc"] = 4.2
	if P.tick(g, e, "fh", K.fz_iv): _hands(g, e, K.hd_warn, 1)
	if P.tick(g, e, "fc", K.fz_cl): _clap(g, e, clampf(g.target_for(e.x, e.y).y, 170.0, g.H - 30.0))
	if P.tick(g, e, "fr", K.fz_rg): P.charged_ring(g, e.x, e.y, K.fz_n, K.fz_sp, g.rng.randf() * TAU, "flake:white", 0.45)
	return true

# ══ 구역에 따른 패턴 겹
## 겹 1 · 얼음 뱀: 옆 가장자리에서 들어와 물결치며 화면을 가로지른다. 모든 마디가 같은 길을 따라간다
static func loki_l1(g, e) -> void:
	if _rest(e): return
	if not e.cd.has("L1s"): e.cd["L1s"] = K.L1_first
	if not P.tick(g, e, "L1s", K.L1_iv): return
	e.v.L1d = -e.v.get("L1d", 1.0)
	var right: bool = e.v.L1d > 0.0
	var y: float = clampf(g.target_for(e.x, e.y).y - 20.0 + (g.rng.randf() - 0.5) * 60.0, 170.0, g.H - 60.0)
	var x: float = -8.0 if right else g.W + 8.0
	var a: float = 0.0 if right else PI
	P.warn_line(g, x, y, a, 0.8, 4.0, COL, 60.0)
	P.later(g, e, 0.8, func(g2, e2):
		for i in K.L1_n:
			P.later(g2, e2, i * K.L1_dt, func(g3, _e3):
				g3.shoot(x, y, a, K.L1_sp, "serphead:cyan" if i == 0 else "serp:cyan", {"wa": K.L1_wa, "wf": K.L1_wf, "nopop": true})))

## 겹 2 · 도깨비불: 기체 둘레 네 곳에 푸른 불이 뜬다. 둘은 가짜(깜빡이다 꺼진다), 둘은 기체 쪽으로 날아든다
static func loki_l2(g, e) -> void:
	if _rest(e): return
	if not e.cd.has("L2f"): e.cd["L2f"] = K.L2_first
	if not P.tick(g, e, "L2f", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	var o: float = g.rng.randf() * TAU
	for i in 4:
		var q: Vector2 = Vector2(tp.x, tp.y) + Vector2.from_angle(o + i * PI / 2.0) * K.L2_r
		if q.x < 6.0 or q.x > g.W - 6.0 or q.y > g.H - 6.0: continue
		if i % 2 == 0: P.charged(g, q.x, q.y, o + i * PI / 2.0 + PI, K.L2_sp, "kitsune:blue", K.L2_t)
		else: _marker(g, q.x, q.y, 0.0, K.L2_t, "x-lk-wisp")

# ══ 니힐의 메아리 (rift.gd 가 부른다): 균열에서 나온 거인의 손이 기체 자리를 두 번 내리찍는다.
## 손과 그림자는 rift.gd 가 draw_back·draw_fx 를 불러 그린다. 색은 광선 색을 따른다
static func echo(g, e, _at: Vector2) -> void:
	for k in 2:
		P.later(g, e, k * 0.75, func(g2, e2):
			var tp = g2.target_for(e2.x, e2.y)
			var q: Vector2 = _spot(g2, Vector2(tp.x, tp.y))
			var r: float = K.hd_r / 2.0
			g2.beam(q.x, q.y - r, P.DOWN, {"warn": 1.0, "life": 0.25, "width": K.hd_r, "len": K.hd_r, "color": "b89aff", "style": "x-lk-hand", "noflash": true})
			P.later(g2, e2, 1.0, func(g3, _e3):
				g3.efx("loki-slam-nihil", q.x, q.y + 6.0, {"sc": 1.2})
				g3.sfx("boom", 0.1, 0.5, true)
				g3.shake = maxf(g3.shake, 0.25)
				P.ring_at(g3, q.x, q.y, 12, 60.0, g3.rng.randf() * TAU, "shard:cyan", {"ghost": 0.35})))

# ══ 그리기 (보기용. 호스트·게스트 각자)
static func _tex(c, t: Texture2D, q: Vector2, sc: Vector2, a := 1.0, ang := 0.0, mod := Color.WHITE) -> void:
	var s := t.get_size()
	c.draw_set_transform(q + D.off, ang, sc * 0.5)
	c.draw_texture(t, -s / 2.0, Color(mod.r, mod.g, mod.b, mod.a * a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

static func _ellipse(c, q: Vector2, rx: float, ry: float, col: Color, fill: bool, w := 1.5, gap := 0) -> void:
	var pts := PackedVector2Array()
	for i in 33: pts.append(q + Vector2(cos(i * TAU / 32.0) * rx, sin(i * TAU / 32.0) * ry))
	if fill: c.draw_colored_polygon(pts.slice(0, 32), col)
	elif gap == 0: c.draw_polyline(pts, col, w, true)
	else:
		for i in 32:
			if i % gap != 0: c.draw_line(pts[i], pts[i + 1], col, w, true)

## 몸 뒤: 바람, 눈사태 예고, 그림자
static func draw_back(c, g, _e) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-lk-wind": _draw_wind(c, g, b)
			"x-lk-snow":
				if b.t < b.warn: _draw_snow_warn(c, g, b)
			"x-lk-fake": _draw_fake(c, g, b)
			"x-lk-late": _draw_late(c, g, b)
			"x-lk-hand": _draw_shadow(c, b)

static func draw_fx(c, g, _e) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-lk-hand": _draw_hand(c, b)
			"x-lk-clap": _draw_clap(c, g, b)
			"x-lk-ice": _draw_ice(c, b)
			"x-lk-whip": _draw_whip(c, g, b)
			"x-lk-chain": _draw_chain(c, g, b)
			"x-lk-snow":
				if b.t >= b.warn: _draw_snow(c, g, b)
			"x-lk-wisp": _draw_wisp(c, g, b)
	for b in g.beams:
		if not b.dead and b.style == "x-lk-berg": _draw_berg(c, b)
		elif not b.dead and b.style == "x-lk-bergc": _draw_berg(c, b, true)

## 진짜 그림자: 속이 꽉 찬 짙은 남색 원이 좁아지며 짙어진다. 네모 판정을 감싸는 크기
static func _draw_shadow(c, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var q := Vector2(b.x, b.y + b.len / 2.0)
	var r: float = b.width * 0.56
	var out: float = 1.0 if b.t < b.warn else clampf(1.0 - (b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
	_ellipse(c, q, r * (0.55 + 0.45 * k), r * (0.55 + 0.45 * k), Color(0.10, 0.30, 0.62, (0.28 + 0.42 * k) * out), true)
	_ellipse(c, q, r, r, Color(b.col.lerp(Color.WHITE, 0.3 * k), (0.55 + 0.45 * k) * out), false, 1.6)
	if b.t < b.warn: _ellipse(c, q, r * (2.0 - k), r * (2.0 - k), Color(b.col, 0.45 * k), false, 1.2)

## 가짜 그림자: 테두리가 끊긴 빈 원. 깜빡이고 독빛이 돈다
static func _draw_fake(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var r: float = K.hd_r * 0.56
	var fl: float = 0.35 + 0.25 * sin(g.time * 23.0 + b.x) + 0.15 * sin(g.time * 41.0)
	var out: float = clampf((1.0 - k) / 0.12, 0.0, 1.0)
	_ellipse(c, Vector2(b.x, b.y), r, r, Color(Color(VENOM), clampf(fl, 0.1, 0.7) * out), false, 1.4, 4)

## 늦은 손의 그림자 (심도 강화 1): 속은 비었지만 테두리가 끊기지 않은 흰 서리 고리 두 겹. 깜빡이지 않고, 안쪽 고리가 차오르며 차례를 기다린다
static func _draw_late(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var q := Vector2(b.x, b.y)
	var r: float = K.hd_r * 0.56
	_ellipse(c, q, r, r, Color(0.10, 0.30, 0.62, 0.10 + 0.14 * k), true)
	_ellipse(c, q, r, r, Color(0.85, 0.96, 1.0, 0.55 + 0.4 * k), false, 1.6)
	D.ring(c, q, r - 5.0, Color(COL), 0.6 + 0.3 * k, -PI / 2.0, -PI / 2.0 + TAU * maxf(k, 0.02), 1.4)

static func _draw_hand(c, b) -> void:
	var q := Vector2(b.x, b.y + b.len / 2.0)
	var left: float = b.warn - b.t
	if left > 0.22: return
	if left > 0.0:   # 떨어지는 손
		var f: float = 1.0 - left / 0.22
		_tex(c, T_HAND, q + Vector2(0, -190.0 * (1.0 - f * f)), Vector2.ONE * lerpf(1.7, 1.15, f), 0.35 + 0.65 * f)
	else:
		var u: float = clampf((b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
		_tex(c, T_HAND, q + Vector2(0, -26.0 * u * u), Vector2(1.15 + 0.08 * (1.0 - u), 1.15 - 0.1 * (1.0 - u)), 1.0 - u * u)

## 양손 박수: 좌우 띠 예고 → 손이 가운데로 뻗어 부딪친다
static func _draw_clap(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var s: float = 1.0 if b.ang < 1.0 else -1.0
	if b.t < b.warn: D.lane(c, g, Vector2(b.x, b.y), 0.0 if s > 0.0 else PI, b.len, b.width, Color(COL), 0.4 + 0.6 * k, b.t)
	# 손: 예고 동안 가장자리에서 손끝만 떨다가, 마지막 0.16초에 뻗는다
	var left: float = b.warn - b.t
	var reach: float = 4.0 + 3.0 * sin(b.t * 30.0) * k
	var a := 0.95
	if left < 0.16 and left > 0.0: reach = lerpf(6.0, b.len, pow(1.0 - left / 0.16, 2.0))
	elif left <= 0.0:
		var u: float = clampf(-left / maxf(b.life, 0.01), 0.0, 1.0)
		reach = b.len - 14.0 * u
		a = 1.0 - u * u
	else: a = k
	_tex(c, T_HAND, Vector2(b.x + s * (reach - 40.0), b.y), Vector2(s * 1.15, 1.15), a, -s * PI / 2.0)

## 얼음 금: 손자국에서 뻗는 지그재그. 켜지면 하얀 가시
static func _draw_ice(c, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var on: bool = b.t >= b.warn
	c.draw_set_transform(Vector2(b.x, b.y) + D.off, b.ang, Vector2.ONE)
	var pts := PackedVector2Array()
	var n := 7
	for i in n + 1:
		pts.append(Vector2(float(i) / n * b.len * (minf(1.0, k * 1.5)), sin(i * 2.7 + b.ang * 5.0) * b.width * 0.35))
	if not on:
		c.draw_polyline(pts, Color(Color(DEEP), 0.9), 3.5, true)
		c.draw_polyline(pts, Color(Color(COL).lerp(Color.WHITE, k), 0.55 + 0.45 * k), 1.4, true)
	else:
		var f: float = clampf((b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
		for i in n:
			var x: float = (i + 0.5) / n * b.len
			var h: float = b.width * (0.9 - 0.4 * f) * (1.0 - 0.4 * float(i) / n)
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, 0), Vector2(x, -h), Vector2(x + 9, 0), Vector2(x, h)]), Color(0.7, 0.93, 1.0, 0.95 * (1.0 - f * 0.6)))
		c.draw_line(Vector2.ZERO, Vector2(b.len, 0), Color(1, 1, 1, 1.0 - f * 0.6), 2.0, true)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 사슬 한 줄: 고리 그림을 이어 붙인다
static func _links(c, q: Vector2, ang: float, ln: float, a: float, sc := 1.0) -> void:
	var s := T_CHAIN.get_size()
	c.draw_set_transform(q + D.off, ang, Vector2.ONE)
	c.draw_line(Vector2.ZERO, Vector2(ln, 0), Color(Color(COL), 0.35 * a), 6.0 * sc, true)
	var st: float = maxf(4.0, s.x * sc * 0.82)
	var x := 0.0
	while x < ln:
		c.draw_texture_rect(T_CHAIN, Rect2(x - s.x * sc / 2.0, -s.y * sc / 2.0, s.x * sc, s.y * sc), false, Color(1, 1, 1, a))
		x += st
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 채찍 예고: 칸마다 옅은 부채꼴이 차례로 밝아져 훑을 방향이 보인다. 켜진 칸에 사슬이 지나간다
static func _draw_whip(c, g, b) -> void:
	var d := Vector2.from_angle(b.ang)
	var q := Vector2(b.x, b.y)
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		var wv: float = 0.5 + 0.5 * sin(b.t * 9.0 - b.warn * 60.0)
		D.cone(g, q + d * 14.0, q + d * (b.len + 40.0), 2.0, 58.0, Color(COL), 0.16 + 0.34 * k + 0.2 * wv)
		c.draw_line(q + d * 14.0, q + d * b.len, Color(Color(COL).lerp(Color.WHITE, 0.4 * k), 0.12 + 0.35 * k), 0.9, true)
	else:
		_links(c, q, b.ang, b.len, 1.0 - 0.4 * clampf((b.t - b.warn) / 0.1, 0.0, 1.0), 1.25)

static func _draw_chain(c, g, b) -> void:
	var q := Vector2(b.x, b.y)
	var d := Vector2.from_angle(b.ang)
	if b.t < b.warn:
		var k: float = clampf(b.t / b.warn, 0.0, 1.0)
		c.draw_line(q, q + d * b.len, Color(Color(COL), 0.12 + 0.2 * k), b.width + 2.0, true)
		c.draw_line(q, q + d * b.len, Color(1, 1, 1, 0.3 + 0.6 * k), 0.9, true)
		if k > 0.75: _links(c, q, b.ang, b.len * (k - 0.75) * 4.0, 0.8)
	else:
		var out: float = clampf((b.warn + b.life - b.t) / 0.25, 0.0, 1.0)
		_links(c, q + Vector2(-d.y, d.x) * sin(g.time * 40.0) * 0.5, b.ang, b.len, out)

static func _draw_wind(c, g, b) -> void:
	var a: float = clampf(b.t / b.warn, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.5, 0.0, 1.0)
	var s: float = 1.0 if cos(b.pa) > 0.0 else -1.0
	for i in 26:
		var sp: float = 150.0 + (i * 37) % 90
		var y: float = fmod(i * 61.0 + g.time * 14.0, g.H)
		var x: float = fposmod(i * 83.0 + s * g.time * sp, g.W + 60.0) - 30.0
		var ln: float = 14.0 + (i * 13) % 22
		c.draw_line(Vector2(x, y), Vector2(x - s * ln, y - 1.5), Color(0.85, 0.95, 1.0, (0.12 + 0.05 * (i % 4)) * a), 1.0, true)

static func _draw_snow_warn(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	D.lane(c, g, Vector2(b.x, b.y), PI / 2.0, b.len, b.width, Color(COL), 0.3 + 0.6 * k, b.t * 1.2)
	# 곧 무너질 눈이 위에서 부슬부슬 쌓인다
	D.strip(c, g.A.fx["strip-snowhead"], Vector2(b.x + b.width / 2.0, b.y + 4.0 + 8.0 * k), PI, b.width, 20.0 + 12.0 * k, b.x, Color(1, 1, 1, 0.25 + 0.6 * k))

## 눈사태: 앞머리가 순식간에 바닥까지 내려오고, 뭉친 눈이 쏟아져 흐른다
static func _draw_snow(c, g, b) -> void:
	var t: float = b.t - b.warn
	var h: float = b.len * minf(1.0, t / 0.14)
	# 맞는 동안에는 흐려지지 않는다 (끝나기 직전에만 짧게)
	var out: float = clampf((b.life - t) / 0.12, 0.0, 1.0)
	var x0: float = b.x - b.width / 2.0
	var top := Vector2(b.x, b.y)
	D.strip(c, g.A.fx["strip-snow"], top, PI / 2.0, h, b.width, g.time * 330.0 + b.x * 3.0, Color(1, 1, 1, 0.8 * out), false, 0.35)
	for sd in [-1.0, 1.0]: c.draw_line(Vector2(b.x + sd * b.width / 2.0, b.y), Vector2(b.x + sd * b.width / 2.0, b.y + h), Color(0.95, 0.99, 1.0, 0.7 * out), 1.4, true)
	D.halo(g, top, PI / 2.0, h, b.width + 18.0, Color(COL), 0.16 * out)
	# 앞머리와 윗머리: 겹겹이 부푼 눈구름 (그림의 위가 앞이라 뒤집어 깐다)
	var hd: Dictionary = g.A.fx["strip-snowhead"]
	D.strip(c, hd, Vector2(x0 + b.width, b.y + h - 14.0), PI, b.width, 44.0, g.time * 26.0, Color(1, 1, 1, out))
	D.strip(c, hd, Vector2(x0, b.y + 6.0 + 1.5 * sin(g.time * 9.0)), 0.0, b.width, 40.0, g.time * 18.0, Color(1, 1, 1, out))

## 빙산: 땅에서 솟았다가 눈사태가 끝나면 부서져 가라앉는다. 뒤(아래)는 안전하다는 뜻으로 맑은 빛이 드리운다
## crack: 금이 간 빙산 (심도 강화 2). 안전한 빛이 드리우지 않고, 금이 번지며 부스러기가 떨어지다 무너진다
static func _draw_berg(c, b, crack := false) -> void:
	var up: float = clampf(b.t / 0.35, 0.0, 1.0)
	up = 1.0 - pow(1.0 - up, 3.0)
	var out: float = clampf((b.warn - b.t) / 0.35, 0.0, 1.0)
	var q := Vector2(b.x, b.y - 8.0 + 20.0 * (1.0 - up))
	var hw: float = K.bg_w / 2.0
	if crack:
		var k: float = clampf(b.t / maxf(b.warn - 0.35, 0.01), 0.0, 1.0)
		q.x += sin(b.t * 55.0) * 1.4 * clampf((k - 0.45) / 0.55, 0.0, 1.0)
		if b.warn - b.t < 0.35: q.y += 26.0 * (1.0 - out)   # 무너져 내린다
		_tex(c, T_BERG, q, Vector2(1.22, 1.22 * maxf(0.05, up) * (0.6 + 0.4 * out)), out, 0.0, Color(0.72, 0.76, 0.9))
		# 금: 꼭대기에서 아래로 번지는 톱니 (먹빛 테 + 흰 심)
		for j in 3:
			var pts := PackedVector2Array()
			var x0: float = [2.0, -5.0, 8.0][j]
			var dx: float = [-0.6, -1.3, 1.0][j]
			var n: int = 2 + int(6.0 * minf(1.0, 0.45 + k * 0.7))
			for i in n: pts.append(q + Vector2(x0 + dx * i + sin(i * 2.4 + j * 1.9) * 3.4, (-22.0 + j * 7.0) + i * 6.0))
			c.draw_polyline(pts, Color(0.02, 0.05, 0.14, 0.95 * up * out), 3.4, true)
			c.draw_polyline(pts, Color(1.0, 0.62, 0.55, (0.55 + 0.45 * k) * up * out), 1.2, true)
		for i in 6:
			var u: float = fmod(b.t * 1.3 + i * 0.17, 1.0)
			c.draw_rect(Rect2(q.x - 18.0 + (i * 13) % 36, q.y + 6.0 + u * 26.0, 2.0, 2.0), Color(0.85, 0.95, 1.0, (1.0 - u) * k * out))
		return
	c.draw_colored_polygon(PackedVector2Array([Vector2(b.x - hw, b.y + 14), Vector2(b.x + hw, b.y + 14), Vector2(b.x + hw, 480), Vector2(b.x - hw, 480)]), Color(Color(VENOM), 0.10 * up * out))
	_tex(c, T_BERG, q, Vector2(1.22, 1.22 * maxf(0.05, up)), out)

static func _draw_wisp(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var a: float = (0.35 + 0.3 * sin(g.time * 27.0 + b.y)) * (1.0 - k * k)
	_ellipse(c, Vector2(b.x, b.y), 5.0, 6.0, Color(Color(VENOM), maxf(0.0, a)), false, 1.2, 3)

var boss := {
	"id": "loki", "name": "로키", "title": "서리 거인", "color": COL, "music": "boss-loki", "rim": "c8f4ff",
	"phase_t": [22, 26, 28], "r": 17.0, "score": 5000,   # 페이즈별 체력: 같은 구역의 시그리·스카디와 비슷하다 (임시값)
	"phase_names": ["거인의 손", "끊어진 사슬", "끝나지 않는 겨울"],
	"frost": [2],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	"layers": [func(g, e): loki_l1(g, e), func(g, e): loki_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"draw_back": func(c, g, e): draw_back(c, g, e),
}
