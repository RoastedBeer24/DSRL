# 제목 화면: 혼자 하기, 같이 하기(LAN), 보스 도감, 상점, 설정.
extends RefCounted

const C = preload("res://game/core/cfg.gd")
const Content = preload("res://game/content/index.gd")
const Bg = preload("res://game/run/bg.gd")
const Run = preload("res://game/run/run.gd")
const Shop = preload("res://game/content/shop.gd")

var app
var t := 0.0
var sel := 0
var bg
var ch
var items: Array = []
var msg := ""
var msg_t := 0.0
var buy := false          # 해금: 한 번 더 누르면 산다

func _init(a) -> void:
	app = a
	ch = Content.character(app.save.d["char"])
	if ch == null: ch = Content.characters()[0]
	bg = Bg.new(Content.final_world(), 3)
	items = [["혼자 하기", "solo"], ["같이 하기 (LAN)", "coop"], ["보스 도감", "codex"], ["상점", "shop"], ["설정", "settings"]]
	if not app.mobile: items.append(["끝내기", "quit"])
	app.snd.music("title")
	app.snd.duck(false)
	app.backdrop = Color("221030")
	app.queue_redraw()

## 메뉴 줄. 줄이 여섯 개(PC: 끝내기까지)면 간격을 조금 줄여 아래 안내 글자 자리를 남긴다
func _row(i: int) -> Rect2:
	return Rect2(55, 262 + i * (30 if items.size() <= 5 else 27), 160, 24)

func _arrow(dir: int) -> Rect2:
	return Rect2(39, 124, 28, 52) if dir < 0 else Rect2(203, 124, 28, 52)

## 캐릭터를 바꾼다. 고른 캐릭터는 저장되고 같이 하기에서도 쓴다.
func _pick(dir: int) -> void:
	var all: Array = Content.characters()
	ch = all[posmod(all.find(ch) + dir, all.size())]
	app.save.d["char"] = ch.id
	app.save.flush()
	app.snd.play("select")
	buy = false
	msg = ""

func _locked() -> bool:
	return Content.locked(app.save.d, ch)

## 해금 전에 쓰러뜨려야 하는 보스 이름
func _need_boss() -> String:
	var d = Content.find_boss(str(ch.get("unlock_boss")))
	return d.name if d != null else str(ch.get("unlock_boss"))

func _say(s: String) -> void:
	msg = s
	msg_t = 2.5

## 잠긴 캐릭터를 차원석으로 해금한다. 한 번 더 눌러야 산다.
func _unlock() -> void:
	var price: int = Content.price(ch)
	if not Content.unlock_ready(app.save.d, ch):
		app.snd.play("select")
		_say("%s 을(를) 한 번 쓰러뜨리면 해금할 수 있습니다" % _need_boss())
		return
	if app.save.d.stones < price:
		app.snd.play("select")
		_say("차원석이 부족합니다 (%d / %d)" % [app.save.d.stones, price])
		return
	if not buy:
		buy = true
		app.snd.play("select")
		_say("한 번 더 누르면 차원석 %d 개로 해금합니다" % price)
		return
	buy = false
	app.save.d.stones -= price
	app.save.d.unlocked.append(ch.id)
	app.save.flush()
	app.snd.play("powerup")
	_say("%s 해금!" % ch.name)

func update(dt: float) -> void:
	t += dt
	msg_t = max(0.0, msg_t - dt)
	if msg_t <= 0.0:
		msg = ""
		buy = false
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
	if _locked() and go in ["solo", "coop"]:
		if go == "solo": _unlock()
		else: _say("먼저 해금해야 같이 할 수 있습니다")
		return
	match go:
		"solo":
			app.snd.play("select")
			var Play = load("res://game/scenes/play.gd")
			app.replace(Play.new(app, Run.new(app, [ch], randi(), "solo", 0, [app.save.d["name"]])))
		"coop":
			app.snd.play("select")
			app.push(load("res://game/scenes/lobby.gd").new(app))
		"codex":
			app.snd.play("select")
			app.push(load("res://game/scenes/codex.gd").new(app))
		"shop":
			app.snd.play("select")
			app.push(load("res://game/scenes/shop.gd").new(app))
		"settings":
			app.snd.play("select")
			app.push(load("res://game/scenes/settings.gd").new(app))
		"quit": app.get_tree().quit()

