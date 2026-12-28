# 태양의 사막의 두 번째 구역 보스: 스핑크스 판관 마이트. desert.gd 의 more_bosses 로 이어진다 (구역마다 네페르와 번갈아).
# 모래 법정의 판관. 공격마다 먼저 상형문자 석판(법조문)이 떠올라 그 공격의 규칙을 그림 기호로 보여 주고, 그 규칙대로만 판결한다.
# 규칙은 절대 거짓말하지 않는다: 석판이 '멈춰라'면 멈춘 자리는 끝까지 안전하고(성역: 그 원 안에 들어온 탄은 지워진다),
# '생명(앙크)이 있는 쪽'은 판결의 빛이 닿지 않으며, 수수께끼의 답 칸에는 아무것도 떨어지지 않는다.
#   1 율법의 석판: 석판 기호대로 네 가지 판결 — 발 모은 발자국(멈춰라: 기체 자리에 성역 원, 바깥으로 깃털 고리가 퍼진다),
#     걷는 발자국(걸어라: 서 있는 자리에 석주가 차례로 내리찍힌다), 앙크|✕(앙크 쪽 반만 살고 ✕ 쪽 반에 판결의 빛).
#   2 천칭: 마이트 아래에 큰 저울이 뜨고 좌우 접시가 대칭으로 깃털을 흩뿌린다. 석판이 무거운 쪽을 보이면 한쪽 접시엔 돌 추가,
#     다른 쪽엔 깃털이 내려앉고 저울이 기운다 → 무거운 접시가 석판 조각을 와르르 쏟는다(가벼운 쪽은 같은 꼴의 깃털 몇 개만).
#   3 수수께끼: 넓은 석판에 기호 문제(점 더하기·되풀이·화살표 돌리기)가 뜨고, 아래 세 칸에 답 후보가 새겨진다.
#     답 칸만 안전하다. 끝 무렵(rd_reveal 뒤)엔 틀린 칸에 예고 띠도 뜬다.
#   바닥 최후의 심판: 석판 셋이 한꺼번에 떠 왼쪽부터 차례로 집행된다 (판결문 낭독).
# 색: 모래 금(석판·보스) + 청금석 남색(기호 빛·깃털) + 흰 리넨. 이펙트 fx/dsrl/maite-*.js
#   (석판이 떠오름 maite-rise, 부서짐 maite-break, 판결의 앙크 섬광 maite-verdict, 석주 내리찍기 maite-stamp,
#    날개 펼침 maite-wings, 니힐 메아리의 보랏빛 석판 maite-tablet-nihil). 탄 모양 feather(마아트의 깃털)·slab(석판 조각).
# 석판·성역·석주·저울·수수께끼 칸은 표시 광선("x-mt-…")을 보고 보스 그리기(draw_fx)가 그린다(게스트도 같은 때에). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "e8c470"      # 모래 금 (보스 색, 석판)
const GOLD := "ffd24a"
const LAPIS := "4a7cff"    # 청금석 (깃털)
const GLY := "8ad4ff"      # 석판 기호의 빛
const DOOM := "ff7048"     # 판결 받는 쪽 (✕)

const K := {
	# 1) 율법의 석판: 석판이 떠서(tb_v 초 뒤) 판결. 다음 석판은 tb_iv 초마다 마이트 좌우에 번갈아
	"tb_iv": 2.9, "tb_first": 0.7, "tb_v": 1.35, "tb_dx": 46.0, "tb_dy": 62.0,
	#    멈춰라: 기체 자리에 성역 원(반지름 st_r). 판결 st_ring 초 전에 깃털 고리 둘이 맺혔다가 판결 때 바깥으로 퍼진다
	"st_r": 22.0, "st_ring": 0.85, "st_rr": [31.0, 45.0], "st_n": [14, 20], "st_sp": [58.0, 72.0], "st_keep": 0.9,
	#    걸어라: 판결부터 mv_gap 초마다 mv_n 번, 기체 자리에 석주 그림자(mv_warn) → 내리찍기(사방 mv_s/2) + 모래알 고리
	"mv_n": 5, "mv_gap": 0.3, "mv_warn": 0.55, "mv_s": 22.0, "mv_gn": 6, "mv_gsp": 66.0,
	#    앙크 쪽만 산다: 판결 hf_warn 초 전에 ✕ 쪽 반에 예고 띠 → 판결의 빛
	"hf_warn": 1.0, "hf_life": 0.45,
	#    마이트의 날개에서 맺혔다 날아가는 깃털 한 쌍 (좌우 대칭). 성역이 있는 동안은 쉰다
	"pr_iv": 0.85, "pr_t": 0.35, "pr_sp": 96.0, "pr_dx": 22.0,
	#    석판 사이 박자: 마이트에게서 맺혔다 퍼지는 깃털 고리 (왼쪽 반 금, 오른쪽 반 청금석 — 거울). 성역이 있거나 곧 생기면 쉰다
	"r1_iv": 2.9, "r1_first": 2.2, "r1_n": 16, "r1_sp": 52.0, "r1_t": 0.4,
	# 2) 천칭: 받침점 sc_y, 저울대 반 길이 sc_l, 접시까지 sc_h, 최대 기울기 sc_tilt
	"sc_y": 104.0, "sc_l": 96.0, "sc_h": 36.0, "sc_tilt": 0.26,
	#    두 접시의 대칭 깃털 (sw_iv 마다 한 쌍, 흔들리는 각)
	"sw_iv": 0.46, "sw_sp": 66.0, "sw_amp": 0.95,
	#    무게 달기: wg_iv 마다. 석판 → 추·깃털이 내려앉고(wg_drop 부터 wg_step 간격) wg_tilt 에 기울고 wg_dump 에 쏟는다
	"wg_iv": 5.3, "wg_first": 1.0, "wg_drop": 0.25, "wg_step": 0.24, "wg_tilt": 1.15, "wg_dump": 1.75, "wg_end": 2.9, "wg_warn": 1.1,
	"dm_waves": 5, "dm_gap": 0.2, "dm_n": 8, "dm_sp": 84.0, "dm_acc": 0.6, "dm_max": 170.0, "dm_t": 0.3, "dm_light": [1, 4],
	# 3) 수수께끼: rd_iv 마다. rd_reveal 에 틀린 칸 예고 띠, rd_v 에 판결. 판결 뒤 rd_ring 초에 집행 고리
	"rd_iv": 5.6, "rd_first": 0.8, "rd_reveal": 2.5, "rd_v": 3.3, "rd_life": 0.5, "rd_y0": 128.0,
	"rd_ring": 0.45, "rd_rn": 18, "rd_rsp": 54.0,
	"rp_iv": 0.8, "rp_sp": 74.0,
	#    생각하는 동안 하늘에서 거울처럼 짝지어 흩날리는 모래알 (x 와 W - x)
	"sd_iv": 0.34, "sd_sp": 58.0,
	# 바닥(12% 아래) 최후의 심판: 석판 셋을 한꺼번에 띄우고 fn_v1 초 뒤부터 차례로. 규칙 사이 fn_gap
	"fn_first": 1.4, "fn_v1": 2.0, "fn_gap": 0.45, "fn_rest": 0.8, "fn_pr": 0.7, "fn_ring": 2.4, "fn_rn": 18, "fn_rsp": 48.0,
	# 겹 1 증인의 석판(2구역부터): 기체 옆 L1_dx 에 작은 석판이 화살표를 보이고 L1_t 뒤 그쪽으로 석판 조각 줄
	"L1_iv": 4.4, "L1_first": 2.4, "L1_dx": 74.0, "L1_t": 1.0, "L1_n": 5, "L1_gap": 0.07, "L1_sp": 150.0,
	# 겹 2 매의 날개(3구역): 화면 위 두 귀퉁이에서 깃털 부채가 맺혀(L2_t) 서로 거울처럼 휘며 날아든다
	"L2_iv": 6.4, "L2_first": 4.2, "L2_t": 0.6, "L2_n": 5, "L2_spread": 0.5, "L2_sp": 84.0, "L2_av": 0.5,
}

# 심도 강화 (g.deep. 임시값). 강화 1(율법의 석판): 석판 하나에 규칙 둘이 차례로 적힌다. 첫 판결 뒤 flip 초 만에 뒤집혀 둘째 규칙이 새겨지고,
# 첫 규칙이 다 끝나고 rest 초 뒤 그대로 판결한다. 석판은 두 배(iv)로 드물게 뜬다. 어느 규칙도 거짓말하지 않는다.
# 강화 2(천칭): 한쪽을 벌한 뒤 바로 반대로 기운다. 새 추가 내려앉고(drop2 부터) 둘째 석판(tab2)과 예고 띠(warn 초)가 먼저 뜬 뒤 tilt2 에 기울고 dump2 에 쏟는다.
# 한 번에 쏟는 물결은 waves 로 줄이고 주기를 iv2 로 늦춘다
const KD := {"iv": 6.0, "flip": 0.12, "rest": 1.3,
	"iv2": 6.6, "drop2": 1.95, "step2": 0.16, "tab2": 2.15, "tilt2": 2.55, "dump2": 3.6, "end2": 4.8, "warn": 1.1, "waves": 3}

