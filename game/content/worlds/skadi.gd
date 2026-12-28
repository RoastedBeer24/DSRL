# 오로라 빙하 성채의 두 번째 구역 보스: 설원의 사냥꾼 스카디 (GDD 3.6). aurora.gd 의 more_bosses 로 이어진다.
# 사냥: 조준경이 기체를 따라오다 잠기면 저격 화살이 그 자리에 꽂히고, 흰 늑대 졸개들이 가장자리에서 예고한 길로 돌진하며,
# 미리 표시된 자리에 덫(쏴서 부술 수 있다)을 놓고, 하늘로 쏘아 올린 화살이 표시된 자리에 쏟아진다.
# 색은 흰색·남색·얼음 하늘색. 이펙트는 fx/dsrl/skadi-*.js
#   늑대 skadi-wolf(달리는 옆모습, 그림은 보스 그리기가 늑대 졸개 자리에), 잠김 표적 skadi-lock(니힐 메아리 -nihil),
#   얼음꽃 skadi-bloom(화살이 꽂힌 자리), 덫 skadi-trap(벌린 이빨), 덫이 닫힘 skadi-snap, 발자국 skadi-paw,
#   늑대 울음 skadi-howl, 화살비 표적 skadi-mark, 하늘로 쏘아 올림 skadi-volley.
# 탄 모양 arrow(얼음 화살: white·cyan). 조준경(따라오는 동안)·잠긴 표적·덫은 보스 그리기(draw_fx)가 직접 그린다. 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const T_CHAIN = preload("res://assets/bullets/chain-cyan.png")

const COL := "b8e6ff"     # 얼음 하늘색 (보스 색, 조준선)
const NAVY := "34489a"    # 남색 (테두리)
const SNOW := "f2f8ff"    # 흰 눈 (늑대·덫 예고)

