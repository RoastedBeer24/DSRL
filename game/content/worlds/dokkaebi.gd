# 도깨비 달밤 장터: 보름달 아래 도깨비불이 떠다니는 밤 장터. 보스는 도깨비 상인 홍란 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const MR = preload("res://game/content/worlds/meari.gd")   # 두 번째 구역 보스 메아리 (장산범)
const BGS = preload("res://game/content/worlds/bulgasari.gd")   # 세 번째 구역 보스 불가사리

var id := "dokkaebi"
var name := "도깨비 달밤 장터의 하늘"
var final := false
var music := "world-dokkaebi"
var bg := ["120a1e", "24123a", "3a1a4a", "ffd98a"]
var enemies := {
	"a": {"spr": "dokkaebibul", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 118.0, "soul:blue")},
	"b": {"spr": "coinpouch", "hp": 52.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 38.0, e.t, "coin:gold", {"acc": 1.0, "max": 120.0})},
	"c": {"spr": "talmask", "hp": 18.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 3, 0.4, 116.0, "coin:silver"),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.3, "coin:gold")},
	# 홍란이 "나와라 뚝딱"으로 불러내는 엽전 주머니 (잡을 수 있다). 다 차면 터지고, 먼저 잡으면 터지지 않는다
	# 불가사리가 먹으려는 쇠붙이 (웨이브에는 안 나온다. 먼저 부수면 못 먹는다). 움직임은 bulgasari.gd 의 _food_step, 그림은 불가사리 그리기.
	# 시트 그림은 비어 있는 것을 쓴다. 몸에 닿아도 맞지 않는다. 세 가지는 모양만 다르다
	"bgs_coin": {"spr": "skadiwolf", "hp": 46.0, "r": 10.0, "score": 80, "nocontact": true},
	"bgs_bell": {"spr": "skadiwolf", "hp": 46.0, "r": 10.0, "score": 80, "nocontact": true},
	"bgs_pin": {"spr": "skadiwolf", "hp": 46.0, "r": 10.0, "score": 80, "nocontact": true},
	"pouch_g": {"spr": "coinpouch", "hp": 22.0, "r": 9.0, "score": 60,
		"fire": func(g, e): pouch_tick(g, e, true),
		"death": func(g, e): g.efx("efx-pop-gold", e.x, e.y, {"sc": 0.8})},
	# 그슨대가 불러내는 그림자 분신 (잡을 수 있다). 나타나 맺힌 뒤 두 번 기체를 노리고 사라진다
	"shade": {"spr": "gseundae-shade", "hp": 20.0, "r": 8.0, "score": 80,
		"fire": func(g, e): shade_tick(g, e),
		"death": func(g, e): g.efx("efx-dokkaebi-poof-dark", e.x, e.y, {"sc": 1.0})},
	"pouch_s": {"spr": "coinpouch", "hp": 16.0, "r": 9.0, "score": 60,
		"fire": func(g, e): pouch_tick(g, e, false),
		"death": func(g, e): g.efx("efx-pop-blue", e.x, e.y, {"sc": 0.8})},
}

# 나와라 뚝딱 주머니: t 초 뒤에 터진다(그동안 둘레 시계 고리가 줄어들고, 끝 blink 초는 깜빡인다). 화면에 max 개까지 (임시값)
const POUCH := {"t": 2.2, "blink": 0.6, "max": 6, "fly": 0.95}

# ── 윷놀이: 윷을 던져 나온 결과에 따라 공격이 달라진다 (도 < 개 < 걸 < 윷 < 모, 높을수록 드물고 세다)
const YUT := [
	{"name": "도", "w": 25, "color": "e8e0c8"},
	{"name": "개", "w": 30, "color": "e8e0c8"},
	{"name": "걸", "w": 24, "color": "ffd24a"},
	{"name": "윷", "w": 14, "color": "ff9a3c"},
	{"name": "모", "w": 7, "color": "ff4a4a"},
]

# 홍란 심도 강화 (g.deep. 임시값). 강화 1: 윷·모가 나오면 rest 초 뒤 한 번 더 던지고(한 차례만), fall 초 뒤 떨어진다. 그만큼 다음 차례를 late 초 늦춘다.
# 강화 2: 둔갑해 날아가던 엽전이 run 초 뒤 금빛으로 돌아와 slow 빠르기로 멈칫하고(tell 초, 노리는 쪽이 보인다) 한 번 더 둔갑한다
const HD := {"rest": 0.35, "fall": 0.75, "late": 1.6, "run": 0.4, "tell": 0.7, "slow": 26.0}

static func roll(g) -> int:
	var t: int = g.rng.randi() % 100
	for i in YUT.size():
		t -= YUT[i].w
		if t < 0: return i
	return 0

## 조준한 방향으로 한 줄 (속도를 달리해 줄이 길게 늘어진다)
static func line(g, e, a: float, n: int, kind: String) -> void:
	for i in n: g.shoot(e.x, e.y, a, 84.0 + i * 13.0, kind)

