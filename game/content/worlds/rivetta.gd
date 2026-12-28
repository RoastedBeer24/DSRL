# 태엽 공중 도시의 두 번째 구역 보스: 에이스 파일럿 리베타. clockwork.gd 의 more_bosses 로 이어진다.
# 빨간 증기 복엽기를 타고 싸운다. 제자리에 떠 있지 않고 화면 밖으로 치솟았다가 경고(몸이 지나갈 길 띠, 화면 가장자리 표시)와 함께
# 다시 들어오며 공격한다. 밖에 있는 동안은 무적이다(run.gd foe_away). 몸이 지나갈 길은 언제나 예고 띠로 먼저 보이고, 날개 기총이 쏠 곳은
# 그 위의 짧은 붉은 줄로, 쏘지 않는 곳(빈틈)은 비워 둔다.
#   1 기총소사: 급강하 → 화면을 가로지르며 날개 기총 두 정이 끊어 쏜다(쏘고 쉬는 박자가 곧 빈틈). 두 번 왕복, 빈틈은 반 칸 어긋난다
#   2 폭격: 높이 가로지르며 폭탄을 떨군다. 떨어질 자리마다 그림자 원이 커지다 터진다(불꽃 + 파편). 낙하산 병사
#   3 공중전 루프: 화면 가운데서 크게 한 바퀴 돌며 날개 끝 비행운 두 줄을 남기고, 비행운이 굳어 바깥으로 번지는 탄 벽이 된다(엔진이 숨 고른 자리가 틈)
#   바닥 정면 돌파: 기체가 선 세로줄로 정면 급강하. 날개 끝 소용돌이가 옆으로 번진다. 두 번 내리꽂고 한 번 숨 돌린다(숨 돌리는 동안 프로펠러 톱니 고리 + 조준 연사)
#   겹: 윙맨 드론(2구역부터), 난기류(3구역: 돌풍이 화면의 리베타 탄을 옆으로 민다)
# 색은 빨강 + 놋쇠 금 + 흰 비행운. 이펙트는 fx/dsrl/rivetta-*.js (총구 섬광 muzzle, 비행운 puff, 폭탄 그림자 shadow, 폭발 boom,
# 돌풍 gust, 격추 표시 별 star). 탄 모양 tracer(예광탄)·puff(비행운)·bomb(투하 폭탄). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

const COL := "ff4a3a"     # 빨강 (보스 색, 몸이 지나갈 길)
const BRASS := "ffc24a"   # 놋쇠 금 (기총이 쏠 줄)
const CLOUD := "e8f0ff"   # 비행운

const K := {
	"hy": 80.0,                     # 떠 있는 높이
	"gx": 20.0, "gy": 8.0,          # 날개 기총 자리 (몸 가운데에서 좌우·아래)
	"wing": 30.0,                   # 날개 끝 (비행운이 나오는 곳, 그림용)
	"pull": 0.55, "pull_sp": 260.0, # 치솟아 화면 밖으로
	"re_warn": 0.7, "re_sp": 300.0, # 다시 들어오기: 예고, 빠르기
	"body_w": 36.0,                 # 몸이 내리꽂을 세로 띠 폭 (판정 지름 30 + 여유)
	"path_w": 6.0,                  # 날아갈 길 예고선 폭 (가운데 점선이 나는 쪽으로 흐른다)
	# 조준 연사 (떠 있을 때): 날개 사이로 나란한 두 줄 ↔ 기체를 노린 세 줄 부채(ng_fan 간격)를 번갈아
	"ng_warn": 0.5, "ng_n": 7, "ng_gap": 0.06, "ng_sp": 165.0, "ng_twin": 17.0, "ng_fan": 0.34,
	# 프로펠러 톱니 고리 (떠 있을 때): 고리 하나의 탄 수, 겹 수, 겹 사이, 맺힘, 빠르기, 겹마다 도는 각(한 칸의 몇 분의 1)
	"pr_n": 14, "pr_waves": 3, "pr_gap": 0.28, "pr_hold": 0.5, "pr_sp": 76.0, "pr_turn": 0.34,
	# 1) 기총소사: 떠 있는 시간, 길 예고(첫·둘째 왕복), 빠르기, 쏘는 높이(기체보다 ys_up 위), 쏘기 박자(쏘는 길이 on · 한 주기 per), 연사 간격, 탄속
	"hover1": 4.2, "ng1_iv": 1.5, "st_warn": 1.0, "st_warn2": 0.75, "st_sp": 240.0, "ys_up": 120.0,
	"st_on": 64.0, "st_per": 140.0, "st_rate": 0.035, "st_bsp": 150.0, "st_flat": 56.0,
	"st_steam": 62.0, "pr1_iv": 2.3, "dv_step": 15.0, "dv_sp": 34.0, "dv_life": 1.5,   # 증기 탄(쏘는 구간 안), 프로펠러 고리 간격, 급강하 자국 김
	# 2) 폭격: 떠 있는 시간, 폭격 높이, 빠르기, 예고, 낙하 시간, 폭발(불꽃 수·빠르기·수명 = 반지름 약 22), 파편, 융단 간격, 포위 반지름·수, 가운데 늦게
	"hover2": 3.4, "ng2_iv": 1.4, "bb_y": 54.0, "bb_sp": 210.0, "bb_warn": 0.8, "bomb_t": 1.15,
	"fl_n": 8, "fl_sp": 52.0, "fl_life": 0.42, "sh_n": 10, "sh_sp": 72.0, "cp_dx": 70.0, "rg_r": 56.0, "rg_n": 5, "late": 0.55,
	"para_cap": 3, "para_life": 7.5, "para_iv": 1.8, "para_sp": 26.0, "para_fan": 0.32, "pr2_iv": 2.4,
	# 3) 공중전 루프: 떠 있는 시간, 고리 반지름·중심 높이·좌우 치우침, 빠르기, 예고, 비행운 간격, 날개 끝 간격, 굳기까지, 번지는 빠르기
	"hover3": 2.6, "ng3_iv": 1.2, "pr3_iv": 2.2, "lp_r": 78.0, "lp_cy": 205.0, "lp_dx": 34.0, "lp_sp": 255.0, "lp_warn": 1.0,
	"lp_step": 13.0, "lp_wing": 12.0, "lp_arcs": 12, "lp_hold": 0.55, "lp_sp0": 44.0,
	# 바닥 정면 돌파: 예고, 빠르기, 소용돌이 간격·옆 빠르기, 두 번 내리꽂은 뒤 쉬는 시간
	# 김: 몸 띠 가장자리(body_w/2)에서 생겨 fd_ghost 초 흐리다가 fd_vx 로 천천히 출발해 fd_max 까지 빨라진다 (띠 옆 피신처 위에서 갑자기 생기지 않게)
	"fd_warn": 1.0, "fd_sp": 380.0, "fd_step": 34.0, "fd_vx": 16.0, "fd_max": 54.0, "fd_ghost": 0.45, "fd_rest": 3.4,
	# 숨 돌리는 동안(발악 볼거리): 프로펠러 톱니 고리 간격·고리 탄 수(맺힘이 예고. 떠 있을 때 14보다 성겨 겹쳐도 덜 막힌다), 조준 연사 간격(금빛 예고선)
	"fd_pr_iv": 1.4, "fd_pr_n": 13, "fd_ng_iv": 0.95,
	# 겹 1 윙맨 드론, 겹 2 난기류(미는 빠르기, 예고, 미는 시간)
	# 윙맨: 편대(V자 넷), 자리(가운데에서 안쪽·바깥쪽), 교차 사격 각(아래에서 기울기), 예고, 한 줄 탄 수
	"L1_iv": 9.0, "L1_first": 3.2, "L1_in": 48.0, "L1_out": 100.0, "L1_ang": 0.42, "L1_warn": 0.6, "L1_n": 6,
	"L2_iv": 8.6, "L2_first": 5.0, "L2_wx": 46.0, "L2_warn": 0.8, "L2_t": 2.4,
}

