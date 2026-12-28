# 하이판타지 세계 (임시)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")

var id := "fantasy"
var name := "마법 왕국의 하늘"
var final := false
var music := "world-fantasy"
var bg := ["0e1830", "182848", "203860", "ffe9a0"]
var enemies := {
	"a": {"spr": "imp", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.7 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 128.0, "orb:blue")},
	"b": {"spr": "tome", "hp": 48.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 1.9): P.ring(g, e, 8 + 2 * g.zone, 34.0, e.t, "orb:gold", {"acc": 1.1, "max": 150.0})},
	"c": {"spr": "crystal", "hp": 20.0, "r": 7.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8):
				e.v.a = e.v.get("a", 0.0) + 0.4
				P.ring(g, e, 4, 84.0, e.v.a, "rice:blue"),
		"death": func(g, e): P.ring(g, e, 6, 78.0, 0.3, "orb:blue")},
}

# 물약병: 던져서 잠시 뒤 별 고리로 터진다
static func potion(g, e, n: int) -> void:
	var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.5
	g.shoot(e.x, e.y, a, 120.0, "potion:green", {"fuse": 0.85 + g.rng.randf() * 0.3, "on_fuse": func(g2, b):
		# 이펙트: 병이 깨져 물약이 튀고, 별빛 폭죽이 터진다
		g2.efx("efx-fantasy-potion-pop", b.x, b.y)
		g2.efx("efx-fantasy-star-burst-pink", b.x, b.y, {"sc": 0.8, "a": 0.75})
		P.ring_at(g2, b.x, b.y, n, 82.0, g2.rng.randf() * TAU, "star:pink")})

## 바닥(체력 12% 아래) · 대소동 피날레: 가운데에서 두 갈래 별 나선 + 물약병
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 92.0)
	e.v.move_k = 1.5
	if P.tick(g, e, "fs", 0.14):
		e.v.fa = e.v.get("fa", 0.0) + 0.37
		g.shoot(e.x, e.y, e.v.fa, 84.0, "star:gold")
		g.shoot(e.x, e.y, -e.v.fa + PI, 84.0, "star:pink")
	if P.tick(g, e, "fp", 1.7):
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 1.15})   # 이펙트: 대소동의 마법진
		potion(g, e, 8)
	return true

# ══ 구역에 따른 패턴 겹 (깊은 구역에서 페이즈 패턴 위에 덧붙는다. 타이머 이름은 "L…", 수치는 임시값)
## 노엘 겹: 1 별자리 긋기(2구역부터) · 2 반짝이 변신 주문(3구역)
#   별자리: 탄이 계속 쏟아지는 2·3페이즈에서는 드물게(cs_iv2) 긋고 별마다 한 발만 바깥으로 남긴다(1페이즈는 cs_burst 발).
#   긋는 동안(cs_busy)은 물약을 던지지 않고, 발자국·빗자루 별똥도 드문드문 흘린다(cs_slow 배 간격)
const NL := {
	"cs_iv": 4.6, "cs_iv2": 6.5, "cs_busy": 1.4, "cs_slow": 1.4, "cs_first": 1.8, "cs_n": 5, "cs_r": 84.0, "cs_t": 1.3, "cs_step": 0.16, "cs_burst": 3, "cs_sp": 58.0,
	"tf_iv": 5.6, "tf_first": 3.4, "tf_n": 7, "tf_sp": 30.0, "tf_t": 1.4, "tf_blink": 0.5, "tf_sp2": 34.0, "tf_acc": 1.4, "tf_max": 128.0,
}

static func _lrest(e) -> bool:
	return e.hp / e.mx < 0.12

## 별자리를 긋는 중인가 (다른 공격이 비켜 준다)
static func _drawing(e) -> bool:
	return e.pt < e.v.get("cs_end", -1.0)

