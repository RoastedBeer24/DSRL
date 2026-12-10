# 캐릭터 정보창. 제목 화면에서 초상화를 누르면 뜬다. 닫기 버튼, 바깥 누르기, Esc 로 닫는다.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var app
var ch
var box := Rect2(10, 24, C.W - 20, 432)
var close_btn := Rect2(85, 420, 100, 24)

func _init(a, character) -> void:
	app = a
	ch = character

func update(_dt: float) -> void:
	var inp = app.inp
	var out := false
	for t in inp.taps:
		if not box.has_point(t): out = true
	if inp.back() or inp.confirm() or inp.tapped(close_btn) or out:
		app.snd.play("select")
		app.pop()

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.8)
	ui.panel(box.position.x, box.position.y, box.size.x, box.size.y, ch.color, Color(0.06, 0.04, 0.1, 0.97))
	var por: Dictionary = app.assets.chars[ch.id].portraits
	ui.portrait(por.base, 18, 32, 96, Color.WHITE, ch.color)
	var x := 122.0
	ui.text(ch.title, x, 34, {"size": "s", "color": Color("d8c8e8")})
	ui.text(ch.name, x, 46, {"size": "l", "color": ch.color})
	ui.text("출신  " + ch.info.world, x, 78, {"size": "s", "color": Color("b8a8c8")})
	var s: Dictionary = ch.stats
	ui.text("체력  %d" % s.max_hp, x, 92, {"size": "s"})
	_bar(x, 106, "이동", s.speed, 170.0)
	_bar(x, 118, "저속", s.focus_speed, 80.0)
	var y := 136.0
	var intro: String = ui.wrap(ch.info.intro, box.size.x - 20, "s")
	ui.text(intro, 20, y, {"size": "s", "color": Color("e8dcf0")})
	y += (intro.count("\n") + 1) * 13 + 6
	var tr: String = ui.wrap("▶ " + ch.info.trait, box.size.x - 20, "s")
	ui.text(tr, 20, y, {"size": "s", "color": Color("ffe9a0")})
	y += (tr.count("\n") + 1) * 13 + 8
	for sk in ch.info.skills:
		ui.text(sk[0], 20, y, {"size": "s", "color": ch.color})
		y += 13
		var d: String = ui.wrap(sk[1], box.size.x - 30, "s")
		ui.text(d, 28, y, {"size": "s"})
		y += (d.count("\n") + 1) * 13 + 5
	ui.button(close_btn, "닫기", true, {"size": "s"})

## 능력치 막대: 이름, 값, 막대가 가득 찼을 때의 값
func _bar(x: float, y: float, label: String, v: float, full: float) -> void:
	var ui = app.ui
	ui.text(label, x, y, {"size": "s", "color": Color("b8a8c8")})
	var w := 100.0
	app.ui.c.draw_rect(Rect2(x + 28, y + 4, w, 4), Color(0.2, 0.15, 0.3))
	app.ui.c.draw_rect(Rect2(x + 28, y + 4, roundf(w * clamp(v / full, 0.0, 1.0)), 4), ch.color)
