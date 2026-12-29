# 일시정지 메뉴. 코옵에서는 방장이 열면 둘 다 멈추고, 게스트가 열면 게임은 멈추지 않는다 (메뉴만 열린다).
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Owned = preload("res://game/scenes/owned.gd")
const Lab = preload("res://game/content/lab.gd")

var app
var play
var sel := 0
var items := [["계속하기", "resume"], ["설정", "settings"], ["그만두기", "quit"]]
var confirm_quit := false
var confirm_again := false

func _init(a, p) -> void:
	app = a
	play = p
	if not play.coop or host(): app.snd.duck(true)
	if host(): play.send_pause(true)
	if play.can_restart(): items.insert(1, ["다시 시작", "again"])
	if not play.g.lab.is_empty():   # 시험장
		items.insert(1, ["처음부터 다시 재기", "remeasure"])
		items.insert(2, ["카드·캐릭터 바꾸기", "lab"])

## 코옵의 방장: 게임을 멈출 수 있다
func host() -> bool:
	return play.coop and play.g.mode == "host"

## 코옵 게스트처럼 메뉴가 떠 있어도 게임이 도는가
func live() -> bool:
	return play.coop and not host()

func _row(i: int) -> Rect2:
	return Rect2(55, 190 + i * 30, 160, 26)

## 보유 카드가 시작하는 높이
func _own_y() -> float:
	return _row(items.size() - 1).end.y + 12.0

func update(dt: float) -> void:
	if live():
		play.tick(dt, play.IDLE)
		app.buttons_on = false
		if app.scenes[-1] != self: return     # 그사이 강화·결과 화면으로 넘어갔다
		if play.host_paused:   # 방장이 멈췄다: 게스트 메뉴는 닫는다 (멈춘 동안 설정을 열 수 없다)
			app.pop()
			return
	var inp = app.inp
	if Owned.tap(app, play.g.me, _own_y(), (func(dt2): play.tick(dt2, play.IDLE)) if live() else null): return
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
			if host(): play.send_pause(false)
			app.pop()
		"settings":
			var st = load("res://game/scenes/settings.gd").new(app)
			# 코옵에서는 설정을 보는 동안에도 게임이 돌아야 한다
			if live(): st.under = func(dt2): play.tick(dt2, play.IDLE)
			app.push(st)
		"remeasure":
			app.snd.duck(false)
			Lab.reset(play.g)
			app.pop()
		"lab":
			app.snd.duck(false)
			play.leave()
			app.replace(load("res://game/scenes/title.gd").new(app))
			app.push(load("res://game/scenes/lab.gd").new(app))
		"again":
			if not confirm_again:
				confirm_again = true
				items[sel][0] = "정말 다시 시작"
			else:
				app.snd.duck(false)
				play.leave()
				play.restart(app, play.g.me.def.id, play.g.depth, play.g.rush)
		"quit":
			if not confirm_quit:
				confirm_quit = true
				items[sel][0] = "정말 그만두기"
			else:
				app.snd.duck(false)
				if play.g.deep_n > 0 and not play.coop:   # 더 깊은 균열: 이미 끝까지 간 판이라 결과 화면으로
					play.close_run()
					return
				play.leave()
				app.net.close()
				app.replace(load("res://game/scenes/title.gd").new(app))

func draw(_c: CanvasItem) -> void:
	var ui = app.ui
	ui.dim(0.6)
	ui.text("메뉴" if live() else "일시정지", C.W / 2, 130, {"size": "l", "align": "center"})
	if live(): ui.text("방장만 게임을 멈출 수 있습니다", C.W / 2, 164, {"size": "s", "align": "center", "color": Color("ffb8a0")})
	elif host(): ui.text("상대 화면도 함께 멈춥니다", C.W / 2, 164, {"size": "s", "align": "center", "color": Color("ffb8a0")})
	for i in items.size(): ui.button(_row(i), items[i][0], i == sel)
	Owned.draw(ui, play.g.me, _own_y())