## 겹 1 · 별자리 긋기: 기체 둘레에 별 다섯이 차례로 반짝이며 맺히고, 별과 별을 잇는 선(예고)이 그어진다.
## 선이 모두 이어지면 한꺼번에 빛줄기가 되고, 별은 작은 푸른 별로 흩어진다(금빛·분홍 별과 헷갈리지 않게 푸른색). 별자리는 열린 선이라 빠져나갈 길이 있다
static func noel_l1(g, e) -> void:
	if _lrest(e): return
	P.run_later(g, e)
	if not e.cd.has("L1_cs"): e.cd["L1_cs"] = NL.cs_first
	if not P.tick(g, e, "L1_cs", NL.cs_iv if e.phase == 0 else NL.cs_iv2): return
	e.v.cs_end = e.pt + NL.cs_busy
	var burst: int = NL.cs_burst if e.phase == 0 else 1
	var tp = g.target_for(e.x, e.y)
	var a0: float = g.rng.randf() * TAU
	var c := Vector2(tp.x, tp.y) + Vector2.from_angle(g.rng.randf() * TAU) * 30.0
	var pts: Array = []
	for i in NL.cs_n:
		var a: float = a0 + i * TAU / NL.cs_n * 1.6 + (g.rng.randf() - 0.5) * 0.4   # 별 사이를 건너뛰며 이어 W 꼴이 되게
		var q: Vector2 = c + Vector2.from_angle(a) * NL.cs_r * (0.8 + g.rng.randf() * 0.35)
		q.x = clamp(q.x, 12.0, g.W - 12.0)
		q.y = clamp(q.y, 130.0, g.H - 18.0)
		pts.append(q)
	var t: float = NL.cs_t
	g.efx("efx-fantasy-magic-circle-blue", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 0.8, "a": 0.7})   # 이펙트: 별자리를 긋는 마법진
	for i in pts.size():
		var q: Vector2 = pts[i]
		var t0: float = i * NL.cs_step
		# 별이 맺힌다 (흐림) → 빛줄기와 함께 흩어진다
		P.later(g, e, t0, func(g2, _e2):
			g2.efx("efx-layer-noel-twinkle", q.x, q.y, {"sp": 1.0 / (t - t0)})
			P.mark(g2, q.x, q.y, t - t0, "star:blue", func(g3, x, y):
				g3.efx("efx-fantasy-star-burst-blue", x, y, {"sc": 0.7, "a": 0.85})
				P.ring_at(g3, x, y, burst, NL.cs_sp, (Vector2(x, y) - c).angle(), "star:blue", {"ghost": 0.12}), false))
		if i + 1 < pts.size():
			var b: Vector2 = pts[i + 1]
			P.later(g, e, t0, func(g2, _e2):
				g2.beam(q.x, q.y, atan2(b.y - q.y, b.x - q.x), {"warn": t - t0, "life": 0.22, "width": 5.0, "color": "a8d0ff", "len": q.distance_to(b)}))

## 겹 2 · 반짝이 변신 주문: 기체 위쪽에 보랏빛 반짝이가 가로 한 줄로 내려앉는다(흐림 → 느리게 내려옴).
## 반짝이가 깜빡이면 하나하나 분홍 별로 변해 그 자리에서 기체를 노리고 점점 빨라진다. 거리가 달라 차례로 도착하니 옆으로 비키면 된다
static func noel_l2(g, e) -> void:
	if _lrest(e): return
	P.run_later(g, e)
	if not e.cd.has("L2_tf"): e.cd["L2_tf"] = NL.tf_first
	if _drawing(e): return   # 별자리가 그어지는 동안은 주문을 미룬다
	if not P.tick(g, e, "L2_tf", NL.tf_iv): return
	var tp = g.target_for(e.x, e.y)
	e.v.L2k = e.v.get("L2k", 0) + 1
	var tag: String = "L2noel%d" % e.v.L2k
	var y: float = clamp(tp.y - 150.0, 120.0, g.H - 220.0)
	var n: int = NL.tf_n
	var step: float = (g.W - 24.0) / n
	var off: float = g.rng.randf() * step
	g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true, "sc": 0.8, "a": 0.7})   # 이펙트: 주문을 거는 마법진
	for i in n:
		var x: float = 12.0 + off + i * step
		g.efx("efx-layer-noel-twinkle-violet", x, y, {"sc": 0.8, "sp": 1.15 / 0.6})
		g.shoot(x, y, P.DOWN, NL.tf_sp, "orb:violet", {"ghost": 0.6, "tag": tag})
	var t: float = NL.tf_t
	P.later(g, e, t - NL.tf_blink, func(g2, _e2): g2.morph(tag, {"blink": NL.tf_blink}))
	P.later(g, e, t, func(g2, _e2):
		for b in g2.bul:
			if not b.dead and b.tag == tag: g2.efx("efx-fantasy-star-burst-pink", b.x, b.y, {"sc": 0.55, "a": 0.8})
		g2.morph(tag, {"kind": "star:pink", "aim": true, "sp": NL.tf_sp2, "acc": NL.tf_acc, "max": NL.tf_max}))

