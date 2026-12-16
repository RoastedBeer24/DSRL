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
	# 대사는 폭에 맞춰 감싼다 (3줄까지 생각해 둔 자리). 아래 표·강화 목록은 대사 줄 수만큼 내려간다
	var q: String = ui.wrap(ch.quotes.win if r.won else ch.quotes.lose, C.W - 24, "s")
	ui.text(q, C.W / 2, 194, {"size": "s", "align": "center", "color": ch.color, "lh": 13})
	var top: float = 194 + (q.count("\n") + 1) * 13 + 6
	# 표: 왼쪽 이름, 오른쪽 값
	var rows := [
		["점수", "%07d" % r.score, Color.WHITE],
		["최고 점수", "새 기록!" if r.best else "%07d" % app.save.d.best, Color("ffd24a") if r.best else Color("b8a8c8")],
		["도달", "끝까지" if r.won else ("최종 구역" if r.final else "구역 %d" % (r.zone + 1)), Color.WHITE],
		["차원석", "+%d" % r.stones, Color("7fe8ff")],
		["보유 차원석", "%d" % app.save.d.stones, Color("7fe8ff")],
	]
	ui.panel(30, top, C.W - 60, rows.size() * 18 + 10)
	for i in rows.size():
		var y: float = top + 6 + i * 18
		ui.text(rows[i][0], 42, y, {"color": Color("b8a8c8")})
		ui.text(rows[i][1], C.W - 42, y, {"align": "right", "color": rows[i][2]})
	if r.picked.size() > 0:
		var py: float = top + rows.size() * 18 + 18
		ui.text("고른 강화", C.W / 2, py, {"size": "s", "align": "center", "color": Color("8ad4ff")})
		# 단추 위까지 들어가는 줄만 (넘치면 마지막 줄 끝을 …로)
		var ls: Array = _wrap_items(ui, r.picked, C.W - 40)
		var room: int = max(1, int((btn.position.y - 4 - (py + 14)) / 13))
		if ls.size() > room:
			ls = ls.slice(0, room)
			ls[room - 1] += " …"
		ui.text("\n".join(ls), C.W / 2, py + 14, {"size": "s", "align": "center", "color": Color("d8c8e8"), "lh": 13})
	ui.button(btn, "제목으로", true)

## 강화 이름을 " · " 로 잇되, 이름 가운데서는 줄을 바꾸지 않는다
func _wrap_items(ui, names: Array, w: float) -> Array:
	var out: Array = []
	var line := ""
	for n in names:
		var t: String = n if line == "" else line + " · " + n
		if line != "" and ui.width(t, "s") > w:
			out.append(line)
			t = n
		line = t
	if line != "": out.append(line)
	return out

func state() -> Dictionary:
	return {"screen": "result", "won": r.won, "score": r.score, "stones": r.stones}
