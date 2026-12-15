# 별의 도서관의 두 번째 구역 보스: 금서의 악마 아스모 (색욕). library.gd 의 more_bosses 로 이어진다 (구역마다 아스트레아와 번갈아).
# 아스트레아가 지키던 금서에 봉인돼 있던 악마. 넓은 의미의 번식욕 — 자신을 이루는 것(앎·사상·생각·존재)을 남에게 퍼뜨리고 싶어 한다.
# 컨셉은 '번식'. 잉크 방울이 멈춰 서서 세포처럼 갈라지며 불어나고(갈라질 자리·방향·때를 먼저 보인다), 글자가 줄을 따라 자신을 복제해
# 문장이 되어 퍼지며, 하트 낙인이 기체를 둘러 조여 들고, 바닥에서는 노골적인 것을 가리는 'ㅁㅁㅁ' 검열 막대가 화면을 가른다(개그).
# 번식 컨셉이지만 화면이 과밀해지지 않게, 잉크 탄은 수를 세어(K.cap) 넘치면 더 갈라지지 않는다.
# 색은 검정 + 보라 잉크 + 자홍. 이펙트는 fx/dsrl/asmo-*.js
#   잉크 분열 asmo-split, 잉크 얼룩 asmo-ink, 룬 페이지 asmo-page(사상 전파의 씨앗), 하트 낙인 asmo-brand, 입맞춤 asmo-kiss,
#   사슬 마도서 asmo-tome(바닥 연출·니힐 메아리).
# 탄 모양 blot(어미 잉크 방울: violet·pink), drop(새끼 잉크 방울: violet·pink), heart(하트: pink·violet), censor(검열 막대 'ㅁㅁㅁ': pink),
# glyph:pink(퍼지는 글자). 수치는 전부 임시값
#
# 그리기 훅(draw_fx)이 탄 이름(tag)과 표시 광선을 보고 그린다 (호스트·게스트 각자):
#   "Aw<방향×100>_<벌어짐×100>_<번호>" 갈라지기를 기다리는 잉크: 줄어드는 막 고리와, 갈라질 방향으로 부풀어 오르는 두 혹
#   "Ah<번호>_<x>_<y>" 하트 낙인: 흐린 동안 하트 탄을 잇는 자홍 선 (맨 위 오목한 곳은 비어 있다 = 빠져나갈 틈)
#   표시 광선 "x-asmo-censor": 바닥 패턴의 검열 막대 (예고 동안 점선 테와 옅은 ㅁㅁㅁ, 켜지면 검은 띠에 ㅁㅁㅁ). life 가 있어 판정이 있다
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "ff5fd0"     # 자홍 (보스 색, 예고)
const INK := "a070ff"     # 보라 잉크 (갈라질 방향 예고)
const DEEP := "1a0a26"    # 먹빛