# 심도 강화 (g.deep. 임시값). 강화 1(기총소사): 두 번 가로지른 뒤 한 번 더, 이번에는 비스듬히(rise 만큼 내려가며) 지나가고 탄도 그만큼 기울어 쏟아진다.
# 그만큼 연사를 rate 로 늦추고 떠 있는 시간을 hover 로 늘린다.
# 강화 2(공중전 루프): 비행운 고리가 굳은 뒤 sq_t 초 동안 sq_sp 로 안쪽으로 조였다가 바깥으로 번진다. 조일 자리는 tell 초 전부터 고리로 보인다. 비행운 간격 step
const KD := {"rise": 54.0, "warn": 1.0, "rate": 0.046, "hover": 5.0,
	"sq_t": 0.7, "sq_sp": 40.0, "tell": 0.9, "step": 14.5}

# ══ 비행 (호스트). 점들을 지나는 매끈한 길(캐트멀-롬)을 정한 빠르기로 날아간다. 매 걸음 _fly 가 e.v.pos 를 길 위로 옮긴다

static func _spline(pts: Array, per := 8) -> Array:
	var out := []
	var n := pts.size()
	for i in n - 1:
		var p0: Vector2 = pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[i + 1]
		var p3: Vector2 = pts[mini(i + 2, n - 1)]
		for j in per:
			var t := float(j) / per
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(pts[n - 1])
	return out

## 길(촘촘한 점들)을 sp 로 날아가는 계획. delay 초 동안은 첫 점에 머문다(예고 시간). 날아가는 시간을 돌려준다
static func _plan(e, path: Array, sp: float, delay := 0.0) -> float:
	var cum := [0.0]
	for i in range(1, path.size()): cum.append(cum[i - 1] + (path[i] - path[i - 1]).length())
	e.v.fl = {"p": path, "c": cum, "t0": e.pt + delay, "sp": sp}
	return cum[-1] / sp

## 지금 길 위 거리 (날고 있지 않으면 -1)
static func _flown(e) -> float:
	if not e.v.has("fl"): return -1.0
	return (e.pt - e.v.fl.t0) * e.v.fl.sp

static func _point(f: Dictionary, s: float) -> Vector2:
	var c: Array = f.c
	var p: Array = f.p
	if s <= 0.0: return p[0]
	for i in range(1, c.size()):
		if c[i] >= s:
			var k: float = (s - c[i - 1]) / maxf(0.001, c[i] - c[i - 1])
			return p[i - 1].lerp(p[i], k)
	return p[-1]

static func _fly(g, e) -> void:
	if not e.v.has("fl"): return
	var f: Dictionary = e.v.fl
	var s: float = (e.pt - f.t0) * f.sp
	var q: Vector2 = _point(f, s)
	e.v.pos = q
	e.v.move_k = 60.0
	if s >= f.c[-1]:
		e.v.erase("fl")
	elif s > 0.0 and e.v.get("pf", 0.0) <= e.pt and not g.foe_away(e):
		# 이펙트: 배기관에서 비행운 김이 줄줄이 (보기용)
		e.v.pf = e.pt + 0.11
		g.efx("rivetta-puff", e.x + (g.vrng.randf() - 0.5) * 6.0, e.y + 12.0, {"under": true, "a": 0.55, "sc": 0.8})

## 화면 밖의 다른 자리로 옮긴다 (밖에서 밖으로만. 게스트도 미끄러지지 않고 바로 옮긴다)
static func _warp(e, q: Vector2) -> void:
	e.x = q.x; e.y = q.y
	e.v.pos = q
	e.v.move_k = 60.0

## 몸이 지나갈 길: 길을 따라 붉은 띠(맞지 않음, 가운데 점선이 나는 쪽으로 흐른다). 화면 밖 마디는 건너뛴다
static func _warn_path(g, path: Array, t: float, w: float = K.path_w, col := COL) -> void:
	var on := func(q: Vector2) -> bool: return q.x > -10.0 and q.x < g.W + 10.0 and q.y > -10.0 and q.y < g.H + 10.0
	var i := 0
	while i < path.size() - 1:
		var a: Vector2 = path[i]
		var j := i + 1
		while j < path.size() - 1 and (path[j] - a).length() < 14.0: j += 1
		var b: Vector2 = path[j]
		if on.call(a) or on.call(b):
			P.warn_line(g, a.x, a.y, (b - a).angle(), t, w, col, (b - a).length() + 2.0)
		i = j

## 떠 있는 자리 (조금씩 흔들린다)
static func _home(g, e) -> void:
	e.v.pos = Vector2(g.W / 2 + sin(e.pt * 0.7) * 46.0, K.hy + sin(e.pt * 1.3) * 5.0)
	e.v.move_k = 2.5

## 치솟기: 지금 자리에서 비스듬히 위로 화면 밖까지. 날아가는 시간을 돌려준다
static func _pull_up(g, e, sd: float) -> float:
	g.efx("rivetta-puff", e.x, e.y + 10.0, {"sc": 1.6, "a": 0.8, "under": true})   # 이펙트: 엔진을 한껏 돌리며 뿜는 김
	var q := Vector2(e.x, e.y)
	return _plan(e, _spline([q, q + Vector2(sd * 18.0, -40.0), Vector2(clamp(q.x + sd * 50.0, -60.0, g.W + 60.0), -70.0)]), K.pull_sp)

## 다시 들어오기: 떠 있을 자리 위 화면 밖에서, 몸이 내려올 세로 띠가 re_warn 초 보인 뒤 내리꽂듯 들어와 선다
static func _reenter(g, e) -> float:
	var hx: float = g.W / 2 + sin(e.pt * 0.7) * 46.0
	_warp(e, Vector2(hx, -70.0))
	P.warn_line(g, hx, -4.0, P.DOWN, K.re_warn, K.body_w, COL, K.hy + 8.0)
	var dur := _plan(e, _spline([Vector2(hx, -70.0), Vector2(hx, K.hy + 10.0), Vector2(hx, K.hy)], 6), K.re_sp, K.re_warn)
	P.later(g, e, K.re_warn + dur, func(g2, e2):
		g2.efx("rivetta-puff", e2.x, e2.y + 6.0, {"sc": 1.8, "a": 0.7, "under": true}))
	return K.re_warn + dur

## 탄 설정: 리베타의 탄은 모두 이름 "Rw" 를 단다(난기류가 한꺼번에 민다). 돌풍이 부는 동안 쏜 탄은 처음부터 밀린다
static func _o(e, o := {}) -> Dictionary:
	var oo := o.duplicate()
	if not oo.has("tag"): oo["tag"] = "Rw"
	var w: float = e.cd.get("Lgw", 0.0)
	if w != 0.0: oo["wx"] = w
	return oo

