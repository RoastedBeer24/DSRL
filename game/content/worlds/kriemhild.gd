# 용의 둥지의 세 번째 구역 보스: 용살자 크림힐트 (GDD 3.6). dragon.gd 의 more_bosses 로 이어진다.
# 1) 용 사냥: 사슬 갈고리를 옆벽에 걸고 벽을 축으로 크게 돈다. 몸과 사슬이 함께 쓸고 지나갔다가 같은 길로 돌아온다(반대쪽 벽이 안전).
# 2) 놓지 않아: 기체 곁에 말뚝(졸개)을 박아 사슬로 묶는다. 멀어지면 끌려오고 가까우면 사슬 끝의 대검이 휩쓴다. 말뚝을 부수면 풀리지만 그 자리에서 가시가 터진다(앙갚음).
# 3) 둘만의 세계: 양옆에서 가시 장미 울타리가 한 겹씩 좁혀 오고, 기체 자리로 뛰어내려 대검을 꽂으면 가시 줄이 다섯 갈래로 갈라진다.
# 바닥) 보리수 잎: 기체가 선 자리에 은빛 잎 표식이 연달아 셋 찍히고, 찍힌 차례대로 X 자로 벤다.
# 색은 검정·진홍. 소품 그림(2배 밀도): assets/bosses/kriemhild-ring(허리의 가시 사슬 고리)·-rose·-hook.
# 이펙트: kriemhild-hook(갈고리), strip-chain(사슬), kriemhild-arc·-slash(크게 도는 길·궤적), -whirl(말뚝 둘레 휩쓸기), -bloom(가시 폭발. 니힐 -nihil), -mark(잎 표식), -cut(X 자 베기), -rose(겹 1), strip-thorn(울타리·갈라진 줄. 니힐 -nihil)
# 광선 모양(그리기가 직접 그린다): x-kr-swing 크게 도는 길(그림만), x-kr-cut 판정만, x-kr-crack 가시 줄, x-kr-tie 말뚝 사슬이 당기는 곳, x-kr-throw 말뚝이 날아갈 길, x-kr-hook 가로지르는 갈고리(그림만). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const T_RING = preload("res://assets/bosses/kriemhild-ring.png")

const COL := "ff3a5c"      # 진홍 (보스 색)

const K := {
	# 1) 용 사냥: go 초 동안 도는 길 머리로 날아가 갈고리를 걸고(예고 warn), down 초 동안 쓸고 내려갔다 stay 초 뒤 back 초에 돌아온다
	"sw_iv": 6.0, "sw_first": 1.0, "sw_go": 0.55, "sw_warn": 1.0, "sw_down": 0.75, "sw_stay": 0.45, "sw_back": 0.75, "sw_r": 186.0, "sw_a0": -1.02, "sw_a1": 1.2,
	"sw_dy": 118.0, "sw_y0": 170.0, "sw_y1": 292.0, "sw_n": 17, "sw_w": 24.0, "sw_life": 0.1, "sw_pet": 34.0,
	"sp_iv": 2.0, "sp_first": 1.2, "sp_n": 5, "sp_spread": 1.0, "sp_sp": 112.0, "sp_t": 0.45,
	"pr_iv": 3.0, "pr_first": 2.6, "pr_n": 12, "pr_sp": 50.0,
	# 2) 놓지 않아: 말뚝이 th 초 날아와 박히고 tie 초 묶는다. 사슬 길이 R 밖이면 push 만큼 끌리고, 말뚝 둘레 wr 안은 wh_iv 마다 휩쓸린다(예고 wh_warn)
	"st_iv": 10.5, "st_first": 0.8, "st_th": 0.8, "st_tie": 7.0, "st_R": 96.0, "st_push": 118.0, "st_off": 62.0, "wh_iv": 2.3, "wh_first": 1.0, "wh_warn": 0.95, "wh_r": 50.0,
	"rv_t": 0.65, "rv_n": 14, "rv_sp": 60.0,
	"p2_iv": 1.9, "p2_first": 2.2, "p2_n": 3, "p2_sp": 118.0, "p2r_iv": 3.6, "p2r_first": 3.0, "p2r_n": 14, "p2r_sp": 52.0,
	# 3) 둘만의 세계: 울타리 한 겹 fw 폭, fs 초마다 한 겹씩 fn 겹, fh 초까지 서 있다가 물러난다(주기 f_iv). 꽂기 주기 sl_iv
	"f_iv": 13.0, "f_first": 0.5, "fw": 20.0, "fs": 1.7, "fn": 3, "fh": 10.6, "fwarn": 1.0,
	"sl_iv": 4.1, "sl_first": 2.0, "sl_warn": 1.0, "sl_r": 40.0, "cr_n": 5, "cr_w": 11.0, "cr_lag": 0.22, "cr_life": 0.4, "sl_ring": 14, "sl_rsp": 56.0, "sl_stay": 0.9, "sl_y": 66.0,
	"p3_iv": 2.6, "p3_first": 3.4, "p3_n": 4, "p3_sp": 108.0,
	# 바닥(12% 아래) 보리수 잎: 셋씩 lf_gap 간격으로 찍고 lf_t 뒤에 벤다
	"lf_iv": 3.1, "lf_first": 0.8, "lf_t": 0.95, "lf_gap": 0.42, "lf_len": 150.0, "lf_w": 13.0, "lf_ring": 3.4, "lf_rn": 12, "lf_rsp": 48.0, "lf_fn": 2,
	# 겹 1 장미 씨앗(2구역부터) / 겹 2 가로지르는 갈고리(3구역)
	"L1_iv": 6.6, "L1_first": 2.4, "L1_t": 1.2, "L1_n": 9, "L1_sp": 58.0,
	"L2_iv": 7.2, "L2_first": 4.4, "L2_t": 1.0, "L2_w": 16.0, "L2_go": 0.45, "L2_life": 0.55,
}

