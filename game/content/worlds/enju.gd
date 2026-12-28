# 저승 등불 거리의 두 번째 구역 보스: 꼬마 염라 판관 엔쥬. underworld.gd 의 more_bosses 로 이어진다 (구역마다 시오리와 번갈아).
# 몸집보다 큰 관모와 관복의 꼬마 판관. 위엄을 부리려 애쓰지만 하는 짓마다 귀여운 허세가 묻어난다.
# 판관필로 생사부에 글자를 쓰면 그 획이 탄이 되고(생사부), 업보 저울이 기체 쪽으로 기울며 무거운 추와 가벼운 혼을 쏟고(업보 저울),
# '죄(罪)' 도장이 그림자를 드리운 뒤 쾅 찍히고 판결봉이 울린다(판결). 모든 공격은 붓 획·예고 띠·흐린 탄·그림자가 먼저 보인다.
# 색: 진홍(관복·주묵) + 금(관모·금니) + 지옥불 주황. 이펙트 fx/dsrl/enju-*.js (먹 튀김 enju-ink·-gold, 도장 enju-seal,
# 판결봉 enju-gavel, 지옥불 enju-hellfire). 탄 모양 ink(먹 방울)·weight(저울추)·seal(도장)·link(사슬 고리). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "f0403a"      # 진홍 (보스 색)
const GOLD := "ffd24a"
const FIRE := "ff7a2a"     # 지옥불

const K := {
	# 1) 생사부: 글자 하나(반 크기 gl_s)를 획 순서대로 쓴다. 붓 빠르기 br_sp, 획 사이 br_gap, 탄 간격 br_step.
	#    다 쓰면 낙관(seal_at 뒤)을 찍고 rel_at 뒤 글자째 떨어지며(gl_vy) 넓어진다(gl_k: 가운데에서 멀수록 빨리 벌어짐)
	"gl_iv": 5.2, "gl_iv_l": 6.0, "gl_first": 0.8, "gl_s": 66.0, "gl_y": 178.0, "br_sp": 400.0, "br_gap": 0.1, "br_step": 12.0,
	"seal_at": 0.2, "rel_at": 0.6, "gl_vy": 50.0, "gl_k": 0.17,
	#    겹이 붙은 구역(layer_n > 0)에서는 글자 간격을 gl_iv_l 로 넓힌다 (3구역 과밀 완화)
	# 갈필 틈: dry_len 보다 긴 획은 dry_at 자리에서 방울 dry_n 개를 비운다 (글자 안을 지나갈 길)
	"dry_len": 96.0, "dry_at": 0.62, "dry_n": 2,
	# 붓끝 튀김(점): 판관필을 휙 튕겨 맺힌 주묵 방울 부채
	"dot_iv": 2.2, "dot_first": 2.6, "dot_n": 5, "dot_spread": 0.55, "dot_sp": 118.0, "dot_t": 0.42,
	# 2) 업보 저울: 저울대 반 길이 sc_l, 접시까지 sc_h, 최대 기울기 sc_tilt, 기울기 따라가는 빠르기 sc_rate
	"sc_l": 56.0, "sc_h": 24.0, "sc_y": 30.0, "sc_tilt": 0.32, "sc_rate": 2.6,
	#    무거운 접시(기체 쪽): 업보의 추가 맺혀(hv_t) 떨어져 기체 높이에 쾅 → 그 줄을 따라 지옥불이 옆으로 번진다
	"hv_iv": 2.6, "hv_first": 1.0, "hv_t": 0.75, "hv_sp": 34.0, "hv_acc": 2.4, "hv_max": 300.0, "hv_band": [70.0, 98.0, 126.0], "hv_dy": 0.045,
	#    가벼운 접시(반대쪽): 혼이 맺혀(lt_t) 팔랑이며 흘러온다
	"lt_n": 7, "lt_spread": 1.1, "lt_sp": 50.0, "lt_t": 0.6, "lt_wa": 0.32, "lt_wf": 4.0,
	#    업보의 패: 보스 둘레 금 먹 방울 고리
	"r2_iv": 1.9, "r2_n": 12, "r2_sp": 52.0, "r2_t": 0.45,
	# 3) 판결: '죄' 도장 셋이 기체를 쫓아 차례로(st_gap) 그림자를 드리우고(st_warn) 쾅. 찍힌 자리에서 도장 탄 고리
	"p3_iv": 5.2, "p3_first": 0.9, "st_n": 3, "st_gap": 0.42, "st_warn": 0.95, "st_size": 30.0, "st_ring": 14, "st_sp": 62.0,
	#    판결봉: 탕! 탕! 맺혔다 퍼지는 금 고리 둘 (반 칸 어긋남)
	"gv_at": 2.7, "gv_n": 22, "gv_sp": 56.0, "gv_t": 0.45, "gv_gap": 0.38,
	# 바닥(12% 아래) 최종 판결: 죽을 사(死)를 빨리 쓰고(fn_br), 도장 둘과 판결봉 한 번을 엇박으로
	"fn_iv": 6.0, "fn_br": 1.5, "fn_st": 2, "fn_gv_iv": 3.0, "fn_gv_n": 16, "fn_st_ring": 8,
	# 겹 1 지옥 수레바퀴(2구역부터): 기체 위쪽 줄에 불붙은 바퀴가 L1_ign 초 타오른 뒤 굴러 가며 바퀴살 끝에서 불을 흩뿌린다.
	#    1페이즈에서는 떨어지는 글자가 바퀴 줄(±L1_clr)을 지나는 동안 점화를 L1_wait 초씩 미루고 불도 쉰다
	"L1_iv": 7.6, "L1_first": 3.0, "L1_ign": 1.1, "L1_r": 20.0, "L1_v": 62.0, "L1_shot": 0.22, "L1_sp": 66.0, "L1_clr": 30.0, "L1_wait": 0.4,
	# 겹 2 저승사자 호송(3구역): 저승사자 둘이 내려와 사이에 늘어진 사슬을 던진다(ch_warn 맺힘 → 떨어짐). 쏴서 잡을 수 있다
	"L2_iv": 11.0, "L2_first": 5.0, "L2_dx": 56.0, "L2_y": 220.0, "L2_cast": 2.9, "L2_casts": 3, "ch_n": 11, "ch_sag": 26.0,
	"ch_warn": 0.85, "ch_sp": 46.0, "ch_acc": 0.8, "ch_max": 120.0,
}

# 심도 강화 (g.deep. 임시값). 강화 1(생사부): 금빛 生 은 풀리지 않고 획째로 기체 위쪽(dy)에 반 크기(sc)로 모였다가(go 초, 맞지 않음)
# 잠깐 굳은 뒤(stay) 사방으로 풀린다(k: 가운데에서 멀수록 빨리). 모일 자리는 tell 초 전에 금 고리로 보인다. 死 는 지금처럼 떨어진다.
# 강화 2(판결): 쫓아 찍는 도장의 마지막 하나는 기체가 가던 쪽으로 lead 초 앞(가장 멀리 lead_max)에 찍힌다. 발밑에서 그 자리까지 금빛 길이 먼저 보인다
const KD := {"dy": 92.0, "sc": 0.56, "go": 0.9, "stay": 0.45, "tell": 0.7, "k": 0.95, "vy": 34.0,
	"lead": 0.75, "lead_max": 84.0, "warn": 1.05}

