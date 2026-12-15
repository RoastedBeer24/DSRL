# 용암 용의 둥지: 화산 속 용의 둥지 하늘. 보스는 화룡의 딸 이그나 (수치·패턴은 초안)
extends RefCounted

const P = preload("res://game/run/patterns.gd")

var id := "dragon"
var name := "용암 용의 둥지 하늘"
var final := false
var music := "world-dragon"
var bg := ["1e0806", "3a100a", "5a1c0e", "ffb050"]
var enemies := {
	"a": {"spr": "salamander", "hp": 9.0, "r": 6.0, "score": 100, "fire": func(g, e):
		if P.tick(g, e, "a", 1.8 / g.diff): g.shoot(e.x, e.y, P.aim(g, e), 122.0, "flame:orange")},
	"b": {"spr": "magma", "hp": 58.0, "r": 10.0, "score": 400, "fire": func(g, e):
		if P.tick(g, e, "a", 2.2): P.ring(g, e, 10 + 2 * g.zone, 36.0, e.t, "big:orange", {"acc": 1.0, "max": 110.0})},
	"c": {"spr": "scaleknight", "hp": 20.0, "r": 8.0, "score": 200,
		"fire": func(g, e):
			if P.tick(g, e, "a", 1.9): P.fan(g, e, P.aim(g, e), 3, 0.5, 108.0, "rice:red", {"bounce": 1}),
		"death": func(g, e): P.ring(g, e, 6, 72.0, 0.4, "flame:orange")},
}

const COL := "ff7a2e"

# ── 화염 숨결: 고개를 한쪽에서 반대쪽으로 돌리며 불길을 내뿜는다. 내뿜는 쪽이 번갈아 바뀌고 사이에 숨을 고른다
static func breath(g, e, dur: float, rest: float, arc: float, iv: float, sp: float, kind: String) -> void:
	var cyc: float = dur + rest
	var k: int = int(e.pt / cyc)
	var t: float = fmod(e.pt, cyc)
	if t > dur: return
	if t < g.dt * 1.5:
		g.boss_attack(e)
		# 이펙트: 내뿜는 동안 입가에서 불길이 일렁인다 (보스를 따라간다)
		g.efx("efx-dragon-maw", 0.0, 6.0, {"follow": e.id, "dur": dur, "a": 0.9, "sc": 1.3})
	if P.tick(g, e, "br", iv):
		var s: float = -1.0 if k % 2 == 0 else 1.0
		var a: float = P.DOWN + s * arc * (1.0 - 2.0 * t / dur)
		g.shoot(e.x, e.y + 6.0, a, sp, kind)

# ── 운석: 하늘에서 떨어져 내려 정한 자리에서 터진다 (떨어지는 동안 보이는 것이 예고)
static func meteor(g, tx: float, ty: float, n: int) -> void:
	var t := 1.3
	g.shoot(tx, -6.0, P.DOWN, (ty + 6.0) / t, "big:orange", {"fuse": t, "on_fuse": func(g2, b):
		g2.efx("efx-dragon-blast", b.x, b.y)   # 이펙트: 운석이 터진다
		P.ring_at(g2, b.x, b.y, n, 64.0, g2.rng.randf() * TAU, "flame:orange")})

## 용암에서 솟는 불기둥 (용암 수면에서 위로)
static func pillar(g, x: float) -> void:
	g.beam(x, g.floor_y() + 6.0, -P.DOWN, {"warn": 0.85, "life": 0.45, "width": 12.0, "len": 230.0, "color": COL, "style": "fire"})

## 양옆에서 조여 오는 불의 벽
static func walls(g, sp: float, life: float, style := "fire", col := COL) -> void:
	for sx in [-1.0, 1.0]:
		var x: float = 6.0 if sx < 0 else g.W - 6.0
		g.beam(x, -10.0, P.DOWN, {"warn": 0.8, "life": life, "width": 14.0, "len": 520.0, "vx": -sx * sp, "color": col, "style": style})

