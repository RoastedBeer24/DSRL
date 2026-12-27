# 세계별 배경: 비스듬히 내려다본 지형 지도(assets/bg/<세계>-a·-b.png, 540×1920 = 화면 270×960, 세로로 이어진다) 위로 옅은 구름과 입자가 흐른다.
# a 는 구역에 들어설 때, b 는 보스가 나온 뒤의 시간대 (stage 를 0 → 1 로 바꾸면 서서히 넘어간다).
# 구역 보스가 나올 때는 그 보스의 맵(assets/bg/boss-<보스 id>-a.png)이 위에서부터 땅에 붙어 내려와 이어진다.
# 보스 맵은 구역 맵과 바닥·길이 같은 자리에 있어서 같은 위치로 겹치면 땅이 그대로 이어진다.
# 지도가 없는 세계는 뭉게구름 두 겹(fx/dsrl/strip-clouds.js). 색은 세계 파일의 bg 네 가지를 쓴다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

const CLOUDS = preload("res://assets/fx/strip-clouds.png")   # 여섯 송이가 세로로 한 줄씩 (2배 밀도, 송이마다 256×96)
const CELL := Vector2(256, 96)

var cols: Array = []
var far: Array = []     # {x, y, s: 화면 크기 배율, k: 몇 번째 송이, f: 좌우 뒤집기, a}
var near: Array = []
var stars: Array = []
var motes: Array = []
var maps: Array = []       # [a, b] 지형 지도 (없으면 빈 배열, 히든 구역은 a 하나)
var late := false          # 중간보스를 지났나 (시간대가 b 로 넘어간다)
var mid := false
var stage := 0.0           # 0 = a, 1 = b
const MAP_H := 960.0
const MAP_SPD := 22.0      # 지형이 흐르는 빠르기 px/s (임시값)
const STAGE_T := 2.5       # 시간대가 넘어가는 시간 초 (임시값)
# 보스 맵으로 이어지기 (모두 임시값)
const RUSH_SPD := 440.0    # 보스 맵으로 들어설 때의 빠르기 px/s
const RUSH_ACC := 900.0    # 거기까지 빨라지는 정도 px/s²
const BOSS_SPD := 11.0     # 보스전 동안 흐르는 빠르기 px/s
const SEAM := 120.0        # 두 맵이 섞이는 폭 px
const MARK_Y := 200.0      # 다 들어섰을 때 보스 문양이 놓이는 화면 높이 (문양은 지도에서 480px 마다)
var boss_map: Texture2D = null
var cover := false         # 보스 맵으로 들어서는 중이거나 들어섰다
var ran := 0.0             # 들어서기 시작한 뒤 흐른 거리
var goal := 0.0            # 멈춰 설 때까지의 거리
var pos := 0.0             # 지형이 흐른 거리
var spd := MAP_SPD
var last_t := -1.0

## late_: 처음부터 보스가 나온 뒤의 시간대로 (최종보스가 연 차원, 도감 미리보기)
## boss_id: 처음부터 그 보스의 맵으로 (도감 미리보기)
func _init(world, seed_ := 1, late_ := false, boss_id := "") -> void:
	set_boss(boss_id)
	if boss_map: cover = true; ran = 1e6; spd = BOSS_SPD
	if late_: late = true; stage = 1.0
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + hash(world.id)
	for h in world.bg: cols.append(Color(h))
	var mp := "res://assets/bg/%s-%s.png"
	if ResourceLoader.exists(mp % [world.id, "a"]):
		maps = [load(mp % [world.id, "a"])]
		if ResourceLoader.exists(mp % [world.id, "b"]): maps.append(load(mp % [world.id, "b"]))
	_clouds(far, r, 9, 0.42, 0.62, 0.62)
	_clouds(near, r, 6, 0.6, 0.95, 0.6)
	for i in 40: stars.append(Vector2(r.randi() % C.W, r.randi() % C.H))
	for i in 16: motes.append({"x": r.randf() * C.W, "y": r.randf() * C.H, "sp": 30.0 + r.randf() * 50.0, "w": r.randf() * TAU, "s": 2 if r.randf() < 0.3 else 1})

## 이 구역의 보스를 알려 둔다 (맵이 있으면 미리 불러 둔다)
func set_boss(id: String) -> void:
	var p := "res://assets/bg/boss-%s-a.png" % id
	boss_map = load(p) if id != "" and ResourceLoader.exists(p) else null

# 세로로 고르게 나눈 칸마다 한 송이씩 (한쪽에 몰리지 않게)
func _clouds(to: Array, r: RandomNumberGenerator, n: int, s0: float, s1: float, al: float) -> void:
	for i in n:
		to.append({"x": r.randf() * C.W, "y": (i + r.randf() * 0.8) * C.H / n, "s": lerpf(s0, s1, r.randf()), "k": r.randi() % 6, "f": r.randf() < 0.5, "a": al * lerpf(0.8, 1.0, r.randf())})

