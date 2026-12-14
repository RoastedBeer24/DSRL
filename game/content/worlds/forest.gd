# 세계수의 숲: 거대한 세계수 가지 사이의 하늘. 보스는 세계수의 정령 실바 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "forest"
var name := "세계수의 숲 하늘"
var final := false
var music := "world-forest"
var bg := ["081a0c", "10301a", "1a4a26", "c8f0a0"]
var enemies := {
	"a": {"spr": "flowerfairy", "hp": 8.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 116.0, "petal:pink")},
	"b": {"spr": "sporecap", "hp": 54.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.1): P.ring(g, e, 10 + 2 * g.zone, 36.0, e.t, "spore:violet", {"acc": 1.0, "max": 112.0})},
	"c": {"spr": "beetleknight", "hp": 20.0, "r": 8.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.4, 114.0, "leaf:green"),
		"death": func(g, e): P.ring(g, e, 6, 70.0, 0.3, "petal:pink")},
}

const COL := "6fc46a"
const SEASONS := [
	{"name": "봄", "color": "ffb0d0"},
	{"name": "여름", "color": "8af06a"},
	{"name": "가을", "color": "ffa040"},
	{"name": "겨울", "color": "c8f0ff"},
]

# ── 꽃잎 고리: 퍼졌다가 멈춰서 흩날리며 떨어진다 (멈춘 순간 방향을 아래로 바꾼다)
static func petal_ring(g, e, n: int, kind: String) -> void:
	e.v.pr = e.v.get("pr", 0) + 1
	var tag: String = "pr%d" % (e.v.pr % 4)
	P.ring(g, e, n, 62.0, e.t * 0.7, kind, {"acc": -1.2, "max": 0.0, "wf": 2.6, "tag": tag})
	g.efx("efx-forest-petals", e.x, e.y, {"sc": 1.3})   # 이펙트: 꽃잎 회오리
	e.v["fall_" + tag] = e.pt + 1.2

static func petal_fall(g, e) -> void:
	for i in 4:
		var tag: String = "pr%d" % i
		var k: String = "fall_" + tag
		if e.v.has(k) and e.pt >= e.v[k]:
			e.v.erase(k)
			g.morph(tag, {"ang": P.DOWN, "sp": 46.0, "acc": 0.0, "wa": 0.7, "ntag": ""})

# ── 포자: 멈춰서 부풀었다(깜빡이며 커진다) 터진다
static func spores(g, e) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	for i in 5:
		g.shoot(e.x, e.y, a + (i - 2) * 0.42, 74.0 + (i % 2) * 18.0, "spore:violet", {"halt": 0.9, "hold": 9.0,
			"tag": "spore", "fuse": 2.3, "on_fuse": func(g2, b):
				g2.efx("efx-forest-spore", b.x, b.y)   # 이펙트: 포자가 퐁 터진다
				P.ring_at(g2, b.x, b.y, 8, 58.0, g2.rng.randf() * TAU, "spore:gold")})
	e.v.sw = e.pt + 1.6

## 덩굴 벽: 화면 왼쪽이나 오른쪽 절반을 막는다 (싹이 먼저 돋아 어느 쪽인지 알려 준다)
static func vine_half(g, left: bool) -> void:
	var w: float = g.W / 2.0 - 14.0
	var x: float = w / 2.0 if left else g.W - w / 2.0
	# 이펙트: 막힐 쪽 위에서 뿌리가 뚫고 내려온다 (예고를 돕는다)
	for k in 3: g.efx("efx-forest-roots", x + (k - 1) * w * 0.32, 26.0, {"rot": PI, "sc": 1.2})
	g.beam(x, -10.0, P.DOWN, {"warn": 1.2, "life": 1.8, "width": w, "len": 520.0, "color": COL, "style": "vine"})

## 뿌리: 아래에서 솟는 덩굴 광선
static func root(g, x: float) -> void:
	g.beam(x, g.H + 6.0, -P.DOWN, {"warn": 0.9, "life": 0.5, "width": 12.0, "len": 300.0, "color": COL, "style": "vine"})