# ══ 표시 광선 (그림 운반). 맞지 않고 draw.gd 가 그리지 않는다. 보스 그리기가 이 표시를 보고 석판·성역·저울·수수께끼를 그린다
static func _mk(g, x: float, y: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, 0.0, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": style}.merged(o, true))

## 석판 하나: (x, y)에 떠올라 기호 sym 을 보이고, v 초 뒤 판결 순간 빛나며 부서진다 (그 뒤 0.45초 남아 무너진다)
static func tablet(g, e, x: float, y: float, sym: String, v: float) -> void:
	_mk(g, x, y, v + 0.45, "x-mt-tab:%s:%.2f" % [sym, v])
	g.efx("maite-rise", x, y, {"a": 0.95})
	P.later(g, e, v, func(g2, _e2): g2.efx("maite-break", x, y, {"a": 0.95}))

## 판결이 겹치지 않게 쓰는 '조용한 때' (호스트): 성역이 있는 동안, 수수께끼 판결 앞뒤. 겹·날개 깃털이 이때를 피한다
static func _hush(e, t0: float, t1: float) -> void:
	var w: Array = e.v.get("hush", [])
	w.append([t0, t1])
	e.v.hush = w

static func _busy(e, t0: float, t1: float) -> bool:
	for w in e.v.get("hush", []):
		if t0 < w[1] and t1 > w[0]: return true
	return false

## 성역: 멈춰라 판결의 원 안에 들어온 적 탄은 지워진다 (규칙을 지키면 끝까지 안전하다)
static func _sanct(g, e) -> void:
	var ss: Array = e.v.get("seal", [])
	if ss.is_empty(): return
	var keep := []
	for s in ss:
		if e.pt > s[2]: continue
		keep.append(s)
		if e.pt < s[3]: continue
		for b in g.bul:
			if b.dead or b.ghost > b.t: continue
			if Vector2(b.x - s[0], b.y - s[1]).length_squared() < (K.st_r + 3.0) * (K.st_r + 3.0): g.clear_bullet(b)
	e.v.seal = keep

# ══ 판결 넷 (율법의 석판·최후의 심판이 같이 쓴다). v 는 지금부터 판결까지 초
## 멈춰라: 기체마다 그 자리에 성역 원이 새겨지고, 판결 st_ring 초 전에 원 바깥으로 깃털 고리 둘이 맺힌다 → 판결 때 바깥으로 퍼진다
static func _still(g, e, v: float) -> void:
	for p in g.players:
		if p.gone: continue
		var x: float = clamp(p.x, 24.0, g.W - 24.0)
		var y: float = clamp(p.y, 140.0, g.H - 16.0)
		_mk(g, x, y, v + K.st_keep, "x-mt-seal:%.2f" % v)
		var ss: Array = e.v.get("seal", [])
		ss.append([x, y, e.pt + v + K.st_keep, e.pt])
		e.v.seal = ss
		P.later(g, e, v - K.st_ring, func(g2, _e2):
			var off: float = g2.rng.randf() * TAU
			for k in K.st_rr.size():
				var n: int = K.st_n[k]
				for i in n:
					var a: float = off + (i + 0.5 * k) * TAU / n
					g2.shoot(x + cos(a) * K.st_rr[k], y + sin(a) * K.st_rr[k], a, K.st_sp[k], "feather:blue" if k == 0 else "feather:gold",
						{"halt": 0.001, "hold": K.st_ring, "ghost": K.st_ring, "acc": 0.5, "max": 130.0}))
		P.later(g, e, v, func(g2, _e2):
			g2.efx("maite-verdict", x, y, {"a": 1.0, "under": true})
			g2.sfx("boom", 0.1, 0.3, true))
	_hush(e, e.pt, e.pt + v + K.st_keep)

## 걸어라: 판결부터 mv_gap 초마다 기체가 선 자리에 석주 그림자가 드리우고(mv_warn) 내리찍힌다. 움직이고 있으면 맞지 않는다
static func _move(g, e, v: float) -> void:
	for i in K.mv_n:
		P.later(g, e, v - K.mv_warn + i * K.mv_gap, func(g2, e2):
			for p in g2.players:
				if p.gone: continue
				var x: float = clamp(p.x, 12.0, g2.W - 12.0)
				var y: float = clamp(p.y, 140.0, g2.H - 8.0)
				var s: float = K.mv_s
				g2.beam(x - s / 2.0, y, 0.0, {"warn": K.mv_warn, "life": 0.12, "width": s, "len": s, "color": COL, "style": "x-mt-stamp"})
				P.later(g2, e2, K.mv_warn, func(g3, _e3):
					g3.efx("maite-stamp", x, y, {"a": 1.0})
					g3.shake = maxf(g3.shake, 0.12)
					if i % 2 == 0: g3.sfx("boom", 0.1, 0.22, true)
					var off: float = g3.rng.randf() * TAU
					for j in K.mv_gn:
						var a: float = off + j * TAU / K.mv_gn
						g3.shoot(x + cos(a) * 6.0, y + sin(a) * 6.0, a, K.mv_gsp, "grain:gold", {"ghost": 0.12, "fuse": 1.5})))

## 앙크 쪽만 산다: sd 가 -1 이면 왼쪽이 살고(앙크) 오른쪽 반이 판결 받는다. 판결 hf_warn 초 전에 ✕ 쪽 반 예고 띠 → 판결의 빛
static func _half(g, e, v: float, sd: float) -> void:
	var cx: float = g.W * 0.75 if sd < 0.0 else g.W * 0.25
	P.later(g, e, maxf(0.0, v - K.hf_warn), func(g2, _e2):
		g2.beam(cx, -10.0, P.DOWN, {"warn": minf(v, K.hf_warn), "life": K.hf_life, "width": g2.W / 2.0 - 2.0, "len": g2.H + 20.0, "color": GOLD, "style": "sun"}))
	P.later(g, e, v, func(g2, _e2):
		g2.sfx("boom", 0.1, 0.4, true)
		g2.shake = maxf(g2.shake, 0.3)
		for i in 5: g2.efx("efx-desert-dust", cx + (g2.vrng.randf() - 0.5) * 110.0, 150.0 + i * 70.0, {"sc": 1.2, "a": 0.8}))

## 규칙 하나의 판결 (석판 기호 sym 대로)
static func _rule(g, e, sym: String, v: float) -> void:
	match sym:
		"still": _still(g, e, v)
		"move": _move(g, e, v)
		"left": _half(g, e, v, -1.0)
		"right": _half(g, e, v, 1.0)

## 판결이 끝나기까지 (최후의 심판이 다음 규칙을 이 뒤에 둔다)
static func _rule_len(sym: String) -> float:
	match sym:
		"still": return K.st_keep
		"move": return (K.mv_n - 1) * K.mv_gap + 0.15
	return K.hf_life + 0.1

## 다음 규칙 (네 가지를 섞은 주머니에서. '걸어라' 바로 뒤에는 '멈춰라'를 두지 않는다: 석주가 아직 떨어지는 중일 수 있다)
static func _next_rule(g, e) -> String:
	var s: String = _peek_rule(g, e)
	var bag: Array = e.v.bag
	bag.pop_front()
	e.v.last = s
	return s

## 다음에 나올 규칙을 미리 본다 (겹이 '멈춰라' 직전에 쏘지 않게)
static func _peek_rule(g, e) -> String:
	var bag: Array = e.v.get("bag", [])
	if bag.is_empty():
		bag = ["still", "move", "left", "right"]
		for i in range(bag.size() - 1, 0, -1):
			var j: int = g.rng.randi() % (i + 1)
			var t = bag[i]; bag[i] = bag[j]; bag[j] = t
	var last: String = e.v.get("last", "")
	if last == "move" and bag[0] == "still" and bag.size() > 1:
		bag.append(bag.pop_front())
	e.v.bag = bag
	return bag[0]

## 날개 깃털 한 쌍: 마이트의 두 날개 끝에 깃털이 맺혔다가(pr_t) 기체를 노린다 (좌우 대칭)
static func _pair(g, e, sp: float = K.pr_sp) -> void:
	if not e.v.get("seal", []).is_empty(): return
	for sd in [-1.0, 1.0]:
		var x: float = e.x + sd * K.pr_dx
		var y: float = e.y - 4.0
		var tp = g.target_for(x, y)
		g.efx("efx-gather-blue", x, y, {"sp": 0.5 / K.pr_t})
		P.charged(g, x, y, atan2(tp.y - y, tp.x - x), sp, "feather:blue", K.pr_t, {"no_fx": true})

## 심도 강화 1: 규칙 둘이 차례로 적히는 석판. 첫 판결(tb_v)이 나면 뒤집혀 둘째 규칙이 새겨지고, 첫 규칙이 다 끝난 뒤 판결한다
static func _two_rules(g, e, x: float, y: float, sa: String, sb: String) -> void:
	if sa == "move" and sb == "still":   # 석주가 쫓는 동안 성역에 세우지 않는다: 차례를 바꾼다
		sa = "still"
		sb = "move"
	var va: float = K.tb_v
	var vb: float = va + _rule_len(sa) + KD.rest
	_mk(g, x, y, vb + 0.45, "x-mt-tab2:%s:%.2f:%s:%.2f" % [sa, va, sb, vb])
	g.efx("maite-rise", x, y, {"a": 0.95})
	_rule(g, e, sa, va)
	if sb == "still": _hush(e, e.pt + va - 0.6, e.pt + va + KD.flip)   # 둘째 성역이 새겨지기 직전에 겹이 쏘지 않게
	P.later(g, e, va + KD.flip, func(g2, e2):
		g2.efx("maite-rise", x, y, {"a": 0.8, "sc": 0.8})
		g2.sfx("tick", 0.08, 0.35, true)
		_rule(g2, e2, sb, vb - va - KD.flip))
	P.later(g, e, vb, func(g2, _e2): g2.efx("maite-break", x, y, {"a": 0.95}))

# ══ 1) 율법의 석판
static func phase1(g, e) -> void:
	P.run_later(g, e)
	_sanct(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 30.0, 70.0)
	if not e.cd.has("t"): e.cd["t"] = K.tb_first
	if P.tick(g, e, "t", K.tb_iv if g.deep(e) < 1 else KD.iv):
		g.boss_attack(e)
		e.v.tk = e.v.get("tk", 0) + 1
		var sd: float = 1.0 if e.v.tk % 2 else -1.0
		var sym := _next_rule(g, e)
		if g.deep(e) >= 1:   # 심도 강화 1: 석판 하나에 규칙 둘
			_two_rules(g, e, clamp(e.x + sd * K.tb_dx, 24.0, g.W - 24.0), e.y + K.tb_dy, sym, _next_rule(g, e))
			return
		tablet(g, e, clamp(e.x + sd * K.tb_dx, 24.0, g.W - 24.0), e.y + K.tb_dy, sym, K.tb_v)
		_rule(g, e, sym, K.tb_v)
	if P.tick(g, e, "p", K.pr_iv): _pair(g, e)
	if not e.cd.has("r"): e.cd["r"] = K.r1_first
	if P.tick(g, e, "r", K.r1_iv):
		var soon: bool = e.cd.get("t", 9.0) < 1.6 and _peek_rule(g, e) == "still"
		if e.v.get("seal", []).is_empty() and not soon: _mirror_ring(g, e, K.r1_n, K.r1_sp, K.r1_t)

## 거울 고리: 마이트에게서 맺혔다 퍼지는 깃털 고리. 왼쪽 반은 금, 오른쪽 반은 청금석이고 좌우가 꼭 대칭이다
static func _mirror_ring(g, e, n: int, sp: float, t: float) -> void:
	var off: float = (g.rng.randf() - 0.5) * PI / n
	for i in n:
		var a: float = P.DOWN + off + (i + 0.5) * TAU / n
		if i >= n / 2: a = PI - (P.DOWN + off + (i - n / 2 + 0.5) * TAU / n)
		P.charged(g, e.x, e.y, a, sp, "feather:gold" if cos(a) < 0.0 else "feather:blue", t, {"no_fx": true})
	g.efx("efx-gather-gold", e.x, e.y, {"sp": 0.5 / t})

# ══ 2) 천칭
## 저울의 기울기 (+ 이면 오른쪽 접시가 내려간다). 무게 달기 표시("x-mt-scale")의 진행으로 양쪽이 각자 구한다
static func scale_tilt(g) -> float:
	for b in g.beams:
		if b.dead or not b.style.begins_with("x-mt-scale"): continue
		var q: PackedStringArray = b.style.split(":")
		var h: float = float(q[1])
		var u: float = clampf((b.t - K.wg_tilt) / 0.4, 0.0, 1.0)
		if q.size() > 4: h *= 1.0 - 2.0 * smoothstep(KD.tilt2, KD.tilt2 + 0.45, b.t)   # 심도 강화 2: 이어서 반대로 기운다
		var back: float = clampf((b.t - (b.warn - 0.6)) / 0.6, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		back = back * back * (3.0 - 2.0 * back)
		return h * K.sc_tilt * u * (1.0 - back)
	return 0.0

## 접시 자리: side -1 왼쪽, 1 오른쪽
static func pan_pos(g, tilt: float, side: float) -> Vector2:
	var piv := Vector2(g.W / 2.0, K.sc_y)
	return piv + Vector2(cos(tilt), sin(tilt)) * K.sc_l * side + Vector2(0.0, K.sc_h)

## 무게 달기: 석판이 저울 기호(무거운 쪽)를 보이고, 무거운 접시엔 돌 추 nh 개, 가벼운 접시엔 깃털 nl 개가 내려앉는다 → 기울고 →
## 무거운 접시가 석판 조각을 그 반쪽으로 와르르 쏟는다(예고 띠 먼저). 가벼운 접시는 같은 꼴 중 몇 줄만 깃털로
static func _weigh(g, e) -> void:
	g.boss_attack(e)
	e.v.wk = e.v.get("wk", 0) + 1
	var h: float = 1.0 if (e.v.wk % 2 == 1) != (g.rng.randf() < 0.25) else -1.0
	var nh: int = 3 if e.v.wk < 3 else 4
	var nl: int = 1
	if g.deep(e) >= 2:
		_weigh2(g, e, h)
		return
	_mk(g, g.W / 2.0, K.sc_y, K.wg_end, "x-mt-scale:%d:%d:%d" % [int(h), nh, nl])
	tablet(g, e, g.W / 2.0, 150.0, "scaleR" if h > 0 else "scaleL", K.wg_dump)
	# 예고: 무거운 쪽 반에 띠
	var cx: float = g.W * 0.75 if h > 0 else g.W * 0.25
	P.later(g, e, K.wg_dump - K.wg_warn, func(g2, _e2): P.warn_line(g2, cx, -10.0, P.DOWN, K.wg_warn, g2.W / 2.0 - 4.0, GOLD, g2.H + 20.0))
	# 내려앉는 소리
	for i in nh:
		P.later(g, e, K.wg_drop + i * K.wg_step + 0.3, func(g2, _e2):
			g2.efx("efx-desert-dust", g2.W / 2.0 + h * K.sc_l, K.sc_y + K.sc_h, {"sc": 0.6, "a": 0.7}))
	P.later(g, e, K.wg_dump, func(g2, e2): _dump(g2, e2, h))

## 심도 강화 2: 한쪽을 벌하고 바로 반대로 기운다. 두 번 다 석판·추·예고 띠가 먼저 보인다
static func _weigh2(g, e, h: float) -> void:
	_mk(g, g.W / 2.0, K.sc_y, KD.end2, "x-mt-scale:%d:3:1:2" % int(h))
	for k in 2:
		var hh: float = h if k == 0 else -h
		var t0: float = 0.0 if k == 0 else KD.tab2
		var dump: float = K.wg_dump if k == 0 else KD.dump2
		P.later(g, e, t0, func(g2, e2): tablet(g2, e2, g2.W / 2.0, 150.0, "scaleR" if hh > 0 else "scaleL", dump - t0))
		var cx: float = g.W * 0.75 if hh > 0 else g.W * 0.25
		P.later(g, e, dump - KD.warn, func(g2, _e2): P.warn_line(g2, cx, -10.0, P.DOWN, KD.warn, g2.W / 2.0 - 4.0, GOLD, g2.H + 20.0))
		for i in 3:
			var td: float = (K.wg_drop + i * K.wg_step if k == 0 else KD.drop2 + i * KD.step2) + 0.3
			P.later(g, e, td, func(g2, _e2):
				g2.efx("efx-desert-dust", g2.W / 2.0 + hh * K.sc_l, K.sc_y + K.sc_h, {"sc": 0.6, "a": 0.7}))
		P.later(g, e, dump, func(g2, e2): _dump(g2, e2, hh, KD.waves))

static func _dump(g, e, h: float, waves: int = K.dm_waves) -> void:
	g.sfx("boom", 0.1, 0.45, true)
	g.shake = maxf(g.shake, 0.3)
	var tilt: float = h * K.sc_tilt
	var hp: Vector2 = pan_pos(g, tilt, h)
	var lp: Vector2 = pan_pos(g, tilt, -h)
	g.efx("maite-stamp", hp.x, hp.y + 4.0, {"sc": 1.4, "a": 1.0})
	for w in waves:
		P.later(g, e, w * K.dm_gap, func(g2, _e2):
			for i in K.dm_n:
				# 무거운 쪽 반을 바닥까지 고르게 (물결마다 반 칸 어긋남)
				var u: float = (i + 0.5 * (w % 2)) / (K.dm_n - 0.5)
				var tx: float = 6.0 + u * (g2.W / 2.0 - 12.0)
				var hx: float = tx if h < 0 else g2.W - tx
				var a: float = atan2(g2.H - hp.y, hx - hp.x) + (g2.rng.randf() - 0.5) * 0.06
				var sp: float = K.dm_sp * (1.0 + 0.18 * (w % 3)) * (0.94 + 0.12 * g2.rng.randf())
				P.charged(g2, hp.x, hp.y + 4.0, a, sp, "slab:gold", K.dm_t, {"acc": K.dm_acc, "max": K.dm_max, "no_fx": true})
				if i in K.dm_light:
					var lx: float = g2.W - hx
					var la: float = atan2(g2.H - lp.y, lx - lp.x)
					P.charged(g2, lp.x, lp.y + 4.0, la, K.dm_sp * 0.7, "feather:blue", K.dm_t, {"wa": 0.25, "wf": 4.0, "no_fx": true}))

static func phase2(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0, 62.0)
	# 두 접시의 대칭 깃털: 왼쪽 각 a, 오른쪽 PI - a (거울)
	if P.tick(g, e, "s", K.sw_iv):
		var tilt: float = scale_tilt(g)
		var a: float = P.DOWN + sin(e.pt * 1.25) * K.sw_amp
		for sd in [-1.0, 1.0]:
			var q: Vector2 = pan_pos(g, tilt, sd)
			var aa: float = a if sd < 0.0 else PI - a
			g.shoot(q.x, q.y + 4.0, aa, K.sw_sp, "feather:blue" if sd < 0.0 else "feather:gold", {"ghost": 0.15})
	if not e.cd.has("w"): e.cd["w"] = K.wg_first
	if P.tick(g, e, "w", K.wg_iv if g.deep(e) < 2 else KD.iv2): _weigh(g, e)

# ══ 3) 수수께끼
# 기호: d<n> 점 n 개, sun 해, moon 달, eye 눈, ankh 앙크, fea 깃털, a<k> 화살표(k×45도, 0 이 위, 시계 방향), plus, eq, q 물음표
const SYMS := ["sun", "moon", "eye", "ankh", "fea"]

## 문제 하나: [문제 기호들, 후보 셋, 답 칸 번호]. 종류: 점 더하기, 되풀이(ABAB?·ABCA?), 화살표 돌리기
static func _riddle(g, e) -> Array:
	var kinds := ["sum", "seq", "rot"]
	var last: String = e.v.get("rk", "")
	kinds.erase(last)
	var kind: String = kinds[g.rng.randi() % kinds.size()]
	e.v.rk = kind
	var q: Array = []
	var ans := ""
	var pool: Array = []
	match kind:
		"sum":
			var a: int = 1 + g.rng.randi() % 3
			var b: int = 1 + g.rng.randi() % 3
			q = ["d%d" % a, "plus", "d%d" % b, "eq", "q"]
			ans = "d%d" % (a + b)
			for n in range(1, 7):
				if n != a + b and abs(n - (a + b)) <= 2: pool.append("d%d" % n)
		"seq":
			var s: Array = SYMS.duplicate()
			for i in range(s.size() - 1, 0, -1):
				var j: int = g.rng.randi() % (i + 1)
				var t = s[i]; s[i] = s[j]; s[j] = t
			if g.rng.randf() < 0.5:
				q = [s[0], s[1], s[0], s[1], "q"]
				ans = s[0]
				pool = [s[1], s[2]]
			else:
				q = [s[0], s[1], s[2], s[0], "q"]
				ans = s[1]
				pool = [s[0], s[2]]
		"rot":
			var k0: int = g.rng.randi() % 8
			var st: int = [2, -2, 1, -1][g.rng.randi() % 4]
			q = ["a%d" % k0, "a%d" % posmod(k0 + st, 8), "a%d" % posmod(k0 + 2 * st, 8), "q"]
			var ak: int = posmod(k0 + 3 * st, 8)
			ans = "a%d" % ak
			pool = ["a%d" % posmod(ak + 4, 8), "a%d" % posmod(ak + 2, 8), "a%d" % posmod(ak - 2, 8)]
	# 후보: 답 + 다른 둘 (섞어 칸에)
	for i in range(pool.size() - 1, 0, -1):
		var j: int = g.rng.randi() % (i + 1)
		var t = pool[i]; pool[i] = pool[j]; pool[j] = t
	var lane: int = g.rng.randi() % 3
	if lane == e.v.get("rl", -1) and g.rng.randf() < 0.6: lane = (lane + 1 + g.rng.randi() % 2) % 3
	e.v.rl = lane
	var cands := []
	var ci := 0
	for i in 3:
		if i == lane: cands.append(ans)
		else:
			cands.append(pool[ci])
			ci += 1
	return [q, cands, lane]

static func _lane_x(g, i: int) -> float:
	return g.W * (i + 0.5) / 3.0

static func _ask(g, e) -> void:
	g.boss_attack(e)
	var r := _riddle(g, e)
	var q: Array = r[0]
	var cands: Array = r[1]
	var lane: int = r[2]
	_mk(g, g.W / 2.0, 112.0, K.rd_v + 0.7, "x-mt-rid:%s:%s:%d:%.2f:%.2f" % [",".join(q), ",".join(cands), lane, K.rd_reveal, K.rd_v])
	g.efx("maite-rise", g.W / 2.0, 112.0, {"sc": 1.6, "a": 0.95})
	g.sfx("tick", 0.08, 0.4, true)
	_hush(e, e.pt + K.rd_reveal - 0.4, e.pt + K.rd_v + K.rd_life + 0.2)
	# 끝 무렵: 틀린 칸에 예고 띠 → 판결의 빛 (칸 테두리를 조금 남긴다)
	for i in 3:
		if i == lane: continue
		var x: float = _lane_x(g, i)
		P.later(g, e, K.rd_reveal, func(g2, _e2):
			g2.beam(x, K.rd_y0, P.DOWN, {"warn": K.rd_v - K.rd_reveal, "life": K.rd_life, "width": g2.W / 3.0 - 4.0, "len": g2.H - K.rd_y0 + 10.0, "color": GOLD, "style": "sun"}))
	P.later(g, e, K.rd_v, func(g2, e2):
		g2.sfx("boom", 0.1, 0.45, true)
		g2.shake = maxf(g2.shake, 0.3)
		var ax: float = _lane_x(g2, lane)
		g2.efx("maite-verdict", ax, 172.0, {"sc": 1.3, "a": 1.0})
		for i in 3:
			if i == lane: continue
			for j in 3: g2.efx("efx-desert-dust", _lane_x(g2, i) + (g2.vrng.randf() - 0.5) * 50.0, 200.0 + j * 100.0, {"sc": 1.2, "a": 0.8})
		g2.efx("maite-break", g2.W / 2.0, 112.0, {"sc": 1.6, "a": 0.95})
		# 집행: 판결 뒤 마이트에게서 맺혔다 퍼지는 깃털 고리 (두 색이 거울처럼 반씩)
		P.later(g2, e2, 0.3, func(g3, e3):
			_mirror_ring(g3, e3, K.rd_rn, K.rd_rsp, K.rd_ring)))

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0, 58.0)
	if not e.cd.has("r"): e.cd["r"] = K.rd_first
	if P.tick(g, e, "r", K.rd_iv): _ask(g, e)
	# 생각하는 동안: 느린 날개 깃털 한 쌍 (판결 앞뒤는 쉰다)
	if P.tick(g, e, "p", K.rp_iv) and not _busy(e, e.pt, e.pt + 1.2): _pair(g, e, K.rp_sp)
	if P.tick(g, e, "sd", K.sd_iv) and not _busy(e, e.pt, e.pt + 0.3):
		var x: float = 8.0 + g.rng.randf() * (g.W / 2.0 - 16.0)
		for xx in [x, g.W - x]: g.shoot(xx, -4.0, P.DOWN, K.sd_sp, "grain:gold", {"wa": 0.12, "wf": 3.0})

# ══ 바닥(체력 12% 아래) · 최후의 심판
## 마이트가 날개를 활짝 펴고, 석판 셋이 한꺼번에 떠오른다. 왼쪽부터 차례로 집행된다 (앞 판결이 끝나면 다음).
## 날개 깃털 한 쌍과 느린 깃털 고리 (성역이 있는 동안은 쉰다)
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	_sanct(g, e)
	e.v.pos = Vector2(g.W / 2.0, 56.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		g.efx("maite-wings", 0.0, 22.0, {"follow": e.id, "under": true, "sc": 1.3, "a": 1.0})
		g.shake = maxf(g.shake, 0.4)
		g.sfx("warn", 0.2, 0.5, true)
		e.v.fnext = e.pt + K.fn_first
		e.cd["fp"] = 2.6
		e.cd["fr"] = 3.4
	if e.pt >= e.v.fnext:
		g.boss_attack(e)
		var syms := []
		for i in 3: syms.append(_next_rule(g, e))
		var v: float = K.fn_v1
		for i in 3:
			tablet(g, e, g.W / 2.0 + (i - 1) * 62.0, 104.0, syms[i], v)
			_rule(g, e, syms[i], v)
			v += _rule_len(syms[i]) + K.fn_gap
			# '걸어라' 다음 '멈춰라'면 석주가 다 떨어진 뒤에
			if syms[i] == "move" and i < 2 and syms[i + 1] == "still": v += K.mv_warn
		e.v.fnext = e.pt + v + K.fn_rest
	if P.tick(g, e, "fp", K.fn_pr): _pair(g, e)
	if P.tick(g, e, "fr", K.fn_ring) and e.v.get("seal", []).is_empty():
		_mirror_ring(g, e, K.fn_rn, K.fn_rsp, 0.45)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 증인의 석판: 기체 옆(좌우 번갈아)에 작은 석판이 떠 기체 쪽 화살표를 새기고, L1_t 뒤 화살표 방향으로 석판 조각 줄을 쏜다.
## 화살표가 곧 탄의 길이다. 성역·수수께끼 판결 앞뒤에는 미룬다
static func maite_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1w"): e.cd["L1w"] = K.L1_first
	if not P.tick(g, e, "L1w", K.L1_iv): return
	var soon_still: bool = e.phase == 0 and e.cd.get("t", 9.0) < K.L1_t + 0.6 and _peek_rule(g, e) == "still"
	if soon_still or _busy(e, e.pt, e.pt + K.L1_t + 1.2) or not e.v.get("seal", []).is_empty():
		e.cd["L1w"] = 0.5
		return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var x: float = tp.x + e.v.L1s * K.L1_dx
	if x < 18.0 or x > g.W - 18.0: x = tp.x - e.v.L1s * K.L1_dx
	x = clamp(x, 18.0, g.W - 18.0)
	var y: float = clamp(tp.y - 70.0, 130.0, g.H - 120.0)
	var a: float = atan2(tp.y - y, tp.x - x)
	var deg: int = int(round(rad_to_deg(a)))
	tablet(g, e, x, y, "arw%d" % deg, K.L1_t)
	var ar: float = deg_to_rad(float(deg))
	P.later(g, e, K.L1_t, func(g2, e2):
		for i in K.L1_n:
			P.later(g2, e2, i * K.L1_gap, func(g3, _e3): g3.shoot(x + cos(ar) * 10.0, y + sin(ar) * 10.0, ar, K.L1_sp, "slab:blue", {"ghost": 0.05})))

## 겹 2 · 매의 날개: 화면 위 두 귀퉁이에서 금 깃털 부채가 맺혔다가(L2_t) 기체를 향해 서로 거울처럼 휘며 날아든다
static func maite_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2w"): e.cd["L2w"] = K.L2_first
	if not P.tick(g, e, "L2w", K.L2_iv): return
	var soon_still: bool = e.phase == 0 and e.cd.get("t", 9.0) < K.L2_t + 1.0 and _peek_rule(g, e) == "still"
	if soon_still or _busy(e, e.pt, e.pt + K.L2_t + 1.5) or not e.v.get("seal", []).is_empty():
		e.cd["L2w"] = 0.6
		return
	for sd in [-1.0, 1.0]:
		var x: float = g.W / 2.0 + sd * (g.W / 2.0 - 14.0)
		var y := 26.0
		var tp = g.target_for(x, y)
		var a: float = atan2(tp.y - y, tp.x - x) + sd * 0.35
		g.efx("efx-gather-gold", x, y, {"sp": 0.5 / K.L2_t, "sc": 1.3})
		for i in K.L2_n:
			var aa: float = a + (float(i) / (K.L2_n - 1) - 0.5) * K.L2_spread
			P.charged(g, x, y, aa, K.L2_sp, "feather:gold", K.L2_t, {"av": -sd * K.L2_av, "no_fx": true})

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자): 표시 광선("x-mt-…")을 보고 그린다
static func draw_fx(c, g, e) -> void:
	if e.phase == 1 and (e.state == "fight" or e.state == "shift"): _draw_scale(c, g, e)
	for b in g.beams:
		if b.dead or not b.style.begins_with("x-mt-"): continue
		var q: PackedStringArray = b.style.split(":")
		match q[0]:
			"x-mt-tab": _draw_tablet(c, g, b, q)
			"x-mt-tab2": _draw_tablet2(c, g, b, q)
			"x-mt-seal": _draw_seal(c, g, b, q)
			"x-mt-stamp": _draw_stamp(c, g, b)
			"x-mt-rid": _draw_riddle(c, g, b, q)

# ── 빛 선 도구
static func _c(s: String, a := 1.0) -> Color:
	return Color(Color(s), a)

## 빛나는 기호 선: 바깥 색 → 흰 심지, 둘레 번짐
static func _gl(c: CanvasItem, a: Vector2, b: Vector2, col: Color, k: float, w := 1.2) -> void:
	c.draw_line(a, b, Color(col, 0.9 * k), w + 0.9, true)
	c.draw_line(a, b, Color(col.lerp(Color.WHITE, 0.65), k), maxf(0.5, w * 0.55), true)
	var ga := a + D.off
	var gb := b + D.off
	var gc := Color(col.r * 0.35 * k, col.g * 0.35 * k, col.b * 0.35 * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_line(ga, gb, gc, w + 4.0, true))

static func _garc(c: CanvasItem, p: Vector2, r: float, a0: float, a1: float, col: Color, k: float, w := 1.2) -> void:
	var n: int = maxi(8, int(24.0 * absf(a1 - a0) / TAU) + 6)
	c.draw_arc(p, r, a0, a1, n, Color(col, 0.9 * k), w + 0.9, true)
	c.draw_arc(p, r, a0, a1, n, Color(col.lerp(Color.WHITE, 0.65), k), maxf(0.5, w * 0.55), true)
	var gp := p + D.off
	var gc := Color(col.r * 0.35 * k, col.g * 0.35 * k, col.b * 0.35 * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_arc(gp, r, a0, a1, n, gc, w + 4.0, true))

static func _gdot(c: CanvasItem, p: Vector2, r: float, col: Color, k: float) -> void:
	c.draw_circle(p, r + 0.5, Color(col, 0.9 * k), true, -1.0, true)
	c.draw_circle(p, r * 0.55, Color(col.lerp(Color.WHITE, 0.7), k), true, -1.0, true)
	var gp := p + D.off
	var gc := Color(col.r * 0.35 * k, col.g * 0.35 * k, col.b * 0.35 * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(gp, r + 2.5, gc, true, -1.0, true))

## 발자국 하나 (발끝이 위). s 는 크기 배율
static func _foot(c: CanvasItem, p: Vector2, s: float, col: Color, k: float, ang := 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 14:
		var a: float = i * TAU / 14.0
		var v := Vector2(cos(a) * 1.5, sin(a) * 2.5)
		if v.y < 0.0: v.x *= 1.15
		pts.append(p + v.rotated(ang) * s)
	c.draw_colored_polygon(pts, Color(col, 0.85 * k))
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(col.lerp(Color.WHITE, 0.6), k), 0.5, true)
	for j in 3:
		var tp: Vector2 = p + Vector2(-1.1 + j * 1.1, -3.6 + absf(j - 1) * 0.4).rotated(ang) * s
		c.draw_circle(tp, 0.55 * s, Color(col.lerp(Color.WHITE, 0.4), k), true, -1.0, true)
	var gp := p + D.off
	var gc := Color(col.r * 0.3 * k, col.g * 0.3 * k, col.b * 0.3 * k)
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(gp, 3.5 * s, gc, true, -1.0, true))

