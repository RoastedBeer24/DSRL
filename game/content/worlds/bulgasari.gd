# 달밤 장터의 세 번째 구역 보스: 탐욕의 마수 불가사리 (GDD 3.6). dokkaebi.gd 의 more_bosses 로 이어진다.
# 쇠를 먹을수록 강해진다: 하늘에서 떨어지는 쇠붙이(엽전·방울·비녀)를 먼저 부수지 못하면 덥석 먹고, 등 뒤의 흑철 고리에 조각이 늘어 공격이 세진다(0~3단계, 페이즈가 바뀌어도 남는다).
# 먹은 엽전을 뱉어 고리로 펼치고 한쪽을 베어 물며, 고리를 녹여 만든 대검으로 크게 베고 내리꽂는다. 바닥에서는 화면을 한 입씩 베어 먹는다.
# 색은 흑철·진홍·쇳물. 소품 그림(2배 밀도): assets/bosses/bulgasari-coin·-bell·-pin(쇠붙이), -shard(흑철 고리 조각).
# 이펙트: bulgasari-bite(한 입. 니힐 메아리 -nihil), bulgasari-forge(대검이 꽂힌 자리), bulgasari-jaw·-hole(베어 물 자리의 예고와 구멍. 니힐 -nihil), bulgasari-arc·-blade·-slash(대검의 예고·날·궤적), bulgasari-chain(흑철 고리를 잇는 쇳물). 탄 iron:red(흑철 조각)·iron:orange(쇳물)·bcoin:gold(베어 먹힌 엽전).
# 광선 모양(그리기가 직접 그린다): x-bg-arc 대검이 쓸고 갈 부채꼴(그림만), x-bg-cut 대검의 날(판정만), x-bg-bite 베어 먹힌 자리. 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const T_COIN = preload("res://assets/bosses/bulgasari-coin.png")
const T_BELL = preload("res://assets/bosses/bulgasari-bell.png")
const T_PIN = preload("res://assets/bosses/bulgasari-pin.png")
const T_SHARD = preload("res://assets/bosses/bulgasari-shard.png")

const COL := "ff4636"      # 진홍 (보스 색)
const MOLT := "ff9a3a"     # 쇳물
const FOOD := ["bgs_coin", "bgs_bell", "bgs_pin"]   # 쇠붙이 졸개 (dokkaebi.gd 의 enemies)

