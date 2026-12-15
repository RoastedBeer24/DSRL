# 결과 화면.
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var app
var r: Dictionary
var t := 0.0
var btn := Rect2(55, 430, 160, 26)

func _init(a, res: Dictionary) -> void:
	app = a
	r = res
	app.snd.duck(false)
	app.snd.music("title" if r.won else "")
	if r.won: app.snd.play("clear")

func update(dt: float) -> void:
	t += dt
	if t > 0.8 and (app.inp.confirm() or app.inp.tapped(btn)):
		app.snd.play("select")
		app.replace(load("res://game/scenes/title.gd").new(app))

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.93)
	var ch = r.char
	ui.text("균열을 꿰맸다!" if r.won else "쓰러졌다…", C.W / 2, 22, {"size": "l", "align": "center", "color": Color("ffe46a") if r.won else Color("ff8a7a")})
	var por: Dictionary = app.assets.chars[r.get("look", ch.id)].portraits
	ui.portrait(por.get("laugh" if r.won else "sad", por.base), 71, 60, 128, Color.WHITE, ch.color)
	ui.text(ch.quotes.win if r.won else ch.quotes.lose, C.W / 2, 196, {"size": "s", "align": "center", "color": ch.color})
	# 표: 왼쪽 이름, 오른쪽 값
	var rows := [
		["점수", "%07d" % r.score, Color.WHITE],
		["최고 점수", "새 기록!" if r.best else "%07d" % app.save.d.best, Color("ffd24a") if r.best else Color("b8a8c8")],
		["도달", "끝까지" if r.won else ("최종 구역" if r.final else "구역 %d" % (r.zone + 1)), Color.WHITE],
		["차원석", "+%d" % r.stones, Color("7fe8ff")],
		["보유 차원석", "%d" % app.save.d.stones, Color("7fe8ff")],
	]
	ui.panel(30, 218, C.W - 60, rows.size() * 20 + 12)
	for i in rows.size():
		var y := 226 + i * 20
		ui.text(rows[i][0], 42, y, {"color": Color("b8a8c8")})
		ui.text(rows[i][1], C.W - 42, y, {"align": "right", "color": rows[i][2]})
	if r.picked.size() > 0:
		ui.text("고른 강화", C.W / 2, 344, {"size": "s", "align": "center", "color": Color("8ad4ff")})
		ui.text(ui.wrap(" · ".join(r.picked), C.W - 40, "s"), C.W / 2, 358, {"size": "s", "align": "center", "color": Color("d8c8e8"), "lh": 13})
	ui.button(btn, "제목으로", true)

func state() -> Dictionary:
	return {"screen": "result", "won": r.won, "score": r.score, "stones": r.stones}
