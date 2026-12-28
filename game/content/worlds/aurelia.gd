# 용암 용의 둥지의 두 번째 구역 보스: 황금룡 아우렐리아. dragon.gd 의 more_bosses 로 이어진다 (구역마다 이그나와 번갈아).
# 금화 더미 위에 사는 아름다운 나르시시스트. 자기 미모를 보물과 같은 급으로 여기고 "나를 봐"를 요구한다.
# 공격마다 그 보물을 자랑하듯 꺼내 놓는다: 거울 금화에 비친 빛, 쏟아지고 무너지는 금화 더미, 닿은 것을 금으로 굳히는 숨결.
#   1 나를 봐: 무대 조명이 아우렐리아를 비추고, 둘레에 거울 금화가 떠오른다. 아우렐리아에게서 금화로, 금화에서 기체로
#     반사되는 빛줄기 길이 먼저 그어지고(예고) 그 길로 빛이 꺾여 나간다. 사이사이 포즈를 잡으면 루비·에메랄드 고리가 맺혔다 퍼지고,
#     손끝에서 윙크하듯 다이아몬드 셋.
#   2 보물 더미: 하늘에서 금화 줄기가 쏟아질 기둥이 반짝이며 그어지고(예고) 금화가 쏟아진다. 기체 위쪽에 금화가 쌓일 더미 윤곽이 뜨고
#     금화가 떨어져 쌓였다가(쌓이는 동안 흐림) 흔들리며 깜빡인 뒤 와르르 무너지고, 가운데 묻혀 있던 보석이 튀어나온다.
#     보석 잔이 기울어 보석을 쏟는다.
#   3 황금 숨결: 보석을 부채꼴로 흩뿌린 뒤, 그 부채꼴에 숨결이 닿을 자리(금빛 부채꼴)와 숨결의 심지(예고 띠)가 그어지고 숨을 내뿜는다.
#     숨결이 닿은 보석은 그 자리에 금 조각상처럼 굳어 길을 막고, 깜빡인 뒤 금박 조각으로 부서진다.
#   바닥 나만 봐: 조명이 모두 아우렐리아에게 모이고, 기체 위 세 자리에 거울 금화 → 세 갈래 반사광. 황금 숨결이 짧은 박자로 돈다.
# 색: 금 + 흰색 + 루비·에메랄드. 이펙트 fx/dsrl/aurelia-*.js
#   (반짝임 aurelia-glint, 거울 금화 aurelia-coin(돌아가는 고리, 니힐 메아리 -nihil), 더미가 무너짐 aurelia-burst,
#    보석 잔 aurelia-chalice, 황금 숨결 aurelia-breath, 금 조각상이 부서짐 aurelia-shatter).
# 탄 모양 gem(깎은 보석: red 루비·green 에메랄드·white 다이아몬드·gold 금 조각상), flake(금박 조각: gold·white), 금화는 coin:gold.
# 거울 금화·더미 윤곽·숨결 부채꼴·동전 떨어질 자리는 표시 광선("x-au-…")을 보고 보스 그리기(draw_fx)가 그린다(게스트도 같은 때에).
# 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "ffd24a"      # 금 (보스 색, 반사광)
const PALE := "fff2c0"     # 흰 금 (반사광 심지 쪽, 조명)
const RUBY := "ff3a5a"
const EMER := "2adf8a"

