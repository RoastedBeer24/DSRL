# 도깨비 달밤 장터의 두 번째 구역 보스: 장산범 메아리 (GDD 3.5). dokkaebi.gd 의 more_bosses 로 이어진다.
# 컨셉은 '흉내'. 몇 초 전 기체가 지나온 길을 메아리가 되짚어 밟고(발자국), 떠 있는 종이 탈이 다른 보스의 예고를 흉내 내다 비틀고(탈놀이),
# 흰 머리카락이 바닥에 퍼져 그물로 조여 오며, 웃음소리 박자에 맞춰 탈이 터진다.
# 색은 창백한 흰색(몸·머리카락) + 창백한 금빛(눈·웃음) + 탈의 먹색. 이펙트는 fx/dsrl/meari-*.js
#   떠 있는 탈 meari-mask(웃는 탈) · -cry(우는 탈) · -crack(깨진 탈) · -nihil(니힐 메아리), 비틀림 meari-twist, 발자국 울림 meari-step(-nihil),
#   웃음 박자 meari-laugh, 머리카락 쏟아짐 meari-hair, 방울 meari-bell.
# 탄 모양 print(범 발자국, 오른쪽이 발가락)·knot(머리카락 타래)·tal(종이 탈). 수치는 전부 임시값
#
# 그리기 훅(draw_fx)이 탄 이름(tag)을 보고 그린다 (호스트·게스트 각자):
#   "Mf<번호>p<플레이어>" 발자국: 이어진 길(옅은 선)과, 지금 밟히는 발자국 자리의 일그러진 잔상(그 기체의 흰 그림자)
#   "Mn<번호>_<x>_<y>" 머리카락 그물: 매듭을 잇는 머리 가닥과, 펼쳐지는 동안 메아리 몸에서 흘러내리는 가닥
#   "Ml" 웃음 박자 표식: 터지기까지 남은 시간만큼 줄어드는 고리
#   표시 광선 "x-meari-echo": 바닥 패턴의 메아리 잔상(보스 그림을 하얗게 일그러뜨려)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "f0eef8"     # 창백한 흰색 (보스 색, 참 예고)
const GOLD := "f0d890"    # 창백한 금빛 (웃음)
const HONG := "ffd24a"    # 흉내: 홍란의 금빛 예고
const SCAR := "ff4a64"    # 흉내: 스칼렛의 진홍 예고