func draw(c: CanvasItem) -> void:
	var ui = app.ui
	bg.draw(c, t)
	ui.text("DSRL", C.W / 2, 34, {"size": "l", "align": "center", "color": Color("ffe9a0")})
	ui.text("차원을 꿰매는 탄막 로그라이트", C.W / 2, 64, {"size": "s", "align": "center", "color": Color("d8c8e8")})
	var por: Dictionary = app.assets.chars[Shop.look(app.save.d, ch.id)].portraits
	var lk := _locked()
	ui.portrait(por.get("smile", por.base), 71, 86, 128, Color(0.32, 0.3, 0.4) if lk else Color.WHITE, ch.color)
	if lk:
		# 잠김 표시는 초상화 위에 얹어야 한다. 맨 위 장면이면 초상화가 창 해상도 층에 그려지므로 그 층에 함께 그린다
		var price: int = Content.price(ch)
		var col: Color = ch.color
		var stone: Texture2D = app.assets.icons.stone
		var lock: Texture2D = app.assets.icons.get("lock")
		var font: Font = ui.font
		var font_s: Font = ui.font_s
		if ui.top:
			ui.hires.append(func(o2: CanvasItem, o: Vector2, px: float):
				var r := Rect2(o + Vector2(95, 136) * px, Vector2(80, 34) * px)
				o2.draw_rect(r, Color(0.06, 0.04, 0.1, 0.9))
				o2.draw_rect(r, col, false, max(1.0, floorf(px)))
				var k := maxf(1.0, floorf(px))
				var s12 := int(12 * k)
				var s10 := int(10 * k)
				o2.draw_string(font, o + Vector2(110 * px, 139 * px + font.get_ascent(s12) * px / k), "잠김", HORIZONTAL_ALIGNMENT_CENTER, 65 * px, s12, Color("ffe9a0"))
				if lock: o2.draw_texture_rect(lock, Rect2(o + Vector2(100, 143) * px, lock.get_size() * px), false)
				o2.draw_texture_rect(stone, Rect2(o + Vector2(114, 153) * px, stone.get_size() * px), false)
				o2.draw_string(font_s, o + Vector2(127 * px, 155 * px + font_s.get_ascent(s10) * px / k), "%d" % price, HORIZONTAL_ALIGNMENT_LEFT, -1, s10, Color("7fe8ff")))
		else:
			ui.panel(95, 136, 80, 34, col, Color(0.06, 0.04, 0.1, 0.9))
			ui.text("잠김", 142, 139, {"align": "center", "color": Color("ffe9a0")})
			if lock: ui.tex(lock, 100, 143)
			ui.tex(stone, 114, 153)
			ui.text("%d" % price, 127, 155, {"size": "s", "color": Color("7fe8ff")})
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
	for i in items.size():
		var label: String = items[i][0]
		if lk and items[i][1] == "solo":
			label = "해금하기 (차원석 %d)" % Content.price(ch) if Content.unlock_ready(app.save.d, ch) else "%s 격파 후 해금" % _need_boss()
		ui.button(_row(i), label, i == sel, {"color": Color("8a7a9a")} if lk and items[i][1] == "coop" else {})
	var help: String
	if app.inp.touch_seen: help = "조이스틱으로 이동 · 빈 곳을 쓸거나 대시 버튼으로 대시\n버스트 버튼으로 버스트"
	else: help = "방향키 이동 · Ctrl 저속 · Shift 대시 · %s 버스트\n키는 설정에서 바꿀 수 있습니다" % app.inp.key_name(int(app.save.d["keys"].burst[0]))
	if msg != "": ui.text(msg, C.W / 2, _row(items.size() - 1).end.y + 10, {"size": "s", "align": "center", "color": Color("ffd24a")})
	else: ui.text(help, C.W / 2, _row(items.size() - 1).end.y + 10, {"size": "s", "align": "center", "color": Color("8a7a9a")})
	ui.text("빌드 %d" % app.build, C.W - 4, C.H - 13, {"size": "s", "align": "right", "color": Color("5a4a6a")})

func state() -> Dictionary:
	return {"screen": "title", "sel": sel, "char": ch.id, "locked": _locked(), "stones": app.save.d.stones, "msg": msg}