const K := {
	# 쇠붙이: fd_n 개가 fd_y 높이까지 흔들리며 내려와(fd_fall 초) fd_t 초가 되면 먹으러 달려든다. 달려드는 동안(gr_t)에도 부술 수 있다
	"fd_fall": 2.4, "fd_t": 5.0, "fd_warn": 1.2, "fd_y0": 128.0, "fd_y1": 178.0, "gr_t": 0.7, "gr_stay": 0.7,
	"eat_n": 12, "eat_sp": 62.0,
	# 1) 냠냠: 벽에서 한 번 튕기는 쇳조각 부채 + 느린 쇳조각 고리. 단계마다 발수가 는다
	"p1_fd": 9.0, "p1_first": 1.0, "fl_iv": 2.3, "fl_first": 1.6, "fl_n": 5, "fl_spread": 1.7, "fl_sp": 104.0, "fl_t": 0.45,
	"rg_iv": 3.0, "rg_first": 2.8, "rg_n": 12, "rg_sp": 50.0,
	# 2) 한 입 엽전: 엽전 고리가 자리에 맺히고(mk) 한쪽을 베어 문 뒤(bt) 벌어진다. 빈 자리는 기체 쪽에서 off 안쪽으로 비껴 난다
	"dc_iv": 4.4, "dc_first": 0.7, "dc_n": 30, "dc_r": 34.0, "dc_bt": 0.9, "dc_go": 0.35, "dc_sp": 80.0, "dc_gap": 0.36, "dc_off": 0.42,
	"dc_step": 0.85, "dc_lag": 0.4,
	"cn_iv": 2.7, "cn_first": 2.6, "cn_n": 3, "cn_sp": 122.0, "p2_fd": 11.0,
	# 3) 달군 대검: 기체 쪽으로 다가와(sw_y) 대검을 들고(sw_warn) 부채꼴로 쓸어 벤 뒤(sw_t) 꽂는다. 날 끝에서 쇳물이 튄다
	"sw_iv": 5.2, "sw_first": 0.9, "sw_go": 0.5, "sw_warn": 1.05, "sw_t": 0.36, "sw_half": 1.25, "sw_len": 186.0, "sw_dlen": 14.0, "sw_n": 13, "sw_w": 30.0,
	"sw_y": 132.0, "sw_drip": 74.0, "pl_at": 0.3, "pl_n": 18, "pl_sp": 58.0, "sw_stay": 0.9,
	"mr_iv": 2.6, "mr_first": 4.2, "mr_n": 4, "mr_sp": 100.0, "p3_fd": 12.0,
	# 바닥(12% 아래) 다 먹을래!: 이빨 자국이 맺힌 자리(bt_warn)를 한 입씩 베어 먹는다. 그 자리는 bt_life 초 사라져 들어가면 맞는다
	"bt_iv": 1.55, "bt_first": 0.9, "bt_warn": 1.05, "bt_life": 1.5, "bt_r": 47.0, "bt_ring": 4.4, "bt_rn": 12, "bt_rsp": 46.0,
	# 겹 1 곳간 쌀(2구역부터): 기체 위로 쌀가마가 쏟아진다. 겹 2 양쪽 한 입(3구역): 기체 양옆(또는 위아래)을 짧게 베어 문다
	"L1_iv": 6.4, "L1_first": 2.2, "L1_t": 1.0, "L1_n": 22, "L1_w": 44.0, "L1_sp": 118.0,
	"L2_iv": 7.0, "L2_first": 4.6, "L2_t": 1.0, "L2_r": 34.0, "L2_d": 58.0, "L2_life": 0.45,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 엽전 고리가 두 겹 다 제 틈을 따로 베어 먹힌다. 바깥 dc_n0, 안쪽 dc_n1 개, 틈은 off 만큼 어긋나고, 안쪽은 bt2 초 늦게 베이고 lag 초 늦게 벌어진다.
# 강화 2 편식: 삼킨 쇠붙이에 따라 다음 끼니까지 쏘는 탄의 모양이 달라진다. 맺힘 t 초.
#   처음 물고 있는 것은 페이즈마다 무작위. 엽전은 휘어 도는 부채(av), 방울은 둘레로 퍼지는 고리(bell 개 더, 빠르기 bell_k 배), 비녀(쇠못)는 pin 갈래로 곧게 줄지어
const BD := {"dc_n0": 24, "dc_n1": 19, "off": 0.8, "bt2": 0.3, "lag": 0.6,
	"t": 0.65, "av": 0.4, "bell": 5, "bell_k": 0.8, "pin": 0.26, "pin_k": 0.13}

static func _rest(e) -> bool:
	return e.hp / e.mx < 0.12

# ══ 단계 (먹은 쇠. 0~3)
## 지금 단계. 페이즈가 바뀌면 e.v 가 비워지므로 meta 에도 적어 둔다 (호스트·게스트 각자)
static func eaten(e) -> int:
	var n: int = e.v.get("eat", e.get_meta("eat", 0))
	e.set_meta("eat", n)
	return n

## 마지막에 삼킨 쇠붙이 (심도 강화 2 편식. "" 이면 아직 없다). 단계처럼 meta 에도 적어 둔다
static func diet(e) -> String:
	var k: String = e.v.get("diet", e.get_meta("diet", ""))
	e.set_meta("diet", k)
	return k

## 편식 탄: 원래 부채(n 발, 폭 spread, 빠르기 sp) 대신 삼킨 쇠붙이 모양으로 쏜다. 삼킨 것이 없으면 false
static func _diet_shot(g, e, n: int, spread: float, sp: float, o := {}) -> bool:
	if g.deep(e) < 2: return false
	var a: float = P.aim(g, e)
	match diet(e):
		"bgs_coin":   # 엽전: 굴러가며 휘는 부채 (좌우 번갈아 휜다)
			for i in n:
				P.charged(g, e.x, e.y, a + (float(i) / maxi(n - 1, 1) - 0.5) * spread, sp, "bcoin:gold", BD.t, o.merged({"av": BD.av if i % 2 else -BD.av, "no_fx": i > 0}))
		"bgs_bell":   # 방울: 둘레로 울려 퍼지는 고리 (벽에 튕기지 않는다)
			var m: int = n + BD.bell
			for i in m: P.charged(g, e.x, e.y, a + (i + 0.5) * TAU / m, sp * BD.bell_k, "suzu:gold", BD.t, {"no_fx": i > 0})
		"bgs_pin":    # 비녀: 세 갈래로 곧게, 앞뒤로 줄지어
			for i in n: P.charged(g, e.x, e.y, a + (i % 3 - 1) * BD.pin, sp * (1.0 - BD.pin_k * (i / 3)), "pin:gold", BD.t, o.merged({"no_fx": i > 0}))
		_: return false
	return true

## 쇠붙이 n 개를 떨어뜨린다: 왼쪽·오른쪽으로 나눠 흔들리며 내려온다
static func _drop_food(g, e, n: int) -> void:
	if not g.summon_ok(): return
	var side: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for i in n:
		var x: float = 135.0 + side * (1.0 if i == 0 else -1.0) * (56.0 + g.rng.randf() * 34.0)
		var f = g.spawn_enemy(FOOD[g.rng.randi() % FOOD.size()], x, -14.0, "hold", "dokkaebi")
		f.v = {"by": -14.0, "x0": x, "ty": lerpf(K.fd_y0, K.fd_y1, g.rng.randf()), "life": K.fd_t + 6.0}
		g.foe_var(f, "wait", i * 1.3)   # 남은 시간 고리를 게스트도 똑같이 그린다
	g.sfx("pop", 0.1, 0.5, true)

## 쇠붙이의 매 걸음 (호스트): 내려와 떠 있다가, 때가 되면 불가사리가 달려들어 먹는다. 페이즈마다 맨 앞에서 부른다
static func _food_step(g, e) -> void:
	for f in g.foes:
		if f.dead or f.boss or not String(f.key).begins_with("bgs_"): continue
		var u: float = clampf(f.t / K.fd_fall, 0.0, 1.0)
		f.v.by = lerpf(-14.0, f.v.get("ty", 150.0), 1.0 - (1.0 - u) * (1.0 - u))
		f.x = f.v.get("x0", f.x) + sin(f.t * 1.7) * 9.0
		if f.t >= K.fd_t + f.v.get("wait", 0.0) and not e.v.has("grab") and e.pt >= e.v.get("busy", -1.0):
			e.v.grab = f
			e.v.grab_t = e.pt
			e.v.home = e.v.get("pos", Vector2(g.W / 2.0, 84.0))
			e.v.busy = e.pt + K.gr_t + K.gr_stay
			g.sfx("dash", 0.1, 0.5, true)
	if not e.v.has("grab"): return
	var q = e.v.grab
	var t: float = e.pt - e.v.grab_t
	if not q.dead:
		e.v.move_k = 7.0
		e.v.pos = Vector2(q.x, q.v.by - 14.0)
	if t < K.gr_t: return
	e.v.erase("grab")
	e.v.move_k = 3.0
	g.boss_attack(e, "attack4")
	if q.dead:   # 먼저 부쉈다: 헛물만 켠다
		return
	q.v.life = 0.0
	g.foe_var(e, "eat", mini(eaten(e) + 1, 3))
	if g.deep(e) >= 2: g.foe_var(e, "diet", q.key)
	g.efx("bulgasari-bite", q.x, q.v.by, {"sc": 0.75, "a": 1.0})
	g.sfx("boom", 0.1, 0.4, true)
	P.ring_at(g, q.x, q.v.by, K.eat_n + 2 * eaten(e), K.eat_sp, g.rng.randf() * TAU, "iron:red", {"ghost": 0.25})

static func _begin(g, e) -> void:
	P.run_later(g, e)
	if not e.v.has("eat"):
		g.foe_var(e, "eat", eaten(e))
		if g.deep(e) >= 2:   # 편식: 페이즈마다 품에서 하나(앞의 것과 다른 것)를 꺼내 물고 시작한다. 단계는 오르지 않는다
			var i: int = FOOD.find(diet(e))
			g.foe_var(e, "diet", FOOD[(i + 1 + g.rng.randi() % 2) % 3 if i >= 0 else g.rng.randi() % 3])
			g.efx("bulgasari-bite", e.x - 32.0, e.y - 20.0, {"sc": 0.45, "a": 1.0})
	_food_step(g, e)

static func _busy(e) -> bool:
	return e.pt < e.v.get("busy", -1.0)

# ══ 1) 냠냠
static func phase1(g, e) -> void:
	_begin(g, e)
	if not _busy(e): e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.6) * 52.0, 86.0 + sin(e.pt * 1.3) * 6.0)
	if not e.cd.has("d"): e.cd["d"] = K.p1_first
	if P.tick(g, e, "d", K.p1_fd): _drop_food(g, e, 2)
	if not e.cd.has("f"): e.cd["f"] = K.fl_first
	if P.tick(g, e, "f", K.fl_iv): _flick(g, e)
	if not e.cd.has("r"): e.cd["r"] = K.rg_first
	if P.tick(g, e, "r", K.rg_iv):
		P.ring(g, e, K.rg_n + 2 * eaten(e), K.rg_sp, g.rng.randf() * TAU, "iron:red", {"ghost": 0.15})