# ══ 조준 연사 (떠 있을 때 쓰는 기본기, 모든 페이즈)
## 날개 사이로 나란한 두 줄(가만히 있으면 사이로 빠진다) ↔ 기체를 노린 세 줄 부채(옆으로 크게 비켜야 한다)를 번갈아. 쏠 줄이 금빛 예고선으로 먼저 보인다
static func _nose(g, e) -> void:
	g.boss_attack(e, "attack")
	e.v.nk = e.v.get("nk", 0) + 1
	var twin: bool = e.v.nk % 2 == 1
	var o0 := Vector2(e.x, e.y + K.gy + 4.0)
	var tp = g.target_for(o0.x, o0.y)
	var a: float = atan2(tp.y - o0.y, tp.x - o0.x)
	var n := Vector2(-sin(a), cos(a))
	# 나란한 두 줄: 같은 각도로 옆으로 벌린다. 노린 줄: 가운데 + 양옆 부채(ng_fan) 세 줄, 줄 사이로는 못 빠지니 옆으로 크게 비킨다
	var lines: Array = [[-K.ng_twin, a], [K.ng_twin, a]] if twin else [[0.0, a], [0.0, a - K.ng_fan], [0.0, a + K.ng_fan]]
	for ln in lines:
		var s: Vector2 = o0 + n * float(ln[0])
		var la: float = ln[1]
		P.warn_line(g, s.x, s.y, la, K.ng_warn, 3.0, BRASS, 260.0)
		P.later(g, e, K.ng_warn, func(g2, e2):
			g2.efx("rivetta-muzzle", s.x, s.y, {"rot": la})
			for i in K.ng_n:
				P.later(g2, e2, i * K.ng_gap, func(g3, e3): g3.shoot(s.x, s.y, la, K.ng_sp, "tracer:gold", _o(e3))))

## 프로펠러 톱니 고리: 기수 둘레에 놋쇠 톱니가 고리로 맺혔다가(pr_hold, 맞지 않음) 퍼진다. 겹마다 한 칸의 pr_turn 만큼 돌아
## 프로펠러가 도는 듯한 바람개비 결이 된다. 고리 칸 사이(약 26도)가 빈틈. 도는 방향은 고리마다 번갈아
static func _prop(g, e, n0 := 0) -> void:
	var n: int = n0 if n0 > 0 else K.pr_n   # 고리 하나의 탄 수 (0 이면 기본)
	e.v.pk = e.v.get("pk", 0) + 1
	var dr: float = 1.0 if e.v.pk % 2 else -1.0
	var off0: float = g.rng.randf() * TAU
	g.efx("rivetta-muzzle", e.x, e.y + 6.0, {"rot": P.DOWN, "sc": 1.3})
	for w in K.pr_waves:
		P.later(g, e, w * K.pr_gap, func(g2, e2):
			if e2.dead: return
			var o: Vector2 = Vector2(e2.x, e2.y + 6.0)
			var off: float = off0 + dr * w * K.pr_turn * TAU / n
			if w == 0: g2.efx("efx-gather-gold", o.x, o.y, {"sp": 1.0 / K.pr_hold})
			for i in n:
				var a: float = off + i * TAU / n
				P.charged(g2, o.x + cos(a) * 12.0, o.y + sin(a) * 12.0, a, K.pr_sp, "gear:gold", K.pr_hold, _o(e2, {"no_fx": true})))

static func _hover_step(g, e, iv: float) -> bool:
	_home(g, e)
	if P.tick(g, e, "ng", iv): _nose(g, e)
	if e.v.get("pr_iv", 0.0) > 0.0 and P.tick(g, e, "pr", e.v.pr_iv): _prop(g, e)
	return e.pt >= e.v.get("next", 0.0)

static func _to_hover(e, dur: float, pr_iv := 0.0) -> void:
	e.v.mode = "hover"
	e.v.next = e.pt + dur
	e.v.pr_iv = pr_iv
	e.cd["ng"] = 0.9
	e.cd["pr"] = 0.25

# ══ 1) 기총소사
## 한 번 가로지르기: 화면 밖 위 모서리에서 급강하해 높이 ys 를 가로질러 반대편 위로 빠져나간다.
## 쏘는 곳: 몸이 x ∈ [a0 + k·per, a0 + k·per + on] 을 지날 때 두 정이 연사 → 탄은 그 구간을 날개 폭(gx)만큼 넓힌 곳에 떨어진다.
## 그 사이 (per - on - 2·gx = 36px) 는 한 발도 안 떨어지는 빈틈. 예고: 몸 길 띠 + 쏠 구간마다 금빛 줄
static func _pass(g, e, sd: float, ys: float, a0: float, warn: float) -> float:
	var W: float = g.W
	var x0: float = -50.0 if sd > 0 else W + 50.0
	var pts := [Vector2(x0, -60.0), Vector2(W / 2 - sd * (W / 2 - 25.0), ys - 36.0), Vector2(W / 2 - sd * (W / 2 - 70.0), ys),
		Vector2(W / 2, ys), Vector2(W / 2 + sd * (W / 2 - 70.0), ys), Vector2(W / 2 + sd * (W / 2 - 25.0), ys - 36.0), Vector2(W - x0, -60.0)]
	var path := _spline(pts)
	_warp(e, path[0])
	_warn_path(g, path, warn)
	# 쏠 구간 (몸 x 기준) → 탄이 떨어질 구간을 금빛 줄로
	var k0: int = floori((K.st_flat - a0) / K.st_per) - 1
	for k in range(k0, k0 + 6):
		var lo: float = maxf(a0 + k * K.st_per, K.st_flat)
		var hi: float = minf(a0 + k * K.st_per + K.st_on, W - K.st_flat)
		if hi <= lo: continue
		var c0: float = maxf(lo - K.gx, 0.0)
		var c1: float = minf(hi + K.gx, W)
		P.warn_line(g, c0, ys + K.gy + 10.0, 0.0, warn, 5.0, BRASS, c1 - c0)
	var dur := _plan(e, path, K.st_sp, warn)
	e.v.gun = {"ys": ys, "a0": a0}
	P.later(g, e, warn * 0.6, func(g2, e2): g2.boss_attack(e2, "attack"))
	return warn + dur

## 비스듬한 가로지르기의 기울기와 그때의 총구 방향 (심도 강화 1)
static func _tilt(g) -> float:
	return atan2(KD.rise, g.W - 140.0)