# ══ 노엘 연출 (보기용. 시각은 호스트 e.pt, 게스트 e.st)
## 2페이즈 그림자 고양이: 산책 높이, 좌우 폭, 빠르기, 발자국이 찍혀 있는 시간(흐림)
const NC := {"y": 50.0, "half": 112.0, "w": 1.6, "stamp": 0.45}

# 심도 강화 (g.deep. 임시값). 강화 1: 고양이 둘이 좌우로 엇갈려 걸으며 번갈아 발자국을 찍는다 (발자국 수는 그대로. y2 둘째 고양이가 더 낮게 걷는 높이).
# 강화 2: 빗자루가 흘리는 별 가운데 하나 걸러 하나는(tr_n) 지나간 길에 흐리게 남았다가(tr_t 초) 위아래로 흩어진다. 위로 튄 별은 하늘 끝에서 튕겨 늦게 내려온다
const KD := {"y2": 15.0, "tr_n": 2, "tr_t": 1.0, "tr_sp": 84.0}

static func cat_pos(g, tm: float) -> Vector2:
	return Vector2(g.W / 2 + sin(tm * NC.w) * NC.half, NC.y + absf(sin(tm * 6.0)) * -2.0)

## 둘째 고양이 (강화 1): 첫째와 좌우 반대 자리를 걷는다
static func cat_pos2(g, tm: float) -> Vector2:
	var q := cat_pos(g, tm)
	return Vector2(g.W - q.x, q.y + KD.y2)

## 그림자 고양이 (코드로 그린다): 보랏빛 실루엣이 가는 쪽을 보고 꼬리를 흔들며 걷는다. 눈은 금빛
static func noel_draw(c: CanvasItem, g, e) -> void:
	if e.phase != 1 or e.state != "fight": return
	var tm: float = e.pt if g.auth else e.st
	var k: float = clampf(tm / 0.6, 0.0, 1.0)
	var dir: float = 1.0 if cos(tm * NC.w) >= 0.0 else -1.0
	if g.deep(e) >= 1: _cat(c, cat_pos2(g, tm) + D.off, -dir, tm + 0.11, k, Color(0.4, 0.1, 0.28, 0.9 * k), Color(1.0, 0.55, 0.8, 0.8 * k))
	_cat(c, cat_pos(g, tm) + D.off, dir, tm, k, Color(0.24, 0.12, 0.38, 0.9 * k), Color(0.75, 0.55, 1.0, 0.8 * k))