# 심도 강화 (g.deep. 임시값)
# 강화 1 짧은 사슬: 돌아오는 길에는 사슬이 r2 로 짧아져 안쪽을 벤다. 두 길의 부채꼴을 처음부터 같이 보인다. 돌아올 때 꽃잎은 베인 길 바깥쪽(pet 빠르기)으로 튀어 나간다
# 강화 2 두 말뚝: 말뚝이 기체 양쪽 위(±dx)에 둘 박힌다(내구 hpk 배). 휩쓸기는 번갈아 하나씩. 하나를 부수면 그 자리의 가시(rv_n 발)가 남은 말뚝까지 가시 줄로 이어진다
const KD := {"r2": 122.0, "pet": 30.0, "dx": 48.0, "hpk": 0.6, "rv_n": 8, "near": 100.0, "ln_life": 0.4}

static func _rest(e) -> bool:
	return e.hp / e.mx < 0.12

static func _begin(g, e) -> void:
	P.run_later(g, e)

static func _busy(e) -> bool:
	return e.pt < e.v.get("busy", -1.0)

static func _first(e, k: String, t: float) -> void:
	if not e.cd.has(k): e.cd[k] = t

## 톱날 조각 부채 (공통)
static func _spikes(g, e, n: int, spread: float, sp: float) -> void:
	g.boss_attack(e, "attack")
	P.charged_fan(g, e, P.aim(g, e), n, spread, sp, "kspike:red", K.sp_t)

## 원 안을 때리는 판정: 가로·세로 두 띠로 원을 채운다 (그림은 따로)
static func _disc(g, c: Vector2, r: float, warn: float, life: float) -> void:
	for a in [0.0, PI / 2.0]:
		var s: Vector2 = c - Vector2.from_angle(a) * r * 0.92
		g.beam(s.x, s.y, a, {"warn": warn, "life": life, "width": r * 1.1, "len": r * 1.84, "color": COL, "style": "x-kr-cut", "noflash": true})

# ══ 1) 용 사냥
## 도는 길: 한쪽 벽(번갈아)을 축으로 위에서 아래로. 지금 자리는 _swing_at
static func _swing(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	e.v.sd = -e.v.get("sd", 1.0) if e.v.has("sd") else (1.0 if tp.x < g.W / 2.0 else -1.0)
	var sd: float = e.v.sd                                   # 1 이면 왼쪽 벽이 축
	var o := Vector2(5.0 if sd > 0.0 else g.W - 5.0, clampf(tp.y - K.sw_dy, K.sw_y0, K.sw_y1))
	var r2: float = KD.r2 if g.deep(e) >= 1 else K.sw_r   # 심도 강화 1: 돌아오는 길의 사슬 길이
	var sp := {"o": o, "sd": sd, "r2": r2}
	var T: float = K.sw_go + K.sw_warn
	e.v.sw = sp
	e.v.sw_t0 = e.pt + T
	e.v.busy = e.pt + T + K.sw_down + K.sw_stay + K.sw_back + 0.3
	g.sfx("warn", 0.2, 0.5, true)
	g.beam(o.x, o.y, _swing_a(sd, 0.0), {"warn": T + K.sw_down + K.sw_stay + K.sw_back + 0.4, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL,
		"style": ("x-kr-swing:%.0f:%.2f" % [sd, T]) + ("" if r2 == K.sw_r else ":%.0f" % r2), "noflash": true})
	P.later(g, e, T - 0.42, func(g2, e2): g2.boss_attack(e2, "attack2"))
	for j in 2:
		var t0: float = T + (0.0 if j == 0 else K.sw_down + K.sw_stay)
		var dur: float = K.sw_down if j == 0 else K.sw_back
		P.later(g, e, t0, func(g2, _e2):
			g2.sfx("dash", 0.05, 0.9, true)
			g2.shake = maxf(g2.shake, 0.15))
		for i in K.sw_n:
			var u: float = (i + 0.5) / K.sw_n
			var a: float = _swing_a(sd, u if j == 0 else 1.0 - u)
			g.beam(o.x, o.y, a, {"warn": t0 + _unease(u) * dur, "life": K.sw_life, "width": K.sw_w, "len": K.sw_r if j == 0 else r2, "color": COL, "style": "x-kr-cut", "noflash": true})
			if i % 3 == 1:   # 지나간 길에 꽃잎이 남아 천천히 흩어진다
				P.later(g, e, t0 + _unease(u) * dur, func(g2, _e2):
					if j == 1 and r2 != K.sw_r:   # 강화 1: 짧은 길의 끝에서 바깥으로 두 갈래
						for m in 2: g2.shoot(o.x + cos(a) * r2, o.y + sin(a) * r2, a + (m - 0.5) * 0.36, KD.pet, "kpetal:red", {"ghost": 0.35, "acc": 0.5, "max": 74.0})
						return
					for m in 2:
						var q: Vector2 = o + Vector2.from_angle(a) * (K.sw_r * (0.95 - 0.38 * m))
						if q.x > 4.0 and q.x < g2.W - 4.0: g2.shoot(q.x, q.y, a + (PI / 2.0 if m == 0 else -PI / 2.0) * (1.0 if j == 0 else -1.0), K.sw_pet, "kpetal:red", {"ghost": 0.35, "acc": 0.5, "max": 74.0}))

## 도는 각: u 0(위) → 1(아래). 오른쪽 벽이면 좌우를 뒤집는다
static func _swing_a(sd: float, u: float) -> float:
	var a: float = lerpf(K.sw_a0, K.sw_a1, u)
	return a if sd > 0.0 else PI - a

## 처음과 끝이 느린 흔들림(그네). 판정 띠의 시각은 이것의 거꾸로
static func _ease(u: float) -> float: return 0.5 - 0.5 * cos(PI * clampf(u, 0.0, 1.0))
static func _unease(v: float) -> float: return acos(1.0 - 2.0 * clampf(v, 0.0, 1.0)) / PI

## 도는 정도 (0 위, 1 아래). t 는 쓸기 시작한 뒤 지난 초
static func _swing_u(t: float) -> float:
	if t < K.sw_down: return _ease(t / K.sw_down)
	if t < K.sw_down + K.sw_stay: return 1.0
	return 1.0 - _ease((t - K.sw_down - K.sw_stay) / K.sw_back)

static func phase1(g, e) -> void:
	_begin(g, e)
	if e.v.has("sw") and _busy(e):   # 갈고리에 매달려 도는 동안은 길 위에 있다
		var t: float = e.pt - e.v.sw_t0
		# 강화 1: 아래에서 멈춘 동안 사슬을 감아 짧아진다
		var r: float = lerpf(K.sw_r, e.v.sw.r2, smoothstep(0.0, 1.0, clampf((t - K.sw_down) / K.sw_stay, 0.0, 1.0)))
		e.v.pos = e.v.sw.o + Vector2.from_angle(_swing_a(e.v.sw.sd, _swing_u(maxf(t, 0.0)))) * (r - 12.0)
		e.v.move_k = 7.0 if t < -0.1 else 60.0
	else:
		e.v.move_k = 3.0
		e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 46.0, 84.0 + sin(e.pt * 1.3) * 6.0)
	_first(e, "s", K.sw_first)
	if P.tick(g, e, "s", K.sw_iv): _swing(g, e)
	_first(e, "f", K.sp_first + K.sw_first + 3.4)
	if not _busy(e) and P.tick(g, e, "f", K.sp_iv): _spikes(g, e, K.sp_n, K.sp_spread, K.sp_sp)
	_first(e, "r", K.pr_first + 2.4)
	if not _busy(e) and P.tick(g, e, "r", K.pr_iv): P.ring(g, e, K.pr_n, K.pr_sp, g.rng.randf() * TAU, "kpetal:red", {"ghost": 0.15})