# 글자: 상자(-1~1) 안의 획 목록. 획 = [끝 모양("s" 뾰족·"b" 뭉툭), x0, y0, x1, y1, …] (붓이 가는 순서). 획 순서가 곧 쓰는 순서
const SEI := [   # 날 생(生): 丿 一 一 丨 一
	["s", -0.28, -0.95, -0.42, -0.62, -0.75, -0.32],
	["b", -0.62, -0.42, 0.62, -0.47],
	["b", -0.5, 0.12, 0.5, 0.08],
	["b", 0.0, -0.95, 0.0, 0.82],
	["b", -0.92, 0.84, 0.92, 0.8],
]
const SHI := [   # 죽을 사(死): 一 丿 ㇇ 丶 丿 乚
	["b", -0.92, -0.86, 0.92, -0.9],
	["s", -0.28, -0.86, -0.45, -0.35, -0.88, 0.42],
	["s", -0.52, -0.36, -0.08, -0.4, -0.3, 0.2, -0.66, 0.66],
	["b", -0.58, -0.1, -0.38, 0.08],
	["s", 0.78, -0.58, 0.3, -0.16],
	["s", 0.3, -0.72, 0.3, 0.74, 0.92, 0.74, 0.92, 0.5],
]

static func _low(e) -> bool:
	return e.hp / e.mx < 0.12

# ══ 1) 생사부
## 획 하나의 점들: 붓이 가는 길을 따라 step 간격으로 (끝점 포함)
static func _samples(pts: Array, step: float) -> Array:
	var out := [pts[0]]
	var carry := 0.0
	for i in range(1, pts.size()):
		var a: Vector2 = pts[i - 1]
		var b: Vector2 = pts[i]
		var L: float = a.distance_to(b)
		var s: float = step - carry
		while s <= L:
			out.append(a.lerp(b, s / L))
			s += step
		carry = L - (s - step)
	if out[-1].distance_to(pts[-1]) > step * 0.45: out.append(pts[-1])
	return out

## 글자 쓰기: 판관필이 획 순서대로 글자를 긋는다. 붓이 지나간 자리마다 주묵(또는 금니) 방울이 흐리게 맺혀 획이 된다(판정 없음).
## 다 쓰면 오른쪽 아래에 낙관을 찍고, 글자가 통째로 풀려 아래로 떨어지며 넓어진다 (획 사이·글자 바깥이 빈틈).
## 반환: 다 쓰는 데 걸린 시간. sp 는 붓 빠르기 배율. 획 모양은 draw_strokes 가 탄 자리를 이어 그린다(양쪽에서)
## gather true (심도 강화 1): 다 쓴 글자가 떨어지는 대신 기체 쪽으로 모였다가 풀린다
static func write_glyph(g, e, glyph: Array, c: Vector2, gold: bool, sp := 1.0, gather := false) -> float:
	g.boss_attack(e, "attack")
	e.v.gk = e.v.get("gk", 0) + 1
	var kind: String = "ink:gold" if gold else "ink:red"
	var S: float = K.gl_s
	var t := 0.0
	var strokes := []
	for j in glyph.size():
		var st: Array = glyph[j]
		var pts := []
		var i := 1
		while i + 1 < st.size():
			pts.append(c + Vector2(st[i], st[i + 1]) * S)
			i += 2
		var smp: Array = _samples(pts, K.br_step)
		# 갈필(飛白): 긴 획은 꼬리 쪽 한 군데가 마른 붓으로 비어 지나갈 틈이 된다
		var L0 := 0.0
		for q in range(1, pts.size()): L0 += pts[q - 1].distance_to(pts[q])
		if L0 > K.dry_len:
			var gi := int(smp.size() * K.dry_at)
			for _r in K.dry_n: smp.remove_at(gi)
		var tag := "Eb%d_%d%s%s" % [e.v.gk, j, st[0], "g" if gold else "r"]
		strokes.append([smp, tag, t])
		var L := 0.0
		for q in range(1, pts.size()): L += pts[q - 1].distance_to(pts[q])
		t += L / (K.br_sp * sp) + K.br_gap / sp
	var done: float = t
	var rel: float = done + K.rel_at
	var at := {"q": c}   # 모일 자리 (강화 1: 풀리기 tell 초 전에 정한다)
	if gather:
		P.later(g, e, rel - KD.tell, func(g2, e2):
			var tp = g2.target_for(e2.x, e2.y)
			at.q = Vector2(clamp(tp.x, 44.0, g2.W - 44.0), clamp(tp.y - KD.dy, 150.0, g2.H - 130.0))
			g2.beam(at.q.x, at.q.y, 0.0, {"warn": KD.tell + KD.go + KD.stay, "life": 0.0, "width": 1.0, "len": 1.0, "color": GOLD, "style": "x-ej-gather", "noflash": true}))
	for s in strokes:
		var smp: Array = s[0]
		var t0: float = s[2]
		var tag: String = s[1]
		var p0: Vector2 = smp[0]
		# 이펙트: 붓이 닿는 순간 먹이 철썩 튄다
		P.later(g, e, t0, func(g2, _e2): g2.efx("enju-ink-gold" if gold else "enju-ink", p0.x, p0.y, {"sc": 0.55, "a": 0.9}))
		for q in smp.size():
			var p: Vector2 = smp[q]
			var tw: float = t0 + float(q) * K.br_step / (K.br_sp * sp)
			var v: Vector2 = Vector2(0.0, K.gl_vy) + (p - c) * K.gl_k
			var hold: float = rel - tw
			P.later(g, e, tw, func(g2, _e2):
				if gather:
					_gather_drop(g2, p, c, at, hold, kind, tag)
					return
				g2.shoot(p.x, p.y, v.angle(), v.length(), kind, {"halt": 0.001, "hold": hold, "ghost": hold, "tag": tag}))
	# 낙관: 다 쓰고 나서 글자 오른쪽 아래에 작은 '죄' 도장을 꾹 (꼬마 판관의 서명)
	var sc_p: Vector2 = c + Vector2(S * 0.95, S * 0.95)
	P.later(g, e, done + K.seal_at, func(g2, _e2): g2.efx("enju-seal", sc_p.x, sc_p.y, {"sc": 0.45, "a": 0.95}))
	# 글자가 풀린다: 획마다 가운데에서 먹이 튀며 흩어지기 시작
	P.later(g, e, rel if not gather else rel + KD.go + KD.stay, func(g2, _e2):
		if gather:
			g2.efx("enju-ink-gold", at.q.x, at.q.y, {"sc": 1.5, "a": 1.0})
			return
		for s in strokes:
			var smp2: Array = s[0]
			var m: Vector2 = smp2[smp2.size() / 2]
			g2.efx("enju-ink-gold" if gold else "enju-ink", m.x, m.y, {"sc": 0.8, "a": 0.85}))
	return rel

## 심도 강화 1 의 먹 방울 하나: 글자 자리에 맺혔다가(hold) → 획 모양 그대로 줄어들며 모일 자리로 날아가(go, 흐림) 굳고(stay) → 사방으로 풀린다
static func _gather_drop(g, p: Vector2, c: Vector2, at: Dictionary, hold: float, kind: String, tag: String) -> void:
	g.shoot(p.x, p.y, P.DOWN, 0.0, kind, {"halt": 0.001, "hold": hold + 1.0, "ghost": hold + 1.0, "fuse": hold, "nopop": true, "tag": tag,
		"on_fuse": func(g2, b):
			var to: Vector2 = at.q + (p - c) * KD.sc
			var d: Vector2 = to - Vector2(b.x, b.y)
			g2.shoot(b.x, b.y, d.angle(), d.length() / KD.go, kind, {"halt": KD.go, "hold": 9.0, "ghost": KD.go, "fuse": KD.go + KD.stay, "nopop": true,
				"tag": tag.replace("Eb", "EbM"), "on_fuse": func(g3, b2):
					var v: Vector2 = Vector2(0.0, KD.vy) + (Vector2(b2.x, b2.y) - at.q) * KD.k
					g3.shoot(b2.x, b2.y, v.angle(), v.length(), kind, {"ghost": 0.05})})})