const K := {
	# 1) 나를 봐: 거울 금화 mr_iv 마다 둘(기체 좌우 위). 아우렐리아 → 금화 → 기체 길을 mr_warn 초 예고하고 빛(mr_life)이 꺾여 나간다.
	#    금화는 반사 뒤 mr_rn 개 금화 고리로 부서진다. 기체와 mr_min 보다 가깝게는 놓지 않는다
	"mr_iv": 3.4, "mr_first": 1.0, "mr_warn": 1.05, "mr_life": 0.32, "mr_w": 6.0, "mr_min": 72.0, "mr_rn": 6, "mr_rsp": 46.0,
	#    포즈: 맺혔다 퍼지는 보석 고리 둘 (루비·에메랄드가 번갈아 / 다이아몬드), 윙크: 손끝에서 맺힌 다이아몬드 셋이 기체로
	"po_iv": 3.4, "po_first": 3.5, "po_n": 14, "po_sp": 56.0, "po_sp2": 40.0, "po_t": 0.55,
	"wk_iv": 1.7, "wk_first": 1.6, "wk_n": 3, "wk_spread": 0.26, "wk_sp": 112.0, "wk_t": 0.38,
	# 2) 보물 더미: 금화 소나기 cs_iv 마다 기둥 cs_cols 개(하나는 기체 자리). cs_warn 예고 → 금화 cs_n 개가 cs_gap 간격으로 쏟아진다
	"cs_iv": 4.6, "cs_first": 0.8, "cs_cols": 3, "cs_warn": 0.95, "cs_w": 14.0, "cs_n": 9, "cs_gap": 0.085, "cs_sp": 190.0, "cs_sep": 48.0,
	#    와르르: hd_iv 마다 기체 위 hd_dy 에 더미 윤곽(hd_mark) → 금화가 떨어져 쌓인다(hd_fsp, 아래 줄부터 hd_row 간격, 떨어지는 동안 흐림)
	#    → 다 쌓이고 hd_hold 뒤 hd_blink 깜빡이며 흔들리다 무너진다: 금화가 더미 가운데에서 바깥으로 튀고(hd_bsp), 묻혀 있던 보석 셋이 기체로
	"hd_iv": 6.2, "hd_first": 2.6, "hd_dy": 104.0, "hd_rows": [5, 4, 3, 2, 1], "hd_dx": 10.0, "hd_ry": 8.0, "hd_mark": 0.55,
	"hd_fsp": 300.0, "hd_row": 0.14, "hd_hold": 0.55, "hd_blink": 0.5, "hd_bsp": 72.0, "hd_gem_sp": 104.0, "hd_gem_t": 0.3,
	#    보석 잔: ch_iv 마다 잔이 기울며 보석 부채 (맺혔다 날아간다)
	"ch_iv": 2.5, "ch_first": 1.4, "ch_n": 5, "ch_spread": 0.9, "ch_sp": 84.0, "ch_t": 0.5,
	# 3) 황금 숨결: bt_iv 마다. 보석 bt_n 개를 부채꼴(bt_spread)로 흩뿌린다(빠르기 bt_sp0~bt_sp1)
	#    (멀리 가는 것과 가까이 머무는 것이 섞여 부채꼴에 흩어진다) → bt_wait 뒤 숨결 자리 예고(bt_warn: 부채꼴 + 심지 띠)
	#    → 숨결: 심지 광선(bt_cw 폭) + 보석이 그 자리에 금 조각상으로 굳는다
	#    → bt_stand 뒤 bt_blink 깜빡이고 금박 조각 bt_split 개로 부서진다(bt_fsp)
	"bt_iv": 5.4, "bt_first": 1.0, "bt_n": 13, "bt_spread": 1.3, "bt_sp0": 38.0, "bt_sp1": 92.0, "bt_t": 0.42,
	"bt_wait": 0.75, "bt_warn": 0.95, "bt_half": 0.72, "bt_cw": 16.0, "bt_life": 0.45, "bt_stand": 1.15, "bt_blink": 0.45,
	"bt_split": 3, "bt_fsp": 58.0,
	"r3_iv": 2.9, "r3_first": 3.0, "r3_n": 12, "r3_sp": 46.0, "r3_t": 0.45,
	# 바닥(12% 아래) 나만 봐: 거울 금화 셋(fm_iv, 기체 위 fm_r 거리) + 황금 숨결(fb_iv) + 느린 보석 두 줄 나선(fs_iv).
	#    숨결 예고가 반사광 예고와 겹치지 않게 박자를 맞췄다 (거울 1.3·4.3·7.3… 숨결 4.6·10.6… → 숨결 예고 5.8~6.7초)
	"fm_iv": 3.0, "fm_first": 1.3, "fm_r": 92.0, "fb_iv": 6.0, "fb_first": 4.6, "fb_n": 11, "fs_iv": 0.42, "fs_sp": 50.0, "fs_w": 0.36,
	# 겹 1 동전 던지기(2구역부터): 아우렐리아가 큰 금화를 튕겨 올리고, 기체 자리에 떨어질 자리 표시(L1_t) → 금화가 떨어져 붉은 금화 L1_n 개 고리.
	#    큰 공격(반사광·금화 소나기·더미·숨결)이 나오는 동안은 던지지 않고, 던진 금화가 떨어질 때까지(L1_t + L1_rest)는 페이즈 공격이 박자째 기다린다
	"L1_iv": 4.8, "L1_first": 2.2, "L1_t": 1.1, "L1_rest": 0.3, "L1_n": 6, "L1_sp": 56.0,
	# 겹 2 보석 목걸이(3구역): 기체 둘레 반지름 L2_r 에 보석 L2_n 자리가 맺히고(L2_t, 걸쇠 자리 L2_gap 칸은 비어 있다) 가운데로 조여 든다(L2_sp)
	"L2_iv": 6.8, "L2_first": 3.6, "L2_r": 66.0, "L2_n": 18, "L2_gap": 4, "L2_t": 1.1, "L2_sp": 34.0,
}

# 심도 강화 (g.deep. 임시값)
# 강화 1 겹거울: 반사광이 금화 둘을 거쳐 꺾인다. 첫 금화는 반대편 가장자리 쪽 위(m_x 가장자리에서, m_y 높이)에 뜨고, 토막마다 lag 초씩 늦게 켜져 빛이 꺾여 흐른다. rn 금화마다 부서지는 조각 수
# 강화 2 이어 부서지기: 금 조각상이 부채꼴 한쪽 끝에서부터 br_gap 초 간격으로 차례로 부서진다 (저마다 제 깜빡임. 끝은 숨결마다 번갈아)
const AD := {"m_x": 34.0, "m_y": [128.0, 160.0], "lag": 0.09, "rn": 3, "br_gap": 0.11}

# ══ 표시 광선 (그림 운반). 맞지 않고 draw.gd 가 그리지 않는다. 보스 그리기가 이 표시를 보고 거울 금화·더미·숨결 부채꼴을 그린다
static func _mk(g, x: float, y: float, t: float, style: String, ang := 0.0) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": style})

## 손끝 자리 (보스 그림의 오른손 근처). 숨결은 입(머리) 자리
static func _hand(e) -> Vector2:
	return Vector2(e.x + 12.0, e.y + 2.0)

static func _mouth(e) -> Vector2:
	return Vector2(e.x, e.y - 10.0)

static func _gem(i: int) -> String:
	return "gem:red" if i % 2 == 0 else "gem:green"

# ══ 큰 공격과 겹 1(동전 던지기)이 서로 비켜 주기
## 큰 공격이 t 초 동안 이어진다고 적어 둔다
static func _hold(e, t: float) -> void:
	e.v.busy = maxf(e.v.get("busy", -1.0), e.pt + t)

## 던진 금화가 아직 떨어지는 중인가 (그 페이즈의 공격이 모두 기다린다)
static func _tossing(e) -> bool:
	return e.pt < e.v.get("toss", -1.0)

