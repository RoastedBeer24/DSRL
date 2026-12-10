# 세계별 배경: 코드로 그린 구름 두 겹과 흩날리는 입자. 세계 파일의 bg 색 네 가지를 쓴다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var cols: Array = []
var far: ImageTexture
var near: ImageTexture
var motes: Array = []

func _init(world, seed_ := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_ * 31 + hash(world.id)
	for h in world.bg: cols.append(Color(h))
	var a := Image.create(C.W, C.H, false, Image.FORMAT_RGBA8)
	_clouds(a, r, 7, [18.0, 26.0], [5.0, 6.0], 60.0, 14.0, cols[1])
	for i in 40: a.set_pixel(r.randi() % C.W, r.randi() % C.H, cols[2])
	far = ImageTexture.create_from_image(a)
	var b := Image.create(C.W, C.H, false, Image.FORMAT_RGBA8)
	_clouds(b, r, 5, [12.0, 22.0], [3.0, 5.0], 50.0, 10.0, cols[2])
	near = ImageTexture.create_from_image(b)
	for i in 16: motes.append({"x": r.randf() * C.W, "y": r.randf() * C.H, "sp": 30.0 + r.randf() * 50.0, "w": r.randf() * TAU, "s": 2 if r.randf() < 0.3 else 1})

func _clouds(im: Image, r: RandomNumberGenerator, n: int, rx: Array, ry: Array, sx: float, sy: float, col: Color) -> void:
	for i in n:
		var cx := r.randf() * C.W
		var cy := r.randf() * C.H
		for k in 4: _ell(im, cx + (r.randf() - 0.5) * sx, cy + (r.randf() - 0.5) * sy, rx[0] + r.randf() * rx[1], ry[0] + r.randf() * ry[1], col)

# 위아래가 이어지도록 세로로 감아서 찍는다
func _ell(im: Image, cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	for j in range(int(floor(cy - ry)), int(cy + ry) + 1):
		var v := (j + 0.5 - cy) / ry
		var hw := int(rx * sqrt(max(0.0, 1.0 - v * v)))
		if hw <= 0: continue
		var y := posmod(j, C.H)
		for x in range(max(0, int(round(cx - hw))), min(C.W, int(round(cx + hw)))): im.set_pixel(x, y, col)

## a: 덮어 그릴 때의 불투명도 (최종보스가 연 차원이 배경에 스며들 때)
func draw(c: CanvasItem, t: float, a := 1.0) -> void:
	c.draw_rect(Rect2(0, 0, C.W, C.H), Color(cols[0], a))
	for l in [[far, 10.0], [near, 26.0]]:
		var y := float(int(fmod(t * l[1], C.H)))
		c.draw_texture(l[0], Vector2(0, y), Color(1, 1, 1, a))
		c.draw_texture(l[0], Vector2(0, y - C.H), Color(1, 1, 1, a))
	var mc: Color = cols[3]
	mc.a = 0.55 * a
	for m in motes:
		c.draw_rect(Rect2(floor(fposmod(m.x + sin(t * 1.3 + m.w) * 8.0, C.W)), floor(fmod(m.y + t * m.sp, C.H)), m.s, m.s), mc)
