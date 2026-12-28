# 태엽 공중 도시의 세 번째 구역 보스: 황실 근위대장 발레리 아이언우드 (GDD 3.5). clockwork.gd 의 more_bosses 로 이어진다.
# 질서와 규율: 증기 해머로 바닥을 내리쳐 균열 길로 증기를 뿜고, 하늘을 세 열로 나눠 칙령(대시 금지·저속 금지·서행)을 찍은 뒤
# 근위 함대가 그 열을 포격하며, 마지막에는 해머의 압력을 다 열고 회전하며 돌진한다.
# 색은 진홍·검정·놋쇠. 소품 그림: assets/bosses/valerie-ship.png(근위 비행선)·valerie-seal.png(칙령 인장) — 2배 밀도.
# 이펙트: valerie-slam(해머가 꽂힌 자리), valerie-vent(균열에서 솟는 증기. 니힐 메아리 -nihil). 탄 medal:gold(훈장)·rivet:gold(대갈못)·puff:white(증기).
# 광선 모양(그리기가 직접 그린다): x-vl-crack 균열 길, x-vl-dec:<종류> 칙령 열, x-vl-ship 함선 자리(그림만), x-vl-rush 돌진로. 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const T_SHIP = preload("res://assets/bosses/valerie-ship.png")
const T_SEAL = preload("res://assets/bosses/valerie-seal.png")

const COL := "e0484a"     # 진홍 (보스 색, 포격)
const BRASS := "ffc86a"   # 놋쇠 (균열, 테두리)
const STEAM := "fff0d8"   # 증기
# 칙령 색: 대시 금지는 진홍, 저속 금지는 청록, 서행은 황동
const DEC := {"dash": "ff4a5a", "focus": "4ad8e0", "slow": "ffb84a"}

const K := {
	# 해머가 바닥에 닿는 순간: 공격 모션이 시작된 뒤 hit 초 (12fps 의 네 번째 칸)
	"hit": 0.34,
	# 1) 증기 해머: 기체 쪽으로 균열 길 하나, sl_side 초 뒤 양옆 둘(±sl_a). 길에서 증기가 솟는다. 대갈못 고리 + 길 옆으로 튀는 대갈못
	"sl_iv": 3.1, "sl_first": 0.9, "sl_warn": 1.0, "sl_life": 0.32, "sl_w": 22.0, "sl_a": 0.46, "sl_side": 0.3,
	"rv_n": 14, "rv_sp": 60.0, "pop_sp": 40.0,
	"fn_iv": 3.1, "fn_first": 2.6, "fn_n": 5, "fn_spread": 0.8, "fn_sp": 112.0, "fn_t": 0.4,
	# 2) 칙령: 세 열 가운데 둘에 규칙(dc_life 초), 하나는 비워 둔다. 함대 포격은 기체가 선 열을 노린다(세 번에 한 번은 두 열).
	#    행진: 훈장 줄이 박자(mc_beat)에 맞춰 가다 서다 내려온다
	"dc_iv": 8.0, "dc_first": 0.5, "dc_warn": 1.0, "dc_life": 6.4, "dc_slow": 0.65,
	"vo_iv": 2.6, "vo_first": 2.2, "vo_warn": 1.2, "vo_warn2": 1.55, "vo_life": 0.3, "vo_w": 20.0, "vo_dx": 26.0,
	"mc_iv": 5.2, "mc_first": 3.4, "mc_n": 15, "mc_gap": 66.0, "mc_sp": 104.0, "mc_beat": 0.45,
	"r2_iv": 2.6, "r2_n": 3, "r2_sp": 96.0,
	# 3) 전압 개방: 돌진로 예고(rs_warn) → 회전하며 그 자리로 돌진 → 내리쳐 대각선 균열 넷 → 제자리. 떠 있을 때는 증기 나선, 과압 방출(틈이 도는 증기 고리 셋)
	"rs_iv": 5.0, "rs_first": 1.0, "rs_warn": 0.95, "rs_go": 0.36, "rs_w": 40.0, "rs_ymax": 300.0, "rs_stay": 1.0,
	"cr_warn": 0.75, "cr_len": 260.0, "rs_n": 16, "rs_sp": 56.0,
	"sp_iv": 0.17, "sp_sp": 66.0, "sp_av": 0.36,
	"ov_iv": 5.0, "ov_first": 3.7, "ov_n": 22, "ov_sp": 72.0, "ov_gap": 0.95, "ov_step": 0.4,
	# 바닥(12% 아래) 마지막 사열: 세 열 모두 칙령 + 함대가 열을 차례로 훑는다 + 해머
	"fz_iv": 2.1, "fz_first": 1.6, "fz_dc": 7.0, "fz_sl": 5.3, "fz_warn": 1.4,
	# 겹 1 배관 파열(2구역부터): 양쪽 벽 배관이 기체 높이와 그 옆 높이로 증기를 뿜는다. 겹 2 호위 사격(3구역): 위 세 곳에서 차례로 조준 사격
	"L1_iv": 6.0, "L1_first": 2.6, "L1_len": 158.0, "L1_w": 13.0, "L1_dy": 48.0, "L1_t": 1.0,
	"L2_iv": 6.8, "L2_first": 4.0, "L2_t": 0.85, "L2_gap": 0.28, "L2_n": 4, "L2_sp": 210.0,
}

