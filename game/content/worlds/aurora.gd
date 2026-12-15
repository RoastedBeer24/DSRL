# 오로라 빙하 성채: 오로라가 흐르는 얼음 성채의 하늘. 보스는 빙하 기사 시그리 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "aurora"
var name := "오로라 빙하 성채의 하늘"
var final := false
var music := "world-aurora"
var bg := ["06121e", "0c2236", "14344e", "9af0d0"]
var enemies := {
	"a": {"spr": "icesprite", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 120.0, "shard:cyan")},
	"b": {"spr": "snowwolf", "hp": 54.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 38.0, e.t, "crystal:cyan", {"acc": 1.0, "max": 118.0})},
	"c": {"spr": "frostcrow", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.7): P.fan(g, e, P.aim(g, e), 4, 0.6, 112.0, "rice:cyan"),
		"death": func(g, e): P.ring(g, e, 6, 70.0, 0.2, "shard:cyan")},
}

const COL := "7fd0f0"

# ── 창 돌격: 기체 위로 옮겨 와 멈추고, 아래로 세로 예고선 → 창 광선. 광선이 지나간 자리에서 얼음 조각이 양옆으로 퍼진다
static func lance_aim(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	e.v.pos = Vector2(clamp(tp.x, 24.0, g.W - 24.0), 70.0)

static func lance(g, e, warn: float) -> void:
	g.boss_attack(e)
	e.v.lock = e.pt + warn + 0.35       # 창을 내지르는 동안은 움직이지 않는다
	e.v.pos = Vector2(e.x, e.y)
	g.beam(e.x, e.y + 8.0, P.DOWN, {"warn": warn, "life": 0.35, "width": 12.0, "color": COL})
	e.v.lx = e.x
	e.v.ly = e.y
	# 조각은 광선이 다 사라진 뒤에 맺힌다
	e.v.sh = e.pt + warn + 0.45
	e.v.lf = e.pt + warn      # 이펙트: 창을 내지르는 순간

## 이펙트: 창을 내지르는 순간 얼음 창날 섬광 (보기용, 두 페이즈가 매 걸음 부른다)
static func lance_fx(g, e) -> void:
	if e.v.has("lf") and e.pt >= e.v.lf:
		e.v.erase("lf")
		g.efx("efx-aurora-lance", e.v.lx, e.v.ly + 8.0, {"rot": P.DOWN, "a": 0.95})

## 이펙트: 이름(tag)이 붙은 탄 자리마다 이펙트 (보기용). 많으면 n 개까지만 고르게 (g.vrng)
static func _fx_tagged(g, tag: String, fx_name: String, n: int, o := {}) -> void:
	var bs := []
	for b in g.bul:
		if not b.dead and b.tag == tag: bs.append(b)
	var skip: float = float(bs.size()) / n if bs.size() > n else 1.0
	var i: float = g.vrng.randf() * skip
	while int(i) < bs.size():
		g.efx(fx_name, bs[int(i)].x, bs[int(i)].y, o)
		i += skip

## 창이 지나간 줄에서 양옆으로 퍼지는 얼음 조각 (위아래로 엇갈려 틈이 생긴다)
static func lance_shards(g, e) -> void:
	var y: float = e.v.ly + 26.0
	var k := 0
	while y < g.H - 6.0:
		var sx: float = 1.0 if k % 2 == 0 else -1.0
		g.shoot(e.v.lx, y, 0.0 if sx > 0 else PI, 46.0, "shard:cyan", {"ghost": 0.35, "acc": 0.8, "max": 110.0})
		g.shoot(e.v.lx, y + 12.0, PI if sx > 0 else 0.0, 46.0, "shard:cyan", {"ghost": 0.35, "acc": 0.8, "max": 110.0})
		g.efx("efx-aurora-shatter", e.v.lx, y + 6.0, {"a": 0.8})   # 이펙트: 창이 지나간 얼음이 깨져 조각이 튄다
		y += 30.0
		k += 1

# ── 서리 결계: 수정이 화면에 격자로 맺힌다. 잠시 뒤 한꺼번에 깨져 날아가던 방향의 옆으로 조각이 퍼진다
static func lattice(g, e, x0: float, y0: float, cols: int, rows: int, dx: float, dy: float, tag: String) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	for r in rows:
		for c in cols:
			var x: float = x0 + c * dx + (dx * 0.5 if r % 2 else 0.0)
			var y: float = y0 + r * dy
			if x < 6.0 or x > g.W - 6.0 or y > g.H - 10.0: continue
			# 기체 바로 곁에는 맺히지 않는다 (나타나자마자 맞는 일이 없게)
			if Vector2(x - tp.x, y - tp.y).length() < 24.0: continue
			# 맺히는 동안(ghost)은 흐리고 맞지 않는다. 그 뒤에 굳는다
			g.shoot(x, y, P.DOWN, 0.0, "crystal:cyan", {"tag": tag, "ghost": 0.7})

## 서리 결계의 한 알. 맺히는 동안(ghost)은 흐리고, 기체 바로 곁·화면 밖에는 만들지 않는다
static func _cr(g, tp, x: float, y: float, tag: String) -> void:
	if x < 6.0 or x > g.W - 6.0 or y < 96.0 or y > g.H - 40.0: return
	if Vector2(x - tp.x, y - tp.y).length() < 28.0: return
	g.shoot(x, y, P.DOWN, 0.0, "crystal:cyan", {"tag": tag, "ghost": 0.7})

## 서리 결계의 모양 다섯 가지. 모양마다 지나갈 수 있는 틈이 반드시 있다 (틈 폭 약 56px). 무작위는 g.rng 만 쓴다
static func frost(g, e, shape: int, tag: String) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var W: float = g.W
	match shape:
		0:  # 가로 줄: 줄마다 빈 칸 하나, 빈 칸은 줄마다 옆으로 옮겨 간다
			var gx: float = 50.0 + g.rng.randf() * (W - 100.0)
			var y: float = 118.0 + g.rng.randf() * 24.0
			for r in 4:
				var x := 8.0
				while x < W - 4.0:
					if abs(x - gx) > 28.0: _cr(g, tp, x, y, tag)
					x += 22.0
				gx = clamp(gx + (1.0 if g.rng.randf() < 0.5 else -1.0) * (36.0 + g.rng.randf() * 30.0), 40.0, W - 40.0)
				y += 54.0
		1:  # 세로 기둥: 기둥마다 빈 높이가 달라서 좌우로 가로지르며 빠져나간다
			var gy: float = 170.0 + g.rng.randf() * 160.0
			var x0: float = 30.0 + g.rng.randf() * 14.0
			for c in 5:
				var x: float = x0 + c * 50.0
				var y := 104.0
				while y < g.H - 44.0:
					if abs(y - gy) > 30.0: _cr(g, tp, x, y, tag)
					y += 24.0
				gy = clamp(gy + (1.0 if g.rng.randf() < 0.5 else -1.0) * (50.0 + g.rng.randf() * 40.0), 160.0, 360.0)
		2:  # 사선 띠: 기울어진 띠 셋, 띠마다 틈 하나
			var sgn: float = 1.0 if g.rng.randf() < 0.5 else -1.0
			for b in 3:
				var gap: float = 40.0 + g.rng.randf() * (W - 140.0)
				var oy: float = 112.0 + b * 84.0
				var t := 0.0
				while t <= W:
					if t < gap or t > gap + 62.0:
						_cr(g, tp, t if sgn > 0.0 else W - t, oy + t * 0.42, tag)
					t += 22.0
		3:  # 고리: 기체 쪽을 둘러싸고 마주 보는 틈 둘
			var cx: float = clamp(tp.x, 76.0, W - 76.0)
			var cy: float = clamp(tp.y - 60.0, 190.0, 300.0)
			var ga: float = g.rng.randf() * TAU
			for i in 18:
				var a: float = TAU * i / 18.0
				if abs(angle_difference(a, ga)) < 0.55 or abs(angle_difference(a, ga + PI)) < 0.55: continue
				_cr(g, tp, cx + cos(a) * 64.0, cy + sin(a) * 64.0, tag)
		_:  # 엇갈린 격자: 자리와 크기가 매번 다르다
			var dx: float = 36.0 + g.rng.randf() * 6.0
			var dy: float = 52.0 + g.rng.randf() * 6.0
			var x0: float = 10.0 + g.rng.randf() * 30.0
			var y0: float = 118.0 + g.rng.randf() * 30.0
			for r in 5:
				for c in 7:
					_cr(g, tp, x0 + c * dx + (dx * 0.5 if r % 2 else 0.0), y0 + r * dy, tag)

static func shatter(g, tag: String) -> void:
	_fx_tagged(g, tag, "efx-aurora-shatter", 18)   # 이펙트: 수정이 깨진다
	g.morph(tag, {"split": 2, "spread": PI, "kind": "shard:cyan", "sp": 50.0})

# ── 오로라 띠: 화면 위에서 한 줄씩 내려오는 빛의 띠. 띠마다 빈 자리가 있고, 그 자리가 물결처럼 옮겨 다닌다
static func band(g, e, gap_x: float, gap_w: float, kind: String) -> void:
	var x := 6.0
	while x < g.W - 4.0:
		if abs(x - gap_x) > gap_w / 2.0: g.shoot(x, -4.0, P.DOWN, 66.0, kind)
		x += 15.0

var boss := {
	"id": "sigri", "name": "시그리", "title": "빙하 성채의 기사", "color": COL, "music": "boss-sigri",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 28], "r": 15.0, "score": 5000,
	"phase_names": ["빙창", "서리 결계", "오로라"],
	# 구역 겹 (2구역 +1, 3구역 +2): 발할라의 화살비, 빙하 붕괴
	"layers": [func(g, e): sigri_volley(g, e), func(g, e): sigri_calve(g, e)],
	"ice": [1],      # 이 페이즈에서는 바닥이 얼어 미끄러진다 (cfg ICE)
	"phases": [
		# 1) 기체 위로 와서 창 돌격 (예고선 → 광선 → 양옆 조각) + 얼음 화살 부채
		func(g, e):
			if not e.v.has("lock") or e.pt >= e.v.lock:
				e.v.erase("lock")
				lance_aim(g, e)
			if P.tick(g, e, "l", 2.6): lance(g, e, 1.0)
			lance_fx(g, e)
			if e.v.has("sh") and e.pt >= e.v.sh:
				e.v.erase("sh")
				lance_shards(g, e)
			if P.tick(g, e, "f", 1.8): P.fan(g, e, P.aim(g, e), 5, 0.55, 112.0, "rice:cyan"),
		# 2) 서리 결계 (얼음 바닥): 매번 다른 모양(가로 줄·기둥·사선·고리·격자)이 맺히고 깜빡인 뒤 깨진다. 미끄러지는 기체로 멈춘 수정 사이를 빠져나간다
		func(g, e):
			e.v.pos = Vector2(g.W / 2, 70.0)
			if P.tick(g, e, "g", 4.2):
				# 직전과 다른 모양을 무작위로 고른다
				var sh: int = g.rng.randi_range(0, 3)
				if sh >= e.v.get("shape", -1): sh += 1
				e.v.shape = sh
				frost(g, e, sh, "lat")
				_fx_tagged(g, "lat", "efx-aurora-frost", 18)   # 이펙트: 수정 자리에 서리꽃이 자란다
				e.v.bk = e.pt + 2.2
				e.v.br = e.pt + 2.7
			if e.v.has("bk") and e.pt >= e.v.bk:
				e.v.erase("bk")
				g.morph("lat", {"blink": 0.5})
			if e.v.has("br") and e.pt >= e.v.br:
				e.v.erase("br")
				shatter(g, "lat")
			if P.tick(g, e, "f", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.3, 96.0, "rice:cyan"),
		# 3) 오로라: 빈 자리가 굽이치는 빛의 띠 + 가끔 창 돌격. 체력이 바닥나면 도는 십자 광선
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			if low:
				e.v.pos = Vector2(g.W / 2, 110.0)
				if P.tick(g, e, "x", 1.9):
					g.boss_attack(e)
					e.v.r = e.v.get("r", 0.2) + 0.38
					for i in 4: g.beam(e.x, e.y, e.v.r + i * PI / 2, {"warn": 0.9, "life": 0.5, "width": 10.0, "color": COL})
				if P.tick(g, e, "s", 1.0): P.ring(g, e, 16, 58.0, e.t, "shard:cyan")
				return
			if not e.v.has("lock") or e.pt >= e.v.lock:
				e.v.erase("lock")
				lance_aim(g, e)
			if P.tick(g, e, "b", 1.0):
				e.v.k = e.v.get("k", 0) + 1
				band(g, e, g.W / 2 + sin(e.pt * 0.55) * 92.0, 46.0, "orb:green" if e.v.k % 2 else "orb:cyan")
				# 이펙트: 화면 위쪽에 오로라 커튼이 일렁인다 (띠마다 겹쳐 끊기지 않게)
				g.efx("efx-aurora-veil", g.W / 2, 0.0, {"under": true, "a": 0.7})
			if P.tick(g, e, "l", 3.8): lance(g, e, 1.1)
			lance_fx(g, e)
			if e.v.has("sh") and e.pt >= e.v.sh: e.v.erase("sh"),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "오로라 빙하 성채",
	"phase": func(g, e):
		# 기체 둘레에 작은 서리 결계가 맺혔다가 깨진다
		if P.tick(g, e, "d1", 3.6):
			var tp = g.target_for(e.x, e.y)
			lattice(g, e, clamp(tp.x, 70.0, g.W - 70.0) - 60.0, clamp(tp.y - 90.0, 130.0, 260.0), 4, 4, 40.0, 46.0, "nlat")
			_fx_tagged(g, "nlat", "efx-aurora-frost", 16)   # 이펙트: 서리꽃
			e.v.nb = e.pt + 2.0
			e.v.ns = e.pt + 2.5
		if e.v.has("nb") and e.pt >= e.v.nb:
			e.v.erase("nb")
			g.morph("nlat", {"blink": 0.5})
		if e.v.has("ns") and e.pt >= e.v.ns:
			e.v.erase("ns")
			shatter(g, "nlat"),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 설인 소녀: 굴러갈 길(예고선)을 따라 눈덩이가 굴러와 부서진다. 느린 눈보라
static func yeti_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 2.2): _snowball(g, e, P.aim(g, e))
	if P.tick(g, e, "z", 0.35): _flake(g, e)

static func yeti_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 2.8): _snowball(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.5)
	if P.tick(g, e, "z", 0.45): _flake(g, e)
	# 고드름: 위쪽에 맺힌 고드름이 떨어진다
	if P.tick(g, e, "i", 1.6):
		var tp = g.target_for(e.x, e.y)
		for k in 4:
			var x: float = clamp(tp.x + (k - 1.5) * 34.0 + (g.rng.randf() - 0.5) * 10.0, 10.0, g.W - 10.0)
			P.charged(g, x, 20.0 + g.rng.randf() * 20.0, P.DOWN, 40.0, "crystal:cyan", 0.9, {"acc": 2.0, "max": 220.0})