static func throw_result(g, e, r: int) -> void:
	g.boss_attack(e)
	# 이펙트: 윷가락이 떨어진 자리에서 결과 색으로 터진다 (보기용)
	g.efx("efx-pop-" + g.efx_col(YUT[r].color), e.x, e.y + 4.0, {"sc": 1.0 + r * 0.15})
	var a: float = P.aim(g, e)
	match r:
		0: line(g, e, a, 6, "coin:silver")                                   # 도: 한 줄
		1: for s in [-0.22, 0.22]: line(g, e, a + s, 5, "coin:silver")      # 개: 두 줄 (가운데가 빈다)
		2: for s in [-0.42, 0.0, 0.42]: line(g, e, a + s, 5, "coin:gold")   # 걸: 세 갈래
		3:                                                                   # 윷: 엇갈린 고리 네 겹
			for k in 4: P.ring(g, e, 14, 52.0 + k * 14.0, (k % 2) * PI / 14.0, "coin:gold")
		4:                                                                   # 모: 엽전 폭포 (빈 자리 한 곳)
			var gap: float = 30.0 + g.rng.randf() * (g.W - 60.0)
			for row in 3:
				var x: float = 6.0 + row * 7.0
				while x < g.W - 4.0:
					if abs(x - gap) > 20.0: g.shoot(x, -6.0 - row * 26.0 + 20.0, P.DOWN, 72.0, "coin:red")
					x += 21.0

## 심도 강화 1: 윷·모가 나온 차례면 한 번 더 던질 때를 적는다 (덤으로 던진 윷에서는 또 던지지 않는다)
static func yut_again(g, e) -> void:
	if e.v.yut < 3 or e.v.get("ybonus", false):
		e.v.ybonus = false
		return
	e.v.ybonus = true
	e.v.yb = e.pt + HD.rest
	e.cd["y"] = e.cd.get("y", 0.0) + HD.late
	g.efx("efx-dokkaebi-poof-gold", e.x, e.y - 6.0, {"sc": 1.3})   # 이펙트: 신이 난 홍란 (한 번 더!)

static func yut_bonus_step(g, e) -> void:
	if not e.v.has("yb") or e.pt < e.v.yb: return
	e.v.erase("yb")
	e.v.yut = roll(g)
	e.v.yt = e.pt + HD.fall
	g.efx("efx-gather-gold", 0.0, -20.0, {"follow": e.id, "sp": 0.5 / HD.fall, "sc": 1.4})
	g.efx("efx-dokkaebi-yut", 0.0, -20.0, {"follow": e.id, "a": 1.0, "sc": 1.5, "sp": 0.55 / HD.fall})

## 심도 강화 2: 한 번 둔갑한 엽전(이름 "twice")이 멈칫했다가 다시 둔갑한다
static func twice_step(g, e) -> void:
	if e.v.has("tw1") and e.pt >= e.v.tw1:
		e.v.erase("tw1")
		g.morph("twice", {"sp": HD.slow, "kind": "coin:gold"})
		g.morph("twice", {"blink": HD.tell})
	if e.v.has("tw2") and e.pt >= e.v.tw2:
		e.v.erase("tw2")
		_fx_tagged(g, "twice", "efx-dokkaebi-poof", 10)
		if _bigcoin_near(g, e): g.morph("twice", {"ang": P.DOWN, "sp": 70.0, "kind": "coin:red", "ntag": ""})
		else: g.morph("twice", {"aim": true, "sp": 104.0, "kind": "coin:red", "ntag": ""})

# ── 나와라 뚝딱: 방망이로 주머니를 던지면 자리에 떨어져 진짜 엽전 주머니(잡을 수 있는 졸개)가 된다.
# 둘레 고리가 다 줄면 터진다: 금 주머니는 느린 고리, 은 주머니는 빠른 조준탄. 터지기 전에 잡으면 아무것도 안 나온다
static func pouch(g, e, gold: bool, tx: float, ty: float) -> void:
	var n := 0
	for f in g.foes:
		if not f.dead and not f.boss and String(f.key).begins_with("pouch_"): n += 1
	if n >= POUCH.max or not g.summon_ok(): return
	var d := Vector2(tx - e.x, ty - e.y)
	# 날아가는 주머니(그림만): 흐리고 맞지 않으며, 자리에 닿으면 사라지고 그 자리에 졸개가 선다
	g.shoot(e.x, e.y, d.angle(), d.length() * 3.2, "big:gold" if gold else "big:blue",
		{"acc": -3.2, "max": 0.0, "ghost": 1.5, "fuse": POUCH.fly, "nopop": true, "on_fuse": func(g2, _b):
			g2.efx("efx-dokkaebi-poof-gold" if gold else "efx-dokkaebi-poof-blue", tx, ty, {"sc": 0.9})
			var f = g2.spawn_enemy("pouch_g" if gold else "pouch_s", tx, ty, "hold", "dokkaebi")
			f.v = {"by": ty, "life": 99.0}})

