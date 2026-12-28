# 저승 등불 거리: 끝없는 등불과 유령의 동양풍 저승. 보스는 사신 시오리 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")
const D = preload("res://game/run/draw.gd")
const EN = preload("res://game/content/worlds/enju.gd")

var id := "underworld"
var name := "저승 등불 거리의 하늘"
var final := false
var music := "world-underworld"
var bg := ["0a0a18", "141430", "1e1e44", "9ab8ff"]
var enemies := {
	"a": {"spr": "soulfire", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 116.0, "soul:blue")},
	"b": {"spr": "ghost", "hp": 50.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.0): P.ring(g, e, 10 + 2 * g.zone, 34.0, e.t, "soul:white", {"acc": 1.1, "max": 118.0})},
	"c": {"spr": "oni", "hp": 20.0, "r": 8.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.8): P.fan(g, e, P.aim(g, e), 3, 0.42, 120.0, "orb:red"),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.4, "soul:blue")},
	# 엔쥬가 부르는 저승사자 (보스가 부르는 졸개. 둘이 사슬을 늘어뜨려 던진다. 패턴은 enju.gd 의 saja·enju_l2)
	"saja": {"spr": "saja", "hp": 60.0, "r": 8.0, "score": 150, "fire": func(g, e): EN.saja(g, e),
		"death": func(g, e): EN.saja_death(g, e)},
}

# 두 번째 구역 보스: 꼬마 염라 판관 엔쥬 (game/content/worlds/enju.gd). 구역마다 시오리와 둘 중 하나가 무작위로 나온다
var more_bosses := [EN.new().boss]

# 낫의 호: 조준한 방향으로 초승달 모양 탄 줄. 가운데가 빠르고 끝이 느려 휜 날처럼 퍼진다
# 휘두르는 순간 보스 앞에 초승달 낫자국(efx-underworld-scythe). fx 로 니힐 차원의 보라 낫을 고른다
static func scythe(g, e, a: float, n: int, kind: String, fx := "efx-underworld-scythe") -> void:
	g.efx(fx, e.x + cos(a) * 6.0, e.y + sin(a) * 6.0, {"rot": a, "sc": 1.2, "a": 0.9})
	for i in n:
		var o: float = float(i) / (n - 1) - 0.5
		g.shoot(e.x, e.y, a + o * 2.2, 70.0 + 70.0 * (1.0 - abs(o) * 2.0), kind)

# 심도 강화 (g.deep. 임시값). 강화 1(낫의 달): 두 번에 한 번(홀수 번째)은 낫의 호(n 발)가 go 초 동안 뻗어 간 끝에서 멈춰 hold 초 떨다가,
# 온 길을 그대로 되돌아와 시오리에게 거둬진다. 그만큼 낫 간격을 iv 로 늦춘다.
# 강화 2(등불 끄기): 혼불 고리가 at 초에 흔들림을 멈추고 한 알 걸러 하얗게 변한 뒤, tell 초 뒤 푸른 고리와 흰 고리가 서로 반대로 휘며(av) 엇갈린다
const KD := {"n": 15, "go": 2.2, "hold": 0.75, "iv": 1.95, "at": 0.5, "tell": 0.7, "av": 0.55}

## 심도 강화 1: 되돌아오는 낫의 호. 탄마다 온 만큼 되돌아 시오리에게서 사라진다
static func scythe_back(g, e, a: float) -> void:
	e.v.bk = e.v.get("bk", 0) + 1
	var tag := "ShB%d" % e.v.bk
	g.efx("efx-underworld-scythe", e.x + cos(a) * 6.0, e.y + sin(a) * 6.0, {"rot": a, "sc": 1.2, "a": 0.9})
	for i in KD.n:
		var o: float = float(i) / (KD.n - 1) - 0.5
		g.shoot(e.x, e.y, a + o * 2.2, 70.0 + 70.0 * (1.0 - abs(o) * 2.0), "soul:white",
			{"tag": tag, "halt": KD.go, "hold": 99.0, "fuse": KD.go * 2.0 + KD.hold - 0.1, "nopop": true})
	P.later(g, e, KD.go + KD.hold, func(g2, _e2): g2.morph(tag, {"dang": PI}))