## 쇳조각 튕기기: 넓은 부채. 옆벽에 한 번 튕겨 돌아온다
static func _flick(g, e) -> void:
	g.boss_attack(e, "attack")
	if _diet_shot(g, e, K.fl_n + eaten(e), K.fl_spread, K.fl_sp, {"bounce": 1}): return
	P.charged_fan(g, e, P.aim(g, e), K.fl_n + eaten(e), K.fl_spread, K.fl_sp, "iron:orange", K.fl_t, {"bounce": 1})

# ══ 2) 한 입 엽전
## 엽전 고리 하나: c 둘레에 맺혔다가 기체 쪽 한 자리를 베어 먹히고 벌어진다. 뒤따르는 안쪽 고리도 같은 자리가 빈다
static func _disc(g, e, c: Vector2, extra: int, kind := "coin:gold", bite := "bulgasari-bite") -> void:
	var tp = g.target_for(c.x, c.y)
	var a: float = atan2(tp.y - c.y, tp.x - c.x) + (g.rng.randf() * 2.0 - 1.0) * K.dc_off
	var n: int = K.dc_n + extra
	for j in 2:
		for i in n:
			var th: float = a + (i + 0.5 * j) * TAU / n
			var r: float = K.dc_r - j * 13.0
			var q: Vector2 = c + Vector2.from_angle(th) * r
			if j == 1 and i % 2: continue
			if absf(angle_difference(th, a)) < K.dc_gap:
				g.shoot(q.x, q.y, th, 0.0, kind, {"ghost": K.dc_bt + 0.1, "fuse": K.dc_bt, "nopop": true})
			else:
				P.charged(g, q.x, q.y, th, K.dc_sp, kind, K.dc_bt + K.dc_go + j * K.dc_lag, {"no_fx": true})
	var m: Vector2 = c + Vector2.from_angle(a) * (K.dc_r - 4.0)
	g.efx("efx-gather-gold", c.x, c.y, {"sp": 0.6})
	P.later(g, e, K.dc_bt - 0.16, func(g2, _e2):
		g2.efx(bite, m.x, m.y, {"sc": 0.62, "a": 1.0, "rot": a + PI / 2.0})
		g2.sfx("pop", 0.06, 0.6, true))