# 심도 강화 (g.deep. 임시값). 강화 1(칙령): 칙령 하나가 at 초 뒤 빈 열로 옮겨 간다. 옮길 열에 fl 초 전에 깃발이 먼저 꽂힌다.
# 강화 2(전압 개방): 대각선 균열을 br_a 까지 줄이고, 그 끝이 양옆(±br_ang)으로 br_b 만큼 한 번 더 갈라진다(br_warn 초 예고)
const KD := {"at": 3.4, "fl": 1.9, "br_a": 104.0, "br_b": 140.0, "br_ang": 0.45, "br_warn": 0.8, "br_w": 14.0}

## 해머 머리가 닿는 자리 (공격 모션에서 발 앞)
static func _ham(e) -> Vector2:
	return Vector2(e.x + 4.0, e.y + 27.0)

static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": style}.merged(o, true))

static func _rest(e) -> bool:
	return e.hp / e.mx < 0.12

# ══ 1) 증기 해머
## 균열 길 하나: (x, y)에서 a 쪽으로 금이 가고(warn) 길 전체에서 증기가 솟는다
static func _crack(g, e, q: Vector2, a: float, warn: float, ln := 560.0, w := 22.0) -> void:
	g.beam(q.x, q.y, a, {"warn": warn, "life": K.sl_life, "width": w, "len": ln, "color": BRASS, "style": "x-vl-crack", "noflash": true})
	P.later(g, e, warn, func(g2, _e2):
		var n: int = int(ln / 46.0)
		for i in n:
			var p: Vector2 = q + Vector2.from_angle(a) * (22.0 + i * 46.0)
			if p.x < -8.0 or p.x > g2.W + 8.0 or p.y > g2.H + 8.0: break
			g2.efx("valerie-vent", p.x, p.y, {"sc": 0.9, "a": 0.95}))

## 내리치기: 예고가 끝나는 순간에 해머가 바닥에 닿도록 모션을 맞춘다
static func _slam(g, e, warn: float, side: bool) -> void:
	P.later(g, e, warn - K.hit, func(g2, e2): g2.boss_attack(e2, "attack"))
	var h: Vector2 = Vector2(e.v.pos.x + 4.0, e.v.pos.y + 27.0)
	var tp = g.target_for(h.x, h.y)
	var a: float = atan2(tp.y - h.y, tp.x - h.x)
	_crack(g, e, h, a, warn, 560.0, K.sl_w)
	if side:
		for s in [-1.0, 1.0]: _crack(g, e, h, a + s * K.sl_a, warn + K.sl_side, 560.0, K.sl_w * 0.8)
	P.later(g, e, warn, func(g2, _e2):
		g2.efx("valerie-slam", h.x, h.y, {"sc": 1.0})
		g2.sfx("boom", 0.1, 0.55, true)
		g2.shake = maxf(g2.shake, 0.25)
		P.ring_at(g2, h.x, h.y, K.rv_n, K.rv_sp, g2.rng.randf() * TAU, "rivet:gold", {"ghost": 0.12})
		for i in 4:
			var p: Vector2 = h + Vector2.from_angle(a) * (90.0 + i * 70.0)
			for s in [-1.0, 1.0]: g2.shoot(p.x, p.y, a + s * PI / 2.0, K.pop_sp, "rivet:gold", {"ghost": 0.3}))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if not e.v.has("pos"): e.v.pos = Vector2(g.W / 2.0, 84.0)
	if not e.cd.has("s"): e.cd["s"] = K.sl_first
	if P.tick(g, e, "s", K.sl_iv):
		var spots := [70.0, 135.0, 200.0]
		var nx: int = (int(e.v.get("st", 1)) + 1 + g.rng.randi() % 2) % 3
		e.v.st = nx
		e.v.pos = Vector2(spots[nx], 80.0 + g.rng.randf() * 14.0)
		_slam(g, e, K.sl_warn, true)
	if not e.cd.has("f"): e.cd["f"] = K.fn_first
	if P.tick(g, e, "f", K.fn_iv):
		P.charged_fan(g, e, P.aim(g, e), K.fn_n, K.fn_spread, K.fn_sp, "medal:gold", K.fn_t)