## 눈덩이: 굴러갈 띠 → 큰 눈덩이가 굴러와 정해진 자리에서 부서진다
static func _snowball(g, e, a: float) -> void:
	g.boss_attack(e)
	var ex: float = e.x
	var ey: float = e.y
	P.warn_line(g, ex, ey, a, 0.7, 16.0, "d8f0ff", 260.0)
	P.later(g, e, 0.7, func(g2, _e2):
		g2.shoot(ex, ey, a, 130.0, "big:cyan", {"fuse": 1.9, "on_fuse": func(g3, b):
			g3.efx("efx-aurora-snow", b.x, b.y, {"sc": 1.5})   # 이펙트: 눈덩이가 부서진다
			P.ring_at(g3, b.x, b.y, 10, 58.0, g3.rng.randf() * TAU, "shard:white")}))

## 눈송이: 위에서 천천히 흩날린다
static func _flake(g, e) -> void:
	g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN, 34.0 + g.rng.randf() * 14.0, "shard:white", {"wa": 0.4, "wf": 1.5 + g.rng.randf()})

# 빙하 고래 수인: 물보라(맺힘) 뒤 물결, 표식 자리에서 물기둥
static func whale_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "w", 1.8):
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		for i in 11: P.charged(g, e.x, e.y, a + (float(i) / 10.0 - 0.5) * 1.6, 70.0 + sin(i * 0.9) * 14.0, "bubble:cyan", 0.5)
	if P.tick(g, e, "c", 2.6): _column(g, e)

