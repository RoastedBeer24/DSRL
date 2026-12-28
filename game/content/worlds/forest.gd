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
	# 버섯 지휘자가 박자에 맞춰 돋우는 꼬마 버섯 (졸개. 잡으면 터지지 않는다). 웨이브에는 나오지 않는다
	"sprout": {"spr": "mushling", "hp": 20.0, "r": 6.0, "score": 100, "fire": func(g, e): sprout_tick(g, e)},
	# 멜리사의 일벌 근위병 (졸개. 쏴서 잡을 수 있고 몸에 닿으면 맞는다). 움직임·돌격은 melissa.gd 의 _bee_step,
	# 그림은 멜리사 그리기(melissa-bee). 적 그림 skadiwolf 는 투명한 자리표
	"mlbee": {"nohome": true, "spr": "skadiwolf", "hp": 28.0, "r": 7.0, "score": 100, "death": func(g, e): g.efx("melissa-beepop", e.x, e.y, {"a": 1.0})},
}

const COL := "6fc46a"
const SEASONS := [
	{"name": "봄", "color": "ffb0d0"},
	{"name": "여름", "color": "8af06a"},
	{"name": "가을", "color": "ffa040"},
	{"name": "겨울", "color": "c8f0ff"},
]

# ── 꽃잎 고리: 퍼졌다가 멈춰서 흩날리며 떨어진다 (멈춘 순간 방향을 아래로 바꾼다)
# 꽃잎 수치: 떨어지는 빠르기, 흔들림 폭, 꽃잎마다 다른 흔들림 빠르기 범위 (부호도 반반이라 좌우로 엇갈려 흩날린다)
const PETAL := {"fall_sp": 58.0, "wa": 0.7, "wf_lo": 2.0, "wf_hi": 3.2}

static func petal_ring(g, e, n: int, kind: String) -> void:
	e.v.pr = e.v.get("pr", 0) + 1
	var tag: String = "pr%d" % (e.v.pr % 4)
	var off: float = e.t * 0.7
	for i in n:
		# 흔들림(wf)을 꽃잎마다 달리해 떨어지면서 고리가 흩어진다 (퍼지는 동안은 wa 가 0 이라 쓰이지 않는다)
		var wf: float = (PETAL.wf_lo + g.rng.randf() * (PETAL.wf_hi - PETAL.wf_lo)) * (1.0 if i % 2 == 0 else -1.0)
		g.shoot(e.x, e.y, off + float(i) / n * TAU, 62.0, kind, {"acc": -1.2, "max": 0.0, "wf": wf, "tag": tag})
	g.efx("efx-forest-petals", e.x, e.y, {"sc": 1.3})   # 이펙트: 꽃잎 회오리
	e.v["fall_" + tag] = e.pt + 1.2

static func petal_fall(g, e) -> void:
	for i in 4:
		var tag: String = "pr%d" % i
		var k: String = "fall_" + tag
		if e.v.has(k) and e.pt >= e.v[k]:
			e.v.erase(k)
			g.morph(tag, {"ang": P.DOWN, "sp": PETAL.fall_sp, "acc": 0.0, "wa": PETAL.wa, "ntag": ""})

# ── 포자: 멈춰서 부풀었다(깜빡이며 커진다) 터진다
static func spores(g, e) -> void:
	g.boss_attack(e)
	var a: float = P.aim(g, e)
	# 다섯 포자가 같은 각도로 터진다 (틈이 줄지어 열려 덩굴 반대편에서도 빠질 길이 읽힌다)
	var ra: float = g.rng.randf() * TAU
	for i in 5:
		g.shoot(e.x, e.y, a + (i - 2) * 0.42, 74.0 + (i % 2) * 18.0, "spore:violet", {"halt": 0.9, "hold": 9.0,
			"tag": "spore", "fuse": 2.3, "on_fuse": func(g2, b):
				g2.efx("efx-forest-spore", b.x, b.y)   # 이펙트: 포자가 퐁 터진다
				P.ring_at(g2, b.x, b.y, 8, 58.0, ra, "spore:gold", {"ghost": 0.12})})
	e.v.sw = e.pt + 1.6