static func _cat(c: CanvasItem, q: Vector2, dir: float, tm: float, k: float, body: Color, rim: Color) -> void:
	var step: float = sin(tm * 14.0)
	# 꼬리
	var tail := PackedVector2Array()
	for i in 6:
		var u: float = i / 5.0
		tail.append(q + Vector2(-dir * (6.0 + u * 7.0), -2.0 - u * 6.0 + sin(tm * 5.0 + u * 2.0) * 2.0 * u))
	c.draw_polyline(tail, rim, 3.0, true)
	c.draw_polyline(tail, body, 1.6, true)
	# 다리 (걷기)
	for lx in [-4.0, 4.0]:
		var sw: float = step * (1.0 if lx > 0 else -1.0) * 1.5
		c.draw_line(q + Vector2(lx, 2.0), q + Vector2(lx + sw, 6.0), body, 1.6)
	# 몸통·머리·귀
	var h: Vector2 = q + Vector2(dir * 8.0, -5.0)
	# 귀 (머리 뒤에 먼저: 테두리 → 속)
	for pass_ in 2:
		for ex in [-2.6, 2.6]:
			var b0: Vector2 = h + Vector2(ex, -1.5)
			var g0 := 1.0 if pass_ == 0 else 0.0
			c.draw_colored_polygon(PackedVector2Array([b0 + Vector2(-2.4 - g0, 0.5), b0 + Vector2(2.4 + g0, 0.5), b0 + Vector2(ex * 0.25, -5.0 - g0)]), rim if pass_ == 0 else body)
	for pass_ in 2:
		var col: Color = rim if pass_ == 0 else body
		var gr: float = 0.8 if pass_ == 0 else 0.0
		c.draw_circle(q + Vector2(-3.0, 0.0), 4.6 + gr, col)
		c.draw_circle(q + Vector2(3.0, -0.5), 4.6 + gr, col)
		c.draw_circle(h, 4.0 + gr, col)
	# 금빛 눈 (빛 번짐)
	D.dot(c, Rect2(h.x - D.off.x + dir * 1.5 - 0.5, h.y - D.off.y - 0.5, 1, 1), Color("ffe46a"), 0.8 * k)