static func _ankh(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	c.draw_set_transform(p + D.off, 0.0, Vector2(1.0, 1.35))
	c.draw_arc(Vector2(0.0, -2.6 * s / 1.35), 1.7 * s, 0.0, TAU, 16, Color(col, 0.9 * k), 1.6, true)
	c.draw_arc(Vector2(0.0, -2.6 * s / 1.35), 1.7 * s, 0.0, TAU, 16, Color(col.lerp(Color.WHITE, 0.65), k), 0.7, true)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	_gl(c, p + Vector2(0.0, -0.4 * s), p + Vector2(0.0, 4.6 * s), col, k)
	_gl(c, p + Vector2(-2.8 * s, -0.2 * s), p + Vector2(2.8 * s, -0.2 * s), col, k)

static func _cross(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	_gl(c, p + Vector2(-3.0, -3.0) * s, p + Vector2(3.0, 3.0) * s, col, k, 1.4)
	_gl(c, p + Vector2(3.0, -3.0) * s, p + Vector2(-3.0, 3.0) * s, col, k, 1.4)

static func _feather(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	# 마아트의 깃털: 끝이 휘어 늘어진 타조 깃털
	var pts := PackedVector2Array()
	for i in 12:
		var u: float = i / 11.0
		var y: float = lerpf(4.5, -4.0, u) * s
		var w: float = sin(u * PI) * 1.9 * s
		pts.append(p + Vector2(-w + (u * u) * 1.6 * s, y))
	for i in range(11, -1, -1):
		var u: float = i / 11.0
		var y: float = lerpf(4.5, -4.0, u) * s
		var w: float = sin(u * PI) * 1.9 * s
		pts.append(p + Vector2(w * 0.8 + (u * u) * 1.6 * s, y))
	c.draw_colored_polygon(pts, Color(col, 0.55 * k))
	_gl(c, p + Vector2(0.0, 5.0 * s), p + Vector2(1.5 * s, -4.2 * s), col, k, 0.8)
	_garc(c, p + Vector2(2.6 * s, -3.4 * s), 1.2 * s, PI, PI * 1.9, col, k, 0.8)

static func _sun(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	_garc(c, p, 3.4 * s, 0.0, TAU, col, k, 1.2)
	_gdot(c, p, 0.9 * s, col, k)

static func _moon(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	_garc(c, p, 3.4 * s, PI * 0.35, PI * 1.65, col, k, 1.2)
	_garc(c, p + Vector2(-1.9 * s, 0.0), 2.6 * s, PI * 0.28, PI * 1.72, col, k, 1.0)

static func _eye(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	# 호루스의 눈: 아몬드 꼴 눈, 눈동자, 눈썹, 아래로 휘는 눈물 선
	_garc(c, p + Vector2(0.0, 3.2 * s), 5.0 * s, PI * 1.25, PI * 1.75, col, k, 1.0)
	_garc(c, p + Vector2(0.0, -3.2 * s), 5.0 * s, PI * 0.25, PI * 0.75, col, k, 1.0)
	_gdot(c, p, 1.1 * s, col, k)
	_gl(c, p + Vector2(-3.4, -3.4) * s, p + Vector2(3.6, -3.0) * s, col, k, 0.8)
	_gl(c, p + Vector2(0.0, 1.8) * s, p + Vector2(-0.6, 4.2) * s, col, k, 0.8)

static func _dots(c: CanvasItem, p: Vector2, s: float, n: int, col: Color, k: float) -> void:
	# 주사위처럼 놓은 점 n 개
	var L := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, -1], [-1, 1], [1, 1]],
		5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]], 6: [[-1, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [1, 1]]}
	for q in L.get(n, []):
		_gdot(c, p + Vector2(q[0], q[1]) * 2.6 * s, 0.95 * s, col, k)

static func _arrow(c: CanvasItem, p: Vector2, s: float, a: float, col: Color, k: float) -> void:
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	var tip: Vector2 = p + d * 4.2 * s
	_gl(c, p - d * 4.0 * s, tip - d * 0.6 * s, col, k, 1.2)
	_gl(c, tip, tip - d * 2.8 * s + n * 2.4 * s, col, k, 1.2)
	_gl(c, tip, tip - d * 2.8 * s - n * 2.4 * s, col, k, 1.2)

static func _plus(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	_gl(c, p + Vector2(-2.2 * s, 0.0), p + Vector2(2.2 * s, 0.0), col, k, 1.0)
	_gl(c, p + Vector2(0.0, -2.2 * s), p + Vector2(0.0, 2.2 * s), col, k, 1.0)

static func _eq(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	_gl(c, p + Vector2(-2.2 * s, -1.1 * s), p + Vector2(2.2 * s, -1.1 * s), col, k, 1.0)
	_gl(c, p + Vector2(-2.2 * s, 1.1 * s), p + Vector2(2.2 * s, 1.1 * s), col, k, 1.0)

static func _qmark(c: CanvasItem, p: Vector2, s: float, col: Color, k: float) -> void:
	_garc(c, p + Vector2(0.0, -1.8 * s), 2.0 * s, PI * 1.0, PI * 2.35, col, k, 1.1)
	_gl(c, p + Vector2(0.9 * s, -0.1 * s), p + Vector2(0.0, 1.4 * s), col, k, 1.1)
	_gdot(c, p + Vector2(0.0, 3.4 * s), 0.6 * s, col, k)

## 저울 기호 (석판·수수께끼용 작은 그림): h +1 이면 오른쪽이 무겁다(내려감, 돌 추), 가벼운 쪽엔 깃털과 그 아래 앙크
static func _scale_glyph(c: CanvasItem, p: Vector2, s: float, h: float, col: Color, k: float) -> void:
	var t: float = 0.32 * h
	var piv: Vector2 = p + Vector2(0.0, -3.0 * s)
	var d := Vector2(cos(t), sin(t)) * 6.0 * s
	_gl(c, p + Vector2(0.0, 4.5 * s), piv, col, k, 1.0)
	_gl(c, piv - d, piv + d, col, k, 1.1)
	for sd in [-1.0, 1.0]:
		var e: Vector2 = piv + d * sd
		var pan: Vector2 = e + Vector2(0.0, 3.4 * s)
		_gl(c, e, pan, col, k * 0.8, 0.6)
		_garc(c, pan, 2.2 * s, 0.0, PI, col, k, 0.9)
		if sd == h:
			for j in 2: c.draw_rect(Rect2(pan.x - 1.6 * s + j * 1.7 * s, pan.y - 0.6 * s, 1.4 * s, 1.4 * s), Color(_c(COL), k))
		else:
			_gl(c, pan + Vector2(-0.3 * s, 1.0 * s), pan + Vector2(0.6 * s, -2.6 * s), Color(LAPIS).lerp(Color.WHITE, 0.3), k, 0.6)

## 석판 기호 하나를 그린다 (name 은 위 기호 이름. 규칙 기호 still·move·left·right·scaleL·scaleR·arw<도>도)
static func glyph(c: CanvasItem, name: String, p: Vector2, s: float, col: Color, k: float, tm := 0.0) -> void:
	if name.begins_with("d") and name.length() == 2:
		_dots(c, p, s, int(name.substr(1)), col, k)
		return
	if name.begins_with("arw"):
		_arrow(c, p, s * 1.2, deg_to_rad(float(name.substr(3))), col, k)
		return
	if name.begins_with("a") and name.length() == 2:
		_arrow(c, p, s, -PI / 2.0 + int(name.substr(1)) * PI / 4.0, col, k)
		return
	match name:
		"sun": _sun(c, p, s, col, k)
		"moon": _moon(c, p, s, col, k)
		"eye": _eye(c, p, s, col, k)
		"ankh": _ankh(c, p, s, col, k)
		"fea": _feather(c, p, s, col, k)
		"plus": _plus(c, p, s, col, k)
		"eq": _eq(c, p, s, col, k)
		"q": _qmark(c, p, s, col, k)
		"still":
			# 발 모은 발자국 둘 + 둘레 원 (멈춰 서라)
			_foot(c, p + Vector2(-2.2 * s, 0.6 * s), s * 0.95, col, k)
			_foot(c, p + Vector2(2.2 * s, 0.6 * s), s * 0.95, col, k)
			_garc(c, p + Vector2(0.0, 0.2 * s), 6.6 * s, 0.0, TAU, col, k * 0.8, 0.8)
		"move":
			# 엇갈려 위로 걸어가는 발자국 넷 (가장 앞이 밝다) + 걷는 결
			for i in 4:
				var fp: Vector2 = p + Vector2((-1.0 if i % 2 == 0 else 1.0) * 2.0 * s, (4.6 - i * 3.1) * s)
				var kk: float = k * (0.45 + 0.55 * clampf(0.5 + 0.5 * sin(tm * 6.0 - i * 1.3), 0.0, 1.0))
				_foot(c, fp, s * 0.62, col, kk, (-0.2 if i % 2 == 0 else 0.2))
		"left", "right":
			# 앙크(생명) 쪽 | ✕(판결) 쪽
			var sd: float = -1.0 if name == "left" else 1.0
			_gl(c, p + Vector2(0.0, -6.5 * s), p + Vector2(0.0, 6.5 * s), col, k * 0.6, 0.6)
			_ankh(c, p + Vector2(sd * 3.3 * s, -0.4 * s), s * 0.85, col, k)
			_cross(c, p + Vector2(-sd * 3.3 * s, 0.0), s * 0.75, _c(DOOM), k)
		"scaleL": _scale_glyph(c, p, s, -1.0, col, k)
		"scaleR": _scale_glyph(c, p, s, 1.0, col, k)

## 석판 몸: 모래색 돌판 + 금 테 + 잔 상형문자 결 + 깨진 귀퉁이. hw·hh 반 크기. cnt 0~1 은 판결까지 남은 시간(금 테가 채워진다)
static func _slab(c: CanvasItem, p: Vector2, hw: float, hh: float, a: float, cnt: float, hot: float, seed: int) -> void:
	var r := Rect2(p.x - hw, p.y - hh, hw * 2.0, hh * 2.0)
	c.draw_rect(r.grow(1.0), Color(0.1, 0.06, 0.03, 0.75 * a))
	c.draw_rect(r, Color(0.62, 0.48, 0.3, a))
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.45)), Color(0.74, 0.6, 0.4, a))
	c.draw_rect(Rect2(r.position + Vector2(0.0, r.size.y - 2.0), Vector2(r.size.x, 2.0)), Color(0.42, 0.3, 0.18, a))
	# 깨진 귀퉁이와 잔결
	c.draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(3.0, 0.0), r.position + Vector2(0.0, 2.5)]), Color(0.1, 0.06, 0.03, 0.75 * a))
	for i in int(hw * hh / 26.0):
		var h1: int = absi(seed * 73 + i * 977) % 1009
		var h2: int = absi(seed * 31 + i * 613) % 1013
		var q := Vector2(r.position.x + 3.0 + h1 / 1009.0 * (r.size.x - 6.0), r.position.y + 3.0 + h2 / 1013.0 * (r.size.y - 6.0))
		c.draw_rect(Rect2(q, Vector2(1.0 + (h1 % 2), 0.5)), Color(0.45, 0.33, 0.2, 0.55 * a))
	# 기호가 새겨지는 어두운 판 (빛나는 기호가 돌 위에서 또렷하게)
	if hw > 6.0: c.draw_rect(r.grow(-3.5), Color(0.16, 0.1, 0.06, 0.82 * a))
	# 안쪽 금 테 (판결까지 남은 시간만큼 둘레를 따라 채워진다)
	var ir: Rect2 = r.grow(-2.0)
	var gold := Color(GOLD)
	c.draw_rect(ir, Color(0.5, 0.36, 0.14, 0.7 * a), false, 0.6)
	var per: float = 2.0 * (ir.size.x + ir.size.y)
	var L: float = per * cnt
	var pts := [ir.position + Vector2(ir.size.x / 2.0, 0.0), ir.position + Vector2(ir.size.x, 0.0), ir.end, Vector2(ir.position.x, ir.end.y), ir.position, ir.position + Vector2(ir.size.x / 2.0, 0.0)]
	var acc := 0.0
	for i in pts.size() - 1:
		if acc >= L: break
		var sl: float = (pts[i + 1] - pts[i]).length()
		var u: float = clampf((L - acc) / sl, 0.0, 1.0)
		_gl(c, pts[i], pts[i].lerp(pts[i + 1], u), gold.lerp(Color.WHITE, hot), a * (0.75 + 0.25 * hot), 0.7)
		acc += sl