# ══ 거울 금화 (1페이즈·바닥·니힐 메아리가 같이 쓴다)
## 거울 금화 하나: src 에서 금화(q)까지, 금화에서 기체까지 반사광 길을 warn 초 예고 → 빛이 꺾여 나간다. 반사 뒤 금화는 rn 개 금화 고리로 부서진다
static func _mirror(g, e, src: Vector2, q: Vector2, warn: float, rn: int) -> void:
	var tp = g.target_for(q.x, q.y)
	var a_in: float = (q - src).angle()
	var a_out: float = atan2(tp.y - q.y, tp.x - q.x)
	var d_in: float = src.distance_to(q)
	_mk(g, q.x, q.y, warn + 0.42, "x-au-mir:%.2f:%.3f" % [warn, a_out], a_in)
	g.beam(src.x, src.y, a_in, {"warn": warn, "life": K.mr_life, "width": K.mr_w, "len": d_in, "color": COL})
	g.beam(q.x, q.y, a_out, {"warn": warn, "life": K.mr_life, "width": K.mr_w, "len": 620.0, "color": PALE})
	P.later(g, e, warn, func(g2, _e2):
		g2.efx("aurelia-glint", q.x, q.y, {"sc": 1.2, "a": 1.0, "over": true})
		if rn > 0: P.ring_at(g2, q.x, q.y, rn, K.mr_rsp, a_out + PI / rn, "coin:gold", {"ghost": 0.15}))

## 강화 1 겹거울: src → 첫 금화 p → 둘째 금화 q → 기체. 세 토막의 길을 한꺼번에 예고하고, 빛은 앞 토막부터 차례로 켜진다
static func _mirror2(g, e, src: Vector2, p: Vector2, q: Vector2, warn: float) -> void:
	var tp = g.target_for(q.x, q.y)
	var a_in: float = (p - src).angle()
	var a_mid: float = (q - p).angle()
	var a_out: float = atan2(tp.y - q.y, tp.x - q.x)
	_mk(g, p.x, p.y, warn + AD.lag + 0.42, "x-au-mir:%.2f:%.3f" % [warn + AD.lag, a_mid], a_in)
	_mk(g, q.x, q.y, warn + AD.lag * 2.0 + 0.42, "x-au-mir:%.2f:%.3f" % [warn + AD.lag * 2.0, a_out], a_mid)
	g.beam(src.x, src.y, a_in, {"warn": warn, "life": K.mr_life, "width": K.mr_w, "len": src.distance_to(p), "color": COL})
	g.beam(p.x, p.y, a_mid, {"warn": warn + AD.lag, "life": K.mr_life, "width": K.mr_w, "len": p.distance_to(q), "color": COL})
	g.beam(q.x, q.y, a_out, {"warn": warn + AD.lag * 2.0, "life": K.mr_life, "width": K.mr_w, "len": 620.0, "color": PALE})
	for i in 2:
		var c: Vector2 = p if i == 0 else q
		var a: float = a_mid if i == 0 else a_out
		P.later(g, e, warn + AD.lag * (i + 1), func(g2, _e2):
			g2.efx("aurelia-glint", c.x, c.y, {"sc": 1.2, "a": 1.0, "over": true})
			P.ring_at(g2, c.x, c.y, AD.rn, K.mr_rsp, a + PI / AD.rn, "coin:gold", {"ghost": 0.15}))