var boss := {
	"id": "igna", "name": "이그나", "title": "화룡의 딸", "color": COL, "music": "boss-igna",
	# 페이즈별 체력: 기대 화력(C.BOSS_REF_DPS)으로 그 페이즈를 버티는 초. 패턴이 두세 바퀴 돌 만큼 (임시값)
	"phase_t": [20, 24, 30], "r": 16.0, "score": 5000,
	"phase_names": ["화염 숨결", "용암 분화", "외로운 불꽃"],
	# 구역 겹 (2구역 +1, 3구역 +2): 용의 발톱, 화룡의 그림자
	"layers": [func(g, e): igna_claw(g, e), func(g, e): igna_flyover(g, e)],
	"lava": [1],      # 이 페이즈에서는 아래에서 용암이 차올라 내려갈 수 있는 곳이 줄어든다
	"lava_h": 130.0,
	"phases": [
		# 1) 좌우를 번갈아 쓸어 가는 화염 숨결 + 벽에 한 번 튕기는 비늘
		func(g, e):
			breath(g, e, 1.8, 1.0, 1.05, 0.075, 118.0, "flame:orange")
			if P.tick(g, e, "b", 2.2): P.fan(g, e, P.aim(g, e), 4, 1.3, 92.0, "rice:red", {"bounce": 1}),
		# 2) 용암 분화 (용암이 차오른다): 기체 근처로 떨어지는 운석 + 용암에서 솟는 불기둥
		func(g, e):
			if P.tick(g, e, "m", 1.5):
				g.boss_attack(e)
				var tp = g.target_for(e.x, e.y)
				var tx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 90.0, 20.0, g.W - 20.0)
				meteor(g, tx, clamp(tp.y - 50.0 - g.rng.randf() * 40.0, 130.0, g.floor_y() - 40.0), 10)
			if P.tick(g, e, "p", 2.3):
				var tp2 = g.target_for(e.x, e.y)
				var x1: float = clamp(tp2.x, 10.0, g.W - 10.0)
				var x2: float = clamp(tp2.x + (70.0 if g.rng.randf() < 0.5 else -70.0), 10.0, g.W - 10.0)
				pillar(g, x1)
				pillar(g, x2)
				e.v.pe = e.pt + 0.85      # 이펙트: 불기둥이 솟는 순간 용암이 분출한다
				e.v.px = [x1, x2]
			if e.v.has("pe") and e.pt >= e.v.pe:
				e.v.erase("pe")
				for x in e.v.px: g.efx("efx-dragon-erupt", x, g.floor_y() - 4.0, {"sc": 1.4})
			if P.tick(g, e, "r", 1.3): P.ring(g, e, 12, 54.0, e.t, "flame:gold"),
		# 3) 외로운 불꽃: 양옆 불의 벽이 조여 오는 동안 도는 불꽃 나선. 체력이 바닥나면 두 갈래 나선 + 운석
		func(g, e):
			var low: bool = e.hp / e.mx < 0.12
			e.v.pos = Vector2(g.W / 2, 92.0)
			if not low and P.tick(g, e, "w", 5.0):
				g.boss_attack(e)
				walls(g, 22.0, 3.0)
			if P.tick(g, e, "s", 0.13 if not low else 0.11):
				e.v.a = e.v.get("a", 0.0) + (0.37 if not low else 0.29)
				g.shoot(e.x, e.y, e.v.a, 76.0, "flame:gold")
				if low: g.shoot(e.x, e.y, e.v.a + PI, 76.0, "flame:orange")
			if low and P.tick(g, e, "m", 2.2):
				var tp = g.target_for(e.x, e.y)
				meteor(g, clamp(tp.x, 20.0, g.W - 20.0), clamp(tp.y - 70.0, 140.0, 380.0), 8),
	],
}

# 최종보스 니힐이 이 세계의 차원을 열었을 때 쓰는 힘 (페이즈 2~4 중 하나에 무작위로). 세계를 추가하면 함께 만든다
var nihil := {
	"name": "용암 용의 둥지",
	"phase": func(g, e):
		# 기체 둘레로 쏟아지는 운석
		if P.tick(g, e, "d1", 1.2):
			var tp = g.target_for(e.x, e.y)
			meteor(g, clamp(tp.x + (g.rng.randf() - 0.5) * 120.0, 20.0, g.W - 20.0), clamp(tp.y - 40.0 - g.rng.randf() * 60.0, 130.0, 400.0), 9),
}