## 되돌아올 길 (양쪽): 멈춘 혼마다 온 쪽으로 푸른 줄기가 점점 길게 뻗는다
static func draw_back_way(c, g) -> void:
	for b in g.bul:
		if b.dead or b.halt <= 0.0 or b.t < b.halt or not b.tag.begins_with("ShB"): continue
		var k: float = clampf((b.t - KD.go) / KD.hold, 0.0, 1.0)
		var q := Vector2(b.x, b.y)
		var d := -Vector2.from_angle(b.ang)
		D.streak(c, q + d * (14.0 + 46.0 * k), q, Color("9ac0ff"), 0.35 + 0.6 * k, 1.6)
		D.ring(c, q, lerpf(13.0, 6.0, k), Color("e0ecff"), 0.4 + 0.5 * k, 0.0, TAU, 1.1)

## 심도 강화 2: 퍼지다 둘로 나뉘어 엇갈리는 혼불 고리 (탄 수는 그대로 열둘)
static func ring_split(g, e) -> void:
	e.v.rk = e.v.get("rk", 0) + 1
	var ta := "ShR%da" % e.v.rk
	var tb := "ShR%db" % e.v.rk
	var dr: float = 1.0 if e.v.rk % 2 else -1.0
	for i in 12:
		g.shoot(e.x, e.y, e.t * 0.8 + i * TAU / 12.0, 62.0, "soul:blue", {"wa": 0.25, "wf": 3.0, "tag": ta if i % 2 == 0 else tb})
	P.later(g, e, KD.at, func(g2, _e2):
		g2.morph(ta, {"wa": 0.0})
		g2.morph(tb, {"wa": 0.0, "kind": "soul:white"}))
	P.later(g, e, KD.at + KD.tell, func(g2, _e2):
		g2.morph(ta, {"av": KD.av * dr})
		g2.morph(tb, {"av": -KD.av * dr}))

## 혼불: (x, y)에서 푸른 도깨비불이 피어올랐다 흩어진다 (이펙트만)
static func soulfire(g, x: float, y: float, sc := 1.0) -> void:
	g.efx("efx-underworld-soulfire", x, y + 6.0 * sc, {"sc": sc, "a": 0.85})

## 바닥(체력 12% 아래) · 혼의 행렬: 양쪽으로 번갈아 휘두르는 낫 + 느린 혼불 고리
static func finale(g, e) -> bool:
	if e.hp / e.mx >= 0.12: return false
	e.v.pos = Vector2(g.W / 2, 84.0)
	if P.tick(g, e, "fs", 1.4):
		g.boss_attack(e)
		e.v.fk = e.v.get("fk", 0) + 1
		scythe(g, e, P.aim(g, e) + (0.5 if e.v.fk % 2 else -0.5), 11, "soul:white")
	if P.tick(g, e, "fr", 1.1): P.ring(g, e, 10, 55.0, e.t, "soul:blue", {"wa": 0.25, "wf": 3.0})
	return true

# ══ 구역에 따른 패턴 겹 (보스 정의 "layers"). 깊은 구역에서 페이즈 패턴 위에 덧붙는다 (수치는 초안)
# 겹은 페이즈의 큰 공격(주 박자) 사이 쉬는 박자에 쏜다. 주 박자: 페이즈마다 큰 공격의 간격(초)
const SHIORI_BEAT := [1.4, 1.7, 2.0]

## 겹 박자: 페이즈 주 박자 iv 의 배수(4초 이상) 주기로, 주 박자 사이 한가운데에서 true. slot 1 은 slot 0 과 반 주기 엇갈린다
static func _lbeat(g, e, k: String, slot: int, mains: Array) -> bool:
	var iv: float = mains[mini(e.phase, mains.size() - 1)]
	var m: int = maxi(2, ceili(4.0 / iv))
	var t: float = e.pt - (iv * 0.6 + iv * 0.5 + float(m / 2) * iv * slot)
	if t < 0.0: return false
	var n := int(t / (iv * m))
	if n == e.cd.get(k, -1): return false
	e.cd[k] = n
	return true