## 1페이즈 거울 금화 둘: 기체 좌우 위쪽 (기체와 mr_min 이상 떨어지게). 반사광이 기체 자리에서 X 자로 엇갈린다
static func _mirrors(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var src := _hand(e)
	for sd in [-1.0, 1.0]:
		var x: float = clampf(tp.x + sd * (64.0 + g.rng.randf() * 34.0), 22.0, g.W - 22.0)
		if absf(x - tp.x) < 40.0: x = clampf(tp.x - sd * 80.0, 22.0, g.W - 22.0)
		var y: float = clampf(tp.y - 62.0 - g.rng.randf() * 54.0, 132.0, g.H - 110.0)
		var q := Vector2(x, y)
		if q.distance_to(Vector2(tp.x, tp.y)) < K.mr_min: q.y = clampf(tp.y - K.mr_min - 10.0, 120.0, g.H - 110.0)
		if g.deep(e) >= 1:   # 심도 강화 1: 반대편 위 금화를 한 번 더 거친다
			var p := Vector2(AD.m_x if sd > 0.0 else g.W - AD.m_x, minf(lerpf(AD.m_y[0], AD.m_y[1], g.rng.randf()), q.y - 24.0))
			_mirror2(g, e, src, p, q, K.mr_warn)
		else: _mirror(g, e, src, q, K.mr_warn, K.mr_rn)
	g.sfx("warn", 0.2, 0.35, true)

# ══ 1) 나를 봐
## 포즈: 무대 조명 아래 반짝이며, 보석 고리 둘이 맺혔다 퍼진다 (루비·에메랄드 번갈아 / 다이아몬드는 반 칸 엇갈려 느리게)
static func _pose(g, e) -> void:
	g.boss_attack(e)
	g.efx("aurelia-glint", e.x, e.y - 4.0, {"sc": 1.8, "a": 1.0})
	var off: float = g.rng.randf() * TAU
	for i in K.po_n:
		var a: float = off + i * TAU / K.po_n
		P.charged(g, e.x, e.y, a, K.po_sp, _gem(i), K.po_t, {"no_fx": true})
		P.charged(g, e.x, e.y, a + PI / K.po_n, K.po_sp2, "gem:white", K.po_t + 0.1, {"no_fx": true})

## 윙크: 손끝에 다이아몬드 셋이 맺혔다가 기체로
static func _wink(g, e) -> void:
	var h := _hand(e)
	var tp = g.target_for(h.x, h.y)
	var a: float = atan2(tp.y - h.y, tp.x - h.x)
	g.efx("aurelia-glint", h.x, h.y, {"sc": 0.7, "a": 0.9})
	for i in K.wk_n:
		P.charged(g, h.x, h.y, a + (float(i) / (K.wk_n - 1) - 0.5) * K.wk_spread, K.wk_sp, "gem:white", K.wk_t, {"no_fx": true})

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if not e.v.has("pos"): e.v.pos = Vector2(g.W / 2.0, 80.0)
	if _tossing(e): return   # 박자째 멈춘다 (한 공격만 미루면 엇갈리던 공격끼리 겹친다)
	if not e.cd.has("m"): e.cd["m"] = K.mr_first
	if P.tick(g, e, "m", K.mr_iv):
		_mirrors(g, e)
		_hold(e, K.mr_warn + K.mr_life)
		# 반사가 끝나면 무대의 다른 자리로 걸어가 포즈를 잡는다
		P.later(g, e, K.mr_warn + 0.4, func(g2, e2):
			var spots := [84.0, 135.0, 186.0]
			var cur: int = e2.v.get("st", 1)
			var nx: int = (cur + 1 + g2.rng.randi() % 2) % 3
			e2.v.st = nx
			e2.v.pos = Vector2(spots[nx], 76.0 + g2.rng.randf() * 10.0))
	if not e.cd.has("p"): e.cd["p"] = K.po_first
	if P.tick(g, e, "p", K.po_iv): _pose(g, e)
	if not e.cd.has("w"): e.cd["w"] = K.wk_first
	if P.tick(g, e, "w", K.wk_iv): _wink(g, e)

# ══ 2) 보물 더미
## 금화 소나기: 기둥 셋(하나는 기체 자리) 위에서 반짝이며 세로 예고 띠 → 금화 줄기가 쏟아진다
static func _shower(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var xs: Array = [clampf(tp.x, 10.0, g.W - 10.0)]
	var tries := 0
	while xs.size() < K.cs_cols and tries < 40:
		tries += 1
		var x: float = 14.0 + g.rng.randf() * (g.W - 28.0)
		var ok := true
		for x0 in xs:
			if absf(x - x0) < K.cs_sep: ok = false
		if ok: xs.append(x)
	for i in xs.size():
		var x: float = xs[i]
		var d0: float = i * 0.12
		P.later(g, e, d0, func(g2, e2):
			g2.efx("aurelia-glint", x, 10.0, {"sc": 0.9, "a": 1.0})
			P.warn_line(g2, x, -8.0, P.DOWN, K.cs_warn, K.cs_w, COL, g2.H + 16.0)
			for j in K.cs_n:
				P.later(g2, e2, K.cs_warn + j * K.cs_gap, func(g3, _e3):
					g3.shoot(x + (g3.rng.randf() - 0.5) * 6.0, -8.0, P.DOWN + (g3.rng.randf() - 0.5) * 0.06, K.cs_sp, "coin:gold")))
	g.sfx("warn", 0.2, 0.3, true)

## 와르르: 기체 위쪽에 더미 윤곽 → 금화가 떨어져 아래 줄부터 쌓인다 → 흔들리며 깜빡이다 무너진다.
## 금화는 더미 가운데에서 바깥으로 튀고, 묻혀 있던 보석 셋이 맺혔다가 기체로
static func _hoard(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var cx: float = clampf(tp.x + (g.rng.randf() - 0.5) * 70.0, 40.0, g.W - 40.0)
	var cy: float = clampf(tp.y - K.hd_dy, 150.0, g.H - 150.0)
	var rows: Array = K.hd_rows
	var nr: int = rows.size()
	# 다 쌓이는 때 = 마지막 줄이 떨어지기 시작하는 때 + 떨어지는 시간
	var land_last: float = K.hd_mark + (nr - 1) * K.hd_row + (cy + 10.0) / K.hd_fsp
	var crash: float = land_last + K.hd_hold + K.hd_blink
	e.v.hk = e.v.get("hk", 0) + 1
	var tag := "Ah%d" % e.v.hk
	_hold(e, crash + K.hd_gem_t)
	_mk(g, cx, cy, crash + 0.2, "x-au-heap:%.2f:%.2f" % [K.hd_mark, crash])
	g.efx("aurelia-glint", cx, cy, {"sc": 1.0, "a": 0.9})
	for r in nr:
		var n: int = rows[r]
		var y: float = cy + (nr - 1) * K.hd_ry * 0.5 - r * K.hd_ry
		for i in n:
			var x: float = cx + (i - (n - 1) / 2.0) * K.hd_dx
			var t0: float = K.hd_mark + r * K.hd_row + g.rng.randf() * 0.05
			var fall: float = (y + 10.0) / K.hd_fsp
			var life: float = crash - t0
			var out := Vector2(x - cx, y - (cy + 6.0))
			var oa: float = out.angle() if out.length() > 0.5 else -P.DOWN
			P.later(g, e, t0, func(g2, _e2):
				g2.shoot(x, -10.0, P.DOWN, K.hd_fsp, "coin:gold", {"halt": fall, "hold": 99.0, "ghost": fall + 0.05, "fuse": life, "tag": tag, "nopop": true,
					"on_fuse": func(g3, b): g3.shoot(b.x, b.y, oa + (g3.rng.randf() - 0.5) * 0.3, K.hd_bsp * (0.8 + g3.rng.randf() * 0.5), "coin:gold", {"acc": 0.5, "max": 150.0})}))
	P.later(g, e, crash - K.hd_blink, func(g2, _e2):
		g2.morph(tag, {"blink": K.hd_blink})
		g2.sfx("tick", 0.05, 0.5, true))
	P.later(g, e, crash, func(g2, _e2):
		g2.efx("aurelia-burst", cx, cy, {"sc": 1.3, "a": 1.0})
		g2.shake = maxf(g2.shake, 0.18)
		g2.sfx("boom", 0.1, 0.35, true)
		var p = g2.target_for(cx, cy)
		var a: float = atan2(p.y - cy, p.x - cx)
		for j in 3:
			P.charged(g2, cx, cy, a + (j - 1) * 0.3, K.hd_gem_sp, "gem:red" if j != 1 else "gem:green", K.hd_gem_t, {"no_fx": true}))

## 보석 잔: 아우렐리아 손에 든 잔이 기울며 보석이 맺혔다가 부채로 쏟아진다
static func _chalice(g, e) -> void:
	var h := _hand(e)
	g.efx("aurelia-chalice", h.x + 4.0, h.y - 2.0, {"a": 1.0})
	var tp = g.target_for(h.x, h.y)
	var a: float = atan2(tp.y - h.y, tp.x - h.x)
	for i in K.ch_n:
		P.charged(g, h.x + 4.0, h.y + 4.0, a + (float(i) / (K.ch_n - 1) - 0.5) * K.ch_spread, K.ch_sp, _gem(i), K.ch_t, {"no_fx": true})

static func phase2(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.55) * 54.0, 74.0)
	if _tossing(e): return   # 박자째 멈춘다 (한 공격만 미루면 엇갈리던 공격끼리 겹친다)
	if not e.cd.has("s"): e.cd["s"] = K.cs_first
	if P.tick(g, e, "s", K.cs_iv):
		_shower(g, e)
		_hold(e, K.cs_warn + K.cs_n * K.cs_gap + (K.cs_cols - 1) * 0.12)
	if not e.cd.has("h"): e.cd["h"] = K.hd_first
	if P.tick(g, e, "h", K.hd_iv): _hoard(g, e)
	if not e.cd.has("c"): e.cd["c"] = K.ch_first
	if P.tick(g, e, "c", K.ch_iv): _chalice(g, e)

# ══ 3) 황금 숨결
## 한 바퀴: 보석을 부채꼴로 흩뿌린다(점점 느려진다) → 그 부채꼴에 숨결 자리(금빛 부채꼴)와 심지 예고 띠 → 숨결:
## 심지 광선 + 보석이 그 자리에 금 조각상으로 굳는다 → 깜빡인 뒤 금박 조각으로 부서진다
static func _breath(g, e, n: int) -> void:
	g.boss_attack(e)
	var m := _mouth(e)
	var tp = g.target_for(m.x, m.y)
	var a: float = atan2(tp.y - m.y, tp.x - m.x)
	e.v.bk = e.v.get("bk", 0) + 1
	var tag := "Ab%d" % e.v.bk
	var dp: int = g.deep(e)   # 심도 강화 2: 조각상마다 이름을 따로 붙여 차례로 부순다
	var ord_n: int = n if dp >= 2 else 0
	var bk: int = e.v.bk
	g.efx("aurelia-glint", m.x, m.y + 6.0, {"sc": 1.2, "a": 1.0})
	for i in n:
		var u: float = float(i) / (n - 1) - 0.5
		var sp: float = lerpf(K.bt_sp0, K.bt_sp1, float((i * 7) % n) / (n - 1))
		P.charged(g, m.x, m.y + 6.0, a + u * K.bt_spread, sp, _gem(i), K.bt_t, {"no_fx": true, "tag": tag if ord_n == 0 else "%s_%d" % [tag, i]})
	var t1: float = K.bt_t + K.bt_wait
	P.later(g, e, t1, func(g2, e2):
		var m2 := _mouth(e2)
		_mk(g2, m2.x, m2.y, K.bt_warn + 0.35, "x-au-breath:%.2f:%.3f" % [K.bt_warn, K.bt_half], a)
		g2.beam(m2.x, m2.y, a, {"warn": K.bt_warn, "life": K.bt_life, "width": K.bt_cw, "len": 600.0, "color": COL})
		g2.sfx("warn", 0.2, 0.35, true))
	P.later(g, e, t1 + K.bt_warn, func(g2, e2):
		var m2 := _mouth(e2)
		g2.boss_attack(e2)
		g2.efx("aurelia-breath", m2.x, m2.y, {"rot": a, "sc": 1.6, "a": 1.0})
		if ord_n == 0: g2.morph(tag, {"kind": "gem:gold", "stop": true})
		for i in ord_n: g2.morph("%s_%d" % [tag, i], {"kind": "gem:gold", "stop": true})
		g2.shake = maxf(g2.shake, 0.15)
		g2.sfx("boom", 0.1, 0.3, true))
	var t3: float = t1 + K.bt_warn + K.bt_stand
	if dp >= 2:
		for i in n:
			var tg := "%s_%d" % [tag, i if bk % 2 == 1 else n - 1 - i]
			P.later(g, e, t3 + i * AD.br_gap, func(g2, _e2): g2.morph(tg, {"blink": K.bt_blink}))
			P.later(g, e, t3 + K.bt_blink + i * AD.br_gap, func(g2, _e2):
				for b in g2.bul:
					if not b.dead and b.tag == tg:
						g2.efx("aurelia-shatter", b.x, b.y, {"a": 1.0})
						g2.sfx("pop", 0.06, 0.35, true)
				g2.morph(tg, {"split": K.bt_split, "spread": TAU * (K.bt_split - 1) / K.bt_split, "kind": "flake:gold", "sp": K.bt_fsp}))
		return
	P.later(g, e, t3, func(g2, _e2): g2.morph(tag, {"blink": K.bt_blink}))
	P.later(g, e, t3 + K.bt_blink, func(g2, _e2):
		# 부서지는 소리와 몇 군데 금 조각상의 부서짐 (이펙트 수를 아낀다)
		var k := 0
		for b in g2.bul:
			if b.dead or b.tag != tag: continue
			if k % 3 == 0: g2.efx("aurelia-shatter", b.x, b.y, {"a": 1.0})
			k += 1
		g2.sfx("pop", 0.06, 0.6, true)
		g2.morph(tag, {"split": K.bt_split, "spread": TAU * (K.bt_split - 1) / K.bt_split, "kind": "flake:gold", "sp": K.bt_fsp}))

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.45) * 40.0, 78.0)
	if _tossing(e): return   # 박자째 멈춘다 (한 공격만 미루면 엇갈리던 공격끼리 겹친다)
	if not e.cd.has("b"): e.cd["b"] = K.bt_first
	if P.tick(g, e, "b", K.bt_iv):
		_breath(g, e, K.bt_n)
		_hold(e, K.bt_t + K.bt_wait + K.bt_warn + K.bt_life)
	if not e.cd.has("r"): e.cd["r"] = K.r3_first
	if P.tick(g, e, "r", K.r3_iv):
		P.charged_ring(g, e.x, e.y, K.r3_n, K.r3_sp, g.rng.randf() * TAU, "coin:gold", K.r3_t, {"no_fx": true})