## 심도 강화 1: 비스듬히 가로지르기. 위 모서리에서 들어와 반대편으로 갈수록 낮아진다. 총구도 기울어 탄이 뒤쪽 아래로 비껴 쏟아진다.
## 예고: 몸 길 띠 + 쏠 구간마다 금빛 줄(길과 나란히) + 그 양 끝에서 탄이 갈 쪽으로 뻗는 짧은 줄
static func _pass_slant(g, e, sd: float, ys: float, a0: float, warn: float) -> float:
	var W: float = g.W
	var x0: float = -50.0 if sd > 0 else W + 50.0
	var xa: float = W / 2 - sd * (W / 2 - 70.0)
	var tl: float = _tilt(g)
	var dir := Vector2(sd * cos(tl), sin(tl))
	var xb: float = W - x0
	var pts := [Vector2(x0, ys - 70.0), Vector2(xa, ys), Vector2(W / 2, ys + KD.rise / 2), Vector2(W - xa, ys + KD.rise), Vector2(xb, ys + KD.rise + absf(xb - (W - xa)) * tan(tl))]
	var path := _spline(pts)
	_warp(e, path[0])
	_warn_path(g, path, warn)
	var aim: float = dir.angle() + sd * PI / 2.0
	var k0: int = floori((K.st_flat - a0) / K.st_per) - 1
	for k in range(k0, k0 + 6):
		var lo: float = maxf(a0 + k * K.st_per, K.st_flat)
		var hi: float = minf(a0 + k * K.st_per + K.st_on, W - K.st_flat)
		if hi <= lo: continue
		var c0: float = maxf(lo - K.gx, 0.0)
		var c1: float = minf(hi + K.gx, W)
		var y0: float = ys + (c0 - xa) * sd * tan(tl) + K.gy + 10.0
		var y1: float = ys + (c1 - xa) * sd * tan(tl) + K.gy + 10.0
		P.warn_line(g, c0, y0, atan2(y1 - y0, c1 - c0), warn, 5.0, BRASS, Vector2(c1 - c0, y1 - y0).length())
		P.warn_line(g, c0, y0, aim, warn, 2.5, BRASS, 150.0)
		P.warn_line(g, c1, y1, aim, warn, 2.5, BRASS, 150.0)
	var dur := _plan(e, path, K.st_sp, warn)
	e.v.gun = {"ys": ys, "a0": a0, "xa": xa, "sd": sd}
	P.later(g, e, warn * 0.6, func(g2, e2): g2.boss_attack(e2, "attack"))
	return warn + dur

## 비스듬한 사격: 총구가 날개를 따라 기울고, 탄은 길에 직각으로 나간다
static func _guns_slant(g, e, gn: Dictionary) -> void:
	if e.x < K.st_flat or e.x > g.W - K.st_flat: return
	if fposmod(e.x - gn.a0, K.st_per) > K.st_on: return
	if not P.tick(g, e, "gf", KD.rate): return
	e.v.gk = e.v.get("gk", 0) + 1
	var tl: float = _tilt(g)
	var dir := Vector2(gn.sd * cos(tl), sin(tl))
	var aim: float = dir.angle() + gn.sd * PI / 2.0
	var o: Vector2 = Vector2(e.x, e.y) + Vector2.from_angle(aim) * K.gy
	for s in [-1.0, 1.0]:
		var q: Vector2 = o + dir * s * K.gx
		g.shoot(q.x, q.y, aim, K.st_bsp, "tracer:red" if e.v.gk % 3 else "tracer:gold", _o(e))
		if e.v.gk % 3 == 1: g.efx("rivetta-muzzle", q.x, q.y, {"rot": aim, "sc": 0.8})

## 날개 기총 (가로지르는 동안 매 걸음): 쏘는 구간 안이면 두 정이 아래로 연사. 총구 섬광은 몇 발마다
static func _guns(g, e) -> void:
	var gn = e.v.get("gun")
	if gn == null: return
	if not e.v.has("fl"):
		e.v.erase("gun")
		return
	if gn.has("sd"):
		_guns_slant(g, e, gn)
		return
	if absf(e.y - gn.ys) > 10.0 or e.x < K.st_flat or e.x > g.W - K.st_flat: return
	if fposmod(e.x - gn.a0, K.st_per) > K.st_on: return
	if not P.tick(g, e, "gf", K.st_rate if g.deep(e) < 1 else KD.rate): return
	e.v.gk = e.v.get("gk", 0) + 1
	for sd in [-1.0, 1.0]:
		var x: float = e.x + sd * K.gx
		g.shoot(x, e.y + K.gy, P.DOWN, K.st_bsp, "tracer:red" if e.v.gk % 3 else "tracer:gold", _o(e))
		if e.v.gk % 3 == 1: g.efx("rivetta-muzzle", x, e.y + K.gy, {"rot": P.DOWN, "sc": 0.8})
	# 엔진 증기: 몸 아래로 뜨거운 김 덩이가 느리게 떨어진다 (몸 x 는 늘 쏘는 구간 안 = 금빛 줄 안, 빈틈은 그대로)
	if e.v.gk % 2 == 0:
		g.shoot(e.x, e.y + 10.0, P.DOWN, K.st_steam, "puff:red", _o(e, {"halt": 0.001, "hold": 0.2, "ghost": 0.2}))

## 기총소사 한 바퀴: 치솟기 → 첫 왕복(기체 x 가 쏘는 구간 한가운데) → 둘째 왕복(반대쪽에서 조금 아래, 빈틈이 반 주기 어긋남) → 다시 들어오기
static func _strafe(g, e) -> void:
	e.v.mode = "fly"
	e.v.sk = e.v.get("sk", 0) + 1
	var sd: float = 1.0 if e.v.sk % 2 else -1.0
	var t: float = _pull_up(g, e, -sd)
	P.later(g, e, t, func(g2, e2):
		var tp = g2.target_for(g2.W / 2, 300.0)
		var ys: float = clamp(tp.y - K.ys_up, 120.0, 230.0)
		var a0: float = tp.x - K.st_on / 2.0 + (g2.rng.randf() - 0.5) * 30.0
		var t1: float = _pass(g2, e2, sd, ys, a0, K.st_warn)
		P.later(g2, e2, t1, func(g3, e3):
			var t2: float = _pass(g3, e3, -sd, clamp(ys + 34.0, 120.0, 260.0), a0 + K.st_per / 2.0, K.st_warn2)
			P.later(g3, e3, t2, func(g4, e4):
				if g4.deep(e4) >= 1:   # 심도 강화 1: 한 번 더, 비스듬히
					var tq = g4.target_for(g4.W / 2, 300.0)
					# 기울어 흐르는 만큼 되짚어, 기체 자리에 탄이 떨어지도록 쏠 구간을 맞춘다
					var yq: float = clamp(tq.y - K.ys_up - KD.rise, 96.0, 226.0)
					var bx: float = tq.x + sd * (tq.y - yq - KD.rise / 2.0) * tan(_tilt(g4))
					var t4: float = _pass_slant(g4, e4, sd, yq, bx - K.st_on / 2.0, KD.warn)
					P.later(g4, e4, t4, func(g5, e5):
						var t5: float = _reenter(g5, e5)
						P.later(g5, e5, t5, func(_g6, e6): _to_hover(e6, KD.hover, K.pr1_iv)))
					return
				var t3: float = _reenter(g4, e4)
				P.later(g4, e4, t3, func(_g5, e5): _to_hover(e5, K.hover1, K.pr1_iv)))))

## 급강하 자국 (가로지르기 들머리, 쏘는 높이에 닿기 전): dv_step 마다 지나간 자리 양옆으로 증기 김이 천천히 번지다 사라진다.
## 기체보다 한참 위(ys)에서 짧게(dv_life) 번지고 사라지므로 아래로 내려와 닿지는 않는다
static func _dive_steam(g, e) -> void:
	var gn = e.v.get("gun")
	if gn == null or gn.has("sd") or not e.v.has("fl") or g.foe_away(e): return
	if e.y > gn.ys - 8.0 or e.y < 12.0: return
	var q := Vector2(e.x, e.y)
	var last: Vector2 = e.v.get("dvq", Vector2(-999, -999))
	if (q - last).length() < K.dv_step: return
	e.v.dvq = q
	if last.x <= -900.0 or (q - last).length() > 40.0: return
	var d: Vector2 = (q - last).normalized()
	for sd in [-1.0, 1.0]:
		g.shoot(q.x, q.y, d.angle() + sd * PI / 2, K.dv_sp, "puff:white", _o(e, {"ghost": 0.25, "fuse": K.dv_life, "nopop": true}))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	_fly(g, e)
	_guns(g, e)
	_dive_steam(g, e)
	if not e.v.has("mode"): _to_hover(e, 2.4, K.pr1_iv)
	if e.v.mode == "hover" and _hover_step(g, e, K.ng1_iv): _strafe(g, e)