const K := {
	# 잉크 번식 (모든 페이즈·겹·니힐 메아리가 같이 쓴다): 어미 방울이 달리다 멈춰 서서 sp_wait 초 동안 갈라질 방향에 예고선(sp_len)과
	# 줄어드는 막 고리를 보인 뒤 둘로 갈라진다. 잉크 탄(이름 "Ai…" 과 "Aw…")이 cap 개를 넘으면 더 갈라지지 않고 그대로 흘러간다
	"cap": 42, "sp_wait": 0.75, "sp_len": 24.0,
	# 1) 번식하는 잉크: 마도서에서 어미 방울 셋(맺힘 bd_t)이 기체 쪽으로 퍼져 날아가 멈추고(bd_run 초) 둘로 → 새끼가 ch_run 초 달려 멈추고 둘로 →
	#    손주 넷이 느리게 흘러간다. 갈라지는 벌어짐은 sp1(어미) · sp2(새끼, 거의 옆으로 갈라져 부채가 된다)
	"bd_iv": 3.3, "bd_first": 1.0, "bd_t": 0.45, "bd_n": 3, "bd_spread": 0.95, "bd_sp": 118.0, "bd_run": 0.62,
	"sp1": 0.55, "ch_sp": 70.0, "ch_run": 0.55, "sp2": 0.95, "fin_sp": 46.0,
	# 잉크가 뚝뚝: 드레스 자락 아래 방울이 맺혀(dr_t) 떨어진다
	"dr_iv": 0.95, "dr_t": 0.5, "dr_sp": 22.0, "dr_acc": 1.7, "dr_max": 150.0,
	# 2) 사상 전파: 룬 페이지가 씨앗 자리에 떨어지고, 씨앗에서 양쪽으로 글자가 한 자씩 자신을 복제해(pr_dt 초마다 pr_step 간격) 기울어진 문장이 된다.
	#    낱말은 pr_word 자, 낱말 사이는 pr_gap 칸 비어 있다(빠져나갈 틈). 낱말 하나는 'ㅁㅁㅁ' 검열 막대다. 다 쓰이고 pr_read 초 뒤 문장이 통째로
	#    줄과 수직으로(아래쪽) pr_sp 로 내려온다. 줄이 바뀔 때마다 기울기가 반대
	"pr_iv": 4.0, "pr_first": 0.6, "pr_step": 12.0, "pr_dt": 0.045, "pr_word": [3, 5], "pr_gap": 3, "pr_read": 0.45, "pr_sp": 38.0,
	"pr_y": [112.0, 150.0], "pr_tilt": [0.14, 0.3],
	"cp_iv": 2.6, "cp_first": 2.0, "cp_n": 3, "cp_spread": 0.32, "cp_sp": 112.0, "cp_t": 0.45,
	# 3) 매혹과 낙인: 기체 자리에 하트 낙인 — 하트 테두리를 따라 하트 탄이 맨 위 오목한 곳부터 양쪽으로 그려지고(흐림, 다 그려지면 br_t 초),
	#    한꺼번에 가운데(낙인 자리)로 끌려 들어와 지나쳐 퍼진다. 맨 위 오목한 곳(br_cleft 라디안)은 비어 있다
	"br_iv": 4.4, "br_first": 0.8, "br_n": 18, "br_s": 2.5, "br_cleft": 0.95, "br_draw": 0.6, "br_t": 1.15, "br_sp": 24.0, "br_acc": 1.5, "br_max": 120.0,
	# 유혹의 눈짓: 입맞춤과 함께 하트 부채(맺힘 wk_t)가 기체 쪽으로 살짝 끌려간다(home)
	"wk_iv": 3.4, "wk_first": 2.6, "wk_n": 5, "wk_spread": 0.7, "wk_sp": 104.0, "wk_t": 0.55, "wk_home": 0.7, "wk_home_t": 1.0,
	# 바닥(12% 아래) 금서 해방 — 전면 검열: 기체 줄(가로)·기체 칸(세로)을 번갈아 검열 막대가 가른다(예고 cs_warn, 켜짐 cs_life).
	#    막대에는 cs_gap 폭의 틈 하나 (기체에서 cs_away 넘게 떨어진 곳). 사이사이 잉크 번식(어미 둘)
	"cs_iv": 1.75, "cs_first": 1.3, "cs_warn": 0.95, "cs_life": 0.5, "cs_w": 16.0, "cs_gap": 58.0, "cs_away": 48.0,
	"fb_iv": 2.8, "fb_first": 2.2, "fb_n": 2,
	# 겹 1 번지는 얼룩(2구역부터): 기체 근처에 잉크가 떨어져 얼룩(L1_t) → 대각선 넷으로 갈라져 달리다 한 번 더 둘로
	"L1_iv": 5.4, "L1_first": 2.6, "L1_r": [44.0, 70.0], "L1_t": 0.9, "L1_sp": 52.0, "L1_run": 0.6, "L1_sp2": 0.8,
	# 겹 2 귓속말(3구역): 기체 높이 양쪽 가장자리에서 검열 막대(귓속말은 ㅁㅁㅁ)와 위아래 하트가 맺혔다(L2_t) 가로로 지나간다
	"L2_iv": 6.2, "L2_first": 4.0, "L2_t": 0.9, "L2_sp": 118.0, "L2_dy": 13.0,
}

## 마도서 자리 (그림의 사슬 마도서: 몸 왼쪽 위, 어깨 높이)
static func _book(e) -> Vector2:
	return Vector2(e.x - 15.0, e.y - 28.0)

## 얼굴(입맞춤) 자리
static func _face(e) -> Vector2:
	return Vector2(e.x + 4.0, e.y - 31.0)

static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