# ══ 바닥(체력 12% 아래) · 나만 봐
## 무대 조명이 모두 아우렐리아에게 모인다. 기체 위 세 자리에 거울 금화가 떠 세 갈래 반사광, 사이에 황금 숨결,
## 느린 루비·에메랄드 두 줄 나선
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0, 74.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		g.efx("aurelia-glint", e.x, e.y - 4.0, {"sc": 2.6, "a": 1.0})
		g.efx("aurelia-burst", e.x, e.y + 16.0, {"sc": 1.6, "a": 0.9, "under": true})
		g.shake = maxf(g.shake, 0.35)
		g.sfx("warn", 0.2, 0.6, true)
		e.cd["fm"] = K.fm_first
		e.cd["fb"] = K.fb_first
		e.cd["fs"] = 1.6
	if P.tick(g, e, "fm", K.fm_iv):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		for a in [-2.55, -PI / 2.0, -0.59]:
			var q := Vector2(clampf(tp.x + cos(a) * K.fm_r, 18.0, g.W - 18.0), clampf(tp.y + sin(a) * K.fm_r, 120.0, g.H - 40.0))
			_mirror(g, e, _hand(e), q, K.mr_warn, 0)
		g.sfx("warn", 0.2, 0.35, true)
	if P.tick(g, e, "fb", K.fb_iv): _breath(g, e, K.fb_n)
	if P.tick(g, e, "fs", K.fs_iv):
		e.v.fa = e.v.get("fa", 0.0) + K.fs_w
		for k in 2:
			g.shoot(e.x, e.y, e.v.fa + k * PI, K.fs_sp, "gem:red" if k == 0 else "gem:green", {"ghost": 0.15})
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 동전 던지기: 아우렐리아가 손끝으로 큰 금화를 튕겨 올린다. 그때의 기체 자리에 붉은 바닥 표시가 차오르고(L1_t)
## 다 차는 순간 금화가 떨어져 붉은 금화 고리가 퍼진다. 큰 공격이 끝나기를 기다렸다가 던진다
static func aurelia_l1(g, e) -> void:
	if _lrest(e): return
	e.cd["L1c"] = maxf(e.cd.get("L1c", K.L1_first) - g.dt, 0.0)
	if e.cd["L1c"] > 0.0 or e.pt < e.v.get("busy", -1.0): return
	e.cd["L1c"] = K.L1_iv
	e.v.toss = e.pt + K.L1_t + K.L1_rest
	var h := _hand(e)
	g.efx("aurelia-glint", h.x, h.y - 6.0, {"sc": 0.9, "a": 1.0})
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(clampf(tp.x, 12.0, g.W - 12.0), clampf(tp.y, 130.0, g.H - 12.0))
	_mk(g, q.x, q.y, K.L1_t + 0.2, "x-au-toss:%.2f" % K.L1_t)
	g.sfx("warn", 0.2, 0.3, true)
	P.later(g, e, K.L1_t, func(g2, _e2):
		g2.efx("aurelia-glint", q.x, q.y, {"sc": 1.1, "a": 1.0})
		P.ring_at(g2, q.x, q.y, K.L1_n, K.L1_sp, g2.rng.randf() * TAU, "coin:red", {"ghost": 0.1}))