# ══ 2) 폭격
## 폭발: 불꽃 여덟이 그림자 반지름(약 22)까지 번졌다 꺼지고(그림자 안이 위험), 파편 여섯이 바깥으로 날아간다
static func _boom(g, e, x: float, y: float) -> void:
	g.efx("rivetta-boom", x, y)
	var off: float = g.rng.randf() * TAU
	for i in K.fl_n:
		g.shoot(x, y, off + i * TAU / K.fl_n, K.fl_sp, "flame:orange", _o(e, {"ghost": 0.03, "fuse": K.fl_life, "nopop": true}))
	for i in K.sh_n:
		g.shoot(x, y, off + (i + 0.5) * TAU / K.sh_n, K.sh_sp, "tracer:gold", _o(e, {"ghost": 0.06}))

## 폭탄 하나 투하: 떨어질 자리에 그림자 원이 커지고(t 초), 폭탄(흐림, 맞지 않음)이 그리로 떨어져 터진다
static func _drop(g, e, from: Vector2, to: Vector2, t: float) -> void:
	g.efx("rivetta-shadow", to.x, to.y, {"under": true, "sp": 1.2 / t, "a": 0.95})
	g.shoot(from.x, from.y, (to - from).angle(), (to - from).length() / t, "bomb:red",
		{"ghost": t + 0.1, "fuse": t, "nopop": true, "on_fuse": func(g2, _b): if not e.dead: _boom(g2, e, to.x, to.y)})

## 폭격 한 바퀴: 치솟기 → 화면 맨 위(bb_y)를 가로지를 띠 예고 → 가로지르며 표적 위를 지날 때마다 투하 → 다시 들어오기.
## 표적은 번갈아: 융단(기체 높이 한 줄, cp_dx 간격, 하나는 기체 자리) + 낙하산 병사 / 포위(기체 둘레 다섯 + 가운데 하나는 늦게)
static func _bombrun(g, e) -> void:
	e.v.mode = "fly"
	e.v.bk = e.v.get("bk", 0) + 1
	var sd: float = 1.0 if e.v.bk % 2 else -1.0
	var carpet: bool = e.v.bk % 2 == 1
	var t: float = _pull_up(g, e, -sd)
	P.later(g, e, t, func(g2, e2):
		var W: float = g2.W
		var path := _spline([Vector2(-50.0 if sd > 0 else W + 50.0, K.bb_y), Vector2(W / 2, K.bb_y), Vector2(W + 50.0 if sd > 0 else -50.0, K.bb_y)], 6)
		_warp(e2, path[0])
		_warn_path(g2, path, K.bb_warn)
		var dur := _plan(e2, path, K.bb_sp, K.bb_warn)
		P.later(g2, e2, K.bb_warn * 0.6, func(g3, e3): g3.boss_attack(e3, "attack2"))
		var tp = g2.target_for(W / 2, 300.0)
		var tg := []
		if carpet:
			var y: float = clamp(tp.y, 170.0, g2.H - 40.0)
			var x0: float = tp.x + (g2.rng.randf() - 0.5) * 30.0
			for k in range(-4, 5):
				var x: float = x0 + k * K.cp_dx
				if x > 14.0 and x < W - 14.0: tg.append({"q": Vector2(x, y), "late": 0.0})
			for px in [44.0, W - 44.0]: tg.append({"q": Vector2(px, -1.0), "para": true})
		else:
			var c := Vector2(clamp(tp.x, 40.0, W - 40.0), clamp(tp.y, 170.0, g2.H - 50.0))
			var r0: float = g2.rng.randf() * TAU
			for i in K.rg_n:
				var q: Vector2 = c + Vector2(cos(r0 + i * TAU / K.rg_n), sin(r0 + i * TAU / K.rg_n)) * K.rg_r
				if q.x > 10.0 and q.x < W - 10.0 and q.y < g2.H - 8.0: tg.append({"q": q, "late": 0.0})
			tg.append({"q": c, "late": K.late})
			tg.append({"q": Vector2(40.0 if c.x > W / 2 else W - 40.0, -1.0), "para": true})   # 포위 반대편에 병사 하나
		e2.v.bombs = {"sd": sd, "tg": tg}
		P.later(g2, e2, K.bb_warn + dur, func(g3, e3):
			e3.v.erase("bombs")
			var t3: float = _reenter(g3, e3)
			P.later(g3, e3, t3, func(_g4, e4): _to_hover(e4, K.hover2, K.pr2_iv))))

## 투하 (가로지르는 동안 매 걸음): 몸이 표적의 x 를 지나면 떨군다. 낙하산 병사는 상자째 떨어져 펼친다
static func _bombs(g, e) -> void:
	var bb = e.v.get("bombs")
	if bb == null or not e.v.has("fl") or _flown(e) <= 0.0: return
	for t in bb.tg:
		if t.get("done", false): continue
		var q: Vector2 = t.q
		if (bb.sd > 0 and e.x < q.x) or (bb.sd < 0 and e.x > q.x): continue
		t.done = true
		if t.get("para", false):
			_para(g, e, q.x)
		else:
			_drop(g, e, Vector2(e.x, e.y + K.gy), q, K.bomb_t + t.late)
			g.efx("rivetta-muzzle", e.x, e.y + K.gy, {"rot": P.DOWN, "sc": 0.7})

static func phase2(g, e) -> void:
	P.run_later(g, e)
	_fly(g, e)
	_bombs(g, e)
	if not e.v.has("mode"): _to_hover(e, 2.0, K.pr2_iv)
	if e.v.mode == "hover" and _hover_step(g, e, K.ng2_iv): _bombrun(g, e)

# ── 낙하산 병사 (졸개, clockwork.gd 의 enemies "paratrooper"). 수는 para_cap 까지
static func _para(g, e, x: float) -> void:
	var n := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "paratrooper": n += 1
	if n >= K.para_cap or not g.summon_ok(): return
	g.efx("rivetta-puff", x, 14.0, {"sc": 1.2, "a": 0.8})   # 이펙트: 상자가 떨어지며 낙하산이 펼쳐지는 김
	var f = g.spawn_enemy("paratrooper", x, 12.0, "hold", "clockwork")
	f.v = {"by": 12.0, "hy": 150.0 + g.rng.randf() * 50.0, "life": K.para_life, "ph": g.rng.randf() * TAU}
	f.cd["a"] = 1.6

