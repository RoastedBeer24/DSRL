# 세로 목록 넘기기: 끌기(놓으면 미끄러진다)·휠·키. 장면이 갖고 update 를 부른 뒤 y 를 쓴다.
extends RefCounted

var y := 0.0          # 지금 자리
var goal := 0.0       # 휠·키로 옮길 목표
var vel := 0.0
var _ptr := {}

## step: 키로 옮길 양 (휠은 여기서 더한다)
func update(inp, dt: float, view: Rect2, total: float, step := 0.0) -> void:
	var ms: float = maxf(0.0, total - view.size.y)
	for id in inp.pointers:
		var p: Dictionary = inp.pointers[id]
		if not _ptr.has(id):
			if view.has_point(p.start): _ptr[id] = p.pos.y
			continue
		var d: float = p.pos.y - _ptr[id]
		y -= d
		if dt > 0.0: vel = lerpf(vel, -d / dt, 0.5)
		_ptr[id] = p.pos.y
	for id in _ptr.keys():
		if not inp.pointers.has(id): _ptr.erase(id)
	if not _ptr.is_empty():
		y = clampf(y, 0.0, ms)
		goal = y
	elif absf(vel) > 20.0:
		y = clampf(y + vel * dt, 0.0, ms)
		vel *= exp(-5.0 * dt)
		goal = y
	else: vel = 0.0
	step += inp.wheel * 40.0
	if step != 0.0:
		vel = 0.0
		goal = goal + step
	goal = clampf(goal, 0.0, ms)
	if _ptr.is_empty() and vel == 0.0: y = lerpf(y, goal, 1.0 - exp(-14.0 * dt))

## y0~y0+h 줄이 보이게 목표를 옮긴다
func show(y0: float, h: float, view: Rect2) -> void:
	vel = 0.0
	if y0 < goal: goal = y0
	elif y0 + h > goal + view.size.y: goal = y0 + h - view.size.y

func reset() -> void:
	y = 0.0; goal = 0.0; vel = 0.0

func draw_bar(c: CanvasItem, view: Rect2, total: float) -> void:
	if total <= view.size.y: return
	c.draw_rect(Rect2(view.end.x - 4, view.position.y, 2, view.size.y), Color(0.25, 0.2, 0.35))
	var th: float = maxf(16.0, view.size.y * view.size.y / total)
	c.draw_rect(Rect2(view.end.x - 4, view.position.y + (view.size.y - th) * clampf(y / (total - view.size.y), 0.0, 1.0), 2, th), Color("ffd24a"))