# ══ 2) 놓지 않아
static func _throw_stake(g, e) -> void:
	if not g.summon_ok(): return
	var tp = g.target_for(e.x, e.y)
	var sx: float = 1.0 if tp.x < g.W / 2.0 else -1.0
	var q := Vector2(clampf(tp.x + sx * K.st_off * 0.75, 50.0, g.W - 50.0), clampf(tp.y - K.st_off, 170.0, g.H - 110.0))
	var a: float = (q - Vector2(e.x, e.y)).angle()
	g.boss_attack(e, "attack2")
	g.beam(e.x, e.y, a, {"warn": K.st_th, "life": 0.0, "width": 9.0, "len": q.distance_to(Vector2(e.x, e.y)), "color": COL, "style": "x-kr-throw", "noflash": true})
	P.later(g, e, K.st_th, func(g2, e2):
		var f = g2.spawn_enemy("kr_stake", q.x, q.y, "hold", "dragon")
		f.v = {"by": q.y, "life": K.st_tie + 0.4}
		e2.v.stake = f
		e2.v.stake_t = e2.pt
		e2.cd["w"] = K.wh_first
		g2.foe_var(e2, "tie", q)
		g2.sfx("boom", 0.1, 0.5, true)
		g2.shake = maxf(g2.shake, 0.2)
		g2.efx("kriemhild-bloom", q.x, q.y, {"sc": 0.4, "a": 1.0, "under": true})
		# 끌어당김: 화면 전체에 깔고, 사슬 길이(near) 안쪽은 끌지 않는다. 판정은 각자 자기 기체만
		g2.beam(-10.0, g2.H / 2.0, 0.0, {"warn": 0.35, "life": K.st_tie, "width": 560.0, "len": 300.0, "color": COL, "style": "x-kr-tie", "noflash": true, "deny": "pull", "push": K.st_push, "to": q, "near": K.st_R}))

## 강화 2: 기체 양쪽 위에 말뚝 둘. 사슬도 둘이라 두 고리가 겹친 곳에 묶인다. e.v.stk 는 [졸개, 자리, 사슬 광선의 y]
static func _throw_two(g, e) -> void:
	if not g.summon_ok(): return
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clampf(tp.x, KD.dx + 34.0, g.W - KD.dx - 34.0), clampf(tp.y - K.st_off, 170.0, g.H - 110.0))
	g.boss_attack(e, "attack2")
	for i in 2:
		var q: Vector2 = c + Vector2(KD.dx * (1.0 if i == 0 else -1.0), 0.0)
		g.beam(e.x, e.y, (q - Vector2(e.x, e.y)).angle(), {"warn": K.st_th, "life": 0.0, "width": 9.0, "len": q.distance_to(Vector2(e.x, e.y)), "color": COL, "style": "x-kr-throw", "noflash": true})
		P.later(g, e, K.st_th, func(g2, e2):
			var f = g2.spawn_enemy("kr_stake", q.x, q.y, "hold", "dragon")
			f.hp *= KD.hpk
			f.mx = f.hp
			f.v = {"by": q.y, "life": K.st_tie + 0.4}
			if not e2.v.has("stk"): e2.v.stk = []
			var ty: float = g2.H / 2.0 + 4.0 * (i + 1)
			e2.v.stk.append([f, q, ty])
			e2.v.stake_t = e2.pt
			e2.cd["w"] = K.wh_first
			g2.foe_var(e2, "tie" if i == 0 else "tie2", q)
			g2.sfx("boom", 0.1, 0.5, true)
			g2.shake = maxf(g2.shake, 0.2)
			g2.efx("kriemhild-bloom", q.x, q.y, {"sc": 0.4, "a": 1.0, "under": true})
			g2.beam(-10.0, ty, 0.0, {"warn": 0.35, "life": K.st_tie, "width": 580.0, "len": 300.0, "color": COL, "style": "x-kr-tie", "noflash": true, "deny": "pull", "push": K.st_push, "to": q, "near": KD.near}))