## 앙크|✕ 판결: 전장의 두 반쪽에도 커다란 앙크와 ✕ 가 흐리게 비친다
## (석판이 여럿이면 판결이 가까운 것만: 판결 hf_warn + 0.4 초 전부터)
static func _half_marks(c: CanvasItem, g, sym: String, t: float, v: float, a: float) -> void:
	if (sym == "left" or sym == "right") and t < v + 0.1 and t > v - K.hf_warn - 0.4:
		var sd: float = -1.0 if sym == "left" else 1.0
		var fk: float = clampf((t - maxf(0.25, v - K.hf_warn - 0.4)) / 0.3, 0.0, 1.0) * a * (0.35 + 0.15 * sin(t * 9.0))
		_ankh(c, Vector2(g.W / 2.0 + sd * g.W / 4.0, 300.0), 4.0, Color(GOLD), fk)
		_cross(c, Vector2(g.W / 2.0 - sd * g.W / 4.0, 300.0), 4.0, Color(DOOM), fk)

## 규칙 둘이 차례로 적히는 석판 (심도 강화 1): 첫 규칙이 판결되면 옆으로 뒤집혀 둘째 규칙이 새겨지고, 금 테가 처음부터 다시 차오른다.
## 석판 아래의 구슬 둘이 지금 몇 번째 규칙인지 보여 준다 (켜진 것이 지금 규칙)
static func _draw_tablet2(c: CanvasItem, g, b, q: PackedStringArray) -> void:
	var va: float = float(q[2])
	var vb: float = float(q[4])
	var t: float = b.t
	var tf: float = va + KD.flip + 0.13           # 뒤집히는 한가운데
	var second: bool = t >= tf
	var sym: String = q[3] if second else q[1]
	var v: float = vb if second else va
	var t0: float = tf if second else 0.0          # 이 규칙이 새겨지기 시작한 때
	var kin: float = clampf(t / 0.25, 0.0, 1.0)
	var kout: float = clampf((t - vb) / maxf(b.warn - vb, 0.05), 0.0, 1.0)
	var a: float = kin * (1.0 - kout)
	if a <= 0.0: return
	var p := Vector2(b.x, b.y + sin(t * 3.0 + b.x * 0.1) * 1.2 + (1.0 - kin) * 8.0 + kout * kout * 14.0)
	var hot: float = clampf(1.0 - absf(t - v) / 0.18, 0.0, 1.0)
	var fl: float = clampf(absf(t - tf) / 0.18, 0.12, 1.0)   # 뒤집힘: 옆에서 본 폭
	_slab(c, p, 15.0 * fl, 18.0, a, clampf((t - t0) / maxf(v - t0, 0.01), 0.0, 1.0), hot, int(b.x * 7.0 + b.y))
	if fl > 0.75: glyph(c, sym, p, 1.75, Color(GLY).lerp(Color.WHITE, hot * 0.8), clampf((t - t0 - 0.12) / 0.3, 0.0, 1.0) * a, t)
	if absf(t - tf) < 0.3: D.ring(c, p, 16.0 + 40.0 * absf(t - tf), Color(GOLD), a * (1.0 - absf(t - tf) / 0.3))
	for i in 2:
		var on: bool = (i == 1) == second
		var bp: Vector2 = p + Vector2(-5.0 + i * 10.0, 24.0)
		c.draw_circle(bp, 3.4, Color(0.1, 0.06, 0.03, 0.8 * a), true, -1.0, true)
		if on: _gdot(c, bp, 2.2, Color(GOLD), a)
		else: c.draw_arc(bp, 2.2, 0.0, TAU, 14, Color(Color(GOLD), 0.6 * a), 0.9, true)
	_half_marks(c, g, sym, t - t0, v - t0, a)
	if kout > 0.0:
		for i in 3:
			var s0 := p + Vector2(-11.0 + i * 12.0, -18.0)
			_gl(c, s0, s0 + Vector2(2.0 - i * 1.5, 36.0 * kout), Color(0.25, 0.15, 0.06), a, 0.5)

