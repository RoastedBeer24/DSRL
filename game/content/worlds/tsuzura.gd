# 츠즈라 — 거미 요괴 아가씨 (요괴 세계의 두 번째 구역 보스, 조로구모). youkai.gd 의 more_bosses 로 이어진다.
# 요염한 기녀. 손끝에서 뽑은 은실을 거문고 줄처럼 튕기고, 거미집과 실 울타리로 상대를 가지고 논다.
# 모든 공격은 실(예고선, 판정 없음)이 먼저 보인다. 실이 튕길 때 마디(금 매듭)는 움직이지 않으므로 그 자리가 빈다 (빈틈의 규칙).
# 수치는 모두 임시값.
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

# 실 색: 은실, 금실 (silk 예고선 색)
const SILK := "dcd8ff"
const GOLD := "ffd86a"

const K := {
	# 1페이즈 은실 걸기: 화면을 가로지르는 실 하나 (반파 셋, 마디 둘), 이슬 탄 간격, 마디 둘레 빈 폭(반), 튕김 속도(마디 쪽 → 배 쪽)
	"th_iv": 2.8, "th_first": 0.8, "th_len": 372.0, "th_wave": 3, "th_step": 13.0, "th_knot": 13.0,
	"th_sp0": 34.0, "th_sp1": 46.0, "th_warn": 1.5, "th_bead": 0.25, "th_ghost": 0.65,
	# 금 비녀: 부채를 펼치며 맺혔다 날아가는 비녀 셋
	"pin_iv": 1.4, "pin_n": 3, "pin_spread": 0.3, "pin_sp": 128.0, "pin_t": 0.32,
	# 2페이즈 거미집: 바큇살 수, 고리 반지름(바큇살 길이의 1/3·2/3·끝), 풀려나는 시각(바깥 고리부터), 비틀림, 속도
	"web_iv": 5.2, "web_first": 1.0, "web_n": 10, "web_r": 96.0, "web_rel": [1.7, 2.15, 2.6], "web_twist": 0.35, "web_sp": 52.0,
	# 새끼 거미(진짜 적): 부르는 간격, 첫 부름, 내려오는 빠르기, 시작 높이, 수명, 올라가는 시간, 쏘는 간격·첫 발, 맺힘, 갈래, 폭, 탄속, 최대 수
	"spd_iv": 3.4, "spd_first": 2.6, "spd_sp": 92.0, "spd_top": 10.0, "spd_life": 8.0, "spd_climb": 1.3, "spd_fire": 2.2, "spd_first_shot": 0.3,
	"spd_t": 0.5, "spd_n": 5, "spd_spread": 0.55, "spd_shot": 98.0, "spd_cap": 3,
	# 3페이즈 실 감옥: 반지름, 말뚝 수, 빈 말뚝 수(틈), 맺힘, 조이는 속도, 사라지는 반지름, 실 다시 긋는 간격
	"cg_iv": 5.4, "cg_first": 1.0, "cg_r": 80.0, "cg_n": 56, "cg_gap": 8, "cg_form": 0.9, "cg_sp": 28.0, "cg_end": 12.0, "cg_redraw": 0.3,
	"cg_thread_at": 2.6, "p3_pin_iv": 2.2,
	# 바닥 천 갈래 실: 실 수, 벌어짐(반), 이슬 간격, 튕기는 간격, 쓸려 가는 속도
	"ko_iv": 5.0, "ko_first": 0.6, "ko_n": 9, "ko_half": 1.04, "ko_len": 430.0, "ko_step": 30.0, "ko_r0": 36.0,
	"ko_pluck": 1.1, "ko_dt": 0.16, "ko_sp": 40.0, "ko_ghost": 0.9,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 은실이 남아 th_re 초 뒤 반대로 한 번 더 튕긴다. 정상파라 배마다 튕기는 쪽이 엇갈린다:
# 첫 튕김에 기체 쪽으로 오지 않은 배가 둘째 튕김에 온다. 이슬 수는 그대로이고, 배마다 th_away 알에 하나는 반대쪽으로 흩어진다.
# 강화 2: 실 감옥이 조여 든 지 cg_at 초에 틈이 옆으로 옮겨 간다. cg_tell 초 전부터 옮겨 갈 자리가 금빛으로 깜빡이고, 옛 틈에는 흐린 이슬이 맺힌다.
# cg_side 옛 틈과 새 틈 사이에 남는 말뚝 수
const KD := {"th_re": 0.9, "th_blink": 0.6, "th_away": 4, "cg_at": 1.15, "cg_tell": 0.8, "cg_side": 3}

static func _low(e) -> bool:
	return e.hp / e.mx < 0.12

## 페이즈 첫 걸음: 보스 밑에 거미집이 펼쳐진다 (전환 연출). 2페이즈부터는 실 뭉치가 터지며 시작한다
static func _open(g, e, ph: int) -> void:
	if e.v.has("op"): return
	e.v.op = true
	g.efx("efx-tsuzura-web", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.0 + ph * 0.15, "a": 0.8})
	if ph > 0: g.efx("efx-tsuzura-burst", 0.0, 0.0, {"follow": e.id, "sc": 1.4})