static func whale_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "c", 2.2): _column(g, e)
	# 양쪽 파도: 양옆에서 틈을 둔 물방울 기둥이 안쪽으로 밀려온다
	if P.tick(g, e, "s", 2.6):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var gy: float = clamp(tp.y + (g.rng.randf() - 0.5) * 80.0, 180.0, g.H - 40.0)
		for sx in [-1.0, 1.0]:
			var x: float = -6.0 if sx < 0 else g.W + 6.0
			for j in 12:
				var y: float = 140.0 + j * 28.0
				if abs(y - gy) < 30.0: continue
				P.charged(g, x - sx * 8.0, y, 0.0 if sx < 0 else PI, 46.0, "bubble:cyan", 0.6)

## 물기둥: 기체 아래쪽에서 솟는 세로 광선 (예고 띠가 표식)
static func _column(g, e) -> void:
	var tp = g.target_for(e.x, e.y)
	for dx in [0.0, 70.0 if g.rng.randf() < 0.5 else -70.0]:
		var x: float = clamp(tp.x + dx, 10.0, g.W - 10.0)
		g.beam(x, g.H + 6.0, -P.DOWN, {"warn": 0.9, "life": 0.4, "width": 14.0, "color": "5aa0e0", "len": 360.0})
		# 이펙트: 물기둥이 솟는 순간 바닥에서 물보라
		P.later(g, e, 0.9, func(g2, _e2): g2.efx("efx-aurora-splash", x, g2.H - 16.0, {"sc": 1.3}))

