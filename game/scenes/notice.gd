# 한 줄 알림. 누르면 제목으로 돌아간다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
var app
var msg := ""
var btn := Rect2(55, 260, 160, 26)

func _init(a, m: String) -> void:
	app = a
	msg = m
	app.snd.music("")

func update(_dt: float) -> void:
	if app.inp.confirm() or app.inp.back() or app.inp.tapped(btn):
		app.replace(load("res://game/scenes/title.gd").new(app))

func draw(_c: CanvasItem) -> void:
	app.ui.text(app.ui.wrap(msg, C.W - 40), C.W / 2, 200, {"align": "center"})
	app.ui.button(btn, "제목으로", true)