## 규칙 석판: 떠오르며(0.25초) 기호가 새겨지고, 금 테가 차오르다 판결 순간 하얗게 빛난 뒤 금 가며 부서져 내린다
static func _draw_tablet(c: CanvasItem, g, b, q: PackedStringArray) -> void:
	var sym: String = q[1]
	var v: float = float(q[2])
	var t: float = b.t
	var kin: float = clampf(t / 0.25, 0.0, 1.0)
	var kout: float = clampf((t - v) / maxf(b.warn - v, 0.05), 0.0, 1.0)
	var a: float = kin * (1.0 - kout)
	if a <= 0.0: return
	var bob: float = sin(t * 3.0 + b.x * 0.1) * 1.2
	var p := Vector2(b.x, b.y + bob + (1.0 - kin) * 8.0 + kout * kout * 14.0)
	var hot: float = clampf(1.0 - absf(t - v) / 0.18, 0.0, 1.0)
	var big: bool = sym.begins_with("scale")
	var hw: float = 17.0 if big else 15.0
	var hh: float = 18.0
	if sym.begins_with("arw"):
		hw = 10.0
		hh = 11.0
	_slab(c, p, hw, hh, a, clampf(t / maxf(v, 0.01), 0.0, 1.0), hot, int(b.x * 7.0 + b.y))
	# 기호: 새겨지듯 밝아진다. 판결 순간 하얗다
	var gk: float = clampf((t - 0.15) / 0.3, 0.0, 1.0) * a
	var gc: Color = Color(GLY).lerp(Color.WHITE, hot * 0.8)
	glyph(c, sym, p, (1.75 if not sym.begins_with("arw") else 1.05), gc, gk, t)
	_half_marks(c, g, sym, t, v, a)
	if kout > 0.0:
		# 금: 판결 뒤 갈라지는 선
		for i in 3:
			var s0 := p + Vector2(-hw + 4.0 + i * hw * 0.8, -hh)
			_gl(c, s0, s0 + Vector2(2.0 - i * 1.5, hh * 2.0 * kout), Color(0.25, 0.15, 0.06), a, 0.5)

