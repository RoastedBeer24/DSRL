# 폐허 도시의 두 번째 구역 보스: 해커 소녀 시안 (GDD 3.8). scifi.gd 의 more_bosses 로 이어진다.
# 홀로그램 창에서 쏟아지는 데이터 탄, 표식을 먼저 띄우고 건너뛰는 글리치 탄, 포트(틈)가 열리는 방화벽 레이저 벽, 쫓아오는 커서 탄.
# 색은 청록·분홍. 이펙트는 fx/dsrl/cyan-*.js (창 cyan-window·-pink·-err, 글리치 표식 cyan-glitch, 화면 띠 cyan-band,
# 포트 cyan-port, 커서 클릭 cyan-click, 시스템 다운 cyan-crash). 탄 모양 packet(데이터 탄)·cursor(커서 탄). 수치는 전부 임시값
extends RefCounted

const P = preload("res://game/run/patterns.gd")

const COL := "4af0e8"     # 청록 (보스 색, 레이저)
const PINK := "ff5fc8"

const K := {
	# 1) 패킷 전송: 창 둘이 열리고(w_open) 번갈아 '조준 줄기'와 '쏟아붓기'. 보스는 맺혔다 퍼지는 데이터 고리
	"w_iv": 3.4, "w_first": 1.0, "w_open": 0.6,
	"st_n": 11, "st_gap": 0.085, "st_sp": 150.0, "st_wave": 0.09,
	"dp_rows": 6, "dp_gap": 0.13, "dp_sp": 96.0, "dp_cols": 3, "dp_dx": 11.0,
	"r1_iv": 2.6, "r1_n": 10, "r1_sp": 70.0, "r1_t": 0.45,
	# 2) 글리치: 부채가 옆으로 건너뛰고(gf_jump), 고리가 앞으로 건너뛰거나 뒤로 되감긴다(lr_skip). 예고(표식) warn 초
	"gf_iv": 3.0, "gf_n": 7, "gf_spread": 0.95, "gf_sp": 80.0, "gf_fly": 0.9, "gf_warn": 0.55, "gf_jump": 46.0,
	"lr_iv": 3.6, "lr_first": 1.6, "lr_n": 14, "lr_sp": 56.0, "lr_fly": 1.3, "lr_warn": 0.55, "lr_skip": 42.0,
	# 3) 방화벽: 화면 끝에 포트가 표시된 벽 예고(fw_warn) → 벽이 가로질러 온다. 두 겹 벽은 fw_gap 만큼 떨어져 포트 높이가 fw_step 다르다
	"fw_iv": 5.6, "fw_first": 0.8, "fw_warn": 1.0, "fw_sp": 64.0, "fw_h": 22.0, "fw_gap": 76.0, "fw_step": 42.0, "fw_w": 6.0,
	"cu_iv": 2.8, "cu_first": 2.0, "cu_t": 0.5, "cu_sp": 66.0, "cu_home": 1.5, "cu_home_t": 2.4,
	"r3_iv": 3.0, "r3_n": 12, "r3_sp": 54.0,
	# 바닥(12% 아래) 시스템 다운: 바둑판 자리에 번갈아 열리는 오류 창 + 틈이 굽이치는 진행 막대 줄
	"er_iv": 2.6, "er_open": 0.7, "er_n": 7, "er_sp": 56.0,
	"bar_iv": 2.8, "bar_sp": 70.0, "bar_gap": 58.0, "bar_dx": 17.0,
	# 겹 1 팝업 광고(2구역부터), 겹 2 선택 영역(3구역)
	"L1_iv": 5.4, "L1_first": 2.2, "L1_open": 0.75, "L1_n": 8, "L1_sp": 46.0, "L1_lag": 0.55, "L1_dx": 90.0,
	"L2_iv": 6.8, "L2_first": 4.0, "L2_t": 1.15, "L2_w": 36.0, "L2_h": 30.0, "L2_sp": 62.0,
}

# 심도 강화 (g.deep. 임시값). 강화 1: 글리치 부채 두 번에 한 번, 기체를 rw_over 만큼 지나친 탄이 멈춰 rw_stop 초 깜빡이고(온 길 쪽으로 짧은 예고선)
# 온 길로 rw_back 초 되감겨 돌아가다 흩어진다. 강화 2: 방화벽 두 겹이 양쪽에서 마주 온다 (fw_lag 둘째 벽의 늦음. 포트 폭·높이 차이는 그대로, 도중에 바뀌지 않는다)
const KD := {"rw_over": 45.0, "rw_stop": 0.75, "rw_back": 1.9, "rw_line": 70.0, "fw_lag": 0.45}