## 낙하산 병사 (적의 fire, 호스트만): 천천히 내려오며 흔들리고, 놋쇠 소총으로 기체를 노린 세 발(맺힘 0.5초)을 쏜다.
## 수명이 다해 가면 바람을 타고 가까운 옆으로 흘러 나간다
static func paratrooper(g, f) -> void:
	var life: float = f.v.get("life", K.para_life)
	if f.t > life - 1.6:
		f.x += (1.0 if f.x > g.W / 2 else -1.0) * 90.0 * g.dt
		return
	f.v.by = minf(f.v.get("hy", 160.0), f.v.get("by", 12.0) + K.para_sp * g.dt)
	f.x += sin(f.t * 1.4 + f.v.get("ph", 0.0)) * 10.0 * g.dt
	if P.tick(g, f, "a", K.para_iv):
		var tp = g.target_for(f.x, f.y)
		var a: float = atan2(tp.y - f.y, tp.x - f.x)
		# 가운데 줄은 세 발(빠르기 다르게), 양옆 줄은 두 발: 맺힘 0.5초가 예고
		for j in 3: P.charged(g, f.x, f.y + 6.0, a, 96.0 + j * 16.0, "tracer:red", 0.5, {"tag": "Rw", "no_fx": j > 0})
		for sd in [-1.0, 1.0]:
			for j in 2: P.charged(g, f.x, f.y + 6.0, a + sd * K.para_fan, 92.0 + j * 18.0, "tracer:gold", 0.5, {"tag": "Rw", "no_fx": true})

# ══ 3) 공중전 루프
## 한 바퀴: 떠 있던 자리에서 고리 위로 들어가 크게 한 바퀴(lp_r) 돌고 위로 빠져나간다. 몸 길(고리 띠)이 lp_warn 초 먼저 보인다.
## 도는 동안 날개 끝 두 곳에서 비행운(흐린 탄, 맞지 않음)이 줄지어 남는다. 고리를 lp_arcs 칸으로 나눠 셋째 칸마다 엔진이 숨을 골라 비운다(틈).
## 다 돌고 lp_hold 초 뒤 비행운이 한꺼번에 굳어 고리 바깥쪽으로 번진다 (안쪽 고리도 바깥으로 = 고리 안은 안전, 밖에서는 틈으로 빠진다).
## 고리 맨 아래를 지날 때 기체를 노린 짧은 연사
static func _loop(g, e) -> void:
	e.v.mode = "fly"
	e.v.lk = e.v.get("lk", 0) + 1
	var sd: float = 1.0 if e.v.lk % 2 else -1.0      # 고리가 치우칠 쪽
	var dr: float = -sd                                # 도는 방향 (치우친 쪽 반대편부터 내려간다)
	var c := Vector2(g.W / 2 + sd * K.lp_dx, K.lp_cy)
	var R: float = K.lp_r
	var top := c + Vector2(0.0, -R)
	var q := Vector2(e.x, e.y)
	var lead := _spline([q, top + Vector2(-dr * 34.0, -8.0), top], 8)
	var ring := []
	var N := 48
	for i in range(1, N + 1):
		var a: float = -PI / 2 + dr * TAU * i / N
		ring.append(c + Vector2(cos(a), sin(a)) * R)
	var exitp := _spline([top, top + Vector2(dr * 46.0, -26.0), Vector2(clamp(top.x + dr * 96.0, -60.0, g.W + 60.0), -70.0)], 8)
	var path: Array = lead + ring + exitp.slice(1)
	_warn_path(g, path, K.lp_warn)
	var dur := _plan(e, path, K.lp_sp, K.lp_warn)
	var s0: float = 0.0
	for i in range(1, lead.size()): s0 += (lead[i] - lead[i - 1]).length()
	var s1: float = s0 + TAU * R
	var tc: float = e.pt + K.lp_warn + s1 / K.lp_sp + K.lp_hold
	e.v.lp = {"c": c, "dr": dr, "s0": s0, "s1": s1, "tc": tc, "next": s0}
	if g.deep(e) >= 2:   # 심도 강화 2: 굳은 뒤 안쪽으로 조였다가 바깥으로 번진다
		g.beam(c.x, c.y, 0.0, {"warn": tc - e.pt + KD.sq_t, "life": 0.0, "width": 1.0, "len": 1.0, "color": CLOUD, "style": "x-rv-squeeze", "noflash": true})
		_unsqueeze(g, e, tc, c)
	P.later(g, e, K.lp_warn * 0.5, func(g2, e2): g2.boss_attack(e2, "attack3"))
	# 고리 맨 아래에서 연사: 그 자리에서 기체 쪽으로 예고선 0.45초 → 다섯 발
	var tb: float = K.lp_warn + (s0 + PI * R) / K.lp_sp
	P.later(g, e, tb - 0.45, func(g2, e2):
		var bq: Vector2 = c + Vector2(0.0, R + K.gy)
		var tp = g2.target_for(bq.x, bq.y)
		var a: float = atan2(tp.y - bq.y, tp.x - bq.x)
		P.warn_line(g2, bq.x, bq.y, a, 0.45, 3.0, BRASS, 220.0)
		P.later(g2, e2, 0.45, func(g3, e3):
			g3.efx("rivetta-muzzle", bq.x, bq.y, {"rot": a})
			for i in 5: P.later(g3, e3, i * 0.06, func(g4, e4): g4.shoot(bq.x, bq.y, a, 170.0, "tracer:gold", _o(e4)))))
	P.later(g, e, K.lp_warn + dur, func(g2, e2):
		e2.v.erase("lp")
		var t3: float = _reenter(g2, e2)
		P.later(g2, e2, t3, func(_g3, e3): _to_hover(e3, K.hover3, K.pr3_iv)))

## 심도 강화 2: 조였던 비행운이 바깥으로 풀린다 (바람을 타는 이름 "Rw" 로 돌아간다)
static func _unsqueeze(g, e, tc: float, c: Vector2) -> void:
	P.later(g, e, tc - e.pt + KD.sq_t, func(g2, e2):
		g2.morph("Rl", {"wx": e2.cd.get("Lgw", 0.0)})
		g2.morph("Rl", {"dang": PI, "sp": K.lp_sp0, "ntag": "Rw"})
		for i in 6:
			var q: Vector2 = c + Vector2.from_angle(i * TAU / 6.0) * (K.lp_r - KD.sq_t * KD.sq_sp)
			g2.efx("rivetta-puff", q.x, q.y, {"sc": 0.9, "a": 0.7, "under": true}))

## 비행운 (도는 동안 매 걸음): 고리 위를 lp_step 마다 날개 끝 두 곳에 흐린 김 탄을 남긴다. 굳을 때(tc)까지 맞지 않고 그 자리에 서 있다
static func _contrail(g, e) -> void:
	var lp = e.v.get("lp")
	if lp == null: return
	var s: float = _flown(e)
	var sq: bool = g.deep(e) >= 2
	while s >= lp.next and lp.next <= lp.s1:
		var u: float = (lp.next - lp.s0) / (lp.s1 - lp.s0)
		lp.next += K.lp_step if not sq else KD.step
		var arc: int = int(u * K.lp_arcs)
		if arc % 3 == 2 or u >= 1.0: continue
		var a: float = -PI / 2 + lp.dr * TAU * u
		var d := Vector2(cos(a), sin(a))
		var wait: float = lp.tc - e.pt
		for wr in [K.lp_r - K.lp_wing, K.lp_r + K.lp_wing]:
			var p: Vector2 = lp.c + d * wr
			if sq: g.shoot(p.x, p.y, a + PI, KD.sq_sp, "puff:white", _o(e, {"halt": 0.001, "hold": wait, "ghost": wait, "tag": "Rl"}))
			else: g.shoot(p.x, p.y, a, K.lp_sp0, "puff:white", _o(e, {"halt": 0.001, "hold": wait, "ghost": wait}))

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	_fly(g, e)
	_contrail(g, e)
	if not e.v.has("mode"): _to_hover(e, 2.0, K.pr3_iv)
	if e.v.mode == "hover" and _hover_step(g, e, K.ng3_iv): _loop(g, e)