## 덩굴 벽: 화면 왼쪽이나 오른쪽 절반을 막는다 (싹이 먼저 돋아 어느 쪽인지 알려 준다)
static func vine_half(g, left: bool) -> void:
	var w: float = g.W / 2.0 - 14.0
	var x: float = w / 2.0 if left else g.W - w / 2.0
	# 이펙트: 막힐 쪽 위에서 뿌리가 뚫고 내려온다 (예고를 돕는다)
	for k in 3: g.efx("efx-forest-roots", x + (k - 1) * w * 0.32, 26.0, {"rot": PI, "sc": 1.2})
	# 예고 1.5초(어두운 숲에서 벽 깊숙이 있어도 빠져나갈 시간), 막는 시간 1.5초
	g.beam(x, -10.0, P.DOWN, {"warn": 1.5, "life": 1.5, "width": w, "len": 520.0, "color": COL, "style": "vine"})

# ── 심도 강화 (g.deep. 임시값)
# 강화 1 겹치는 계절: 계절이 바뀐 뒤 ov 초 동안 앞 계절의 끝과 다음 계절의 처음이 반씩 섞인다(둘 다 half 배 성기게). 바뀌기 tell 초 전에 다음 계절의 회오리가 작게 먼저 분다
#    봄 고리 ring 장, 겨울 고리 fr_n 개씩, 겨울의 끝(봄 첫머리)에 남는 서리 고리 fr_tail 개
# 강화 2 옮겨 가는 덩굴: 세 칸 가운데 두 칸을 막고(한 칸 w 폭, 빈 곳은 늘 118), on 초 뒤 빈 칸이 옆 칸으로 옮겨 간다. 새 빈 칸이 열리고 both 초 뒤에 앞 빈 칸이 막힌다. 주기 iv, 포자 주기 s_iv
const FD := {"ov": 1.3, "tell": 0.9, "half": 2.0, "ring": 8, "fr_n": 17, "fr_tail": 12,
	"w": 76.0, "warn": 1.5, "on": 1.2, "both": 0.8, "on2": 1.1, "iv": 7.4, "s_iv": 3.0}

## 덩굴 벽 한 칸 (예고 1.5초 뒤 life 초)
static func vine_cell(g, x0: float, life: float) -> void:
	var x: float = x0 + FD.w / 2.0
	for k in 2: g.efx("efx-forest-roots", x + (k - 0.5) * 36.0, 26.0, {"rot": PI, "sc": 1.1})   # 이펙트: 막힐 칸 위에서 뿌리가 뚫고 내려온다 (예고)
	g.beam(x, -10.0, P.DOWN, {"warn": FD.warn, "life": life, "width": FD.w, "len": 520.0, "color": COL, "style": "vine"})

## 옮겨 가는 덩굴 (강화 2): 빈 칸 f(0 왼쪽, 1 가운데, 2 오른쪽) → 옆 칸. 두 때에 모두 막히는 칸은 벽 하나가 이어서 선다
static func vine_shift(g, e) -> void:
	P.run_later(g, e)
	if not P.tick(g, e, "v", FD.iv): return
	var f: int = e.v.get("vf", g.rng.randi() % 3)
	var n: int = 1 if f != 1 else (0 if g.rng.randf() < 0.5 else 2)
	e.v.vf = n
	var rt: float = g.W - FD.w
	var both_left: bool = f == 2 or n == 2          # 왼쪽 끝 칸이 내내 막히나 (아니면 오른쪽 끝 칸)
	var inner: float = FD.w if both_left else rt - FD.w   # 가운데가 막힐 때의 칸 (막힌 끝 칸에 붙는다)
	var outer: float = rt if both_left else 0.0
	vine_cell(g, 0.0 if both_left else rt, FD.on + FD.both + FD.on2)
	vine_cell(g, outer if f == 1 else inner, FD.on)
	P.later(g, e, FD.on + FD.both, func(g2, _e2): vine_cell(g2, inner if f == 1 else outer, FD.on2))

## 뿌리: 아래에서 솟는 덩굴 광선
static func root(g, x: float) -> void:
	g.beam(x, g.H + 6.0, -P.DOWN, {"warn": 0.9, "life": 0.5, "width": 12.0, "len": 300.0, "color": COL, "style": "vine"})