## 주머니 졸개의 매 걸음 (호스트): 시간이 다 되면 터지고 사라진다
static func pouch_tick(g, e, gold: bool) -> void:
	if e.v.get("popped", false) or e.t < POUCH.t: return
	e.v.popped = true
	e.v.life = 0.0      # 다음 걸음에 사라진다 (hold 이동)
	if gold:
		g.efx("efx-dokkaebi-poof-gold", e.x, e.y, {"sc": 1.2})   # 이펙트: 주머니가 펑 터진다
		P.ring_at(g, e.x, e.y, 12, 52.0, g.rng.randf() * TAU, "coin:gold", {"ghost": 0.1})
	else:
		g.efx("efx-dokkaebi-poof-blue", e.x, e.y, {"sc": 1.2})
		var p = g.target_for(e.x, e.y)
		var a: float = atan2(p.y - e.y, p.x - e.x)
		for k in 3: g.shoot(e.x, e.y, a + (k - 1) * 0.16, 132.0, "coin:silver", {"ghost": 0.1})

## 보기용 (양쪽): 주머니 둘레에 터지기까지 남은 시간이 줄어드는 고리, 마지막엔 깜빡인다
static func draw_fx(c, g, e) -> void:
	if e.state != "fight" or e.dead: return
	# 심도 강화 2: 멈칫한 엽전이 다시 날아갈 쪽 (짧은 빛줄기가 자라난다)
	for b in g.bul:
		if b.dead or b.tag != "twice" or b.sp > HD.slow + 1.0: continue
		var tp = g.target_for(b.x, b.y)
		var bq := Vector2(b.x, b.y)
		var k2: float = clampf(1.0 - b.blink / HD.tell, 0.0, 1.0)
		var d2: Vector2 = (Vector2(tp.x, tp.y) - bq).normalized()
		D.streak(c, bq + d2 * 6.0, bq + d2 * (10.0 + 20.0 * k2), Color("ffb04a"), 0.5 + 0.4 * k2, 1.2)
		D.ring(c, bq, 11.0 - 4.0 * k2, Color("ffd24a"), 0.3 + 0.6 * k2, 0.0, TAU, 1.0)
	for f in g.foes:
		if f.dead or f.boss or not String(f.key).begins_with("pouch_"): continue
		var gold: bool = f.key == "pouch_g"
		var col := Color("ffd24a") if gold else Color("7ac8ff")
		var k: float = clampf(1.0 - f.t / POUCH.t, 0.0, 1.0)
		var left: float = POUCH.t - f.t
		var bl: float = 1.0
		if left < POUCH.blink: bl = 0.35 + 0.65 * float(int(f.t * 14.0) % 2)
		var q := Vector2(f.x, f.y)
		D.ring(c, q, 13.0, col, 0.35 * bl)
		D.ring(c, q, 13.0, col, bl, -PI / 2.0, -PI / 2.0 + TAU * k, 2.0)
		if left < POUCH.blink: D.ring(c, q, 13.0 + (1.0 - left / POUCH.blink) * 6.0, Color.WHITE, 0.6 * bl)

## 도깨비불이 기체 둘레에 맺혔다가 한꺼번에 덮쳐 온다 (둘레에 빈틈이 한 곳)
static func wisps(g, e, n: int) -> void:
	var tp = g.target_for(e.x, e.y)
	var skip: int = g.rng.randi() % n
	for i in n:
		if i == skip: continue
		var a: float = float(i) / n * TAU
		var x: float = clamp(tp.x + cos(a) * 78.0, 6.0, g.W - 6.0)
		var y: float = clamp(tp.y + sin(a) * 78.0, 6.0, g.H - 6.0)
		if Vector2(x - tp.x, y - tp.y).length() < 55.0: continue
		# 이펙트: 도깨비불이 켜져 맺혀 있다가 덮칠 때 꺼진다 (보기용, 맺힘 1.15초에 맞춘 재생 속도)
		g.efx("efx-dokkaebi-fire", x, y + 4.0, {"sp": 0.8, "a": 0.75})
		# 맺혀 있는 동안은 흐리고 맞지 않는다 (예고)
		g.shoot(x, y, a + PI, 92.0, "soul:blue", {"halt": 0.001, "hold": 1.15, "halt_aim": true, "ghost": 0.9})

# ── 둔갑 장터: 멈춘 엽전과 떠다니는 엽전이 장단에 맞춰 둔갑한다. 둔갑 반 박자 전에 깜빡인다
static func market(g, e) -> void:
	g.boss_attack(e)
	e.v.k = e.v.get("k", 0) + 1
	# 멈춰 서는 금 엽전 고리 (멈춘 뒤 둔갑하면 기체를 노리고 날아온다)
	P.ring(g, e, 10, 70.0, e.v.k * 0.31, "coin:gold", {"halt": 0.9, "hold": 99.0, "tag": "stay"})
	# 천천히 떠다니는 은 엽전 (둔갑하면 셋으로 갈라진다)
	P.fan(g, e, P.aim(g, e), 4, 1.5, 44.0, "coin:silver", {"tag": "walk"})