## 붓끝 튀김: 판관필을 휙 튕겨, 보스 앞에 맺힌 주묵 방울 부채가 기체를 노린다
static func _flick(g, e) -> void:
	var a: float = P.aim(g, e)
	g.efx("enju-ink", e.x + cos(a) * 10.0, e.y + sin(a) * 10.0, {"sc": 0.5, "a": 0.9})
	P.charged_fan(g, e, a, K.dot_n, K.dot_spread, K.dot_sp, "ink:red", K.dot_t, {"no_fx": true})

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("g"): e.cd["g"] = K.gl_first
	if P.tick(g, e, "g", K.gl_iv_l if g.layer_n(e) > 0 else K.gl_iv):
		e.v.gn = e.v.get("gn", 0) + 1
		var tp = g.target_for(e.x, e.y)
		var cx: float = clamp(g.W / 2 + (tp.x - g.W / 2) * 0.5 + (g.rng.randf() - 0.5) * 40.0, 84.0, g.W - 84.0)
		var gold: bool = e.v.gn % 2 == 1
		var gather: bool = gold and g.deep(e) >= 1   # 심도 강화 1: 生 은 기체 쪽으로 모였다 풀린다
		var rel: float = write_glyph(g, e, SEI if gold else SHI, Vector2(cx, K.gl_y), gold, 1.0, gather)
		e.v.gl_rel = e.pt + rel   # 글자가 풀리는 때 (겹 1 바퀴가 글자 지나는 줄을 피한다)
		e.v.gl_m = gather
		# 쓰는 동안 엔쥬는 글자 위로 날아가 붓을 휘두른다
		e.v.pos = Vector2(cx, 70.0)
	if not e.cd.has("d"): e.cd["d"] = K.dot_first
	if P.tick(g, e, "d", K.dot_iv): _flick(g, e)

# ══ 2) 업보 저울
## 저울 기울기: 기체가 보스의 어느 쪽에 있는가 (+ 오른쪽 접시가 내려간다)
static func tilt_goal(g, e) -> float:
	var tp = g.target_for(e.x, e.y)
	return clampf((tp.x - e.x) / 70.0, -1.0, 1.0) * K.sc_tilt

static func pan_pos(e, tilt: float, side: float) -> Vector2:
	var pv := Vector2(e.x, e.y + K.sc_y)
	return pv + Vector2(cos(tilt), sin(tilt)) * side * K.sc_l + Vector2(0.0, K.sc_h)

## 떨어지는 데 걸리는 시간: 업보의 추(가속)가 접시에서 hold 초 맺힌 뒤 d 만큼 내려가는 시간 (hold 포함).
## run.gd 의 가속 규칙을 그대로 따라 센다 (맺혀 멈춘 동안에도 빠르기는 붙는다)
static func _fall_t(g, d: float, hold: float) -> float:
	var sp: float = K.hv_sp
	var y := 0.0
	var t := 0.0
	var dt: float = maxf(g.dt, 1.0 / 120.0)
	while y < d and t < 6.0:
		sp = minf(K.hv_max, sp * (1.0 + K.hv_acc * dt))
		if t >= hold: y += sp * dt
		t += dt
	return t

## 무거운 접시(기체 쪽, 내려간 쪽): 접시 위에 업보의 추가 맺히고 지옥불이 끓는다(예고: 접시 아래로 떨어질 줄 + 기체 높이의 가로 띠).
## 추가 떨어져 기체 높이에서 쾅 → 그 줄을 따라 양옆으로 지옥불 띠가 번진다 (위아래로 비키면 된다)
static func _heavy(g, e, side: float) -> void:
	g.boss_attack(e, "attack2")
	var tp = g.target_for(e.x, e.y)
	var pp: Vector2 = pan_pos(e, e.v.get("tilt", 0.0), side)
	var ly: float = clamp(tp.y, pp.y + 90.0, g.H - 26.0)
	var ft: float = _fall_t(g, ly - pp.y, K.hv_t) - K.hv_t
	g.efx("enju-hellfire", pp.x, pp.y, {"sc": 0.45, "a": 0.95})   # 이펙트: 접시의 지옥불이 확 끓는다
	P.warn_line(g, pp.x, pp.y, P.DOWN, K.hv_t, 14.0, FIRE, ly - pp.y)
	P.warn_line(g, 0.0, ly, 0.0, K.hv_t + ft, 7.0, COL, g.W)
	g.shoot(pp.x, pp.y - 2.0, P.DOWN, K.hv_sp, "weight:gold", {"halt": 0.001, "hold": K.hv_t, "ghost": K.hv_t, "acc": K.hv_acc, "max": K.hv_max,
		"fuse": K.hv_t + ft, "nopop": true, "on_fuse": func(g2, b):
			g2.efx("enju-hellfire", b.x, b.y + 6.0, {"sc": 1.0, "a": 1.0})
			g2.efx("enju-seal", b.x, b.y, {"sc": 0.5, "a": 0.6})
			g2.shake = maxf(g2.shake, 0.12)
			for sd in [-1.0, 1.0]:
				var a0: float = 0.0 if sd > 0.0 else PI
				for i in K.hv_band.size():
					for dy in [-1.0, 1.0]:
						g2.shoot(b.x + sd * 6.0, b.y, a0 + dy * K.hv_dy * sd, K.hv_band[i], "flame:orange", {"ghost": 0.1})})

## 가벼운 접시(반대쪽, 올라간 쪽): 접시에서 하얀 혼이 맺혀 팔랑이며 기체 쪽으로 흘러온다
static func _light(g, e, side: float) -> void:
	var pp: Vector2 = pan_pos(e, e.v.get("tilt", 0.0), side)
	var tp = g.target_for(pp.x, pp.y)
	var a: float = atan2(tp.y - pp.y, tp.x - pp.x)
	g.efx("efx-underworld-soulfire", pp.x, pp.y + 4.0, {"sc": 0.9, "a": 0.9})
	for i in K.lt_n:
		var aa: float = a + (float(i) / (K.lt_n - 1) - 0.5) * K.lt_spread
		P.charged(g, pp.x + cos(aa) * 6.0, pp.y - 2.0 + sin(aa) * 4.0, aa, K.lt_sp, "soul:white", K.lt_t,
			{"no_fx": true, "wa": K.lt_wa * (1.0 if i % 2 else -1.0), "wf": K.lt_wf})