var boss := {
	"id": "noel", "name": "노엘", "title": "장난꾸러기 고양이 마녀", "color": "8a9aff", "music": "boss-noel",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["별사탕 폭죽", "발자국 산책", "빗자루 대소동"],
	"phases": [
		# 1) 색이 번갈아 바뀌는 별 고리 + 벽에 튕기는 별
		func(g, e):
			if P.tick(g, e, "r", 1.0):
				g.boss_attack(e)
				e.v.s = not e.v.get("s", false)
				P.ring(g, e, 14, 42.0, 0.0 if e.v.s else TAU / 28.0, "star:gold" if e.v.s else "star:blue", {"acc": 0.9, "max": 126.0})
				# 이펙트: 고리 색에 맞춘 별빛 폭죽, 두 번에 한 번 발밑 마법진
				g.efx("efx-fantasy-star-burst" if e.v.s else "efx-fantasy-star-burst-blue", e.x, e.y)
				if e.v.s: g.efx("efx-fantasy-magic-circle", 0.0, 0.0, {"follow": e.id, "under": true})
			if P.tick(g, e, "b", 2.3): P.fan(g, e, P.aim(g, e), 3, 0.7, 134.0, "star:pink", {"bounce": 1}),
		# 2) 발자국 산책: 노엘의 그림자 고양이가 화면 위를 좌우로 산책하며 발자국을 찍고(흐리게 찍혔다가), 발자국이 줄지어 떨어진다 + 물약병
		func(g, e):
			if P.tick(g, e, "p", 0.2 * (NL.cs_slow if _drawing(e) else 1.0)):
				e.v.n = e.v.get("n", 0) + 1
				var q: Vector2 = cat_pos(g, e.pt)
				var x: float = q.x + (7.0 if e.v.n % 2 else -7.0)
				var paw := "paw:violet"
				if g.deep(e) >= 1:   # 심도 강화 1: 두 고양이가 한 걸음씩 번갈아 찍는다
					if e.v.n % 2:
						q = cat_pos2(g, e.pt)
						paw = "paw:pink"
					x = q.x + (7.0 if int(e.v.n / 2) % 2 else -7.0)
				g.shoot(x, q.y + 6.0, P.DOWN, 92.0, paw, {"halt": 0.001, "hold": NC.stamp, "ghost": NC.stamp})
				if e.v.n % 4 == 0: g.efx("efx-layer-noel-twinkle-violet", x, q.y + 6.0, {"sc": 0.5, "a": 0.7})
			if not _drawing(e) and P.tick(g, e, "t", 2.4):
				g.boss_attack(e)
				g.efx("efx-fantasy-magic-circle", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 물약을 부르는 마법진
				potion(g, e, 12),
		# 3) 빗자루를 타고 좌우로 내달리며 별을 흘리고, 물약병을 던진다
		func(g, e):
			if finale(g, e): return
			e.v.side = e.v.get("side", 1.0)
			e.v.pos = Vector2(g.W / 2 + e.v.side * 100.0, 70.0 + sin(e.pt * 3.0) * 10.0)
			e.v.move_k = 2.6
			if abs(e.x - e.v.pos.x) < 14.0 and P.tick(g, e, "turn", 0.5):
				e.v.side = -e.v.side
				g.boss_attack(e)
				g.efx("efx-fantasy-star-burst", e.x, e.y, {"sc": 1.2})   # 이펙트: 빗자루를 홱 틀며 별가루가 튄다
				if not _drawing(e): potion(g, e, 10)
			# 빗자루 별똥 꼬리: 무작위 분사 대신 좌우로 번갈아 기우는 정해진 각도 (0.14초마다. 읽을 수 있게)
			if P.tick(g, e, "s", 0.14 * (NL.cs_slow if _drawing(e) else 1.0)):
				e.v.sn = e.v.get("sn", 0) + 1
				var sd: float = 1.0 if e.v.sn % 2 == 0 else -1.0
				var stay: bool = g.deep(e) >= 2 and e.v.sn % int(KD.tr_n) == 0
				if g.deep(e) >= 2: sd = 1.0 if int(e.v.sn / KD.tr_n) % 2 == 0 else -1.0   # 남는 별이 한쪽 기울기를 다 가져가지 않게
				if stay:
					# 심도 강화 2: 이 별은 지나간 길에 남았다가 위나 아래로 흩어진다 (번갈아)
					e.v.tr = e.v.get("tr", 0) + 1
					g.efx("efx-layer-noel-twinkle", e.x, e.y + 8.0, {"sc": 0.6, "sp": 1.0 / KD.tr_t})
					g.shoot(e.x, e.y + 8.0, P.DOWN if e.v.tr % 2 else -P.DOWN, KD.tr_sp, "star:blue",
						{"halt": 0.001, "hold": KD.tr_t, "ghost": KD.tr_t, "bounce": 1})
				else: g.shoot(e.x, e.y + 8.0, P.DOWN + sd * (0.12 + 0.2 * absf(sin(e.pt * 2.2))), 80.0 + 30.0 * float(e.v.sn % 3) / 2.0, "star:gold")
			if P.tick(g, e, "r", 2.6):
				P.ring(g, e, 12, 70.0, e.t, "paw:pink")
				g.efx("efx-fantasy-star-burst-pink", e.x, e.y),
	],
	# 구역에 따른 겹: 2구역 별자리 긋기, 3구역 + 반짝이 변신 주문
	"layers": [func(g, e): noel_l1(g, e), func(g, e): noel_l2(g, e)],
	# 보기용: 2페이즈 그림자 고양이
	"draw": func(c, g, e): noel_draw(c, g, e),
}

# 이 세계의 다른 구역 보스: 거울의 마녀 미라벨 (정의는 mirabel.gd). 구역마다 노엘과 둘 중 하나
var more_bosses := [preload("res://game/content/worlds/mirabel.gd").new().boss]

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "마법 왕국",
	"phase": func(g, e):
		# 뒤집힌 별사탕: 빙글빙글 돌며 퍼지는 별 + 던진 물약이 공허 고리로 터진다
		if P.tick(g, e, "d1", 0.95):
			g.boss_attack(e)
			e.v.ds = -e.v.get("ds", 1.0)
			P.ring(g, e, 16, 46.0, e.t, "star:pink" if e.v.ds > 0 else "star:blue", {"acc": 0.8, "max": 118.0, "av": 0.5 * e.v.ds})
			g.efx("efx-fantasy-star-burst-pink" if e.v.ds > 0 else "efx-fantasy-star-burst-blue", e.x, e.y)   # 이펙트: 별빛 폭죽
		if P.tick(g, e, "d2", 1.5):
			var a: float = P.aim(g, e) + (g.rng.randf() - 0.5) * 0.5
			g.shoot(e.x, e.y, a, 120.0, "potion:green", {"fuse": 0.9, "on_fuse": func(g2, b):
				g2.efx("efx-fantasy-potion-pop-void", b.x, b.y)   # 이펙트: 공허로 물든 물약이 깨진다
				P.ring_at(g2, b.x, b.y, 12, 72.0, g2.rng.randf() * TAU, "void:violet")}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 룬 검기사: 기체 둘레에 룬이 새겨졌다가 십자로 터진다
static func runeknight_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "g", 2.3):
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-blue", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 검기사 발밑 마법진
		var tp = g.target_for(e.x, e.y)
		for k in 3:
			var a: float = g.rng.randf() * TAU
			var x: float = clamp(tp.x + cos(a) * 54.0, 14.0, g.W - 14.0)
			var y: float = clamp(tp.y + sin(a) * 54.0, 120.0, g.H - 14.0)
			# 이펙트: 룬이 한 획씩 새겨지고(efx-fantasy-rune-mark), 터질 때 대각선 빛 칼날(efx-fantasy-rune-cross)
			g.efx("efx-fantasy-rune-mark", x, y)
			P.mark(g, x, y, 1.0, "glyph:blue", func(g2, mx, my):
				g2.efx("efx-fantasy-rune-cross", mx, my)
				P.ring_at(g2, mx, my, 4, 70.0, PI / 4.0, "glyph:blue", {"ghost": 0.15}), false)
	# 검격: 조준한 호
	if P.tick(g, e, "s", 1.5): _slash(g, e, 7, 1.1, 100.0)

# 룬 감옥 수치 (임시값): 주기, 고리 반지름, 맺힘(초), 조이는 빠르기, 틈의 반각(라디안), 틈 앞으로 비어 있어야 하는 거리
const RK := {"iv": 4.2, "r": 78.0, "warn": 0.9, "sp": 42.0, "gap": 0.65, "room": 112.0}

## arrive 초 뒤에 기체에 닿을 공격이, 감옥이 조여 드는 동안(맺힘이 끝난 뒤 ~ 다 조일 때)에 겹치는가. 지금 감옥과 다음 감옥을 본다
static func _caged(e, arrive: float) -> bool:
	var at: float = e.pt + arrive
	for t0 in [e.v.get("cage", -99.0), e.pt + e.cd.get("p", RK.iv)]:
		if at > t0 + RK.warn - 0.1 and at < t0 + RK.warn + RK.r / RK.sp + 0.25: return true
	return false

## 감옥의 틈 방향: 틈으로 나간 자리가 화면 안쪽인 쪽에서 고른다
static func _cage_gap(g, tp) -> float:
	for k in 16:
		var a: float = g.rng.randf() * TAU
		var q: Vector2 = Vector2(tp.x, tp.y) + Vector2.from_angle(a) * RK.room
		if q.x > 16.0 and q.x < g.W - 16.0 and q.y > 170.0 and q.y < g.H - 20.0: return a
	return (Vector2(g.W / 2.0, g.H * 0.62) - Vector2(tp.x, tp.y)).angle()

static func runeknight_2(g, e) -> void:
	P.run_later(g, e)
	# 룬 감옥: 기체를 둘러싼 룬 고리가 맺힌 뒤 안쪽으로 천천히 조여 온다 (화면 안쪽으로 한쪽이 비어 있다)
	if P.tick(g, e, "p", RK.iv):
		e.v.cage = e.pt
		g.boss_attack(e)
		g.efx("efx-fantasy-magic-circle-violet", 0.0, 0.0, {"follow": e.id, "under": true})   # 이펙트: 감옥을 여는 마법진
		var tp = g.target_for(e.x, e.y)
		var gap: float = _cage_gap(g, tp)
		for i in 16:
			var a: float = float(i) / 16.0 * TAU
			if abs(angle_difference(a, gap)) < RK.gap: continue
			var x: float = tp.x + cos(a) * RK.r
			var y: float = tp.y + sin(a) * RK.r
			P.charged(g, x, y, a + PI, RK.sp, "glyph:violet", RK.warn, {"no_fx": true})
			g.efx("efx-fantasy-rune-mark", x, y, {"sc": 0.7, "sp": 1.0 / RK.warn, "col": "e0c8ff"})   # 이펙트: 고리의 룬마다 새겨진다
	# 검격: 감옥이 조여 드는 동안에는 닿지 않게 때를 비켜 낸다
	var me = g.target_for(e.x, e.y)
	if not _caged(e, Vector2(me.x - e.x, me.y - e.y).length() / 110.0) and P.tick(g, e, "s", 1.7): _slash(g, e, 5, 0.8, 110.0)

## 검격: 조준한 호 + 그 방향으로 초승달 검기 이펙트
static func _slash(g, e, n: int, spread: float, sp: float) -> void:
	var a: float = P.aim(g, e)
	P.fan(g, e, a, n, spread, sp, "rice:blue")
	g.efx("efx-fantasy-slash", e.x, e.y, {"rot": a})

# 별창 기사: 예고선을 따라 창을 찌르고, 별이 쏟아진다
static func starlancer_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "l", 2.8):   # 찌르기 간격 2.2 → 2.8 (사용자: 찌르기가 잦아 과함. 임시값)
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		var ex: float = e.x
		var ey: float = e.y
		g.beam(ex, ey, a, {"warn": 0.85, "life": 0.22, "width": 10.0, "color": "ffd86a", "len": 600.0})
		g.efx("efx-fantasy-magic-circle-gold", 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.2})   # 이펙트: 창에 별빛을 모으는 마법진
		_lance_stars(g, e, ex, ey, a)
	if P.tick(g, e, "r", 1.4): P.ring(g, e, 10, 60.0, e.t, "star:blue")