# ── 사계: 계절마다 4초씩 (화면 글자로 알리지 않는다)
static func seasons(g, e) -> void:
	var s: int = int(e.pt / 4.0) % 4
	# 심도 강화 1: 바뀐 직후에는 앞 계절이 남아 섞이고(m 배 성기게), 바뀌기 전에 다음 계절의 바람이 먼저 분다
	var dp: int = g.deep(e)
	var u: float = fmod(e.pt, 4.0)
	var mix: bool = dp >= 1 and e.pt >= 4.0 and u < FD.ov
	var m: float = FD.half if mix else 1.0
	if dp >= 1 and u >= 4.0 - FD.tell and e.v.get("pre", -1) != s:
		e.v.pre = s
		var nx: int = (s + 1) % 4
		for sx in [-1.0, 1.0]: g.efx(["efx-forest-petals", "efx-forest-leaves", "efx-forest-maple", "efx-forest-frost"][nx], e.x + sx * 34.0, e.y - 6.0, {"sc": 0.9})
	if s != e.v.get("sea", -1):
		e.v.sea = s
		# 이펙트: 계절이 바뀌면 그 계절 빛깔의 회오리 (봄 꽃잎·여름 잎·가을 단풍·겨울 서리)
		g.efx(["efx-forest-petals", "efx-forest-leaves", "efx-forest-maple", "efx-forest-frost"][s], e.x, e.y, {"sc": 1.6})
		if s == 3:
			# 겨울: 얼어붙은 고리가 멈췄다가 곧게 떨어진다
			g.boss_attack(e)
			var fn: int = 20 if dp < 1 else FD.fr_n
			P.ring(g, e, fn, 70.0, g.rng.randf() * TAU, "crystal:cyan", {"acc": -1.6, "max": 0.0, "tag": "frost"})
			P.ring(g, e, fn, 46.0, g.rng.randf() * TAU, "crystal:cyan", {"acc": -1.6, "max": 0.0, "tag": "frost"})
			e.v.fr = e.pt + 1.7
		elif s == 0 and mix:   # 강화 1: 겨울의 끝에 남은 서리
			P.ring(g, e, FD.fr_tail, 58.0, g.rng.randf() * TAU, "crystal:cyan", {"acc": -1.6, "max": 0.0, "tag": "frost"})
			e.v.fr = e.pt + 1.7
	if mix:
		match s:
			1: if P.tick(g, e, "sp", 1.1): petal_ring(g, e, FD.ring, "petal:pink")
			2: if P.tick(g, e, "su", 0.09 * m): g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 96.0 + g.rng.randf() * 20.0, "leaf:green")
			3: if P.tick(g, e, "au", 0.16 * m): g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 58.0, "leaf:orange", {"wa": 0.6, "wf": 2.2 + g.rng.randf()})
	match s:
		0:   # 봄: 꽃잎 고리
			if P.tick(g, e, "sp", 1.1): petal_ring(g, e, 14 if not mix else FD.ring, "petal:pink")
		1:   # 여름: 곧게 쏟아지는 잎 비
			if P.tick(g, e, "su", 0.09 * m): g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 96.0 + g.rng.randf() * 20.0, "leaf:green")
		2:   # 가을: 흔들리며 내려앉는 단풍
			if P.tick(g, e, "au", 0.16 * m): g.shoot(8.0 + g.rng.randf() * (g.W - 16.0), -4.0, P.DOWN, 58.0, "leaf:orange", {"wa": 0.6, "wf": 2.2 + g.rng.randf()})
	if e.v.has("fr") and e.pt >= e.v.fr:
		e.v.erase("fr")
		g.morph("frost", {"ang": P.DOWN, "sp": 12.0, "acc": 1.6, "max": 96.0, "ntag": ""})