static func phase2(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2 + sin(e.pt * 0.4) * 22.0, 74.0)
	e.v.tilt = move_toward(e.v.get("tilt", 0.0), tilt_goal(g, e), K.sc_rate * K.sc_tilt * g.dt)
	var t: float = e.v.tilt
	if absf(t) > 0.04: e.v.heavy = signf(t)
	var hs: float = e.v.get("heavy", 1.0)
	# 기울기가 뒤집히는 순간: 사슬이 철컥 (이펙트)
	if e.v.get("hs0", hs) != hs:
		for sd in [-1.0, 1.0]:
			var q: Vector2 = pan_pos(e, t, sd)
			g.efx("efx-pop-gold", q.x, q.y - K.sc_h * 0.5, {"sc": 0.7})
	e.v.hs0 = hs
	if not e.cd.has("h"): e.cd["h"] = K.hv_first
	if P.tick(g, e, "h", K.hv_iv):
		_heavy(g, e, hs)
		P.later(g, e, K.hv_iv * 0.5, func(g2, e2): _light(g2, e2, -e2.v.get("heavy", 1.0)))
	if P.tick(g, e, "r", K.r2_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.r2_n
		P.charged_ring(g, e.x, e.y, K.r2_n, K.r2_sp, e.v.ro, "ink:gold", K.r2_t)

# ══ 3) 판결
## '죄' 도장 하나: 기체 자리에 도장의 네모 그림자가 드리우고(st_warn, 그림자 안이 맞는 자리) 하늘에서 도장이 내려와 쾅.
## 찍힌 자리에 인주 자국과 충격파, 도장 테두리에서 도장 탄 고리가 퍼진다. 엔쥬는 찍을 때마다 반동으로 움찔한다
## ahead (심도 강화 2): 기체가 가던 쪽으로 그만큼 앞질러 찍는다. 발밑에서 찍힐 자리까지 금빛 길이 먼저 보인다
static func stamp(g, e, warn: float, ring_n: int, ahead := Vector2.ZERO) -> void:
	var tp = g.target_for(e.x, e.y)
	var x: float = clamp(tp.x + ahead.x, 20.0, g.W - 20.0)
	var y: float = clamp(tp.y + ahead.y, 150.0, g.H - 20.0)
	var s: float = K.st_size
	if ahead != Vector2.ZERO:
		var dv := Vector2(x - tp.x, y - tp.y)
		if dv.length() > s * 0.6: P.warn_line(g, tp.x, tp.y, dv.angle(), warn, 7.0, GOLD, dv.length())
		g.efx("efx-gather-gold", x, y, {"sp": 0.5 / warn, "sc": 1.5})
	g.beam(x - s / 2.0, y, 0.0, {"warn": warn, "life": 0.12, "width": s, "len": s, "color": COL})
	P.later(g, e, warn, func(g2, e2):
		g2.efx("enju-seal", x, y, {"sc": 1.15, "a": 1.0})
		g2.shake = maxf(g2.shake, 0.1)
		e2.v.bump = 1.0
		var off: float = g2.rng.randf() * TAU
		for i in ring_n:
			var a: float = off + float(i) / ring_n * TAU
			g2.shoot(x + cos(a) * s * 0.55, y + sin(a) * s * 0.55, a, K.st_sp, "seal:red", {"ghost": 0.12}))

## 기체가 가던 쪽 (심도 강화 2): 최근 0.3초의 움직임으로 lead 초 뒤의 자리를 짚는다
static func _track(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var h: Array = e.v.get("trk", [])
	h.append([e.pt, tp.x, tp.y])
	while h.size() > 1 and e.pt - h[0][0] > 0.3: h.pop_front()
	e.v.trk = h

static func _ahead(g, e) -> Vector2:
	var h: Array = e.v.get("trk", [])
	if h.size() < 2: return Vector2.ZERO
	var dt: float = h[-1][0] - h[0][0]
	if dt < 0.05: return Vector2.ZERO
	return (Vector2(h[-1][1] - h[0][1], h[-1][2] - h[0][2]) / dt * KD.lead).limit_length(KD.lead_max)

## 판결봉: 엔쥬가 판결봉을 탕! 두 번 내리친다. 맺혔다 퍼지는 금 고리 둘 (두 번째는 반 칸 어긋남)
static func gavel(g, e, n: int, times := 2) -> void:
	g.boss_attack(e, "attack3")
	for k in times:
		P.later(g, e, k * K.gv_gap, func(g2, e2):
			g2.efx("enju-gavel", e2.x, e2.y + 10.0, {"sc": 1.0 + k * 0.2})
			e2.v.bump = 0.6
			P.charged_ring(g2, e2.x, e2.y + 6.0, n, K.gv_sp, (e2.v.get("go", 0.0)) + k * PI / n, "ink:gold", K.gv_t, {"no_fx": true}))
	e.v.go = e.v.get("go", 0.0) + 0.21

## 반동: 도장·판결봉을 칠 때마다 위로 움찔했다가 돌아온다 (bump 1 → 0)
static func _bump_pos(g, e, x: float, y: float) -> void:
	var b: float = e.v.get("bump", 0.0)
	e.v.bump = maxf(0.0, b - g.dt * 5.0)
	e.v.pos = Vector2(x, y - 10.0 * b)
	e.v.move_k = 9.0

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	var tp = g.target_for(e.x, e.y)
	_bump_pos(g, e, clamp(g.W / 2 + (tp.x - g.W / 2) * 0.35, 80.0, g.W - 80.0), 76.0)
	var dp: int = g.deep(e)
	if dp >= 2: _track(g, e)
	if not e.cd.has("s"): e.cd["s"] = K.p3_first
	if P.tick(g, e, "s", K.p3_iv):
		g.boss_attack(e, "attack3")
		for i in K.st_n:
			if dp >= 2 and i == K.st_n - 1:   # 심도 강화 2: 마지막 도장은 갈 길을 앞질러 찍힌다
				P.later(g, e, i * K.st_gap, func(g2, e2): stamp(g2, e2, KD.warn, K.st_ring, _ahead(g2, e2)))
				continue
			P.later(g, e, i * K.st_gap, func(g2, e2): stamp(g2, e2, K.st_warn, K.st_ring))
		P.later(g, e, K.gv_at, func(g2, e2): gavel(g2, e2, K.gv_n))

# ══ 바닥(체력 12% 아래) · 최종 판결
static func finale(g, e) -> bool:
	if not _low(e): return false
	P.run_later(g, e)
	_bump_pos(g, e, g.W / 2, 66.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e, "attack3")
		# 이펙트: 화면 한가운데 큰 '죄' 도장이 찍히고 판결봉이 울린다 (첫 공격은 연출 뒤에)
		g.efx("enju-seal", g.W / 2, 200.0, {"sc": 2.6, "a": 1.0, "over": true})
		g.efx("enju-gavel", e.x, e.y + 10.0, {"sc": 1.6})
		g.shake = maxf(g.shake, 0.3)
		e.cd["fg"] = 1.4
		e.cd["fs"] = 1.4 + K.fn_iv * 0.5
		e.cd["fv"] = 2.2
	if P.tick(g, e, "fg", K.fn_iv):
		write_glyph(g, e, SHI, Vector2(g.W / 2, K.gl_y + 6.0), false, K.fn_br)
	if P.tick(g, e, "fs", K.fn_iv):
		for i in K.fn_st:
			P.later(g, e, i * K.st_gap, func(g2, e2): stamp(g2, e2, K.st_warn, K.fn_st_ring))
	if P.tick(g, e, "fv", K.fn_gv_iv):
		gavel(g, e, K.fn_gv_n, 1)
	return true

# ══ 구역에 따른 패턴 겹 (타이머 이름 "L…")
## 겹 1 · 지옥 수레바퀴: 기체 위쪽 줄의 화면 끝에서 바퀴가 불붙어 타오르고(L1_ign 초, 그 줄에 예고 띠) 굴러가며,
## 바퀴가 도는 대로 바퀴살 두 끝에서 지옥불을 흩뿌린다 (구르는 만큼 돌므로 불줄기가 나선으로 벌어진다). 다음 바퀴는 반대쪽에서
## 1페이즈: 떨어지는 글자(풀린 뒤 위·아래 끝이 각자 빠르기로 내려간다)가 지금 높이 y 의 줄에 걸쳐 있는가
static func _glyph_on_row(g, e, y: float) -> bool:
	if e.phase != 0 or not e.v.has("gl_rel"): return false
	var tau: float = e.pt - e.v.gl_rel
	if tau < -0.3: return false
	tau = maxf(tau, 0.0)
	var S: float = K.gl_s
	if e.v.get("gl_m", false):   # 심도 강화 1: 모인 글자는 기체 위쪽에서 풀린다. 다 흩어질 때까지 바퀴가 쉰다
		return tau < KD.go + KD.stay + 1.2
	var top: float = K.gl_y - S + (K.gl_vy - S * K.gl_k) * tau
	var bot: float = K.gl_y + S + (K.gl_vy + S * K.gl_k) * tau
	return y > top - K.L1_clr and y < bot + K.L1_clr

static func enju_l1(g, e) -> void:
	if _low(e): return
	if not e.cd.has("L1w"): e.cd["L1w"] = K.L1_first
	# 점화 미룸: 바퀴가 설 줄을 글자가 지나는 중이면 조금 뒤에 다시 본다
	if e.cd["L1w"] - g.dt <= 0.0 and not e.v.has("L1"):
		var tp0 = g.target_for(e.x, e.y)
		if _glyph_on_row(g, e, clamp(tp0.y - 78.0, 150.0, g.H - 170.0)):
			e.cd["L1w"] = K.L1_wait
			return
	if P.tick(g, e, "L1w", K.L1_iv):
		var tp = g.target_for(e.x, e.y)
		e.v.L1d = -e.v.get("L1d", -1.0)
		var dir: float = e.v.L1d
		var y: float = clamp(tp.y - 78.0, 150.0, g.H - 170.0)
		var x0: float = 18.0 if dir > 0.0 else g.W - 18.0
		g.efx("enju-hellfire", x0, y + K.L1_r, {"sc": 0.8, "a": 0.95})
		P.warn_line(g, 0.0, y, 0.0, K.L1_ign, K.L1_r * 2.0, FIRE, g.W)
		var life: float = K.L1_ign + (g.W + 40.0) / K.L1_v
		# 그림 운반 탄: 바퀴 자리 (draw_wheels 가 그린다)
		g.shoot(x0, y, 0.0 if dir > 0.0 else PI, K.L1_v, "ink:gold", {"halt": 0.001, "hold": K.L1_ign, "ghost": 99.0, "tag": "Ewh", "fuse": life, "nopop": true})
		e.v.L1 = {"t0": e.pt, "x0": x0, "y": y, "dir": dir, "life": life}
	var w = e.v.get("L1")
	if w == null: return
	var tt: float = e.pt - w.t0 - K.L1_ign
	if tt > w.life - K.L1_ign:
		e.v.erase("L1")
		return
	if tt < 0.0: return
	if not P.tick(g, e, "L1s", K.L1_shot): return
	if _glyph_on_row(g, e, w.y): return   # 글자가 바퀴 줄을 지나는 동안은 불을 쉰다
	var x: float = w.x0 + w.dir * K.L1_v * tt
	if x < -10.0 or x > g.W + 10.0: return
	var rot: float = w.dir * (x - w.x0) / K.L1_r
	for k in 2:
		var a: float = rot + k * PI
		if sin(a) < -0.35: continue
		# 진홍 불 (금니 글자 방울 ink:gold 와 구분)
		g.shoot(x + cos(a) * K.L1_r, w.y + sin(a) * K.L1_r, a, K.L1_sp, "flame:red", {"ghost": 0.1})

## 겹 2 · 저승사자 호송: 저승사자 둘이 기체 위로 내려와 사슬을 늘어뜨린다. 사슬 고리가 흐리게 맺혔다(ch_warn) 늘어진 꼴 그대로 떨어진다.
## 저승사자는 기체를 따라 자리를 옮기며 L2_casts 번 던지고 돌아간다. 하나라도 쓰러뜨리면 맺히던 사슬이 끊어진다
static func enju_l2(g, e) -> void:
	if _low(e): return
	var sj := []
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "saja": sj.append(f)
	if not e.cd.has("L2e"): e.cd["L2e"] = K.L2_first
	if sj.is_empty() and g.summon_ok() and P.tick(g, e, "L2e", K.L2_iv):
		var tp = g.target_for(e.x, e.y)
		var cx: float = clamp(tp.x, K.L2_dx + 14.0, g.W - K.L2_dx - 14.0)
		var life: float = 2.6 + K.L2_cast * K.L2_casts + 2.6
		for sd in [-1.0, 1.0]:
			g.efx("efx-underworld-soulfire", cx + sd * K.L2_dx, 14.0, {"sc": 1.3, "a": 0.9})
			var f = g.spawn_enemy("saja", cx + sd * K.L2_dx, 10.0, "hold", "underworld")
			f.v = {"by": 10.0, "ty": K.L2_y, "tx": cx + sd * K.L2_dx, "sd": sd, "life": life}
		e.cd["L2c"] = 0.05
		e.v.L2n = 0
		return
	if sj.size() < 2: return
	for f in sj:
		if absf(f.v.get("by", 0.0) - f.v.get("ty", K.L2_y)) > 4.0: return   # 자리를 잡은 뒤에 던진다
	if not P.tick(g, e, "L2c", K.L2_cast): return
	if e.v.get("L2n", 0) >= K.L2_casts: return
	e.v.L2n = e.v.get("L2n", 0) + 1
	sj.sort_custom(func(a, b): return a.x < b.x)
	_chain(g, e, sj[0], sj[1])
	# 다음 던지기 자리: 기체를 따라 옮긴다
	var tp2 = g.target_for(e.x, e.y)
	var cx2: float = clamp(tp2.x, K.L2_dx + 14.0, g.W - K.L2_dx - 14.0)
	P.later(g, e, K.ch_warn + 0.3, func(_g2, _e2):
		for f in sj:
			if not f.dead: f.v.tx = cx2 + f.v.sd * K.L2_dx)

## 사슬 던지기: 두 저승사자의 손 사이에 늘어진 사슬 고리가 흐리게 맺혔다가 그 꼴 그대로 떨어진다. 양끝 저승사자는 혼 세 갈래를 쏜다
static func _chain(g, e, a, b) -> void:
	e.v.L2k = e.v.get("L2k", 0) + 1
	var tag := "Ech%d" % e.v.L2k
	var pa := Vector2(a.x + 8.0, a.y + 6.0)
	var pb := Vector2(b.x - 8.0, b.y + 6.0)
	for i in K.ch_n:
		var u: float = float(i) / (K.ch_n - 1)
		var q: Vector2 = pa.lerp(pb, u) + Vector2(0.0, K.ch_sag * 4.0 * u * (1.0 - u))
		g.shoot(q.x, q.y, P.DOWN, K.ch_sp, "link:gold", {"halt": 0.001, "hold": K.ch_warn, "ghost": K.ch_warn, "acc": K.ch_acc, "max": K.ch_max, "tag": tag})
	for f in [a, b]:
		f.v.tag = tag
		var tp = g.target_for(f.x, f.y)
		var aa: float = atan2(tp.y - f.y, tp.x - f.x)
		for k in 3: P.charged(g, f.x, f.y + 4.0, aa + (k - 1) * 0.22, 84.0, "soul:white", K.ch_warn, {"no_fx": k != 1})

## 저승사자 한 명 (적의 fire, 호스트): 내려와 자리를 잡고 기체를 따라 옆으로 옮긴다. 수명이 다하면 위로 돌아간다
static func saja(g, e) -> void:
	if e.t > e.v.get("life", 12.0) - 2.4:
		e.v.by = e.v.get("by", 0.0) - 130.0 * g.dt
		return
	e.v.by = move_toward(e.v.get("by", 10.0), e.v.get("ty", K.L2_y), 160.0 * g.dt)
	e.x = lerp(e.x, float(e.v.get("tx", e.x)), minf(1.0, g.dt * 2.2))

## 저승사자가 쓰러지면: 혼이 흩어지고, 던지려고 맺히던 사슬이 끊어진다
static func saja_death(g, e) -> void:
	g.efx("efx-underworld-soulfire", e.x, e.y, {"sc": 1.1, "a": 0.9})
	var tag: String = e.v.get("tag", "")
	if tag == "": return
	for b in g.bul:
		if not b.dead and b.tag == tag and b.halt > 0.0:
			g.efx("efx-pop-gold", b.x, b.y, {"sc": 0.6})
			g.clear_bullet(b)

# ══ 보스가 직접 그리는 것 (보기용, 판정 없음. 호스트·게스트가 각자 그린다)
const INK_R := [Color("5a0610"), Color("e0262a"), Color("ff8a5a"), Color("ffe0c8")]
const INK_G := [Color("5a3a06"), Color("e0a820"), Color("ffe070"), Color("fff8d8")]

## 생사부의 획: 맺혀 있는 먹 방울(이름 "Eb…", 아직 멈춰 있는 탄)을 붓이 지나간 차례대로 이어 굵은 붓 획으로 그린다.
## 첫머리는 붓을 눌러 굵고, 뾰족 획(s)은 끝이 가늘게 빠지며 뭉툭 획(b)은 끝을 다시 누른다. 꼬리 쪽엔 갈필(마른 붓 자국).
## 풀리기 직전(0.4초)에는 획이 하얗게 달아오르며 깜빡인다. 지금 쓰는 획 끝에는 커다란 판관필이 붙어 있다
static func draw_strokes(c: CanvasItem, g) -> void:
	var groups := {}
	var tip = null
	for b in g.bul:
		if b.dead or b.halt <= 0.0 or not b.tag.begins_with("Eb"): continue
		if not groups.has(b.tag): groups[b.tag] = []
		groups[b.tag].append(b)
		if b.t < 0.09 and not b.tag.begins_with("EbM") and (tip == null or b.id > tip.id): tip = b
	for tag in groups:
		var bs: Array = groups[tag]
		if bs.size() < 1: continue
		bs.sort_custom(func(a, b): return a.id < b.id)
		var sharp: bool = tag[tag.length() - 2] == "s"
		var pal: Array = INK_G if tag.ends_with("g") else INK_R
		var rem: float = bs[0].halt + bs[0].hold - bs[0].t
		var hot: float = clampf(1.0 - rem / 0.4, 0.0, 1.0)
		var flick: float = hot * (0.6 + 0.4 * sin(g.time * 40.0))
		var n: int = bs.size()
		var pts := []
		var ws := []
		for i in n:
			var u: float = float(i) / maxf(1.0, n - 1.0)
			var w: float = 4.2 * (1.0 + 0.6 * exp(-u * 7.0))
			if sharp: w *= lerpf(1.0, 0.25, smoothstep(0.55, 1.0, u))
			else: w *= 1.0 + 0.4 * exp(-(1.0 - u) * 9.0)
			# 막 맺힌 끝 방울은 붓이 지나가며 번진다
			w *= clampf(bs[i].t / 0.06, 0.35, 1.0)
			pts.append(Vector2(bs[i].x, bs[i].y) + D.off)
			ws.append(w)
		# 번짐 (빛): 획을 따라 옅은 빛
		var gp := PackedVector2Array(pts)
		var gc := Color(pal[1].r * 0.28, pal[1].g * 0.28, pal[1].b * 0.28) * (1.0 + flick)
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if gp.size() > 1: c2.draw_polyline(gp, gc, 9.0, true)
			else: c2.draw_circle(gp[0], 5.0, gc))
		# 테 → 본색 → 속
		for layer in 3:
			var col: Color = pal[layer]
			if layer == 2: col = col.lerp(pal[3], flick)
			if layer == 1: col = col.lerp(pal[2], flick * 0.6)
			var k: float = [1.0 + 1.4 / maxf(ws.max(), 1.0), 1.0, 0.42][layer]
			for i in n:
				var w: float = ws[i] * k + (1.4 if layer == 0 else 0.0)
				c.draw_circle(pts[i], w * 0.5, col)
				if i > 0 and pts[i - 1].distance_to(pts[i]) < K.br_step * 1.6:
					c.draw_line(pts[i - 1], pts[i], col, (ws[i - 1] * k + ws[i] * k) * 0.5 + (1.4 if layer == 0 else 0.0))
		# 갈필: 꼬리 쪽 획 속에 마른 붓 자국 두 줄
		for i in range(maxi(1, int(n * 0.55)), n):
			if pts[i - 1].distance_to(pts[i]) >= K.br_step * 1.6:
				# 갈필 틈: 마른 붓털이 긁고 간 가는 자국만
				for s in [-0.3, 0.0, 0.3]:
					var nn2: Vector2 = (pts[i] - pts[i - 1]).normalized().orthogonal() * ws[i] * s
					c.draw_line(pts[i - 1] + nn2, pts[i] + nn2, Color(pal[1], 0.35), 0.6)
				continue
			var d: Vector2 = (pts[i] - pts[i - 1]).normalized()
			var nn := Vector2(-d.y, d.x)
			for s in [-0.28, 0.3]:
				var o: Vector2 = nn * ws[i] * s
				c.draw_line(pts[i - 1] + o, pts[i] + o, Color(pal[0], 0.75), 0.8)
	if tip != null: _brush(c, Vector2(tip.x, tip.y) + D.off, g.time)

## 판관필: 붓끝(흰 털 → 붉은 먹)이 p 에 닿고, 금 고리와 붉은 옻칠 대, 끝의 술이 오른쪽 위로 뻗는다
static func _brush(c: CanvasItem, p: Vector2, tm: float) -> void:
	var a: float = -1.05 + sin(tm * 18.0) * 0.08
	var d := Vector2(cos(a), sin(a))
	var n := Vector2(-d.y, d.x)
	# 붓털
	c.draw_colored_polygon(PackedVector2Array([p, p + d * 9.0 + n * 3.2, p + d * 11.0, p + d * 9.0 - n * 3.2]), Color("f4ecf0"))
	c.draw_colored_polygon(PackedVector2Array([p, p + d * 4.5 + n * 1.8, p + d * 4.5 - n * 1.8]), Color("c81a26"))
	# 금 고리 · 옻칠 대 · 술
	c.draw_line(p + d * 10.5, p + d * 12.5, Color("ffd24a"), 6.0)
	c.draw_line(p + d * 12.5, p + d * 34.0, Color("7a1018"), 3.6)
	c.draw_line(p + d * 12.5 + n * 0.8, p + d * 34.0 + n * 0.8, Color("c8343a"), 1.2)
	c.draw_line(p + d * 34.0, p + d * 36.0, Color("ffd24a"), 4.0)
	var tq: Vector2 = p + d * 36.5
	c.draw_line(tq, tq + Vector2(sin(tm * 5.0) * 2.0, 8.0), Color("c81a26"), 1.6)
	var gq: Vector2 = p
	D.glow.append(func(c2: CanvasItem):
		c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		c2.draw_circle(gq, 7.0, Color(0.5, 0.18, 0.1)))

## 업보 저울: 2페이즈 동안 엔쥬 아래에 뜬 금 저울. 기체가 있는 쪽으로 기울고(내려간 쪽 접시는 지옥불, 올라간 쪽은 하얀 혼),
## 접시는 세 가닥 사슬로 매달려 흔들린다. 기울기는 양쪽이 각자 기체 자리에서 구한다
static func draw_scale(c: CanvasItem, g, e) -> void:
	if e.dead or e.phase != 1 or (e.state != "fight" and e.state != "shift"): return
	var al: float = clampf(e.st / 0.8, 0.0, 1.0) if e.state == "shift" else 1.0
	# 호스트는 패턴이 쓰는 기울기 그대로, 게스트는 같은 빠르기로 기체 쪽을 따라간다
	var cur: float = e.v.get("_dt", 0.0)
	if e.v.has("tilt"): cur = e.v.tilt
	else: cur = move_toward(cur, tilt_goal(g, e) if e.state == "fight" else 0.0, K.sc_rate * K.sc_tilt / 60.0)
	e.v["_dt"] = cur
	var o: Vector2 = D.off
	var pv := Vector2(e.x, e.y + K.sc_y) + o
	var dv := Vector2(cos(cur), sin(cur))
	var gold := Color("ffd24a", al)
	var dgold := Color("8a5a10", al)
	# 받침 기둥과 꼭대기 장식(불꽃 구슬)
	c.draw_line(pv + Vector2(0, -12), pv + Vector2(0, 4), dgold, 3.0)
	c.draw_line(pv + Vector2(-0.5, -12), pv + Vector2(-0.5, 4), gold, 1.0)
	# 저울대
	c.draw_line(pv - dv * K.sc_l, pv + dv * K.sc_l, dgold, 3.4)
	c.draw_line(pv - dv * K.sc_l + Vector2(0, -0.8), pv + dv * K.sc_l + Vector2(0, -0.8), gold, 1.4)
	c.draw_circle(pv, 3.6, dgold)
	c.draw_circle(pv, 2.4, Color("ff6a2a", al))
	c.draw_circle(pv + Vector2(-0.6, -0.6), 0.9, Color(1, 1, 0.8, al))
	var heavy: float = signf(cur) if absf(cur) > 0.04 else 0.0
	for sd in [-1.0, 1.0]:
		var top: Vector2 = pv + dv * sd * K.sc_l
		var sw: float = sin(g.time * 2.2 + sd) * 1.5
		var pan: Vector2 = top + Vector2(sw, K.sc_h)
		c.draw_circle(top, 2.2, gold)
		# 사슬 세 가닥
		for k in [-1.0, 0.0, 1.0]:
			var q: Vector2 = pan + Vector2(k * 9.0, -2.0)
			for j in 6:
				var m: Vector2 = top.lerp(q, (j + 0.5) / 6.0)
				c.draw_rect(Rect2(m.x - 0.7, m.y - 1.0, 1.4, 2.0) if j % 2 else Rect2(m.x - 1.0, m.y - 0.7, 2.0, 1.4), Color("d8b060", al * 0.9))
		# 접시 (반달 그릇)
		var bowl := PackedVector2Array()
		for i in 9:
			var aa: float = PI * float(i) / 8.0
			bowl.append(pan + Vector2(cos(aa) * 12.0, sin(aa) * 5.0))
		c.draw_colored_polygon(bowl, dgold)
		c.draw_line(pan + Vector2(-12.5, 0), pan + Vector2(12.5, 0), gold, 1.6)
		# 접시에 담긴 것: 내려간 쪽 지옥불, 올라간 쪽 하얀 혼 (평형이면 둘 다 잔불)
		var hot: bool = heavy == sd
		var cold: bool = heavy == -sd
		var fl: float = 1.0 if hot else (0.5 if not cold else 0.0)
		if fl > 0.0:
			for i in 3:
				var fx: float = (i - 1) * 4.5
				var h: float = (5.0 + 3.0 * sin(g.time * 9.0 + i * 2.1)) * fl + 2.0
				c.draw_colored_polygon(PackedVector2Array([pan + Vector2(fx - 2.6, 0), pan + Vector2(fx + 2.6, 0), pan + Vector2(fx + sin(g.time * 7.0 + i) * 1.2, -h)]), Color("ff4a1a", al))
				c.draw_colored_polygon(PackedVector2Array([pan + Vector2(fx - 1.2, 0), pan + Vector2(fx + 1.2, 0), pan + Vector2(fx, -h * 0.55)]), Color("ffd070", al))
		if cold:
			var wq: Vector2 = pan + Vector2(0, -5.0 + sin(g.time * 3.0) * 1.2)
			c.draw_circle(wq, 3.2, Color("c8dcff", al * 0.85))
			c.draw_circle(wq + Vector2(0, -0.5), 1.6, Color(1, 1, 1, al))
			c.draw_line(wq + Vector2(0, -3), wq + Vector2(sin(g.time * 4.0) * 2.0, -9.0), Color("9ab8ff", al * 0.8), 1.4)
		var glc: Color = Color(0.55, 0.18, 0.05) if hot else (Color(0.2, 0.28, 0.45) if cold else Color(0.3, 0.2, 0.06))
		var gq: Vector2 = pan + Vector2(0, -3)
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_circle(gq, 13.0, glc * al))