const K := {
	# 1) 조준: 조준경이 기체를 따라오며 조여 들고(sc_follow) → 그 자리에 잠겨 활에서 조준선(sc_hold) → 저격 화살(sn_sp)이 꽂혀 얼음꽃(bl_n 발).
	#    잠긴 뒤 표적을 벗어나면 된다. 저격 사이 박자에 견제 사격 부채(fn_*). 스카디는 저격마다 자리를 옮긴다
	"sc_iv": 2.5, "sc_first": 0.8, "sc_follow": 1.05, "sc_hold": 0.55, "sn_sp": 560.0, "bl_n": 8, "bl_sp": 50.0,
	"fn_iv": 2.5, "fn_first": 3.0, "fn_n": 5, "fn_spread": 0.75, "fn_sp": 118.0, "fn_t": 0.4,
	# 2) 늑대몰이: 울음·발자국·들어올 길 예고(dr_warn) → 흰 늑대 졸개 dr_n 마리가 가장자리 자리(양옆, 셋째는 위)로 뛰어든다(wd_in).
	#    늑대마다 차례로(wd_gap) 기체 쪽 돌진로를 예고(wd_aim)하고 그 길로 곧게 돌진(wd_sp)한다. 화면 밖으로 나가면 나간 가장자리에서
	#    잠깐 쉬고(wd_rest) 다시 예고 → 돌진, wd_runs 번까지. 몸에 닿으면 맞는다. 쏴서 잡을 수 있다(aurora.gd 의 skadiwolf).
	#    스카디는 늑대가 달리는 사이 화살 줄(ca_*)
	"dr_iv": 7.0, "dr_first": 0.6, "dr_warn": 0.9, "dr_n": 3, "wd_in": 0.55, "wd_gap": 0.55, "wd_aim": 0.85, "wd_sp": 300.0,
	"wd_runs": 2, "wd_rest": 0.35, "wd_w": 26.0,
	"ca_at": [2.4], "ca_t": 0.8, "ca_n": 4, "ca_gap": 0.07, "ca_sp": 240.0,
	"r2_iv": 3.0, "r2_n": 12, "r2_sp": 50.0,
	# 3) 덫과 화살비: 기체 둘레 tr_dist 에 덫 자리가 표시되고(tr_mark) 덫이 떨어져 걸린다(tr_arm). 걸린 덫에 tr_r 안으로 다가가면
	#    이빨이 닫히고 tr_snap 뒤 얼음 조각 고리. 덫은 tr_life 뒤 저절로 닫힌다(그 전 tr_warn 초 떨린다).
	#    덫은 졸개(aurora.gd 의 skaditrap)라 쏴서 부술 수 있다. 부서진 덫은 닫히지 않는다(조각 고리 없음). 몸에 닿아도 맞지 않는다.
	#    화살비: 하늘로 쏘아 올린 화살이 표시된 자리(기체 자리와 양옆) 셋에 ar_t 뒤 쏟아진다
	"tr_iv": 5.6, "tr_first": 0.6, "tr_n": 4, "tr_mark": 0.8, "tr_arm": 0.45, "tr_life": 5.2, "tr_r": 19.0, "tr_dist": 60.0,
	"tr_snap": 0.32, "tr_rn": 8, "tr_rsp": 48.0, "tr_warn": 0.75, "tr_step": 0.22,
	"ar_iv": 3.1, "ar_first": 2.2, "ar_t": 1.15, "ar_sp": 520.0, "ar_dx": 54.0, "ar_r": 14.0, "ar_n": 5, "ar_rsp": 40.0,
	"r3_iv": 3.6, "r3_n": 10, "r3_sp": 46.0,
	# 바닥(12% 아래) 마지막 사냥: 조준경 셋이 fs_gap 간격으로 차례로 잠긴다 + 기체 자리 화살비 + 화살 고리
	"fs_iv": 3.3, "fs_gap": 0.42, "fs_follow": 0.9, "fs_hold": 0.45, "fs_bn": 6,
	"fa_iv": 3.0, "fa_first": 1.9, "fr_iv": 2.6, "fr_n": 14, "fr_sp": 44.0,
	# 겹 1 눈 속의 발자국(2구역부터): 보이지 않는 늑대가 기체 위(또는 아래) L1_dy 를 가로질러 달리며 발자국(L1_dx 간격)을 남기고,
	#    발자국마다 L1_t 뒤 얼음 조각이 위아래로 튄다. 겹 2 앞질러 쏘기(3구역): 기체가 가는 쪽 L2_lead 초 앞에 표적 → 저격
	"L1_iv": 5.8, "L1_first": 2.6, "L1_dy": 44.0, "L1_dx": 26.0, "L1_step": 0.04, "L1_t": 0.9, "L1_sp": 44.0,
	"L2_iv": 6.4, "L2_first": 3.8, "L2_lead": 0.8, "L2_t": 0.95, "L2_bn": 6,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 덫들이 사슬로 이어져 있다. 하나가 닫히면 link 초 뒤 옆 덫이 이어 닫힌다. 아무도 안 밟아도 걸린 지 life 초 뒤 첫 덫부터 차례로.
# 강화 2: 저격 화살이 표적을 지나 벽(옆·아래)에 한 번 튕겨 len 까지 더 난다. 튕긴 길까지 조준선(hold 초). 얼음꽃 조각은 표적과 끝에 나눠 핀다
const SD := {"life": 3.2, "link": 0.65, "hold": 0.75, "len": 250.0, "wall": 5.0}

## 활 자리 (보스 그림의 활 손잡이: 몸 오른쪽)
static func _bow(e) -> Vector2:
	return Vector2(e.x + 13.0, e.y + 0.0)

## 그림 운반용 표시 광선: 맞지 않고 draw.gd 가 그리지 않는다("x-" 모양). 보스 그리기(draw_fx)가 이 표시를 보고 조준경을 그린다.
## 광선이라 게스트에게도 그대로 가고 버스트로 지워지지 않는다
static func _marker(g, x: float, y: float, ang: float, t: float, style: String, o := {}) -> void:
	g.beam(x, y, ang, {"warn": t, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": style}.merged(o, true))

## 얼음꽃: 화살이 꽂힌 자리에서 얼음 결정이 피고 조각 고리가 퍼진다
static func _bloom(g, x: float, y: float, n: int, sc := 1.0) -> void:
	g.efx("skadi-bloom", x, y, {"sc": sc, "a": 1.0})
	if n > 0: P.ring_at(g, x, y, n, K.bl_sp, g.rng.randf() * TAU, "shard:white", {"ghost": 0.12})

# ══ 1) 조준
## 조준경 하나: follow 초 동안 기체를 따라오며 조여 든다(보스 그리기가 기체 자리에 그린다) → _lock
static func _scope(g, e, follow: float, hold: float, n: int, bounce := false) -> void:
	var bw := _bow(e)
	_marker(g, bw.x, bw.y, 0.0, follow, "x-scope")
	P.later(g, e, follow, func(g2, e2): _lock(g2, e2, hold, n) if not bounce else _lock_bounce(g2, e2, SD.hold, n))

## 심도 강화 2 · 튕기는 저격: 표적을 꿰뚫고 벽까지 간 화살이 한 번 튕겨 되돌아 난다. 꺾인 길 전체에 조준선이 먼저 뜬다
static func _lock_bounce(g, e, hold: float, n: int) -> void:
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(clampf(tp.x, 8.0, g.W - 8.0), clampf(tp.y, 110.0, g.H - 8.0))
	var b0 := _bow(e)
	var d: Vector2 = (q - b0).normalized()
	var m: float = SD.wall
	# 옆벽과 아래벽 가운데 먼저 닿는 곳에서 꺾인다
	var tx: float = 1e9 if absf(d.x) < 0.01 else ((g.W - m if d.x > 0.0 else m) - b0.x) / d.x
	var ty: float = 1e9 if d.y < 0.01 else (g.H - m - b0.y) / d.y
	var ln: float = minf(tx, ty)
	var w: Vector2 = b0 + d * ln
	var d2: Vector2 = Vector2(-d.x, d.y) if tx < ty else Vector2(d.x, -d.y)
	var ln2: float = SD.len
	if absf(d2.x) > 0.01: ln2 = minf(ln2, ((g.W - m if d2.x > 0.0 else m) - w.x) / d2.x)
	if d2.y > 0.01: ln2 = minf(ln2, (g.H - m - w.y) / d2.y)
	var a: float = d.angle()
	var a2: float = d2.angle()
	var fq: float = b0.distance_to(q) / K.sn_sp
	var f1: float = ln / K.sn_sp
	var f2: float = maxf(ln2, 10.0) / K.sn_sp
	_marker(g, q.x, q.y, a, hold + fq, "x-lock")
	_marker(g, w.x, w.y, a2, hold + f1, "x-sk-wall")
	P.warn_line(g, b0.x, b0.y, a, hold, 2.0, COL, ln)
	P.warn_line(g, w.x, w.y, a2, hold + f1, 2.0, COL, ln2)
	P.later(g, e, hold, func(g2, e2):
		g2.boss_attack(e2)
		g2.efx("efx-flash-white", b0.x, b0.y, {"rot": a, "a": 0.9})
		g2.shoot(b0.x, b0.y, a, K.sn_sp, "arrow:white", {"fuse": f1, "nopop": true, "on_fuse": func(g3, _b):
			g3.efx("efx-flash-white", w.x, w.y, {"rot": a2, "a": 0.9})
			g3.shoot(w.x, w.y, a2, K.sn_sp, "arrow:white", {"fuse": f2, "nopop": true, "on_fuse": func(g4, b4): _bloom(g4, b4.x, b4.y, n / 2, 0.7)})}))
	P.later(g, e, hold + fq, func(g2, _e2): _bloom(g2, q.x, q.y, n - n / 2))

## 잠김: 그 순간의 기체 자리에 표적이 멈추고, 활에서 표적까지 조준선(hold 초) → 저격 화살이 날아와 그 자리에 꽂혀 얼음꽃
static func _lock(g, e, hold: float, n: int) -> void:
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(clampf(tp.x, 8.0, g.W - 8.0), clampf(tp.y, 110.0, g.H - 8.0))
	var b0 := _bow(e)
	var a: float = atan2(q.y - b0.y, q.x - b0.x)
	var dist: float = b0.distance_to(q)
	var fly: float = dist / K.sn_sp
	_marker(g, q.x, q.y, a, hold + fly, "x-lock")
	P.warn_line(g, b0.x, b0.y, a, hold, 2.0, COL, dist + 6.0)
	P.later(g, e, hold, func(g2, e2):
		g2.boss_attack(e2)
		g2.efx("efx-flash-white", b0.x, b0.y, {"rot": a, "a": 0.9})
		g2.shoot(b0.x, b0.y, a, K.sn_sp, "arrow:white", {"fuse": fly, "nopop": true, "on_fuse": func(g3, b): _bloom(g3, b.x, b.y, n)}))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if not e.v.has("pos"): e.v.pos = Vector2(g.W / 2.0, 76.0)
	if not e.cd.has("s"): e.cd["s"] = K.sc_first
	if P.tick(g, e, "s", K.sc_iv):
		# 저격마다 자리를 옮긴다 (좌·가운데·우 중 지금과 다른 곳). 옮기는 동안 조준경이 기체를 따라온다
		var spots := [64.0, 135.0, 206.0]
		var cur: int = e.v.get("st", 1)
		var nx: int = (cur + 1 + g.rng.randi() % 2) % 3
		e.v.st = nx
		e.v.pos = Vector2(spots[nx], 72.0 + g.rng.randf() * 12.0)
		_scope(g, e, K.sc_follow, K.sc_hold, K.bl_n, g.deep(e) >= 2)
	# 견제 사격: 저격이 꽂힌 직후 얼음 화살 부채
	if not e.cd.has("f"): e.cd["f"] = K.fn_first
	if P.tick(g, e, "f", K.fn_iv):
		g.boss_attack(e)
		var bw := _bow(e)
		var tp = g.target_for(bw.x, bw.y)
		var a: float = atan2(tp.y - bw.y, tp.x - bw.x)
		for i in K.fn_n:
			P.charged(g, bw.x, bw.y, a + (float(i) / (K.fn_n - 1) - 0.5) * K.fn_spread, K.fn_sp, "arrow:cyan", K.fn_t, {"no_fx": i > 0})

# ══ 2) 늑대몰이
## 늑대 자리: 왼쪽·오른쪽 가장자리(기체 높이 근처), 셋째는 위 가장자리
static func _wolf_spots(g, tp, n: int) -> Array:
	var out: Array = []
	for i in n:
		match i % 3:
			0: out.append([Vector2(-20.0, clampf(tp.y - 30.0, 160.0, g.H - 40.0)), Vector2(18.0, clampf(tp.y - 30.0, 160.0, g.H - 40.0))])
			1: out.append([Vector2(g.W + 20.0, clampf(tp.y + 30.0, 160.0, g.H - 40.0)), Vector2(g.W - 18.0, clampf(tp.y + 30.0, 160.0, g.H - 40.0))])
			_:
				var x: float = 40.0 + g.rng.randf() * (g.W - 80.0)
				out.append([Vector2(x, -20.0), Vector2(x, 128.0)])
	return out

## 몰이: 늑대가 들어올 가장자리에서 울음과 발자국 → 늑대 졸개들이 뛰어들어 자리를 잡고 차례로 돌진한다
static func _drive(g, e) -> void:
	g.boss_attack(e)
	e.v.dk = e.v.get("dk", 0) + 1
	var tp = g.target_for(e.x, e.y)
	g.sfx("warn", 0.2, 0.5, true)
	var spots: Array = _wolf_spots(g, tp, K.dr_n)
	for i in spots.size():
		var a0: Vector2 = spots[i][0]
		var a1: Vector2 = spots[i][1]
		var ang: float = (a1 - a0).angle()
		g.efx("skadi-howl", a1.x, a1.y - 4.0, {"flip": cos(ang) < 0.0, "a": 1.0, "over": true})
		var n: int = int(a0.distance_to(a1) / 14.0)
		for j in n:
			var q: Vector2 = a0.lerp(a1, float(j + 1) / (n + 1)) + Vector2(0, 3.0 if j % 2 == 0 else -3.0).rotated(ang)
			P.later(g, e, j * (K.dr_warn * 0.6 / maxf(n, 1)), func(g2, _e2):
				g2.efx("skadi-paw", q.x, q.y, {"rot": ang, "under": true, "a": 0.95}))
	P.later(g, e, K.dr_warn, func(g2, e2):
		for i in spots.size():
			var a0: Vector2 = spots[i][0]
			var a1: Vector2 = spots[i][1]
			var f = g2.spawn_enemy("skadiwolf", a0.x, a0.y, "hold", "aurora")
			f.v = {"by": a0.y, "life": 99.0, "st": "in", "s0": a0, "s1": a1, "wait": K.wd_in + i * K.wd_gap, "runs": 0,
				"ph": e2.phase, "dk": e2.v.dk}
		for at in K.ca_at:
			P.later(g2, e2, at, func(g3, e3): _corridor_shot(g3, e3)))

## 화살 줄: 활에서 기체까지 조준선(ca_t) → 얼음 화살 넷이 줄지어
static func _corridor_shot(g, e) -> void:
	if e.hp / e.mx < 0.12: return
	g.boss_attack(e)
	var bw := _bow(e)
	var tp = g.target_for(bw.x, bw.y)
	var a: float = atan2(tp.y - bw.y, tp.x - bw.x)
	P.warn_line(g, bw.x, bw.y, a, K.ca_t, 3.0, COL, 600.0)
	P.later(g, e, K.ca_t, func(g2, e2):
		g2.efx("efx-flash-white", bw.x, bw.y, {"rot": a, "a": 0.8})
		for i in K.ca_n:
			P.later(g2, e2, i * K.ca_gap, func(g3, _e3): g3.shoot(bw.x, bw.y, a, K.ca_sp, "arrow:white")))

## 돌진 예고: 늑대가 기체 쪽을 노려 울고, 돌진로가 하얗게 (wd_aim 초 뒤 돌진)
static func _wolf_aim(g, f) -> void:
	var tp = g.target_for(f.x, f.y)
	var a: float = atan2(tp.y - f.y, tp.x - f.x)
	f.v.a = a
	f.v.st = "aim"
	f.v.at = f.t
	g.efx("skadi-howl", f.x + cos(a) * 10.0, f.y - 2.0, {"flip": cos(a) < 0.0, "sc": 0.6, "a": 0.9})
	P.warn_line(g, f.x, f.y, a, K.wd_aim, K.wd_w, SNOW, 640.0)

## 늑대 졸개를 움직인다 (호스트, 모든 페이즈가 매 걸음 부른다): 뛰어들어 자리 잡기(in) → 예고(aim) → 돌진(run) →
## 화면 밖이면 나간 가장자리 안쪽에서 잠깐 쉬고(rest) 다시 예고, wd_runs 번까지. 페이즈가 바뀌거나 바닥이면 빠져나간다(out)
static func _wolf_step(g, e) -> void:
	for f in g.foes:
		if f.dead or f.boss or f.key != "skadiwolf": continue
		var st: String = f.v.get("st", "out")
		if st != "run" and (f.v.get("ph", -1) != e.phase or e.hp / e.mx < 0.12 or f.v.get("dk", -1) != e.v.get("dk", -2)):
			st = "out"
			f.v.st = "out"
		match st:
			"in":
				var k: float = clampf(f.t / K.wd_in, 0.0, 1.0)
				var q: Vector2 = Vector2(f.v.s0).lerp(f.v.s1, 1.0 - (1.0 - k) * (1.0 - k))
				f.x = q.x
				f.v.by = q.y
				if f.t >= f.v.wait: _wolf_aim(g, f)
			"aim":
				if f.t - f.v.at >= K.wd_aim:
					f.v.st = "run"
			"run":
				f.x += cos(f.v.a) * K.wd_sp * g.dt
				f.v.by += sin(f.v.a) * K.wd_sp * g.dt
				if f.x < -24.0 or f.x > g.W + 24.0 or f.v.by < -24.0 or f.v.by > g.H + 24.0:
					f.v.runs += 1
					if f.v.runs >= K.wd_runs or f.v.get("ph", -1) != e.phase or e.hp / e.mx < 0.12:
						f.v.life = 0.0
						f.x = -999.0
						continue
					# 나간 가장자리 안쪽에 다시 선다
					f.x = clampf(f.x, 18.0, g.W - 18.0)
					f.v.by = clampf(f.v.by, 128.0, g.H - 30.0)
					f.v.st = "rest"
					f.v.at = f.t
			"rest":
				if f.t - f.v.at >= K.wd_rest: _wolf_aim(g, f)
			_:
				var sd: float = -1.0 if f.x < g.W / 2.0 else 1.0
				f.x += sd * 230.0 * g.dt
				if f.x < -30.0 or f.x > g.W + 30.0: f.v.life = 0.0

static func phase2(g, e) -> void:
	P.run_later(g, e)
	_wolf_step(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 50.0, 70.0)
	if not e.cd.has("d"): e.cd["d"] = K.dr_first
	if P.tick(g, e, "d", K.dr_iv): _drive(g, e)
	if P.tick(g, e, "r", K.r2_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.r2_n
		P.charged_ring(g, e.x, e.y, K.r2_n, K.r2_sp, e.v.ro, "arrow:cyan", 0.45)

# ══ 3) 덫과 화살비
## 덫 놓기: 기체 둘레(tr_dist) 네 자리에 덫이 표시되고(보스 그리기가 덫 졸개 자리에 그린다) 떨어져 걸린다.
## 덫은 졸개(skaditrap)라 쏴서 부술 수 있다. 수명(life)이 끝나면 저절로 닫히며 조각 고리. 차례로 조금씩 늦게 닫힌다
static func _traps(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var a0: float = g.rng.randf() * TAU
	var placed := 0
	for i in K.tr_n:
		var a: float = a0 + i * TAU / K.tr_n + (g.rng.randf() - 0.5) * 0.4
		var r: float = K.tr_dist + g.rng.randf() * 14.0
		var x: float = clampf(tp.x + cos(a) * r, 18.0, g.W - 18.0)
		var y: float = clampf(tp.y + sin(a) * r, 150.0, g.H - 18.0)
		if Vector2(x - tp.x, y - tp.y).length() < 36.0: continue
		var f = g.spawn_enemy("skaditrap", x, y, "hold", "aurora")
		var fuse: float = K.tr_mark + K.tr_arm + K.tr_life + placed * K.tr_step
		# life: 페이즈가 바뀌어 _trap_step 을 부르지 않아도 수명이 다하면 조용히 사라진다
		var chain: bool = g.deep(e) >= 1
		if chain: fuse = K.tr_mark + K.tr_arm + SD.life + placed * SD.link
		f.v = {"by": y, "life": fuse + 0.1, "fuse": fuse}
		if chain: g.foe_var(f, "fuse", fuse)   # 떨림(닫힐 예고)을 게스트도 똑같이 그린다
		placed += 1

## 덫이 닫힌다: 이빨이 닫히고 얼음 가시가 튀며, tr_snap 초 맺힌 조각 고리가 퍼진다
static func _snap(g, x: float, y: float) -> void:
	g.efx("skadi-snap", x, y, {"a": 1.0})
	g.sfx("pop", 0.06, 0.6, true)
	P.charged_ring(g, x, y, K.tr_rn, K.tr_rsp, g.rng.randf() * TAU, "shard:cyan", K.tr_snap, {"no_fx": true})

## 덫 졸개 (호스트, 덫이 남아 있는 페이즈가 매 걸음 부른다): 걸린 덫에 기체가 다가가거나 수명(fuse)이 끝나면 닫힌다.
## 닫힌 덫은 hold 수명(life)을 0 으로 해 다음 걸음에 사라진다 (게스트에게도 사라짐이 간다)
static func _trap_step(g, e) -> void:
	for f in g.foes:
		if f.dead or f.boss or f.key != "skaditrap" or f.v.get("shut", false): continue
		var close := false
		if f.t >= K.tr_mark + K.tr_arm:
			for p in g.players:
				if not p.gone and Vector2(p.x - f.x, p.y - f.y).length() < K.tr_r: close = true
		if close or f.t >= f.v.fuse:
			f.v.shut = true
			f.v.life = 0.0
			_snap(g, f.x, f.y)
			if g.deep(e) >= 1: _link(g, f)

## 심도 강화 1 · 사슬: 닫힌 덫 f 의 옆 덫(같은 때 놓인 것 가운데 다음 차례)이 link 초 뒤 이어 닫히게 당긴다. 사슬을 타고 빛이 달려간다
static func _link(g, f) -> void:
	var nx = null
	for h in g.foes:
		if h.dead or h.boss or h.key != "skaditrap" or h.v.get("shut", false) or absf(h.t - f.t) > 0.05: continue
		if nx == null or posmod(h.id - f.id, 100000) < posmod(nx.id - f.id, 100000): nx = h
	if nx == null: return
	if f.t + SD.link < nx.v.fuse:
		nx.v.life = f.t + SD.link + 0.1
		g.foe_var(nx, "fuse", f.t + SD.link)
	var d := Vector2(nx.x - f.x, nx.v.get("by", nx.y) - f.y)
	_marker(g, f.x, f.y, d.angle(), SD.link, "x-sk-link", {"len": d.length()})

## 화살비: 스카디가 하늘로 화살을 쏘아 올리고, 떨어질 자리(기체 자리와 양옆) 셋에 표적과 세로 예고 → ar_t 뒤 화살 셋이 내리꽂힌다.
## 마지막 화살이 꽂힌 자리에서 조각 몇 개가 퍼진다
static func _rain(g, e, spots: Array) -> void:
	g.boss_attack(e)
	var bw := _bow(e)
	g.efx("skadi-volley", bw.x, bw.y - 10.0, {"a": 1.0})
	for i in spots.size():
		var s: Vector2 = spots[i]
		P.later(g, e, i * 0.12, func(g2, e2):
			g2.efx("skadi-mark", s.x, s.y, {"under": true, "sp": 1.0 / K.ar_t, "a": 1.0})
			P.warn_line(g2, s.x, -10.0, P.DOWN, K.ar_t, 5.0, SNOW, s.y + 10.0 + K.ar_r * 0.5)
			for j in 3:
				var y0: float = -12.0 - j * 16.0
				var tr: float = (s.y - y0) / K.ar_sp
				var xx: float = s.x + (j - 1) * 5.0
				var last: bool = j == 2
				P.later(g2, e2, K.ar_t - tr, func(g3, _e3):
					g3.shoot(xx, y0, P.DOWN, K.ar_sp, "arrow:white", {"fuse": tr, "nopop": true, "ghost": 0.0, "on_fuse": func(g4, b):
						if last:
							g4.efx("skadi-bloom", b.x, b.y, {"sc": 0.8})
							P.ring_at(g4, b.x, b.y, K.ar_n, K.ar_rsp, g4.rng.randf() * TAU, "shard:white", {"ghost": 0.1})})))

## 화살비 자리: 기체 자리와 그 양옆(ar_dx, 높이는 조금씩 다르다). 화면 밖이면 뺀다
static func _rain_spots(g, e, n := 3) -> Array:
	var tp = g.target_for(e.x, e.y)
	var out := [Vector2(clampf(tp.x, 12.0, g.W - 12.0), clampf(tp.y, 150.0, g.H - 14.0))]
	if n < 2: return out
	for sd in [-1.0, 1.0]:
		var x: float = tp.x + sd * K.ar_dx
		if x < 10.0 or x > g.W - 10.0: x = tp.x - sd * K.ar_dx * 2.0
		if x < 10.0 or x > g.W - 10.0: continue
		out.append(Vector2(x, clampf(tp.y + (g.rng.randf() - 0.5) * 50.0, 150.0, g.H - 14.0)))
	return out

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	_wolf_step(g, e)
	_trap_step(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 46.0, 72.0)
	if not e.cd.has("t"): e.cd["t"] = K.tr_first
	if P.tick(g, e, "t", K.tr_iv): _traps(g, e)
	if not e.cd.has("a"): e.cd["a"] = K.ar_first
	if P.tick(g, e, "a", K.ar_iv): _rain(g, e, _rain_spots(g, e))
	if P.tick(g, e, "r", K.r3_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.r3_n
		P.charged_ring(g, e.x, e.y, K.r3_n, K.r3_sp, e.v.ro, "arrow:cyan", 0.45)

# ══ 바닥(체력 12% 아래) · 마지막 사냥
## 스카디가 가운데 높이 서고 늑대 울음이 울린다. 조준경 셋이 차례로 기체를 따라와 하나씩 잠기고(계속 움직여야 한다),
## 사이사이 기체 자리에 화살비, 느린 화살 고리
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	_wolf_step(g, e)
	_trap_step(g, e)
	e.v.pos = Vector2(g.W / 2.0, 66.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		# 이펙트: 양쪽 위에서 늑대 울음이 울리고, 하늘이 하얗게 번쩍인다. 첫 공격은 연출 뒤에
		g.efx("skadi-howl", 18.0, 120.0, {"sc": 1.6, "a": 1.0})
		g.efx("skadi-howl", g.W - 18.0, 120.0, {"sc": 1.6, "a": 1.0, "flip": true})
		g.efx("skadi-bloom", e.x, e.y + 10.0, {"sc": 2.0, "a": 0.9})
		g.shake = maxf(g.shake, 0.35)
		g.sfx("warn", 0.2, 0.6, true)
		e.cd["fs"] = 1.2
		e.cd["fa"] = K.fa_first
		e.cd["fr"] = 2.2
	if P.tick(g, e, "fs", K.fs_iv):
		for i in 3:
			P.later(g, e, i * K.fs_gap, func(g2, e2): _scope(g2, e2, K.fs_follow, K.fs_hold, K.fs_bn))
	if P.tick(g, e, "fa", K.fa_iv): _rain(g, e, _rain_spots(g, e, 1))
	if P.tick(g, e, "fr", K.fr_iv):
		P.charged_ring(g, e.x, e.y, K.fr_n, K.fr_sp, g.rng.randf() * TAU, "arrow:cyan", 0.45)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 눈 속의 발자국: 눈보라 속 보이지 않는 늑대가 기체 위(또는 아래, 번갈아) L1_dy 높이를 한쪽 끝에서 가로질러 달리며
## 발자국을 차례로 남긴다. 발자국마다 L1_t 뒤 얼음 조각이 위아래로 튄다 (발자국 사이로 빠져나간다)
static func skadi_l1(g, e) -> void:
	if _lrest(e): return
	# 늑대가 양옆을 막고 있을 때는 쉰다 (좁힌 길 안에 발자국 줄까지 겹치면 피할 데가 없다)
	for f in g.foes:
		if not f.dead and f.key == "skadiwolf": return
	if not e.cd.has("L1p"): e.cd["L1p"] = K.L1_first
	if not P.tick(g, e, "L1p", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var y: float = tp.y + e.v.L1s * K.L1_dy
	if y < 150.0 or y > g.H - 16.0: y = tp.y - e.v.L1s * K.L1_dy
	y = clampf(y, 150.0, g.H - 16.0)
	var dir: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	var n: int = int((g.W - 8.0) / K.L1_dx)
	for i in n:
		var x: float = 6.0 + i * K.L1_dx if dir > 0 else g.W - 6.0 - i * K.L1_dx
		var py: float = y + (3.0 if i % 2 == 0 else -3.0)
		P.later(g, e, i * K.L1_step, func(g2, _e2):
			g2.efx("skadi-paw", x, py, {"rot": 0.0 if dir > 0 else PI, "under": true, "sp": 1.2 / (K.L1_t + 0.3)})
			for s in [-1.0, 1.0]:
				P.charged(g2, x, py, s * P.DOWN, K.L1_sp, "shard:white", K.L1_t, {"no_fx": true}))

## 겹 2 · 앞질러 쏘기: 기체가 움직이는 쪽으로 L2_lead 초 앞 자리에 표적이 조여 들고(L2_t) 조준선 → 저격 화살과 얼음꽃.
## 멈춰 있으면 바로 그 자리다
static func skadi_l2(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var cur := Vector2(tp.x, tp.y)
	var vel: Vector2 = e.v.get("L2v", Vector2.ZERO)
	if e.v.has("L2q") and g.dt > 0.0: vel = vel.lerp((cur - e.v.L2q) / g.dt, minf(1.0, g.dt * 6.0))
	e.v.L2q = cur
	e.v.L2v = vel
	if _lrest(e): return
	if not e.cd.has("L2s"): e.cd["L2s"] = K.L2_first
	if not P.tick(g, e, "L2s", K.L2_iv): return
	var q: Vector2 = cur + vel.limit_length(140.0) * K.L2_lead
	q = Vector2(clampf(q.x, 10.0, g.W - 10.0), clampf(q.y, 140.0, g.H - 10.0))
	var b0 := _bow(e)
	var a: float = atan2(q.y - b0.y, q.x - b0.x)
	var dist: float = b0.distance_to(q)
	g.efx("skadi-lock", q.x, q.y, {"sp": 0.8 / K.L2_t, "a": 1.0})
	P.warn_line(g, b0.x, b0.y, a, K.L2_t, 2.0, COL, dist + 6.0)
	P.later(g, e, K.L2_t, func(g2, _e2):
		g2.shoot(b0.x, b0.y, a, K.sn_sp, "arrow:white", {"fuse": dist / K.sn_sp, "nopop": true, "on_fuse": func(g3, b): _bloom(g3, b.x, b.y, K.L2_bn)}))

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자): 늑대 졸개, 덫, 조준경(따라오는 것·잠긴 것)
static func draw_fx(c, g, e) -> void:
	if g.deep(e) >= 1: _draw_links(c, g)
	_draw_traps(c, g)
	_draw_wolves(c, g)
	for b in g.beams:
		if b.dead: continue
		match b.style:
			"x-scope": _draw_scope(c, g, e, b)
			"x-lock": _draw_lock(c, g, b)
			"x-sk-wall":   # 화살이 튕길 자리 (심도 강화 2)
				var k: float = clampf(b.t / b.warn, 0.0, 1.0)
				D.ring(c, Vector2(b.x, b.y), 12.0 - 6.0 * k, Color(COL), 0.5 + 0.5 * k)
				D.streak(c, Vector2(b.x, b.y), Vector2(b.x, b.y) + Vector2.from_angle(b.ang) * (14.0 + 26.0 * k), Color.WHITE, 0.5 + 0.5 * k, 1.5)
			"x-sk-link":   # 닫힌 덫에서 옆 덫으로 당겨지는 사슬 (심도 강화 1)
				var k: float = clampf(b.t / b.warn, 0.0, 1.0)
				var a := Vector2(b.x, b.y)
				var z: Vector2 = a + Vector2.from_angle(b.ang) * b.len
				_chain(c, a.lerp(z, k), z, Color(1.5, 1.5, 1.6), 1.0)
				D.streak(c, a.lerp(z, maxf(0.0, k - 0.3)), a.lerp(z, k), Color.WHITE, 1.0, 2.0)
				D.ring(c, z, lerpf(K.tr_r + 12.0, K.tr_r, k), Color.WHITE, 0.4 + 0.6 * k)

## 사슬 한 가닥 (고리 그림을 이어 붙인다)
static func _chain(c, a: Vector2, b: Vector2, mod: Color, k: float) -> void:
	var L: float = a.distance_to(b)
	if L < 4.0: return
	c.draw_set_transform(a + D.off, (b - a).angle(), Vector2.ONE)
	var n: int = maxi(1, int(L / 6.0))
	for i in n: c.draw_texture_rect(T_CHAIN, Rect2((i + 0.5) * L / n - 4.0, -2.5, 8.0, 5.0), false, Color(mod, k))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 덫 사이의 사슬 (심도 강화 1): 같은 때 놓인 덫을 닫힐 차례대로 잇는다
static func _draw_links(c, g) -> void:
	var pv = null
	for f in g.foes:
		if f.dead or f.boss or f.key != "skaditrap" or f.t < K.tr_mark: continue
		if pv != null and absf(pv.t - f.t) < 0.05:
			var arm: float = clampf((f.t - K.tr_mark) / K.tr_arm, 0.0, 1.0)
			_chain(c, Vector2(pv.x, pv.v.get("by", pv.y)), Vector2(f.x, f.v.get("by", f.y)), Color(0.75, 0.85, 1.0), 0.55 * arm)
		pv = f

## 조준경 표적: 바깥 고리(남색 테 + 하늘색 심지)가 네 토막으로 돌고, 눈금 넷이 안쪽을 가리키며, 잠기면 십자선이 길게 뻗는다
static func _reticle(c, q: Vector2, r: float, spin: float, col: Color, k: float, cross: float) -> void:
	var navy := Color(NAVY)
	for i in 4:
		var a: float = spin + i * PI / 2.0
		c.draw_arc(q, r, a + 0.28, a + PI / 2.0 - 0.28, 10, Color(navy, 0.7 * k), 3.2, true)
		D.ring(c, q, r, col, k, a + 0.28, a + PI / 2.0 - 0.28, 1.2)
		var d := Vector2(cos(a), sin(a))
		c.draw_line(q + d * (r - 4.0), q + d * (r + 5.0), Color(navy, 0.8 * k), 3.0)
		c.draw_line(q + d * (r - 4.0), q + d * (r + 5.0), Color(1, 1, 1, k), 1.0)
	if cross > 0.0:
		# 십자선: 가운데(기체)는 비우고 고리 바깥까지
		for i in 4:
			var d := Vector2(cos(i * PI / 2.0), sin(i * PI / 2.0))
			D.streak(c, q + d * (r + 5.0 + 14.0 * cross), q + d * (r * 0.55), col, k * cross, 1.0)

## 따라오는 조준경: 기체 자리에서 고리가 크게 나타나 조여 들며 돈다. 활에서 표적까지 옅은 점선 조준선
static func _draw_scope(c, g, e, b) -> void:
	var k: float = clampf(b.t / maxf(b.warn, 0.01), 0.0, 1.0)
	var tp = g.target_for(e.x, e.y)
	var q := Vector2(tp.x, tp.y)
	var born: float = clampf(b.t / 0.18, 0.0, 1.0)
	var ez: float = 1.0 - (1.0 - k) * (1.0 - k)
	var r: float = lerpf(36.0, 19.0, ez)
	var bw := _bow(e)
	c.draw_dashed_line(bw, q, Color(Color(COL), 0.18 + 0.22 * k), 1.0, 4.0)
	_reticle(c, q, r, g.time * (2.6 - 1.8 * k), Color(COL), born * (0.55 + 0.45 * k), 0.0)

## 잠긴 표적: 하얗게 굳어 십자선이 뻗고, 화살이 닿을 때가 가까울수록 빨리 깜빡인다
static func _draw_lock(c, g, b) -> void:
	var q := Vector2(b.x, b.y)
	var k: float = clampf(b.t / maxf(b.warn, 0.01), 0.0, 1.0)
	var snap: float = clampf(b.t / 0.12, 0.0, 1.0)
	var r: float = lerpf(24.0, 19.0, snap)
	var on: bool = sin(b.t * (14.0 + 40.0 * k)) > -0.3
	var col := Color(1, 1, 1) if on else Color(COL)
	_reticle(c, q, r, 0.0, col, 1.0, snap)
	# 가운데 마름모 (탄착점)
	var h: float = 2.0 + 1.0 * k
	c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -h), q + Vector2(h, 0), q + Vector2(0, h), q + Vector2(-h, 0)]), Color(1, 1, 1, 0.9 if on else 0.5))
	if b.t < 0.2: D.ring(c, q, r + 10.0 * (b.t / 0.2), Color(1, 1, 1), 1.0 - b.t / 0.2)

## 덫: 표시(tr_mark) 동안 놓일 자리에 점선 고리가 조여 들고 덫이 위에서 떨어진다 → 걸린 덫은 이빨을 벌리고 둘레에 닫힐 거리(tr_r)가 옅게.
## 저절로 닫히기 tr_warn 초 전부터 떨며 하얗게 깜빡인다. 덫은 졸개(skaditrap)라 맞으면 하얗게. 그리는 자리는 흔들림 없는 by
static func _draw_traps(c, g) -> void:
	var s = g.A.fx.get("skadi-trap")
	for b in g.foes:
		if b.dead or b.boss or b.key != "skaditrap": continue
		var q := Vector2(roundf(b.x), roundf(b.v.get("by", b.y)))
		var tm: float = K.tr_mark
		if b.t < tm:
			var k: float = b.t / tm
			var r: float = lerpf(K.tr_r + 12.0, K.tr_r, 1.0 - (1.0 - k) * (1.0 - k))
			_dash_ring(c, q, r, Color(Color(COL), 0.35 + 0.45 * k), g.time * 1.5)
			c.draw_line(q + Vector2(-3, -3), q + Vector2(3, 3), Color(1, 1, 1, 0.8), 1.0)
			c.draw_line(q + Vector2(-3, 3), q + Vector2(3, -3), Color(1, 1, 1, 0.8), 1.0)
			# 위에서 떨어지는 덫 (빙글 돌며)
			if s != null:
				var dy: float = -(1.0 - k) * (1.0 - k) * 60.0
				D.fx_rot(c, s, 0, (1.0 - k) * 5.0, q.x, q.y + dy, Color(1, 1, 1, 0.3 + 0.7 * k), 0.8)
			continue
		var arm: float = clampf((b.t - tm) / K.tr_arm, 0.0, 1.0)
		var left: float = float(b.v.get("fuse", K.tr_mark + K.tr_arm + K.tr_life)) - b.t
		var warn: float = clampf(1.0 - left / K.tr_warn, 0.0, 1.0)
		var shake := Vector2(sin(b.t * 60.0) * 1.2 * warn, 0.0)
		var pulse: float = 0.5 + 0.5 * sin(g.time * 4.0 + b.x)
		_dash_ring(c, q, K.tr_r, Color(Color(COL).lerp(Color.WHITE, warn), (0.2 + 0.15 * pulse) * arm + 0.5 * warn), -g.time * 0.8)
		if s != null:
			var fr: int = D.loop_frame(g, s, int(b.x))
			var blink: bool = warn > 0.0 and sin(b.t * (20.0 + 30.0 * warn)) > 0.0
			D.fx_frame(c, s, fr, q.x + shake.x, q.y, 1.0, Color(1.6, 1.6, 1.8) if blink or b.flash > 0.0 else Color.WHITE)
		else:
			c.draw_circle(q, 6.0, Color(Color(NAVY), 0.9))

static func _dash_ring(c, q: Vector2, r: float, col: Color, spin: float) -> void:
	for i in 10:
		var a: float = spin + i * TAU / 10.0
		c.draw_arc(q, r, a, a + TAU / 20.0, 4, col, 1.0, true)

## 흰 늑대 졸개: 달리는 옆모습(skadi-wolf)을 가는 쪽(멈춰 있으면 기체 쪽)을 보게 그린다. 발밑에 그림자와 눈보라, 맞으면 하얗게
static func _draw_wolves(c, g) -> void:
	var s = g.A.fx.get("skadi-wolf")
	for f in g.foes:
		if f.dead or f.boss or f.key != "skadiwolf": continue
		var vx: float = f.x - f.bank_x
		f.bank_x = f.x
		if absf(vx) > 0.4: f.bank = signf(vx)
		elif f.bank == 0.0:
			var tp = g.target_for(f.x, f.y)
			f.bank = 1.0 if tp.x > f.x else -1.0
		var q := Vector2(roundf(f.x), roundf(f.y))
		c.draw_set_transform(q + Vector2(0, 9) + D.off, 0.0, Vector2(1.0, 0.35))
		c.draw_circle(Vector2.ZERO, 13.0, Color(0.05, 0.08, 0.2, 0.45))
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		if s == null:
			c.draw_circle(q, 9.0, Color(SNOW))
			continue
		var fr: int = D.loop_frame(g, s, f.id * 5)
		var r: Rect2 = s.frames[clampi(fr, 0, s.n - 1)]
		var sc: Vector2 = Vector2(f.bank, 1.0) / float(s.d)
		var mod := Color(1.8, 1.8, 1.9) if f.flash > 0.0 else Color.WHITE
		c.draw_set_transform(q + D.off, 0.0, sc)
		c.draw_texture_rect_region(s.tex, Rect2(-s.pv[clampi(fr, 0, s.n - 1)], r.size), r, mod)
		c.draw_set_transform(D.off, 0.0, Vector2.ONE)
		D._glow(s, clampi(fr, 0, s.n - 1), Rect2(-s.pv[clampi(fr, 0, s.n - 1)], r.size), Transform2D(0.0, sc, 0.0, q + D.off), mod, 0.5)

var boss := {
	"id": "skadi", "name": "스카디", "title": "설원의 사냥꾼", "color": COL, "music": "boss-skadi",
	# 페이즈별 체력: 같은 세계의 시그리와 비슷하다 (임시값. 2페이즈는 늑대에게 화력이 나뉘어 조금 짧게)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["조준", "늑대몰이", "덫과 화살비"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 눈 속의 발자국, 3구역 + 앞질러 쏘기
	"layers": [func(g, e): skadi_l1(g, e), func(g, e): skadi_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	# 페이즈 전환(무적) 동안 늑대가 멈춰 서 있지 않고 왔던 쪽으로 빠져나가게
	"shift_step": func(g, e): _wolf_step(g, e),
}