var boss := {
	"id": "silva", "name": "실바", "title": "세계수의 정령", "color": COL, "music": "boss-silva",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 26, 32], "r": 15.0, "score": 5000,
	"phase_names": ["꽃바람", "포자와 덩굴", "사계"],
	# 구역 겹 (2구역 +1, 3구역 +2): 민들레 홀씨, 나이테
	"layers": [func(g, e): silva_dandelion(g, e), func(g, e): silva_rings(g, e)],
	"phases": [
		# 1) 꽃바람: 퍼졌다가 흩날리며 떨어지는 꽃잎 고리 + 조준한 금빛 꽃잎
		func(g, e):
			if P.tick(g, e, "r", 2.0):   # 고리 12장, 2초마다 (16장·1.6초는 화면에 고리가 대여섯 겹 쌓였다)
				e.v.k = e.v.get("k", 0) + 1
				petal_ring(g, e, 12, "petal:pink")
			petal_fall(g, e)
			if P.tick(g, e, "f", 1.9):
				g.boss_attack(e)
				P.fan(g, e, P.aim(g, e), 3, 0.3, 120.0, "petal:gold"),
		# 2) 포자와 덩굴: 멈춰 부풀다 터지는 포자 + 왼쪽·오른쪽 절반을 번갈아 막는 덩굴 벽
		func(g, e):
			var dp: int = g.deep(e)
			if P.tick(g, e, "s", 2.4 if dp < 2 else FD.s_iv): spores(g, e)
			if e.v.has("sw") and e.pt >= e.v.sw:
				e.v.erase("sw")
				g.morph("spore", {"blink": 0.7})
			if dp >= 2: vine_shift(g, e)   # 심도 강화 2: 세 칸 가운데 두 칸을 막으며 옮겨 간다
			elif P.tick(g, e, "v", 4.6):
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

# 두 번째 구역 보스: 꿀벌 여왕 멜리사 (실바와 구역마다 무작위로 번갈아 나온다)
var more_bosses := [preload("res://game/content/worlds/melissa.gd").new().boss]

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
	# 포자 고리 (사용자: 난잡하게 퍼져 헷갈림): 1.4초 12발 물결 0.3 → 2.2초 9발 물결 0.12 (임시값)
	if P.tick(g, e, "w", 2.2): P.ring(g, e, 9, 56.0, e.t, "spore:gold", {"wa": 0.12, "wf": 8.0})

static func beetle_2(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "c", 4.2): _charge(g, e, true)
	if P.tick(g, e, "w", 1.9): P.ring(g, e, 10, 58.0, e.t, "spore:gold", {"wa": 0.12, "wf": 8.0})   # 1.2초 14발 → 1.9초 10발 (임시값)

const CHARGE_W := 32.0   # 갑충 기사 돌진 예고 폭 (임시값)

## 돌진: 예고선 0.9초 → 그 끝으로 빠르게 돌진하며 잎을 남기고 → 제자리로. turn 이면 한 번 꺾는다
static func _charge(g, e, turn: bool) -> void:
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var p0 := Vector2(e.x, e.y)
	# 기체를 겨눈 선을 따라 더 멀리(1.35배) 나가고, 화면 아래쪽(400)까지 들어온다 (사용자 요청. 수치는 임시값)
	var aim := Vector2(tp.x, tp.y - 40.0) - p0
	var p1 := p0 + aim * 1.35
	p1 = Vector2(clamp(p1.x, 30.0, g.W - 30.0), clamp(p1.y, 150.0, 400.0))
	# 예고 띠는 실제로 닿는 폭(몸 24 + 기체 판정)보다 조금 넓게, 멎는 자리 너머까지. 멎는 자리는 몸이 다 들어올 때까지 남긴다
	var d1: Vector2 = (p1 - p0).normalized()
	P.warn_line(g, p0.x, p0.y, d1.angle(), 0.9, CHARGE_W, "6fc46a", (p1 - p0).length() + CHARGE_W / 2.0)
	P.warn_line(g, p1.x - d1.x * CHARGE_W / 2.0, p1.y - d1.y * CHARGE_W / 2.0, d1.angle(), 1.4, CHARGE_W, "6fc46a", CHARGE_W)
	var p2 := Vector2(g.W - p1.x, clamp(p1.y - 95.0, 130.0, 360.0))
	if turn: P.warn_line(g, p1.x, p1.y, (p2 - p1).angle(), 1.4, CHARGE_W, "6fc46a", (p2 - p1).length() + CHARGE_W / 2.0)
	g.efx("efx-gather-green", 0.0, 10.0, {"follow": e.id, "sp": 0.5 / 0.9, "sc": 1.3})   # 이펙트: 뿔에 힘이 모인다 (돌진 예고)
	P.later(g, e, 0.9, func(g2, e2):
		g2.efx("efx-forest-leaves", e2.x, e2.y)   # 이펙트: 돌진하며 잎이 흩날린다
		e2.v.pos = p1
		e2.v.move_k = 8.0)
	P.later(g, e, 1.25, func(g2, _e2):
		g2.efx("efx-forest-roots", p1.x, p1.y + 12.0, {"sc": 1.2})   # 이펙트: 돌진이 멎는 자리에서 땅이 갈라진다
		g2.shake = maxf(g2.shake, 0.3))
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

## 박자: 지휘봉을 휘두를 때마다 한 박 뒤에 터질 자리를 보여 주고, 그 박에 터진다 (기체 바로 곁은 피한다)
static func _beat(g, e, iv: float) -> void:
	if not P.tick(g, e, "b", iv): return
	e.v.n = e.v.get("n", 0) + 1
	if e.v.n % 4 == 0: g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var x: float = 20.0 + g.rng.randf() * (g.W - 40.0)
	var y: float = 120.0 + g.rng.randf() * 160.0
	if Vector2(x - tp.x, y - tp.y).length() < 48.0: x = fposmod(x + g.W / 2.0 - 20.0, g.W - 40.0) + 20.0
	# 이펙트: 박자 표식은 기본 모임 빛, 터질 때는 보랏빛 포자
	g.efx("efx-gather-pink", x, y, {"sp": clampf(0.5 / iv, 0.4, 2.0)})
	P.mark(g, x, y, iv, "note:pink", func(g2, mx, my):
		g2.efx("efx-forest-spore-violet", mx, my)
		P.ring_at(g2, mx, my, 6, 50.0, g2.rng.randf(), "spore:violet", {"ghost": 0.12}), false)

# 꼬마 버섯 (졸개): 지휘봉 끝이 가리킨 자리에 돋아나 네 박(SPR.burst 초)을 센 뒤 포자로 터진다. 그 전에 잡으면 터지지 않는다
const SPR := {"burst": 3.4, "warn": 0.9, "max": 6, "dist": 74.0}   # 임시값 (체력은 enemies.sprout)

## 꼬마 버섯 n 개: 기체 둘레(조금 떨어진 곳)에 돋운다. 화면에 SPR.max 개까지
static func _sprout(g, e, n: int) -> void:
	var have := 0
	for f in g.foes:
		if not f.dead and not f.boss and f.key == "sprout": have += 1
	n = mini(n, SPR.max - have)
	if n <= 0 or not g.summon_ok(): return
	g.boss_attack(e)
	var tp = g.target_for(e.x, e.y)
	var rot: float = g.rng.randf() * TAU
	for i in n:
		var a: float = rot + float(i) / n * TAU
		var x: float = clamp(tp.x + cos(a) * SPR.dist, 12.0, g.W - 12.0)
		var y: float = clamp(tp.y + sin(a) * SPR.dist * 0.8, 120.0, g.H * 0.66)
		if Vector2(x - tp.x, y - tp.y).length() < 44.0:   # 화면 끝에 눌려 기체 곁에 돋으면 반대편으로
			x = clamp(tp.x - cos(a) * 74.0, 12.0, g.W - 12.0)
			y = clamp(tp.y - absf(sin(a)) * 60.0 - 30.0, 110.0, g.H * 0.66)
		g.efx("efx-forest-sprout", x, y + 6.0)   # 이펙트: 땅을 뚫고 버섯이 돋는다
		var f = g.spawn_enemy("sprout", x, y, "hold", "forest")
		f.v = {"by": y, "life": SPR.burst + 0.1}

## 꼬마 버섯의 한 걸음 (호스트): 박자마다 몸을 떨고, 터지기 전 분홍 빛이 모였다가(예고) 포자 고리로 터진다
static func sprout_tick(g, e) -> void:
	if e.t >= SPR.burst - SPR.warn and not e.v.has("w"):
		e.v.w = true
		g.efx("efx-gather-pink", 0.0, 0.0, {"follow": e.id, "sp": 0.5 / SPR.warn})   # 이펙트: 터지기 직전 포자가 차오른다
	if e.t >= SPR.burst and not e.v.has("pop"):
		e.v.pop = true
		e.v.life = 0.0
		g.efx("efx-forest-spore-violet", e.x, e.y)   # 이펙트: 포자로 터진다
		P.ring_at(g, e.x, e.y, 8, 46.0, g.rng.randf() * TAU, "spore:gold", {"ghost": 0.12})

# ══ 구역에 따른 패턴 겹: 깊은 구역에서 나오면 페이즈 패턴 위에 함께 돈다 (docs/ARCHITECTURE.md '구역에 따른 패턴 겹')
# 겹은 자기 타이머·이름("L…")만 쓰고 e.v.pos 를 건드리지 않는다. 바닥 패턴(체력 12% 아래) 중에는 쉰다
const LY := {"dandelion": 6.4, "rings": 7.8, "thorn": 4.6, "mycel": 5.0}   # 겹 주기(초, 임시값)

## 실바 겹 1 · 민들레 홀씨: 흐린 솜털 공이 기체 위쪽 자리로 떠가 멈추고, 깜빡이다 터지며 홀씨가 흔들흔들 흩날려 내려온다
static func silva_dandelion(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1d", LY.dandelion): return
	var tp = g.target_for(e.x, e.y)
	var tx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 110.0, 30.0, g.W - 30.0)
	# 덩굴 벽 페이즈(2): 홀씨는 덩굴이 막는 쪽 위에 띄운다. 열린 쪽에 홀씨까지 내리면 빠질 곳이 없다
	if e.phase == 1 and e.v.has("side"): tx = g.W * (0.25 if e.v.side else 0.75)
	var ty: float = clamp(tp.y - 130.0, 120.0, g.H - 160.0)
	var d := Vector2(tx - e.x, ty - e.y)
	# 1초 동안 감속하며 날아가 자리에 멈춘다. 날아가는 동안은 흐리고 맞지 않는다
	g.shoot(e.x, e.y, d.angle(), d.length() * 1.7, "big:green", {"acc": -1.7, "max": 0.0, "ghost": 1.0, "tag": "L1d",
		"fuse": 1.7, "on_fuse": func(g2, b):
			g2.efx("efx-layer-silva-dandelion", b.x, b.y)   # 이펙트: 솜털 공이 터지며 홀씨가 퍼진다
			for i in 9:
				g2.shoot(b.x, b.y, P.DOWN + (float(i) / 8.0 - 0.5) * 2.4, 30.0 + (i % 3) * 6.0, "spore:gold", {"wa": 0.5, "wf": 1.8 + (i % 4) * 0.3})})
	P.later(g, e, 1.2, func(g2, _e2): g2.morph("L1d", {"blink": 0.5}))

## 실바 겹 2 · 나이테: 화면 위 한쪽 모서리에 빛이 모인 뒤 금빛 꽃잎 고리 셋이 퍼지다 멈춰 나이테처럼 겹친다.
## 고리마다 틈이 하나씩 있고 틈은 고리마다 조금씩 돌아 있다. 잠시 뒤 다시 퍼져 나간다
static func silva_rings(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	# 사계(3페이즈)의 여름·가을에는 쉰다: 잎 비·단풍과 섞여 나이테의 틈이 안 읽힌다. 때가 와도 겨울까지 기다린다
	var busy: bool = e.phase == 2 and e.v.get("sea", -1) in [1, 2]
	if busy and e.cd.get("L2r", LY.rings * 0.6) - g.dt <= 0.0: return
	if not P.tick(g, e, "L2r", LY.rings): return
	e.v.L2s = -e.v.get("L2s", 1.0)
	var c := Vector2(g.W / 2.0 + e.v.L2s * 92.0, 110.0)
	var tp = g.target_for(e.x, e.y)
	var ga: float = atan2(tp.y - c.y, tp.x - c.x) + (g.rng.randf() - 0.5) * 0.6
	var rot: float = 0.32 if g.rng.randf() < 0.5 else -0.32
	g.efx("efx-gather-gold", c.x, c.y, {"sp": 0.6})   # 이펙트: 나무의 기운이 모인다
	P.later(g, e, 0.85, func(g2, _e2):
		g2.efx("efx-forest-leaves", c.x, c.y, {"sc": 1.4})   # 이펙트: 잎이 소용돌이친다
		for r in 3:
			var gap: float = ga + r * rot
			for i in 16:
				var a: float = float(i) / 16.0 * TAU + r * 0.2
				if abs(angle_difference(a, gap)) < 0.36: continue
				# 금빛 꽃잎 (잎 비 leaf:green 과 구분)
				g2.shoot(c.x, c.y, a, 44.0 + r * 15.0, "petal:gold", {"halt": 1.1, "hold": 0.9}))

## 갑충 기사 겹 · 가시덤불: 화면 아래 두 곳에서 뿌리가 꿈틀대고(표식) 1초 뒤 덤불이 솟아 위로 잎을 뿜는다
static func beetle_thorn(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1t", LY.thorn): return
	var tp = g.target_for(e.x, e.y)
	for s in [-1.0, 1.0]:
		var x: float = clamp(tp.x + s * (58.0 + g.rng.randf() * 30.0), 16.0, g.W - 16.0)
		if abs(x - tp.x) < 40.0: continue
		g.efx("efx-forest-sprout", x, g.H - 6.0, {"sc": 1.2})   # 이펙트: 덤불 싹이 돋는다
		P.mark(g, x, g.H - 14.0, 1.0, "leaf:green", func(g2, mx, my):
			g2.efx("efx-forest-roots", mx, g2.H - 2.0, {"sc": 1.1})   # 이펙트: 덤불이 솟는다
			for j in 5: g2.shoot(mx, my, -P.DOWN + (j - 2) * 0.16, 100.0 - abs(j - 2) * 8.0, "leaf:green"), false)

## 버섯 지휘자 소녀 겹 · 균사 줄: 기체를 사이에 둔 두 자리에 버섯이 돋고, 둘을 잇는 균사(예고선)가 1.1초 뒤 빛줄기가 된다. 끝의 버섯은 포자로 터진다
static func mushroom_mycel(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1m", LY.mycel): return
	var tp = g.target_for(e.x, e.y)
	var a: float = g.rng.randf() * PI
	var dv := Vector2.from_angle(a) * 72.0
	var p1 := Vector2(clamp(tp.x + dv.x, 12.0, g.W - 12.0), clamp(tp.y + dv.y, 120.0, g.H - 12.0))
	var p2 := Vector2(clamp(tp.x - dv.x, 12.0, g.W - 12.0), clamp(tp.y - dv.y, 120.0, g.H - 12.0))
	g.beam(p1.x, p1.y, (p2 - p1).angle(), {"warn": 1.1, "life": 0.4, "width": 6.0, "len": (p2 - p1).length(), "color": "e07ab0"})
	for q in [p1, p2]:
		g.efx("efx-forest-sprout", q.x, q.y + 8.0)   # 이펙트: 버섯이 돋는다
		P.mark(g, q.x, q.y, 1.1, "spore:violet", func(g2, mx, my): g2.efx("efx-forest-spore-violet", mx, my), false)

var midbosses := [
	{"id": "beetle", "name": "갑충 기사", "title": "뿔을 세운 갑충", "color": "6aa86a",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["뿔 돌진", "꺾어 돌진"],
		"layers": [func(g, e): beetle_thorn(g, e)],
		"phases": [func(g, e): beetle_1(g, e), func(g, e): beetle_2(g, e)]},
	{"id": "mushroom", "name": "버섯 지휘자 소녀", "title": "포자의 지휘자", "color": "e07ab0",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["포자 박자", "빠른 박자"],
		"layers": [func(g, e): mushroom_mycel(g, e)],
		"phases": [func(g, e): mushroom_1(g, e), func(g, e): mushroom_2(g, e)]},
]