## 금 비녀: 쥘부채를 촤락 펼치고, 부채 끝에 맺힌 비녀가 기체를 노려 날아간다
static func _pins(g, e) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	g.efx("efx-tsuzura-fan", e.x, e.y + 4.0, {"rot": a, "sc": 0.7})
	for i in K.pin_n:
		var aa: float = a + (float(i) / (K.pin_n - 1) - 0.5) * K.pin_spread
		P.charged(g, e.x + cos(aa) * 14.0, e.y + 4.0 + sin(aa) * 14.0, aa, K.pin_sp, "pin:gold", K.pin_t, {"no_fx": true})

## 은실 하나: 화면을 가로지르는 실이 한쪽 끝에서 뿜어져 나오고, 실을 따라 이슬 탄이 맺혀 매달린다.
## 실이 떨린 뒤 튕기면 이슬은 실과 수직으로(기체 쪽) 튕겨 나간다. 정상파라 배(가운데)는 빠르고 마디 쪽은 느리며, 금 매듭 자리는 비어 있다
static func thread(g, e, ym: float, tilt: float) -> void:
	g.boss_attack(e)
	e.v.tk = e.v.get("tk", 0) + 1
	var tag: String = "tz%d" % e.v.tk
	var L: float = K.th_len
	var d := Vector2(cos(tilt), sin(tilt))
	var c := Vector2(g.W / 2 + (g.rng.randf() - 0.5) * 90.0, ym)
	var left: bool = e.v.tk % 2 == 0
	var st: Vector2 = c - d * L / 2.0 if left else c + d * L / 2.0
	var ang: float = tilt if left else tilt + PI
	var dd := Vector2(cos(ang), sin(ang))
	var tp = g.target_for(c.x, c.y)
	var nrm := Vector2(-dd.y, dd.x)
	if nrm.dot(Vector2(tp.x - c.x, tp.y - c.y)) < 0.0: nrm = -nrm
	var na: float = nrm.angle()
	var T: float = K.th_warn
	var wv: int = K.th_wave
	if g.deep(e) >= 1:
		_thread2(g, e, tag, st, ang, na)
		return
	g.beam(st.x, st.y, ang, {"warn": T, "life": 0.4, "width": 1.0, "color": SILK, "len": L, "style": "silk", "wave": wv})
	# 이슬: 실이 다 뻗은 뒤 맺힌다 (흐림 → 굳어 매달림 → 깜빡 → 튕김)
	P.later(g, e, K.th_bead, func(g2, _e2):
		var s := 0.0
		while s <= L:
			var q: Vector2 = st + dd * s
			var near: float = 1e9
			for j in range(1, wv): near = minf(near, absf(s - L * j / wv))
			if near > K.th_knot and q.x > 4.0 and q.x < g2.W - 4.0 and q.y > 8.0 and q.y < g2.H - 8.0:
				var sp: float = K.th_sp0 + K.th_sp1 * absf(sin(PI * wv * s / L))
				var kind: String = "dew:silver" if int(s / K.th_step) % 3 else "dew:violet"
				g2.shoot(q.x, q.y, na, sp, kind, {"halt": 0.001, "hold": T - K.th_bead, "ghost": K.th_ghost, "tag": tag})
			s += K.th_step)
	P.later(g, e, T - 0.35, func(g2, _e2): g2.morph(tag, {"blink": 0.35}))
	# 튕기는 순간: 배마다 실밥이 튄다
	P.later(g, e, T, func(g2, _e2):
		for j in wv:
			var q: Vector2 = st + dd * (L * (j + 0.5) / wv)
			if q.x > -20.0 and q.x < g2.W + 20.0: g2.efx("efx-tsuzura-pluck", q.x, q.y, {"rot": ang})
		g2.morph(tag, {"ntag": ""}))