# ══ 구역에 따른 패턴 겹: 깊은 구역에서 나오면 페이즈 패턴 위에 함께 돈다 (docs/ARCHITECTURE.md '구역에 따른 패턴 겹')
# 겹은 자기 타이머·이름("L…")만 쓰고 e.v.pos 를 건드리지 않는다. 바닥 패턴(체력 12% 아래) 중에는 쉰다
const LY := {"volley": 4.2, "calve": 5.8, "avalanche": 5.2, "whirl": 6.2}   # 겹 주기(초, 임시값)

## 시그리 겹 1 · 발할라의 화살비: 비스듬한 화살 길 네 줄(가는 예고선)이 깜빡인 뒤 그 길을 따라 얼음 화살이 셋씩 내리꽂힌다.
## 줄은 기체 높이에서 58px 간격이고 기울기는 매번 좌우가 바뀐다. 줄 사이에 서 있거나 화살이 지나간 뒤 건넌다
static func sigri_volley(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1v", LY.volley): return
	e.v.L1s = -e.v.get("L1s", 1.0)
	var a: float = P.DOWN - e.v.L1s * 0.36
	var tp = g.target_for(e.x, e.y)
	var jit: float = (g.rng.randf() - 0.5) * 30.0
	for k in 4:
		# 기체 높이에서 이 줄이 지나는 x → 화면 위(y=-6)에서의 출발점
		var px: float = tp.x + (k - 1.5) * 58.0 + jit
		var xs: float = px - cos(a) / sin(a) * (tp.y + 6.0)
		var ys := -6.0
		# 화면 옆으로 벗어난 출발점은 줄을 따라 화면 가장자리까지 당긴다
		if xs < -10.0 or xs > g.W + 10.0:
			var t: float = ((-10.0 if xs < 0.0 else g.W + 10.0) - xs) / cos(a)
			if t < 0.0: continue
			xs += cos(a) * t
			ys += sin(a) * t
		P.warn_line(g, xs, ys, a, 0.9, 5.0, "d8f0ff", 640.0)
		for j in 3:
			P.later(g, e, 0.9 + j * 0.08, func(g2, _e2): g2.shoot(xs, ys, a, 215.0, "rice:cyan"))
	# 이펙트: 위쪽에 오로라 빛이 일렁이며 화살이 시위를 떠난다 (보기용)
	g.efx("efx-layer-sigri-volley", g.W / 2.0, 4.0, {"flip": e.v.L1s > 0.0})

## 시그리 겹 2 · 빙하 붕괴: 떨어질 길(위에서 깨질 높이까지 예고 띠) → 커다란 얼음덩이가 떨어져 그 높이에서 깨지며 양옆으로 조각
static func sigri_calve(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L2c", LY.calve): return
	var tp = g.target_for(e.x, e.y)
	var first: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	for k in 2:
		var sx: float = first * (1.0 if k == 0 else -1.0)
		var x: float = clamp(tp.x + sx * (42.0 + g.rng.randf() * 30.0), 14.0, g.W - 14.0)
		var ty: float = clamp(tp.y - 50.0 - g.rng.randf() * 40.0, 150.0, g.H - 60.0)
		var wt: float = 1.0 + k * 0.5
		P.warn_line(g, x, -10.0, P.DOWN, wt, 18.0, "d8f0ff", ty + 10.0)
		g.efx("efx-aurora-frost", x, 14.0, {"sc": 1.2})   # 이펙트: 얼음덩이가 떨어져 나올 자리에 서리
		P.later(g, e, wt, func(g2, _e2):
			g2.shoot(x, -8.0, P.DOWN, (ty + 8.0) / 1.15, "big:cyan", {"fuse": 1.15, "on_fuse": func(g3, b):
				g3.efx("efx-aurora-shatter", b.x, b.y, {"sc": 1.4})   # 이펙트: 얼음덩이가 깨진다
				for j in 3:
					for side in [0.0, PI]:
						g3.shoot(b.x, b.y - 8.0 + j * 8.0, side + (j - 1) * 0.12, 52.0 + j * 10.0, "shard:cyan", {"acc": 0.6, "max": 120.0})}))

## 설인 소녀 겹 · 눈사태: 화면 위가 우르르 흔들리고(가로 예고 띠·눈보라) 큰 눈덩이 한 줄이 내려온다. 기체 가까이에 틈 하나
static func yeti_avalanche(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1a", LY.avalanche): return
	var tp = g.target_for(e.x, e.y)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 90.0, 36.0, g.W - 36.0)
	P.warn_line(g, -4.0, 6.0, 0.0, 0.9, 12.0, "d8f0ff", g.W + 8.0)
	for k in 4: g.efx("efx-aurora-snow", 30.0 + k * 70.0, 6.0, {"sc": 1.1})   # 이펙트: 위에서 눈더미가 무너진다
	g.efx("efx-gather-white", gx, 10.0, {"sp": 0.55})   # 이펙트: 틈 자리가 하얗게 빛난다
	P.later(g, e, 0.9, func(g2, _e2):
		var x := 10.0
		while x < g2.W - 4.0:
			if abs(x - gx) > 30.0: g2.shoot(x, -8.0, P.DOWN, 66.0, "big:cyan", {"wa": 0.05, "wf": 3.0})
			x += 23.0)

## 빙하 고래 수인 겹 · 소용돌이: 기체를 둘러싼 물방울 고리가 흐리게 맺혔다가 돌기 시작해, 점점 풀리며 바깥으로 흩어진다.
## 고리 안은 안전하다 (물방울은 원의 접선으로 나가 안으로 들어오지 않는다)
static func whale_whirl(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1p", LY.whirl): return
	var tp = g.target_for(e.x, e.y)
	var c := Vector2(clamp(tp.x, 40.0, g.W - 40.0), clamp(tp.y, 150.0, g.H - 40.0))
	var R := 76.0
	var sp := 66.0
	var off: float = g.rng.randf() * TAU
	var dir: float = 1.0 if g.rng.randf() < 0.5 else -1.0
	g.efx("efx-layer-whale-whirl", c.x, c.y, {"under": true, "flip": dir < 0.0})   # 이펙트: 물살이 원을 그리며 돈다
	for i in 14:
		var th: float = off + float(i) / 14.0 * TAU
		g.shoot(c.x + cos(th) * R, c.y + sin(th) * R, th + dir * PI / 2.0, sp, "bubble:cyan", {"av": dir * sp / R, "ghost": 0.9})

var midbosses := [
	{"id": "yeti", "name": "설인 소녀", "title": "눈보라 속의 설인", "color": "d8f0ff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["눈덩이", "고드름"],
		"layers": [func(g, e): yeti_avalanche(g, e)],
		"phases": [func(g, e): yeti_1(g, e), func(g, e): yeti_2(g, e)]},
	{"id": "whale", "name": "빙하 고래 수인", "title": "얼음 바다의 고래", "color": "5aa0e0",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["물보라", "양쪽 파도"],
		"layers": [func(g, e): whale_whirl(g, e)],
		"phases": [func(g, e): whale_1(g, e), func(g, e): whale_2(g, e)]},
]