## 홀로그램 창 (cyan-window: 테두리부터 열림 0.6초 → 떠 있음 → 닫힘, 한 바퀴 2.0초). open 초에 다 열리도록 재생 속도를 맞춘다
static func _window(g, x: float, y: float, open: float, kind := "") -> void:
	g.efx("cyan-window" + kind, x, y, {"sp": 0.6 / open, "a": 0.95})

# ══ 1) 패킷 전송
## 조준 줄기: 창이 열리는 동안 창에서 기체 쪽으로 가는 길이 예고선으로 보이고, 다 열리면 그 길로 데이터 탄이 물결치며 줄지어 나온다
static func _stream(g, e, x: float, y: float, a: float) -> void:
	for i in K.st_n:
		P.later(g, e, i * K.st_gap, func(g2, _e2): g2.shoot(x, y, a + sin(i * 0.9) * K.st_wave, K.st_sp, "packet:cyan"))

## 쏟아붓기: 창 아랫변에서 데이터 탄 네 줄이 아래로 쏟아진다 (창 아래로 넓은 예고 띠가 먼저 보인다)
static func _dump(g, e, x: float, y: float) -> void:
	for r in K.dp_rows:
		P.later(g, e, r * K.dp_gap, func(g2, _e2):
			for c in K.dp_cols: g2.shoot(x + (c - (K.dp_cols - 1) / 2.0) * K.dp_dx, y + 14.0, P.DOWN, K.dp_sp, "packet:pink"))