# ══ 2) 근위대 칙령
## 칙령: 세 열에 kinds 의 규칙을 찍는다 ("" 는 빈 열). 판정이 없는 구역이다 (run.gd 의 조작 금지 구역)
## move true (심도 강화 1): 빈 열 옆의 칙령 하나가 도중에 빈 열로 옮겨 간다 (옮길 열에 깃발이 먼저 꽂힌다)
static func _decree(g, e, kinds: Array, life: float, move := false) -> void:
	g.boss_attack(e, "attack2")
	g.sfx("warn", 0.2, 0.45, true)
	var mv := -1
	var to: int = kinds.find("")
	if move and to >= 0: mv = 1 if to != 1 else (0 if g.rng.randf() < 0.5 else 2)
	for i in 3:
		if kinds[i] == "": continue
		_dec_beam(g, i, kinds[i], KD.at if i == mv else life)
	if mv >= 0:
		var kd: String = kinds[mv]
		P.later(g, e, K.dc_warn + KD.at - KD.fl, func(g2, e2):
			_marker(g2, 45.0 + to * 90.0, 45.0 + mv * 90.0, 0.0, KD.fl + 0.4, "x-vl-flag:" + kd)
			g2.sfx("warn", 0.2, 0.35, true)
			P.later(g2, e2, KD.fl - K.dc_warn, func(g3, _e3): _dec_beam(g3, to, kd, life - KD.at))
			P.later(g2, e2, KD.fl, func(g3, _e3): g3.sfx("boom", 0.1, 0.3, true)))
	P.later(g, e, K.dc_warn, func(g2, _e2): g2.sfx("boom", 0.1, 0.35, true))

static func _dec_beam(g, i: int, kind: String, life: float) -> void:
	g.beam(45.0 + i * 90.0, 0.0, P.DOWN, {"warn": K.dc_warn, "life": life, "width": 88.0, "len": g.H, "color": DEC[kind],
		"style": "x-vl-dec:" + kind, "deny": kind, "speed": K.dc_slow if kind == "slow" else 1.0, "noflash": true})

## 함대 포격: 그 열 위에 비행선이 내려와 포문 셋을 겨눈 뒤 세로로 쏜다
static func _volley(g, _e, col: int, warn: float) -> void:
	var x: float = 45.0 + col * 90.0
	_marker(g, x, 0.0, P.DOWN, warn + K.vo_life + 0.5, "x-vl-ship")
	for d in [-1.0, 0.0, 1.0]:
		g.beam(x + d * K.vo_dx, 88.0, P.DOWN, {"warn": warn, "life": K.vo_life, "width": K.vo_w, "color": COL, "len": g.H})

static func _col_of(x: float) -> int:
	return clampi(int(x / 90.0), 0, 2)

## 행진: 훈장 줄이 박자마다 멈췄다 나아간다 (이름 Vm 이 붙은 탄을 한꺼번에)
static func _march(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var gx: float = clampf(tp.x + (g.rng.randf() - 0.5) * 130.0, 40.0, g.W - 40.0)
	P.row_gap(g, -6.0, P.DOWN, K.mc_sp, K.mc_n, gx, K.mc_gap, "medal:gold", {"tag": "Vm"})

static func _march_beat(g, e) -> void:
	if not P.tick(g, e, "mb", K.mc_beat): return
	e.v.mb = not e.v.get("mb", false)
	for b in g.bul:
		if not b.dead and b.tag == "Vm":
			g.morph("Vm", {"sp": 0.0 if e.v.mb else K.mc_sp})
			return

static func phase2(g, e) -> void:
	P.run_later(g, e)
	if finale(g, e): return
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 30.0, 88.0)
	if not e.cd.has("d"): e.cd["d"] = K.dc_first
	if P.tick(g, e, "d", K.dc_iv):
		var ks := ["dash", "focus", "slow"]
		ks.remove_at(g.rng.randi() % 3)
		ks.insert(g.rng.randi() % 3, "")
		_decree(g, e, ks, K.dc_life, g.deep(e) >= 1)
	if not e.cd.has("v"): e.cd["v"] = K.vo_first
	if P.tick(g, e, "v", K.vo_iv):
		e.v.vn = e.v.get("vn", 0) + 1
		var c: int = _col_of(g.target_for(e.x, e.y).x)
		if e.v.vn % 3 == 0:
			var open: int = (c + 1 + g.rng.randi() % 2) % 3
			if absi(open - c) > 1: open = 1   # 두 칸을 건너뛰게 하지 않는다
			for i in 3:
				if i != open: _volley(g, e, i, K.vo_warn2)
		else: _volley(g, e, c, K.vo_warn)
	if not e.cd.has("m"): e.cd["m"] = K.mc_first
	if P.tick(g, e, "m", K.mc_iv): _march(g, e)
	_march_beat(g, e)
	if P.tick(g, e, "r", K.r2_iv): P.charged_fan(g, e, P.aim(g, e), K.r2_n, 0.5, K.r2_sp, "rivet:gold", 0.4)