## 도장: 판결의 네모 그림자(광선 예고, 폭·길이 st_size, 진홍) 위로 '죄' 도장이 하늘에서 내려온다. 처음엔 높이 떠 크고 흐리며,
## 내려올수록 그림자에 맞춰 작아지고 빨라지다 쾅. 인면은 진홍, 몸은 검은 옻칠, 꼭지는 금 해태
static func draw_seals(c: CanvasItem, g) -> void:
	var s: float = K.st_size
	for bm in g.beams:
		if bm.dead or bm.t >= bm.warn or absf(bm.width - s) > 0.1 or absf(bm.len - s) > 0.1: continue
		var k: float = clampf(bm.t / bm.warn, 0.0, 1.0)
		var ctr := Vector2(bm.x + s / 2.0, bm.y) + D.off
		# 그림자: 가운데부터 짙어지는 네모
		var sh: float = s * (0.55 + 0.45 * k)
		c.draw_rect(Rect2(ctr - Vector2(sh, sh) / 2.0, Vector2(sh, sh)), Color(0.05, 0.0, 0.02, 0.25 + 0.35 * k))
		var fall: float = pow(k, 2.4)
		var hgt: float = (1.0 - fall) * 130.0
		var sc: float = 1.0 + (1.0 - fall) * 0.5
		var a: float = clampf(k * 3.0, 0.0, 1.0)
		var face: float = s * 0.78 * sc
		var body_h: float = 10.0 * sc
		var q: Vector2 = ctr - Vector2(0, hgt)
		# 몸(옻칠) → 인면(진홍) → 꼭지(금 해태)
		c.draw_rect(Rect2(q.x - face * 0.42, q.y - face * 0.5 - body_h, face * 0.84, body_h), Color(0.12, 0.05, 0.06, a))
		c.draw_rect(Rect2(q.x - face * 0.42, q.y - face * 0.5 - body_h, face * 0.12, body_h), Color(0.3, 0.12, 0.12, a))
		c.draw_rect(Rect2(q.x - face / 2.0, q.y - face / 2.0, face, face * 0.22), Color("c81a26", a))
		c.draw_rect(Rect2(q.x - face / 2.0, q.y - face / 2.0, face, 1.2), Color("ff8a5a", a))
		var kn: Vector2 = q - Vector2(0, face * 0.5 + body_h + 4.0 * sc)
		c.draw_circle(kn, 4.2 * sc, Color("b07a18", a))
		c.draw_circle(kn + Vector2(-1.0, -1.0) * sc, 2.0 * sc, Color("ffd24a", a))
		c.draw_rect(Rect2(kn.x - 5.0 * sc, kn.y + 2.5 * sc, 10.0 * sc, 2.0 * sc), Color("8a5a10", a))
		# 내려꽂히기 직전: 바람 가르는 빛줄기
		if k > 0.7:
			for sx in [-1.0, 1.0]:
				D.streak(c, q + Vector2(sx * face * 0.5, -30.0), q + Vector2(sx * face * 0.5, -6.0), Color("ff6a3a"), (k - 0.7) / 0.3, 1.2)