## 찌르기 뒤 별 흩어짐: 창이 지나간 줄(찌른 자리에서 가장자리 쪽)에 별이 흐리게 맺혀(ghost) 천천히 흩어진다
static func _lance_stars(g, e, ex: float, ey: float, a: float, n := 6) -> void:
	P.later(g, e, 0.9, func(g2, _e2):
		for i in n:
			var d: float = 80.0 + i * 225.0 / (n - 1)
			g2.efx("efx-fantasy-star-burst", ex + cos(a) * d, ey + sin(a) * d, {"sc": 0.75, "a": 0.8})   # 이펙트: 창이 지나간 자리의 별빛
			P.ring_at(g2, ex + cos(a) * d, ey + sin(a) * d, 3, 40.0, i * 0.7, "star:gold", {"ghost": 0.45}))

static func starlancer_2(g, e) -> void:
	P.run_later(g, e)
	# 유성 돌격: 자리를 옮기며 찌르기 + 위에서 표식이 깜빡인 줄로 별똥별
	if P.tick(g, e, "mv", 3.0): e.v.pos = Vector2(40.0 + g.rng.randf() * (g.W - 80.0), 70.0 + g.rng.randf() * 30.0)
	if P.tick(g, e, "l", 2.6):   # 찌르기 간격 1.8 → 2.6 (임시값)
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		g.beam(e.x, e.y, a, {"warn": 0.85, "life": 0.22, "width": 10.0, "color": "ffd86a", "len": 600.0})
		g.efx("efx-fantasy-magic-circle-gold", 0.0, 0.0, {"follow": e.id, "under": true, "sp": 1.2})
		_lance_stars(g, e, e.x, e.y, a, 4)   # 1페이즈처럼 찌른 줄에 별이 흩어진다 (찌르기가 잦아 네 자리만)
	if P.tick(g, e, "m", 1.3):
		var x: float = 14.0 + g.rng.randf() * (g.W - 28.0)
		P.warn_line(g, x, -10.0, P.DOWN + 0.15, 0.7, 8.0, "ffe8a0")
		P.later(g, e, 0.7, func(g2, _e2):
			g2.efx("efx-fantasy-star-burst", x + 1.0, 6.0, {"sc": 0.9})   # 이펙트: 별똥별이 하늘 끝에서 반짝이며 쏟아진다
			for j in 5: g2.shoot(x, -6.0 - j * 9.0, P.DOWN + 0.15, 170.0, "star:gold"))
	if P.tick(g, e, "r", 1.6): P.ring(g, e, 10, 58.0, e.t, "star:blue")