## 겹 2 · 보석 목걸이: 기체 둘레 고리에 루비·에메랄드가 흐리게 맺히고(걸쇠 자리 몇 칸은 비어 있다) 금 사슬로 이어진 채
## 가운데로 조여 든다. 걸쇠 틈이나 보석 사이로 빠져나간다
static func aurelia_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2c"): e.cd["L2c"] = K.L2_first
	if e.pt < e.v.get("toss", -9.0) + 0.8: return   # 던진 금화가 터져 퍼질 때까지 미룬다
	if not P.tick(g, e, "L2c", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clampf(tp.x, 40.0, g.W - 40.0), clampf(tp.y, 160.0, g.H - 40.0))
	e.v.L2k = e.v.get("L2k", 0) + 1
	var tag := "An%d" % e.v.L2k
	var gap0: int = g.rng.randi() % K.L2_n
	var a0: float = g.rng.randf() * TAU
	g.efx("aurelia-glint", c.x, c.y - K.L2_r, {"sc": 0.8, "a": 0.9})
	for i in K.L2_n:
		if (i - gap0 + K.L2_n) % K.L2_n < K.L2_gap: continue
		var a: float = a0 + i * TAU / K.L2_n
		var q: Vector2 = c + Vector2(cos(a), sin(a)) * K.L2_r
		if q.y < 100.0: continue
		g.shoot(q.x, q.y, a + PI, K.L2_sp, _gem(i) if i % 3 != 0 else "gem:white",
			{"halt": 0.001, "hold": K.L2_t, "ghost": K.L2_t, "tag": tag, "fuse": K.L2_t + 2.0 * K.L2_r / K.L2_sp + 0.6})
	g.sfx("tick", 0.05, 0.4, true)

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자)
## 몸 뒤: 무대 조명(1페이즈·바닥)과 둘레에 떠 도는 금화
static func draw_back(c, g, e) -> void:
	if e.state == "leave" or e.dead: return
	var low: bool = e.phase == 2 and e.hp / e.mx < 0.12
	if (e.phase == 0 or low) and (e.state == "fight" or e.state == "enter"): _draw_spot(c, g, e, low)
	_draw_orbit(c, g, e)

static func draw_fx(c, g, e) -> void:
	for b in g.beams:
		if b.dead or not b.style.begins_with("x-au-"): continue
		var q: PackedStringArray = b.style.split(":")
		match q[0]:
			"x-au-mir": _draw_mirror(c, g, b, q)
			"x-au-heap": _draw_heap(c, g, b, q)
			"x-au-breath": _draw_breath(c, g, b, q)
			"x-au-toss": _draw_toss(c, g, b, q)
	_draw_necklace(c, g)