const K := {
	# 기체 자취 기록: rec_dt 초마다, rec_n 개까지 (호스트. 코옵이면 두 기체 모두 적어 두고 번갈아 쓴다)
	"rec_dt": 0.1, "rec_n": 50,
	# 1) 메아리 발자국: age0~age1 초 전의 길에 gap 간격으로 발자국(최대 max)이 show 초 간격으로 흐리게 찍히고(예고),
	#    lead 초 뒤부터 그때 지나간 빠르기 × rate 로 차례로 밟힌다(맞음, hold 초). 밟힌 뒤 하나 걸러 옆으로 느린 혼 둘
	"fs_iv": 4.2, "fs_first": 1.8, "fs_age0": 3.0, "fs_age1": 0.6, "fs_gap": 12.0, "fs_max": 26, "fs_show": 0.035,
	"fs_lead": 1.1, "fs_rate": 0.75, "fs_hold": 0.32, "fs_ssp": 40.0,
	# 제자리에 서 있었으면: 그 자리 둘레(st_r)에 발자국 고리 → 차례로 밟히며 가운데로 혼이 모인다
	"st_n": 9, "st_r": 30.0, "st_step": 0.07, "st_sp": 64.0,
	# 부르는 소리: 맺혔다 퍼지는 혼 고리와, 같은 자리·같은 각도로 되풀이되는 메아리 고리 둘
	"cl_iv": 3.3, "cl_first": 2.6, "cl_n": 12, "cl_sp": 50.0, "cl_t": 0.45, "cl_echo": 0.42,
	# 2) 탈놀이: 탈이 떠서 남의 예고를 흉내(fake 초, 그 보스의 색) → 탈이 웃으며 비틀리거나(뒤집힘) 그대로 하얗게 굳는다(true 초) → 공격
	"mk_iv": 3.5, "mk_first": 0.8, "mk_fake": 0.85, "mk_true": 0.7,
	"hj_n": 6, "hj_sp": 150.0, "hj_gap": 0.11,
	"bs_n": 5, "bs_dy": 30.0, "bs_sp": [150.0, 118.0, 92.0],
	"wi_n": 12, "wi_r": 80.0, "wi_sp": 100.0,
	"r2_iv": 3.2, "r2_n": 10, "r2_sp": 46.0, "r2_av": 0.35,
	# 3) 머리카락 그물: 기체 둘레(nt_r)에 매듭 nt_n 개가 nt_spread 초에 걸쳐 퍼지고(흐림), nt_hold 초에 nt_close 초 동안 가운데로 조여 든다.
	#    nt_gap 개가 빠진 틈 하나로 빠져나간다
	"nt_iv": 6.6, "nt_first": 0.8, "nt_r": 88.0, "nt_n": 64, "nt_gap": 3, "nt_spread": 0.9, "nt_hold": 1.6, "nt_close": 2.4,
	# 웃음 박자: 그물이 끊어질 무렵(그물 lb_after 초 뒤) 히·히·히·하! 네 박자(lb_beats 초)에 탈 표식이 터진다. 표식은 처음부터 다 보이고, 남은 시간만큼 고리가 줄어든다
	"lb_after": 3.9, "lb_beats": [0.9, 1.35, 1.8, 2.4], "lb_r": 62.0, "lb_n": 6, "lb_sp": 58.0, "lb_fn": 12, "lb_fsp": 50.0,
	# 바닥(12% 아래) 일그러진 메아리: 양옆 잔상이 메아리의 탈 부채를 fe_echo 초씩 늦게 같은 각도로 되풀이한다 + 빨라진 발자국
	"fe_iv": 2.9, "fe_n": 5, "fe_spread": 0.85, "fe_sp": 92.0, "fe_t": 0.45, "fe_echo": 0.6, "fe_dx": 86.0, "fe_y": 106.0,
	"ff_iv": 3.6, "ff_rate": 0.55,
	# 겹 1 엿듣는 탈(2구역부터), 겹 2 방울 머리발(3구역)
	"L1_iv": 5.4, "L1_first": 2.6, "L1_dx": 70.0, "L1_listen": 0.9, "L1_t": 0.5, "L1_n": 3, "L1_spread": 0.36, "L1_sp": 96.0, "L1_rep": 0.28,
	"L2_iv": 6.2, "L2_first": 4.2, "L2_dx": 60.0, "L2_warn": 1.0, "L2_life": 0.9, "L2_vx": 22.0, "L2_w": 5.0, "L2_retry": 0.6,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 발자국을 끝까지 밟고 bk_wait 초 뒤 금빛 발자국으로 길을 거꾸로 되밟는다. 다음 발자국은 bk_late 초 늦춘다.
# 강화 2: 탈 둘이 함께 뜬다. 둘째는 곁에서 기다리다가 pr_lead 초 뒤에 흉내를 시작한다. 다음 탈놀이는 pr_late 초 늦춘다
const MD := {"bk_wait": 0.8, "bk_late": 2.0, "pr_lead": 1.7, "pr_late": 3.2, "pr_dx": 62.0, "pr_y": 100.0}

# ══ 기체 자취 (호스트)
## 플레이어마다 [x, y, 페이즈 시각] 을 rec_dt 초마다 적어 둔다
static func _record(g, e) -> void:
	if not P.tick(g, e, "rec", K.rec_dt): return
	var trs: Dictionary = e.v.get("trs", {})
	for p in g.players:
		if p.gone: continue
		var tr: Array = trs.get(p.idx, [])
		tr.append([p.x, p.y, e.pt])
		if tr.size() > K.rec_n: tr.pop_front()
		trs[p.idx] = tr
	e.v.trs = trs

# ══ 1) 메아리 발자국
## 발자국 하나: 흐리게 찍혔다가(예고) act 초에 밟힌다(맞음, 울림 이펙트) → hold 초 뒤 사라지며 side 면 길 양옆으로 느린 혼 둘
static func _print(g, e, q: Vector2, ang: float, show: float, act: float, tag: String, side: bool, kind := "print:white", stepfx := "meari-step") -> void:
	P.later(g, e, show, func(g2, _e2):
		var fin: Callable = func(g3, b):
			if side:
				for s in [-1.0, 1.0]: g3.shoot(b.x, b.y, ang + s * PI / 2.0, K.fs_ssp, "soul:white", {"ghost": 0.1})
		g2.shoot(q.x, q.y, ang, 0.0, kind, {"ghost": act - show, "fuse": act - show + K.fs_hold, "tag": tag, "nopop": true, "on_fuse": fin}))
	P.later(g, e, act, func(g2, _e2):
		g2.efx(stepfx, q.x, q.y + 2.0, {"a": 0.95}))

## 메아리 발자국: 한 기체가 age0~age1 초 전에 지나온 길을 발자국으로 되짚는다 (코옵이면 번갈아)
## back: 끝까지 밟은 뒤 거꾸로 되밟는다 (심도 강화 1. 옆으로 나는 혼은 가는 길과 오는 길에 나눠 낸다)
static func _footsteps(g, e, rate: float = K.fs_rate, back := false) -> void:
	var trs: Dictionary = e.v.get("trs", {})
	var ids: Array = []
	for p in g.players:
		if not p.gone and trs.has(p.idx): ids.append(p.idx)
	if ids.is_empty(): return
	e.v.fk = e.v.get("fk", 0) + 1
	var pi: int = ids[e.v.fk % ids.size()]
	var tag := "Mf%dp%d" % [e.v.fk, pi]
	var pts: Array = []   # [Vector2, 시각]
	for s in trs[pi]:
		var age: float = e.pt - s[2]
		if age > K.fs_age0 or age < K.fs_age1: continue
		var q := Vector2(s[0], s[1])
		if pts.is_empty() or q.distance_to(pts[-1][0]) >= K.fs_gap: pts.append([q, s[2]])
	if pts.size() > K.fs_max: pts = pts.slice(pts.size() - K.fs_max)
	g.boss_attack(e, "attack")
	if pts.size() < 4:
		# 제자리에 서 있었다: 그 자리를 발자국이 빙 둘러 밟고, 혼이 가운데로 모인다
		var last: Array = trs[pi][-1]
		var c := Vector2(clamp(last[0], 20.0, g.W - 20.0), clamp(last[1], 130.0, g.H - 16.0))
		var a0: float = g.rng.randf() * TAU
		for i in K.st_n:
			var a: float = a0 + float(i) / K.st_n * TAU
			var q: Vector2 = c + Vector2(cos(a), sin(a)) * K.st_r
			var show: float = i * K.fs_show
			var act: float = K.fs_lead + i * K.st_step
			var soul: Callable = func(g3, b): g3.shoot(b.x, b.y, a + PI, K.st_sp, "soul:white", {"ghost": 0.1})
			P.later(g, e, show, func(g2, _e2):
				g2.shoot(q.x, q.y, a + PI / 2.0, 0.0, "print:white", {"ghost": act - show, "fuse": act - show + K.fs_hold, "tag": tag, "nopop": true,
					"on_fuse": soul if not back or i % 2 == 0 else func(_g3, _b): pass}))
			P.later(g, e, act, func(g2, _e2):
				g2.efx("meari-step", q.x, q.y + 2.0, {"a": 0.95}))
			if not back: continue
			var end: float = K.fs_lead + (K.st_n - 1) * K.st_step
			var j: int = K.st_n - 1 - i
			var show2: float = end + 0.1 + j * K.fs_show
			var act2: float = end + MD.bk_wait + j * K.st_step
			P.later(g, e, show2, func(g2, _e2):
				g2.shoot(q.x, q.y, a - PI / 2.0, 0.0, "print:gold", {"ghost": act2 - show2, "fuse": act2 - show2 + K.fs_hold, "tag": "Mf%dbp%d" % [e.v.fk, pi], "nopop": true,
					"on_fuse": soul if i % 2 == 1 else func(_g3, _b): pass}))
			P.later(g, e, act2, func(g2, _e2):
				g2.efx("meari-step", q.x, q.y + 2.0, {"a": 0.95}))
		if back: _turn_back(g, e, K.fs_lead + (K.st_n - 1) * K.st_step, c)
		return
	var t0: float = pts[0][1]
	for i in pts.size():
		var q: Vector2 = pts[i][0]
		var ang: float = (pts[i + 1][0] - q).angle() if i < pts.size() - 1 else (q - pts[i - 1][0]).angle()
		var show: float = i * K.fs_show
		var act: float = maxf(K.fs_lead + (pts[i][1] - t0) * rate, show + 0.5)
		_print(g, e, q, ang, show, act, tag, i % 2 == 0 if not back else i % 4 == 0)
		if not back: continue
		# 되밟기: 마지막 발자국부터 거꾸로, 온 길과 같은 빠르기로
		var end: float = maxf(K.fs_lead + (pts[-1][1] - t0) * rate, (pts.size() - 1) * K.fs_show + 0.5)
		var show2: float = end + 0.1 + (pts.size() - 1 - i) * K.fs_show
		var act2: float = maxf(end + MD.bk_wait + (pts[-1][1] - pts[i][1]) * rate, show2 + 0.6)
		_print(g, e, q, ang + PI, show2, act2, "Mf%dbp%d" % [e.v.fk, pi], i % 4 == 2, "print:gold")
		if i == 0: _turn_back(g, e, end, pts[-1][0])

## 되밟기 직전: 길 끝에서 탈이 찢어지게 웃으며 돌아선다 (t 초 뒤)
static func _turn_back(g, e, t: float, q: Vector2) -> void:
	P.later(g, e, t, func(g2, _e2):
		g2.efx("meari-twist", q.x, q.y, {"over": true, "a": 0.9, "sc": 0.8})
		g2.sfx("warn", 0.2, 0.4, true))

## 부르는 소리: 혼 고리가 맺혔다 퍼지고, 같은 각도로 메아리 고리 둘이 되풀이된다 (첫 고리가 다음 고리의 길을 보여 준다)
static func _call(g, e) -> void:
	e.v.co = e.v.get("co", 0.0) + PI / K.cl_n
	var off: float = e.v.co
	P.charged_ring(g, e.x, e.y, K.cl_n, K.cl_sp, off, "soul:white", K.cl_t)
	for j in [1, 2]:
		P.later(g, e, j * K.cl_echo, func(g2, e2): P.charged_ring(g2, e2.x, e2.y, K.cl_n, K.cl_sp, off, "dew:silver", K.cl_t))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	_record(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.45) * 56.0, 78.0 + sin(e.pt * 1.1) * 5.0)
	if not e.cd.has("f"): e.cd["f"] = K.fs_first
	if P.tick(g, e, "f", K.fs_iv):
		var back: bool = g.deep(e) >= 1
		if back: e.cd["f"] += MD.bk_late
		_footsteps(g, e, K.fs_rate, back)
	if not e.cd.has("c"): e.cd["c"] = K.cl_first
	if P.tick(g, e, "c", K.cl_iv): _call(g, e)