# ══ 잉크 번식 (공용)
## 지금 화면의 잉크 탄 수 (갈라질 탄의 수 제한)
static func ink_n(g) -> int:
	var n := 0
	for b in g.bul:
		if not b.dead and (b.tag.begins_with("Ai") or b.tag.begins_with("Aw")): n += 1
	return n

## 잉크 방울 하나: (x, y)에서 ang 쪽으로 sp 로 run 초 달린다. gens 가 비어 있지 않으면 멈춰 서서 갈라진다.
## gens: 갈라질 단계마다 [벌어짐, 새끼 빠르기, 새끼가 달리는 초] (앞에서부터 쓴다). kind: 이 방울, kid: 새끼 모양
## o.ghost 를 주면 그동안 흐리다 (맺히는 방울)
static func ink(g, x: float, y: float, ang: float, sp: float, run: float, gens: Array, kind: String, kid: String, o := {}) -> void:
	if gens.is_empty():
		var oo := {"tag": "Ai"}
		oo.merge(o, true)
		g.shoot(x, y, ang, sp, kind, oo)
		return
	var oo := {"tag": "Ai", "fuse": run, "nopop": true, "on_fuse": func(g2, b): _halt(g2, b.x, b.y, ang, gens, kind, kid)}
	oo.merge(o, true)
	g.shoot(x, y, ang, sp, kind, oo)

## 멈춘 방울: 수가 넘쳤으면 그대로 흘러가고, 아니면 sp_wait 초 동안 갈라질 두 방향에 예고선 + 막 고리(그리기 훅) → 둘로 갈라진다
static func _halt(g, x: float, y: float, ang: float, gens: Array, kind: String, kid: String) -> void:
	var gv: Array = gens[0]
	if ink_n(g) + 2 > K.cap or x < 4.0 or x > g.W - 4.0 or y < 4.0 or y > g.H - 4.0:
		g.shoot(x, y, ang, gv[1] * 0.8, kind, {"tag": "Ai", "ghost": 0.0})
		return
	var spread: float = gv[0]
	g.efx("asmo-split", x, y, {"rot": ang, "sp": 0.55 / K.sp_wait, "a": 0.95})
	for s in [-1.0, 1.0]:
		P.warn_line(g, x, y, ang + s * spread, K.sp_wait, 2.0, INK, K.sp_len)
	var rest: Array = gens.slice(1)
	var tag := "Aw%d_%d_%d" % [roundi(ang * 100.0), roundi(spread * 100.0), g.rng.randi() % 100000]
	g.shoot(x, y, ang, 0.0, kind, {"tag": tag, "ghost": 0.0, "fuse": K.sp_wait, "nopop": true, "on_fuse": func(g2, b):
		g2.sfx("pop", 0.08, 0.35, true)
		for s in [-1.0, 1.0]:
			ink(g2, b.x, b.y, ang + s * spread, gv[1], gv[2], rest, kid, kid, {"ghost": 0.08})})

# ══ 1) 번식하는 잉크
## 어미 방울 셋: 마도서에서 맺혔다가(bd_t) 기체 쪽으로 퍼져 날아간다 → 멈춰서 둘로 → 새끼도 멈춰서 둘로 → 손주가 흘러간다
static func _breed(g, e, n: int) -> void:
	g.boss_attack(e)
	var bk := _book(e)
	var tp = g.target_for(bk.x, bk.y)
	var a: float = atan2(tp.y - bk.y, tp.x - bk.x)
	e.v.bk = e.v.get("bk", 0) + 1
	var col: String = "pink" if e.v.bk % 2 == 0 else "violet"
	g.efx("asmo-ink", bk.x, bk.y + 4.0, {"a": 0.9})
	var gens := [[K.sp1, K.ch_sp, K.ch_run], [K.sp2, K.fin_sp, 0.0]]
	for i in n:
		var aa: float = a + ((float(i) / (n - 1) - 0.5) * K.bd_spread if n > 1 else 0.0)
		ink(g, bk.x, bk.y, aa, K.bd_sp, K.bd_t + K.bd_run, gens, "blot:" + col, "drop:" + col,
			{"halt": 0.001, "hold": K.bd_t, "ghost": K.bd_t})