# ── 사계: 계절마다 4초씩 (화면 글자로 알리지 않는다)
static func seasons(g, e) -> void:
	var s: int = int(e.pt / 4.0) % 4
	if s != e.v.get("sea", -1):
		e.v.sea = s
		# 이펙트: 계절이 바뀌면 그 계절 빛깔의 회오리 (봄 꽃잎·여름 잎·가을 단풍·겨울 서리)
		g.efx(["efx-forest-petals", "efx-forest-leaves", "efx-forest-maple", "efx-forest-frost"][s], e.x, e.y, {"sc": 1.6})
		if s == 3:
			# 겨울: 얼어붙은 고리가 멈췄다가 곧게 떨어진다
			g.boss_attack(e)
			P.ring(g, e, 20, 70.0, g.rng.randf() * TAU, "crystal:cyan", {"acc": -1.6, "max": 0.0, "tag": "frost"})
			P.ring(g, e, 20, 46.0, g.rng.randf() * TAU, "crystal:cyan", {"acc": -1.6, "max": 0.0, "tag": "frost"})
			e.v.fr = e.pt + 1.7
	match s:
		0:   # 봄: 꽃잎 고리
			if P.tick(g, e, "sp", 1.1): petal_ring(g, e, 14, "petal:pink")
		1:   # 여름: 곧게 쏟아지는 잎 비
			if P.tick(g, e, "su", 0.09): g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 96.0 + g.rng.randf() * 20.0, "leaf:green")
		2:   # 가을: 흔들리며 내려앉는 단풍
			if P.tick(g, e, "au", 0.16): g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 58.0, "leaf:orange", {"wa": 0.6, "wf": 2.2 + g.rng.randf()})
	if e.v.has("fr") and e.pt >= e.v.fr:
		e.v.erase("fr")
		g.morph("frost", {"ang": P.DOWN, "sp": 12.0, "acc": 1.6, "max": 96.0, "ntag": ""})

var boss := {
	"id": "silva", "name": "실바", "title": "세계수의 정령", "color": COL, "music": "boss-silva",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 32], "r": 15.0, "score": 5000,
	"phase_names": ["꽃바람", "포자와 덩굴", "사계"],
	"phases": [
		# 1) 꽃바람: 퍼졌다가 흩날리며 떨어지는 꽃잎 고리 + 조준한 금빛 꽃잎
		func(g, e):
			if P.tick(g, e, "r", 1.6):
				e.v.k = e.v.get("k", 0) + 1
				petal_ring(g, e, 16, "petal:pink")
			petal_fall(g, e)
			if P.tick(g, e, "f", 1.9):
				g.boss_attack(e)
				P.fan(g, e, P.aim(g, e), 3, 0.3, 120.0, "petal:gold"),
		# 2) 포자와 덩굴: 멈춰 부풀다 터지는 포자 + 왼쪽·오른쪽 절반을 번갈아 막는 덩굴 벽
		func(g, e):
			if P.tick(g, e, "s", 2.4): spores(g, e)
			if e.v.has("sw") and e.pt >= e.v.sw:
				e.v.erase("sw")
				g.morph("spore", {"blink": 0.7})
			if P.tick(g, e, "v", 4.6):
				e.v.side = not e.v.get("side", g.rng.randf() < 0.5)
				vine_half(g, e.v.side),
		# 3) 사계: 봄·여름·가을·겨울이 4초씩 돈다. 체력이 바닥나면 기체 아래에서 뿌리가 솟는다
		func(g, e):
			seasons(g, e)
			petal_fall(g, e)
			if e.hp / e.mx < 0.12 and P.tick(g, e, "R", 1.5):
				var tp = g.target_for(e.x, e.y)
				root(g, clamp(tp.x, 8.0, g.W - 8.0))
				e.v.rt = e.pt + 0.9      # 이펙트: 뿌리가 솟는 순간
				e.v.rx = clamp(tp.x, 8.0, g.W - 8.0)
			if e.v.has("rt") and e.pt >= e.v.rt:
				e.v.erase("rt")
				g.efx("efx-forest-roots", e.v.rx, g.H - 2.0, {"sc": 1.3}),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "세계수의 숲",
	"phase": func(g, e):
		# 양옆에서 조여 오는 덩굴 벽 + 흩날리는 꽃잎
		if P.tick(g, e, "d1", 4.8):
			g.boss_attack(e)
			for sx in [-1.0, 1.0]:
				g.efx("efx-forest-roots", 10.0 if sx < 0 else g.W - 10.0, 26.0, {"rot": PI, "sc": 1.2})   # 이펙트: 위에서 덩굴 뿌리가 뚫고 내려온다
				g.beam(6.0 if sx < 0 else g.W - 6.0, -10.0, P.DOWN, {"warn": 0.9, "life": 2.8, "width": 16.0, "len": 520.0, "vx": -sx * 24.0, "color": COL, "style": "vine"})
		if P.tick(g, e, "d2", 0.22):
			g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 56.0, "petal:pink", {"wa": 0.6, "wf": 2.4}),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 갑충 기사: 곧은 예고선을 따라 돌진하며 잎을 흩뿌리고, 날개가 떨린다
static func beetle_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "c", 4.0): _charge(g, e, false)
	if P.tick(g, e, "w", 1.4): P.ring(g, e, 12, 56.0, e.t, "spore:gold", {"wa": 0.3, "wf": 8.0})