## 성역 원: 기체 자리에 새겨진 금빛 원. 둘레의 상형 눈금이 돌고, 안에 발 모은 발자국. 판결 순간 하얗게 번쩍인다
static func _draw_seal(c: CanvasItem, g, b, q: PackedStringArray) -> void:
	var v: float = float(q[1])
	var t: float = b.t
	var p := Vector2(b.x, b.y)
	var kin: float = clampf(t / 0.3, 0.0, 1.0)
	var kout: float = clampf((b.warn - t) / 0.35, 0.0, 1.0)
	var a: float = kin * kout
	var R: float = K.st_r * (1.35 - 0.35 * kin)
	var hot: float = clampf(1.0 - absf(t - v) / 0.2, 0.0, 1.0)
	var col: Color = Color(GOLD).lerp(Color.WHITE, hot)
	c.draw_circle(p, R, Color(1.0, 0.85, 0.45, 0.08 * a + 0.12 * hot))
	D.ring(c, p, R, col, a, 0.0, TAU, 1.4)
	# 판결까지 남은 시간: 안쪽 원호가 차오른다
	var cnt: float = clampf(t / maxf(v, 0.01), 0.0, 1.0)
	if t < v: D.ring(c, p, R - 3.5, Color(GLY), a * 0.8, -PI / 2.0, -PI / 2.0 + TAU * cnt, 0.8)
	for i in 8:
		var an: float = i * TAU / 8.0 + t * 0.8
		var d := Vector2(cos(an), sin(an))
		_gl(c, p + d * (R + 1.5), p + d * (R + 4.0), col, a * 0.9, 0.6)
	_foot(c, p + Vector2(-2.6, 1.0), 1.0, Color(GLY), a * 0.55)
	_foot(c, p + Vector2(2.6, 1.0), 1.0, Color(GLY), a * 0.55)