# ══ 중간보스: 구역 중간에 둘 중 하나가 나온다. 이야기·전용 곡 없음 (수치·패턴은 초안)
# 화산 거북 수인: 연기 표식 자리로 용암이 떨어지고, 몸을 말아 굴러간다
static func turtle_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "m", 1.7):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		for k in 2:
			meteor(g, clamp(tp.x + (g.rng.randf() - 0.5) * 110.0, 20.0, g.W - 20.0), clamp(tp.y - 30.0 - g.rng.randf() * 50.0, 140.0, g.H - 40.0), 8)
	if P.tick(g, e, "r", 5.5): _roll(g, e)

static func turtle_2(g, e) -> void:
	P.run_later(g, e)
	# 연쇄 분화: 기체 쪽으로 한 칸씩 다가오는 분화 표식
	if P.tick(g, e, "c", 3.2):
		g.boss_attack(e)
		var tp = g.target_for(e.x, e.y)
		var a: float = atan2(tp.y - e.y, tp.x - e.x)
		for k in 5:
			var d: float = 70.0 + k * 50.0
			var x: float = clamp(e.x + cos(a) * d, 12.0, g.W - 12.0)
			var y: float = clamp(e.y + sin(a) * d, 100.0, g.H - 12.0)
			P.later(g, e, k * 0.3, func(g2, _e2):
				# 이펙트: 빛이 모였다가 그 자리에서 용암이 분출한다 (기본 터짐 대신)
				g2.efx("efx-gather-orange", x, y, {"sp": 0.5 / 0.8})
				P.mark(g2, x, y, 0.8, "flame:orange", func(g3, mx, my):
					g3.efx("efx-dragon-erupt", mx, my + 6.0, {"sc": 0.8})
					P.ring_at(g3, mx, my, 8, 56.0, k * 0.4, "flame:orange"), false))
	if P.tick(g, e, "r", 6.0): _roll(g, e)
	if P.tick(g, e, "f", 1.6): P.fan(g, e, P.aim(g, e), 3, 0.4, 100.0, "big:orange")

## 구르기: 반대쪽 끝으로 굴러가며 뒤에 느린 바위를 남긴다 (다음 자리가 표식)
static func _roll(g, e) -> void:
	var x: float = 40.0 if e.x > g.W / 2 else g.W - 40.0
	P.mark(g, x, e.y, 0.8, "big:orange", func(_g2, _x, _y): pass)
	P.later(g, e, 0.8, func(_g2, e2):
		e2.v.pos = Vector2(x, e2.y)
		e2.v.move_k = 2.5)
	for k in 6:
		P.later(g, e, 0.9 + k * 0.22, func(g2, e2):
			g2.efx("efx-dragon-ash", e2.x, e2.y + 10.0, {"a": 0.7})   # 이펙트: 구르며 화산재가 인다
			g2.shoot(e2.x, e2.y + 8.0, P.DOWN + (g2.rng.randf() - 0.5) * 0.6, 44.0, "big:orange"))

# 불사조 수인: 빛나는 깃털이 맺혔다가 부채로, 다시 타오르는 고리
static func phoenix_1(g, e) -> void:
	P.run_later(g, e)
	if P.tick(g, e, "f", 1.8):
		g.boss_attack(e)
		g.efx("efx-dragon-wings", 0.0, 0.0, {"follow": e.id})   # 이펙트: 불꽃 날개를 펼친다 (기본 모임 빛 대신)
		P.charged_fan(g, e, P.aim(g, e), 9, 1.3, 104.0, "flame:gold", 0.5, {"no_fx": true})
	# 재생의 고리: 퍼지다 멈춰 맺힌 뒤 기체를 향해 다시 출발
	if P.tick(g, e, "r", 2.6): P.ring(g, e, 12, 80.0, e.t, "flame:orange", {"halt": 0.7, "hold": 0.6, "halt_aim": true})