# ══ 2) 탈놀이
## 탈 하나가 (x, y) 에 떠오른다 (dur 초)
static func _mask(g, x: float, y: float, face: String, dur: float) -> void:
	g.efx("efx-dokkaebi-poof", x, y, {"sc": 0.8, "a": 0.8})
	g.efx("meari-mask" + face, x, y, {"dur": dur, "a": 1.0})

## 비틀릴지 정한다: 반반이되 같은 결과가 세 번 이어지지 않게
static func _twist(g, e) -> bool:
	var h: Array = e.v.get("th", [])
	var tw: bool = g.rng.randf() < 0.55
	if h.size() >= 2 and h[-1] == h[-2]: tw = not h[-1]
	h.append(tw)
	if h.size() > 3: h.pop_front()
	e.v.th = h
	return tw

## 흉내가 끝나는 순간 (mk_fake): 비틀리면 탈이 귀까지 찢어지게 웃고(meari-twist), 아니면 하얗게 번쩍이며 그대로 굳는다
static func _reveal(g, x: float, y: float, tw: bool) -> void:
	if tw:
		g.efx("meari-twist", x, y + 2.0, {"over": true, "a": 1.0})
		g.sfx("warn", 0.2, 0.45, true)
	else:
		g.efx("efx-flash-white", x, y, {"a": 0.8})
		g.sfx("tick", 0.1, 0.35, true)

