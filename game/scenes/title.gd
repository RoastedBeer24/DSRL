# 제목 화면: 혼자 하기, 같이 하기(LAN), 설정.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Bg = preload("res://game/run/bg.gd")
const Run = preload("res://game/run/run.gd")

var app
var t := 0.0
var sel := 0
var bg
var ch
var items: Array = []

func _init(a) -> void:
	app = a
	ch = Content.character(app.save.d["char"])
	if ch == null: ch = Content.characters()[0]
	bg = Bg.new(Content.final_world(), 3)
	items = [["혼자 하기", "solo"], ["같이 하기 (LAN)", "coop"], ["설정", "settings"]]
	if not app.mobile: items.append(["끝내기", "quit"])
	app.snd.music("title")
	app.snd.duck(false)
	app.backdrop = Color("221030")
	app.queue_redraw()

func _row(i: int) -> Rect2:
	return Rect2(55, 262 + i * 30, 160, 24)

func _arrow(dir: int) -> Rect2:
	return Rect2(39, 124, 28, 52) if dir < 0 else Rect2(203, 124, 28, 52)

## 캐릭터를 바꾼다. 고른 캐릭터는 저장되고 같이 하기에서도 쓴다.
func _pick(dir: int) -> void:
	var all: Array = Content.characters()
	ch = all[posmod(all.find(ch) + dir, all.size())]
	app.save.d["char"] = ch.id
	app.save.flush()
	app.snd.play("select")

func update(dt: float) -> void:
	t += dt
	# 설정에서 초기화하고 돌아오면 저장된 캐릭터가 바뀌어 있을 수 있다
	if ch.id != app.save.d["char"] and Content.character(app.save.d["char"]) != null: ch = Content.character(app.save.d["char"])
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, items.size())
	var turn: int = inp.nav().x
	if inp.tapped(_arrow(-1)): turn = -1
	elif inp.tapped(_arrow(1)): turn = 1
	if turn != 0: _pick(turn)
	# 초상화를 누르면 캐릭터 정보창
	if inp.tapped(Rect2(71, 86, 128, 128)):
		app.snd.play("select")
		app.push(load("res://game/scenes/charinfo.gd").new(app, ch))
		return
	var go := ""
	if inp.confirm(): go = items[sel][1]
	for i in items.size():
		if inp.tapped(_row(i)):
			sel = i
			go = items[i][1]
	match go:
		"solo":
			app.snd.play("select")
			var Play = load("res://game/scenes/play.gd")
			app.replace(Play.new(app, Run.new(app, [ch], randi(), "solo", 0, [app.save.d["name"]])))
		"coop":
			app.snd.play("select")
			app.push(load("res://game/scenes/lobby.gd").new(app))
		"settings":
			app.snd.play("select")
			app.push(load("res://game/scenes/settings.gd").new(app))
		"quit": app.get_tree().quit()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	bg.draw(c, t)
	ui.text("DSRL", C.W / 2, 34, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	ui.text("차원을 꿰매는 탄막 로그라이트", C.W / 2, 64, {"size": "s", "align": "center", "color": Color("d8c8e8")})
	var por: Dictionary = app.assets.chars[ch.id].portraits
	ui.portrait(por.get("smile", por.base), 71, 86, 128, Color.WHITE, ch.color)
	ui.text("%s  %s" % [ch.title, ch.name], C.W / 2, 222, {"align": "center", "color": ch.color})
	# 초상화를 누를 수 있다는 표시
	ui.panel(186, 87, 12, 12, ch.color, Color(0.06, 0.04, 0.1, 0.85))
	ui.text("i", 192, 88, {"size": "s", "align": "center", "color": ch.color})
	var bob: float = roundf(sin(t * 5.0))
	ui.text("◀", 53 - bob, 142, {"align": "center", "color": ch.color})
	ui.text("▶", 217 + bob, 142, {"align": "center", "color": ch.color})
	ui.tex(app.assets.icons.stone, 88, 241)
	ui.text("%d" % app.save.d.stones, 102, 242, {"size": "s", "color": Color("7fe8ff")})
	ui.text("최고 %07d" % app.save.d.best, 190, 242, {"size": "s", "align": "right", "color": Color("b8a8c8")})
	for i in items.size(): ui.button(_row(i), items[i][0], i == sel)
	var help: String
	if app.inp.touch_seen: help = "끌어서 이동 · 빠르게 쓸어 대시\n두 번 눌러 버스트"
	else: help = "방향키 이동 · Ctrl 저속 · Shift 대시 · %s 버스트\n키는 설정에서 바꿀 수 있습니다" % app.inp.key_name(int(app.save.d["keys"].burst[0]))
	ui.text(help, C.W / 2, 262 + items.size() * 30 + 10, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	ui.text("빌드 %d" % app.build, C.W - 4, C.H - 13, {"size": "s", "align": "right", "color": Color("5a4a6a")})

func state() -> Dictionary:
	return {"screen": "title", "sel": sel, "char": ch.id}