## 지옥 수레바퀴: 그림 운반 탄("Ewh") 자리에 불붙은 바퀴를 그린다. 구른 거리만큼 돌고(굴러가는 쪽 = 탄의 방향),
## 타오르는 동안(맺힘)은 불이 점점 붙는다. 쇠 테두리 + 여덟 바퀴살 + 바퀴통, 테두리를 따라 뒤로 날리는 불꽃
static func draw_wheels(c: CanvasItem, g) -> void:
	for b in g.bul:
		if b.dead or b.tag != "Ewh": continue
		var R: float = K.L1_r
		var dir: float = 1.0 if cos(b.ang) > 0.0 else -1.0
		var ign: float = clampf(b.t / K.L1_ign, 0.0, 1.0) if b.halt > 0.0 else 1.0
		var rot: float = dir * b.x / R
		var p := Vector2(b.x, b.y) + D.off
		var iron := Color(0.3, 0.08, 0.06, 0.5 + 0.5 * ign)
		var hotc := Color("ff6a2a").lerp(Color("ffd070"), 0.5 + 0.5 * sin(g.time * 13.0))
		# 바퀴살 (달군 쇠: 검붉은 살에 주황 심)
		for i in 8:
			var a: float = rot + i * TAU / 8.0
			var d := Vector2(cos(a), sin(a))
			c.draw_line(p + d * 4.0, p + d * (R - 2.0), iron, 3.0)
			c.draw_line(p + d * 4.0, p + d * (R - 2.0), Color("ff7a2a", 0.85 * ign), 1.2)
		# 테두리: 검붉은 쇠 → 주황 불테 → 노란 심
		c.draw_arc(p, R, 0.0, TAU, 40, iron, 5.0, true)
		c.draw_arc(p, R, 0.0, TAU, 40, Color("ff5a1a", ign), 2.2, true)
		c.draw_arc(p, R - 0.4, 0.0, TAU, 40, Color(hotc, ign), 0.9, true)
		# 바퀴통 (금)
		c.draw_circle(p, 5.0, Color("8a5a10", 0.5 + 0.5 * ign))
		c.draw_circle(p, 3.2, Color("ffd24a", ign))
		c.draw_circle(p, 1.4, Color(1, 1, 0.85, ign))
		# 테두리 불꽃: 굴러가는 반대쪽(뒤)·위로 날린다
		for i in 12:
			var a2: float = rot + i * TAU / 12.0
			var q: Vector2 = p + Vector2(cos(a2), sin(a2)) * (R + 1.5)
			var fl: float = (6.0 + 4.0 * sin(g.time * 11.0 + i * 1.7)) * ign
			var tipp: Vector2 = q + Vector2(-dir * fl * 0.9, -fl)
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-2.2, 0), q + Vector2(2.2, 0), tipp]), Color("e8281a", 0.9 * ign))
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-1.2, 0), q + Vector2(1.2, 0), q.lerp(tipp, 0.6)]), Color("ffa030", ign))
			c.draw_line(q, q.lerp(tipp, 0.3), Color("fff0a0", ign), 1.0)
		# 바퀴살 끝(불을 뿌리는 두 끝)
		for k in 2:
			var a3: float = rot + k * PI
			D.dot(c, Rect2(p + Vector2(cos(a3), sin(a3)) * R - Vector2(1.5, 1.5), Vector2(3, 3)), Color("fff0a0", ign), 0.5)
		var gq: Vector2 = p
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_circle(gq, R + 10.0, Color(0.5, 0.15, 0.04) * ign))