static func beetle_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "c", 4.2): _charge(g, e, true)
	if P.tick(g, e, "w", 1.2): P.ring(g, e, 14, 58.0, e.t, "spore:gold", {"wa": 0.3, "wf": 8.0})

## 돌진: 예고선 0.9초 → 그 끝으로 빠르게 돌진하며 잎을 남기고 → 제자리로. turn 이면 한 번 꺾는다
static func _charge(g, e, turn: bool) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var p0 := Vector2(e.x, e.y)
	var p1 := Vector2(clamp(tp.x, 30.0, g.W - 30.0), clamp(tp.y - 40.0, 150.0, 300.0))
	P.warn_line(g, p0.x, p0.y, (p1 - p0).angle(), 0.9, 22.0, "6fc46a", (p1 - p0).length())
	var p2 := Vector2(g.W - p1.x, p1.y - 70.0)
	if turn: P.warn_line(g, p1.x, p1.y, (p2 - p1).angle(), 1.4, 22.0, "6fc46a", (p2 - p1).length())
	P.later(g, e, 0.9, func(g2, e2):
		g2.efx("efx-forest-leaves", e2.x, e2.y)   # 이펙트: 돌진하며 잎이 흩날린다
		e2.v.pos = p1
		e2.v.move_k = 6.0)
	for k in 5:
		P.later(g, e, 0.95 + k * 0.1, func(g2, e2):
			for s in [-1.0, 1.0]: g2.shoot(e2.x, e2.y, (p1 - p0).angle() + s * PI / 2.0, 30.0, "leaf:green", {"halt": 0.5, "hold": 0.6, "halt_aim": true}))
	var back: float = 1.6
	if turn:
		P.later(g, e, 1.4, func(_g2, e2): e2.v.pos = p2)
		back = 2.2
	P.later(g, e, back, func(_g2, e2):
		e2.v.erase("pos")
		e2.v.move_k = 3.0)

# 버섯 지휘자 소녀: 박자 표식에 맞춰 포자가 터지고, 작은 버섯이 자라 터진다
static func mushroom_1(g, e) -> void:
	P.run_later(g, e)
	_beat(g, e, 0.8)
	if P.tick(g, e, "m", 2.6): _sprout(g, e, 3)

static func mushroom_2(g, e) -> void:
	P.run_later(g, e)
	_beat(g, e, 0.6)
	if P.tick(g, e, "m", 2.2): _sprout(g, e, 4)

## 박자: 지휘봉을 휘두를 때마다 한 박 뒤에 터질 자리를 보여 주고, 그 박에 터진다
static func _beat(g, e, iv: float) -> void:
	if not P.tick(g, e, "b", iv): return
	e.v.n = e.v.get("n", 0) + 1
	if e.v.n % 4 == 0: g.boss_attack(e)
	var x: float = 20.0 + g.rng.randf() * (g.W - 40.0)
	var y: float = 120.0 + g.rng.randf() * 160.0
	# 이펙트: 박자 표식은 기본 모임 빛, 터질 때는 보랏빛 포자
	g.efx("efx-gather-pink", x, y, {"sp": clampf(0.5 / iv, 0.4, 2.0)})
	P.mark(g, x, y, iv, "note:pink", func(g2, mx, my):
		g2.efx("efx-forest-spore-violet", mx, my)
		P.ring_at(g2, mx, my, 6, 50.0, g2.rng.randf(), "spore:violet"), false)

## 작은 버섯: 기체 둘레에 자라났다가(맺힘) 터진다
static func _sprout(g, e, n: int) -> void:
	var tp = g.target_for(e.x, e.y)
	for i in n:
		var a: float = g.rng.randf() * TAU
		var x: float = clamp(tp.x + cos(a) * 60.0, 12.0, g.W - 12.0)
		var y: float = clamp(tp.y + sin(a) * 60.0, 120.0, g.H - 12.0)
		# 이펙트: 작은 버섯이 자라났다가 1.3초에 퐁 터진다 (기본 모임·터짐 대신)
		g.efx("efx-forest-sprout", x, y + 8.0)
		P.mark(g, x, y, 1.3, "spore:gold", func(g2, mx, my): P.ring_at(g2, mx, my, 8, 46.0, 0.0, "spore:gold"), false)

var midbosses := [
	{"id": "beetle", "name": "갑충 기사", "title": "뿔을 세운 갑충", "color": "6aa86a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["뿔 돌진", "꺾어 돌진"],
		"phases": [func(g, e): beetle_1(g, e), func(g, e): beetle_2(g, e)]},
	{"id": "mushroom", "name": "버섯 지휘자 소녀", "title": "포자의 지휘자", "color": "e07ab0",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["포자 박자", "빠른 박자"],
		"phases": [func(g, e): mushroom_1(g, e), func(g, e): mushroom_2(g, e)]},
]