## 무대 조명: 화면 위 양쪽 귀퉁이에서 아우렐리아에게 내리비추는 빛 둘(바닥에서는 가운데 위에서 하나 더). 공격 모션 중에는 더 밝다
static func _draw_spot(c, g, e, low: bool) -> void:
	var hot: float = 1.0 if e.anim == "attack" else 0.0
	var k: float = (0.55 + 0.45 * hot) * (0.9 + 0.1 * sin(g.time * 3.0))
	var tgt := Vector2(e.x, e.y + 12.0)
	var srcs: Array = [Vector2(-10.0, -12.0), Vector2(g.W + 10.0, -12.0)]
	if low: srcs.append(Vector2(g.W / 2.0, -20.0))
	for s: Vector2 in srcs:
		var d: Vector2 = (tgt - s).normalized()
		D.cone(g, s, tgt + d * 90.0, 8.0, 84.0, Color(1.0, 0.86, 0.5), 0.75 * k)
	# 발밑에 비친 빛 웅덩이
	D.light(g, tgt + Vector2(0, 14), 46.0, Color(1.0, 0.85, 0.5), 0.3 * k)
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 둘레에 떠 도는 금화 (몸 뒤, 기울어진 타원 궤도. 탄과 헷갈리지 않게 작고 몸 가까이)
static func _draw_orbit(c, g, e) -> void:
	var s = g.A.fx.get("aurelia-coin")
	for i in 5:
		var a: float = g.time * 0.9 + i * TAU / 5.0
		var q := Vector2(e.x + cos(a) * 30.0, e.y + 8.0 + sin(a) * 9.0 - absf(cos(a)) * 6.0)
		var depth: float = 0.55 + 0.35 * sin(a)
		if s != null:
			D.fx_frame(c, s, D.loop_frame(g, s, i * 3), q.x, q.y, 0.42, Color(1, 1, 1, depth))
		else:
			c.draw_circle(q, 2.5, Color(Color(COL), depth))

## 거울 금화: 떠오르며(0.2초) 돌고, 반사광 예고 동안 테가 차오른다. 반사 순간 금화가 빛 쪽을 향해 멈추고 하얗게 번쩍인 뒤 부서진다
static func _draw_mirror(c, g, b, q: PackedStringArray) -> void:
	var fire: float = float(q[1])
	var a_out: float = float(q[2])
	var p := Vector2(b.x, b.y)
	var s = g.A.fx.get("aurelia-coin")
	var born: float = clampf(b.t / 0.2, 0.0, 1.0)
	var k: float = clampf(b.t / maxf(fire, 0.01), 0.0, 1.0)
	var after: float = b.t - fire
	if after > 0.0 and after > 0.16: return
	var sc: float = (0.6 + 0.4 * born) * (1.0 + (0.3 * after / 0.16 if after > 0.0 else 0.0))
	var mod := Color(1, 1, 1, born * (1.0 - clampf(after / 0.16, 0.0, 1.0)))
	if after > -0.12: mod = Color(1.8, 1.8, 1.6, mod.a)
	if s != null:
		var fr: int = D.loop_frame(g, s, int(b.x))
		# 반사 직전에는 돌기를 멈추고 정면을 본다 (첫 칸)
		if after > -0.18: fr = 0
		D.fx_frame(c, s, fr, p.x, p.y, sc, mod)
	else:
		c.draw_circle(p, 7.0 * sc, Color(Color(COL), mod.a))
	# 예고 동안 차오르는 테 (반사 순간까지 남은 시간)
	if after < 0.0:
		D.ring(c, p, 11.0, Color(COL), 0.35 + 0.4 * k, -PI / 2.0, -PI / 2.0 + TAU * k, 1.2)
		# 기체 쪽을 가리키는 작은 빛 촉
		var d := Vector2.from_angle(a_out)
		D.streak(c, p + d * 12.0, p + d * (16.0 + 4.0 * k), Color(PALE), 0.5 + 0.5 * k, 1.2)

## 더미 윤곽: 금화가 쌓일 자리에 점선 둔덕이 뜨고, 다 쌓이면 흔들리며 금이 간다. 무너지기 직전 하얗게 깜빡인다
static func _draw_heap(c, g, b, q: PackedStringArray) -> void:
	var mark: float = float(q[1])
	var crash: float = float(q[2])
	var p := Vector2(b.x, b.y)
	var born: float = clampf(b.t / mark, 0.0, 1.0)
	var left: float = crash - b.t
	if left < -0.05: return
	var warn: float = clampf(1.0 - left / K.hd_blink, 0.0, 1.0)
	var w: float = K.hd_dx * 2.5 + 6.0
	var h: float = K.hd_ry * 2.5 + 6.0
	var base_y: float = p.y + h * 0.5
	var shake := Vector2(sin(b.t * 50.0) * 1.2 * warn, 0.0)
	var col := Color(COL).lerp(Color.WHITE, warn)
	var al: float = born * (0.45 + 0.35 * warn)
	# 둔덕 점선 (반원 + 바닥선)
	var n := 14
	for i in n:
		if i % 2 == 1: continue
		var a0: float = PI + i * PI / n
		var a1: float = PI + (i + 1) * PI / n
		var p0 := Vector2(p.x + cos(a0) * w, base_y + sin(a0) * h) + shake
		var p1 := Vector2(p.x + cos(a1) * w, base_y + sin(a1) * h) + shake
		c.draw_line(p0, p1, Color(col, al), 1.0, true)
	for i in 7:
		var x0: float = p.x - w + i * (2.0 * w / 7.0)
		c.draw_line(Vector2(x0, base_y) + shake, Vector2(x0 + w / 7.0, base_y) + shake, Color(col, al * 0.8), 1.0)
	# 무너지기 직전: 바깥으로 뻗는 금빛 금 (흩어질 방향)
	if warn > 0.0:
		for i in 7:
			var a: float = PI + (i + 0.5) * PI / 7.0
			var d := Vector2(cos(a), sin(a) * 0.8)
			D.streak(c, p + d * (h * 0.6), p + d * (h * 0.6 + 10.0 + 8.0 * warn), col, warn * 0.8, 1.0)