static func _stakes_step(g, e) -> void:
	if not e.v.has("stk"): return
	var left: Array = e.v.stk
	var over: bool = e.pt - e.v.stake_t > K.st_tie
	for s in left.duplicate():
		var f = s[0]
		var q: Vector2 = s[1]
		if over: f.v.life = 0.0
		elif not f.dead: continue
		left.erase(s)
		g.kill_beams_at(-10.0, s[2], 1.0)
		for key in ["tie", "tie2"]:
			if e.v.get(key) != null and Vector2(e.v[key]).is_equal_approx(q): g.foe_var(e, key, null)
		if over or f.hp > 0.0: continue
		# 앙갚음: 부순 자리에서 가시가 터지고, 남은 말뚝이 있으면 그쪽으로 가시 줄이 뻗는다
		g.boss_attack(e, "attack3")
		g.efx("kriemhild-rose", q.x, q.y, {"sp": 1.2 / K.rv_t, "a": 1.0, "sc": 1.3})
		_disc(g, q, 40.0, K.rv_t, 0.25)
		P.later(g, e, K.rv_t, func(g2, _e2): _burst(g2, q, KD.rv_n, K.rv_sp))
		if not left.is_empty():
			var q2: Vector2 = left[0][1]
			g.beam(q.x, q.y, (q2 - q).angle(), {"warn": K.rv_t + 0.1, "life": KD.ln_life, "width": K.cr_w, "len": q.distance_to(q2), "color": COL, "style": "x-kr-crack", "noflash": true})
			P.later(g, e, K.rv_t + 0.22, func(g2, _e2): g2.efx("kriemhild-bloom", q2.x, q2.y, {"sc": 0.5, "a": 0.9}))
	if left.is_empty():
		e.v.erase("stk")
		return
	if e.pt - e.v.stake_t < K.st_tie - 1.2 and P.tick(g, e, "w", K.wh_iv):   # 휩쓸기는 말뚝을 번갈아
		e.v.wi = e.v.get("wi", 0) + 1
		var q: Vector2 = left[e.v.wi % left.size()][1]
		_disc(g, q, K.wh_r, K.wh_warn, 0.22)
		g.beam(q.x, q.y, 0.0, {"warn": K.wh_warn, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": "x-kr-ring:%.0f" % K.wh_r, "noflash": true})
		P.later(g, e, K.wh_warn - 0.42, func(g2, e2): g2.boss_attack(e2, "attack"))
		P.later(g, e, K.wh_warn - 0.04, func(g2, _e2):
			g2.efx("kriemhild-whirl", q.x, q.y, {"a": 1.0, "rot": g2.rng.randf() * TAU})
			g2.sfx("dash", 0.05, 0.8, true))

static func _untie(g, e) -> void:
	g.kill_beams_at(-10.0, g.H / 2.0, 1.0)
	g.foe_var(e, "tie", null)
	e.v.erase("stake")

static func _stake_step(g, e) -> void:
	if not e.v.has("stake"): return
	var f = e.v.stake
	var q := Vector2(e.v.tie)
	if f.dead:
		var broken: bool = f.hp <= 0.0
		_untie(g, e)
		if broken:   # 앙갚음: 부순 자리에서 가시가 터진다
			g.boss_attack(e, "attack3")
			g.efx("kriemhild-rose", q.x, q.y, {"sp": 1.2 / K.rv_t, "a": 1.0, "sc": 1.3})
			_disc(g, q, 40.0, K.rv_t, 0.25)
			P.later(g, e, K.rv_t, func(g2, _e2): _burst(g2, q, K.rv_n, K.rv_sp))
		return
	if e.pt - e.v.stake_t > K.st_tie:
		f.v.life = 0.0
		_untie(g, e)
		return
	if e.pt - e.v.stake_t < K.st_tie - 1.2 and P.tick(g, e, "w", K.wh_iv):
		_disc(g, q, K.wh_r, K.wh_warn, 0.22)
		g.beam(q.x, q.y, 0.0, {"warn": K.wh_warn, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": "x-kr-ring:%.0f" % K.wh_r, "noflash": true})
		P.later(g, e, K.wh_warn - 0.42, func(g2, e2): g2.boss_attack(e2, "attack"))
		P.later(g, e, K.wh_warn - 0.04, func(g2, _e2):
			g2.efx("kriemhild-whirl", q.x, q.y, {"a": 1.0, "rot": g2.rng.randf() * TAU})
			g2.sfx("dash", 0.05, 0.8, true))

static func _burst(g, q: Vector2, n: int, sp: float, kind := "kpetal:red", fxn := "kriemhild-bloom") -> void:
	g.efx(fxn, q.x, q.y, {"a": 1.0})
	g.sfx("boom", 0.1, 0.6, true)
	g.shake = maxf(g.shake, 0.3)
	P.ring_at(g, q.x, q.y, n, sp, g.rng.randf() * TAU, kind, {"ghost": 0.25})

static func phase2(g, e) -> void:
	_begin(g, e)
	e.v.move_k = 3.0
	e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 50.0, 84.0 + sin(e.pt * 1.1) * 5.0)
	_stake_step(g, e)
	_stakes_step(g, e)
	_first(e, "s", K.st_first)
	if P.tick(g, e, "s", K.st_iv):
		if g.deep(e) >= 2: _throw_two(g, e)   # 심도 강화 2
		else: _throw_stake(g, e)
	_first(e, "f", K.p2_first)
	if P.tick(g, e, "f", K.p2_iv): _spikes(g, e, K.p2_n, 0.6, K.p2_sp)
	_first(e, "r", K.p2r_first)
	if P.tick(g, e, "r", K.p2r_iv): P.ring(g, e, K.p2r_n, K.p2r_sp, g.rng.randf() * TAU, "kpetal:red", {"ghost": 0.15})

# ══ 3) 둘만의 세계
## 울타리: 양옆에서 한 겹씩 안으로. 겹마다 먼저 예고 띠가 깔린다
static func _fence(g, e, n: int, hold: float) -> void:
	g.boss_attack(e, "attack3")
	for i in n:
		P.later(g, e, i * K.fs, func(g2, _e2):
			for sx in [-1.0, 1.0]:
				var x: float = K.fw * (i + 0.5) if sx < 0.0 else g2.W - K.fw * (i + 0.5)
				g2.beam(x, -10.0, P.DOWN, {"warn": K.fwarn, "life": hold - i * K.fs - K.fwarn, "width": K.fw, "len": 520.0, "color": COL, "style": "x-kr-fence:%d" % i, "noflash": true}))
	e.v.fx0 = K.fw * n + 8.0

## 꽂기: 기체 자리에 뛰어내려 대검을 꽂는다. 꽂힌 자리에서 가시 줄이 갈라진다
static func _slam(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var m: float = e.v.get("fx0", 40.0) + 14.0
	var q := Vector2(clampf(tp.x, m, g.W - m), clampf(tp.y, 190.0, g.H - 46.0))
	e.v.busy = e.pt + K.sl_warn + K.sl_stay
	e.v.pos = Vector2(q.x, q.y - K.sl_y - 40.0)
	e.v.move_k = 4.0
	g.sfx("warn", 0.2, 0.5, true)
	_disc(g, q, K.sl_r, K.sl_warn, 0.25)
	g.beam(q.x, q.y, 0.0, {"warn": K.sl_warn, "life": 0.0, "width": 1.0, "len": 1.0, "color": COL, "style": "x-kr-ring:%.0f" % K.sl_r, "noflash": true})
	var a0: float = g.rng.randf() * TAU
	for i in K.cr_n:
		g.beam(q.x, q.y, a0 + i * TAU / K.cr_n, {"warn": K.sl_warn + K.cr_lag, "life": K.cr_life, "width": K.cr_w, "len": 420.0, "color": COL, "style": "x-kr-crack", "noflash": true})
	P.later(g, e, K.sl_warn - 0.38, func(g2, e2): g2.boss_attack(e2, "attack4"))
	P.later(g, e, K.sl_warn - 0.12, func(_g2, e2):
		e2.v.pos = Vector2(q.x, q.y - K.sl_y)
		e2.v.move_k = 18.0)
	P.later(g, e, K.sl_warn, func(g2, _e2): _burst(g2, q, K.sl_ring, K.sl_rsp))

static func phase3(g, e) -> void:
	_begin(g, e)
	if finale(g, e): return
	if not _busy(e):
		e.v.move_k = 3.0
		e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 26.0, 84.0)
	_first(e, "w", K.f_first)
	if P.tick(g, e, "w", K.f_iv): _fence(g, e, K.fn, K.fh)
	_first(e, "s", K.sl_first)
	if P.tick(g, e, "s", K.sl_iv): _slam(g, e)
	_first(e, "f", K.p3_first)
	if P.tick(g, e, "f", K.p3_iv) and not _busy(e): _spikes(g, e, K.p3_n, 0.9, K.p3_sp)

# ══ 바닥(체력 12% 아래) · 보리수 잎
static func _leaf(g, e, q: Vector2) -> void:
	g.efx("kriemhild-mark", q.x, q.y, {"a": 1.0, "sp": 1.0 / K.lf_t})
	g.sfx("tick", 0.05, 0.6, true)
	var a0: float = PI / 4.0 + (g.rng.randf() - 0.5) * 0.5
	for s in 2:
		var a: float = a0 + s * PI / 2.0
		var o: Vector2 = q - Vector2.from_angle(a) * K.lf_len / 2.0
		g.beam(o.x, o.y, a, {"warn": K.lf_t, "life": 0.22, "width": K.lf_w, "len": K.lf_len, "color": COL, "style": "x-kr-x", "noflash": true})
		P.later(g, e, K.lf_t - 0.03 + s * 0.05, func(g2, _e2): g2.efx("kriemhild-cut", q.x, q.y, {"a": 1.0, "rot": a, "over": true}))
	P.later(g, e, K.lf_t, func(g2, _e2):
		g2.sfx("dash", 0.05, 0.8, true)
		g2.shake = maxf(g2.shake, 0.15))

static func finale(g, e) -> bool:
	if not _rest(e) or e.phase != 2: return false
	if not e.v.has("low"):
		e.v.low = true
		g.shake = maxf(g.shake, 0.35)
		e.cd["l"] = K.lf_first
		e.cd["lr"] = 2.2
		e.cd["lw"] = 0.4 if e.pt > e.v.get("busy", 0.0) else 1.4
	if not _busy(e):
		e.v.move_k = 3.0
		e.v.pos = Vector2(g.W / 2.0, 84.0)
	# 울타리는 두 겹만, 물러났다가 다시 선다
	if P.tick(g, e, "lw", K.f_iv): _fence(g, e, K.lf_fn, K.fh)
	if P.tick(g, e, "l", K.lf_iv):
		for i in 3:
			P.later(g, e, i * K.lf_gap, func(g2, e2):
				if i != 1: g2.boss_attack(e2, "attack")
				var tp = g2.target_for(e2.x, e2.y)
				_leaf(g2, e2, Vector2(tp.x, tp.y)))
	if P.tick(g, e, "lr", K.lf_ring): P.ring(g, e, K.lf_rn, K.lf_rsp, g.rng.randf() * TAU, "krose:red", {"ghost": 0.15})
	return true

# ══ 구역에 따른 패턴 겹
## 겹 1 · 장미 씨앗: 위쪽 세 자리에 봉오리가 맺혀 부풀다가 활짝 피며 꽃잎 고리를 흩는다
static func kriemhild_l1(g, e) -> void:
	if _rest(e): return
	_first(e, "L1s", K.L1_first)
	if not P.tick(g, e, "L1s", K.L1_iv): return
	for i in 3:
		var q := Vector2(50.0 + i * 85.0 + (g.rng.randf() - 0.5) * 36.0, 130.0 + g.rng.randf() * 90.0)
		P.later(g, e, i * 0.25, func(g2, e2):
			g2.efx("kriemhild-rose", q.x, q.y, {"a": 1.0})
			P.later(g2, e2, K.L1_t, func(g3, _e3):
				g3.efx("kriemhild-bloom", q.x, q.y, {"a": 1.0, "sc": 0.45})
				g3.sfx("pop", 0.06, 0.5, true)
				P.ring_at(g3, q.x, q.y, K.L1_n, K.L1_sp, g3.rng.randf() * TAU, "kpetal:red", {"ghost": 0.2})))

## 겹 2 · 가로지르는 갈고리: 기체 높이로 벽에서 벽까지 사슬이 가로질렀다가 거두어진다
static func kriemhild_l2(g, e) -> void:
	if _rest(e): return
	_first(e, "L2h", K.L2_first)
	if not P.tick(g, e, "L2h", K.L2_iv): return
	var y: float = clampf(g.target_for(e.x, e.y).y, 150.0, g.H - 16.0)
	e.v.L2s = not e.v.get("L2s", false)
	var a: float = 0.0 if e.v.L2s else PI
	var x0: float = 0.0 if e.v.L2s else g.W
	g.beam(x0, y, a, {"warn": K.L2_t, "life": K.L2_go + K.L2_life, "width": K.L2_w, "len": g.W, "color": COL, "style": "x-kr-hook", "noflash": true, "deny": "none"})
	for i in 6:
		var x: float = x0 + cos(a) * i * g.W / 6.0
		g.beam(x, y, a, {"warn": K.L2_t + (i + 0.5) / 6.0 * K.L2_go, "life": K.L2_life, "width": K.L2_w - 4.0, "len": g.W / 6.0, "color": COL, "style": "x-kr-cut", "noflash": true})
	P.later(g, e, K.L2_t, func(g2, _e2): g2.sfx("dash", 0.05, 0.7, true))

# ══ 니힐의 메아리 (rift.gd 가 부른다): 균열에서 기체 쪽으로 보랏빛 가시 줄 셋이 갈라지고, 균열에서 꽃잎이 핀다
static func echo(g, e, at: Vector2) -> void:
	var tp = g.target_for(at.x, at.y)
	var a: float = atan2(tp.y - at.y, tp.x - at.x)
	for i in 3:
		g.beam(at.x, at.y, a + (i - 1) * 0.42, {"warn": 1.0 + i * 0.12, "life": 0.45, "width": 12.0, "len": 560.0, "color": "b46aff", "style": "x-kr-crack", "noflash": true})
	P.later(g, e, 1.0, func(g2, _e2): _burst(g2, at, 14, 58.0, "petal:pink", "kriemhild-bloom-nihil"))

# ══ 그리기 (보기용. 호스트·게스트 각자)
## 사슬: a 에서 b 까지. 끝에 갈고리(hook)
static func _chain(c, g, a: Vector2, b: Vector2, k := 1.0, hook := true, w := 9.0) -> void:
	var d := b - a
	if d.length() < 4.0: return
	D.strip(c, g.A.fx["strip-chain"], a, d.angle(), d.length(), w, 0.0, Color(1, 1, 1, k))
	if hook:
		var h: Dictionary = g.A.fx["kriemhild-hook"]
		D.fx_rot(c, h, D.loop_frame(g, h), d.angle(), b.x - cos(d.angle()) * 4.0, b.y - sin(d.angle()) * 4.0, Color(1, 1, 1, k), 0.9)

## 허리의 가시 사슬 고리 (2페이즈부터): 뒤쪽 절반은 몸 뒤, 앞쪽 절반은 몸 앞
static func _waist(c, g, e, front: bool) -> void:
	if e.phase < 1 or e.state == "leave": return
	var k: float = clampf(e.st / 0.8, 0.0, 1.0) if e.state == "shift" and e.phase == 1 else (1.0 - clampf(e.st / 0.7, 0.0, 1.0) if e.state == "down" else 1.0)
	if k <= 0.0: return
	var s := T_RING.get_size()
	var h: float = s.y / 2.0
	var bob: float = sin(g.time * 2.4) * 1.5
	var sc: float = 0.5 * (0.8 + 0.2 * k)
	c.draw_set_transform(Vector2(e.x, e.y + 4.0 + bob) + D.off, sin(g.time * 1.7) * 0.05, Vector2(sc, sc))
	var src := Rect2(0, h if front else 0.0, s.x, h)
	c.draw_texture_rect_region(T_RING, Rect2(-s.x / 2.0, 0.0 if front else -h, s.x, h), src, Color(1, 1, 1, k))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

static func draw_back(c, g, e) -> void:
	D.light(g, Vector2(e.x, e.y), 58.0, Color(COL), 0.14 + 0.06 * e.phase)
	for b in g.beams:
		if b.dead: continue
		if b.style.begins_with("x-kr-swing"): _draw_swing(c, g, b, e)
		elif b.style.begins_with("x-kr-ring"): _draw_ring(c, g, b)
		elif b.style == "x-kr-tie": _draw_tie(c, g, b)
	_draw_fence(c, g)
	draw_marks(c, g)
	_waist(c, g, e, false)

static func draw_fx(c, g, e) -> void:
	_waist(c, g, e, true)
	for b in g.beams:
		if b.dead: continue
		if b.style == "x-kr-throw": _draw_throw(c, g, b)
		elif b.style == "x-kr-hook": _draw_hook(c, g, b)
	if e.state == "fight" and e.v.get("tie") != null:
		_draw_stake(c, g, e, Vector2(e.v.tie))
	if e.state == "fight" and e.v.get("tie2") != null:
		_draw_stake(c, g, e, Vector2(e.v.tie2))

## 가시 줄과 X 자 예고 (니힐 메아리에서도 rift.gd 가 부른다)
static func draw_marks(c, g) -> void:
	for b in g.beams:
		if b.dead or not (b.style == "x-kr-crack" or b.style == "x-kr-x"): continue
		var o := Vector2(b.x, b.y)
		if b.t < b.warn:
			var k: float = b.t / b.warn
			D.lane(c, g, o, b.ang, b.len, b.width, b.col, 0.45 + 0.5 * k, b.t)
		elif b.style == "x-kr-crack":
			var t: float = b.t - b.warn
			var u: float = minf(clampf(t / 0.1, 0.0, 1.0), clampf((b.life - t) / 0.12, 0.0, 1.0))
			var s: Dictionary = g.A.fx["strip-thorn" if b.col.is_equal_approx(Color(COL)) else "strip-thorn-nihil"]
			D.strip(c, s, o, b.ang, b.len * clampf(t / 0.12, 0.2, 1.0), (b.width + 9.0) * u, 0.0, Color.WHITE, false, 0.6)
			D.halo(g, o, b.ang, b.len, 30.0 * u, b.col, 0.3 * u)

## 크게 도는 길: 예고 동안 부채꼴이 깔리고 사슬이 벽에 걸린다 → 몸을 따라 사슬이 쓸고 지나간다
static func _draw_swing(c, g, b, e) -> void:
	var sd: float = float(b.style.get_slice(":", 1))
	var w: float = float(b.style.get_slice(":", 2))
	var o := Vector2(b.x, b.y)
	var mid: float = _swing_a(sd, 0.5)
	var half: float = (K.sw_a1 - K.sw_a0) / 2.0
	var t: float = b.t - w
	var end: float = K.sw_down + K.sw_stay + K.sw_back
	var r2: float = float(b.style.get_slice(":", 3)) if b.style.get_slice_count(":") > 3 else 0.0   # 심도 강화 1: 돌아오는 짧은 길
	# 부채꼴 예고 그림은 반지름 160, 반각 1.25. 각은 조금 눌러 맞춘다(반각 1.11)
	var s: Dictionary = g.A.fx["kriemhild-arc"]
	var a: float = clampf(b.t / 0.25, 0.0, 1.0) * (1.0 if t < 0.0 else (0.45 if t < end else 0.45 * clampf(1.0 - (t - end) / 0.3, 0.0, 1.0)))
	if r2 <= 0.0 and t >= K.sw_down and t < K.sw_down + K.sw_stay: a = 0.85      # 돌아오기 직전 다시 짙어진다
	if r2 > 0.0:   # 바깥 길은 내려가면 옅어지고, 안쪽 길은 처음부터 옅게 보이다가 돌아오기 직전 짙어진다
		var back: float = clampf((t - K.sw_down) / 0.15, 0.0, 1.0)
		var a2: float = clampf(b.t / 0.25, 0.0, 1.0) * lerpf(0.4, 1.0 if t < K.sw_down + K.sw_stay else 0.5, back) * clampf(1.0 - (t - end) / 0.3, 0.0, 1.0)
		a *= lerpf(1.0, 0.25, back)
		D.fx_mat(c, s, D.loop_frame(g, s), Transform2D(mid, Vector2(r2 / 160.0, r2 / 160.0 * -sd * half / 1.25), 0.0, o), Color(1, 1, 1, a2))
		D.ring(c, o, r2, Color("ffc8d0"), a2, mid - half, mid + half, 1.5)
	var kr: float = K.sw_r / 160.0
	var fl: float = sd if t < K.sw_down else -sd                       # 결은 베는 쪽으로 흐른다
	D.fx_mat(c, s, D.loop_frame(g, s), Transform2D(mid, Vector2(kr, kr * fl * half / 1.25), 0.0, o), Color(1, 1, 1, a))
	var body := Vector2(e.x, e.y)
	if t < 0.0:   # 갈고리가 벽으로 날아가 걸린다
		var f: float = clampf(1.0 + (t + 0.15) / 0.3, 0.0, 1.0)
		if f > 0.0: _chain(c, g, body, body.lerp(o, f), 1.0, true, 10.0)
	elif t < end + 0.1:
		_chain(c, g, body, o, 1.0, true, 10.0)
		var mv: bool = t < K.sw_down or (t > K.sw_down + K.sw_stay and t < end)
		if mv: D.halo(g, o, (body - o).angle(), K.sw_r if t < K.sw_down or r2 <= 0.0 else r2, 40.0, Color(COL), 0.4)
	for j in 2:   # 궤적
		var t0: float = 0.0 if j == 0 else K.sw_down + K.sw_stay
		var dur: float = K.sw_down if j == 0 else K.sw_back
		var sl: Dictionary = g.A.fx["kriemhild-slash"]
		var fr: int = int((t - t0) / dur * 0.36 * sl.fps)
		var dd: float = sd if j == 0 else -sd
		if t >= t0 and fr < sl.n: D.fx_mat(c, sl, fr, Transform2D(mid, Vector2(1.0, dd * half / 1.25) * ((K.sw_r if j == 0 or r2 <= 0.0 else r2) / 100.0), 0.0, o))

## 울타리: 겹마다 예고 띠가 깔렸다가, 가시 장미 덤불이 바깥에서 그만큼 밀려 들어온다 (한 덩어리로 그린다)
static func _draw_fence(c, g) -> void:
	for sx in [-1.0, 1.0]:
		var front := 0.0
		for b in g.beams:
			if b.dead or not b.style.begins_with("x-kr-fence") or (b.x < g.W / 2.0) != (sx < 0.0): continue
			if b.t < b.warn: D.lane(c, g, Vector2(b.x, 0.0), P.DOWN, g.H, b.width, b.col, 0.35 + 0.5 * b.t / b.warn, b.t)
			else: front += b.width * clampf((b.t - b.warn) / 0.18, 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.3, 0.0, 1.0)
		if front <= 0.5: continue
		var w: float = K.fw * K.fn + 6.0
		var x: float = front - w / 2.0 + 3.0      # 가시 끝이 판정보다 조금 나온다
		if sx > 0.0: x = g.W - x
		D.strip(c, g.A.fx["strip-thorn"], Vector2(x, -2.0), P.DOWN, g.H + 4.0, w, 0.0, Color(0.86, 0.82, 0.86), false, 0.7)
		D.halo(g, Vector2(front if sx < 0.0 else g.W - front, 0.0), P.DOWN, g.H, 22.0, Color(COL), 0.22)

## 원형 예고: 붉은 바닥 + 조여 드는 고리
static func _draw_ring(c, g, b) -> void:
	var r: float = float(b.style.get_slice(":", 1))
	var o := Vector2(b.x, b.y)
	var k: float = b.t / b.warn
	c.draw_circle(o, r, Color(Color(COL), 0.08 + 0.14 * k))
	D.ring(c, o, r, Color(COL), 0.6 + 0.4 * k, 0.0, TAU, 1.5)
	D.ring(c, o, r * (1.0 + 0.7 * (1.0 - k)), Color("ffc8d0"), 0.4 + 0.5 * k, 0.0, TAU, 1.0)
	for i in 12:   # 안쪽으로 돋는 톱니
		var a: float = i * TAU / 12.0 + b.t * 2.2
		var d := Vector2.from_angle(a)
		D.streak(c, o + d.rotated(0.14) * r, o + d * (r - 5.0 - 5.0 * k), Color("ff8a9a"), 0.5 + 0.5 * k, 1.5)

## 묶인 동안: 사슬 길이만큼의 고리. 밖으로 나가면 끌려온다는 표시로 안쪽으로 흐르는 빗금
static func _draw_tie(c, g, b) -> void:
	var o: Vector2 = b.to
	var k: float = clampf(b.t / maxf(b.warn, 0.01), 0.0, 1.0) * clampf((b.warn + b.life - b.t) / 0.3, 0.0, 1.0)
	D.ring(c, o, b.near, Color("c08a96"), 0.55 * k, 0.0, TAU, 1.0)
	for i in 24:
		var a: float = i * TAU / 24.0
		var f: float = fposmod(g.time * 1.2 + i * 0.5, 1.0)
		var d := Vector2.from_angle(a)
		D.streak(c, o + d * (b.near + 12.0 - 8.0 * f), o + d * (b.near + 5.0 - 8.0 * f), Color(COL), 0.7 * k * sin(f * PI), 1.5)

## 말뚝: 땅에 박힌 갈고리 + 보스와 기체 양쪽으로 이어진 사슬. 사슬은 팽팽할수록 붉다
static func _draw_stake(c, g, e, q: Vector2) -> void:
	var f = null
	for x in g.foes:
		if not x.dead and x.key == "kr_stake" and (f == null or absf(x.x - q.x) < absf(f.x - q.x)): f = x   # 말뚝이 둘이면 이 자리의 것
	if f == null: return
	_chain(c, g, Vector2(e.x, e.y + 4.0), q, 0.5, false, 7.0)
	for p in g.players:
		if p.gone: continue
		var pp := Vector2(p.x, p.y)
		var u: float = clampf((pp.distance_to(q) - K.st_R * 0.7) / (K.st_R * 0.3), 0.0, 1.0)
		_chain(c, g, q, pp, 0.75, false, 6.0)
		D.halo(g, q, (pp - q).angle(), pp.distance_to(q), 14.0, Color(COL), 0.35 * u)
	D.light(g, q, 26.0, Color(COL), 0.4)
	var h: Dictionary = g.A.fx["kriemhild-hook"]
	D.fx_rot(c, h, D.loop_frame(g, h), PI / 2.0, q.x, q.y - 10.0, Color(2.2, 2.2, 2.2) if f.flash > 0.0 else Color.WHITE, 1.0)
	# 남은 내구: 고리로
	D.ring(c, q, 17.0, Color("ffd0d8"), 0.25)
	D.ring(c, q, 17.0, Color("ffd0d8"), 0.95, -PI / 2.0, -PI / 2.0 + TAU * clampf(f.hp / f.mx, 0.0, 1.0), 2.0)

## 말뚝이 날아갈 길: 예고 띠 → 마지막 0.25초에 갈고리가 날아간다
static func _draw_throw(c, g, b) -> void:
	var o := Vector2(b.x, b.y)
	var d := Vector2.from_angle(b.ang)
	var k: float = b.t / b.warn
	D.lane(c, g, o, b.ang, b.len, b.width, b.col, 0.4 + 0.4 * k, b.t)
	D.ring(c, o + d * b.len, 12.0 + 14.0 * (1.0 - k), b.col, 0.9, 0.0, TAU, 1.5)
	var f: float = clampf((b.t - b.warn + 0.25) / 0.25, 0.0, 1.0)
	if f > 0.0: _chain(c, g, o, o + d * b.len * f)

## 가로지르는 갈고리: 예고 띠 → 갈고리가 벽에서 벽으로 → 사슬이 거두어진다
static func _draw_hook(c, g, b) -> void:
	var o := Vector2(b.x, b.y)
	var d := Vector2.from_angle(b.ang)
	if b.t < b.warn:
		D.lane(c, g, o, b.ang, b.len, b.width, b.col, 0.45 + 0.5 * b.t / b.warn, b.t)
		return
	var t: float = b.t - b.warn
	var f: float = clampf(t / K.L2_go, 0.0, 1.0)
	var bk: float = clampf((t - K.L2_life) / K.L2_go, 0.0, 1.0)   # 앞쪽부터 거두어지는 판정과 같은 빠르기로 사라진다
	_chain(c, g, o + d * b.len * bk, o + d * b.len * f, 1.0, true, 11.0)
	D.halo(g, o + d * b.len * bk, b.ang, b.len * maxf(f - bk, 0.0), 26.0, b.col, 0.35)

var boss := {
	"id": "kriemhild", "name": "크림힐트", "title": "용살자", "color": COL, "rim": "ffb8c4",
	"music": "boss-kriemhild",   # 임시 곡 (교체 예정)
	"phase_t": [20, 26, 30], "r": 15.0, "score": 5000,   # 페이즈별 체력: 같은 구역의 이그나·아우렐리아와 비슷하다 (임시값)
	"phase_names": ["용 사냥", "놓지 않아", "둘만의 세계"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	"layers": [func(g, e): kriemhild_l1(g, e), func(g, e): kriemhild_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"draw_back": func(c, g, e): draw_back(c, g, e),
}