## 흉내 1 · 홀짝 (홍란): 여섯 칸 중 한쪽(홀 또는 짝)에 홍란의 금빛 띠 → 비틀리면 반대쪽 칸에 흰 띠, 아니면 같은 칸이 하얗게 → 흰 띠 칸에 탈이 쏟아진다
static func _mimic_holjjak(g, e, tw: bool) -> void:
	var cw: float = g.W / 6.0
	var par: int = g.rng.randi() % 2
	var fin: int = 1 - par if tw else par
	var mx: float = g.W / 2.0
	var my := 128.0
	_mask(g, mx, my, "", K.mk_fake + K.mk_true + 0.4)
	for c in 6:
		var x: float = cw * (c + 0.5)
		if c % 2 == par: P.warn_line(g, x, -10.0, P.DOWN, K.mk_fake, 14.0, HONG, 520.0)
		if c % 2 != fin: continue
		P.later(g, e, K.mk_fake, func(g2, e2):
			P.warn_line(g2, x, -10.0, P.DOWN, K.mk_true, 14.0, COL, 520.0)
			P.later(g2, e2, K.mk_true, func(g3, e3):
				for j in K.hj_n: P.later(g3, e3, j * K.hj_gap, func(g4, _e4): g4.shoot(x, -6.0, P.DOWN, K.hj_sp, "tal:white"))))
	P.later(g, e, K.mk_fake, func(g2, _e2): _reveal(g2, mx, my, tw))

## 흉내 2 · 일제 포격 (스칼렛): 화면 가장자리에 탈이 붙어 스칼렛의 진홍 가로줄 다섯 → 비틀리면 줄이 반 칸 어긋난 자리에 흰 줄, 아니면 같은 줄이 하얗게 →
## 흰 줄을 따라 탈이 빠르기를 달리해 셋씩 날아간다. 줄 사이(bs_dy)가 안전하다
static func _mimic_broadside(g, e, tw: bool) -> void:
	e.v.bsd = -e.v.get("bsd", 1.0)
	var left: bool = e.v.bsd > 0.0
	var x0: float = 4.0 if left else g.W - 4.0
	var ain: float = 0.0 if left else PI
	var tp = g.target_for(e.x, e.y)
	var yc: float = clamp(tp.y + (g.rng.randf() - 0.5) * K.bs_dy, 196.0, g.H - 84.0)
	var sh: float = K.bs_dy / 2.0 * (1.0 if g.rng.randf() < 0.5 else -1.0)
	var mx: float = 18.0 if left else g.W - 18.0
	_mask(g, mx, yc - K.bs_dy * 2.0 - 26.0, "-cry", K.mk_fake + K.mk_true + 0.4)
	for i in K.bs_n:
		var y: float = yc + (i - (K.bs_n - 1) / 2.0) * K.bs_dy
		P.warn_line(g, x0, y, ain, K.mk_fake, 6.0, SCAR, g.W)
		var y2: float = y + (sh if tw else 0.0)
		P.later(g, e, K.mk_fake, func(g2, e2):
			P.warn_line(g2, x0, y2, ain, K.mk_true, 6.0, COL, g2.W)
			P.later(g2, e2, K.mk_true, func(g3, _e3):
				for s in K.bs_sp: g3.shoot(x0, y2, ain, s, "tal:white", {"ghost": 0.08})))
	P.later(g, e, K.mk_fake, func(g2, _e2): _reveal(g2, mx, yc - K.bs_dy * 2.0 - 26.0, tw))

## 흉내 3 · 도깨비불 포위 (홍란): 기체 둘레에 푸른 도깨비불이 흐리게 둘러서고 한 곳이 빈다 → 비틀리면 빈 자리가 반대편으로 옮겨 가고
## (반대편 불이 꺼지고 빈 자리에 새 불), 불이 모두 하얗게 바뀐 뒤 가운데로 덮친다. 빈 자리로 빠져나간다
static func _mimic_wisps(g, e, tw: bool) -> void:
	e.v.wk = e.v.get("wk", 0) + 1
	var tag := "Mw%d" % e.v.wk
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clamp(tp.x, 40.0, g.W - 40.0), clamp(tp.y, 190.0, g.H - 40.0))
	var n: int = K.wi_n
	var gi: int = g.rng.randi() % n
	var oi: int = (gi + n / 2) % n
	var a0: float = g.rng.randf() * TAU
	var T2: float = K.mk_fake + K.mk_true
	_mask(g, c.x, clamp(c.y - K.wi_r - 30.0, 110.0, g.H), "-crack", T2 + 0.4)
	for i in n:
		if i == gi: continue
		var a: float = a0 + float(i) / n * TAU
		var q: Vector2 = c + Vector2(cos(a), sin(a)) * K.wi_r
		if q.x < 4.0 or q.x > g.W - 4.0 or q.y < 4.0 or q.y > g.H - 4.0: continue
		var o := {"halt": 0.001, "hold": T2, "ghost": T2, "tag": tag}
		if tw and i == oi: o["fuse"] = K.mk_fake
		g.shoot(q.x, q.y, a + PI, K.wi_sp, "soul:blue", o)
	P.later(g, e, K.mk_fake, func(g2, _e2):
		_reveal(g2, c.x, clamp(c.y - K.wi_r - 30.0, 110.0, g2.H), tw)
		g2.morph(tag, {"kind": "soul:white"})
		if tw:
			var ag: float = a0 + float(gi) / n * TAU
			var qg: Vector2 = c + Vector2(cos(ag), sin(ag)) * K.wi_r
			var ao: float = a0 + float(oi) / n * TAU
			g2.efx("efx-dokkaebi-poof-blue", c.x + cos(ao) * K.wi_r, c.y + sin(ao) * K.wi_r, {"sc": 0.9})
			if qg.x > 4.0 and qg.x < g2.W - 4.0 and qg.y > 4.0 and qg.y < g2.H - 4.0:
				g2.efx("efx-dokkaebi-poof", qg.x, qg.y, {"sc": 0.9})
				g2.shoot(qg.x, qg.y, ag + PI, K.wi_sp, "soul:white", {"halt": 0.001, "hold": K.mk_true, "ghost": K.mk_true, "tag": tag}))