## 잉크가 뚝뚝: 드레스 자락 아래 방울이 흐리게 맺혔다가 떨어진다 (갈라지지 않는다)
static func _drip(g, e) -> void:
	var x: float = e.x + (g.rng.randf() - 0.5) * 34.0
	g.shoot(x, e.y + 34.0, P.DOWN, K.dr_sp, "drop:violet", {"ghost": K.dr_t, "halt": 0.001, "hold": K.dr_t, "acc": K.dr_acc, "max": K.dr_max})

static func phase1(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.45) * 56.0, 74.0 + sin(e.pt * 0.9) * 6.0)
	if not e.cd.has("b"): e.cd["b"] = K.bd_first
	if P.tick(g, e, "b", K.bd_iv): _breed(g, e, K.bd_n)
	if P.tick(g, e, "d", K.dr_iv): _drip(g, e)

# ══ 2) 사상 전파
## 문장 한 줄: 씨앗(sx, sy)에서 기울기 tilt 의 줄을 따라 글자가 양쪽으로 한 자씩 자신을 복제한다. 다 쓰이고 pr_read 초 뒤 통째로 내려온다
static func _propagate(g, e) -> void:
	g.boss_attack(e)
	e.v.pk = e.v.get("pk", 0) + 1
	var tag := "Ap%d" % e.v.pk
	var sgn: float = 1.0 if e.v.pk % 2 == 0 else -1.0
	var tilt: float = sgn * lerpf(K.pr_tilt[0], K.pr_tilt[1], g.rng.randf())
	var sy: float = lerpf(K.pr_y[0], K.pr_y[1], g.rng.randf())
	var tp = g.target_for(e.x, e.y)
	var sx: float = clampf(tp.x + (g.rng.randf() - 0.5) * 120.0, 50.0, g.W - 50.0)
	var dir := Vector2(cos(tilt), sin(tilt))
	var down: float = tilt + PI / 2.0
	# 줄 위의 칸: 화면 안에 드는 것만 (씨앗이 0번)
	var lo := 0
	while true:
		var q: Vector2 = Vector2(sx, sy) + dir * (lo - 1) * K.pr_step
		if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 70.0: break
		lo -= 1
	var hi := 0
	while true:
		var q: Vector2 = Vector2(sx, sy) + dir * (hi + 1) * K.pr_step
		if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 70.0: break
		hi += 1
	# 낱말 배치: 왼쪽 끝부터 낱말(pr_word 자) · 틈(pr_gap 칸). 낱말 하나는 검열
	var slot := {}       # 칸 번호 → "g" 글자 | "c" 검열 막대 | "-" 검열 낱말의 나머지 칸
	var words: Array = []
	var i: int = lo + g.rng.randi() % 3
	while i <= hi:
		var wl: int = K.pr_word[0] + g.rng.randi() % (K.pr_word[1] - K.pr_word[0] + 1)
		words.append([i, mini(i + wl - 1, hi)])
		i += wl + K.pr_gap
	var cw: int = -1
	if words.size() >= 3: cw = 1 + g.rng.randi() % (words.size() - 2)
	for wi in words.size():
		var w0: int = words[wi][0]
		var w1: int = words[wi][1]
		for j in range(w0, w1 + 1):
			if wi == cw: slot[j] = "c" if (j - w0) % 2 == 0 else "-"
			else: slot[j] = "g"
	var span: int = maxi(-lo, hi)
	var R: float = span * K.pr_dt + K.pr_read
	# 이펙트: 룬 페이지가 씨앗 자리에 내려앉아 잉크로 스민다. 줄 전체에 옅은 점선(예고)
	g.efx("asmo-page", sx, sy, {"a": 1.0, "sp": 0.9 / maxf(R, 0.5)})
	var a0: Vector2 = Vector2(sx, sy) + dir * (lo - 0.5) * K.pr_step
	P.warn_line(g, a0.x, a0.y, tilt, R, 3.0, COL, (hi - lo + 1) * K.pr_step)
	g.sfx("tick", 0.05, 0.5, true)
	for j in slot:
		var s: String = slot[j]
		if s == "-": continue
		var st: float = absi(j) * K.pr_dt
		var q: Vector2 = Vector2(sx, sy) + dir * j * K.pr_step
		if s == "c": q += dir * K.pr_step * 0.5
		var kind: String = "censor:pink" if s == "c" else "glyph:pink"
		P.later(g, e, st, func(g2, _e2):
			g2.shoot(q.x, q.y, down, 0.0, kind, {"ghost": R - st, "tag": tag})
			if absi(j) % 4 == 2: g2.efx("asmo-split", q.x, q.y, {"sc": 0.45, "sp": 2.0, "a": 0.6}))
	P.later(g, e, R, func(g2, _e2):
		g2.morph(tag, {"sp": K.pr_sp})
		g2.sfx("pop", 0.08, 0.4, true))