static func phase1(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("w"): e.cd["w"] = K.w_first
	if P.tick(g, e, "w", K.w_iv):
		g.boss_attack(e)
		e.v.wk = e.v.get("wk", 0) + 1
		var dump: bool = e.v.wk % 2 == 0
		for sd in [-1.0, 1.0]:
			var x: float = clamp(g.W / 2 + sd * (62.0 + g.rng.randf() * 34.0), 34.0, g.W - 34.0)
			var y: float = (104.0 if dump else 128.0) + g.rng.randf() * 36.0
			_window(g, x, y, K.w_open)
			if dump:
				P.warn_line(g, x, y + 14.0, P.DOWN, K.w_open, 34.0, PINK)
				P.later(g, e, K.w_open, func(g2, e2): _dump(g2, e2, x, y))
			else:
				var tp = g.target_for(x, y)
				var a: float = atan2(tp.y - y, tp.x - x)
				P.warn_line(g, x, y, a, K.w_open, 3.0, COL)
				P.later(g, e, K.w_open, func(g2, e2): _stream(g2, e2, x, y, a))
	if P.tick(g, e, "r", K.r1_iv):
		e.v.ro = e.v.get("ro", 0.0) + 0.37
		P.charged_ring(g, e.x, e.y, K.r1_n, K.r1_sp, e.v.ro, "packet:cyan", K.r1_t)

# ══ 2) 글리치
## 글리치: 이름(tag)이 붙은 탄이 warn 초 뒤 사라지고, 그 순간 있을 자리에서 shift 만큼 옮긴(또는 진행 방향으로 skip 만큼 건너뛴) 곳에서
## 같은 방향·속도로 이어 간다. 지금 원래 탄이 깜빡이고, 나타날 자리에는 흐린 탄(맞지 않음)과 색 분리 표식(cyan-glitch)이 먼저 맺힌다.
## 원래 탄은 쏠 때 정한 fuse 로 그 순간 사라진다(nopop: 기본 터짐 그림 없이). 건너뛴 탄은 색이 바뀐다(kind)
## ntag 를 주면 건너뛴 탄에 그 이름을 단다 (심도 강화 1 이 뒤에 되감는다)
static func _glitch(g, tag: String, shift: Vector2, skip: float, kind: String, warn: float, ntag := "") -> void:
	g.morph(tag, {"blink": warn})
	var n := 0
	var ys := []
	for b in g.bul:
		if b.dead or b.tag != tag: continue
		var d := Vector2(cos(b.ang), sin(b.ang))
		var q: Vector2 = Vector2(b.x, b.y) + d * (b.sp * warn + skip) + shift
		if q.x < -6.0 or q.x > g.W + 6.0 or q.y < -6.0 or q.y > g.H + 6.0: continue
		P.charged(g, q.x, q.y, b.ang, b.sp / (1.0 + g.dep.bspd), kind, warn, {"no_fx": true, "tag": ntag} if ntag != "" else {"no_fx": true})
		# 이펙트: 건너뛸 자리 표식 (많으면 하나 걸러)
		if n % 2 == 0: g.efx("cyan-glitch", q.x, q.y, {"sp": 0.55 / warn})
		if n % 4 == 0: ys.append(q.y)
		n += 1
	# 이펙트: 건너뛰는 순간 그 높이의 화면 띠가 찢어진다 (보기용. 탄은 언제나 맨 위에 그려진다)
	for y in ys.slice(0, 3):
		g.efx("cyan-band", g.W / 2, y + (g.vrng.randf() - 0.5) * 16.0, {"a": 0.8})

## 글리치 부채: 데이터 탄 부채가 날아가다 깜빡이고, 표식이 뜬 옆자리(좌우 번갈아 gf_jump)로 통째로 건너뛴다. 그 순간 시안도 자리를 건너뛴다
static func _glitch_fan(g, e) -> void:
	g.boss_attack(e)
	e.v.gk = e.v.get("gk", 0) + 1
	var tag := "Cgf%d" % e.v.gk
	var sd: float = 1.0 if e.v.gk % 2 else -1.0
	P.charged_fan(g, e, P.aim(g, e), K.gf_n, K.gf_spread, K.gf_sp, "packet:cyan", 0.35, {"tag": tag, "fuse": 0.35 + K.gf_fly, "nopop": true})
	# 심도 강화 1: 한 번 걸러 되감기는 부채
	var rtag: String = "Crw%d" % e.v.gk if g.deep(e) >= 1 and e.v.gk % 2 else ""
	if rtag != "": _rewind(g, e, rtag)
	P.later(g, e, 0.35 + K.gf_fly - K.gf_warn, func(g2, e2):
		_glitch(g2, tag, Vector2(sd * K.gf_jump, 0.0), 0.0, "packet:pink", K.gf_warn, rtag)
		P.later(g2, e2, K.gf_warn, func(g3, e3):
			# 이펙트: 시안이 지지직 하며 다른 자리로 건너뛴다 (좌·가운데·우 중 지금과 다른 곳)
			var spots := [70.0, 135.0, 200.0]
			var cur: int = e3.v.get("bs", 1)
			var nx: int = (cur + 1 + g3.rng.randi() % 2) % 3
			e3.v.bs = nx
			g3.efx("cyan-glitch", e3.x, e3.y, {"sc": 2.0})
			g3.efx("cyan-band", g3.W / 2, e3.y, {"a": 0.9})
			e3.v.pos = Vector2(spots[nx], 76.0 + g3.rng.randf() * 14.0)
			e3.v.move_k = 10.0))

## 심도 강화 1 · 되감기: 이름 tag 가 붙은 탄이 기체를 지나칠 즈음 멈춰 깜빡이고, 온 길로 되돌아온다. 화면 아래로 나가기 전에 멈춘다
static func _rewind(g, e, tag: String) -> void:
	var tp = g.target_for(e.x, e.y)
	var d := Vector2(tp.x - e.x, tp.y - e.y)
	var far: float = minf(d.length() + KD.rw_over, (g.H - 14.0 - e.y) / maxf(d.normalized().y, 0.3))
	var at: float = 0.35 + maxf(far / (K.gf_sp * (1.0 + g.dep.bspd)), K.gf_fly + 0.6)
	P.later(g, e, at, func(g2, e2):
		var list := []
		for b in g2.bul:
			if not b.dead and b.tag == tag: list.append(b)
		if list.is_empty(): return
		var sp: float = list[0].sp
		g2.morph(tag, {"stop": true})
		g2.morph(tag, {"blink": KD.rw_stop})
		var i := 0
		for b in list:
			# 예고: 멈춘 탄에서 온 길 쪽으로 짧은 선, 하나 걸러 되감기 표식
			P.warn_line(g2, b.x, b.y, b.ang + PI, KD.rw_stop, 2.0, COL, KD.rw_line)
			if i % 2 == 0: g2.efx("cyan-glitch", b.x, b.y, {"sp": 0.55 / KD.rw_stop})
			i += 1
		g2.efx("cyan-band", g2.W / 2, list[list.size() / 2].y, {"a": 0.8})
		P.later(g2, e2, KD.rw_stop, func(g3, _e3): g3.morph(tag, {"dang": PI, "sp": sp, "kind": "packet:cyan"}))
		P.later(g2, e2, KD.rw_stop + KD.rw_back, func(g3, _e3):
			var gone := []
			for b in g3.bul:
				if b.dead or b.tag != tag: continue
				gone.append(b)
				if gone.size() % 2: g3.efx("cyan-glitch", b.x, b.y, {"sc": 0.7})
			g3.drop_bullets(gone)))

## 랙 고리: 데이터 탄 고리가 퍼지다 깜빡이고, 표식이 뜬 자리로 '랙'처럼 앞으로 건너뛴다. 다음 번엔 뒤로 되감긴다(번갈아)
static func _lag_ring(g, e) -> void:
	e.v.lk = e.v.get("lk", 0) + 1
	var tag := "Clr%d" % e.v.lk
	var skip: float = K.lr_skip if e.v.lk % 2 == 1 else -K.lr_skip * 0.7
	P.charged_ring(g, e.x, e.y, K.lr_n, K.lr_sp, g.rng.randf() * TAU, "packet:pink", 0.4, {"tag": tag, "fuse": 0.4 + K.lr_fly, "nopop": true})
	P.later(g, e, 0.4 + K.lr_fly - K.lr_warn, func(g2, _e2): _glitch(g2, tag, Vector2.ZERO, skip, "packet:cyan", K.lr_warn))

static func phase2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "f", K.gf_iv): _glitch_fan(g, e)
	if not e.cd.has("r"): e.cd["r"] = K.lr_first
	if P.tick(g, e, "r", K.lr_iv): _lag_ring(g, e)