## 숨결 부채꼴: 입에서 숨결이 닿을 부채꼴이 금빛으로 차오르고 가장자리가 깜빡인다 (닿은 보석이 굳는다). 숨결 뒤 잠깐 금가루가 남는다
static func _draw_breath(c, g, b, q: PackedStringArray) -> void:
	var warn: float = float(q[1])
	var half: float = float(q[2])
	var p := Vector2(b.x, b.y)
	var k: float = clampf(b.t / maxf(warn, 0.01), 0.0, 1.0)
	var after: float = b.t - warn
	var R: float = 230.0
	var fade: float = 1.0 - clampf(after / 0.35, 0.0, 1.0) if after > 0.0 else 1.0
	var col := Color(COL)
	var pts := PackedVector2Array([p])
	var cols := PackedColorArray([Color(col, 0.0)])
	var segs := 16
	for i in segs + 1:
		var a: float = b.ang - half + 2.0 * half * i / segs
		pts.append(p + Vector2.from_angle(a) * R * (0.35 + 0.65 * k))
		cols.append(Color(col, (0.05 + 0.13 * k) * fade))
	c.draw_polygon(pts, cols)
	var on: bool = sin(b.t * (10.0 + 30.0 * k)) > -0.2
	for sd in [-1.0, 1.0]:
		var d := Vector2.from_angle(b.ang + sd * half)
		var l: float = R * (0.35 + 0.65 * k)
		D.streak(c, p + d * l, p + d * 10.0, col.lerp(Color.WHITE, 0.4 if on else 0.0), (0.35 + 0.45 * k) * fade, 1.2)
	D.ring(c, p, R * (0.35 + 0.65 * k), col, 0.3 * fade * k, b.ang - half, b.ang + half, 1.0)

## 동전이 떨어질 자리: 붉은 바닥 원이 가운데서부터 차오르고 테가 착지 순간에 닫힌다. 큰 금화가 돌며 그 자리로 떨어진다
static func _draw_toss(c, g, b, q: PackedStringArray) -> void:
	var land: float = float(q[1])
	var p := Vector2(b.x, b.y)
	var k: float = clampf(b.t / maxf(land, 0.01), 0.0, 1.0)
	if b.t > land: return
	const R := 20.0
	var red := Color(RUBY)
	var hot: Color = red.lerp(Color.WHITE, 0.55 if k > 0.7 and int(b.t * 16.0) % 2 == 0 else 0.0)   # 떨어지기 직전 깜빡인다
	c.draw_circle(p, R, Color(red, 0.16))
	c.draw_circle(p, R * k, Color(red, 0.2 + 0.2 * k))
	D.ring(c, p, R, red, 0.5, 0.0, TAU, 1.0)
	D.ring(c, p, R, hot, 1.0, -PI / 2.0, -PI / 2.0 + TAU * k, 2.0)
	for i in 4:
		var d := Vector2.from_angle(PI / 4.0 + i * PI / 2.0)
		D.streak(c, p + d * (R + 7.0), p + d * (R + 1.0), hot, 0.9, 1.2)
	var s = g.A.fx.get("aurelia-coin")
	var fy: float = p.y - (1.0 - k * k) * 150.0
	if s != null: D.fx_frame(c, s, D.loop_frame(g, s), p.x, fy, 1.15, Color(1, 1, 1, clampf(b.t / 0.12, 0.0, 1.0)))
	else: c.draw_circle(Vector2(p.x, fy), 8.0, Color(COL))

## 보석 목걸이: 같은 목걸이(이름 An…)의 보석을 가운데 둘레 각도 순으로 금 사슬로 잇는다 (걸쇠 틈은 잇지 않는다)
static func _draw_necklace(c, g) -> void:
	var groups := {}
	for b in g.bul:
		if b.dead or not b.tag.begins_with("An"): continue
		if not groups.has(b.tag): groups[b.tag] = []
		groups[b.tag].append(b)
	for tag in groups:
		var bs: Array = groups[tag]
		if bs.size() < 3: continue
		var ctr := Vector2.ZERO
		for b in bs: ctr += Vector2(b.x, b.y)
		ctr /= bs.size()
		bs.sort_custom(func(x, y): return atan2(x.y - ctr.y, x.x - ctr.x) < atan2(y.y - ctr.y, y.x - ctr.x))
		var r0: float = Vector2(bs[0].x, bs[0].y).distance_to(ctr)
		var step: float = TAU * maxf(r0, 4.0) / K.L2_n * 1.6
		var ghost: bool = bs[0].t < bs[0].ghost
		var al: float = 0.45 if ghost else 0.8
		for i in bs.size():
			var p0 := Vector2(bs[i].x, bs[i].y)
			var p1 := Vector2(bs[(i + 1) % bs.size()].x, bs[(i + 1) % bs.size()].y)
			if p0.distance_to(p1) > step: continue
			c.draw_line(p0, p1, Color(Color("8a6410"), al), 2.0, true)
			c.draw_line(p0, p1, Color(Color(COL), al), 1.0, true)

var boss := {
	"id": "aurelia", "name": "아우렐리아", "title": "황금룡", "color": COL, "music": "boss-aurelia",
	# 페이즈별 체력: 같은 세계의 이그나와 비슷하다 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["나를 봐", "보물 더미", "황금 숨결"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 동전 던지기, 3구역 + 보석 목걸이
	"layers": [func(g, e): aurelia_l1(g, e), func(g, e): aurelia_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"draw_back": func(c, g, e): draw_back(c, g, e),
}