## 겹 1 · 등롱 띄우기: 화면 아래에 혼불이 피고 종이 등롱 둘이 흐리게 떠올라(1초), 기체 위쪽 높이에서 터져 느린 혼 고리가 된다.
## 등롱은 기체 양옆 줄로만 오른다
static func shiori_l1(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12 or not _lbeat(g, e, "L1", 0, SHIORI_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var top: float = clamp(tp.y - 80.0, 150.0, 300.0)
	for sx in [-1.0, 1.0]:
		var x: float = clamp(tp.x + sx * 48.0, 14.0, g.W - 14.0)
		soulfire(g, x, g.H - 10.0, 1.1)
		var life: float = (g.H + 4.0 - top) / 44.0
		g.shoot(x, g.H + 4.0, -P.DOWN, 44.0, "big:orange", {"ghost": 1.0, "wa": 0.1, "wf": 2.2, "fuse": life, "on_fuse": func(g2, b):
			g2.efx("efx-underworld-lantern", b.x, b.y, {"sc": 1.0, "a": 0.95})
			P.ring_at(g2, b.x, b.y, 7, 46.0, -P.DOWN + PI / 7.0, "soul:blue", {"ghost": 0.15, "acc": 0.5, "max": 80.0})})

## 겹 2 · 망자의 손: 화면 아래에서 창백한 손 셋이 뻗을 줄이 비치고(1초) 손가락처럼 혼이 솟아 높이마다 멈췄다가 천천히 가라앉는다.
## 가운데 손은 기체 줄, 양옆 손은 그 바깥 (손 사이로 비켜서면 된다)
static func shiori_l2(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12 or not _lbeat(g, e, "L2", 1, SHIORI_BEAT): return
	var tp = g.target_for(e.x, e.y)
	for i in 3:
		var x: float = clamp(tp.x + (i - 1) * 84.0, 10.0, g.W - 10.0)
		P.warn_line(g, x, g.H + 4.0, -P.DOWN, 1.0, 10.0, "9ab8ff", 190.0)
		g.efx("efx-underworld-hand", x, g.H, {"sc": 1.0, "a": 0.9, "sp": 1.0})
		P.later(g, e, 1.0, func(g2, _e2):
			for j in 5:
				var d: float = 50.0 + j * 32.0
				g2.shoot(x + (j - 2) * 2.5, g2.H + 4.0, -P.DOWN, 280.0, "soul:white", {"ghost": 0.12, "halt": d / 280.0, "hold": 3.0, "fuse": d / 280.0 + 0.7 + j * 0.08, "on_fuse": func(g3, b):
					g3.shoot(b.x, b.y, P.DOWN, 20.0, "soul:blue", {"ghost": 0.1, "acc": 1.2, "max": 90.0})}))

## 종이 등롱 하나 (코드 그림). lit 0~1: 불빛 세기 (0 이면 꺼진 검은 등롱)
static func _lantern(c, x: float, y: float, lit: float, sw: float) -> void:
	var q := Vector2(x + sin(sw) * 1.5, y)
	c.draw_line(Vector2(x, y - 12.0), q + Vector2(0, -6.0), Color(0.3, 0.25, 0.25, 0.8), 1.0)
	var body := Color(0.25, 0.08, 0.08).lerp(Color(1.0, 0.55, 0.3), lit)
	c.draw_rect(Rect2(q.x - 4.0, q.y - 6.0, 8.0, 11.0), body)
	c.draw_rect(Rect2(q.x - 5.0, q.y - 7.0, 10.0, 2.0), Color(0.15, 0.08, 0.06))
	c.draw_rect(Rect2(q.x - 5.0, q.y + 4.0, 10.0, 2.0), Color(0.15, 0.08, 0.06))
	for j in 2: c.draw_line(Vector2(q.x - 4.0, q.y - 2.0 + j * 4.0), Vector2(q.x + 4.0, q.y - 2.0 + j * 4.0), Color(0.4, 0.15, 0.1, 0.6), 1.0)
	if lit > 0.02:
		var gq := q + D.off
		D.glow.append(func(c2: CanvasItem):
			c2.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			c2.draw_circle(gq, 14.0, Color(0.45 * lit, 0.2 * lit, 0.08 * lit), true, -1.0, true))

# 등불 끄기(3페이즈) 그림: 양옆 등롱 수, 전환 연출 중 꺼지기 시작하는 때(초), 하나씩 꺼지는 간격(초) (임시값)
const SH := {"lan_n": 6, "lan_t0": 0.5, "lan_gap": 0.26}

## 시오리가 직접 그리는 것 (양쪽): 등불 끄기로 넘어가는 전환 연출 동안 양옆에 늘어선 등롱이 위에서부터 차례로 꺼지고
## (꺼질 때 푸른 연기), 싸움이 시작되면 어둠이 내린다. 위 두 모서리의 등롱만 푸르게 타올라 쫓아오는 큰 혼불을 낸다
static func shiori_draw(c, g, e) -> void:
	if e.phase == 1: draw_back_way(c, g)
	if e.dead or e.phase != 2: return
	var shifting: bool = e.state == "shift"
	if not shifting and e.state != "fight": return
	var st: float = e.st if shifting else 99.0
	for side in [-1.0, 1.0]:
		var x: float = 9.0 if side < 0.0 else g.W - 9.0
		for i in SH.lan_n:
			var t0: float = SH.lan_t0 + i * SH.lan_gap
			var off_k: float = clampf((st - t0) / 0.3, 0.0, 1.0)
			_lantern(c, x, 70.0 + i * 64.0, 1.0 - off_k, g.time * 2.0 + i)
			# 꺼진 등롱에서 피어오르는 푸른 연기 한 줄기
			var smoke: float = off_k * (1.0 - clampf((st - t0 - 0.3) / 0.8, 0.0, 1.0))
			if smoke > 0.0:
				D.streak(c, Vector2(x, 62.0 + i * 64.0), Vector2(x + sin(g.time * 4.0 + i) * 3.0, 44.0 + i * 64.0), Color("9ab8ff"), smoke * 0.8, 1.2)
		if shifting: continue
		# 혼불을 내는 위 모서리 등롱: 푸른 불, 쏘기 직전(2초 주기의 끝)에 크게 일렁인다
		var tm: float = e.pt if g.auth else e.st
		var cx: float = g.W / 2.0 + side * 130.0
		var k: float = fposmod(tm - 2.0 * 0.6, 2.0) / 2.0
		var pulse: float = 0.5 + 0.5 * k * k
		_lantern(c, cx, 30.0, 0.35, tm * 1.5)
		D.ring(c, Vector2(cx, 30.0), 6.0 + 4.0 * pulse, Color("6a9aff"), pulse)

var boss := {
	"id": "shiori", "name": "시오리", "title": "혼을 거두는 사신", "color": "e06a8a", "music": "boss-shiori",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 28], "r": 15.0, "score": 5000,
	"phase_names": ["혼 거두기", "낫의 달", "등불 끄기"],
	"draw": func(c, g, e): shiori_draw(c, g, e),
	# 구역 겹: 2구역 등롱 띄우기, 3구역 + 망자의 손
	"layers": [func(g, e): shiori_l1(g, e), func(g, e): shiori_l2(g, e)],
	"dark": [2],     # 이 페이즈에서는 시야가 좁아진다
	"phases": [
		# 1) 퍼졌다가 돌아와 쫓아오는 혼불 + 느린 고리
		func(g, e):
			if P.tick(g, e, "h", 1.4):
				g.boss_attack(e)
				var tgt: int = g.target_for(e.x, e.y).idx
				# 거둔 혼 여섯이 보스 둘레에서 혼불로 피어난 뒤 날아간다
				for i in 6:
					var ha: float = e.t + float(i) / 6.0 * TAU
					soulfire(g, e.x + cos(ha) * 18.0, e.y + sin(ha) * 18.0, 0.7)
				P.ring(g, e, 6, 90.0, e.t, "soul:blue", {"home": 1.9, "home_t": 1.3, "acc": 0.3, "max": 130.0, "target": tgt})
			if P.tick(g, e, "r", 0.7): P.ring(g, e, 10, 58.0, -e.t * 0.5, "orb:blue"),
		# 2) 낫이 그리는 초승달 + 좌우에서 겹쳐 오는 반대 방향 호
		func(g, e):
			# 심도 강화 1: 두 번에 한 번은 낫의 호가 끝까지 갔다가 온 길로 되돌아온다
			var dp: int = g.deep(e)
			if dp >= 1: P.run_later(g, e)
			if P.tick(g, e, "s", 1.7 if dp < 1 else KD.iv):
				g.boss_attack(e)
				e.v.k = e.v.get("k", 0) + 1
				if dp >= 1 and e.v.k % 2 == 1: scythe_back(g, e, P.aim(g, e) + 0.35)
				else: scythe(g, e, P.aim(g, e) + (0.35 if e.v.k % 2 else -0.35), 19, "soul:white")
			if P.tick(g, e, "f", 0.55): P.fan(g, e, P.aim(g, e), 3, 0.3, 130.0, "orb:red"),
		# 3) 등불이 꺼진다: 시야가 좁아진 채 느린 혼불이 사방에서 모여든다
		func(g, e):
			if finale(g, e): return
			var dp: int = g.deep(e)
			if dp >= 1: P.run_later(g, e)
			if P.tick(g, e, "r", 0.85):
				if dp >= 2: ring_split(g, e)   # 심도 강화 2: 고리가 둘로 나뉘어 엇갈린다
				else: P.ring(g, e, 12, 62.0, e.t * 0.8, "soul:blue", {"wa": 0.25, "wf": 3.0})
			if P.tick(g, e, "h", 2.0):
				g.boss_attack(e)
				var tgt2: int = g.target_for(e.x, e.y).idx
				for sx in [-1.0, 1.0]:
					soulfire(g, g.W / 2 + sx * 122.0, 40.0, 1.4)
					g.shoot(g.W / 2 + sx * 130.0, 40.0, P.DOWN, 60.0, "big:blue", {"home": 1.3, "home_t": 2.5, "target": tgt2})
			if P.tick(g, e, "s", 3.1): scythe(g, e, P.aim(g, e), 13, "soul:white"),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "저승 등불 거리",
	"phase": func(g, e):
		# 영혼을 거두는 낫: 조준한 낫의 호 + 천천히 따라오는 하얀 영혼
		if P.tick(g, e, "d1", 1.5):
			g.boss_attack(e)
			scythe(g, e, P.aim(g, e), 13, "soul:white", "efx-underworld-dim-scythe")
		if P.tick(g, e, "d2", 1.1):
			var a: float = g.rng.randf() * TAU
			soulfire(g, e.x + cos(a) * 20.0, e.y + sin(a) * 20.0, 0.8)
			g.shoot(e.x + cos(a) * 20.0, e.y + sin(a) * 20.0, a, 40.0, "soul:blue", {"home": 1.4, "home_t": 1.8, "acc": 0.5, "max": 90.0, "target": g.target_for(e.x, e.y).idx}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 야차: 철퇴를 내려친다. 예고 띠가 깜빡인 뒤 그 줄로 충격이 지나간다
static func yaksha_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "s", 2.4): _smash(g, e, P.aim(g, e))
	if P.tick(g, e, "f", 1.3): P.fan(g, e, P.aim(g, e) + (g.rng.randf() - 0.5) * 0.4, 5, 0.9, 92.0, "orb:red")

static func yaksha_2(g, e) -> void:
	P.run_later(g, e)
	# 야차 난무: 좌우로 벌어진 두 번의 내려치기 + 느린 고리
	if P.tick(g, e, "s", 2.6):
		var a: float = P.aim(g, e)
		_smash(g, e, a - 0.45)
		P.later(g, e, 0.5, func(g2, e2): _smash(g2, e2, a + 0.45))
	if P.tick(g, e, "r", 1.2): P.ring(g, e, 14, 56.0, e.t, "rice:gold")

## 내려치기: 0.8초 예고 띠 → 충격 광선 + 그 줄을 따라 흩어지는 파편
## 내려치는 순간 보스 앞이 쩍 갈라지고(efx-underworld-quake), 파편이 튀는 자리마다 작은 균열
static func _smash(g, e, a: float) -> void:
	g.boss_attack(e)
	var ex: float = e.x
	var ey: float = e.y
	g.beam(ex, ey, a, {"warn": 0.8, "life": 0.25, "width": 16.0, "color": "e0a040", "len": 520.0})
	P.later(g, e, 0.8, func(g2, _e2):
		g2.efx("efx-underworld-quake", ex + cos(a) * 16.0, ey + sin(a) * 16.0, {"sc": 1.3, "a": 0.9})
		g2.shake = max(g2.shake, 0.12))   # 내려치는 순간 화면이 울린다 (호스트 화면만)
	P.later(g, e, 0.85, func(g2, _e2):
		for i in 5:
			var d: float = 60.0 + i * 60.0
			var x: float = ex + cos(a) * d
			var y: float = ey + sin(a) * d
			if x > -10.0 and x < g2.W + 10.0 and y > -10.0 and y < g2.H + 10.0: g2.efx("efx-underworld-quake", x, y, {"sc": 0.6, "a": 0.75})
			g2.shoot(x, y, a + PI / 2.0, 46.0, "rice:gold", {"ghost": 0.15})
			g2.shoot(x, y, a - PI / 2.0, 46.0, "rice:gold", {"ghost": 0.15}))

## 야차가 직접 그리는 것 (양쪽): 내려치기 예고 동안 쇠사슬 철퇴를 머리 뒤로 크게 돌려 올렸다가, 광선이 나가는 순간 그 줄로 내리꽂는다
static func yaksha_draw(c, g, e) -> void:
	if e.state != "fight" or e.dead: return
	for bm in g.beams:
		if bm.dead or bm.life <= 0.0 or absf(bm.width - 16.0) > 0.1: continue
		if Vector2(bm.x - e.x, bm.y - e.y).length() > 30.0: continue
		var k: float = clampf(bm.t / bm.warn, 0.0, 1.0)
		# 뒤로 젖혔다가(0~0.7) 앞으로 휘두른다(0.7~1). 다 내리친 뒤에는 앞에 머문다
		var sw: float = 0.0
		if k < 0.7: sw = PI * 0.9 * smoothstep(0.0, 0.7, k)
		else: sw = PI * 0.9 * (1.0 - smoothstep(0.7, 1.0, k))
		var a: float = bm.ang + sw
		var o := Vector2(e.x, e.y)
		var hd: Vector2 = o + Vector2(cos(a), sin(a)) * 26.0
		# 쇠사슬
		for j in 5:
			var cp: Vector2 = o.lerp(hd, (j + 0.5) / 5.0)
			c.draw_rect(Rect2(cp.x - 1.0, cp.y - 1.0, 2.0, 2.0), Color(0.55, 0.5, 0.45, 0.9))
		# 가시 박힌 쇠공
		for i in 8:
			var sa: float = i * TAU / 8.0 + bm.t * 3.0
			c.draw_line(hd, hd + Vector2(cos(sa), sin(sa)) * 8.0, Color(0.85, 0.7, 0.4), 1.5)
		c.draw_circle(hd + D.off, 5.5, Color(0.22, 0.18, 0.16))
		c.draw_circle(hd + D.off + Vector2(-1.5, -1.5), 2.0, Color(0.6, 0.55, 0.5))
		if k > 0.7 and k < 1.0: D.streak(c, o + Vector2(cos(a - 0.6), sin(a - 0.6)) * 26.0, hd, Color("e0a040"), 0.9, 2.0)

# 나찰: 붉은 손톱 자국이 맺혔다가 날아가고, 피의 연꽃이 핀다
static func rakshasa_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "c", 1.9):
		g.boss_attack(e)
		var a: float = P.aim(g, e)
		# 손톱 자국이 그어지고 그 자리에서 탄이 맺혀 날아간다
		g.efx("efx-underworld-claw", e.x + cos(a) * 4.0, e.y + sin(a) * 4.0, {"rot": a, "a": 0.95})
		for k in 3:
			for j in 4: P.charged(g, e.x, e.y, a + (k - 1) * 0.28, 90.0 + j * 18.0, "rice:red", 0.5, {"no_fx": true})
	if P.tick(g, e, "h", 2.4):
		var tgt: int = g.target_for(e.x, e.y).idx
		for sx in [-1.0, 1.0]:
			soulfire(g, e.x + sx * 10.0, e.y + 6.0, 0.7)
			g.shoot(e.x, e.y, P.DOWN + sx * 1.0, 70.0, "soul:white", {"home": 1.4, "home_t": 1.6, "target": tgt})

static func rakshasa_2(g, e) -> void:
	P.run_later(g, e)
	# 피의 연꽃: 엇갈려 도는 꽃잎 고리 + 기체 곁에 표식이 맺힌 뒤 피어나는 꽃
	if P.tick(g, e, "r", 1.0):
		e.v.k = e.v.get("k", 0) + 1
		P.ring(g, e, 12, 62.0, e.t * (0.6 if e.v.k % 2 else -0.6), "petal:pink", {"av": 0.6 if e.v.k % 2 else -0.6})
	if P.tick(g, e, "m", 2.2):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var x: float = clamp(tp.x + (g.rng.randf() - 0.5) * 60.0, 16.0, g.W - 16.0)
		var y: float = clamp(tp.y - 30.0 - g.rng.randf() * 40.0, 140.0, g.H - 40.0)
		# 꽃봉오리에 빛이 모였다가(공용 gather) 피의 연꽃이 핀다(efx-underworld-lotus)
		g.efx("efx-gather-pink", x, y, {"sp": 0.5})
		P.mark(g, x, y, 1.0, "petal:pink", func(g2, mx, my):
			g2.efx("efx-underworld-lotus", mx, my, {"sc": 1.1, "a": 0.9})
			P.ring_at(g2, mx, my, 8, 54.0, 0.2, "rice:red", {"ghost": 0.15}), false)

# ── 중간보스 겹 (3구역에서만)
const YAKSHA_BEAT := [2.4, 2.6]
const RAKSHASA_BEAT := [1.9, 2.2]

## 야차 겹 · 낙석: 내려친 충격에 천장이 흔들려, 기체 양옆 줄 위에 먼지가 일고 세로 예고 띠(0.9초) 뒤 바위가 떨어져
## 기체 높이쯤에서 부서지며 조각이 아래로 흩어진다
static func yaksha_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, YAKSHA_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var by: float = clamp(tp.y - 40.0, 200.0, g.H - 60.0)
	for sx in [-1.0, 1.0]:
		var x: float = clamp(tp.x + sx * 40.0, 12.0, g.W - 12.0)
		P.warn_line(g, x, -4.0, P.DOWN, 0.9, 12.0, "e0a040", by + 4.0)
		g.efx("efx-underworld-quake", x, 8.0, {"sc": 0.7, "a": 0.8})
		P.later(g, e, 0.9, func(g2, _e2):
			g2.shoot(x, -4.0, P.DOWN, 150.0, "big:orange", {"fuse": (by + 4.0) / 150.0, "on_fuse": func(g3, b):
				g3.efx("efx-underworld-quake", b.x, b.y, {"sc": 0.9, "a": 0.85})
				for d in [-0.7, 0.0, 0.7]: g3.shoot(b.x, b.y, P.DOWN + d, 60.0, "rice:gold", {"ghost": 0.15})}))

## 나찰 겹 · 엇갈린 손톱자국: 기체 자리에서 엇갈리는 두 손톱 줄(×)이 비친 뒤(1초) 붉게 그어진다
static func rakshasa_l1(g, e) -> void:
	P.run_later(g, e)
	if not _lbeat(g, e, "L1", 0, RAKSHASA_BEAT): return
	var tp = g.target_for(e.x, e.y)
	var cx: float = tp.x
	var cy: float = clamp(tp.y, 160.0, g.H - 20.0)
	var a0: float = PI / 4.0 + (g.rng.randf() - 0.5) * 0.3
	for a in [a0, PI - a0]:
		g.beam(cx - cos(a) * 320.0, cy - sin(a) * 320.0, a, {"warn": 1.0, "life": 0.3, "width": 7.0, "color": "ff4060", "len": 640.0})
	P.later(g, e, 1.0, func(g2, _e2):
		g2.efx("efx-underworld-claw", cx, cy, {"rot": a0, "sc": 1.3, "a": 0.95})
		g2.efx("efx-underworld-claw", cx, cy, {"rot": PI - a0, "sc": 1.3, "a": 0.95, "flip": true}))

var midbosses := [
	{"id": "yaksha", "name": "야차", "title": "철퇴를 든 귀녀", "color": "d8a838",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["철퇴 내려치기", "야차 난무"],
		"phases": [func(g, e): yaksha_1(g, e), func(g, e): yaksha_2(g, e)],
		"draw": func(c, g, e): yaksha_draw(c, g, e),
		"layers": [func(g, e): yaksha_l1(g, e)]},
	{"id": "rakshasa", "name": "나찰", "title": "붉은 손톱의 귀녀", "color": "d8405a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["붉은 손톱", "피의 연꽃"],
		"phases": [func(g, e): rakshasa_1(g, e), func(g, e): rakshasa_2(g, e)],
		"layers": [func(g, e): rakshasa_l1(g, e)]},
]
