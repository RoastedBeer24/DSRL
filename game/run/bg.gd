# 세계별 배경: 뭉게구름 두 겹(fx/dsrl/strip-clouds.js)과 흩날리는 입자. 세계 파일의 bg 색 네 가지를 쓴다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

const CLOUDS = preload("res://assets/fx/strip-clouds.png")   # 여섯 송이가 세로로 한 줄씩 (2배 밀도, 송이마다 256×96)
const CELL := Vector2(256, 96)

var cols: Array = []
var far: Array = []     # {x, y, s: 화면 크기 배율, k: 몇 번째 송이, f: 좌우 뒤집기, a}
var near: Array = []
var stars: Array = []
var motes: Array = []

func _init(world, seed_ := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + hash(world.id)
	for h in world.bg: cols.append(Color(h))
	_clouds(far, r, 9, 0.42, 0.62, 0.62)
	_clouds(near, r, 6, 0.6, 0.95, 0.6)
	for i in 40: stars.append(Vector2(r.randi() % C.W, r.randi() % C.H))
	for i in 16: motes.append({"x": r.randf() * C.W, "y": r.randf() * C.H, "sp": 30.0 + r.randf() * 50.0, "w": r.randf() * TAU, "s": 2 if r.randf() < 0.3 else 1})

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
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(cols[0], a))
	for q in stars: c.draw_rect(Rect2(q.x, fmod(q.y + t * 10.0, C.H), 1, 1), Color(cols[2], a))
	_layer(c, far, t * 10.0, cols[1] * 1.12, a)
	_layer(c, near, t * 26.0, cols[2] * 1.05, a)
	var mc: Color = cols[3]
	mc.a = 0.55 * a
	for m in motes:
		c.draw_rect(Rect2(floor(fposmod(m.x + sin(t * 1.3 + m.w) * 8.0, C.W)), floor(fmod(m.y + t * m.sp, C.H)), m.s, m.s), mc)