# ══ 3) 방화벽
## 벽 하나: 화면 끝에 포트(틈) 자리를 비운 예고선과 포트 표시(cyan-port)가 fw_warn 초 → 레이저 벽이 그대로 가로질러 온다.
## 벽은 위아래 두 토막이라 포트(높이 2·fw_h)만 지나갈 수 있다. sd 1 이면 왼쪽 끝에서 오른쪽으로
static func _wall(g, e, sd: float, py: float, delay: float) -> void:
	P.later(g, e, delay, func(g2, e2):
		var x0: float = 3.0 if sd > 0 else g2.W - 3.0
		var segs := [[-4.0, py - K.fw_h], [py + K.fw_h, g2.H + 4.0]]
		for s in segs: P.warn_line(g2, x0, s[0], P.DOWN, K.fw_warn, K.fw_w, COL, s[1] - s[0])
		g2.efx("cyan-port", x0 + sd * 16.0, py, {"sp": 1.0 / K.fw_warn, "flip": sd < 0, "over": true})
		P.later(g2, e2, K.fw_warn, func(g3, _e3):
			# 화면 밖에서 짧게 예고(0.25초)하며 들어와 끝선에 닿는 순간 켜진다 (예고선과 같은 자리)
			var t0 := 0.25
			var life: float = (g3.W + 10.0) / K.fw_sp
			for s in segs:
				g3.beam(x0 - sd * K.fw_sp * t0, s[0], P.DOWN, {"warn": t0, "life": life, "width": K.fw_w, "color": COL, "len": s[1] - s[0], "vx": sd * K.fw_sp})))

## 방화벽: 두 겹 벽이 fw_gap 간격으로 같은 쪽에서 온다. 두 포트는 높이가 fw_step 어긋나(계단) 첫 포트를 지나 곧 옆 포트로 옮겨 탄다.
## 다음 방화벽은 반대쪽에서
static func _firewall(g, e) -> void:
	g.boss_attack(e)
	e.v.fk = e.v.get("fk", 0) + 1
	var sd: float = 1.0 if e.v.fk % 2 else -1.0
	var tp = g.target_for(e.x, e.y)
	var lo := 170.0
	var hi: float = g.H - 50.0
	var y1: float = clamp(tp.y + (g.rng.randf() - 0.5) * 60.0, lo, hi)
	var up: bool = y1 + K.fw_step > hi or (y1 - K.fw_step >= lo and g.rng.randf() < 0.5)
	var y2: float = y1 - K.fw_step if up else y1 + K.fw_step
	_wall(g, e, sd, y1, 0.0)
	if g.deep(e) >= 2: _wall(g, e, -sd, y2, KD.fw_lag)   # 심도 강화 2: 둘째 벽은 반대쪽에서 마주 온다
	else: _wall(g, e, sd, y2, K.fw_gap / K.fw_sp)

