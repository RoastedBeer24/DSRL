# 일시정지 메뉴. 코옵에서는 게임이 멈추지 않는다 (메뉴만 열린다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")

var app
var play
var sel := 0
var items := [["계속하기", "resume"], ["설정", "settings"], ["그만두기", "quit"]]
var confirm_quit := false

func _init(a, p) -> void:
	app = a
	play = p
	if not play.coop: app.snd.duck(true)

func _row(i: int) -> Rect2:
	return Rect2(55, 210 + i * 32, 160, 26)

func update(dt: float) -> void:
	if play.coop:
		play.tick(dt, play.IDLE)
		app.buttons_on = false
		if app.scenes[-1] != self: return     # 그사이 강화·결과 화면으로 넘어갔다
	var inp = app.inp
	sel = posmod(sel + inp.nav().y, items.size())
	var go := ""
	if inp.confirm(): go = items[sel][1]
	if inp.back() or inp.hit("pause"): go = "resume"
	for i in items.size():
		if inp.tapped(_row(i)):
			sel = i
			go = items[i][1]
	match go:
		"resume":
			app.snd.duck(false)
			app.pop()
		"settings":
			var st = load("res://game/scenes/settings.gd").new(app)
			# 코옵에서는 설정을 보는 동안에도 게임이 돌아야 한다
			if play.coop: st.under = func(dt2): play.tick(dt2, play.IDLE)
			app.push(st)
		"quit":
			if not confirm_quit:
				confirm_quit = true
				items[2][0] = "정말 그만두기"
			else:
				app.snd.duck(false)
				play.leave()
				app.net.close()
				app.replace(load("res://game/scenes/title.gd").new(app))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.6)
	ui.text("메뉴" if play.coop else "일시정지", C.W / 2, 150, {"size": "l", "align": "center"})
	if play.coop: ui.text("같이 하는 중에는 멈추지 않습니다", C.W / 2, 182, {"size": "s", "align": "center", "color": Color("ffb8a0")})
	for i in items.size(): ui.button(_row(i), items[i][0], i == sel)