# ── 중간보스 겹 (3구역에서만 붙는다. 수치는 임시값)
const ML := {"sw_iv": 4.2, "sw_first": 2.0, "sw_n": 5, "sw_gap": 56.0, "sw_t": 1.0, "sw_sp": 128.0,
	"ln_iv": 4.8, "ln_first": 2.4, "ln_t": 1.0}

## 룬 검기사 겹 · 룬 검진: 기체 위쪽에 룬 다섯이 가로로 새겨지고, 룬마다 세 발짜리 룬 검이 곧장 내리꽂힌다 (검 사이가 비어 있다)
static func runeknight_l(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("L1_sw"): e.cd["L1_sw"] = ML.sw_first
	# 룬 감옥이 조여 드는 동안에는 내리꽂히지 않게 미룬다 (새겨지고 기체 높이까지 떨어지는 시간)
	if e.phase == 1 and _caged(e, ML.sw_t + 130.0 / ML.sw_sp): return
	if not P.tick(g, e, "L1_sw", ML.sw_iv): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y - 130.0, 120.0, g.H - 200.0)
	var off: float = 16.0 + g.rng.randf() * (ML.sw_gap - 4.0)
	for i in ML.sw_n:
		var x: float = off + i * ML.sw_gap
		if x > g.W - 10.0: continue
		g.efx("efx-fantasy-rune-mark", x, y, {"sc": 0.75, "sp": 1.0 / ML.sw_t})   # 이펙트: 룬이 새겨진다
		g.beam(x, y, P.DOWN, {"warn": ML.sw_t, "life": 0.0, "width": 4.0, "color": "8ab0ff", "len": 90.0})   # 검이 지나갈 길 (맞지 않는 예고)
		for j in 3: P.charged(g, x, y - j * 9.0, P.DOWN, ML.sw_sp, "glyph:blue", ML.sw_t + j * 0.06, {"no_fx": true})
	P.later(g, e, ML.sw_t, func(g2, _e2): g2.efx("efx-fantasy-slash", e.x, e.y, {"rot": P.DOWN, "sc": 0.8}))