## 커서 탄: 시안 양옆에서 커서가 '딸깍'(cyan-click) 하고 맺혔다가 기체를 쫓는다 (cu_home_t 초 뒤로는 곧게)
static func _cursors(g, e) -> void:
	g.boss_attack(e)
	for sd in [-1.0, 1.0]:
		var x: float = e.x + sd * 22.0
		var y: float = e.y + 6.0
		var tp = g.target_for(x, y)
		g.efx("cyan-click", x, y, {"sp": 0.5 / K.cu_t})
		P.charged(g, x, y, atan2(tp.y - y, tp.x - x), K.cu_sp, "cursor:pink", K.cu_t,
			{"home": K.cu_home, "home_t": K.cu_t + K.cu_home_t, "target": tp.idx, "no_fx": true})

static func phase3(g, e) -> void:
	if finale(g, e): return
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 72.0)
	if not e.cd.has("w"): e.cd["w"] = K.fw_first
	if P.tick(g, e, "w", K.fw_iv): _firewall(g, e)
	if not e.cd.has("c"): e.cd["c"] = K.cu_first
	if P.tick(g, e, "c", K.cu_iv): _cursors(g, e)
	if P.tick(g, e, "r", K.r3_iv):
		e.v.ro = e.v.get("ro", 0.0) + PI / K.r3_n
		P.charged_ring(g, e.x, e.y, K.r3_n, K.r3_sp, e.v.ro, "packet:cyan", 0.4)

# ══ 바닥(체력 12% 아래) · 시스템 다운
const ERR_X := [52.0, 135.0, 218.0]
const ERR_Y := [128.0, 206.0]

## 오류 창: 3×2 바둑판 자리 중 한 색 칸들에만 오류 창이 열리고(번갈아), 다 열리면 창에서 느린 데이터 탄 고리가 퍼진다. 기체 바로 곁 칸은 건너뛴다
static func _errors(g, e) -> void:
	g.boss_attack(e)
	e.v.ep = 1 - e.v.get("ep", 0)
	var tp = g.target_for(e.x, e.y)
	var off: float = 0.0 if e.v.ep == 0 else PI / K.er_n
	for r in ERR_Y.size():
		for c in ERR_X.size():
			if (r + c) % 2 != e.v.ep: continue
			var x: float = ERR_X[c]
			var y: float = ERR_Y[r]
			if Vector2(tp.x - x, tp.y - y).length() < 56.0: continue
			_window(g, x, y, K.er_open, "-err")
			P.later(g, e, K.er_open, func(g2, _e2): P.ring_at(g2, x, y, K.er_n, K.er_sp, off, "packet:pink", {"ghost": 0.15}))

## 진행 막대: 화면 위에서 데이터 탄 한 줄이 내려온다. 줄마다 틈(bar_gap) 하나가 있고 틈은 줄마다 옆으로 굽이친다
static func _bar(g, e) -> void:
	var bx: float = e.v.get("bx", g.W / 2)
	bx = clamp(bx + (1.0 if g.rng.randf() < 0.5 else -1.0) * (40.0 + g.rng.randf() * 30.0), 40.0, g.W - 40.0)
	e.v.bx = bx
	var x := 8.0
	while x < g.W - 4.0:
		if abs(x - bx) > K.bar_gap / 2.0: g.shoot(x, -4.0, P.DOWN, K.bar_sp, "packet:cyan")
		x += K.bar_dx

static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	P.run_later(g, e)
	e.v.pos = Vector2(g.W / 2, 64.0)
	if not e.v.has("down"):
		e.v.down = true
		g.boss_attack(e)
		# 이펙트: 'SYSTEM DOWN' 경고 판이 펼쳐졌다 부서지고, 화면 여러 띠가 찢어진다. 첫 공격은 연출 뒤에
		g.efx("cyan-crash", e.x, e.y + 40.0, {"over": true, "a": 1.0})
		for i in 3: g.efx("cyan-band", g.W / 2, 120.0 + i * 110.0 + g.vrng.randf() * 30.0)
		e.cd["fe"] = 1.3
		e.cd["fb"] = 2.0
	if P.tick(g, e, "fe", K.er_iv): _errors(g, e)
	if P.tick(g, e, "fb", K.bar_iv): _bar(g, e)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 겹 1 · 팝업 광고: 기체 양옆(가로 L1_dx 떨어진 곳)에 분홍 팝업 창이 하나씩 엇박으로 열리고, 다 열리면 커서가 '닫기'를 누른 듯