## 석주: 그림자가 짙어지며 작은 석판 기둥이 하늘에서 떨어져 내리찍힌다 (광선 자리 = 맞는 자리)
static func _draw_stamp(c: CanvasItem, g, b) -> void:
	var p := Vector2(b.x + b.len / 2.0, b.y)
	var t: float = b.t
	var u: float = clampf(t / b.warn, 0.0, 1.0)
	if t > b.warn: return
	var s: float = b.width / 2.0
	c.draw_set_transform(p + D.off, 0.0, Vector2(1.0, 0.6))
	c.draw_circle(Vector2.ZERO, s * (0.5 + 0.5 * u), Color(0.15, 0.08, 0.02, 0.25 + 0.35 * u))
	c.draw_arc(Vector2.ZERO, s, 0.0, TAU, 20, Color(Color(GOLD), 0.35 + 0.5 * u), 1.0, true)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)
	var f: float = u * u
	var top: Vector2 = p + Vector2(0.0, -70.0 * (1.0 - f) - 9.0)
	var a: float = clampf(u * 2.5, 0.0, 1.0)
	_slab(c, top, 4.5, 8.0, a, 0.0, 0.0, int(b.x))
	_gl(c, top + Vector2(0.0, -4.0), top + Vector2(0.0, 4.0), Color(GLY), a * 0.8, 0.6)