# 판돈 몰빵 수치: 엽전 반지름, 탄 가로·세로 간격(겹쳐 덩어리로 보이지 않게), 낙하 빠르기, 맺힘(초), 네모 구멍 반폭, 나오는 주기(초),
# 큰 엽전이 기체 높이 ±(R + near) 안에 있을 때는 조준 둔갑을 쉰다(멈춘 엽전이 노리지 않고 곧장 떨어진다)
const BC := {"R": 58.0, "dx": 18.0, "dy": 16.0, "sp": 76.0, "hold": 1.0, "hole": 20.0, "iv": 6.5, "near": 30.0}

## 판돈 몰빵: 탄으로 만든 커다란 엽전이 내려온다. 가운데 네모 구멍으로 빠지거나 옆으로 돌아간다
static func big_coin(g, e) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var cx: float = clamp(tp.x, 70.0, g.W - 70.0)
	var cy := 44.0
	var hx: float = (g.rng.randf() - 0.5) * 30.0   # 구멍은 가운데에서 조금 비껴 난다
	var R: float = BC.R
	var y: float = cy - R
	var row := 0
	while y <= cy + R:
		var x: float = cx - R + (BC.dx * 0.5 if row % 2 else 0.0)
		while x <= cx + R:
			var dx: float = x - cx
			var dy: float = y - cy
			if dx * dx + dy * dy <= R * R and not (abs(dx - hx) < BC.hole and abs(dy) < BC.hole):
				g.shoot(x, y, P.DOWN, BC.sp, "big:gold", {"halt": 0.001, "hold": BC.hold})
			x += BC.dx
		y += BC.dy
		row += 1
	# 떨어지기 시작하는 때 (조준 둔갑을 쉴지 볼 때 쓴다. 최근 둘만)
	var bt: Array = e.v.get("bct", [])
	bt.append(e.pt + BC.hold)
	if bt.size() > 2: bt.pop_front()
	e.v.bct = bt
	# 이펙트: 엽전 테두리와 네모 구멍(빠져나갈 자리)을 금빛 붓끝이 그린다. 떨어지기 시작할 때 번쩍이고 사라진다
	g.efx("efx-dokkaebi-bigcoin", cx, cy, {"a": 0.8})
	g.efx("efx-dokkaebi-hole", cx + hx, cy, {"a": 0.9})

## 큰 엽전 하나라도 지금 기체 높이 가까이를 지나고 있는가
static func _bigcoin_near(g, e) -> bool:
	var tp = g.target_for(e.x, e.y)
	for t0 in e.v.get("bct", []):
		var cy: float = 44.0 + BC.sp * maxf(0.0, e.pt - t0)
		if absf(cy - tp.y) < BC.R + BC.near: return true
	return false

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