## 심도 강화 1 · 두 번 튕기는 은실: 실은 같은 모양으로 걸리고, 먼저 튕길 이슬은 은색, 나중에 튕길 이슬은 보라색이다.
## 첫 튕김 뒤 실이 다시 팽팽해지며(예고) 남은 이슬이 깜빡이고, 반대로 한 번 더 튕긴다. 금 매듭 자리는 두 번 다 빈다
static func _thread2(g, e, tag: String, st: Vector2, ang: float, na: float) -> void:
	var L: float = K.th_len
	var T: float = K.th_warn
	var T2: float = T + KD.th_re
	var wv: int = K.th_wave
	var dd := Vector2(cos(ang), sin(ang))
	var flip: int = (int(e.v.tk) / 2) % 2   # 먼저 튕기는 배도 번갈아
	var silk := {"life": 0.4, "width": 1.0, "color": SILK, "len": L, "style": "silk", "wave": wv}
	g.beam(st.x, st.y, ang, silk.merged({"warn": T}))
	P.later(g, e, K.th_bead, func(g2, _e2):
		var s := 0.0
		var i := 0
		while s <= L:
			var q: Vector2 = st + dd * s
			var near: float = 1e9
			for j in range(1, wv): near = minf(near, absf(s - L * j / wv))
			if near > K.th_knot and q.x > 4.0 and q.x < g2.W - 4.0 and q.y > 8.0 and q.y < g2.H - 8.0:
				var sp: float = K.th_sp0 + K.th_sp1 * absf(sin(PI * wv * s / L))
				var first: bool = (int(s / (L / wv)) + flip) % 2 == 0   # 이 배가 기체 쪽으로 튕기는 차례
				var away: bool = i % int(KD.th_away) == 1
				if away: first = not first
				g2.shoot(q.x, q.y, na + (PI if away else 0.0), sp, "dew:silver" if first else "dew:violet",
					{"halt": 0.001, "hold": (T if first else T2) - K.th_bead, "ghost": K.th_ghost, "tag": tag + ("a" if first else "b")})
			s += K.th_step
			i += 1)
	var pluck := func(g2, w: int):
		for j in wv:
			var q: Vector2 = st + dd * (L * (j + 0.5) / wv)
			if q.x > -20.0 and q.x < g2.W + 20.0: g2.efx("efx-tsuzura-pluck", q.x, q.y, {"rot": ang + (PI if (j + flip + w) % 2 else 0.0)})
	P.later(g, e, T - 0.35, func(g2, _e2): g2.morph(tag + "a", {"blink": 0.35}))
	P.later(g, e, T, func(g2, _e2):
		pluck.call(g2, 0)
		g2.beam(st.x, st.y, ang, silk.merged({"warn": KD.th_re})))   # 실이 남아 다시 팽팽해진다
	P.later(g, e, T2 - KD.th_blink, func(g2, _e2): g2.morph(tag + "b", {"blink": KD.th_blink}))
	P.later(g, e, T2, func(g2, _e2): pluck.call(g2, 1))