## 흉내 k 번째 (0 홀짝, 1 일제 포격, 2 도깨비불 포위)
static func _mimic(g, e, k: int, tw: bool) -> void:
	match k:
		0: _mimic_holjjak(g, e, tw)
		1: _mimic_broadside(g, e, tw)
		2: _mimic_wisps(g, e, tw)

static func phase2(g, e) -> void:
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 40.0, 72.0)
	if not e.cd.has("m"): e.cd["m"] = K.mk_first
	if P.tick(g, e, "m", K.mk_iv):
		g.boss_attack(e, "attack2")
		e.v.mk = e.v.get("mk", -1) + 1
		var tw: bool = _twist(g, e)
		_mimic(g, e, e.v.mk % 3, tw)
		if g.deep(e) >= 2:
			# 심도 강화 2: 둘째 탈이 메아리 곁에 함께 떠 기다린다 (얼굴이 다음 흉내를 알려 준다) → 첫 탈이 끝날 무렵 흉내를 시작
			e.v.mk += 1
			var k2: int = e.v.mk % 3
			var tw2: bool = _twist(g, e)
			var mx: float = g.W / 2.0 + (MD.pr_dx if e.v.mk % 4 == 1 else -MD.pr_dx)
			e.cd["m"] += MD.pr_late
			_mask(g, mx, MD.pr_y, ["", "-cry", "-crack"][k2], MD.pr_lead)
			P.later(g, e, MD.pr_lead, func(g2, e2):
				g2.efx("efx-dokkaebi-poof", mx, MD.pr_y, {"sc": 0.8, "a": 0.8})
				g2.boss_attack(e2, "attack2")
				_mimic(g2, e2, k2, tw2))
	if P.tick(g, e, "r", K.r2_iv):
		e.v.rs = -e.v.get("rs", 1.0)
		P.charged_ring(g, e.x, e.y, K.r2_n, K.r2_sp, g.rng.randf() * TAU, "tal:white", 0.45, {"av": e.v.rs * K.r2_av})

# ══ 3) 머리카락 그물
## 그물: 메아리 몸에서 흰 머리카락이 쏟아져(meari-hair) 기체 둘레에 매듭이 퍼진다(흐림, 메아리 쪽부터 양쪽으로 감아 돈다).
## nt_hold 초에 매듭이 모두 가운데로 조여 들고, 가운데 닿기 전 끊어진다. 빠진 매듭 자리(틈) 하나로 빠져나간다
static func _net(g, e) -> void:
	g.boss_attack(e, "attack3")
	e.v.nk = e.v.get("nk", 0) + 1
	e.v.net_t = e.pt
	var tp = g.target_for(e.x, e.y)
	var R: float = K.nt_r
	var c := Vector2(clamp(tp.x, 46.0, g.W - 46.0), clamp(tp.y, 210.0, g.H - 46.0))
	var tag := "Mn%d_%d_%d" % [e.v.nk, int(c.x), int(c.y)]
	# 틈: 화면 안에 있는 쪽으로
	var ga := 0.0
	for k in 10:
		ga = g.rng.randf() * TAU
		var gq: Vector2 = c + Vector2(cos(ga), sin(ga)) * R
		if gq.x > 18.0 and gq.x < g.W - 18.0 and gq.y > 150.0 and gq.y < g.H - 14.0: break
	var ab: float = (Vector2(e.x, e.y) - c).angle()
	var sp: float = R / K.nt_close
	var life: float = K.nt_close * 0.9
	g.efx("meari-hair", e.x, e.y + 8.0, {"under": true, "a": 0.9, "sp": 1.2 / (K.nt_spread + 0.5)})
	g.sfx("warn", 0.2, 0.4, true)
	for i in K.nt_n:
		if i < K.nt_gap or i > K.nt_n - 1 - K.nt_gap: continue
		var a: float = ga + float(i) / K.nt_n * TAU
		var q: Vector2 = c + Vector2(cos(a), sin(a)) * R
		if q.x < -10.0 or q.x > g.W + 10.0 or q.y < -10.0 or q.y > g.H + 10.0: continue
		var d: float = absf(angle_difference(a, ab)) / PI * K.nt_spread
		P.later(g, e, d, func(g2, _e2):
			var w: float = K.nt_hold - d
			g2.shoot(q.x, q.y, a + PI, sp, "knot:white", {"halt": 0.001, "hold": w, "ghost": w, "fuse": w + life, "tag": tag, "nopop": true}))
	P.later(g, e, K.nt_hold, func(g2, _e2):
		g2.efx("meari-laugh", e.x, e.y, {"a": 0.9})
		g2.sfx("tick", 0.1, 0.4, true))
	P.later(g, e, K.nt_hold + life, func(g2, _e2):
		g2.efx("efx-pop-white", c.x, c.y, {"sc": 1.4})
		g2.efx("meari-step", c.x, c.y, {"sc": 1.6}))
	# 그물이 끊어질 무렵 웃음 박자 (그물 안에 갇힌 동안 겹치지 않게)
	P.later(g, e, K.lb_after, func(g2, e2):
		g2.boss_attack(e2, "attack3")
		_laugh(g2, e2))