static func phoenix_2(g, e) -> void:
	P.run_later(g, e)
	# 불꽃 자취: 날아다니며 지나간 자리에 불씨를 남긴다 (잠시 멈췄다 기체를 노린다)
	if P.tick(g, e, "mv", 2.2): e.v.pos = Vector2(40.0 + g.rng.randf() * (g.W - 80.0), 60.0 + g.rng.randf() * 60.0)
	if P.tick(g, e, "t", 0.18): g.shoot(e.x, e.y, P.DOWN, 20.0, "flame:red", {"halt": 0.3, "hold": 1.0, "halt_aim": true, "ghost": 0.3})
	if P.tick(g, e, "f", 2.2):
		g.boss_attack(e)
		g.efx("efx-dragon-wings", 0.0, 0.0, {"follow": e.id})   # 이펙트: 불꽃 날개
		P.charged_fan(g, e, P.aim(g, e), 7, 1.0, 110.0, "flame:gold", 0.5, {"no_fx": true})

# ══ 구역에 따른 패턴 겹: 깊은 구역에서 나오면 페이즈 패턴 위에 함께 돈다 (docs/ARCHITECTURE.md '구역에 따른 패턴 겹')
# 겹은 자기 타이머·이름("L…")만 쓰고 e.v.pos 를 건드리지 않는다. 바닥 패턴(체력 12% 아래) 중에는 쉰다
const LY := {"claw": 4.4, "flyover": 6.2, "boulder": 4.8, "rebirth": 5.0}   # 겹 주기(초, 임시값)

## 이그나 겹 1 · 용의 발톱: 기체 곁을 비스듬히 긋는 발톱 자국 셋(34px 간격 예고선) → 가는 불꽃 광선.
## 기체는 처음에 두 자국 사이에 있다. 기울기는 매번 좌우가 바뀐다
static func igna_claw(g, e) -> void:
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1c", LY.claw): return
	e.v.L1s = -e.v.get("L1s", 1.0)
	var a: float = P.DOWN + e.v.L1s * (0.62 + g.rng.randf() * 0.25)
	var dir := Vector2.from_angle(a)
	var nrm := Vector2(-dir.y, dir.x)
	var tp = g.target_for(e.x, e.y)
	var c: Vector2 = Vector2(tp.x, tp.y) + nrm * (17.0 + (g.rng.randf() - 0.5) * 18.0) * (1.0 if g.rng.randf() < 0.5 else -1.0)
	for k in 3:
		var m: Vector2 = c + nrm * (k - 1) * 34.0
		var s0: Vector2 = m - dir * 320.0
		g.beam(s0.x, s0.y, a, {"warn": 0.95, "life": 0.3, "width": 7.0, "len": 640.0, "color": "ffb050"})
	# 이펙트: 발톱 자국이 할퀴어지는 자리에 불티 (보기용)
	g.efx("efx-layer-igna-claw", c.x, c.y, {"rot": a, "sp": 1.0})

## 이그나 겹 2 · 화룡의 그림자: 기체 위로 가로 예고선(날아갈 길)이 깜빡인 뒤, 그 줄을 한쪽 끝에서 다른 끝으로 훑으며 불씨가 떨어진다.
## 떨어지지 않는 틈(54px)이 기체 근처에 하나 있다. 방향은 번갈아 바뀐다
static func igna_flyover(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L2f", LY.flyover): return
	e.v.L2d = -e.v.get("L2d", 1.0)
	var ltr: bool = e.v.L2d > 0.0
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y - 76.0, 130.0, g.floor_y() - 80.0)
	var gx: float = clamp(tp.x + (g.rng.randf() - 0.5) * 80.0, 30.0, g.W - 30.0)
	P.warn_line(g, -4.0 if ltr else g.W + 4.0, y, 0.0 if ltr else PI, 1.0, 10.0, "ffb050", g.W + 8.0)
	g.efx("efx-gather-gold", gx, y, {"sp": 0.5})   # 이펙트: 틈 자리에 금빛 (불씨가 떨어지지 않는 곳)
	for k in 14:
		var x: float = 10.0 + k * 19.2
		if not ltr: x = g.W - x
		if abs(x - gx) < 27.0: continue
		P.later(g, e, 1.0 + k * 0.07, func(g2, _e2):
			if k % 3 == 0: g2.efx("efx-dragon-ash", x, y, {"a": 0.8})   # 이펙트: 지나간 자리에 재가 흩날린다
			g2.shoot(x, y, P.DOWN, 34.0, "flame:red", {"acc": 1.6, "max": 150.0}))
	g.efx("efx-layer-igna-shadow", -20.0 if ltr else g.W + 20.0, y, {"flip": not ltr})   # 이펙트: 날개 그림자가 줄을 따라 날아간다