# ══ 3) 전압 개방
## 회전 돌진: 기체 자리까지의 길(예고) → 회전하며 돌진 → 내리쳐 대각선 균열 넷과 대갈못 고리 → 제자리로
static func _rush(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var a0 := Vector2(e.x, e.y)
	var to := Vector2(clampf(tp.x, 34.0, g.W - 34.0), clampf(tp.y - 20.0, 170.0, K.rs_ymax))
	var ang: float = (to - a0).angle()
	e.v.pos = a0
	e.v.busy = e.pt + K.rs_warn + K.rs_go + K.rs_stay
	g.sfx("warn", 0.2, 0.5, true)
	g.beam(a0.x, a0.y, ang, {"warn": K.rs_warn, "life": K.rs_go, "width": K.rs_w, "len": a0.distance_to(to) + 26.0, "color": COL, "style": "x-vl-rush", "noflash": true})
	P.later(g, e, K.rs_warn - 0.12, func(g2, e2): g2.boss_attack(e2, "attack3"))
	P.later(g, e, K.rs_warn, func(_g2, e2):
		e2.v.move_k = 13.0
		e2.v.pos = to)
	P.later(g, e, K.rs_warn + K.rs_go, func(g2, e2):
		var h: Vector2 = to + Vector2(0.0, 26.0)
		g2.efx("valerie-slam", h.x, h.y, {"sc": 1.35})
		g2.sfx("boom", 0.1, 0.6, true)
		g2.shake = maxf(g2.shake, 0.35)
		P.ring_at(g2, h.x, h.y, K.rs_n, K.rs_sp, g2.rng.randf() * TAU, "rivet:gold", {"ghost": 0.3})
		var o: float = g2.rng.randf() * 0.5
		var split: bool = g2.deep(e2) >= 2
		for i in 4:
			var ca: float = PI / 4.0 + o + i * PI / 2.0
			_crack(g2, e2, h, ca, K.cr_warn, KD.br_a if split else K.cr_len, 16.0)
			if split: _branch(g2, e2, h + Vector2.from_angle(ca) * KD.br_a, ca))
	P.later(g, e, K.rs_warn + K.rs_go + K.rs_stay, func(_g2, e2):
		e2.v.move_k = 3.2
		e2.v.pos = Vector2(135.0, 84.0))

## 심도 강화 2: 균열이 솟는 순간 그 끝 q 에서 두 갈래 금이 새로 뻗고, br_warn 초 뒤 증기가 솟는다 (화면 밖이면 건너뛴다)
static func _branch(g, e, q: Vector2, a: float) -> void:
	if q.x < -6.0 or q.x > g.W + 6.0 or q.y > g.H + 6.0 or q.y < -6.0: return
	P.later(g, e, K.cr_warn, func(g2, e2):
		g2.efx("efx-flash-gold", q.x, q.y, {"rot": a, "sc": 1.0})
		for s in [-1.0, 1.0]: _crack(g2, e2, q, a + s * KD.br_ang, KD.br_warn, KD.br_b, KD.br_w))

## 과압 방출: 틈이 조금씩 도는 증기 고리 셋
static func _over(g, e) -> void:
	g.boss_attack(e, "attack3")
	var a0: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 1.2
	var dir: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for j in 3:
		P.later(g, e, j * K.ov_step, func(g2, e2):
			for i in K.ov_n:
				var a: float = a0 + dir * j * 0.4 + i * TAU / K.ov_n
				if absf(angle_difference(a, a0 + dir * j * 0.4)) < K.ov_gap / 2.0: continue
				P.charged(g2, e2.x, e2.y, a, K.ov_sp, "puff:white", 0.45, {"no_fx": i > 0}))

static func phase3(g, e) -> void:
	P.run_later(g, e)
	if finale(g, e): return
	if not e.v.has("pos"): e.v.pos = Vector2(g.W / 2.0, 84.0)
	var busy: bool = e.pt < e.v.get("busy", -1.0)
	if not e.cd.has("r"): e.cd["r"] = K.rs_first
	if P.tick(g, e, "r", K.rs_iv): _rush(g, e)
	if not e.cd.has("o"): e.cd["o"] = K.ov_first
	if P.tick(g, e, "o", K.ov_iv): _over(g, e)
	if not busy and P.tick(g, e, "p", K.sp_iv):
		e.v.sa = e.v.get("sa", 0.0) + K.sp_av
		g.shoot(e.x, e.y, e.v.sa, K.sp_sp, "puff:white")
		g.shoot(e.x, e.y, e.v.sa + PI, K.sp_sp, "rivet:gold")

# ══ 바닥(체력 12% 아래) · 마지막 사열: 세 열 모두 칙령이 찍히고 함대가 열을 차례로 훑는다. 발레리는 가운데에서 해머를 내리친다
static func finale(g, e) -> bool:
	if not _rest(e) or e.phase != 2: return false
	e.v.pos = Vector2(g.W / 2.0, 82.0)
	e.v.move_k = 4.0
	if not e.v.has("down"):
		e.v.down = true
		e.v.fc = _col_of(g.target_for(e.x, e.y).x)
		g.efx("valerie-slam", e.x, e.y + 27.0, {"sc": 1.8})
		g.shake = maxf(g.shake, 0.35)
		e.cd["fd"] = 0.7
		e.cd["fv"] = K.fz_first
		e.cd["fs"] = 3.2
	if P.tick(g, e, "fd", K.fz_dc):
		var ks := ["dash", "focus", "slow"]
		for i in range(2, 0, -1):
			var j: int = g.rng.randi() % (i + 1)
			var t = ks[i]; ks[i] = ks[j]; ks[j] = t
		_decree(g, e, ks, K.fz_dc - K.dc_warn)
	if P.tick(g, e, "fv", K.fz_iv):
		_volley(g, e, _col_of(g.target_for(e.x, e.y).x), K.fz_warn)
	if P.tick(g, e, "fs", K.fz_sl):
		_slam(g, e, K.sl_warn, false)
		e.cd["fv"] = maxf(e.cd.get("fv", 0.0), 1.3)   # 해머 길과 포격 예고가 겹치지 않게
	return true

# ══ 구역에 따른 패턴 겹
## 겹 1 · 배관 파열: 왼쪽 벽은 기체 높이, 오른쪽 벽은 그 옆 높이(번갈아)에서 증기가 가로로 뿜어 나온다
static func valerie_l1(g, e) -> void:
	if _rest(e): return
	if not e.cd.has("L1p"): e.cd["L1p"] = K.L1_first
	if not P.tick(g, e, "L1p", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var y0: float = clampf(tp.y, 160.0, g.H - 20.0)
	var y1: float = y0 + e.v.L1s * K.L1_dy
	if y1 > g.H - 14.0 or y1 < 150.0: y1 = y0 - e.v.L1s * K.L1_dy
	for s in [0, 1]:
		var left: bool = (s == 0) == (e.v.L1s > 0.0)
		var y: float = y0 if s == 0 else y1
		var x: float = 0.0 if left else g.W
		g.beam(x, y, 0.0 if left else PI, {"warn": K.L1_t, "life": 0.4, "width": K.L1_w, "len": K.L1_len, "color": STEAM})
		P.later(g, e, K.L1_t, func(g2, _e2):
			for i in 3: g2.efx("efx-clockwork-steam", x + (1.0 if left else -1.0) * (20.0 + i * 50.0), y, {"sc": 0.7, "a": 0.6}))

## 겹 2 · 호위 사격: 하늘 위 근위병 셋이 차례로 기체를 겨눠 짧게 쏜다
static func valerie_l2(g, e) -> void:
	if _rest(e): return
	if not e.cd.has("L2s"): e.cd["L2s"] = K.L2_first
	if not P.tick(g, e, "L2s", K.L2_iv): return
	var xs := [18.0, 135.0, 252.0]
	for i in 3:
		P.later(g, e, i * K.L2_gap, func(g2, e2):
			var x: float = xs[i]
			var tp = g2.target_for(x, 6.0)
			var a: float = atan2(tp.y - 6.0, tp.x - x)
			P.warn_line(g2, x, 6.0, a, K.L2_t, 3.0, COL, 620.0)
			P.later(g2, e2, K.L2_t, func(g3, e3):
				g3.efx("efx-flash-red", x, 6.0, {"rot": a, "sc": 0.8})
				for j in K.L2_n: P.later(g3, e3, j * 0.07, func(g4, _e4): g4.shoot(x, 6.0, a, K.L2_sp, "tracer:red"))))

# ══ 니힐의 메아리 (rift.gd 가 부른다): 균열 너머에서 해머 소리와 함께 기체 쪽으로 증기 길 셋, 훈장 부채.
## 균열 길은 rift.gd 가 draw_marks 를 불러 그린다
static func echo(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var a: float = atan2(tp.y - at.y, tp.x - at.x)
	for i in 3:
		var aa: float = a + [0.0, -0.5, 0.5][i]
		var w: float = 0.95 + (0.25 if i > 0 else 0.0)
		g.beam(at.x, at.y, aa, {"warn": w, "life": 0.3, "width": 18.0, "color": "c8a8ff", "len": 520.0, "style": "x-vl-crack", "noflash": true})
		P.later(g, e, w, func(g2, _e2):
			for j in 8:
				var q: Vector2 = at + Vector2.from_angle(aa) * (30.0 + j * 56.0)
				g2.efx("valerie-vent-nihil", q.x, q.y, {"sc": 0.85, "a": 0.9}))
	P.later(g, e, 1.0, func(g2, _e2):
		for i in 7: P.charged(g2, at.x, at.y, a + (i - 3) * 0.22, 92.0, "medal:gold", 0.5, {"no_fx": i > 0}))

# ══ 그리기 (보기용. 호스트·게스트 각자)
static func _tex(c, t: Texture2D, q: Vector2, sc: float, a := 1.0, ang := 0.0, mod := Color.WHITE) -> void:
	var s := t.get_size()
	c.draw_set_transform(q + D.off, ang, Vector2(sc, sc) * 0.5)
	c.draw_texture(t, -s / 2.0, Color(mod.r, mod.g, mod.b, mod.a * a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 몸 뒤: 칙령 열 (탄과 보스 아래)
static func draw_back(c, g, _e) -> void:
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-vl-dec:"): _draw_decree(c, g, b)
	for b in g.beams:
		if not b.dead and b.style == "x-vl-ship": _draw_ship(c, g, b)
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-vl-flag:"): _draw_flag(c, g, b)

## 옮겨 갈 칙령의 깃발 (심도 강화 1): 옮길 열(b.x) 위에서 내려와 꽂히고, 떠날 열(표시의 y 에 실어 온 x)에서 화살표가 흘러온다
static func _draw_flag(c, g, b) -> void:
	var kind: String = b.style.get_slice(":", 1)
	var col := Color(DEC[kind])
	var inn: float = clampf(b.t / 0.3, 0.0, 1.0)
	var a: float = inn * clampf((b.warn - b.t) / 0.4, 0.0, 1.0)
	var y: float = 236.0 - 90.0 * (1.0 - inn) * (1.0 - inn)
	var top := Vector2(b.x - 13.0, y - 40.0)
	# 깃대와 나부끼는 깃발
	c.draw_line(top + Vector2(0, -4), top + Vector2(0, 58), Color(0.35, 0.2, 0.1, a), 3.5, true)
	c.draw_line(top + Vector2(0, -4), top + Vector2(0, 58), Color(Color(BRASS), a), 1.6, true)
	c.draw_circle(top + Vector2(0, -5), 2.6, Color(1.0, 0.95, 0.75, a), true, -1.0, true)
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	for i in 9:
		var u: float = i / 8.0
		var w: float = sin(g.time * 7.0 - u * 5.0) * 2.6 * u
		up.append(top + Vector2(u * 36.0, w))
		dn.append(top + Vector2(u * 36.0 - (3.0 if i == 8 else 0.0), 27.0 + w))
	var back := dn.duplicate()
	back.reverse()
	c.draw_colored_polygon(up + back, Color(col.darkened(0.35), 0.92 * a))
	c.draw_polyline(up, Color(Color(BRASS), a), 1.4, true)
	c.draw_polyline(dn, Color(Color(BRASS), a), 1.4, true)
	_icon(c, g, kind, top + Vector2(17.0, 13.5 + sin(g.time * 7.0 - 2.5) * 1.3), col.lerp(Color.WHITE, 0.4), a)
	D.light(g, top + Vector2(17.0, 13.0), 30.0, col, 0.35 * a)
	# 떠날 열에서 흘러오는 꺾쇠
	var dir: float = signf(b.x - b.y)
	var span: float = absf(b.x - b.y)
	for i in 4:
		var u: float = fposmod(b.t * 0.9 + i * 0.25, 1.0)
		var q := Vector2(b.y + dir * u * span, 250.0)
		var k: float = sin(u * PI) * a
		D.streak(c, q + Vector2(-dir * 7.0, -7.0), q, col.lerp(Color.WHITE, 0.35), k, 2.0)
		D.streak(c, q + Vector2(-dir * 7.0, 7.0), q, col.lerp(Color.WHITE, 0.35), k, 2.0)

## 칙령 열: 놋쇠 테두리 융단이 위에서 깔리고 인장이 쿵 찍힌다. 규칙 그림(대시 금지·저속 금지·서행)이 두 곳에 옅게 남는다
static func _draw_decree(c, g, b) -> void:
	var kind: String = b.style.get_slice(":", 1)
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var on: bool = b.t >= b.warn
	var out: float = clampf((b.warn + b.life - b.t) / 0.4, 0.0, 1.0)
	var col: Color = b.col
	var x0: float = b.x - b.width / 2.0
	var h: float = g.H * (1.0 - pow(1.0 - k, 3.0))
	D.strip(c, g.A.fx["strip-rug"], Vector2(b.x, 0.0), PI / 2.0, h, b.width, 0.0, Color(col.lerp(Color.WHITE, 0.25), (0.95 if on else 0.7) * out))
	c.draw_rect(Rect2(x0, 0, b.width, h), Color(col, (0.05 if on else 0.02) * out))
	# 규칙 그림
	for y in [250.0, 400.0]:
		if y < h: _icon(c, g, kind, Vector2(b.x, y), col, (0.5 if on else 0.3) * out)
	# 인장: 크게 떨어져 찍힌다
	var st: float = clampf((k - 0.55) / 0.45, 0.0, 1.0)
	if st > 0.0:
		var sc: float = lerpf(1.9, 1.0, st * st)
		_tex(c, T_SEAL, Vector2(b.x, 168.0), sc, (0.25 + 0.6 * st) * (1.0 if not on else 0.65) * out)
	if on and b.t - b.warn < 0.3:
		var f: float = (b.t - b.warn) / 0.3
		D.ring(c, Vector2(b.x, 168.0), 20.0 + 34.0 * f, Color(BRASS), 1.0 - f)

static func _icon(c, g, kind: String, q: Vector2, col: Color, a: float) -> void:
	var w := Color(col.lerp(Color.WHITE, 0.45), a)
	c.draw_arc(q, 15.0, 0.0, TAU, 32, Color(col, a), 2.0, true)
	match kind:
		"dash":   # 겹화살표에 빗금
			for i in 2:
				var x: float = q.x - 5.0 + i * 6.0
				c.draw_polyline(PackedVector2Array([Vector2(x, q.y - 5), Vector2(x + 5, q.y), Vector2(x, q.y + 5)]), w, 2.0, true)
			c.draw_line(q + Vector2(-10.6, 10.6), q + Vector2(10.6, -10.6), Color(col, a), 2.0, true)
		"focus":  # 판정점에 빗금
			c.draw_circle(q, 3.0, w)
			c.draw_arc(q, 7.0, 0.0, TAU, 20, w, 1.2, true)
			c.draw_line(q + Vector2(-10.6, 10.6), q + Vector2(10.6, -10.6), Color(col, a), 2.0, true)
		_:        # 서행: 천천히 내려오는 꺾쇠 셋
			for i in 3:
				var y: float = q.y - 7.0 + i * 5.0 + fmod(g.time * 3.0, 2.0)
				c.draw_polyline(PackedVector2Array([Vector2(q.x - 6, y), Vector2(q.x, y + 4), Vector2(q.x + 6, y)]), w, 1.6, true)

static func draw_marks(c, g) -> void:
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-vl-crack": _draw_crack(c, g, b)
			"x-vl-rush": _draw_rush(c, g, b)

static func draw_fx(c, g, e) -> void:
	draw_marks(c, g)
	# 전압 개방: 몸 둘레로 새어 나오는 증기 고리
	if e.state == "fight" and e.phase == 2:
		for i in 3:
			var u: float = fmod(g.time * 0.8 + i / 3.0, 1.0)
			D.ring(c, Vector2(e.x, e.y + 20.0 - u * 34.0), 20.0 + 16.0 * u, Color(1.0, 0.9, 0.75), 0.4 * (1.0 - u))

## 균열 길: 판정 폭 그대로의 옅은 띠 속에서 지그재그 금이 해머 자리부터 뻗어 나가며 달아오른다. 켜지면 하얀 증기로 가득 찬다
static func _draw_crack(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var hw: float = b.width / 2.0
	var col: Color = b.col
	c.draw_set_transform(Vector2(b.x, b.y) + D.off, b.ang, Vector2.ONE)
	if b.t < b.warn:
		var pulse: float = 0.5 + 0.5 * sin(b.t * (10.0 + k * 34.0))
		c.draw_rect(Rect2(0, -hw, b.len, b.width), Color(col, 0.05 + 0.12 * k + 0.05 * pulse))
		for s in [-1.0, 1.0]: c.draw_line(Vector2(0, s * hw), Vector2(b.len, s * hw), Color(col.lerp(Color.WHITE, 0.3), 0.5 + 0.45 * k), 1.2, true)
		var reach: float = b.len * minf(1.0, k * 1.6)
		D.strip(c, g.A.fx["strip-crack"], Vector2(b.x, b.y), b.ang, reach, 32.0, b.ang * 90.0, Color(1.0, 0.7 + 0.3 * k, 0.6 + 0.4 * k, 0.65 + 0.35 * k))
		D.halo(g, Vector2(b.x, b.y), b.ang, reach, b.width * 1.4, Color(1.0, 0.4, 0.12), 0.3 * k)
	else:
		var f: float = clampf((b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
		# 판정 폭을 가득 채운 하얀 증기. 가장자리의 뭉게김은 폭 바로 밖까지 부푼다
		D.strip(c, g.A.fx["strip-steam"], Vector2(b.x, b.y), b.ang, b.len, b.width * (1.12 + 0.3 * f), g.time * 90.0, Color(1, 1, 1, 0.95 * (1.0 - f * f)), false, 0.6)
		D.halo(g, Vector2(b.x, b.y), b.ang, b.len, b.width * 2.0, Color(1.0, 0.75, 0.45), 0.5 * (1.0 - f))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 돌진로: 넓은 진홍 띠와 앞으로 밀려가는 꺾쇠. 달리는 동안은 증기 줄기가 남는다
static func _draw_rush(c, g, b) -> void:
	var k: float = clampf(b.t / b.warn, 0.0, 1.0)
	var hw: float = b.width / 2.0
	var col: Color = b.col
	c.draw_set_transform(Vector2(b.x, b.y) + D.off, b.ang, Vector2.ONE)
	if b.t < b.warn:
		c.draw_rect(Rect2(0, -hw, b.len, b.width), Color(col, 0.08 + 0.12 * k))
		for s in [-1.0, 1.0]: c.draw_line(Vector2(0, s * hw), Vector2(b.len, s * hw), Color(col.lerp(Color.WHITE, 0.4), 0.55 + 0.45 * k), 1.5, true)
		var x: float = fmod(b.t * 130.0, 26.0)
		while x < b.len - 8.0:
			c.draw_polyline(PackedVector2Array([Vector2(x - 8, -hw * 0.6), Vector2(x, 0), Vector2(x - 8, hw * 0.6)]), Color(1, 0.9, 0.8, 0.35 + 0.5 * k), 2.0, true)
			x += 26.0
		c.draw_arc(Vector2(b.len - 26.0, 0), 24.0 + 14.0 * (1.0 - k), 0.0, TAU, 32, Color(1, 0.85, 0.6, 0.5 + 0.5 * k), 1.5, true)
	else:
		var f: float = clampf((b.t - b.warn) / maxf(b.life, 0.01), 0.0, 1.0)
		var head: float = b.len * minf(1.0, f * 1.6)
		var tail: float = maxf(0.0, head - 130.0)   # 몸 뒤로 길게 늘어지는 증기
		var dv := Vector2.from_angle(b.ang)
		var pts: Array = []
		for i in 9: pts.append(Vector2(b.x, b.y) + dv * lerpf(tail, head, i / 8.0))
		if head - tail > 4.0: D.trail(c, g, pts, b.width * 1.05, b.width * 0.7, 0.0, 0.9 * (1.0 - f), [Color(col), Color(1.0, 0.85, 0.65)], 0.9)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 근위 비행선: 위에서 미끄러져 내려와 포문을 겨누고, 쏘고 나면 올라간다
static func _draw_ship(c, g, b) -> void:
	var life: float = b.warn
	var inn: float = clampf(b.t / 0.4, 0.0, 1.0)
	var out: float = clampf((life - b.t) / 0.4, 0.0, 1.0)
	var y: float = lerpf(-60.0, 64.0, (1.0 - pow(1.0 - inn, 3.0)) * out)
	var fire: float = b.t - (life - K.vo_life - 0.5)
	if fire > 0.0 and fire < 0.25: y -= 5.0 * (1.0 - fire / 0.25)
	_tex(c, T_SHIP, Vector2(b.x, y + sin(g.time * 3.0 + b.x) * 1.0), 1.25)

var boss := {
	"id": "valerie", "name": "발레리", "title": "황실 근위대장", "color": COL, "music": "boss-valerie", "rim": "ffd9a0",
	"phase_t": [22, 26, 28], "r": 16.0, "score": 5000,   # 페이즈별 체력: 같은 구역의 엘리제·리베타와 비슷하다 (임시값)
	"phase_names": ["증기 해머", "근위대 칙령", "전압 개방"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	"layers": [func(g, e): valerie_l1(g, e), func(g, e): valerie_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"draw_back": func(c, g, e): draw_back(c, g, e),
}