## 주석 복제: 마도서에서 보랏빛 글자 셋이 맺혔다가 기체 쪽으로
static func _copy_shot(g, e) -> void:
	var bk := _book(e)
	var tp = g.target_for(bk.x, bk.y)
	var a: float = atan2(tp.y - bk.y, tp.x - bk.x)
	for i in K.cp_n:
		P.charged(g, bk.x, bk.y, a + (float(i) / (K.cp_n - 1) - 0.5) * K.cp_spread, K.cp_sp, "glyph:violet", K.cp_t, {"no_fx": i > 0})

static func phase2(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.35) * 40.0, 66.0)
	if not e.cd.has("p"): e.cd["p"] = K.pr_first
	if P.tick(g, e, "p", K.pr_iv): _propagate(g, e)
	if not e.cd.has("c"): e.cd["c"] = K.cp_first
	if P.tick(g, e, "c", K.cp_iv): _copy_shot(g, e)

# ══ 3) 매혹과 낙인
## 하트 곡선 (u 0 = 맨 위 오목한 곳, π = 아래 끝). 가운데가 대략 (0, 0)
static func _heart_pt(u: float, s: float) -> Vector2:
	var x: float = 16.0 * pow(sin(u), 3)
	var y: float = -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u)) - 1.0
	return Vector2(x, y) * s

## 하트 낙인: 기체 자리를 두른 하트 테두리에 하트 탄이 맨 위부터 양쪽으로 그려지고(흐림), 다 그려지면 한꺼번에 가운데로 끌려 들어와 지나쳐 퍼진다
static func _brand(g, e) -> void:
	g.boss_attack(e)
	e.v.hk = e.v.get("hk", 0) + 1
	var tp = g.target_for(e.x, e.y)
	var s: float = K.br_s
	var c := Vector2(clampf(tp.x, 16.0 * s + 4.0, g.W - 16.0 * s - 4.0), clampf(tp.y, 120.0, g.H - 18.0 * s))
	var tag := "Ah%d_%d_%d" % [e.v.hk, roundi(c.x), roundi(c.y)]
	var T: float = K.br_draw + K.br_t
	g.efx("asmo-brand", c.x, c.y, {"sp": 1.0 / T, "a": 1.0, "under": true})
	g.efx("asmo-kiss", _face(e).x, _face(e).y, {"a": 1.0})
	g.sfx("warn", 0.2, 0.45, true)
	var half: int = K.br_n / 2
	for i in half:
		var u: float = K.br_cleft + (PI - K.br_cleft) * float(i) / (half - 1)
		var st: float = K.br_draw * float(i) / (half - 1)
		for sd in [-1.0, 1.0]:
			var q: Vector2 = c + _heart_pt(u * sd, s)
			var a: float = (c - q).angle()
			if i == half - 1 and sd > 0.0: continue   # 아래 끝은 하나만
			P.later(g, e, st, func(g2, _e2):
				P.charged(g2, q.x, q.y, a, K.br_sp, "heart:pink", T - st, {"no_fx": true, "tag": tag, "acc": K.br_acc, "max": K.br_max}))
	P.later(g, e, T, func(g2, _e2):
		g2.efx("asmo-kiss", c.x, c.y, {"sc": 1.4, "a": 0.9})
		g2.sfx("pop", 0.08, 0.5, true))