## 저승사자의 사슬: 두 저승사자의 손 사이에 늘어진 금 사슬 (던질 사슬이 맺히는 동안엔 밝게 달아오른다)
static func draw_escort(c: CanvasItem, g) -> void:
	var sj := []
	for f in g.foes:
		if not f.dead and f.key == "saja": sj.append(f)
	if sj.size() != 2: return
	if sj[0].x > sj[1].x: sj.reverse()
	var warm := false
	for b in g.bul:
		if not b.dead and b.tag.begins_with("Ech") and b.halt > 0.0:
			warm = true
			break
	var pa := Vector2(sj[0].x + 8.0, sj[0].y + 6.0) + D.off
	var pb := Vector2(sj[1].x - 8.0, sj[1].y + 6.0) + D.off
	var n := 18
	for i in n + 1:
		var u: float = float(i) / n
		var q: Vector2 = pa.lerp(pb, u) + Vector2(0.0, K.ch_sag * 4.0 * u * (1.0 - u))
		var col := Color("ffe070") if warm and int(g.time * 14.0) % 2 == 0 else Color("b8945a")
		if i % 2: c.draw_rect(Rect2(q.x - 1.6, q.y - 0.9, 3.2, 1.8), col)
		else: c.draw_rect(Rect2(q.x - 0.9, q.y - 1.4, 1.8, 2.8), col.darkened(0.25))