## 창이 느린 데이터 탄 고리로 터진다. 두 창은 L1_lag 초 어긋나고, 다음 번엔 좌우 순서가 바뀐다
static func cyan_l1(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L1p"): e.cd["L1p"] = K.L1_first
	if not P.tick(g, e, "L1p", K.L1_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L1s = -e.v.get("L1s", 1.0)
	for k in 2:
		var sd: float = e.v.L1s * (1.0 if k == 0 else -1.0)
		var x: float = tp.x + sd * K.L1_dx
		var y: float = clamp(tp.y - 40.0 - k * 34.0, 112.0, g.H - 140.0)
		if x < 30.0 or x > g.W - 30.0:
			x = tp.x - sd * K.L1_dx
			y = clamp(y - 60.0, 104.0, g.H - 140.0)
		x = clamp(x, 30.0, g.W - 30.0)
		var off: float = k * PI / K.L1_n
		P.later(g, e, k * K.L1_lag, func(g2, e2):
			_window(g2, x, y, K.L1_open, "-pink")
			P.later(g2, e2, K.L1_open, func(g3, _e3):
				g3.efx("cyan-click", x + 22.0, y - 16.0, {"sc": 0.8})   # 이펙트: 닫기 단추를 누르는 커서
				P.ring_at(g3, x, y, K.L1_n, K.L1_sp, off, "packet:pink", {"ghost": 0.15})))

## 겹 2 · 선택 영역: 시안의 커서가 기체 둘레에 선택 상자를 끌어 그린다(분홍 예고선 L2_t 초) → 상자 테두리가 잠깐 레이저가 되고,
## 네 귀퉁이에서 커서 탄이 상자 가운데로 모여든다. 상자 안에 가만히 있되 가운데·대각선은 비켜야 한다
static func cyan_l2(g, e) -> void:
	if _lrest(e): return
	if not e.cd.has("L2b"): e.cd["L2b"] = K.L2_first
	if not P.tick(g, e, "L2b", K.L2_iv): return
	var tp = g.target_for(e.x, e.y)
	var w: float = K.L2_w
	var h: float = K.L2_h
	var cx: float = clamp(tp.x, w + 6.0, g.W - w - 6.0)
	var cy: float = clamp(tp.y, 150.0, g.H - h - 10.0)
	var o := {"warn": K.L2_t, "life": 0.3, "width": 4.0, "color": PINK}
	g.beam(cx - w, cy - h, 0.0, o.merged({"len": 2.0 * w}))
	g.beam(cx - w, cy + h, 0.0, o.merged({"len": 2.0 * w}))
	g.beam(cx - w, cy - h, P.DOWN, o.merged({"len": 2.0 * h}))
	g.beam(cx + w, cy - h, P.DOWN, o.merged({"len": 2.0 * h}))
	g.efx("cyan-click", cx - w, cy - h)   # 이펙트: 커서가 왼쪽 위 귀퉁이에서 끌기 시작
	P.later(g, e, K.L2_t + 0.3, func(g2, _e2):
		for c in [Vector2(cx - w, cy - h), Vector2(cx + w, cy - h), Vector2(cx - w, cy + h), Vector2(cx + w, cy + h)]:
			g2.shoot(c.x, c.y, atan2(cy - c.y, cx - c.x), K.L2_sp, "cursor:cyan", {"ghost": 0.35}))

var boss := {
	"id": "cyan", "name": "시안", "title": "해커 소녀", "color": COL, "music": "boss-cyan",
	# 페이즈별 체력: 같은 세계의 FA-00 과 같다 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["패킷 전송", "글리치", "방화벽"],
	"phases": [func(g, e): phase1(g, e), func(g, e): phase2(g, e), func(g, e): phase3(g, e)],
	# 구역에 따른 겹: 2구역 팝업 광고, 3구역 + 선택 영역
	"layers": [func(g, e): cyan_l1(g, e), func(g, e): cyan_l2(g, e)],
}