# ══ 바닥(체력 12% 아래) · 정면 돌파
## 한 번 내리꽂기: 기체가 선 세로줄(몸 띠)이 fd_warn 초 깜빡이고 위 끝에 격추 표시 별이 박힌 뒤, 화면 위에서 아래 끝까지 정면 급강하.
## 내려가는 동안 날개 기총이 앞(아래)으로 쏘고(띠 안), fd_step 마다 날개 끝에서 소용돌이 김이 양옆으로 번진다(위아래 사이가 틈)
static func _dive(g, e) -> float:
	var tp = g.target_for(g.W / 2, 300.0)
	var x: float = clamp(tp.x, 26.0, g.W - 26.0)
	_warp(e, Vector2(x, -70.0))
	P.warn_line(g, x, -4.0, P.DOWN, K.fd_warn, K.body_w, COL, g.H + 8.0)
	g.efx("rivetta-star", x, 16.0, {"sc": 0.6, "over": true})
	var dur := _plan(e, [Vector2(x, -70.0), Vector2(x, g.H + 70.0)], K.fd_sp, K.fd_warn)
	e.v.fd = {"x": x, "next": 70.0 + 24.0}
	P.later(g, e, K.fd_warn * 0.5, func(g2, e2): g2.boss_attack(e2, "attack3"))
	# 내리꽂는 동안에도 세로 띠가 남아 있다 (몸이 지나가는 줄이 여전히 위험하다는 표시)
	P.later(g, e, K.fd_warn, func(g2, _e2): P.warn_line(g2, x, -4.0, P.DOWN, dur * 0.85, K.body_w, COL, g2.H + 8.0))
	return K.fd_warn + dur

static func _dive_trail(g, e) -> void:
	var fd = e.v.get("fd")
	if fd == null or not e.v.has("fl"): return
	var s: float = _flown(e)
	if s <= 0.0: return
	if P.tick(g, e, "fg", 0.05) and e.y > 0.0 and e.y < g.H - 10.0:
		for sd in [-1.0, 1.0]: g.shoot(e.x + sd * 7.0, e.y + 14.0, P.DOWN, K.fd_sp + 60.0, "tracer:red", _o(e, {"ghost": 0.08}))
	while s >= fd.next:
		var y: float = fd.next - 70.0
		fd.next += K.fd_step
		if y < 20.0 or y > g.H - 20.0: continue
		for sd in [-1.0, 1.0]:
			g.shoot(fd.x + sd * K.body_w * 0.5, y, 0.0 if sd > 0 else PI, K.fd_vx, "puff:white", _o(e, {"ghost": K.fd_ghost, "acc": 0.6, "max": K.fd_max}))

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	_fly(g, e)
	_dive_trail(g, e)
	if not e.v.has("ace"):
		e.v.ace = true
		e.v["_q"] = []   # 루프·다시 들어오기의 남은 예약은 버린다
		if e.v.has("lp") and g.deep(e) >= 2: _unsqueeze(g, e, e.v.lp.tc, e.v.lp.c)
		e.v.erase("lp"); e.v.erase("gun"); e.v.erase("bombs"); e.v.erase("fl")
		g.boss_attack(e, "attack3")
		# 이펙트: 격추 표시 별이 크게 박히고, 엔진을 한껏 돌리며 치솟는다. 첫 돌파는 연출 뒤에
		g.efx("rivetta-star", e.x, e.y, {"sc": 1.4, "over": true})
		e.v.mode = "fdwait"
		var t: float = _pull_up(g, e, 1.0 if e.x < g.W / 2 else -1.0)
		P.later(g, e, t + 0.3, func(g2, e2): _dive_cycle(g2, e2, 0))
	if e.v.get("mode", "") == "hover":
		_home(g, e)
		if P.tick(g, e, "ng", K.fd_ng_iv): _nose(g, e)
		if P.tick(g, e, "pr", K.fd_pr_iv): _prop(g, e, K.fd_pr_n)
		if e.pt >= e.v.next:
			e.v.mode = "fdwait"
			var t2: float = _pull_up(g, e, 1.0 if e.x < g.W / 2 else -1.0)
			P.later(g, e, t2 + 0.2, func(g2, e2): _dive_cycle(g2, e2, 0))
	return true

## 두 번 내리꽂고, 떠 있는 자리로 돌아와 fd_rest 초 숨을 돌린다 (그동안이 때릴 때)
static func _dive_cycle(g, e, n: int) -> void:
	var t: float = _dive(g, e)
	P.later(g, e, t + 0.15, func(g2, e2):
		e2.v.erase("fd")
		if n < 1: _dive_cycle(g2, e2, n + 1)
		else:
			var t3: float = _reenter(g2, e2)
			P.later(g2, e2, t3, func(_g3, e3):
				e3.v.mode = "hover"
				e3.v.next = e3.pt + K.fd_rest
				e3.cd["ng"] = 0.5
				e3.cd["pr"] = 0.3))

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 윙맨 드론: 작은 복엽 드론 넷이 V자 편대로 화면 위 가운데에서 내려와 좌우로 갈라져 자리 잡고,
## 서로 엇갈리게(왼쪽 드론은 오른쪽 아래로, 오른쪽 드론은 왼쪽 아래로) 예광탄 줄을 쏜다. 줄은 금빛 예고선과 맺힘(L1_warn)으로 먼저 보인다.
## 엇갈린 네 줄 사이가 빈틈. 두 번째는 더 가파르게. 쏘아 떨어뜨릴 수 있다
static func rivetta_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1w"): e.cd["L1w"] = K.L1_first
	if not P.tick(g, e, "L1w", K.L1_iv): return
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "wingdrone": return
	if not g.summon_ok(): return
	var tp = g.target_for(g.W / 2, 300.0)
	var cx: float = clamp(tp.x, K.L1_out + 16.0, g.W - K.L1_out - 16.0)
	g.efx("rivetta-puff", cx, 14.0, {"sc": 1.6, "a": 0.7})
	for sd in [-1.0, 1.0]:
		for k in 2:
			var inner: bool = k == 0
			var f = g.spawn_enemy("wingdrone", cx + sd * (14.0 if inner else 34.0), 12.0, "hold", "clockwork")
			f.v = {"by": 40.0 if inner else 12.0, "hx": cx + sd * (K.L1_in if inner else K.L1_out), "hy": 150.0 if inner else 128.0,
				"sd": sd, "life": 6.0, "n": 0}