## 심도 강화 1: 두 겹 고리의 틈이 서로 어긋난다. 바깥 고리의 틈(기체 쪽)으로 들어가 안쪽 고리의 틈(s 쪽으로 off 비낀 곳)으로 빠져나온다
static func _disc2(g, e, c: Vector2, extra: int, s: float) -> void:
	var tp = g.target_for(c.x, c.y)
	var a0: float = atan2(tp.y - c.y, tp.x - c.x) + (g.rng.randf() * 2.0 - 1.0) * K.dc_off
	g.efx("efx-gather-gold", c.x, c.y, {"sp": 0.6})
	for j in 2:
		var a: float = a0 + j * s * BD.off
		var n: int = (BD.dc_n0 if j == 0 else BD.dc_n1) + extra
		var bt: float = K.dc_bt + j * BD.bt2
		var r: float = K.dc_r - j * 14.0
		for i in n:
			var th: float = a + (i + 0.5) * TAU / n
			var q: Vector2 = c + Vector2.from_angle(th) * r
			if absf(angle_difference(th, a)) < K.dc_gap:
				g.shoot(q.x, q.y, th, 0.0, "coin:gold", {"ghost": bt + 0.1, "fuse": bt, "nopop": true})
			else:
				P.charged(g, q.x, q.y, th, K.dc_sp, "coin:gold", K.dc_bt + K.dc_go + j * BD.lag, {"no_fx": true})
		var m: Vector2 = c + Vector2.from_angle(a) * (r - 4.0)
		P.later(g, e, bt - 0.16, func(g2, _e2):
			g2.efx("bulgasari-bite", m.x, m.y, {"sc": 0.62 - 0.14 * j, "a": 1.0, "rot": a + PI / 2.0})
			g2.sfx("pop", 0.06, 0.6, true))

static func phase2(g, e) -> void:
	_begin(g, e)
	if not _busy(e): e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.5) * 34.0, 84.0)
	if not e.cd.has("c"): e.cd["c"] = K.dc_first
	if P.tick(g, e, "c", K.dc_iv):
		g.boss_attack(e, "attack2")
		e.v.cn = -e.v.get("cn", 1.0)
		var spots := [Vector2(135.0 + e.v.cn * 74.0, 104.0), Vector2(135.0 - e.v.cn * 74.0, 128.0), Vector2(135.0, 160.0)]
		for i in (3 if eaten(e) >= 3 else 2):
			P.later(g, e, i * K.dc_step, func(g2, e2):
				if g2.deep(e2) >= 1: _disc2(g2, e2, spots[i], eaten(e2), e2.v.cn * (1.0 if i % 2 else -1.0))
				else: _disc(g2, e2, spots[i], eaten(e2)))
	if not e.cd.has("n"): e.cd["n"] = K.cn_first
	if P.tick(g, e, "n", K.cn_iv):
		# 이빨 자국 난 엽전을 뱉는다: 줄지어 셋씩, 단계마다 한 줄 더
		var a: float = P.aim(g, e)
		var m: int = 1 + mini(eaten(e), 2)
		if not _diet_shot(g, e, K.cn_n * m, 0.5 + 0.2 * m, K.cn_sp - 16.0):
			for k in m:
				for i in K.cn_n: P.charged(g, e.x, e.y, a + (k - (m - 1) / 2.0) * 0.34, K.cn_sp - i * 16.0, "bcoin:gold", 0.4, {"no_fx": i + k > 0})
	if not e.cd.has("d"): e.cd["d"] = 3.4
	if P.tick(g, e, "d", K.p2_fd): _drop_food(g, e, 1)

# ══ 3) 달군 대검
## 대검이 도는 축 (가슴 높이)
static func _hilt(e) -> Vector2:
	return Vector2(e.x, e.y + 2.0)