## 유혹의 눈짓: 입맞춤과 함께 하트 부채가 맺혔다가 기체 쪽으로 살짝 끌려간다
static func _wink(g, e) -> void:
	g.boss_attack(e)
	var m := _face(e)
	g.efx("asmo-kiss", m.x, m.y - 2.0, {"a": 1.0})
	var tp = g.target_for(m.x, m.y)
	var a: float = atan2(tp.y - m.y, tp.x - m.x)
	for i in K.wk_n:
		P.charged(g, m.x, m.y, a + (float(i) / (K.wk_n - 1) - 0.5) * K.wk_spread, K.wk_sp, "heart:violet", K.wk_t,
			{"no_fx": i > 0, "home": K.wk_home, "home_t": K.wk_home_t})

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 48.0, 72.0)
	if not e.cd.has("h"): e.cd["h"] = K.br_first
	if P.tick(g, e, "h", K.br_iv): _brand(g, e)
	if not e.cd.has("w"): e.cd["w"] = K.wk_first
	if P.tick(g, e, "w", K.wk_iv): _wink(g, e)

# ══ 바닥(체력 12% 아래) · 금서 해방 — 전면 검열
## 검열 막대: 가로(기체 줄) 또는 세로(기체 칸)로 화면을 가르는 검은 띠. 틈 하나(cs_gap)는 기체에서 cs_away 넘게 떨어진 곳.
## 예고 동안 점선 테와 옅은 ㅁㅁㅁ, 켜지면 검은 띠에 ㅁㅁㅁ (그리기 훅). 광선이라 게스트에도 가고 봇도 위험으로 본다
static func _censor(g, e, vertical: bool) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var o := {"warn": K.cs_warn, "life": K.cs_life, "width": K.cs_w, "color": COL, "style": "x-asmo-censor"}
	g.sfx("warn", 0.2, 0.4, true)
	if not vertical:
		var y: float = clampf(tp.y, 130.0, g.H - 12.0)
		var gx: float = _gap_at(g, tp.x, 20.0, g.W - 20.0)
		g.beam(-12.0, y, 0.0, o.merged({"len": gx - K.cs_gap / 2.0 + 12.0}))
		g.beam(g.W + 12.0, y, PI, o.merged({"len": g.W - gx - K.cs_gap / 2.0 + 12.0}))
	else:
		var x: float = clampf(tp.x, 10.0, g.W - 10.0)
		var gy: float = _gap_at(g, tp.y, 150.0, g.H - 24.0)
		g.beam(x, 96.0, P.DOWN, o.merged({"len": gy - K.cs_gap / 2.0 - 96.0}))
		g.beam(x, g.H + 12.0, -P.DOWN, o.merged({"len": g.H + 12.0 - gy - K.cs_gap / 2.0}))

## 틈 자리: lo~hi 안에서 기체(at)로부터 cs_away 넘게 떨어진 곳
static func _gap_at(g, at: float, lo: float, hi: float) -> float:
	for _i in 8:
		var v: float = lerpf(lo + K.cs_gap / 2.0, hi - K.cs_gap / 2.0, g.rng.randf())
		if absf(v - at) > K.cs_away: return v
	return lo + K.cs_gap / 2.0 if at > (lo + hi) / 2.0 else hi - K.cs_gap / 2.0

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0, 70.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		# 이펙트: 사슬이 끊어지며 마도서가 활짝 펼쳐지고 페이지가 흩날린다. 첫 공격은 연출 뒤에
		var bk := _book(e)
		g.efx("asmo-tome", bk.x, bk.y, {"sc": 1.5, "a": 1.0})
		g.efx("asmo-ink", e.x, e.y + 30.0, {"sc": 1.8, "a": 0.9})
		g.shake = maxf(g.shake, 0.35)
		g.sfx("warn", 0.2, 0.6, true)
		e.cd["cs"] = K.cs_first
		e.cd["fb"] = K.fb_first
	if P.tick(g, e, "cs", K.cs_iv):
		e.v.cv = not e.v.get("cv", true)
		_censor(g, e, e.v.cv)
	if P.tick(g, e, "fb", K.fb_iv): _breed(g, e, K.fb_n)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