## 웃음 박자: 히·히·히·하! 기체 둘레 세 쌍과 기체 자리 하나에 탈 표식이 흐리게 떠 있다가, 웃음 박자마다(메아리 몸에서 웃음 물결) 차례로 터진다.
## 표식마다 터지기까지 남은 시간만큼 고리가 줄어든다 (그리기 훅)
static func _laugh(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clamp(tp.x, 24.0, g.W - 24.0), clamp(tp.y, 160.0, g.H - 20.0))
	var a0: float = g.rng.randf() * TAU
	g.efx("meari-bell", e.x + 10.0, e.y - 22.0, {"a": 1.0})
	for k in K.lb_beats.size():
		var bt: float = K.lb_beats[k]
		P.later(g, e, bt, func(g2, e2):
			g2.efx("meari-laugh", e2.x, e2.y + 4.0, {"a": 1.0, "sc": 1.0 + 0.25 * k}))
		var last: bool = k == K.lb_beats.size() - 1
		var spots: Array = []
		if last: spots = [c]
		else:
			for s in 2:
				var a: float = a0 + k * PI / 3.0 + s * PI
				spots.append(Vector2(clamp(c.x + cos(a) * K.lb_r, 10.0, g.W - 10.0), clamp(c.y + sin(a) * K.lb_r, 130.0, g.H - 10.0)))
		for q in spots:
			var off: float = g.rng.randf() * TAU
			g.shoot(q.x, q.y, P.DOWN, 0.0, "tal:gold", {"ghost": bt + 0.05, "fuse": bt, "tag": "Ml", "nopop": true, "on_fuse": func(g3, b):
				g3.efx("meari-laugh", b.x, b.y, {"a": 0.9, "sc": 0.7})
				if last:
					P.ring_at(g3, b.x, b.y, K.lb_fn, K.lb_fsp, off, "tal:gold", {"ghost": 0.1})
					P.ring_at(g3, b.x, b.y, K.lb_fn, K.lb_fsp * 0.62, off + PI / K.lb_fn, "tal:white", {"ghost": 0.1})
				else:
					P.ring_at(g3, b.x, b.y, K.lb_n, K.lb_sp, off, "tal:gold", {"ghost": 0.1})})

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 30.0, 70.0)
	if not e.cd.has("n"): e.cd["n"] = K.nt_first
	if P.tick(g, e, "n", K.nt_iv): _net(g, e)

# ══ 바닥(체력 12% 아래) · 일그러진 메아리
static func _echo_at(g, j: int) -> Vector2:
	return Vector2(g.W / 2.0 + (-K.fe_dx if j == 1 else K.fe_dx), K.fe_y)

## 탈 부채 한 번: 가는 흰 예고선(방향) → 그 자리에 탈이 맺혔다 날아간다
static func _fan_from(g, x: float, y: float, angs: Array, kind: String) -> void:
	for a in angs:
		P.warn_line(g, x, y, a, K.fe_t, 2.0, COL, 120.0)
		P.charged(g, x, y, a, K.fe_sp, kind, K.fe_t, {"no_fx": true})
	g.efx("meari-laugh", x, y, {"a": 0.8, "sc": 0.6})