## 윙맨 드론 (적의 fire, 호스트만): 편대째 내려오다(0.8초) 갈라지며 엇갈려 한 번, 제 자리에 서서 한 번 더 쏜 뒤 제 쪽 옆으로 빠져나간다
static func wingdrone(g, f) -> void:
	var life: float = f.v.get("life", 6.0)
	var sd: float = f.v.get("sd", 1.0)
	if f.t > life - 1.2:
		f.x += sd * 150.0 * g.dt
		f.v.by = f.v.get("by", f.y) - 30.0 * g.dt
		return
	if f.t < 0.8:
		f.v.by = float(f.v.get("by", 12.0)) + 110.0 * g.dt
		return
	f.x = lerp(f.x, float(f.v.get("hx", f.x)), minf(1.0, g.dt * 3.2))
	f.v.by = lerp(float(f.v.get("by", 12.0)), float(f.v.get("hy", 150.0)), minf(1.0, g.dt * 3.2))
	var n: int = f.v.get("n", 0)
	if n < 2 and f.t > 0.85 + n * 1.4:   # 첫 줄은 편대가 갈라지는 순간 (맺힌 탄은 드론이 떨어져도 날아간다)
		f.v.n = n + 1
		var a: float = P.DOWN + sd * K.L1_ang * (1.0 if n == 0 else 0.55)
		P.warn_line(g, f.x, f.y + 6.0, a, K.L1_warn, 3.0, BRASS, 420.0)
		for j in K.L1_n: P.charged(g, f.x, f.y + 6.0, a, 110.0 + j * 14.0, "tracer:red", K.L1_warn, {"tag": "Rw", "no_fx": j > 0})

## 겹 2 · 난기류: 한쪽에서 돌풍이 분다. 화면 세 띠에 바람줄기가 먼저 옅게 흘러(L2_warn 초 예고) 짙어지면,
## 화면의 리베타 탄이 모두 바람 쪽으로 L2_t 초 동안 밀리고(L2_wx px/초), 그동안 쏜 탄도 처음부터 밀린다. 다음 돌풍은 반대쪽에서
static func rivetta_l2(g, e) -> void:
	if e.cd.has("Lge") and e.pt >= e.cd["Lge"]:
		e.cd.erase("Lge")
		e.cd["Lgw"] = 0.0
		g.morph("Rw", {"wx": 0.0})
	elif e.cd.has("Lge") and P.tick(g, e, "Lgf", 0.6):
		# 부는 동안 바람줄기를 잇달아 (화면 전체에 바람이 흐르는 게 보이게)
		var sd0: float = signf(e.cd.get("Lgw", 1.0))
		for y in [100.0, 220.0, 340.0, 450.0]:
			g.efx("rivetta-gust", g.W / 2, y + (g.vrng.randf() - 0.5) * 30.0, {"flip": sd0 < 0, "a": 0.9})
	if _lrest(e): return
	if not e.cd.has("L2g"): e.cd["L2g"] = K.L2_first
	if not P.tick(g, e, "L2g", K.L2_iv): return
	e.cd["L2s"] = -e.cd.get("L2s", -1.0)
	var sd: float = e.cd["L2s"]
	for y in [130.0, 250.0, 370.0]:
		g.efx("rivetta-gust", g.W / 2, y + (g.vrng.randf() - 0.5) * 20.0, {"flip": sd < 0, "a": 0.85})
	P.later(g, e, K.L2_warn, func(g2, e2):
		for y in [190.0, 310.0, 430.0]:
			g2.efx("rivetta-gust", g2.W / 2, y, {"flip": sd < 0, "a": 0.7, "sp": 1.4 / K.L2_t * 0.9})
		e2.cd["Lgw"] = sd * K.L2_wx
		e2.cd["Lge"] = e2.pt + K.L2_t
		g2.morph("Rw", {"wx": sd * K.L2_wx}))

## 심도 강화 2 예고 (양쪽): 비행운이 조여 들 자리. 굳기 tell 초 전부터 고리가 안쪽 끝까지 조여 들고, 안으로 향한 꺾쇠가 흐른다
static func draw_squeeze(c, g, _e) -> void:
	for b in g.beams:
		if b.dead or b.style != "x-rv-squeeze": continue
		var left: float = b.warn - KD.sq_t - b.t      # 조이기 시작할 때까지
		if left > KD.tell: continue
		var o := Vector2(b.x, b.y)
		var r1: float = K.lp_r - K.lp_wing - KD.sq_t * KD.sq_sp   # 안쪽 고리가 닿는 끝
		var k: float = clampf(1.0 - left / KD.tell, 0.0, 1.0)
		var out: float = clampf((b.warn - b.t) / 0.2, 0.0, 1.0)
		var red := Color("ff9a80")
		D.ring(c, o, r1, red, (0.4 + 0.5 * k) * out, 0.0, TAU, 1.6)
		D.ring(c, o, lerpf(K.lp_r - K.lp_wing, r1, k), Color(CLOUD), 0.7 * out, 0.0, TAU, 1.0)
		for i in 12:
			var d := Vector2.from_angle(i * TAU / 12.0 + 0.13)
			var n := Vector2(-d.y, d.x)
			var u: float = fposmod(b.t * 1.8, 1.0)
			var q: Vector2 = o + d * lerpf(K.lp_r - 6.0, r1 + 4.0, u)
			var a: float = sin(u * PI) * out
			D.streak(c, q + d * 5.0 + n * 5.0, q, red, a, 1.6)
			D.streak(c, q + d * 5.0 - n * 5.0, q, red, a, 1.6)

## 보기용 (양쪽에서 각자): 빠르게 날 때 날개 끝에서 흰 비행운 두 줄이 뒤로 길게 남는다 (몸 뒤에 그린다)
## 게스트에는 e.v 가 비어 있으니 이 그림만의 자취를 e.v 의 "_tr" 에 둔다 (호스트도 같은 방식)
static func draw_trail(c, g, e) -> void:
	if e.state != "fight" or e.dead: return
	var tr: Array = e.v.get("_tr", [])
	var q := Vector2(e.x, e.y)
	if tr.is_empty() or (tr[0][0] - q).length() > 3.0:
		tr.push_front([q, g.time])
	while tr.size() > 0 and g.time - tr[-1][1] > 0.6: tr.pop_back()
	if tr.size() > 40: tr.resize(40)
	e.v["_tr"] = tr
	if tr.size() < 3: return
	var col := Color(CLOUD)
	for sd in [-1.0, 1.0]:
		for i in range(1, tr.size()):
			var age: float = (g.time - tr[i][1]) / 0.6
			var a0: Vector2 = tr[i - 1][0] + Vector2(sd * K.wing, 2.0)
			var a1: Vector2 = tr[i][0] + Vector2(sd * K.wing, 2.0)
			if (a1 - a0).length() > 40.0: continue   # 화면 밖에서 옮겨 간 자리는 잇지 않는다
			D.streak(c, a0, a1, col, (1.0 - age) * 0.55, 1.0)

var boss := {
	"id": "rivetta", "name": "리베타", "title": "에이스 파일럿", "color": COL, "music": "boss-rivetta",
	# 페이즈별 체력 (임시값): 화면 밖에 있는 동안은 맞지 않아 같은 체력이면 두 배쯤 걸린다. 봇 처치 시간(강화 없음)이
	# 다른 구역 보스(약 90초: 페이즈 21·30·22 + 바닥 10)와 비슷하도록 줄였다
	"phase_t": [9, 11, 18], "r": 15.0, "score": 5000,
	"bank": 0.0022,   # 옆으로 날 때 몸이 기운다 (run.gd bank)
	"phase_names": ["기총소사", "폭격", "공중전 루프"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 윙맨 드론, 3구역 + 난기류
	"layers": [func(g, e): rivetta_l1(g, e), func(g, e): rivetta_l2(g, e)],
	"draw_back": func(c, g, e):
		draw_trail(c, g, e)
		draw_squeeze(c, g, e),
}