## 거미집: 기체 위쪽에 바큇살과 세 고리가 쳐지고, 교차점마다 이슬이 맺힌다.
## 줄이 떨리면 바깥 고리부터 차례로 풀려 바깥으로 퍼진다 (고리마다 비틀리는 쪽이 번갈아, 바큇살 사이가 빈다)
static func web(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var C := Vector2(clamp(tp.x, 70.0, g.W - 70.0), clamp(tp.y - 128.0, 140.0, 250.0))
	var n: int = K.web_n
	var R: float = K.web_r
	var off: float = g.rng.randf() * TAU / n
	var tw: float = K.web_twist * (1.0 if g.rng.randf() < 0.5 else -1.0)
	var rel: Array = K.web_rel
	g.efx("efx-tsuzura-burst", C.x, C.y, {"sc": 0.8})
	# 바큇살: 마디가 고리 자리(1/3, 2/3)에 맺힌다
	for i in n:
		var a: float = off + float(i) / n * TAU
		g.beam(C.x, C.y, a, {"warn": rel[2], "life": 0.3, "width": 1.0, "color": SILK, "len": R, "style": "silk", "wave": 3})
	for k in 3:
		var r: float = R * (k + 1) / 3.0
		var ri: int = 2 - k   # 바깥(k=2)이 먼저 풀린다
		var tr: float = rel[ri]
		var kind: String = ["dew:gold", "dew:violet", "dew:silver"][k]
		var col: String = GOLD if k == 0 else SILK
		var twist: float = tw if k % 2 == 0 else -tw
		for i in n:
			var a: float = off + float(i) / n * TAU
			var a2: float = off + float(i + 1) / n * TAU
			var q := C + Vector2(cos(a), sin(a)) * r
			var q2 := C + Vector2(cos(a2), sin(a2)) * r
			g.beam(q.x, q.y, (q2 - q).angle(), {"warn": tr, "life": 0.25, "width": 1.0, "color": col, "len": q.distance_to(q2), "style": "silk"})
			if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 8.0 or q.y > g.H - 8.0: continue
			g.shoot(q.x, q.y, a + twist, K.web_sp, kind, {"halt": 0.001, "hold": tr, "ghost": 0.9, "tag": "tzw%d" % k})
		P.later(g, e, tr - 0.3, func(g2, _e2): g2.morph("tzw%d" % k, {"blink": 0.3}))
		P.later(g, e, tr, func(g2, _e2):
			g2.efx("efx-tsuzura-pluck", C.x, C.y - r, {"sc": 0.6 + k * 0.25})
			g2.morph("tzw%d" % k, {"ntag": ""}))

## 새끼 거미 부르기: 화면 위에서 은실이 드리우고, 새끼 거미(진짜 적, 요괴 세계 enemies 의 "spiderling")가 실을 타고 내려와 매달린다.
## 쏴서 잡을 수 있다. 살아 있는 새끼 거미는 K.spd_cap 마리까지 (넘으면 부르지 않는다)
static func spider(g, e) -> void:
	var alive := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "spiderling": alive += 1
	if alive >= K.spd_cap or not g.summon_ok(): return
	var tp = g.target_for(e.x, e.y)
	e.v.sd = -e.v.get("sd", 1.0)
	var x: float = clamp(tp.x + e.v.sd * (48.0 + g.rng.randf() * 24.0), 14.0, g.W - 14.0)
	var y: float = clamp(tp.y - 150.0 - g.rng.randf() * 40.0, 110.0, 230.0)
	g.efx("efx-tsuzura-pluck", x, 12.0, {"rot": P.DOWN, "sc": 0.7})   # 이펙트: 실을 뽑아 내리는 순간
	var f = g.spawn_enemy("spiderling", x, K.spd_top, "hold", "youkai")
	f.v = {"by": K.spd_top, "hy": y, "life": K.spd_life}
	f.cd["a"] = K.spd_first_shot

## 새끼 거미 한 마리 (적의 fire, 호스트만): 내려와 매달리고 → 노린 실탄 다섯 갈래를 맺었다 쏘기를 되풀이 → 수명이 다하면 실을 타고 올라가 사라진다
static func spiderling(g, e) -> void:
	var hy: float = e.v.get("hy", 150.0)
	if e.t > e.v.get("life", K.spd_life) - K.spd_climb:
		e.v.by = e.v.get("by", hy) - K.spd_sp * 1.4 * g.dt
		return
	if e.v.get("by", hy) < hy:
		e.v.by = minf(hy, e.v.by + K.spd_sp * g.dt)
		return
	if P.tick(g, e, "a", K.spd_fire):
		var tp = g.target_for(e.x, e.y)
		var a: float = atan2(tp.y - e.y, tp.x - e.x)
		for i in K.spd_n:
			P.charged(g, e.x, e.y + 3.0, a + (float(i) / (K.spd_n - 1) - 0.5) * K.spd_spread, K.spd_shot, "rice:violet", K.spd_t, {"no_fx": i != 2})

## 새끼 거미의 실 (보기용): 화면 위에서 매달린 새끼 거미까지 은실을 긋는다. 게스트도 적 목록이 있으니 같이 보인다
static func draw_threads(c: CanvasItem, g) -> void:
	for f in g.foes:
		if f.dead or f.boss or f.key != "spiderling": continue
		var a := Vector2(f.x, -2.0)
		var b := Vector2(f.x, f.y - 7.0)
		c.draw_line(a + D.off, b + D.off, Color(SILK, 0.55), 1.0)
		D.streak(c, a, b, Color(SILK), 0.35, 1.0)

## 실 감옥: 기체 둘레에 말뚝(이슬)이 둥글게 맺히고 은실 울타리가 쳐진다. 한 곳만 비어 있고(틈), 울타리는 가운데로 조여 와 사라진다.
## 틈은 화면 안쪽을 향한다. 울타리 실은 조여 오는 말뚝을 따라 다시 그어진다
static func cage(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var R: float = K.cg_r
	var C := Vector2(clamp(tp.x, R + 4.0, g.W - R - 4.0), clamp(tp.y, 150.0, g.H - R - 6.0))
	var n: int = K.cg_n
	var to_mid: float = atan2(g.H * 0.55 - C.y, g.W / 2 - C.x)
	var ga: float = to_mid + (g.rng.randf() - 0.5) * 1.6
	var g0: int = int(round(fposmod(ga, TAU) / TAU * n)) - K.cg_gap / 2
	var gap := {}
	for i in K.cg_gap: gap[posmod(g0 + i, n)] = true
	var form: float = K.cg_form
	var vk: float = K.cg_sp * (1.0 + g.dep.bspd)   # 심도에서 빨라진 이슬의 실제 빠르기 (실과 말뚝, 끝나는 때를 거기 맞춘다)
	var life: float = (R - K.cg_end) / vk
	if g.deep(e) >= 2:
		_cage2(g, e, C, gap, g0, ga, to_mid)
		return
	for i in n:
		if gap.has(i): continue
		var a: float = float(i) / n * TAU
		var q := C + Vector2(cos(a), sin(a)) * R
		g.shoot(q.x, q.y, a + PI, K.cg_sp, "dew:violet" if i % 4 else "dew:gold", {"halt": 0.001, "hold": form, "ghost": form, "fuse": form + life})
	# 틈: 금빛이 반짝인다
	var gq := C + Vector2(cos(ga), sin(ga)) * R
	g.efx("efx-gather-gold", gq.x, gq.y, {"sp": 0.6})
	# 울타리 실: 말뚝 넷마다 한 줄. 처음엔 뿜어져 나오고, 조이는 동안 짧게 다시 그어진다
	_fence(g, C, R, n, gap, form, form >= 0.5)
	var tt: float = form
	while tt < form + life - 0.2:
		var rr: float = R - (tt - form) * vk
		P.later(g, e, tt, func(g2, _e2): _fence(g2, C, rr, n, gap, K.cg_redraw + 0.04, false))
		tt += K.cg_redraw

## 심도 강화 2 · 틈이 옮겨 가는 감옥: 울타리가 조여 드는 중 옆자리 말뚝이 금빛으로 깜빡이면(금 매듭) 틈이 그리로 옮겨 간다.
## 옛 틈에는 흐린 이슬이 맺혔다가 틈이 옮겨 가는 순간 굳는다. 새 틈도 말뚝 수(폭)는 같다. 옮겨 가는 쪽은 화면 안쪽
static func _cage2(g, e, C: Vector2, gap: Dictionary, g0: int, ga: float, to_mid: float) -> void:
	var R: float = K.cg_r
	var n: int = K.cg_n
	var form: float = K.cg_form
	var vk: float = K.cg_sp * (1.0 + g.dep.bspd)   # 심도에서 빨라진 이슬의 실제 빠르기 (실과 말뚝, 끝나는 때를 거기 맞춘다)
	var life: float = (R - K.cg_end) / vk
	var dir: int = 1 if angle_difference(ga, to_mid) >= 0.0 else -1
	var hop: int = dir * (int(K.cg_gap) + int(KD.cg_side))
	var ng := {}
	for i in K.cg_gap: ng[posmod(g0 + hop + i, n)] = true
	var na: float = ga + float(hop) / n * TAU
	var ts: float = form + KD.cg_at        # 틈이 옮겨 가는 때
	var tn: float = ts - KD.cg_tell        # 금빛 예고가 시작되는 때
	e.v.cgk = e.v.get("cgk", 0) + 1
	var tag: String = "tzg%d" % e.v.cgk
	for i in n:
		if gap.has(i): continue
		var a: float = float(i) / n * TAU
		var q := C + Vector2(cos(a), sin(a)) * R
		var o := {"halt": 0.001, "hold": form, "ghost": form, "fuse": form + life}
		if ng.has(i):
			o.fuse = ts
			o["tag"] = tag
			o["nopop"] = true   # 여럿이 한꺼번에 터져 뿌옇게 가리지 않게 (아래 실 튕김이 대신한다)
		g.shoot(q.x, q.y, a + PI, K.cg_sp, "dew:violet" if i % 4 else "dew:gold", o)
	var gq := C + Vector2(cos(ga), sin(ga)) * R
	g.efx("efx-gather-gold", gq.x, gq.y, {"sp": 0.6})
	P.later(g, e, tn, func(g2, _e2):
		# 금 매듭: 새 틈이 될 말뚝이 금빛으로 깜빡이고, 옛 틈에 흐린 이슬이 맺혀 함께 조여 든다
		g2.morph(tag, {"kind": "dew:gold"})
		g2.morph(tag, {"blink": KD.cg_tell})
		var r: float = R - (tn - form) * vk
		var r2: float = R - (ts - form) * vk
		var mid := C + Vector2(cos(na), sin(na)) * r2
		g2.efx("efx-gather-gold", mid.x, mid.y, {"sp": 0.5 / KD.cg_tell, "sc": 1.3})
		for i in gap:
			var a: float = float(i) / n * TAU
			g2.shoot(C.x + cos(a) * r, C.y + sin(a) * r, a + PI, K.cg_sp, "dew:violet", {"ghost": KD.cg_tell, "fuse": form + life - tn}))
	P.later(g, e, ts, func(g2, _e2):
		var r2: float = R - (ts - form) * vk
		for d in [-0.3, 0.0, 0.3]: g2.efx("efx-tsuzura-pluck", C.x + cos(na + d) * r2, C.y + sin(na + d) * r2, {"rot": na + d, "sc": 0.7}))   # 이펙트: 매듭이 풀리며 틈이 열린다
	_fence(g, C, R, n, gap, form, form >= 0.5)
	var tt: float = form
	while tt < form + life - 0.2:
		var rr: float = R - (tt - form) * vk
		var at: float = tt
		P.later(g, e, tt, func(g2, _e2): _fence(g2, C, rr, n, gap if at < ts else ng, K.cg_redraw + 0.04, false, ng if at >= tn and at < ts else {}))
		tt += K.cg_redraw

## gold 에 든 말뚝에 걸친 실은 금실로 긋는다 (틈이 옮겨 갈 자리 예고)
static func _fence(g, C: Vector2, r: float, n: int, gap: Dictionary, warn: float, first: bool, gold := {}) -> void:
	var i := 0
	while i < n:
		var j: int = i + 4
		var skip := false
		var col := SILK
		for k in range(i, j + 1):
			if gap.has(posmod(k, n)): skip = true
			if gold.has(posmod(k, n)): col = GOLD
		if not skip:
			var a: float = float(i) / n * TAU
			var a2: float = float(j) / n * TAU
			var q := C + Vector2(cos(a), sin(a)) * r
			var q2 := C + Vector2(cos(a2), sin(a2)) * r
			g.beam(q.x, q.y, (q2 - q).angle(), {"warn": warn, "life": 0.2 if first else 0.0, "width": 1.0, "color": col, "len": q.distance_to(q2), "style": "silk"})
		i += 4

## 바닥(체력 12% 아래) · 천 갈래 실: 보스 손끝에서 아홉 갈래 실이 부챗살처럼 화면 아래로 드리우고, 실마다 이슬이 맺힌다.
## 거문고를 타듯 한 줄씩 차례로 튕기면 이슬이 다음 줄 쪽으로 쓸려 간다. 한 줄은 비어 있어 그 길이 함께 흘러간다 (튕기는 차례는 번갈아 반대로)
static func koto(g, e) -> void:
	g.boss_attack(e)
	e.v.kk = e.v.get("kk", 0) + 1
	var rev: bool = e.v.kk % 2 == 0
	var n: int = K.ko_n
	var sk: int = 1 + g.rng.randi() % (n - 2)
	var o := Vector2(e.x, e.y + 6.0)
	g.efx("efx-tsuzura-fan", e.x, e.y + 2.0, {"rot": P.DOWN, "sc": 1.3})
	for i in n:
		var a: float = P.DOWN + (float(i) / (n - 1) - 0.5) * 2.0 * K.ko_half
		var ord: int = (n - 1 - i) if rev else i
		var tp: float = K.ko_pluck + ord * K.ko_dt
		var col: String = GOLD if i == sk else SILK
		g.beam(o.x, o.y, a, {"warn": tp, "life": 0.35, "width": 1.0, "color": col, "len": K.ko_len, "style": "silk", "wave": 0 if i == sk else 1})
		if i == sk: continue
		# 쓸려 가는 쪽: 튕기는 차례를 따라 (rev 면 반대로)
		var fa: float = a + (PI / 2 if not rev else -PI / 2)
		var r: float = K.ko_r0
		var kind: String = "dew:violet" if i % 2 else "dew:silver"
		while r < K.ko_len:
			var q: Vector2 = o + Vector2(cos(a), sin(a)) * r
			if q.x > 4.0 and q.x < g.W - 4.0 and q.y < g.H - 6.0:
				g.shoot(q.x, q.y, fa, K.ko_sp, kind, {"halt": 0.001, "hold": tp, "ghost": K.ko_ghost})
			r += K.ko_step
		P.later(g, e, tp, func(g2, _e2):
			var q2: Vector2 = o + Vector2(cos(a), sin(a)) * 200.0
			g2.efx("efx-tsuzura-pluck", q2.x, q2.y, {"rot": a, "a": 0.7}))

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
const KL := {
	"co_iv": 5.6, "co_first": 2.0, "co_sp": 110.0, "co_hang": 1.0, "co_n": 8, "co_bsp": 42.0, "co_av": 0.55,
	"fa_iv": 6.4, "fa_first": 3.9, "fa_ribs": 7, "fa_half": 0.75, "fa_rs": [18.0, 30.0, 42.0, 54.0], "fa_k": 1.6, "fa_t": 0.8,
}

## 겹 1 · 고치 매달기: 기체 옆 위쪽으로 실이 드리우고, 은빛 고치가 내려와 매달려 떨다가(깜빡) 터진다.
## 새끼 거미 여덟이 바람개비처럼 휘며 기어 나간다 (번갈아 반대로 휜다)
static func tsuzura_l1(g, e) -> void:
	if _low(e): return
	P.run_later(g, e)
	if not e.cd.has("L1c"): e.cd["L1c"] = KL.co_first
	if not P.tick(g, e, "L1c", KL.co_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var x: float = clamp(tp.x + e.v.L1s * (62.0 + g.rng.randf() * 30.0), 20.0, g.W - 20.0)
	var y: float = clamp(tp.y - 62.0 - g.rng.randf() * 40.0, 110.0, g.H - 100.0)
	var wt := 0.5
	var fall: float = (y + 8.0) / KL.co_sp
	var fuse: float = fall + KL.co_hang
	var sd: float = e.v.L1s
	g.beam(x, -8.0, P.DOWN, {"warn": wt + fuse, "life": 0.25, "width": 1.0, "color": GOLD, "len": y + 8.0, "style": "silk"})
	var pop := func(g3, b):
		g3.efx("efx-tsuzura-burst", b.x, b.y, {"sc": 1.1})
		var off: float = g3.rng.randf() * TAU
		for i in KL.co_n:
			g3.shoot(b.x, b.y, off + float(i) / KL.co_n * TAU, KL.co_bsp, "spider:violet", {"av": KL.co_av * sd})
	P.later(g, e, wt, func(g2, _e2):
		g2.shoot(x, -8.0, P.DOWN, KL.co_sp, "cocoon:silver", {"halt": fall, "hold": 9.0, "fuse": fuse, "tag": "L1co", "on_fuse": pop}))
	P.later(g, e, wt + fuse - 0.4, func(g2, _e2): g2.morph("L1co", {"blink": 0.4}))

## 겹 2 · 금 부채 펼치기: 보스가 쥘부채를 한쪽 아래로 촤락 펼치면 부챗살마다 금 이슬이 맺히고,
## 부채 모양 그대로 커지며 퍼진다(바깥 이슬이 빠르다). 부채는 화면 절반만 덮고 좌우를 번갈아 편다. 부챗살 사이가 빈다
static func tsuzura_l2(g, e) -> void:
	if _low(e): return
	P.run_later(g, e)
	if not e.cd.has("L2f"): e.cd["L2f"] = KL.fa_first
	if not P.tick(g, e, "L2f", KL.fa_iv): return
	e.v.L2s = -e.v.get("L2s", 1.0)
	var ac: float = P.DOWN + e.v.L2s * 0.62
	g.efx("efx-tsuzura-fan", e.x, e.y + 4.0, {"rot": ac, "sc": 1.2})
	var nr: int = KL.fa_ribs
	for i in nr:
		var a: float = ac + (float(i) / (nr - 1) - 0.5) * 2.0 * KL.fa_half
		for r in KL.fa_rs:
			P.charged(g, e.x + cos(a) * r, e.y + 4.0 + sin(a) * r, a, r * KL.fa_k, "dew:gold", KL.fa_t + i * 0.03, {"no_fx": true})

var boss := {
	"id": "tsuzura", "name": "츠즈라", "title": "거미 요괴 아가씨", "color": "c070ff", "music": "boss-tsuzura", "rim": "b890d8",
	# 페이즈별 체력: 같은 자리(요괴 구역 보스)의 쿠로하와 같게 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["은실 걸기", "거미집", "실 감옥"],
	"phases": [
		# 1) 은실 걸기: 기체 위쪽을 가로지르는 실이 번갈아 기울고, 사이사이 금 비녀
		func(g, e):
			P.run_later(g, e)
			_open(g, e, 0)
			if not e.cd.has("t"): e.cd["t"] = K.th_first
			if P.tick(g, e, "t", K.th_iv):
				var tp = g.target_for(e.x, e.y)
				e.v.tl = -e.v.get("tl", 1.0)
				thread(g, e, clamp(tp.y - 80.0 - g.rng.randf() * 30.0, 120.0, g.H - 140.0), e.v.tl * (0.12 + g.rng.randf() * 0.18))
			if P.tick(g, e, "p", K.pin_iv): _pins(g, e),
		# 2) 거미집 + 실을 타고 내려오는 새끼 거미
		func(g, e):
			P.run_later(g, e)
			_open(g, e, 1)
			if not e.cd.has("w"): e.cd["w"] = K.web_first
			if P.tick(g, e, "w", K.web_iv): web(g, e)
			if not e.cd.has("s"): e.cd["s"] = K.spd_first
			if P.tick(g, e, "s", K.spd_iv): spider(g, e),
		# 3) 실 감옥: 기체를 가두는 울타리가 조여 오고, 울타리가 닫힌 뒤 은실이 튕긴다 + 금 비녀. 바닥에서는 천 갈래 실
		func(g, e):
			P.run_later(g, e)
			_open(g, e, 2)
			if _low(e):
				e.v.pos = Vector2(g.W / 2, 76.0)
				if not e.cd.has("k"): e.cd["k"] = K.ko_first
				if P.tick(g, e, "k", K.ko_iv): koto(g, e)
				return
			if not e.cd.has("c"): e.cd["c"] = K.cg_first
			if P.tick(g, e, "c", K.cg_iv):
				cage(g, e)
				P.later(g, e, K.cg_thread_at, func(g2, e2):
					var tp = g2.target_for(e2.x, e2.y)
					e2.v.tl = -e2.v.get("tl", 1.0)
					thread(g2, e2, clamp(tp.y - 90.0, 120.0, g2.H - 140.0), e2.v.tl * 0.2))
			if P.tick(g, e, "p", K.p3_pin_iv): _pins(g, e),
	],
	# 구역에 따른 겹: 2구역 고치 매달기, 3구역 + 금 부채 펼치기
	"layers": [func(g, e): tsuzura_l1(g, e), func(g, e): tsuzura_l2(g, e)],
	# 보기용: 새끼 거미가 매달린 은실
	"draw": func(c, g, _e): draw_threads(c, g),
}