## 화산 거북 수인 겹 · 튕기는 바위: 양옆 벽을 향한 굴러갈 길(예고 띠) → 벽에 두 번 튕기며 내려오는 바위 둘
static func turtle_boulder(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1b", LY.boulder): return
	var ex: float = e.x
	var ey: float = e.y
	var tilt: float = 0.85 + g.rng.randf() * 0.25
	for s in [-1.0, 1.0]:
		var a: float = P.DOWN + s * tilt
		var ln: float = ((g.W - 4.0 - ex) if s > 0.0 else (ex - 4.0)) / sin(tilt)
		P.warn_line(g, ex, ey, a, 0.8, 14.0, "d86a30", ln)
		P.later(g, e, 0.8, func(g2, _e2):
			g2.efx("efx-dragon-ash", ex, ey + 8.0, {"a": 0.8})   # 이펙트: 바위가 굴러 나가며 재
			g2.shoot(ex, ey, a, 104.0, "big:orange", {"bounce": 2}))

## 불사조 수인 겹 · 재 속의 부활: 기체 위쪽 가로줄에 재 무더기 넷이 쌓이고(맺힘) 1.1초 뒤 불새로 깨어나 기체를 노려 세 갈래
static func phoenix_rebirth(g, e) -> void:
	P.run_later(g, e)
	if e.hp / e.mx < 0.12: return
	if not P.tick(g, e, "L1r", LY.rebirth): return
	var tp = g.target_for(e.x, e.y)
	var y: float = clamp(tp.y - 96.0, 130.0, g.H - 90.0)
	var x0: float = 34.0 + g.rng.randf() * 24.0
	for k in 4:
		var x: float = x0 + k * 66.0
		if Vector2(x - tp.x, y - tp.y).length() < 50.0: continue
		g.efx("efx-dragon-ash", x, y + 4.0, {"a": 0.9})   # 이펙트: 재가 쌓인다
		P.mark(g, x, y, 1.1 + k * 0.12, "flame:red", func(g2, mx, my):
			g2.efx("efx-dragon-wings", mx, my, {"sc": 0.6})   # 이펙트: 재에서 불새가 날개를 편다
			var p = g2.target_for(mx, my)
			var aa: float = atan2(p.y - my, p.x - mx)
			for j in 3: g2.shoot(mx, my, aa + (j - 1) * 0.26, 92.0, "flame:gold"), false)

var midbosses := [
	{"id": "turtle", "name": "화산 거북 수인", "title": "등에 화산을 진 거북", "color": "d86a30",
		"phase_t": [20, 24], "r": 13.0, "score": 2000, "phase_names": ["화산탄", "연쇄 분화"],
		"layers": [func(g, e): turtle_boulder(g, e)],
		"phases": [func(g, e): turtle_1(g, e), func(g, e): turtle_2(g, e)]},
	{"id": "phoenix", "name": "불사조 수인", "title": "다시 타오르는 날개", "color": "ff8a40",
		"phase_t": [20, 24], "r": 12.0, "score": 2000, "phase_names": ["타오르는 깃털", "불꽃 자취"],
		"layers": [func(g, e): phoenix_rebirth(g, e)],
		"phases": [func(g, e): phoenix_1(g, e), func(g, e): phoenix_2(g, e)]},
]