## 수수께끼: 넓은 석판에 문제, 아래 세 칸 위쪽에 답 후보 문패. 틀린 칸이 드러나면 붉게 금 가고, 판결 뒤 답 칸에 앙크가 빛난다
static func _draw_riddle(c: CanvasItem, g, b, q: PackedStringArray) -> void:
	var qs: PackedStringArray = q[1].split(",")
	var cs: PackedStringArray = q[2].split(",")
	var lane: int = int(q[3])
	var rv: float = float(q[4])
	var v: float = float(q[5])
	var t: float = b.t
	var kin: float = clampf(t / 0.3, 0.0, 1.0)
	var kout: float = clampf((t - v) / maxf(b.warn - v, 0.05), 0.0, 1.0)
	var a: float = kin * (1.0 - kout)
	var hot: float = clampf(1.0 - absf(t - v) / 0.2, 0.0, 1.0)
	# 문제 석판
	if a > 0.0:
		var n: int = qs.size()
		var step := 26.0
		var hw: float = n * step / 2.0 + 6.0
		var p := Vector2(b.x, b.y + sin(t * 2.4) * 1.0 + (1.0 - kin) * 8.0 + kout * kout * 12.0)
		_slab(c, p, hw, 18.0, a, clampf(t / maxf(v, 0.01), 0.0, 1.0), hot, 31)
		var gk: float = clampf((t - 0.2) / 0.3, 0.0, 1.0) * a
		for i in n:
			var gp := p + Vector2((i - (n - 1) / 2.0) * step, 0.0)
			var nm: String = qs[i]
			var gc: Color = Color(GLY).lerp(Color.WHITE, hot * 0.8)
			if nm == "q": gc = Color(GOLD).lerp(Color.WHITE, 0.3 + 0.3 * sin(t * 8.0))
			glyph(c, nm, gp, 1.5, gc, gk * clampf((t - 0.2 - i * 0.08) / 0.2, 0.0, 1.0))
	# 칸: 나뉜 선과 문패 (석판이 떠 있는 동안 + 판결 뒤 잠깐)
	var la: float = kin * clampf((b.warn - t) / 0.4, 0.0, 1.0)
	if la <= 0.0: return
	for i in [1, 2]:
		var x: float = g.W * i / 3.0
		var yy: float = K.rd_y0 + 14.0
		while yy < g.H:
			c.draw_line(Vector2(x, yy), Vector2(x, yy + 6.0), Color(Color(GOLD), 0.35 * la), 1.0)
			yy += 12.0
	for i in 3:
		var x: float = g.W * (i + 0.5) / 3.0
		var cp := Vector2(x, 172.0 + sin(t * 2.0 + i) * 1.0)
		var wrong: bool = i != lane and t >= rv
		var right: bool = i == lane and t >= v
		var sh: float = (sin(t * 40.0 + i) * 1.0) if wrong and t < v else 0.0
		cp.x += sh
		# 문패(카르투슈): 둥근 띠
		var col: Color = Color(GOLD)
		if wrong: col = Color(DOOM)
		if right: col = Color(GOLD).lerp(Color.WHITE, 0.5 + 0.5 * hot)
		var box := Rect2(cp.x - 21.0, cp.y - 15.0, 42.0, 30.0)
		c.draw_rect(box, Color(0.2, 0.13, 0.06, 0.6 * la))
		c.draw_rect(box, Color(col, 0.9 * la), false, 1.0)
		_gl(c, box.position + Vector2(4.0, 0.0), Vector2(box.end.x - 4.0, box.position.y), col, la * 0.7, 0.5)
		_gl(c, Vector2(box.position.x + 4.0, box.end.y), box.end - Vector2(4.0, 0.0), col, la * 0.7, 0.5)
		var gcol: Color = Color(GLY)
		if wrong: gcol = Color(DOOM).lerp(Color.WHITE, 0.2)
		if right: gcol = Color.WHITE
		glyph(c, cs[i], cp, 1.45, gcol, la * clampf((t - 0.35 - i * 0.1) / 0.25, 0.0, 1.0))
		if right:
			_ankh(c, cp + Vector2(0.0, 34.0), 1.6, Color(GOLD).lerp(Color.WHITE, 0.4), la)

## 천칭: 마이트 아래에 뜬 큰 금 저울. 무게 달기 표시가 있으면 추·깃털이 차례로 접시에 내려앉고 기운다
static func _draw_scale(c: CanvasItem, g, e) -> void:
	var tilt: float = scale_tilt(g)
	var mk = null
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-mt-scale"):
			mk = b
			break
	var k: float = 1.0 if e.state == "fight" else 0.5
	var piv := Vector2(g.W / 2.0, K.sc_y)
	var gold := Color(GOLD)
	# 기둥과 받침 (마이트에게서 내려온다)
	_gl(c, Vector2(piv.x, e.y + 14.0), piv + Vector2(0.0, 10.0), gold, k * 0.8, 1.4)
	# 저울대: 청금석을 박은 금 막대, 가운데 날개 편 해 원반 (fx/dsrl/maite-balance.js)
	var fxs: Dictionary = g.A.fx
	var d := Vector2(cos(tilt), sin(tilt)) * K.sc_l
	var tm: float = mk.t if mk else 0.0
	var parts: PackedStringArray = mk.style.split(":") if mk else PackedStringArray()
	var h: float = float(parts[1]) if mk else 0.0
	var nh: int = int(parts[2]) if mk else 0
	var nl: int = int(parts[3]) if mk else 0
	for sd in [-1.0, 1.0]:
		var end: Vector2 = piv + d * sd
		var pan: Vector2 = pan_pos(g, tilt, sd)
		# 사슬 세 가닥과 접시: 얕은 금 그릇 (maite-pan). 사슬은 저울대 끝 고리에서 접시 테로 내려온다
		for j in [-1.0, 0.0, 1.0]:
			var a0: Vector2 = end + Vector2(j * 1.5, 2.0)
			var a1: Vector2 = pan + Vector2(j * 14.0, -1.5 if j == 0.0 else 0.0)
			var n: int = int((a1 - a0).length() / 2.0)
			for q in n: c.draw_rect(Rect2(a0.lerp(a1, (q + 0.5) / n) - Vector2(0.5, 0.5), Vector2(1.0, 1.0 if q % 2 else 1.5)), Color(gold if q % 2 else Color(0.62, 0.44, 0.14), 0.95 * k))
		D.fx_rot(c, fxs["maite-pan"], 0, 0.0, pan.x, pan.y, Color(1, 1, 1, k))
		if mk != null and parts.size() > 4 and sd == -h and tm > KD.drop2 and tm < KD.dump2:
			# 심도 강화 2: 가벼웠던 접시에 새 추가 내려앉는다
			for i in 3:
				var f2: float = clampf((tm - KD.drop2 - i * KD.step2) / 0.3, 0.0, 1.0)
				if f2 > 0.0: _slab(c, Vector2(pan.x - 7.0 + i * 7.0, lerpf(-10.0, pan.y - 4.0, f2 * f2)), 3.2, 3.0, 1.0, 0.0, 0.0, i + 3)
		if mk == null or tm > K.wg_dump: continue
		if sd == h:
			# 돌 추: 하늘에서 떨어져 차례로 쌓인다
			for i in nh:
				var t0: float = K.wg_drop + i * K.wg_step
				var f: float = clampf((tm - t0) / 0.3, 0.0, 1.0)
				if f <= 0.0: continue
				var rest: Vector2 = pan + Vector2(-7.0 + (i % 3) * 7.0, -4.0 - (i / 3) * 6.0)
				var at: Vector2 = Vector2(rest.x, lerpf(-10.0, rest.y, f * f))
				_slab(c, at, 3.2, 3.0, 1.0, 0.0, 0.0, i + 3)
		else:
			# 깃털: 팔랑이며 내려앉는다
			for i in nl:
				var t0: float = K.wg_drop + 0.2 + i * 0.4
				var f: float = clampf((tm - t0) / 0.8, 0.0, 1.0)
				if f <= 0.0: continue
				var rest: Vector2 = pan + Vector2(0.0, -5.0)
				var at := Vector2(rest.x + sin(f * 9.0) * 6.0 * (1.0 - f), lerpf(-10.0, rest.y, f))
				_feather(c, at, 0.9, Color(LAPIS).lerp(Color.WHITE, 0.4), 1.0)
	D.fx_rot(c, fxs["maite-balance"], 0, tilt, piv.x, piv.y, Color(1, 1, 1, k))

var boss := {
	"id": "maite", "name": "마이트", "title": "스핑크스 판관", "color": COL, "music": "boss-maite",
	# 페이즈별 체력: 같은 세계의 네페르와 같다 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["율법의 석판", "천칭", "수수께끼"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 증인의 석판, 3구역 + 매의 날개
	"layers": [func(g, e): maite_l1(g, e), func(g, e): maite_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
}