## 다가가기 → 부채꼴 예고 → 쓸어 베기 → 꽂기. dir 은 베는 방향(번갈아)
static func _sword(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	var at := Vector2(clampf(tp.x, 70.0, g.W - 70.0), K.sw_y)
	e.v.pos = at
	e.v.move_k = 6.0
	e.v.busy = e.pt + K.sw_go + K.sw_warn + K.sw_t + K.pl_at + K.sw_stay
	e.v.dir = -e.v.get("dir", 1.0)
	var dir: float = e.v.dir
	P.later(g, e, K.sw_go, func(g2, e2):
		var h := _hilt(e2)
		e2.v.pos = Vector2(e2.x, e2.y)
		var t2 = g2.target_for(h.x, h.y)
		var a: float = clampf(atan2(t2.y - h.y, t2.x - h.x), 0.9, PI - 0.9)
		var L: float = K.sw_len + K.sw_dlen * eaten(e2)
		g2.sfx("warn", 0.2, 0.5, true)
		g2.beam(h.x, h.y, a - dir * K.sw_half, {"warn": K.sw_warn + K.sw_t + 0.35, "life": 0.0, "width": 1.0, "len": 1.0, "color": MOLT,
			"style": "x-bg-arc:%.3f:%.1f:%.2f" % [dir * K.sw_half * 2.0, L, K.sw_warn], "noflash": true})
		for i in K.sw_n:
			var u: float = float(i) / (K.sw_n - 1)
			var th: float = a + dir * (u * 2.0 - 1.0) * K.sw_half
			g2.beam(h.x, h.y, th, {"warn": K.sw_warn + u * K.sw_t, "life": 0.09, "width": K.sw_w, "len": L, "color": MOLT, "style": "x-bg-cut", "noflash": true})
			if i % 2 == 0 or eaten(e2) >= 2:
				P.later(g2, e2, K.sw_warn + u * K.sw_t, func(g3, _e3):
					var q: Vector2 = h + Vector2.from_angle(th) * (L - 8.0)
					g3.shoot(q.x, q.y, th, K.sw_drip, "iron:orange", {"ghost": 0.2}))
		# 베는 순간이 모션의 다섯째 칸에 오도록
		# 모션은 12칸/초: 들어 올리기 0.5초 → 베기(일곱째 칸) → 내리꽂기(열한째 칸)
		P.later(g2, e2, K.sw_warn - 0.5, func(g3, e3): g3.boss_attack(e3, "attack3"))
		P.later(g2, e2, K.sw_warn, func(g3, _e3): g3.sfx("dash", 0.05, 0.8, true))
		P.later(g2, e2, K.sw_warn + K.pl_at, func(g3, _e3):
			g3.efx("bulgasari-forge", h.x, h.y + 34.0, {"sc": 1.0, "a": 1.0})
			g3.sfx("boom", 0.1, 0.6, true)
			g3.shake = maxf(g3.shake, 0.35)
			P.ring_at(g3, h.x, h.y + 30.0, K.pl_n + 2 * eaten(e2), K.pl_sp, g3.rng.randf() * TAU, "iron:red", {"ghost": 0.25})))

static func phase3(g, e) -> void:
	_begin(g, e)
	if finale(g, e): return
	if not _busy(e):
		e.v.move_k = 3.0
		e.v.pos = Vector2(g.W / 2.0 + sin(e.pt * 0.55) * 40.0, 86.0)
	if not e.cd.has("s"): e.cd["s"] = K.sw_first
	if not e.v.has("grab") and P.tick(g, e, "s", K.sw_iv): _sword(g, e)
	if not e.cd.has("m"): e.cd["m"] = K.mr_first
	if P.tick(g, e, "m", K.mr_iv) and not _diet_shot(g, e, K.mr_n + eaten(e), 1.1, K.mr_sp): P.charged_fan(g, e, P.aim(g, e), K.mr_n + eaten(e), 1.1, K.mr_sp, "iron:orange", 0.45)
	if not e.cd.has("d"): e.cd["d"] = 2.4
	if P.tick(g, e, "d", K.p3_fd): _drop_food(g, e, 1)

# ══ 바닥(체력 12% 아래) · 다 먹을래!
## 한 입: c 둘레 r 이 이빨 자국으로 맺혔다가 사라진다. 그 안의 탄도 함께 먹힌다. 판정은 원 안쪽의 네모(그림보다 조금 작다)
static func _bite(g, e, c: Vector2, r: float, warn: float, life: float, col := COL, fxn := "bulgasari-bite") -> void:
	g.beam(c.x - r * 0.78, c.y, 0.0, {"warn": warn, "life": life, "width": r * 1.4, "len": r * 1.56, "color": col, "style": "x-bg-bite:%.1f" % r, "noflash": true})
	P.later(g, e, warn - 0.16, func(g2, _e2): g2.efx(fxn, c.x, c.y, {"sc": r / 40.0, "a": 1.0}))
	P.later(g, e, warn, func(g2, _e2):
		g2.sfx("boom", 0.08, 0.5, true)
		g2.shake = maxf(g2.shake, 0.2)
		var ate := []
		for b in g2.bul:
			if not b.dead and Vector2(b.x - c.x, b.y - c.y).length() < r: ate.append(b)
		g2.drop_bullets(ate))

static func finale(g, e) -> bool:
	if not _rest(e) or e.phase != 2: return false
	if not e.v.has("grab"):
		e.v.move_k = 3.0
		e.v.pos = Vector2(g.W / 2.0, 82.0)
	if not e.v.has("low"):
		e.v.low = true
		g.boss_attack(e, "attack4")
		g.shake = maxf(g.shake, 0.35)
		e.cd["b"] = K.bt_first
		e.cd["br"] = 2.4
	if P.tick(g, e, "b", K.bt_iv):
		g.boss_attack(e, "attack4")
		e.v.bn = e.v.get("bn", 0) + 1
		var tp = g.target_for(e.x, e.y)
		var c := Vector2(clampf(tp.x, 30.0, g.W - 30.0), clampf(tp.y, 170.0, g.H - 30.0))
		_bite(g, e, c, K.bt_r, K.bt_warn, K.bt_life)
		# 한 입 더: 옆(번갈아)에 하나. 기체가 빠질 반대쪽은 비워 둔다
		var s: float = 1.0 if e.v.bn % 2 else -1.0
		var x2: float = c.x + s * K.bt_r * 1.9
		if x2 < 6.0 or x2 > g.W - 6.0: x2 = c.x - s * K.bt_r * 1.9
		P.later(g, e, 0.3, func(g2, e2): _bite(g2, e2, Vector2(x2, clampf(c.y + (g2.rng.randf() - 0.5) * 50.0, 170.0, g2.H - 24.0)), K.bt_r * 0.85, K.bt_warn, K.bt_life))
	if P.tick(g, e, "br", K.bt_ring):
		P.ring(g, e, K.bt_rn, K.bt_rsp, g.rng.randf() * TAU, "iron:red", {"ghost": 0.15})
	return true

# ══ 구역에 따른 패턴 겹
## 겹 1 · 곳간 쌀: 기체 위 하늘이 갈라져(예고) 쌀이 한 가마 쏟아진다
static func bulgasari_l1(g, e) -> void:
	if _rest(e): return
	if not e.cd.has("L1r"): e.cd["L1r"] = K.L1_first
	if not P.tick(g, e, "L1r", K.L1_iv): return
	var x: float = clampf(g.target_for(e.x, e.y).x, 26.0, g.W - 26.0)
	P.warn_line(g, x, 0.0, P.DOWN, K.L1_t, K.L1_w, "ffe6a0")
	for i in K.L1_n:
		P.later(g, e, K.L1_t + i * 0.045, func(g2, _e2):
			g2.shoot(x + (g2.rng.randf() - 0.5) * (K.L1_w - 6.0), -4.0, P.DOWN + (g2.rng.randf() - 0.5) * 0.08, K.L1_sp * (0.85 + g2.rng.randf() * 0.4), "rice:gold"))

## 겹 2 · 양쪽 한 입: 기체 양옆과 위아래를 번갈아 짧게 베어 문다 (가만히 있으면 사이가 빈다)
static func bulgasari_l2(g, e) -> void:
	if _rest(e): return
	if not e.cd.has("L2b"): e.cd["L2b"] = K.L2_first
	if not P.tick(g, e, "L2b", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L2s = not e.v.get("L2s", false)
	var d := Vector2(K.L2_d, 0.0) if e.v.L2s else Vector2(0.0, K.L2_d)
	for s in [-1.0, 1.0]: _bite(g, e, Vector2(tp.x, tp.y) + d * s, K.L2_r, K.L2_t, K.L2_life)

# ══ 니힐의 메아리 (rift.gd 가 부른다): 균열에서 엽전 고리가 벌어지고, 기체가 선 자리를 한 입 베어 먹는다
static func echo(g, e, at: Vector2) -> void:
	_disc(g, e, at, 0, "coin:gold", "bulgasari-bite-nihil")
	var tp = g.target_for(at.x, at.y)
	var c := Vector2(clampf(tp.x, 30.0, g.W - 30.0), clampf(tp.y, 150.0, g.H - 30.0))
	P.later(g, e, 0.35, func(g2, e2): _bite(g2, e2, c, 40.0, 1.0, 0.7, "b46aff", "bulgasari-bite-nihil"))

# ══ 그리기 (보기용. 호스트·게스트 각자)
static func _tex(c, t: Texture2D, q: Vector2, sc: float, a := 1.0, ang := 0.0, mod := Color.WHITE) -> void:
	var s := t.get_size()
	c.draw_set_transform(q + D.off, ang, Vector2(sc, sc) * 0.5)
	c.draw_texture(t, -s / 2.0, Color(mod.r, mod.g, mod.b, mod.a * a))
	c.draw_set_transform(D.off, 0.0, Vector2.ONE)

## 등 뒤의 흑철 고리: 안쪽 고리 열 조각, 먹을 때마다 바깥 고리에 네 조각씩. 단계가 오를수록 붉게 달아오른다. 쓰러지면 부서져 흩어진다
static func draw_back(c, g, e) -> void:
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-bg-bite"): _draw_bite(c, g, b)
	var n: int = eaten(e)
	var heat: float = 0.25 + 0.25 * n
	var o := Vector2(e.x, e.y - 6.0)
	var br: float = clampf(e.st / 0.9, 0.0, 1.0) if e.state == "down" else (1.0 if e.state == "leave" else 0.0)
	if br >= 1.0: return
	var pulse: float = 0.5 + 0.5 * sin(g.time * 3.0)
	D.light(g, o, 52.0 + 6.0 * n, Color(COL), (0.12 + 0.09 * n + 0.05 * pulse) * (1.0 - br))
	for j in 2:
		var m: int = 10 if j == 0 else n * 4
		var r: float = (29.0 if j == 0 else 41.0) + pulse
		for i in m:
			var a: float = i * TAU / m + g.time * (0.35 if j == 0 else -0.25)
			var q: Vector2 = o + Vector2.from_angle(a) * (r + br * (30.0 + 26.0 * sin(i * 2.4)))
			q.y += br * br * 70.0
			var gl: float = heat * (0.6 + 0.4 * sin(g.time * 4.0 + i * 1.3))
			_tex(c, T_SHARD, q, 0.8 if j == 0 else 0.92, 1.0 - br, a + PI / 2.0 + br * (3.0 + i % 3), Color(1.0 + gl * 0.9, 1.0 + gl * 0.15, 1.0))
	# 고리를 잇는 붉은 기운
	if br <= 0.0:
		var ch: Dictionary = g.A.fx["bulgasari-chain"]     # 반지름 29
		D.fx_frame(c, ch, D.loop_frame(g, ch), o.x, o.y, (29.0 + pulse) / 29.0, Color(1, 1, 1, 0.4 + 0.15 * n))
		if n > 0: D.fx_rot(c, ch, ch.n - 1 - D.loop_frame(g, ch, 4), 0.3, o.x, o.y, Color(1.0, 1.0, 0.8, 0.2 + 0.2 * n), (41.0 + pulse) / 29.0)

## 니힐 메아리의 한 입 (rift.gd 의 그리기가 부른다)
static func draw_marks(c, g) -> void:
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-bg-bite"): _draw_bite(c, g, b)

static func draw_fx(c, g, e) -> void:
	for b in g.beams:
		if not b.dead and b.style.begins_with("x-bg-arc"): _draw_arc(c, g, b)
	_draw_food(c, g, e)
	_draw_diet(c, g, e)

## 편식 (심도 강화 2): 마지막에 삼킨 쇠붙이가 머리 옆에 달아올라 떠 있다 (다음 탄의 모양을 알려 준다)
static func _draw_diet(c, g, e) -> void:
	if g.deep(e) < 2 or e.state != "fight": return
	var k: String = diet(e)
	if k == "": return
	var q := Vector2(e.x - 32.0, e.y - 20.0 + sin(g.time * 2.4) * 2.0)
	var t: Texture2D = T_COIN if k == "bgs_coin" else (T_BELL if k == "bgs_bell" else T_PIN)
	D.light(g, q, 26.0, Color(MOLT), 0.45 + 0.1 * sin(g.time * 5.0))
	_tex(c, t, q, 1.1, 1.0, sin(g.time * 3.0) * 0.2, Color(2.0, 1.6, 1.3))
	D.ring(c, q, 13.0, Color(MOLT), 0.7, g.time * 2.0, g.time * 2.0 + 4.6, 1.2)

## 떨어지는 쇠붙이: 둘레에 남은 시간 고리. 다 되어 가면 붉게 깜빡이고 불가사리와의 사이에 침 흘리듯 점선이 이어진다
static func _draw_food(c, g, e) -> void:
	if e.state != "fight": return
	for f in g.foes:
		if f.dead or f.boss or not String(f.key).begins_with("bgs_"): continue
		var q := Vector2(f.x, f.y)
		var left: float = K.fd_t + f.v.get("wait", 0.0) - f.t
		var hot: float = clampf(1.0 - left / K.fd_warn, 0.0, 1.0)
		var t: Texture2D = T_COIN if f.key == "bgs_coin" else (T_BELL if f.key == "bgs_bell" else T_PIN)
		var col := Color("ffd98a").lerp(Color(COL), hot)
		var md := Color(2.2, 2.2, 2.2) if f.flash > 0.0 else Color(1.0 + 0.5 * hot, 1.0, 1.0)
		D.light(g, q, 24.0, col, 0.3 + 0.3 * hot)
		_tex(c, t, q, 1.0, 1.0, sin(f.t * 2.2) * 0.25, md)
		D.ring(c, q, 15.0, col, 0.25)
		D.ring(c, q, 15.0, col, 0.9, -PI / 2.0, -PI / 2.0 + TAU * clampf(left / K.fd_t, 0.0, 1.0), 2.0)
		if hot > 0.0:
			var a := Vector2(e.x, e.y - 14.0)
			var d: Vector2 = q - a
			# 곧 먹으러 갈 길: 쇠붙이 쪽으로 흐르는 빛
			if d.length() > 44.0: D.strip(c, g.A.fx["strip-lane"], a + d.normalized() * 22.0, d.angle(), d.length() - 40.0, 9.0, g.time * 70.0, Color(1.0, 0.72, 0.55, 0.85 * hot))

## 대검: 쓸고 갈 부채꼴이 옅게 깔리고 테두리가 달아오른다 → 쇳물 날이 지나가며 뒤로 붉은 꼬리를 끈다
static func _draw_arc(c, g, b) -> void:
	var sw: float = float(b.style.get_slice(":", 1))
	var L: float = float(b.style.get_slice(":", 2))
	var w: float = float(b.style.get_slice(":", 3))
	var o := Vector2(b.x, b.y)
	var sd: float = signf(sw)
	# 부채꼴 그림(bulgasari-arc 반지름 160, -slash 100)은 폭 ±sw_half 로 그려 두었다. 반대쪽에서 벨 때는 뒤집는다
	var mid: float = b.ang + sw * 0.5
	if b.t < w:
		var k: float = b.t / w
		var s: Dictionary = g.A.fx["bulgasari-arc"]
		D.fx_mat(c, s, D.loop_frame(g, s), Transform2D(mid, Vector2(L / 160.0, L / 160.0 * sd), 0.0, o), Color(1, 1, 1, 0.6 + 0.4 * k))
		# 달아오르는 대검: 시작 자리에서 자라난다
		var g1: float = clampf((k - 0.35) / 0.65, 0.0, 1.0)
		if g1 > 0.0: _blade(c, g, o, b.ang, L * g1, 0.4 + 0.6 * g1, sd)
		return
	var sl: Dictionary = g.A.fx["bulgasari-slash"]
	var fr: int = int((b.t - w) / K.sw_t * 0.36 * sl.fps)
	if fr < sl.n: D.fx_mat(c, sl, fr, Transform2D(mid, Vector2(L / 100.0, L / 100.0 * sd), 0.0, o))
	var f: float = clampf((b.t - w) / K.sw_t, 0.0, 1.0)
	if f < 1.0: _blade(c, g, o, b.ang + sw * f, L, 1.0, sd)

## 달군 대검 (그림 길이 100). sd 는 날이 향하는 쪽
static func _blade(c, g, o: Vector2, a: float, L: float, k: float, sd: float) -> void:
	if L < 20.0: return
	var s: Dictionary = g.A.fx["bulgasari-blade"]
	D.fx_mat(c, s, D.loop_frame(g, s), Transform2D(a, Vector2(L / 100.0, L / 100.0 * 0.85 * sd), 0.0, o), Color(1, 1, 1, k))
	D.halo(g, o + Vector2.from_angle(a) * 14.0, a, L - 14.0, 44.0 * k, Color(MOLT), 0.45 * k)

# 베어 먹힌 자리: 예고 동안 붉은 원 안에서 위아래 이빨이 다물려 오고(bulgasari-jaw), 문 뒤에는 이빨 자국 난 검은 구멍이 된다(bulgasari-hole).
# 두 그림의 반지름은 44. 판정(style 의 r)에 맞춰 키운다
static func _draw_bite(c, g, b) -> void:
	var r: float = float(b.style.get_slice(":", 1))
	var o := Vector2(b.x + r * 0.78, b.y)
	var sfx: String = "" if b.col.is_equal_approx(Color(COL)) else "-nihil"
	if b.t < b.warn:
		var s: Dictionary = g.A.fx["bulgasari-jaw" + sfx]
		D.fx_frame(c, s, int(b.t / b.warn * s.n), o.x, o.y, r / 44.0)
		return
	var t: float = b.t - b.warn
	var u: float = minf(clampf(t / 0.08, 0.0, 1.0), clampf((b.life - t) / 0.12, 0.0, 1.0))
	var h: Dictionary = g.A.fx["bulgasari-hole" + sfx]
	D.fx_frame(c, h, D.loop_frame(g, h), o.x, o.y, r / 44.0 * (0.85 + 0.15 * u), Color(1, 1, 1, u))
	D.light(g, o, r * 1.5, b.col, 0.28 * u)

var boss := {
	"id": "bulgasari", "name": "불가사리", "title": "탐욕의 마수", "color": COL, "music": "boss-bulgasari", "rim": "ffd0c0",
	"phase_t": [22, 26, 30], "r": 15.0, "score": 5000,   # 페이즈별 체력: 같은 구역의 홍란·메아리와 비슷하다 (임시값)
	"phase_names": ["냠냠", "한 입 엽전", "달군 대검"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	"layers": [func(g, e): bulgasari_l1(g, e), func(g, e): bulgasari_l2(g, e)],
	"draw": func(c, g, e): draw_fx(c, g, e),
	"draw_back": func(c, g, e): draw_back(c, g, e),
}