func _layer(c: CanvasItem, cl: Array, y: float, col: Color, a: float) -> void:
	for q in cl:
		var sz: Vector2 = CELL * q.s
		var py: float = fposmod(q.y + y, C.H + sz.y) - sz.y
		var src := Rect2(0, q.k * CELL.y, CELL.x, CELL.y)
		var x: float = roundf(q.x - sz.x / 2.0)
		if q.f: src = Rect2(0, src.position.y, -CELL.x, CELL.y)
		c.draw_texture_rect_region(CLOUDS, Rect2(Vector2(x, py), sz), src, Color(col, q.a * a))

## a: 덮어 그릴 때의 불투명도 (최종보스가 연 차원이 배경에 스며들 때)
func draw(c: CanvasItem, t: float, a := 1.0) -> void:
	if not maps.is_empty():
		_flow(t)
		var seam: float = ran - SEAM   # 이 위로는 보스 맵만 보인다
		if not cover or seam < C.H:
			_map(c, maps[0], a)
			if stage > 0.0 and maps.size() > 1: _map(c, maps[1], a * stage)
		if cover:
			_map(c, boss_map, a, 0.0, seam)
			if seam < C.H:
				# 경계는 가로 줄마다 옅어지게 섞고, 옅은 구름 띠를 얹는다
				for i in int(SEAM / 2.0):
					var k: float = 1.0 - (i + 0.5) * 2.0 / SEAM
					_map(c, boss_map, a * k * k * (3.0 - 2.0 * k), seam + i * 2.0, seam + i * 2.0 + 2.0)
				for i in 5:
					var sz: Vector2 = CELL * (0.75 + 0.12 * (i % 3))
					c.draw_texture_rect_region(CLOUDS, Rect2(Vector2(i * 62.0 - 70.0, seam + SEAM * 0.5 - sz.y / 2.0 + (i % 2) * 26.0 - 13.0), sz), Rect2(0, i * CELL.y, CELL.x, CELL.y), Color(cols[2] * 1.05, 0.42 * a))
		_layer(c, near, t * 58.0, cols[2] * 1.05, a * 0.16)
		_motes(c, t, a)
		return
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(cols[0], a))
	for q in stars: c.draw_rect(Rect2(q.x, fmod(q.y + t * 10.0, C.H), 1, 1), Color(cols[2], a))
	_layer(c, far, t * 10.0, cols[1] * 1.12, a)
	_layer(c, near, t * 26.0, cols[2] * 1.05, a)
	_motes(c, t, a)

## 진행에 맞춰 시간대를 넘기고 보스 맵으로 들어선다. 단계(phase)만 보므로 코옵 게스트도 똑같이 넘어간다
func follow(phase: String, dt: float) -> void:
	if phase == "mid": mid = true
	elif mid or phase in ["warn", "boss", "clear"]: late = true
	if late: stage = move_toward(stage, 1.0, dt / STAGE_T)
	if boss_map and not cover and phase in ["warn", "boss"]:
		cover = true
		ran = 0.0
		# 화면을 다 덮은 뒤, 보스 문양이 MARK_Y 에 오는 자리에서 멈춰 선다
		var full: float = C.H + SEAM
		goal = full + fposmod(MARK_Y - 240.0 - (pos + full), 480.0)

## 지형이 흐른 거리를 쌓는다 (t 가 멈추면 같이 멈춘다)
func _flow(t: float) -> void:
	if last_t < 0.0: pos = t * MAP_SPD
	var dt: float = clampf(t - last_t, 0.0, 0.1) if last_t >= 0.0 else 0.0
	last_t = t
	if cover: spd = move_toward(spd, clampf((goal - ran) * 3.2, BOSS_SPD, RUSH_SPD), RUSH_ACC * dt) if ran < goal else BOSS_SPD
	pos += spd * dt
	ran += spd * dt

## y0~y1: 화면에서 그릴 높이
func _map(c: CanvasItem, tex: Texture2D, a: float, y0 := 0.0, y1 := float(C.H)) -> void:
	var y: float = floorf(fmod(pos, MAP_H) * 2.0) / 2.0
	y0 = maxf(y0, 0.0); y1 = minf(y1, C.H)
	for k in 2:
		var top: float = y - MAP_H * k
		var u0: float = maxf(y0, top); var u1: float = minf(y1, top + MAP_H)
		if u1 <= u0: continue
		c.draw_texture_rect_region(tex, Rect2(0, u0, C.W, u1 - u0), Rect2(0, (u0 - top) * 2.0, C.W * 2.0, (u1 - u0) * 2.0), Color(1, 1, 1, a))

func _motes(c: CanvasItem, t: float, a: float) -> void:
	var mc: Color = cols[3]
	mc.a = 0.55 * a
	for m in motes:
		c.draw_rect(Rect2(floor(fposmod(m.x + sin(t * 1.3 + m.w) * 8.0, C.W)), floor(fmod(m.y + t * m.sp, C.H)), m.s, m.s), mc)