var boss := {
	"id": "hongran", "name": "홍란", "title": "달밤 장터의 도깨비 상인", "color": "e0483e", "music": "boss-hongran",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 30], "r": 15.0, "score": 5000,
	"phase_names": ["윷놀이", "나와라 뚝딱", "둔갑 장터"],
	"draw": func(c, g, e): draw_fx(c, g, e),
	# 구역 겹 (2구역 +1, 3구역 +2): 엽전 꿰미, 홀짝 내기
	"layers": [func(g, e): hongran_whip(g, e), func(g, e): hongran_holjjak(g, e)],
	"phases": [
		# 1) 윷을 던지고 반 박자 뒤 그 결과대로 쏜다. 사이사이 느린 은 엽전 고리
		func(g, e):
			if P.tick(g, e, "y", 2.4):
				var r: int = roll(g)
				e.v.yut = r
				e.v.yt = e.pt + 0.55
				# 이펙트: 윷가락 넷이 튀어 올라 돌다가 0.5초 뒤 떨어진다
				g.efx("efx-dokkaebi-yut", 0.0, -16.0, {"follow": e.id, "a": 1.0})
			if e.v.has("yt") and e.pt >= e.v.yt:
				e.v.erase("yt")
				throw_result(g, e, e.v.yut)
				if g.deep(e) >= 1: yut_again(g, e)
			yut_bonus_step(g, e)
			if P.tick(g, e, "r", 1.9): P.ring(g, e, 10, 48.0, e.t, "coin:silver"),
		# 2) 나와라 뚝딱: 주머니 셋(금·은 섞어)이 자리 잡고 깜빡이다 터진다 + 도깨비불이 둘러쌌다 덮친다
		func(g, e):
			if P.tick(g, e, "p", 2.6):
				g.boss_attack(e)
				var tp = g.target_for(e.x, e.y)
				var gi: int = g.rng.randi() % 3
				# 이펙트: 도깨비방망이를 내리친다 (나와라 뚝딱)
				g.efx("efx-dokkaebi-club", e.x - 8.0, e.y - 4.0, {"rot": atan2(tp.y - e.y, tp.x - e.x) - 0.6, "a": 0.95})
				for i in 3:
					var tx: float = clamp(tp.x + (i - 1) * 74.0 + (g.rng.randf() - 0.5) * 20.0, 16.0, g.W - 16.0)
					pouch(g, e, i != gi, tx, clamp(tp.y - 110.0 + g.rng.randf() * 40.0, 120.0, 300.0))
			if P.tick(g, e, "w", 4.4): wisps(g, e, 10),
		# 3) 둔갑 장터: 2.4초 장단. 1.9초에 깜빡이고 2.3초에 둔갑. 체력이 바닥나면 판돈 몰빵
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			# 바닥에서는 큰 엽전이 끼어드니 장단을 조금 늦춘다
			if P.tick(g, e, "m", 3.0 if low else 2.4):
				market(g, e)
				e.v.bk = e.pt + 1.9
				e.v.mo = e.pt + 2.3
			if e.v.has("bk") and e.pt >= e.v.bk:
				e.v.erase("bk")
				g.morph("stay", {"blink": 0.4})
				g.morph("walk", {"blink": 0.4})
			if e.v.has("mo") and e.pt >= e.v.mo:
				e.v.erase("mo")
				# 이펙트: 엽전마다 둔갑 연기
				_fx_tagged(g, "stay", "efx-dokkaebi-poof", 10)
				_fx_tagged(g, "walk", "efx-dokkaebi-poof", 4)
				# 큰 엽전이 기체 높이를 지나는 중이면 조준을 쉬고 곧장 아래로 떨어진다 (구멍을 빠지는 동안 옆에서 노리지 않게)
				if _bigcoin_near(g, e): g.morph("stay", {"ang": P.DOWN, "sp": 70.0, "kind": "coin:red", "ntag": ""})
				elif g.deep(e) >= 2:
					# 심도 강화 2: 날아가다 한 번 더 둔갑한다
					g.morph("stay", {"aim": true, "sp": 104.0, "kind": "coin:red", "ntag": "twice"})
					e.v.tw1 = e.pt + HD.run
					e.v.tw2 = e.pt + HD.run + HD.tell
				else: g.morph("stay", {"aim": true, "sp": 104.0, "kind": "coin:red", "ntag": ""})
				g.morph("walk", {"split": 3, "spread": 0.7, "sp": 70.0, "kind": "coin:red"})
			twice_step(g, e)
			if low and P.tick(g, e, "B", BC.iv): big_coin(g, e),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "도깨비 달밤 장터",
	"phase": func(g, e):
		# 떨어지는 엽전 비가 장단마다 깜빡였다가 기체를 노려 방향을 튼다
		if P.tick(g, e, "d1", 0.3):
			g.shoot(10.0 + g.rng.randf() * (g.W - 20.0), -4.0, P.DOWN, 58.0, "coin:gold", {"tag": "nm"})
		if P.tick(g, e, "d2", 2.6):
			g.morph("nm", {"blink": 0.45})
			e.v.nm = e.pt + 0.45
		if e.v.has("nm") and e.pt >= e.v.nm:
			e.v.erase("nm")
			_fx_tagged(g, "nm", "efx-dokkaebi-poof", 12)   # 이펙트: 엽전이 둔갑하며 방향을 튼다
			g.morph("nm", {"aim": true, "sp": 82.0, "kind": "coin:red", "ntag": ""}),
}

# ══ 구역에 따른 패턴 겹: 깊은 구역에서 나오면 페이즈 패턴 위에 함께 돈다 (docs/ARCHITECTURE.md '구역에 따른 패턴 겹')
# 겹은 자기 타이머·이름("L…")만 쓰고 e.v.pos 를 건드리지 않는다. 바닥 패턴(체력 12% 아래) 중에는 쉰다
const LY := {"whip": 4.6, "holjjak": 5.4, "gust": 5.0, "double": 3.8}   # 겹 주기(초, 임시값)