## 메아리가 탈 부채를 쏘면, 양옆 잔상이 fe_echo 초씩 늦게 같은 각도 그대로 되풀이한다 (첫 부채가 다음 둘의 길을 보여 준다)
static func _voice(g, e) -> void:
	g.boss_attack(e, "attack")
	var a: float = P.aim(g, e)
	var angs: Array = []
	for i in K.fe_n: angs.append(a + (float(i) / (K.fe_n - 1) - 0.5) * K.fe_spread)
	_fan_from(g, e.x, e.y + 4.0, angs, "tal:white")
	for j in [1, 2]:
		var q: Vector2 = _echo_at(g, j)
		P.later(g, e, j * K.fe_echo, func(g2, _e2): _fan_from(g2, q.x, q.y, angs, "tal:gold" if j == 1 else "tal:white"))

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	_record(g, e)
	e.v.pos = Vector2(g.W / 2.0, 70.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e, "attack")
		# 이펙트: 메아리가 귀까지 찢어지게 웃고, 양옆에 일그러진 잔상이 맺힌다 (잔상은 표시 광선 "x-meari-echo" 를 그리기 훅이 그린다)
		g.efx("meari-twist", e.x, e.y + 6.0, {"over": true, "sc": 2.0, "a": 1.0})
		g.efx("meari-laugh", e.x, e.y, {"sc": 2.0})
		g.shake = maxf(g.shake, 0.4)
		for j in [1, 2]:
			var q: Vector2 = _echo_at(g, j)
			g.beam(q.x, q.y, 0.0, {"warn": 999.0, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": "x-meari-echo"})
			g.efx("efx-dokkaebi-poof", q.x, q.y, {"sc": 1.3})
		e.cd["fe"] = 1.4
		e.cd["ff"] = 2.2
	if P.tick(g, e, "fe", K.fe_iv): _voice(g, e)
	if P.tick(g, e, "ff", K.ff_iv): _footsteps(g, e, K.ff_rate)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 엿듣는 탈: 기체 옆 위(좌우 번갈아)에 웃는 탈이 떠서 엿듣다가, 기체 쪽 세 갈래 예고선 → 같은 세 갈래를 세 번 되풀이해 말한다
static func meari_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1m"): e.cd["L1m"] = K.L1_first
	if not P.tick(g, e, "L1m", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var x: float = tp.x + e.v.L1s * K.L1_dx
	if x < 20.0 or x > g.W - 20.0: x = tp.x - e.v.L1s * K.L1_dx
	x = clamp(x, 20.0, g.W - 20.0)
	var y: float = clamp(tp.y - 76.0, 124.0, g.H - 150.0)
	_mask(g, x, y, "", K.L1_listen + K.L1_t + K.L1_rep * 2.0 + 0.4)
	P.later(g, e, K.L1_listen, func(g2, e2):
		var tp2 = g2.target_for(x, y)
		var a: float = atan2(tp2.y - y, tp2.x - x)
		for i in K.L1_n:
			P.warn_line(g2, x, y + 4.0, a + (i - 1) * K.L1_spread, K.L1_t, 2.0, GOLD, 150.0)
		P.later(g2, e2, K.L1_t, func(g3, e3):
			g3.efx("meari-laugh", x, y + 4.0, {"sc": 0.6})
			for r in 3:
				P.later(g3, e3, r * K.L1_rep, func(g4, _e4):
					for i in K.L1_n: g4.shoot(x, y + 4.0, a + (i - 1) * K.L1_spread, K.L1_sp, "tal:gold" if r == 0 else "tal:white", {"ghost": 0.06}))))

## 겹 2 · 방울 머리발: 기체 양옆 위에서 머리 장식 방울이 딸랑이고, 흰 머리카락 두 가닥이 늘어진 예고 → 머리카락이 기체 쪽으로 조여 들며 쓸고 간다
static func meari_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2b"): e.cd["L2b"] = K.L2_first
	if not P.tick(g, e, "L2b", K.L2_iv): return
	# 3페이즈: 그물이 조여 드는 동안은 미룬다
	if e.phase == 2 and e.pt - e.v.get("net_t", -99.0) < K.nt_hold + K.nt_close:
		e.cd["L2b"] = K.L2_retry
		return
	var tp = g.target_for(e.x, e.y)
	for s in [-1.0, 1.0]:
		var x: float = clamp(tp.x + s * K.L2_dx, 6.0, g.W - 6.0)
		g.efx("meari-bell", x, 6.0, {"a": 1.0})
		g.beam(x, -6.0, P.DOWN, {"warn": K.L2_warn, "life": K.L2_life, "width": K.L2_w, "color": COL, "len": 500.0, "vx": -s * K.L2_vx})

# ══ 그리기 (보기용, 판정 없음. 호스트·게스트 각자)
static func draw_fx(c, g, e) -> void:
	var nets := {}
	var steps := {}
	for b in g.bul:
		if b.dead or b.tag == "": continue
		if b.tag.begins_with("Mn"):
			if not nets.has(b.tag): nets[b.tag] = []
			nets[b.tag].append(b)
		elif b.tag.begins_with("Mf"):
			if not steps.has(b.tag): steps[b.tag] = []
			steps[b.tag].append(b)
		elif b.tag.begins_with("Mw") and b.t < b.ghost:
			# 흉내 도깨비불: 흐린 동안 불마다 고리를 둘러 빈 자리가 보이게 (흉내는 푸른빛, 참은 흰빛). 덮치기 직전 깜빡인다
			var blue: bool = b.b == g.A.bullets.get("soul:blue")
			var rem2: float = b.ghost - b.t
			var bl2: float = 1.0 if rem2 > 0.25 else 0.4 + 0.6 * float(int(b.t * 16.0) % 2)
			D.ring(c, Vector2(b.x, b.y), 5.5, Color("5fa8ff") if blue else Color(COL), 0.8 * bl2)
		elif b.tag == "Ml":
			# 웃음 표식: 터지기까지 남은 시간만큼 고리가 줄어든다. 마지막 0.2초는 하얗게 깜빡인다
			var rem: float = b.fuse - b.t
			var q := Vector2(b.x, b.y)
			var r: float = 6.0 + rem * 11.0
			var bl: float = 1.0 if rem > 0.2 else 0.5 + 0.5 * float(int(b.t * 16.0) % 2)
			D.ring(c, q, r, Color(GOLD), 0.75 * bl)
			if rem < 0.2: D.ring(c, q, 7.0, Color.WHITE, 0.8 * bl)
	for tg in nets: _draw_net(c, g, e, tg, nets[tg])
	for tg in steps: _draw_steps(c, g, tg, steps[tg])
	for bm in g.beams:
		if not bm.dead and bm.style == "x-meari-echo": _draw_echo(c, g, e, Vector2(bm.x, bm.y), bm.t)

## 그물: 매듭을 그물 가운데 둘레 각도 순으로 이어 머리 가닥을 그린다 (틈은 잇지 않는다). 펼쳐지는 동안은 메아리 몸에서 가닥이 흘러내린다
static func _draw_net(c, g, e, tg: String, bs: Array) -> void:
	var p: PackedStringArray = tg.substr(2).split("_")
	if p.size() < 3: return
	var ctr := Vector2(float(p[1]), float(p[2]))
	bs.sort_custom(func(a, b): return (Vector2(a.x, a.y) - ctr).angle() < (Vector2(b.x, b.y) - ctr).angle())
	var r: float = Vector2(bs[0].x, bs[0].y).distance_to(ctr)
	var lim: float = maxf(4.0, TAU * r / K.nt_n * 1.7)
	var cl := Color(COL)
	for i in bs.size():
		var a = bs[i]
		var b2 = bs[(i + 1) % bs.size()]
		var qa := Vector2(a.x, a.y)
		var qb := Vector2(b2.x, b2.y)
		if qa.distance_to(qb) > lim: continue
		var k: float = 0.3 + 0.25 * clampf(a.t / maxf(a.ghost, 0.01), 0.0, 1.0) if a.t < a.ghost else 0.85
		var m: Vector2 = (qa + qb) / 2.0 + (qb - qa).orthogonal().normalized() * sin(g.time * 6.0 + i) * 1.2
		c.draw_polyline(PackedVector2Array([qa, m, qb]), Color(cl, k), 1.0, true)
	# 틈: 양 끝에 금빛 꺾쇠와 그 사이 끊긴 호 (어디로 빠져나갈지 바로 보이게). 그물이 조여 들면 같이 좁혀진다.
	# 화면 밖이라 빠진 매듭도 있으므로, 틈은 정해 둔 폭(nt_gap)과 맞는 빈자리로 찾는다
	for i in bs.size():
		var g0 := Vector2(bs[i].x, bs[i].y)
		var g1 := Vector2(bs[(i + 1) % bs.size()].x, bs[(i + 1) % bs.size()].y)
		var dg: float = g0.distance_to(g1)
		var full: float = r * 2.0 * sin(PI * (K.nt_gap * 2 + 1) / K.nt_n)
		if absf(dg - full) > full * 0.12: continue
		var a0: float = (g0 - ctr).angle()
		var sw: float = angle_difference(a0, (g1 - ctr).angle())
		var gold := Color("ffd24a")
		for q in [[g0, 1.0], [g1, -1.0]]:
			var dir: Vector2 = (q[0] - ctr).normalized()
			var p0: Vector2 = q[0] + dir.orthogonal() * -5.0 * signf(sw) * q[1] * -1.0
			c.draw_line(p0 - dir * 6.0, p0 + dir * 6.0, Color(gold, 0.95), 1.5, true)
		for j in 3: c.draw_arc(ctr, r, a0 + sw * (0.17 + j * 0.25), a0 + sw * (0.33 + j * 0.25), 6, Color(gold, 0.95), 2.0, true)
		break
	# 펼쳐지는 동안: 메아리 몸에서 그물로 흘러내리는 머리 가닥 몇
	var b0 = bs[0]
	if b0.t < b0.ghost and e.state == "fight":
		var from := Vector2(e.x, e.y + 10.0)
		var step: int = maxi(1, bs.size() / 9)
		var kk: float = 0.35 * clampf(1.0 - b0.t / maxf(b0.ghost, 0.01), 0.2, 1.0)
		for i in range(0, bs.size(), step):
			var to := Vector2(bs[i].x, bs[i].y)
			var pts := PackedVector2Array()
			for j in 9:
				var u: float = j / 8.0
				var q: Vector2 = from.lerp(to, u)
				pts.append(q + (to - from).orthogonal().normalized() * sin(u * 7.0 + g.time * 4.0 + i) * 4.0 * sin(u * PI))
			c.draw_polyline(pts, Color(cl, kk), 1.0, true)

## 발자국: 흐린 발자국끼리 옅은 길로 잇고, 지금 밟히는(맞는) 가장 앞 발자국 자리에 그 기체의 일그러진 흰 그림자(메아리)가 선다
static func _draw_steps(c, g, tg: String, bs: Array) -> void:
	var back: bool = tg.get_slice("p", 0).ends_with("b")   # 되밟는 길 (심도 강화 1)
	var cl := Color(HONG if back else COL)
	var front = null
	for i in bs.size():
		var b = bs[i]
		if i > 0:
			var pv = bs[i - 1]
			var qa := Vector2(pv.x, pv.y)
			var qb := Vector2(b.x, b.y)
			if qa.distance_to(qb) < 40.0 and (pv.t < pv.ghost or b.t < b.ghost): c.draw_line(qa, qb, Color(cl, 0.4 if back else 0.16), 1.0, true)
		if b.t >= b.ghost: front = b
	if front == null: return
	var pi: int = int(tg.get_slice("p", 1))
	if pi >= g.players.size(): return
	var pl = g.players[pi]
	var sheet: Dictionary = g.A.chars[pl.look].sheet
	var src: Rect2 = g.A.char_src(sheet, 0)
	var dst: Rect2 = g.A.char_dst(sheet, front.x, front.y)
	# 가로 띠 넷으로 잘라 어긋나게: 일그러진 메아리
	var n := 4
	for s in n:
		var sy: float = src.size.y * s / n
		var dy: float = dst.size.y * s / n
		var jx: float = sin(g.time * 23.0 + s * 2.1) * 2.0
		var sr := Rect2(src.position + Vector2(0.0, sy), Vector2(src.size.x, src.size.y / n))
		var dr := Rect2(dst.position + Vector2(jx, dy), Vector2(dst.size.x, dst.size.y / n))
		c.draw_texture_rect_region(sheet.tex, dr, sr, Color(2.4, 2.4, 2.7, 0.38))   # 하얗게 바랜 그림자

## 바닥 패턴의 잔상: 메아리 그림을 하얗게, 가로 띠마다 어긋나게 일그러뜨려 그린다 (그림이 없으면 흰 탈)
static func _draw_echo(c, g, e, q: Vector2, t: float) -> void:
	var fa: float = clampf(t / 0.7, 0.0, 1.0) * (0.5 + 0.1 * sin(g.time * 5.0))
	if not g.A.bosses.has("meari"):
		D.ring(c, q, 9.0, Color(COL), fa)
		return
	var B: Dictionary = g.A.bosses["meari"].sheet
	var an: Dictionary = B.meta.animations
	var fl: Array = an.idle.frames
	var fr: int = int(fl[int(g.time * float(an.idle.fps)) % fl.size()])
	var src: Rect2 = g.A.boss_src(B, fr)
	var ds: Vector2 = g.A.boss_size(B)
	var dst := Rect2(q - ds / 2.0, ds)
	var n := 6
	for s in n:
		var jx: float = sin(g.time * 17.0 + s * 1.7 + q.x) * (1.5 + 2.5 * float(s % 2))
		var sr := Rect2(src.position + Vector2(0.0, src.size.y * s / n), Vector2(src.size.x, src.size.y / n))
		var dr := Rect2(dst.position + Vector2(jx, dst.size.y * s / n), Vector2(dst.size.x, dst.size.y / n))
		c.draw_texture_rect_region(B.white, dr, sr, Color(0.95, 0.94, 1.0, fa * 0.3))
		c.draw_texture_rect_region(B.tex, dr, sr, Color(1.6, 1.6, 1.8, fa * 0.4))

var boss := {
	"id": "meari", "name": "메아리", "title": "흉내 내는 흰 범", "color": COL, "music": "boss-meari",
	# 페이즈별 체력: 같은 세계의 홍란과 같다 (임시값)
	"phase_t": [20, 26, 30], "r": 15.0, "score": 5000,
	"phase_names": ["메아리 발자국", "탈놀이", "머리카락 그물"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 엿듣는 탈, 3구역 + 방울 머리발
	"layers": [func(g, e): meari_l1(g, e), func(g, e): meari_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
}