## 심도 강화 1: 生 이 모일 자리. 금 고리가 조여 들고 사방에서 금빛 결이 모인다. 모인 뒤 풀리기 직전에는 하얗게 달아오른다
static func draw_gather(c: CanvasItem, g) -> void:
	for b in g.beams:
		if b.dead or b.style != "x-ej-gather": continue
		var q := Vector2(b.x, b.y)
		var gold := Color(GOLD)
		var r: float = K.gl_s * KD.sc + 9.0
		var k: float = clampf(b.t / (KD.tell + KD.go), 0.0, 1.0)
		var hot: float = clampf((b.t - KD.tell - KD.go) / KD.stay, 0.0, 1.0)
		var a: float = clampf(b.t / 0.2, 0.0, 1.0)
		D.ring(c, q, r, gold.lerp(Color.WHITE, hot), a * (0.55 + 0.45 * hot), 0.0, TAU, 1.6)
		D.ring(c, q, lerpf(r + 34.0, r, k), gold, a * 0.7, 0.0, TAU, 1.0)
		if hot <= 0.0:
			for i in 10:
				var d := Vector2.from_angle(i * TAU / 10.0 + 0.2)
				var u: float = fposmod(b.t * 1.5 + i * 0.37, 1.0)
				var p: Vector2 = q + d * lerpf(r + 40.0, r + 4.0, u)
				D.streak(c, p + d * 9.0, p, gold, a * sin(u * PI) * 0.9, 1.4)

static func draw_fx(c: CanvasItem, g, e) -> void:
	draw_gather(c, g)
	draw_scale(c, g, e)
	draw_escort(c, g)
	draw_wheels(c, g)
	draw_strokes(c, g)
	draw_seals(c, g)

var boss := {
	"id": "enju", "name": "엔쥬", "title": "꼬마 염라 판관", "color": COL, "music": "boss-enju",
	# 페이즈별 체력: 같은 세계의 시오리와 같다 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["생사부", "업보 저울", "판결"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	# 구역에 따른 겹: 2구역 지옥 수레바퀴, 3구역 + 저승사자 호송
	"layers": [func(g, e): enju_l1(g, e), func(g, e): enju_l2(g, e)],
}