## 홍란 겹 1 · 엽전 꿰미: 몸 양옆으로 엽전 꿰미 두 줄이 흐리게 늘어섰다가, 안쪽으로 휘며 채찍처럼 휘감는다.
## 두 줄 사이(기체 쪽)는 처음엔 비어 있고, 꿰미가 휘어 들어오는 동안 옆으로 비키거나 줄 사이에 남는다
static func hongran_whip(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1w", LY.whip): return
	var a: float = P.aim(g, e)
	for s in [-1.0, 1.0]:
		var d: float = a + s * 0.62
		var tag: String = "L1wa" if s < 0.0 else "L1wb"
		for i in 7:
			var r: float = 18.0 + i * 11.0
			# 늘어선 채 0.75초 흐리게 맺힌다(판정 없음). 꿰미 끝으로 갈수록 빠르게 나가 줄이 길게 휜다
			g.shoot(e.x + cos(d) * r, e.y + sin(d) * r, d, 58.0 + i * 10.0, "coin:gold" if i % 2 == 0 else "coin:silver",
				{"halt": 0.001, "hold": 0.75, "ghost": 0.75, "tag": tag})
		# 이펙트: 꿰미를 잡아채는 손끝에서 금빛 (보기용)
		g.efx("efx-gather-gold", e.x + cos(d) * 50.0, e.y + sin(d) * 50.0, {"sp": 0.67})
	P.later(g, e, 0.75, func(g2, _e2):
		g2.morph("L1wa", {"av": 0.62, "ntag": ""})
		g2.morph("L1wb", {"av": -0.62, "ntag": ""}))

## 홍란 겹 2 · 홀짝 내기: 화면을 여섯 칸으로 나눠 홀수 칸이나 짝수 칸 중 한쪽(g.rng)에 금빛 예고 띠가 깜빡이고,
## 1초 뒤 그 칸마다 엽전 한 줄이 쏟아진다. 줄 사이 90px 이 비어 있다
static func hongran_holjjak(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L2h", LY.holjjak): return
	var odd: int = 1 if g.rng.randf() < 0.5 else 0
	var cw: float = g.W / 6.0
	for c in 6:
		if c % 2 != odd: continue
		var x: float = cw * (c + 0.5)
		P.warn_line(g, x, -10.0, P.DOWN, 1.0, 12.0, "ffd24a", 520.0)
		# 이펙트: 칸 꼭대기에서 엽전 주머니가 열린다 (보기용)
		g.efx("efx-dokkaebi-poof-gold", x, 10.0)
		for j in 6:
			P.later(g, e, 1.0 + j * 0.11, func(g2, _e2): g2.shoot(x, -6.0, P.DOWN, 150.0, "coin:red"))

## 그슨새 겹 · 돌개바람: 기체에서 먼 쪽 벽에서 가로 바람길(예고 띠)이 깜빡인 뒤, 물결치며 가로지르는 깃털 다발
static func gseusae_gust(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1g", LY.gust): return
	var tp = g.target_for(e.x, e.y)
	var left: bool = tp.x > g.W / 2.0
	var x: float = -8.0 if left else g.W + 8.0
	var a: float = 0.0 if left else PI
	var y: float = clamp(tp.y - 16.0 + g.rng.randf() * 32.0, 150.0, g.H - 20.0)
	P.warn_line(g, x, y, a, 1.0, 22.0, "a88aff", g.W + 20.0)
	g.efx("efx-dokkaebi-feathers", 12.0 if left else g.W - 12.0, y, {"rot": a})   # 이펙트: 벽에서 깃털이 일어난다
	P.later(g, e, 1.0, func(g2, _e2):
		for j in 7: g2.shoot(x, y - 9.0 + j * 3.0, a, 150.0 - j * 9.0, "rice:violet", {"wa": 0.22, "wf": 7.0 + j * 0.4}))

# 그림자 분신 (임시값): 쏘는 때(나타난 뒤 초), 머무는 시간, 화면에 최대 몇
const SHADE := {"fire": [1.0, 2.6], "life": 3.4, "max": 2}

## 그림자 분신의 매 걸음 (호스트): 정한 때마다 기체를 노려 다섯 갈래, 다 머물면 연기로 사라진다
static func shade_tick(g, e) -> void:
	var n: int = e.v.get("shot", 0)
	if n < SHADE.fire.size() and e.t >= SHADE.fire[n]:
		e.v.shot = n + 1
		var p = g.target_for(e.x, e.y)
		var aa: float = atan2(p.y - e.y, p.x - e.x)
		g.efx("efx-pop-dark", e.x, e.y, {"sc": 0.8})
		for k in 5: g.shoot(e.x, e.y, aa + (k - 2) * 0.2, 96.0, "void:violet")
	if e.t >= SHADE.life - 0.05 and not e.v.get("gone", false):
		e.v.gone = true
		g.efx("efx-dokkaebi-poof-dark", e.x, e.y, {"sc": 1.1})

## 그슨대 겹 · 그림자 분신: 기체와 좌우가 뒤바뀐 자리에 그림자가 고이고, 그 자리에서 그슨대의 그림자 분신(잡을 수 있는 졸개)이 솟는다.
## 분신은 1초 뒤와 2.6초 뒤 기체를 노려 다섯 갈래를 쏘고 사라진다. 먼저 잡으면 더 쏘지 않는다
static func gseundae_double(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1d", LY.double): return
	var tp = g.target_for(e.x, e.y)
	var x: float = g.W - tp.x
	var y: float = tp.y
	# 거울 자리가 기체와 너무 가까우면(가운데) 위로 비켜 선다
	if abs(x - tp.x) < 70.0: y = tp.y - 90.0
	x = clamp(x, 14.0, g.W - 14.0)
	y = clamp(y, 120.0, 300.0)   # 졸개는 화면 아래쪽(H×0.68 아래)에서는 쏘지 않는다
	var n := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "shade": n += 1
	if n >= SHADE.max or not g.summon_ok(): return
	g.efx("efx-dokkaebi-shade", x, y + 6.0, {"under": true, "a": 0.95})   # 이펙트: 그림자가 고인다
	g.efx("efx-dokkaebi-poof-dark", x, y, {"sc": 1.1})
	var f2 = g.spawn_enemy("shade", x, y, "hold", "dokkaebi")
	f2.v = {"by": y, "life": SHADE.life}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 그슨새: 밤바람을 타는 검은 새. 깃털이 맺혔다가 날아간다
static func gseusae_1(g, e) -> void:
	P.run_later(g, e)
	# 검은 깃 바람: 조준한 부채꼴 깃털이 몸 앞에 맺혔다가 날아간다
	if P.tick(g, e, "f", 2.0):
		g.boss_attack(e)
		# 이펙트: 날갯짓에 검은 깃털이 흩날린다 (기본 모임 빛 대신)
		g.efx("efx-dokkaebi-feathers", e.x, e.y, {"rot": P.aim(g, e)})
		P.charged_fan(g, e, P.aim(g, e), 7, 0.9, 112.0, "rice:violet", 0.55, {"no_fx": true})
	if P.tick(g, e, "r", 1.5): P.ring(g, e, 10, 52.0, e.t * 0.7, "soul:blue")

static func gseusae_2(g, e) -> void:
	P.run_later(g, e)
	# 밤바람 소용돌이: 반대로 도는 두 줄기 + 위에서 표식이 맺힌 자리로 내리꽂는 깃털
	if P.tick(g, e, "s", 0.16):
		e.v.a = e.v.get("a", 0.0) + 0.33
		g.shoot(e.x, e.y, e.v.a, 70.0, "rice:violet")
		g.shoot(e.x, e.y, -e.v.a + PI, 70.0, "rice:blue")
	if P.tick(g, e, "d", 2.6):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		for k in 3:
			var x: float = clamp(tp.x + (k - 1) * 46.0 + (g.rng.randf() - 0.5) * 16.0, 14.0, g.W - 14.0)
			P.warn_line(g, x, -10.0, P.DOWN, 0.8, 10.0, "a88aff")
			P.later(g, e, 0.8, func(g2, _e2):
				g2.efx("efx-dokkaebi-feathers", x, 6.0, {"rot": P.DOWN})   # 이펙트: 깃털이 내리꽂힌다
				for j in 4: g2.shoot(x, -6.0 - j * 10.0, P.DOWN, 190.0, "rice:violet"))

# 그슨대: 볼 때마다 자라는 그림자. 지나온 자리에서 가시가 늦게 솟는다
static func gseundae_1(g, e) -> void:
	P.run_later(g, e)
	_trail(g, e)
	if P.tick(g, e, "t", GS1.iv): _creep(g, e)
	if P.tick(g, e, "f", 1.6):
		g.boss_attack(e)
		P.fan(g, e, P.aim(g, e), 3, 0.5, 96.0, "orb:violet")

static func gseundae_2(g, e) -> void:
	P.run_later(g, e)
	_trail(g, e)
	# 그림자 거인: 커다란 그림자 덩어리 둘이 양옆으로 벌어져 내려오다 멈춰 맺힌 뒤 갈라진다 + 가시가 더 자주
	if P.tick(g, e, "t", 1.0): _thorn(g, e, 6)
	if P.tick(g, e, "b", 2.8):
		g.boss_attack(e)
		for sx in [-1.0, 1.0]:
			var to := Vector2(clampf(e.x + sx * 68.0, 28.0, g.W - 28.0), e.y + 105.0)   # 터질 자리 (화면 안)
			g.shoot(e.x + sx * 30.0, e.y, (to - Vector2(e.x + sx * 30.0, e.y)).angle(), 70.0, "voidbig:violet", {"fuse": 1.6, "tag": "giant", "on_fuse": func(g2, b):
				g2.efx("efx-dokkaebi-poof-dark", b.x, b.y, {"sc": 1.5})   # 이펙트: 그림자 덩어리가 연기로 갈라진다
				P.ring_at(g2, b.x, b.y, 10, 60.0, g2.rng.randf() * TAU, "void:violet", {"ghost": 0.15})})

## 그슨새가 직접 그리는 것 (양쪽): 밤바람 소용돌이 페이즈에 몸 둘레를 엇갈려 도는 바람 자락 (탄줄과 같은 빠르기·방향)
static func gseusae_draw(c, g, e) -> void:
	if e.state != "fight" or e.dead or e.phase != 1: return
	var tm: float = e.pt if g.auth else e.st
	var w: float = 0.33 / 0.16      # 탄줄이 도는 빠르기 (gseusae_2 의 s 주기)
	var q := Vector2(e.x, e.y)
	for i in 3:
		var r: float = 18.0 + i * 9.0
		var a1: float = w * tm + i * TAU / 3.0
		var a2: float = -w * tm + PI + i * TAU / 3.0
		D.ring(c, q, r, Color("a88aff"), 0.55 - i * 0.12, a1, a1 + 1.4, 1.2)
		D.ring(c, q, r + 4.0, Color("7ab0ff"), 0.5 - i * 0.12, a2 - 1.4, a2, 1.2)

## 그슨대가 직접 그리는 것 (양쪽): 그림자 거인 덩어리("giant")마다 꿈틀대는 그림자 팔과 보랏빛 테 (어두운 바탕에서도 보이게)
static func gseundae_draw(c, g, _e) -> void:
	for b in g.bul:
		if b.dead or b.tag != "giant": continue
		var q := Vector2(b.x, b.y)
		var grow: float = clampf(b.t / 1.6, 0.0, 1.0)
		for i in 7:
			var a: float = i * TAU / 7.0 + sin(b.t * 3.0 + i) * 0.3
			var ln: float = 10.0 + 8.0 * grow + sin(b.t * 7.0 + i * 1.7) * 3.0
			var pts := PackedVector2Array()
			for j in 5:
				var d: float = 6.0 + ln * j / 4.0
				var wob: float = sin(b.t * 9.0 + j * 1.3 + i) * 2.0 * j / 4.0
				pts.append(q + Vector2(cos(a), sin(a)) * d + Vector2(-sin(a), cos(a)) * wob)
			c.draw_polyline(pts, Color(0.12, 0.06, 0.2, 0.75), 3.0, true)
			c.draw_polyline(pts, Color(0.6, 0.45, 0.95, 0.55), 1.0, true)
		# 터지기 직전(0.4초)에는 테가 부풀며 깜빡인다
		var left: float = 1.6 - b.t
		var bl: float = 1.0 if left > 0.4 else 0.4 + 0.6 * float(int(b.t * 14.0) % 2)
		D.ring(c, q, 11.0 + grow * 3.0, Color("9a8ad8"), 0.8 * bl)
	# 그림자 분신: 쏘기 0.6초 전부터 둘레의 고리가 좁혀 들어온다 (예고)
	for f in g.foes:
		if f.dead or f.boss or f.key != "shade": continue
		for ft in SHADE.fire:
			var lead: float = ft - f.t
			if lead > 0.0 and lead < 0.6:
				D.ring(c, Vector2(f.x, f.y), 6.0 + lead * 30.0, Color("b08aff"), 1.0 - lead)

## 플레이어가 지나온 자리를 적어 둔다 (0.25초마다, 최근 8곳)
static func _trail(g, e) -> void:
	if not P.tick(g, e, "tr", 0.25): return
	var tp = g.target_for(e.x, e.y)
	var tr: Array = e.v.get("tr", [])
	tr.append(Vector2(tp.x, tp.y))
	if tr.size() > 8: tr.pop_front()
	e.v.tr = tr

# 그림자 추적(1페이즈) 수치 (임시값): 주기, 자취 점 수(오래된 쪽부터), 점 사이 간격(초), 맺힘(초), 점마다 가시 수·빠르기·남는 시간
const GS1 := {"iv": 3.0, "pts": 6, "step": 0.1, "warn": 0.6, "n": 3, "sp": 42.0, "life": 2.4}

## 그림자 추적: 지난 2초의 자취에서 오래된 여섯 자리를 차례로(step) 그림자가 고여 맺혔다가(warn) 가시가 사방으로 느리게 솟는다.
## 그림자가 기체를 뒤따라 기어오는 모양이 된다
static func _creep(g, e) -> void:
	var tr: Array = e.v.get("tr", [])
	if tr.is_empty(): return
	g.boss_attack(e)
	var pts: Array = tr.slice(0, GS1.pts)
	for i in pts.size():
		var p: Vector2 = pts[i]
		var off: float = g.rng.randf() * TAU
		P.later(g, e, i * GS1.step, func(g2, _e2):
			# 이펙트: 그림자 웅덩이가 번졌다가 가시가 솟는다 (기본 모임·터짐 대신)
			g2.efx("efx-dokkaebi-shade", p.x, p.y + 6.0, {"under": true, "a": 0.9, "sc": 0.8})
			P.mark(g2, p.x, p.y, GS1.warn, "void:violet", func(g3, x, y):
				P.ring_at(g3, x, y, GS1.n, GS1.sp, off, "void:violet", {"ghost": 0.15, "fuse": GS1.life}), false))

## 2초 전에 지나간 자리에 그림자 가시: 표식이 맺힌 뒤 위로 솟는 탄
static func _thorn(g, e, n: int) -> void:
	var tr: Array = e.v.get("tr", [])
	if tr.is_empty(): return
	var p: Vector2 = tr[0]
	# 이펙트: 그림자 웅덩이가 번졌다가 가시가 솟는다 (기본 모임·터짐 대신)
	g.efx("efx-dokkaebi-shade", p.x, p.y + 6.0, {"under": true, "a": 0.95})
	P.mark(g, p.x, p.y, 0.9, "void:violet", func(g2, x, y):
		for i in n: g2.shoot(x, y, -P.DOWN + (float(i) / (n - 1) - 0.5) * 1.6, 74.0, "void:violet", {"ghost": 0.15}), false)

# 구역 보스는 홍란·메아리·불가사리 중 하나 (구역마다 무작위)
var more_bosses := [MR.new().boss, BGS.new().boss]

var midbosses := [
	{"id": "gseusae", "name": "그슨새", "title": "주젱이를 쓴 그림자", "color": "8a7ad8",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["검은 깃 바람", "밤바람 소용돌이"],
		"layers": [func(g, e): gseusae_gust(g, e)],
		"phases": [func(g, e): gseusae_1(g, e), func(g, e): gseusae_2(g, e)],
		"draw": func(c, g, e): gseusae_draw(c, g, e)},
	{"id": "gseundae", "name": "그슨대", "title": "자라나는 그림자", "color": "6a6a9a", "rim": "9a8ad8",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["뒤따르는 가시", "그림자 거인"],
		"layers": [func(g, e): gseundae_double(g, e)],
		"phases": [func(g, e): gseundae_1(g, e), func(g, e): gseundae_2(g, e)],
		"draw": func(c, g, e): gseundae_draw(c, g, e)},
]