## 겹 1 · 번지는 얼룩: 기체 근처에 잉크가 떨어질 자리가 맺히고(L1_t) 얼룩이 퍼지며 대각선 넷으로 갈라져 달리다, 멈춰서 한 번 더 둘로
static func asmo_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1a"): e.cd["L1a"] = K.L1_first
	if not P.tick(g, e, "L1a", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	var a: float = g.rng.randf() * TAU
	var r: float = lerpf(K.L1_r[0], K.L1_r[1], g.rng.randf())
	var q := Vector2(clampf(tp.x + cos(a) * r, 16.0, g.W - 16.0), clampf(tp.y + sin(a) * r, 140.0, g.H - 16.0))
	g.efx("asmo-ink", q.x, q.y, {"sp": 0.6 / K.L1_t, "a": 0.9, "under": true})
	var col: String = "violet" if g.rng.randf() < 0.5 else "pink"
	P.mark(g, q.x, q.y, K.L1_t, "blot:" + col, func(g2, x, y):
		g2.efx("asmo-split", x, y, {"sc": 1.2, "a": 0.9})
		var a0: float = PI / 4.0 + (g2.rng.randf() - 0.5) * 0.4
		for i in 4:
			ink(g2, x, y, a0 + i * PI / 2.0, K.L1_sp, K.L1_run, [[K.L1_sp2, K.fin_sp, 0.0]], "drop:" + col, "drop:" + col, {"ghost": 0.1}), false)

## 겹 2 · 귓속말: 기체 높이 양쪽 가장자리에서 검열 막대(귓속말은 ㅁㅁㅁ)와 위아래 하트가 맺혔다가 가로로 지나간다. 위아래로 비키면 된다
static func asmo_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2w"): e.cd["L2w"] = K.L2_first
	if not P.tick(g, e, "L2w", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clampf(tp.y, 130.0, g.H - 20.0)
	for sd in [-1.0, 1.0]:
		var x: float = 12.0 if sd < 0.0 else g.W - 12.0
		var a: float = 0.0 if sd < 0.0 else PI
		g.efx("asmo-kiss", x, y, {"sc": 0.7, "a": 0.9, "flip": sd > 0.0})
		P.warn_line(g, x, y, a, K.L2_t, 2.0 * K.L2_dy + 8.0, COL, g.W)
		P.charged(g, x, y, a, K.L2_sp, "censor:pink", K.L2_t, {"no_fx": true})
		for dy in [-K.L2_dy, K.L2_dy]:
			P.charged(g, x, y + dy, a, K.L2_sp, "heart:pink", K.L2_t, {"no_fx": true})
	g.sfx("tick", 0.05, 0.5, true)

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자): 갈라지기를 기다리는 잉크의 막, 하트 낙인의 테두리, 검열 막대
static func draw_fx(c, g, e) -> void:
	_draw_hearts(c, g)
	for b in g.bul:
		if b.dead or not b.tag.begins_with("Aw"): continue
		_draw_split(c, g, b)
	for bm in g.beams:
		if not bm.dead and bm.style == "x-asmo-censor": _draw_censor(c, g, bm)

## 갈라지기를 기다리는 잉크: 둘레의 막 고리가 줄어들며 깜빡임이 빨라지고, 갈라질 두 방향으로 혹이 부풀어 오른다
static func _draw_split(c, g, b) -> void:
	var parts: PackedStringArray = b.tag.substr(2).split("_")
	if parts.size() < 2: return
	var ang: float = float(parts[0]) / 100.0
	var spread: float = float(parts[1]) / 100.0
	var k: float = clampf(b.t / maxf(b.fuse, 0.01), 0.0, 1.0)
	var q := Vector2(roundf(b.x), roundf(b.y))
	var col := Color(COL)
	var on: bool = sin(b.t * (10.0 + 36.0 * k)) > -0.2
	D.ring(c, q, lerpf(10.0, 4.5, k * k), col if on else Color(INK), 0.35 + 0.45 * k, 0.0, TAU, 1.0)
	for s in [-1.0, 1.0]:
		var d := Vector2.from_angle(ang + s * spread)
		var lobe: Vector2 = q + d * (2.0 + 5.0 * k)
		c.draw_circle(lobe, 1.2 + 1.6 * k, Color(Color(DEEP), 0.85))
		D.ring(c, lobe, 1.2 + 1.6 * k, Color(INK), 0.8, 0.0, TAU, 1.0)

## 하트 낙인: 흐린 동안(그려지는 중) 하트 탄을 차례로 잇는 자홍 선. 맨 위 오목한 곳은 잇지 않는다(빠져나갈 틈)
static func _draw_hearts(c, g) -> void:
	var groups := {}
	for b in g.bul:
		if b.dead or not b.tag.begins_with("Ah") or b.t >= b.ghost: continue
		if not groups.has(b.tag): groups[b.tag] = []
		groups[b.tag].append(b)
	for tag in groups:
		var parts: PackedStringArray = tag.substr(2).split("_")
		if parts.size() < 3: continue
		var cc := Vector2(float(parts[1]), float(parts[2]))
		var arr: Array = groups[tag]
		# 맨 위(오목한 곳, -π/2)에서 시계 방향 각도로 줄 세운다: 틈이 배열의 처음과 끝 사이에 온다
		arr.sort_custom(func(a, b2): return fposmod(atan2(a.y - cc.y, a.x - cc.x) + PI / 2.0, TAU) < fposmod(atan2(b2.y - cc.y, b2.x - cc.x) + PI / 2.0, TAU))
		var k: float = clampf(arr[0].t / maxf(arr[0].ghost, 0.01), 0.0, 1.0)
		var col := Color(Color(COL), 0.35 + 0.45 * k)
		for i in arr.size() - 1:
			c.draw_line(Vector2(arr[i].x, arr[i].y), Vector2(arr[i + 1].x, arr[i + 1].y), col, 1.0)
		# 가운데 낙인 점: 다 그려질 때가 가까울수록 빨리 깜빡인다
		if sin(g.time * (8.0 + 30.0 * k)) > 0.0: D.ring(c, cc, 3.0 + 2.0 * k, Color(COL), 0.8, 0.0, TAU, 1.0)

## 검열 막대: 예고 동안 점선 테 + 옅은 ㅁㅁㅁ, 켜지면 검은 띠에 자홍 테와 흰 ㅁㅁㅁ (켜지는 순간 하얗게 번쩍)
static func _draw_censor(c, g, bm) -> void:
	var w: float = bm.width
	var L: float = bm.len
	var on: bool = bm.t >= bm.warn
	var k: float = clampf(bm.t / maxf(bm.warn, 0.01), 0.0, 1.0)
	c.draw_set_transform(Vector2(bm.x, bm.y) + D.off, bm.ang, Vector2.ONE)
	var col := Color(COL)
	var h: float = w / 2.0
	if not on:
		var blink: bool = k > 0.7 and sin(bm.t * 40.0) > 0.0
		c.draw_rect(Rect2(0, -h, L, w), Color(Color(DEEP), 0.18 + 0.25 * k))
		var x := 0.0
		while x < L:
			c.draw_line(Vector2(x, -h), Vector2(minf(x + 4.0, L), -h), Color(col, 0.5 + 0.5 * k), 1.0)
			c.draw_line(Vector2(x, h), Vector2(minf(x + 4.0, L), h), Color(col, 0.5 + 0.5 * k), 1.0)
			x += 7.0
		_squares(c, L, h, Color(Color.WHITE if blink else col, 0.25 + 0.4 * k))
	else:
		var u: float = bm.t - bm.warn
		var fade: float = clampf((bm.warn + bm.life - bm.t) / 0.12, 0.0, 1.0)
		c.draw_rect(Rect2(0, -h, L, w), Color(Color("0c0610"), 0.95 * fade))
		c.draw_rect(Rect2(0, -h, L, w), Color(col, fade), false, 1.0)
		_squares(c, L, h, Color(Color("ffe8f6"), fade))
		if u < 0.1: c.draw_rect(Rect2(0, -h - 1.0, L, w + 2.0), Color(1, 1, 1, 0.8 * (1.0 - u / 0.1)))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 띠를 따라 'ㅁ' 네모 테를 줄지어
static func _squares(c, L: float, h: float, col: Color) -> void:
	var s: float = minf(h * 1.1, 6.0)
	var x := 6.0
	while x + s < L - 2.0:
		c.draw_rect(Rect2(x, -s / 2.0, s, s), col, false, 1.5)
		x += s + 5.0

var boss := {
	"id": "asmo", "name": "아스모", "title": "금서의 악마", "color": COL, "music": "boss-asmo",
	# 페이즈별 체력: 같은 세계의 아스트레아와 같다 (임시값)
	"phase_t": [20, 26, 28], "r": 15.0, "score": 5000, "rim": "8a5ad8",
	"phase_names": ["번식하는 잉크", "사상 전파", "매혹과 낙인"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 번지는 얼룩, 3구역 + 귓속말
	"layers": [func(g, e): asmo_l1(g, e), func(g, e): asmo_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
}