## 별창 기사 겹 · 가로 일섬: 기체 높이에 가로 예고선이 그어지고 창이 화면을 가로로 꿰뚫는다. 꿰뚫은 줄에 별이 흩어져 위아래로 천천히 퍼진다
static func starlancer_l(g, e) -> void:
	P.run_later(g, e)
	if not e.cd.has("L1_ln"): e.cd["L1_ln"] = ML.ln_first
	if not P.tick(g, e, "L1_ln", ML.ln_iv): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y + (g.rng.randf() - 0.5) * 50.0, 150.0, g.H - 40.0)
	e.v.L1s = -e.v.get("L1s", 1.0)
	var x0: float = -4.0 if e.v.L1s > 0 else g.W + 4.0
	var a: float = 0.0 if e.v.L1s > 0 else PI
	g.beam(x0, y, a, {"warn": ML.ln_t, "life": 0.22, "width": 9.0, "color": "ffd86a", "len": g.W + 8.0})
	g.efx("efx-fantasy-magic-circle-gold", x0 + e.v.L1s * 12.0, y, {"sc": 0.6, "sp": 1.0 / ML.ln_t})   # 이펙트: 창이 나오는 마법진
	P.later(g, e, ML.ln_t + 0.05, func(g2, _e2):
		for i in 6:
			var x: float = 22.0 + i * (g2.W - 44.0) / 5.0 + (g2.rng.randf() - 0.5) * 14.0
			g2.efx("efx-fantasy-star-burst", x, y, {"sc": 0.6, "a": 0.8})
			g2.shoot(x, y, P.DOWN if i % 2 else -P.DOWN, 34.0, "star:gold", {"ghost": 0.45, "acc": 0.5, "max": 80.0}))

var midbosses := [
	{"id": "runeknight", "name": "룬 검기사", "title": "룬을 새긴 검", "color": "6a9aff",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["룬 새기기", "룬 감옥"],
		"phases": [func(g, e): runeknight_1(g, e), func(g, e): runeknight_2(g, e)],
		"layers": [func(g, e): runeknight_l(g, e)]},
	{"id": "starlancer", "name": "별창 기사", "title": "별을 꿰는 창", "color": "ffd86a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["별창 찌르기", "유성 돌격"],
		"phases": [func(g, e): starlancer_1(g, e), func(g, e): starlancer_2(g, e)],
		"layers": [func(g, e): starlancer_l(g, e)]},
]
